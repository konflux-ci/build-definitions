#!/bin/bash
set -euo pipefail

# Patches package-operator-package for Kind RTT.
# kubectl-package pushes Docker manifests that zot rejects
# (MANIFEST_INVALID). Mock build/sbom steps so the pipeline wiring
# and verify step still run against the Kind registry.

TASK_COPY="$1"
# TEST_NS="$2"  # unused

export TASK_RUNNER_IMAGE="quay.io/konflux-ci/task-runner:2.1.0@sha256:c34c933c269e2401bb042fe69e2999cf288331b6586d4f4eca9c845270d9b1f9"

# Kind registry TLS is not reliably trusted via the mounted trusted-ca bundle
# under deploy-local CI. Opt the task into insecure registry mode for tests only.
yq -i '
  .spec.stepTemplate.env = (.spec.stepTemplate.env // []) + [
    {"name": "INSECURE_REGISTRY", "value": "true"}
  ]
' "$TASK_COPY"

# Replace build-pkg: assemble a tiny OCI image with skopeo (no buildah unshare)
# containing package/manifest.yaml and the expected OCI label.
export MOCK_BUILD_SCRIPT='#!/bin/bash
set -eu -o pipefail

echo "mock: building minimal package image for ${DST_URL}"
workdir=$(mktemp -d)
mkdir -p "${workdir}/rootfs/package" "${workdir}/oci"
cat > "${workdir}/rootfs/package/manifest.yaml" <<EOF
apiVersion: manifests.package-operator.run/v1alpha1
kind: PackageManifest
metadata:
  name: test-stub
EOF

# Tar the rootfs as a single layer and wrap as an OCI image via skopeo.
tar -C "${workdir}/rootfs" -cf "${workdir}/layer.tar" .
layer_digest=$(sha256sum "${workdir}/layer.tar" | awk "{print \$1}")
layer_size=$(wc -c < "${workdir}/layer.tar" | tr -d " ")
mkdir -p "${workdir}/oci/blobs/sha256"
cp "${workdir}/layer.tar" "${workdir}/oci/blobs/sha256/${layer_digest}"

# Minimal OCI config with the label verify checks for.
cat > "${workdir}/config.json" <<EOF
{"architecture":"amd64","os":"linux","config":{"Labels":{"test-label":"test-value"}},"rootfs":{"type":"layers","diff_ids":["sha256:${layer_digest}"]},"history":[{"created_by":"mock package-operator RTT"}]}
EOF
config_digest=$(sha256sum "${workdir}/config.json" | awk "{print \$1}")
config_size=$(wc -c < "${workdir}/config.json" | tr -d " ")
cp "${workdir}/config.json" "${workdir}/oci/blobs/sha256/${config_digest}"

cat > "${workdir}/manifest.json" <<EOF
{"schemaVersion":2,"mediaType":"application/vnd.oci.image.manifest.v1+json","config":{"mediaType":"application/vnd.oci.image.config.v1+json","digest":"sha256:${config_digest}","size":${config_size}},"layers":[{"mediaType":"application/vnd.oci.image.layer.v1.tar","digest":"sha256:${layer_digest}","size":${layer_size}}]}
EOF
manifest_digest=$(sha256sum "${workdir}/manifest.json" | awk "{print \$1}")
manifest_size=$(wc -c < "${workdir}/manifest.json" | tr -d " ")
cp "${workdir}/manifest.json" "${workdir}/oci/blobs/sha256/${manifest_digest}"

cat > "${workdir}/oci/index.json" <<EOF
{"schemaVersion":2,"manifests":[{"mediaType":"application/vnd.oci.image.manifest.v1+json","digest":"sha256:${manifest_digest}","size":${manifest_size}}]}
EOF
echo '{"imageLayoutVersion":"1.0.0"}' > "${workdir}/oci/oci-layout"

skopeo copy --dest-tls-verify=false "oci:${workdir}/oci" "docker://${DST_URL}"

digest=$(skopeo inspect --tls-verify=false "docker://${DST_URL}" | jq -r .Digest)
echo "mock: pushed ${DST_URL}@${digest}"
echo -n "${digest}" > "$(results.IMAGE_DIGEST.path)"
echo -n "${DST_URL}" > "$(results.IMAGE_URL.path)"
echo -n "${DST_URL}@${digest}" > "$(results.IMAGE_REF.path)"
'

yq -i '
  (.spec.steps[] | select(.name == "build-pkg")) = {
    "name": "build-pkg",
    "image": env(TASK_RUNNER_IMAGE),
    "workingDir": "$(workspaces.source.path)/source",
    "env": [
      {"name": "DST_URL", "value": "$(params.DST_URL)"},
      {"name": "SRC_PATH", "value": "$(params.SRC_PATH)"},
      {"name": "INSECURE_REGISTRY", "value": "true"}
    ],
    "computeResources": {"limits": {"memory": "256Mi"}, "requests": {"cpu": "50m", "memory": "256Mi"}},
    "securityContext": {"runAsUser": 0, "runAsNonRoot": false},
    "script": strenv(MOCK_BUILD_SCRIPT)
  }
' "$TASK_COPY"

# Replace build-sbom with a no-op that writes a stub sbom.json
export MOCK_SBOM_SCRIPT='#!/bin/bash
set -eu -o pipefail
echo "mock: writing stub sbom.json"
echo "{\"spdxVersion\":\"SPDX-2.3\",\"name\":\"mock-pko\"}" > sbom.json
'

yq -i '
  (.spec.steps[] | select(.name == "build-sbom")) = {
    "name": "build-sbom",
    "image": env(TASK_RUNNER_IMAGE),
    "workingDir": "$(workspaces.source.path)",
    "computeResources": {"limits": {"memory": "64Mi"}, "requests": {"cpu": "50m", "memory": "64Mi"}},
    "script": strenv(MOCK_SBOM_SCRIPT)
  }
' "$TASK_COPY"

# Replace push-sbom: attach is optional for this RTT; just write SBOM_BLOB_URL
export MOCK_PUSH_SBOM_SCRIPT='#!/bin/bash
set -eu -o pipefail
echo "mock: skipping cosign attach; writing SBOM_BLOB_URL"
IMAGE_URL="$(cat "$(results.IMAGE_URL.path)")"
sbom_repo="${IMAGE_URL%:*}"
sbom_digest="$(sha256sum sbom.json | cut -d" " -f1)"
echo -n "${sbom_repo}@sha256:${sbom_digest}" > "$(results.SBOM_BLOB_URL.path)"
'

yq -i '
  (.spec.steps[] | select(.name == "push-sbom")) = {
    "name": "push-sbom",
    "image": env(TASK_RUNNER_IMAGE),
    "workingDir": "$(workspaces.source.path)",
    "env": [{"name": "DST_URL", "value": "$(params.DST_URL)"}],
    "computeResources": {"limits": {"memory": "64Mi"}, "requests": {"cpu": "50m", "memory": "64Mi"}},
    "script": strenv(MOCK_PUSH_SBOM_SCRIPT)
  }
' "$TASK_COPY"

echo "Pre-requirements setup complete"
