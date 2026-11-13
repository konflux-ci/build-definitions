# Changelog

<!-- Format guidelines: https://keepachangelog.com/en/1.1.0/#how -->

## Unreleased

<!--
When you make changes without bumping the version right away, document them here.
If that's not something you ever plan to do, consider removing this section.
-->

### Fixed

- Align `download-sbom` / `upload-sbom` `requests.memory` with `limits.memory` (256Mi) on 0.2 and 0.3 for KONFLUX-14352 / KONFLUX-16150 policy compliance (`requests.memory == limits.memory`).

## 0.3.3

### Fixed

- The SBOM tests mount the Kind registry's issuing CA and verify TLS. The SBOM steps no longer need the test-only `INSECURE_REGISTRY` switch.

## 0.3.3

### Fixed

- Add the build-time `org.opencontainers.image.created` annotation to every disk-image child artifact manifest, allowing release-service to resolve `{{ timestamp }}` even though the artifact config is empty.

### Added

- Regression tests exercise the production packaging script and inspect the resulting child manifests for all output formats and both matrix architectures.

### Changed

- Replace the per-format conditional chain with an ordered artifact table and shared compression and manifest creation, keeping selection order and output formats unchanged.

## 0.3.2

### Added

- New result `PLATFORM`: OCI platform (`linux/<arch>`) of the disk image built by this task run. Lets `build-image-index` set the platform on each child descriptor of a multi-arch index, since disk-image OCI artifacts carry an empty config with no platform information for buildah to infer from.
- New result `IMAGE_PLATFORM_MAP`: combined `<IMAGE_REFERENCE>=linux/<arch>` entry for this task run, ready to be fanned (via `[*]`) into `build-image-index`'s `IMAGE_PLATFORM_MAP` parameter. The reference and platform are joined in-task because Tekton cannot zip two separately-aggregated result arrays produced by a matrixed `PipelineTask` (same rationale as the existing `IMAGE_REFERENCE` result).

## 0.3.1

### Fixed

- Fixed the `IMAGE_DIGEST` result being written with a trailing newline (`echo` without `-n`). The extra newline broke exact-string digest matching in downstream SLSA provenance consumers (e.g. Conforma's `sbom.found` check via `SBOM_BLOB_URL`), which silently failed to associate the task's SBOM with the built image. This was previously masked by other SBOM discovery mechanisms.
- Fixed flaky/failing task tests against the in-cluster kind registry used by CI. The `download-sbom`/`upload-sbom` steps now honor an internal `INSECURE_REGISTRY` env var (unset/`false` in production, set to `true` only by the test harness) to skip TLS verification, since the kind registry's CA is not reliably trusted by the task-runner image. No change to production (real registry) behavior.

## 0.3

### Fixed

- BREAKING: corrected `application/vnd.diskimage.qcow2.gzip` artifact type to `application/vnd.diskimage.qcow2`. The qcow2 payload was never gzip-compressed (qcow2 uses its own internal compression). Consumers matching on the old artifact type will need to update.

## 0.2.2

### Fixed

- Expanded `IMAGE_TYPE` validation to support all bootc-image-builder types: `ami`, `anaconda-iso`, `bootc-installer`, `gce`, `iso`, `ova`, `pxe-tar-xz`, `qcow2`, `raw`, `vhd`, `vmdk`. The `ami` type was rejected despite being a valid bootc-image-builder output type, breaking AWS disk image builds.
- Added push-script handling for `vmdk`, `ova`, and `pxe-tar-xz` output artifacts.
- Added explicit failure when no output artifact is found, instead of silently pushing an empty manifest.

## 0.2.1

### Changed

- Replaced deprecated `quay.io/konflux-ci/buildah-task` image with `quay.io/konflux-ci/task-runner`.

## 0.2

### Added

- Started tracking changes in this file.
- SBOM support: download source container SBOM and attach it to the disk image artifact.
- New params: `SBOM_TYPE`, `SKIP_SBOM_GENERATION`.
- New result: `SBOM_BLOB_URL`.
- Multi-arch image index resolution for per-arch SBOM download.
