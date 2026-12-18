# platforms

[![ci](https://github.com/ivoMalinov1/platforms/actions/workflows/ci.yml/badge.svg)](https://github.com/ivoMalinov1/platforms/actions/workflows/ci.yml)

A **local platform-in-a-box**: a complete, free, cloud-free Kubernetes platform that runs on your laptop and is provisioned entirely with Infrastructure as Code.

Terraform creates a [kind](https://kind.sigs.k8s.io/) cluster and installs the platform components with Helm. A small Python (FastAPI) service is then built with Docker and deployed on top, with metrics scraped by Prometheus and visualised in Grafana.

## Features

- **Infrastructure as Code**: cluster and platform services are declared in Terraform.
- **Local Kubernetes**: a two-node kind cluster (control plane + worker), no cloud account needed.
- **Ingress**: ingress-nginx with wildcard DNS via `localtest.me`, so no `/etc/hosts` edits.
- **Observability**: kube-prometheus-stack (Prometheus + Grafana), with the demo app scraped through a `ServiceMonitor`.
- **GitOps ready**: Argo CD installed and exposed through the ingress.
- **Remote state**: Terraform state is stored in HCP Terraform (free tier), with local execution.
- **CI**: GitHub Actions runs tests, a Docker build and Terraform format/validate checks.

## Architecture

```
                      ┌──────────────────────── kind cluster ────────────────────────┐
 browser / curl       │                                                               │
  *.localtest.me ───► │ ingress-nginx ──┬─► demo-app (FastAPI, 2 replicas)            │
   (127.0.0.1:80)     │                 ├─► Grafana  ◄── Prometheus ◄── ServiceMonitor│
                      │                 └─► Argo CD                                   │
                      └───────────────────────────────────────────────────────────────┘
        Terraform (kind + helm providers) ──► state in HCP Terraform
```

## Repository layout

```
platforms/
├── terraform/             # kind cluster + Helm releases (ingress, monitoring, Argo CD)
├── app/                   # FastAPI demo service, Dockerfile and tests
├── k8s/                   # Kubernetes manifests for the demo app
├── .github/workflows/     # CI pipeline
├── CHANGELOG.md           # Release notes
└── Makefile               # Shortcuts: up / app / test / down
```

## Prerequisites

| Tool | Purpose |
| --- | --- |
| [Docker Desktop](https://www.docker.com/products/docker-desktop/) (≥ 6 GB RAM allocated) | Container runtime for kind |
| [Terraform](https://developer.hashicorp.com/terraform/install) ≥ 1.5 | Provisioning |
| [kind](https://kind.sigs.k8s.io/) | Local Kubernetes cluster |
| [kubectl](https://kubernetes.io/docs/tasks/tools/) | Cluster access |
| [Helm](https://helm.sh/) | Used by the Terraform Helm provider |
| Python 3.12+ | Running the app tests locally |

Install them for your OS:

**macOS** (Homebrew)

```bash
brew install terraform kind kubectl helm
brew install --cask docker
```

**Windows** (PowerShell, using [winget](https://learn.microsoft.com/windows/package-manager/winget/))

```powershell
winget install Docker.DockerDesktop
winget install Hashicorp.Terraform
winget install Kubernetes.kind
winget install Kubernetes.kubectl
winget install Helm.Helm
winget install Python.Python.3.12
winget install GnuWin32.Make   # optional, only needed for the make targets
```

Alternatives to winget: `choco install terraform kind kubernetes-cli kubernetes-helm make` or `scoop install terraform kind kubectl helm make`.

On Windows, enable the **WSL 2 backend** in Docker Desktop (Settings → General) and open a new terminal after installing so the tools are on your `PATH`. Verify with `docker version`, `terraform -version`, `kind version`, `kubectl version --client` and `helm version`.

Ports **80** and **443** on your machine must be free.

> **Tip for Windows users:** you can also run everything inside [WSL 2](https://learn.microsoft.com/windows/wsl/install) (for example Ubuntu) and follow the macOS/Linux instructions there. Docker Desktop must have WSL integration enabled for that distribution.

## Terraform backend (HCP Terraform)

State is stored in HCP Terraform, configured in [`terraform/versions.tf`](terraform/versions.tf):

1. Create a free account and an organization, then update `organization` in `versions.tf` if you fork this repo.
2. Authenticate: `terraform login`.
3. In the workspace **Settings → General**, set **Execution Mode** to **Local**. The cluster runs on your machine, so remote runners cannot reach it.

To use local state instead, remove the `cloud {}` block.

## Quick start

**macOS / Linux / WSL**

```bash
make test    # run the app unit tests
make plan    # preview what Terraform will create (changes nothing)
make up      # create the cluster and install the platform (about 5-10 minutes)
make app     # build the image, load it into kind and deploy it
curl http://app.localtest.me/health
```

`make up` shows the plan and asks for confirmation: review it, then type `yes` to continue. Nothing is applied automatically.

**Windows (PowerShell, without `make`)**

Run these from the repository root. They are the same commands the Makefile runs.

```powershell
# test: run the app unit tests
cd app
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
pytest
deactivate
cd ..

# up: preview, then create the cluster and install the platform (about 5-10 minutes)
cd terraform
terraform init
terraform plan
terraform apply        # shows the plan again and asks you to type "yes"
cd ..

# app: build the image, load it into kind and deploy it
docker build -t demo-app:local app
kind load docker-image demo-app:local --name platform
kubectl apply -f k8s/app.yaml
kubectl -n demo rollout restart deploy/demo-app

curl.exe http://app.localtest.me/health
```

If PowerShell blocks the venv activation script, run `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` once.

If the first `make up` (or `terraform apply`) fails because the Helm provider cannot find the kubeconfig, create the cluster first and then apply the rest:

```bash
cd terraform
terraform apply -target=kind_cluster.this
terraform apply
```

## Endpoints

| Service | URL | Credentials |
| --- | --- | --- |
| Demo app | http://app.localtest.me | none |
| Grafana | http://grafana.localtest.me | `admin` / `admin` (local only, change it for anything shared) |
| Argo CD | http://argocd.localtest.me | `admin` / see below |

Argo CD initial password:

macOS / Linux / WSL:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath='{.data.password}' | base64 -d
```

Windows (PowerShell):

```powershell
$b64 = kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}'
[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($b64))
```

## Make targets

The Makefile is for macOS, Linux and WSL. On Windows without `make`, use the PowerShell commands in [Quick start](#quick-start) (for cleanup: `cd terraform; terraform destroy`).

| Target | Description |
| --- | --- |
| `make test` | Install dependencies and run `pytest` for the app |
| `make plan` | `terraform init` and `plan`: preview only, changes nothing |
| `make up` | `terraform init` and `apply` (cluster, ingress, monitoring, Argo CD); asks for confirmation |
| `make app` | Build the Docker image, load it into kind, apply manifests, restart the deployment |
| `make down` | `terraform destroy`, removing the cluster and all releases; asks for confirmation |

## Configuration

Terraform variables in [`terraform/variables.tf`](terraform/variables.tf):

| Variable | Default | Description |
| --- | --- | --- |
| `cluster_name` | `platform` | Name of the kind cluster (also set `CLUSTER=` for `make app`) |
| `base_domain` | `localtest.me` | Wildcard domain used for ingress hosts |
| `enable_argocd` | `true` | Install Argo CD |

Example: `terraform apply -var enable_argocd=false`.

## Continuous integration

[`ci.yml`](.github/workflows/ci.yml) runs on every push and pull request:

- **python**: install dependencies and run `pytest`
- **docker**: build the app image
- **terraform**: `fmt -check` and `validate`

## Troubleshooting

- **Ports 80/443 in use**: change `host_port` in the kind config in `terraform/main.tf` (for example 8080) and use `app.localtest.me:8080`. On Windows, find the process with `netstat -ano | findstr ":80 "` (IIS, the "World Wide Web Publishing Service" or Skype are common culprits).
- **Windows: Docker not reachable or `kind` fails to start**: make sure Docker Desktop is running with the WSL 2 backend and has enough memory. Memory is set in `%UserProfile%\.wslconfig` (`[wsl2]` section, `memory=6GB`), then run `wsl --shutdown` and restart Docker Desktop.
- **Windows: `make` not found**: use the PowerShell commands in [Quick start](#quick-start), or run from WSL.
- **Windows: `app.localtest.me` does not resolve**: some corporate DNS or VPN setups block DNS answers pointing to `127.0.0.1`. Add the hosts to `C:\Windows\System32\drivers\etc\hosts` (as administrator): `127.0.0.1 app.localtest.me grafana.localtest.me argocd.localtest.me`.
- **Pods pending or OOMKilled**: increase Docker Desktop memory (6 GB or more recommended).
- **Helm provider error on first apply**: see the `-target` workaround in [Quick start](#quick-start).
- **State lost**: if state is gone, remove the cluster manually with `kind delete cluster --name platform`.

## Cleanup

```bash
make down    # macOS / Linux / WSL
```

```powershell
cd terraform; terraform destroy    # Windows (PowerShell)
```

## Roadmap

- Argo CD `Application` pointing at `k8s/` for a full GitOps flow
- Push images to GHCR from CI instead of loading them into kind
- Horizontal Pod Autoscaler and alerting rules
- Additional workloads (database, message queue) as separate modules

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

## License

No license has been chosen yet. Add one (for example MIT) before accepting contributions.
