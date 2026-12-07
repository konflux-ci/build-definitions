# Changelog

## 0.1.1

### Changed

- Version bump to stay in sync with `package-operator-package-oci-ta` 0.1.1 (`use-trusted-artifact` computeResources floor).
- Honor `INSECURE_REGISTRY=true` in `build-pkg` / `push-sbom` (kubectl-package `--insecure`, cosign `--allow-insecure-registry`) so Kind RTT can push when the mounted trusted-ca bundle is not trusted.
- Happy-path RTT: `pre-apply-task-hook.sh` mocks build/sbom against Kind zot (kubectl-package Docker manifests are rejected with MANIFEST_INVALID).
