# Changelog

## 0.2.2

### Changed

- Align step `computeResources` to KONFLUX-14352 policy (mem req=lim, no
  `limits.cpu`). Bare steps `use-trusted-artifact` / `run-script` get policy
  floors `128Mi`/`50m`. Existing steps keep prior memory limits as requests
  (`sbom-syft-generate` / `inject-sbom-and-push` `4Gi`; `prepare-sboms` /
  `upload-sbom` `512Mi`) and keep prior CPU requests. Analyzer date 2026-12-01
  (0 pods @ 15d/30d across 16 clusters).
