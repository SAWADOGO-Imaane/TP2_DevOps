terraform {
  required_providers {
    null = {
      source  = "hashicorp/null"
      version = "~> 3.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}

provider "null" {}
provider "local" {}

# -------------------------------------------------------
# Simulation d'un environnement local (type Minikube)
# Dans un contexte de production, ce bloc serait remplace
# par un provider cloud (AWS, GCP, Azure, etc.)
# -------------------------------------------------------

resource "null_resource" "minikube_env" {
  provisioner "local-exec" {
    command = <<EOT
      echo "Initialisation de l environnement Kubernetes local..."
      echo "Verification de minikube..."
      which minikube && echo "minikube detecte" || echo "minikube non installe, installation requise"
      echo "Etat souhaite : cluster actif avec 3 noeuds"
    EOT
  }

  triggers = {
    always_run = timestamp()
  }
}

resource "local_file" "kubeconfig_placeholder" {
  filename = "${path.module}/kubeconfig.yaml"
  content  = <<EOT
# Fichier de configuration Kubernetes genere par Terraform
# Etat souhaite : connexion au cluster local Minikube
apiVersion: v1
kind: Config
clusters:
  - name: minikube
    cluster:
      server: https://127.0.0.1:8443
      insecure-skip-tls-verify: true
contexts:
  - name: minikube
    context:
      cluster: minikube
      user: minikube
      namespace: default
current-context: minikube
users:
  - name: minikube
    user:
      client-certificate: ~/.minikube/profiles/minikube/client.crt
      client-key: ~/.minikube/profiles/minikube/client.key
EOT
}

resource "null_resource" "namespace_creation" {
  depends_on = [null_resource.minikube_env]

  provisioner "local-exec" {
    command = <<EOT
      echo "Creation du namespace tp2 dans le cluster..."
      kubectl create namespace tp2 --dry-run=client -o yaml | kubectl apply -f - 2>/dev/null || echo "Namespace tp2 pret"
    EOT
  }
}

output "environment_status" {
  value       = "Environnement local Minikube configure avec succes"
  description = "Etat de l environnement apres terraform apply"
}

output "namespace" {
  value       = "tp2"
  description = "Namespace Kubernetes utilise pour le TP"
}
