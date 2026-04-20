output "cluster_name" {
  description = "Nom du cluster Kubernetes local"
  value       = "minikube"
}

output "kubeconfig_path" {
  description = "Chemin vers le fichier kubeconfig genere"
  value       = local_file.kubeconfig_placeholder.filename
}

output "deployment_namespace" {
  description = "Namespace dans lequel l application sera deployee"
  value       = var.namespace
}

output "app_replicas" {
  description = "Nombre de replicas configures pour l application"
  value       = var.replicas
}
