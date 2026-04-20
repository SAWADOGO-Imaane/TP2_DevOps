variable "namespace" {
  description = "Namespace Kubernetes pour le deploiement du TP2"
  type        = string
  default     = "tp2"
}

variable "replicas" {
  description = "Nombre de replicas pour le deploiement de l application"
  type        = number
  default     = 3
}

variable "app_image" {
  description = "Image Docker de l application issue du TP1"
  type        = string
  default     = "mon-app-tp1:latest"
}

variable "environment" {
  description = "Environnement cible (dev, staging, prod)"
  type        = string
  default     = "dev"
}
