# Guide de Test - TP2 : Orchestration et Sécurité Kubernetes

**Auteur :** SAWADOGO Imaane  
**Institut :** 2iE  
**Date :** 2026  

---

## Table des matières

1. [Prérequis](#prérequis)
2. [Test 1 : Déploiement initial et état du cluster](#test-1--déploiement-initial-et-état-du-cluster)
3. [Test 2 : Suppression de pod et recréation automatique](#test-2--suppression-de-pod-et-recréation-automatique)
4. [Test 3 : Scaling horizontal (HPA et manuel)](#test-3--scaling-horizontal-hpa-et-manuel)
5. [Test 4 : Rolling Update](#test-4--rolling-update)
6. [Test 5 : Rollback](#test-5--rollback)
7. [Test 6 : Vérification RBAC et Secrets](#test-6--vérification-rbac-et-secrets)

---

## Prérequis

Avant de commencer les tests, assurez-vous que :

```bash
# 1. Kubernetes est en cours d'exécution
kubectl cluster-info

# 2. Le namespace tp2 existe
kubectl get namespace tp2

# 3. Les pods sont déployés et prêts
kubectl get pods -n tp2 -w

# 4. Le Service est accessible
kubectl get svc -n tp2

# 5. HPA est configuré
kubectl get hpa -n tp2
```

---

## Test 1 : Déploiement initial et état du cluster

**Objectif :** Vérifier que le déploiement initial fonctionne correctement avec 3 replicas.

### Étapes :

```bash
# 1. Vérifier le Deployment
kubectl get deployment -n tp2 -o wide

# Output attendu :
# NAME                   READY   UP-TO-DATE   AVAILABLE   AGE   CONTAINERS   IMAGES            SELECTOR
# mon-app-deployment     3/3     3            3           15s   mon-app      mon-app-tp1:latest   app=mon-app
```

```bash
# 2. Lister tous les pods
kubectl get pods -n tp2 -o wide

# Output attendu : 3 pods en état Running
# NAME                                READY   STATUS    RESTARTS   AGE   IP               NODE
# mon-app-deployment-<hash1>-abcd1    1/1     Running   0          10s   10.244.0.5       minikube
# mon-app-deployment-<hash1>-efgh2    1/1     Running   0          10s   10.244.0.6       minikube
# mon-app-deployment-<hash1>-ijkl3    1/1     Running   0          10s   10.244.0.7       minikube
```

```bash
# 3. Vérifier les probes (Liveness + Readiness)
kubectl describe pod <pod-name> -n tp2 | grep -A 5 "Liveness\|Readiness"

# Les probes doivent être présentes et actives
```

```bash
# 4. Vérifier le Service
kubectl get svc -n tp2

# Output attendu :
# NAME                TYPE       CLUSTER-IP      EXTERNAL-IP   PORT(S)           AGE
# mon-app-service     NodePort   10.96.xxx.xxx   <none>        80:30080/TCP      5s
```

---

## Test 2 : Suppression de pod et recréation automatique

**Objectif :** Démontrer que Kubernetes recréé automatiquement un pod supprimé (auto-healing).

### Étapes :

```bash
# 1. Obtenir la liste des pods avant suppression
kubectl get pods -n tp2 -o wide

# 2. Noter le nom d'un pod (ex: mon-app-deployment-<hash>-abcd1)

# 3. Supprimer le pod
kubectl delete pod <pod-name> -n tp2

# Output attendu :
# pod "mon-app-deployment-<hash>-abcd1" deleted
```

```bash
# 4. Observer la recréation automatique (en temps réel avec -w)
kubectl get pods -n tp2 -w

# Vous devriez voir :
# - Le pod passe en "Terminating"
# - Un nouveau pod apparaît en "ContainerCreating"
# - Le nouveau pod devient "Running" après ~10-15 secondes
```

```bash
# 5. Vérifier que nous avons toujours 3 pods
kubectl get pods -n tp2

# Output attendu : 3/3 pods Running (avec de nouveaux noms)
```

**Résultat attendu :** Kubernetes recréé le pod automatiquement pour maintenir le nombre de replicas souhaité.

---

## Test 3 : Scaling horizontal (HPA et manuel)

### Test 3a : Scaling manuel

**Objectif :** Augmenter/réduire manuellement le nombre de replicas.

```bash
# 1. Augmenter les replicas de 3 à 5
kubectl scale deployment mon-app-deployment -n tp2 --replicas=5

# Output attendu :
# deployment.apps/mon-app-deployment scaled
```

```bash
# 2. Observer l'augmentation en temps réel
kubectl get pods -n tp2 -w

# Vous verrez :
# - 2 nouveaux pods avec status "Pending" 
# - Puis "ContainerCreating"
# - Puis "Running" après ~15-20 secondes
```

```bash
# 3. Vérifier le Deployment mis à jour
kubectl get deployment mon-app-deployment -n tp2

# Output attendu :
# READY   UP-TO-DATE   AVAILABLE   AGE
# 5/5     5            5           2m
```

```bash
# 4. Réduire à 2 replicas
kubectl scale deployment mon-app-deployment -n tp2 --replicas=2

# Vous verrez 3 pods passer en "Terminating"
```

### Test 3b : Horizontal Pod Autoscaler (HPA)

**Objectif :** Vérifier que HPA scale automatiquement selon la charge CPU/Memory.

```bash
# 1. Vérifier l'état du HPA
kubectl get hpa -n tp2

# Output attendu :
# NAME              REFERENCE                         TARGETS         MINPODS   MAXPODS   REPLICAS   AGE
# mon-app-hpa       Deployment/mon-app-deployment     <unknown>/70%   2         6         3          10s
```

```bash
# 2. Générer de la charge CPU (dans un autre terminal)
# Accéder à un pod et générer du trafic (ex avec ab - Apache Bench)
kubectl run -it --rm load-generator --image=busybox /bin/sh -n tp2
# Dedans : while true; do wget -q -O- http://mon-app-service; done
```

```bash
# 3. Observer le scaling progressif (5-10 min)
kubectl get hpa -n tp2 -w

# Vous devriez voir REPLICAS augmenter progressivement jusqu'à 6
```

```bash
# 4. Arrêter la génération de charge
# Après quelques minutes, REPLICAS devrait redescendre à minReplicas (2)
```

**Résultat attendu :** HPA augmente/réduit les pods selon la charge CPU/Memory.

---

## Test 4 : Rolling Update

**Objectif :** Mettre à jour l'image du Deployment en observant l'absence d'interruption de service.

### Étapes :

```bash
# 1. Vérifier l'image actuelle
kubectl describe deployment mon-app-deployment -n tp2 | grep Image:

# Output attendu :
# Image: mon-app-tp1:latest
```

```bash
# 2. Mettre à jour l'image du Deployment vers une version hypothétique "v2"
kubectl set image deployment/mon-app-deployment \
  mon-app=mon-app-tp1:v2 \
  -n tp2

# Output attendu :
# deployment.apps/mon-app-deployment image updated
```

```bash
# 3. Observer le Rolling Update en direct
kubectl rollout status deployment/mon-app-deployment -n tp2 -w

# Output attendu :
# Waiting for deployment "mon-app-deployment" to rollout
# Waiting for deployment rollout to finish: 1 of 3 updated replicas are available...
# Waiting for deployment rollout to finish: 2 of 3 updated replicas are available...
# deployment "mon-app-deployment" successfully rolled out
# (Après ~30-60 secondes)
```

```bash
# 4. Vérifier les pods mis à jour (observe la colonne IMAGE)
kubectl get pods -n tp2 -o custom-columns=NAME:.metadata.name,IMAGE:.spec.containers[0].image,STATUS:.status.phase

# Output attendu :
# NAME                                            IMAGE               STATUS
# mon-app-deployment-<hash-nouveau>-abcd1        mon-app-tp1:v2      Running
# mon-app-deployment-<hash-nouveau>-efgh2        mon-app-tp1:v2      Running
# mon-app-deployment-<hash-nouveau>-ijkl3        mon-app-tp1:v2      Running
```

```bash
# 5. Vérifier que le Service a continué à fonctionner (pas d'interruption)
# Lancer une boucle de requêtes dans un autre terminal
for i in {1..20}; do echo "$(date): Requête $i"; kubectl exec -it <pod-name> -n tp2 -- curl localhost:80; sleep 1; done

# Résultat attendu : Toutes les requêtes réussissent sans timeout
```

**Résultat attendu :** La mise à jour se fait progressivement sans interruption de service.

---

## Test 5 : Rollback

**Objectif :** Revenir à la version précédente en cas de problème.

### Étapes :

```bash
# 1. Vérifier l'historique des déploiements
kubectl rollout history deployment/mon-app-deployment -n tp2

# Output attendu :
# REVISION  CHANGE-CAUSE
# 1         <none>
# 2         <none>
```

```bash
# 2. Obtenir les détails d'une révision
kubectl rollout history deployment/mon-app-deployment -n tp2 --revision=1

# Output attendu : configuration détaillée de la révision 1
```

```bash
# 3. Rollback vers la révision précédente
kubectl rollout undo deployment/mon-app-deployment -n tp2

# Output attendu :
# deployment.apps/mon-app-deployment rolled back
```

```bash
# 4. Vérifier l'image après rollback
kubectl describe deployment mon-app-deployment -n tp2 | grep Image:

# Output attendu :
# Image: mon-app-tp1:latest (retour à la version antérieure)
```

```bash
# 5. Observer le Rolling Undo en direct
kubectl rollout status deployment/mon-app-deployment -n tp2 -w

# Vous verrez les anciens pods se relancer progressivement
```

```bash
# 6. Vérifier les pods avec la version antérieure
kubectl get pods -n tp2 -o custom-columns=NAME:.metadata.name,IMAGE:.spec.containers[0].image,STATUS:.status.phase
```

**Résultat attendu :** Rollback réussit et tous les pods retrouvent la version précédente.

---

## Test 6 : Vérification RBAC et Secrets

**Objectif :** Vérifier que RBAC applique correctement le moindre privilège et que les secrets sont accessibles.

### Test 6a : RBAC

```bash
# 1. Lister les ServiceAccounts
kubectl get serviceaccounts -n tp2

# Output attendu :
# NAME           SECRETS   AGE
# default        0         2m
# mon-app-sa     0         2m
```

```bash
# 2. Lister les Roles
kubectl get roles -n tp2

# Output attendu :
# NAME                   CREATED AT
# mon-app-role           2026-04-20T...
# tp2-admin-role         2026-04-20T...
```

```bash
# 3. Lister les RoleBindings
kubectl get rolebindings -n tp2

# Output attendu :
# NAME                      ROLE                 AGE
# mon-app-rolebinding       Role/mon-app-role    2m
# tp2-admin-rolebinding     Role/tp2-admin-role  2m
```

```bash
# 4. Vérifier les permissions du ServiceAccount mon-app-sa
kubectl auth can-i get pods -n tp2 --as=system:serviceaccount:tp2:mon-app-sa

# Output attendu : yes
```

```bash
# 5. Vérifier qu'il ne peut PAS créer des Deployments
kubectl auth can-i create deployments -n tp2 --as=system:serviceaccount:tp2:mon-app-sa

# Output attendu : no
```

### Test 6b : Secrets

```bash
# 1. Lister les secrets
kubectl get secrets -n tp2

# Output attendu :
# NAME                  TYPE     DATA   AGE
# mon-app-secret        Opaque   3      2m
# default-token-xxxxx   ...      ...    ...
```

```bash
# 2. Décoder le secret
kubectl get secret mon-app-secret -n tp2 -o jsonpath='{.data.db-password}' | base64 -d

# Output attendu :
# motdepasse_securise
```

```bash
# 3. Vérifier que le pod a accès au secret
kubectl exec -it <pod-name> -n tp2 -- env | grep DB_PASSWORD

# Output attendu :
# DB_PASSWORD=motdepasse_securise
```

**Résultat attendu :** RBAC applique le moindre privilège et les secrets sont correctement gérés.

---

## Captures d'écran attendues

Pour compléter le livrable, voici les captures d'écran à générer :

| Test | Commande | Description |
|------|----------|-------------|
| **Déploiement initial** | `kubectl get all -n tp2` | État initial du cluster |
| **Auto-healing** | `kubectl get pods -n tp2 -w` | Recréation du pod (avant/pendant/après) |
| **Scaling up** | `kubectl get pods -n tp2 -w` | Passage de 3 à 5 pods |
| **Scaling down** | `kubectl get pods -n tp2 -w` | Retour à 2 pods |
| **Rolling Update** | `kubectl rollout status deploy/mon-app-deployment -n tp2` | Progression de la mise à jour |
| **Rollback** | `kubectl rollout undo deploy/mon-app-deployment -n tp2` | Retour à la version antérieure |
| **RBAC** | `kubectl get roles,rolebindings -n tp2` | Vérification des rôles |
| **Secrets** | `kubectl get secrets -n tp2` | Vérification des secrets |

---

## Commandes utiles pour le debugging

```bash
# Logs en temps réel d'un pod
kubectl logs -f <pod-name> -n tp2

# Accéder à un conteneur
kubectl exec -it <pod-name> -n tp2 -- /bin/sh

# Décrire une ressource en détail
kubectl describe pod <pod-name> -n tp2

# Afficher les événements du namespace
kubectl get events -n tp2 -w

# Supprimer toutes les ressources du namespace (attention!)
kubectl delete all -n tp2 --all
```

---

## Résumé des concepts testés

- **Résilience** : Auto-healing (recréation de pods)
- **Scaling** : Augmentation/réduction manuelle et automatique (HPA)
- **Déploiement** : Rolling Update sans interruption de service
- **Récupération** : Rollback rapide en cas d'erreur
- **Sécurité** : RBAC et gestion des secrets (moindre privilège)
- **Observabilité** : Liveness/Readiness probes
- **Automatisation** : Configuration d'infrastructure par code (Terraform, Ansible)

---

**Document généré pour le TP2 - Déploiement automatisé, orchestration et sécurité Kubernetes**
