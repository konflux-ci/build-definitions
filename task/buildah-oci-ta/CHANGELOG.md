# Changelog

<!-- Format guidelines: https://keepachangelog.com/en/1.1.0/#how -->

## Unreleased

<!--
When you make changes without bumping the version right away, document them here.
If that's not something you ever plan to do, consider removing this section.
-->

*Nothing yet.*

## 0.9.5

### Added

- The CA bundle from the `caTrustConfigMapName` ConfigMap is now made available to the
  build as the `trusted-ca` secret. Use it in a Containerfile with e.g.
  `RUN --mount=type=secret,id=trusted-ca,target=/etc/pki/ca-trust/source/anchors/trusted-ca.crt update-ca-trust && ...`
  so that `RUN` instructions can trust servers signed by a custom CA.

## 0.9.4

### Fixed

- Validate base image architecture before build. The task now fails if a base image
  doesn't match the host architecture, preventing silent emulation builds.

## 0.9.3

### Fixed

- Version bump to stay in sync with buildah-remote-oci-ta. The remote variant now has `--fail`
  flag and error handling on the `curl` call that retrieves the SSH key from the OTP server.

## 0.9.2

### Changed

- The task now sets `org.opencontainers.image.ref.name` annotation in the
  locally stored OCI image index. This is not a user-facing change. It is for
  optimizing buildah-remote-oci-ta task.

## 0.9.1

### Changed

- The buildah image now uses version 1.4.1 of [konflux-ci/task-runner](https://github.com/konflux-ci/task-runner)
  - This version pulls in version 1.42.1 of syft that ensures 'redhat' is used as the namespace for hummingbird rpms

## 0.9

### Removed
- BREAKING: Support for Dockerfile downloading in Konflux Build Pipeline.

## 0.8.3

### Fixed

- Platform build arguments (BUILDPLATFORM, TARGETPLATFORM) now correctly include CPU variant
  for ARM architectures (e.g., `linux/arm/v7` or `linux/arm64/v8` instead of just `linux/arm`
  or `linux/arm64`).

## 0.8.2

### Changed

- The task now makes sure that only RPMs that match the architecture being built are
  passed to the `buildah bud` command. It also removes the same packages from the
  Hermeto SBOM to more accurately represent the build.
  This change should be a noop for this task, but it was added here so that the
  auto-generated `buildah-remote` task would benefit from it.

## 0.8.1

### Added

- The buildah task now supports injecting ENV variables into the dockerfile
  through the `ENV_VARS` array parameter.

## 0.8

### Changed

- The buildah image that runs the task now uses
  [konflux-ci/task-runner](https://github.com/konflux-ci/task-runner) as the base
  image and gets both the `buildah` binary and the relevant configuration from there.
  - This updates the `buildah` version from 1.41.5 to 1.42.2

## 0.7.1

### Added

- Started tracking changes in this file.
