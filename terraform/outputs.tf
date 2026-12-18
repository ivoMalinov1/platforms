output "kubeconfig_path" {
  value = kind_cluster.this.kubeconfig_path
}

output "grafana_url" {
  value = "http://grafana.${var.base_domain}"
}

output "app_url" {
  value = "http://app.${var.base_domain}"
}

output "argocd_url" {
  value = var.enable_argocd ? "http://argocd.${var.base_domain}" : null
}
