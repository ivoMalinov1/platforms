variable "cluster_name" {
  type    = string
  default = "platform"
}

variable "base_domain" {
  type        = string
  default     = "localtest.me" # resolves to 127.0.0.1, so no /etc/hosts edits
  description = "Wildcard DNS domain used for ingress hosts"
}

variable "enable_argocd" {
  type    = bool
  default = true
}
