# TP2 - Déploiement Automatisé, Orchestration et Sécurité Kubernetes

**Auteur :** SAWADOGO Imaane  
**Institut :** 2iE  
**Date :** Avril 2026

## Description du projet

Ce projet TP2 couvre l'automatisation complète du déploiement d'une application containerisée sur Kubernetes avec orchestration, scaling automatique et sécurité minimale.

### Concepts couverts

- **Kubernetes (base + avancé)** : Déploiements, Services, Probes
- **Rolling update / rollback** : Mises à jour sans interruption
- **Scaling** : Horizontal Pod Autoscaler (HPA)
- **Ansible** : Automatisation de l'infrastructure
- **Terraform** : Infrastructure as Code
- **RBAC** : Contrôle d'accès basé sur les rôles
- **Gestion des secrets** : Stockage sécurisé des données sensibles

## Objectif pédagogique

Passer de :
- **Image Docker prête** (TPi)

À :
- **Infrastructure automatisée + application résiliente + sécurité minimale**

### Compréhension clé

Docker seul ne suffit pas. Il faut orchestration + automatisation + sécurité.

## Structure du projet

```
.
├── main.tf                  # Terraform : simulation Minikube
├── variables.tf             # Variables Terraform
├── outputs.tf               # Outputs Terraform
├── deployment.yaml          # Kubernetes : Deployment (3 replicas)
├── service.yaml             # Kubernetes : Service NodePort
├── namespace.yaml           # Kubernetes : Namespace tp2
├── hpa.yaml                 # Kubernetes : Horizontal Pod Autoscaler
├── rbac.yaml                # Kubernetes : ServiceAccount, Role, RoleBinding
├── secret.yaml              # Kubernetes : Secrets encodés en Base64
├── playbook.yml             # Ansible : Installation et déploiement
├── ansible.cfg              # Configuration Ansible
├── inventory.ini            # Inventaire Ansible
├── TEST_GUIDE.md            # Guide de test complet
├── TEST_SCALING_ROLLBACK.ps1 # Script PowerShell de test
├── DASHBOARD_VISUAL.html    # Dashboard interactif pour les captures
└── README.md                # Ce fichier
```

## Étapes de déploiement

### Étape 1 : Terraform

```bash
cd terraform/
terraform init
terraform plan
terraform apply
```

**Concepts :** État souhaité vs état réel

### Étape 2 : Déploiement Kubernetes

```bash
# Application des manifests
kubectl apply -f namespace.yaml
kubectl apply -f rbac.yaml
kubectl apply -f secret.yaml
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
kubectl apply -f hpa.yaml

# Vérification
kubectl get all -n tp2
```

**Concepts :** Deployment, Service, Readiness/Liveness probes, Rolling Update

### Étape 3 : Automatisation Ansible

```bash
ansible-playbook playbook.yml
```

**Concept clé :** Idempotence

### Étape 4 : Sécurité Kubernetes

Les fichiers RBAC et Secret appliquent :
- Role : Permissions limitées
- RoleBinding : Association au ServiceAccount
- Secret : Données sensibles encodées
- ServiceAccount : Identité des pods

**Concept clé :** Moindre privilège

## Tests

### Test de Scaling

```bash
# Scale UP
kubectl scale deployment mon-app-deployment --replicas=5 -n tp2

# Scale DOWN
kubectl scale deployment mon-app-deployment --replicas=2 -n tp2

# HPA
kubectl get hpa -n tp2 -w
```

### Test de Rolling Update & Rollback

```bash
# Rolling Update
kubectl set image deployment/mon-app-deployment mon-app=mon-app-tp1:v2 -n tp2
kubectl rollout status deployment/mon-app-deployment -n tp2

# Rollback
kubectl rollout undo deployment/mon-app-deployment -n tp2
```

### Test d'Auto-healing

```bash
# Supprimer un pod
kubectl delete pod <pod-name> -n tp2

# Observer la recréation
kubectl get pods -n tp2 -w
```

Pour un guide complet, consultez [TEST_GUIDE.md](TEST_GUIDE.md)

## Outils utilisés

| Outil | Version | Rôle |
|-------|---------|------|
| Kubernetes | 1.29.0 | Orchestration |
| Docker | Latest | Containerization |
| Terraform | ~> 1.0 | Infrastructure as Code |
| Ansible | 2.9+ | Automatisation |
| kubectl | 1.29.0 | CLI Kubernetes |

## Prérequis

- Kubernetes cluster (Minikube, Docker Desktop, ou cloud)
- Docker daemon
- kubectl configuré
- Ansible installé (pour l'automatisation)
- Terraform installé (pour l'IaC)

## Commandes rapides

```bash
# Voir l'état du cluster
kubectl get all -n tp2

# Logs d'un pod
kubectl logs -f <pod-name> -n tp2

# Accéder à un pod
kubectl exec -it <pod-name> -n tp2 -- /bin/bash

# Événements du namespace
kubectl get events -n tp2

# Accès au Service
minikube service mon-app-service -n tp2
```

## Points clés à retenir

1. **État souhaité vs réel** : Kubernetes maintient l'état souhaité
2. **Résilience** : Auto-healing et scaling automatique
3. **Déploiement sans interruption** : Rolling Update
4. **Récupération rapide** : Rollback en quelques secondes
5. **Sécurité** : RBAC + Secrets (moindre privilège)
6. **Automatisation** : Tout declaratif (YAML) et idempotent

## Documentation

- [Kubernetes Official Docs](https://kubernetes.io/docs/)
- [Terraform Documentation](https://www.terraform.io/docs)
- [Ansible Documentation](https://docs.ansible.com/)
- [Docker Documentation](https://docs.docker.com/)

## Auteur et Contact

**SAWADOGO Imaane**  
Institut 2iE  
Année 2026

---

**Timestamp :** 2026-04-20  
**Version :** 1.0
