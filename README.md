# platforms

[![ci](https://github.com/ivoMalinov1/platforms/actions/workflows/ci.yml/badge.svg)](https://github.com/ivoMalinov1/platforms/actions/workflows/ci.yml)

A **local platform-in-a-box**: a complete Kubernetes platform that runs on your laptop, costs nothing and is built entirely from code.

## Contents

1. [Big picture](#big-picture)
2. [Architecture](#architecture)
3. [How each component works](#how-each-component-works)
4. [How the components work together](#how-the-components-work-together)
5. [Repository layout](#repository-layout)
6. [Run it](#run-it)

## Big picture

The goal is to practise how real platform teams work (Infrastructure as Code, containers, Kubernetes, monitoring, CI) without a cloud account.

There are three layers, and each builds on the one before:

| Layer | Question it answers | Built with |
| --- | --- | --- |
| **1. Infrastructure** | Where does everything run? | Terraform creates a local Kubernetes cluster (kind) and installs the platform tools (ingress, monitoring, Argo CD) with Helm |
| **2. Application** | What do we run? | A small Python (FastAPI) web service, packaged as a Docker image |
| **3. Deployment** | How does it run, and how do we reach and watch it? | Kubernetes manifests: Deployment, Service, Ingress, ServiceMonitor |

Around them: a **Makefile** to run the steps, **GitHub Actions** to check the code, and **HCP Terraform** to store the Terraform state.

## Architecture

```mermaid
flowchart LR
  dev(["Developer<br/>make / terraform / kubectl"])
  hcp[("HCP Terraform<br/>remote state")]
  tf["Terraform<br/>kind + helm providers"]
  gh["GitHub Actions CI<br/>tests, docker build, terraform validate"]

  subgraph docker["Docker Desktop"]
    subgraph kind["kind cluster (Kubernetes)"]
      ing["ingress-nginx<br/>ports 80 / 443"]
      subgraph demo["namespace: demo"]
        app["demo-app (FastAPI x2)<br/>/health /metrics"]
      end
      subgraph mon["namespace: monitoring"]
        prom["Prometheus"]
        graf["Grafana"]
      end
      subgraph argo["namespace: argocd"]
        argocd["Argo CD"]
      end
    end
  end

  dev -->|"make plan / up"| tf
  tf -->|"state"| hcp
  tf -->|"creates cluster, installs charts"| kind
  dev -->|"make app: build image + kubectl apply"| demo
  dev -->|"browser: *.localtest.me"| ing
  ing --> app
  ing --> graf
  ing --> argocd
  prom -->|"scrapes /metrics"| app
  graf -->|"queries"| prom
  dev -->|"git push"| gh
```

The same picture as a simple layer view:

```
   Developer ──► Makefile ──► Terraform ──► kind cluster ──► platform tools
                    │                           ▲            (ingress, monitoring, Argo CD)
                    │                           │
                    └──► docker build ──► kind load ──► kubectl apply ──► demo-app
   GitHub Actions: test · docker build · terraform validate   (never touches the cluster)
```

## How each component works

### Terraform ([`terraform/`](terraform))
Describes the infrastructure as code. It uses two providers: `kind` to create the cluster and `helm` to install software into it. [`main.tf`](terraform/main.tf) holds the resources, [`variables.tf`](terraform/variables.tf) the settings, [`outputs.tf`](terraform/outputs.tf) the printed URLs and [`versions.tf`](terraform/versions.tf) the pinned provider versions and the state backend. `terraform plan` shows what would change, and `terraform apply` makes it happen after you confirm.

### HCP Terraform (state)
Terraform must remember what it created. That memory is the *state*. Here it is stored in HCP Terraform (free tier) instead of a file on your laptop. The workspace uses **Local execution**, so HCP only stores and locks the state while the commands run on your machine.

### kind (Kubernetes in Docker)
[kind](https://kind.sigs.k8s.io/) runs a real Kubernetes cluster inside Docker containers: one control-plane node and one worker. It forwards your laptop's ports 80 and 443 into the cluster so you can reach services from a browser.

### ingress-nginx
The front door of the cluster. It receives HTTP on port 80 and routes each request to the right service by hostname (`app.…`, `grafana.…`, `argocd.…`). The domain `localtest.me` and all its subdomains resolve to `127.0.0.1`, so no hosts-file edits are needed.

### Prometheus and Grafana
Installed together as `kube-prometheus-stack`. **Prometheus** periodically collects metrics from targets. **Grafana** draws dashboards from them. Prometheus finds the demo app through a `ServiceMonitor` object.

### Argo CD
A GitOps controller: it compares what is in a Git repository with what runs in the cluster and can keep them in sync. It is **installed but not yet used**; the demo app is currently deployed with `kubectl apply`. Managing the app with Argo CD is on the roadmap.

### The demo app ([`app/`](app))
A FastAPI service in [`main.py`](app/main.py) with `/` (hello), `/health` (used by Kubernetes probes) and `/metrics` (Prometheus format). The tests are in [`app/tests/`](app/tests).

### Docker image ([`app/Dockerfile`](app/Dockerfile))
Packages the app: a Python slim base, the dependencies, the code, a non-root user, and uvicorn as the start command. `kind load` copies the built image into the cluster nodes, so no registry is needed.

### Kubernetes manifests ([`k8s/app.yaml`](k8s/app.yaml))
Describes how the app runs:
- **Namespace** `demo` isolates it.
- **Deployment** runs 2 replicas with health probes and resource limits, and replaces pods that die.
- **Service** gives the pods one stable internal address.
- **Ingress** maps `app.localtest.me` to that Service.
- **ServiceMonitor** tells Prometheus to scrape `/metrics`.

### Makefile
Short commands for the steps: `plan`, `up`, `app`, `test`, `down`. Details are in [Make targets](#make-targets).

### GitHub Actions CI ([`ci.yml`](.github/workflows/ci.yml))
On every push and pull request, three jobs run: `python` (pytest), `docker` (image builds) and `terraform` (format check and validate). CI only verifies the code; it never creates a cluster. It uses an inline checkout step because this repository uses the SHA-256 Git format, which `actions/checkout` does not support.

## How the components work together

**1. Provision (`make up`).** Terraform creates the kind cluster, then installs ingress-nginx, then monitoring and Argo CD. The order matters: monitoring brings the `ServiceMonitor` type that the app's manifest needs, and the ingress must exist before anything is exposed. State is saved to HCP Terraform.

**2. Deploy (`make app`).** Docker builds the image, `kind load` copies it into the cluster, and `kubectl apply` creates the namespace, Deployment, Service, Ingress and ServiceMonitor.

**3. Serve a request.**

```
browser: http://app.localtest.me/health
  → localtest.me resolves to 127.0.0.1:80 (your laptop)
  → Docker port mapping → kind node
  → ingress-nginx matches the Ingress rule (host = app.localtest.me)
  → Service demo-app → one of the 2 pods → FastAPI answers {"status":"ok"}
```

**4. Observe.** Prometheus reads the `ServiceMonitor`, scrapes `/metrics` from each pod, and Grafana charts the data.

**5. Verify.** On every push, GitHub Actions runs the tests, builds the image and validates the Terraform code.

**6. Clean up (`make down`).** Terraform destroys everything it created, based on the stored state.

## Repository layout

```
platforms/
├── terraform/             # kind cluster + Helm releases (ingress, monitoring, Argo CD)
├── app/                   # FastAPI demo service, Dockerfile and tests
├── k8s/                   # Kubernetes manifests for the demo app
├── .github/workflows/     # CI pipeline
├── CHANGELOG.md           # Release notes
└── Makefile               # Shortcuts: plan / up / app / test / down
```

## Run it

### Prerequisites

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

### Terraform backend (HCP Terraform)

State is stored in HCP Terraform, configured in [`terraform/versions.tf`](terraform/versions.tf):

1. Create a free account and an organization, then update `organization` in `versions.tf` if you fork this repo.
2. Authenticate: `terraform login`.
3. In the workspace **Settings → General**, set **Execution Mode** to **Local**. The cluster runs on your machine, so remote runners cannot reach it.

To use local state instead, remove the `cloud {}` block.

### Quick start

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

### Endpoints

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

### Make targets

The Makefile is for macOS, Linux and WSL. On Windows without `make`, use the PowerShell commands in [Quick start](#quick-start) (for cleanup: `cd terraform; terraform destroy`).

| Target | Description |
| --- | --- |
| `make test` | Install dependencies and run `pytest` for the app |
| `make plan` | `terraform init` and `plan`: preview only, changes nothing |
| `make up` | `terraform init` and `apply` (cluster, ingress, monitoring, Argo CD); asks for confirmation |
| `make app` | Build the Docker image, load it into kind, apply manifests, restart the deployment |
| `make down` | `terraform destroy`, removing the cluster and all releases; asks for confirmation |

### Configuration

Terraform variables in [`terraform/variables.tf`](terraform/variables.tf):

| Variable | Default | Description |
| --- | --- | --- |
| `cluster_name` | `platform` | Name of the kind cluster (also set `CLUSTER=` for `make app`) |
| `base_domain` | `localtest.me` | Wildcard domain used for ingress hosts |
| `enable_argocd` | `true` | Install Argo CD |

Example: `terraform apply -var enable_argocd=false`.

### Troubleshooting

- **Ports 80/443 in use**: change `host_port` in the kind config in `terraform/main.tf` (for example 8080) and use `app.localtest.me:8080`. On Windows, find the process with `netstat -ano | findstr ":80 "` (IIS, the "World Wide Web Publishing Service" or Skype are common culprits).
- **Windows: Docker not reachable or `kind` fails to start**: make sure Docker Desktop is running with the WSL 2 backend and has enough memory. Memory is set in `%UserProfile%\.wslconfig` (`[wsl2]` section, `memory=6GB`), then run `wsl --shutdown` and restart Docker Desktop.
- **Windows: `make` not found**: use the PowerShell commands in [Quick start](#quick-start), or run from WSL.
- **Windows: `app.localtest.me` does not resolve**: some corporate DNS or VPN setups block DNS answers pointing to `127.0.0.1`. Add the hosts to `C:\Windows\System32\drivers\etc\hosts` (as administrator): `127.0.0.1 app.localtest.me grafana.localtest.me argocd.localtest.me`.
- **Pods pending or OOMKilled**: increase Docker Desktop memory (6 GB or more recommended).
- **Helm provider error on first apply**: see the `-target` workaround in [Quick start](#quick-start).
- **State lost**: if state is gone, remove the cluster manually with `kind delete cluster --name platform`.

### Cleanup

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
