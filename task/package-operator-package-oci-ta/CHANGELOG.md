# Changelog

## 0.1.1

### Added

- Set `use-trusted-artifact` computeResources to `128Mi`/`50m` (mem req=lim; no `limits.cpu`). Fleet analyzer (2026-12-01, 30d) listed 0 pods across 16 clusters; used the KONFLUX-14352 floor.

### Changed

- Honor `INSECURE_REGISTRY=true` in `build-pkg` / `push-sbom` (kubectl-package `--insecure`, cosign `--allow-insecure-registry`) so Kind RTT can push when the mounted trusted-ca bundle is not trusted.
