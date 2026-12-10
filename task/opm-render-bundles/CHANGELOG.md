# Changelog

## 0.1.1

### Added

- Set `opm-render-bundles` computeResources to `128Mi`/`50m` (mem req=lim; no `limits.cpu`). Fleet analyzer (2026-12-07, 30d, 16 clusters) listed 0 pods; used the KONFLUX-14352 floor.

### Changed

- Upgrade `apiVersion` from `tekton.dev/v1beta1` to `tekton.dev/v1` so step `computeResources` is valid.
