#!/bin/bash
set -euo pipefail

# Patches package-operator-package for Kind RTT.
# kubectl-package pushes Docker-schema manifests that zot rejects
# (MANIFEST_INVALID). Mock build/sbom steps with buildah/oras so the
# pipeline wiring and verify step still run against the Kind registry.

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

# Replace build-pkg: push a minimal OCI image with package/manifest.yaml + label
export MOCK_BUILD_SCRIPT='#!/bin/bash
set -eu -o pipefail

echo "mock: building minimal package image for ${DST_URL}"
mkdir -p /tmp/mock-pkg/package
cat > /tmp/mock-pkg/package/manifest.yaml <<EOF
apiVersion: manifests.package-operator.run/v1alpha1
kind: PackageManifest
metadata:
  name: test-stub
EOF

ctr=$(buildah --storage-driver vfs from scratch)
buildah --storage-driver vfs copy "$ctr" /tmp/mock-pkg/package /package
buildah --storage-driver vfs config --label test-label=test-value "$ctr"
buildah --storage-driver vfs commit "$ctr" "localhost/mock-pko:test"
buildah --storage-driver vfs push --tls-verify=false "localhost/mock-pko:test" "docker://${DST_URL}"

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
    "computeResources": {"limits": {"memory": "512Mi"}, "requests": {"cpu": "50m", "memory": "512Mi"}},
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
