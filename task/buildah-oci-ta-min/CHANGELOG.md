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

## 0.9.0

### Added

New version of task forked from buildah-oci-ta 0.9.0. This task has set minimal resource requirements for testing and demo purposes.
