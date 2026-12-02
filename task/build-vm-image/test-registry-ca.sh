#!/bin/bash
set -euo pipefail

task_copy="$1"
test_namespace="$2"
kubectl_cmd="${KUBECTL_CMD:-kubectl}"

# Use the issuer CA from the registry's TLS Secret. The trust-manager bundle
# can lag behind the registry, especially when CI installs the operator after
# bootstrapping the dependencies. Only copy the public CA certificate.
"$kubectl_cmd" -n kind-registry wait --for=condition=Ready certificate/registry-cert --timeout=120s
registry_ca=$("$kubectl_cmd" -n kind-registry get secret local-registry-tls -o jsonpath='{.data.ca\.crt}')
if [[ -z "$registry_ca" ]]; then
    echo "Missing ca.crt in kind-registry/local-registry-tls" >&2
    exit 1
fi
printf '%s' "$registry_ca" | base64 -d |
    "$kubectl_cmd" -n "$test_namespace" create configmap build-vm-image-registry-ca \
        --from-file=ca-bundle.crt=/dev/stdin --dry-run=client -o yaml |
    "$kubectl_cmd" -n "$test_namespace" apply -f -

# The Go TLS clients in task-runner scan this directory alongside the system
# CA bundle. Mount the file rather than replacing the system trust store.
yq -i '.spec.volumes += [{"name": "trusted-ca", "configMap": {"name": "build-vm-image-registry-ca", "items": [{"key": "ca-bundle.crt", "path": "ca-bundle.crt"}]}}]' "$task_copy"
yq -i '.spec.stepTemplate.volumeMounts += [{"name": "trusted-ca", "mountPath": "/etc/pki/tls/certs/ca-custom-bundle.crt", "subPath": "ca-bundle.crt", "readOnly": true}]' "$task_copy"
