# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Project README with architecture, quick start, endpoints, configuration and troubleshooting.
- This changelog.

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

[Unreleased]: https://github.com/ivoMalinov1/platforms/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/ivoMalinov1/platforms/releases/tag/v0.1.0
