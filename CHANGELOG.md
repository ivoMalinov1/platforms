# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.1] - 2026-12-18

### Added
- Windows instructions in the README: `winget` install commands, PowerShell equivalents of the
  `make` targets, Argo CD password retrieval, WSL 2 notes and Windows troubleshooting.
- `app/pytest.ini` so tests under `app/tests/` can import the application.
- Project README with architecture, quick start, endpoints, configuration and troubleshooting.
- This changelog.

### Changed
- Moved the Python tests into `app/tests/`.

### Fixed
- CI checkout step now works with this SHA-256 Git repository, which `actions/checkout` does not support.

## [0.1.0] - 2026-12-18

### Added
- Terraform configuration that creates a two-node kind cluster and installs ingress-nginx,
  kube-prometheus-stack (Prometheus and Grafana) and Argo CD through Helm.
- HCP Terraform remote state (organization `platforms-hashicorp`, workspace `platforms-local`,
  local execution mode).
- FastAPI demo application with `/`, `/health` and `/metrics` endpoints, a Dockerfile and unit tests.
- Kubernetes manifests for the demo app: Deployment, Service, Ingress and ServiceMonitor.
- GitHub Actions CI: pytest, Docker build, and Terraform format and validate checks.
- Makefile targets: `up`, `app`, `test` and `down`.
- `.gitignore` for Terraform state, Python caches and virtual environments.

[Unreleased]: https://github.com/ivoMalinov1/platforms/compare/v0.1.1...HEAD
[0.1.1]: https://github.com/ivoMalinov1/platforms/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/ivoMalinov1/platforms/releases/tag/v0.1.0
