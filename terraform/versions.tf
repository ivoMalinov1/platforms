terraform {
  required_version = ">= 1.5"

  # State only: the workspace must use Execution mode = Local,
  # since the kind cluster runs on this machine.
  cloud {
    organization = "platforms-hashicorp"
    workspaces {
      name = "platforms-local"
    }
  }

  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "~> 0.6"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.15"
    }
  }
}
