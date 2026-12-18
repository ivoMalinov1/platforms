# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.1.1] - 2026-12-18

### Added

- Add `make plan` target to preview Terraform changes without applying them

### Changed

- Remove `-auto-approve` from `make up` and `make down`, Terraform now shows the plan and asks for confirmation
- Update README to describe the plan and confirm workflow
- Restructure README into big picture, architecture diagram, component descriptions, how the components work together, and run instructions

## [0.1.1] - 2026-12-18

### Added

- Add Windows instructions to the README: `winget` install commands, PowerShell equivalents of the `make` targets, Argo CD password retrieval, WSL 2 notes and troubleshooting
- Add `app/pytest.ini` so the tests under `app/tests/` can import the application
- Add project README with architecture, quick start, endpoints, configuration and troubleshooting
- Add CHANGELOG

### Changed

- Move the Python tests into `app/tests/`

### Fixed

- Replace `actions/checkout` with an inline checkout step in CI, as the repository uses the SHA-256 Git object format that the action does not support

## [0.1.0] - 2026-12-18

### Added

- Add Terraform configuration that creates a two-node kind cluster and installs ingress-nginx, kube-prometheus-stack (Prometheus and Grafana) and Argo CD through Helm
- Add HCP Terraform remote state (organization `platforms-hashicorp`, workspace `platforms-local`, local execution mode)
- Add FastAPI demo application with `/`, `/health` and `/metrics` endpoints, a Dockerfile and unit tests
- Add Kubernetes manifests for the demo app: Deployment, Service, Ingress and ServiceMonitor
- Add GitHub Actions CI: pytest, Docker build, and Terraform format and validate checks
- Add Makefile targets `up`, `app`, `test` and `down`
- Add `.gitignore` for Terraform state, Python caches and virtual environments

[Unreleased]: https://github.com/ivoMalinov1/platforms/compare/v0.1.1...HEAD
[0.1.1]: https://github.com/ivoMalinov1/platforms/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/ivoMalinov1/platforms/releases/tag/v0.1.0
