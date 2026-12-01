# Changelog

## 0.2.4

### Added

- Set `use-trusted-artifact` computeResources to `128Mi`/`50m` (mem req=lim; no `limits.cpu`) on the OCI-TA variant. Fleet analyzer (2026-12-01, 30d) saw ~57 pods / max ~1Mi on `stone-prod-p02`; base `oci-copy` had 0 pods. Floor raised to 128Mi per KONFLUX-14352 epic practice.

## 0.2.3

### Fixed

- Preserve the input OCI copy file by removing `extra_headers` only from the temporary file passed to Mobster for SBOM generation, fixing file permission errors.

## 0.2.2

### Fixed

- Remove `extra_headers` from the OCI copy file before SBOM generation because Mobster does not support the field.

## 0.2.1

### Added

- Support optional per-artifact `extra_headers` in `oci-copy.yaml` for curl downloads.
