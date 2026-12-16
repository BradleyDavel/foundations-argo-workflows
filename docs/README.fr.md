<p align="center">
  <img src="assets/foundations-brick.webp" width="148" alt="Foundations">
</p>

<h1 align="center">FOUNDATIONS · Argo Workflows</h1>

<p align="center">Déployez Argo Workflows avec une connexion OIDC, un archivage PostgreSQL et une GitHub App pour accéder aux dépôts.</p>

<p align="center">
  <a href="https://argo-workflows.readthedocs.io/"><img src="https://img.shields.io/badge/Argo_Workflows-v4.0.8-EF7B4D?style=flat-square" alt="Argo Workflows v4.0.8"></a>
  <a href="../deploy/Chart.lock"><img src="https://img.shields.io/badge/Helm_chart-1.0.24-0f1689?style=flat-square" alt="Argo Workflows Helm chart 1.0.24"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-green?style=flat-square" alt="MIT License"></a>
</p>

<p align="center">
  <a href="../README.md" lang="en">English</a> &nbsp;·&nbsp; <a href="README.es.md" lang="es">Español</a> &nbsp;·&nbsp; <strong>Français</strong> &nbsp;·&nbsp; <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a> &nbsp;·&nbsp; <a href="README.zh-CN.md" lang="zh-CN">简体中文</a>
</p>

## Exécution d’un workflow

```mermaid
flowchart TD
    user([Utilisateur]) -->|HTTPS via ALB interne| server[Serveur Argo]
    server <-->|Connexion| oidc[Fournisseur OIDC]
    server -->|Créer un Workflow| api[API Kubernetes]
    api -->|Événements Workflow| controller[Contrôleur de workflows]
    controller -->|Démarrer les tâches| pods[Pods de workflow]
    controller -->|Archiver les exécutions| db[(PostgreSQL)]
    pods -.->|Accès facultatif via GitHub App| github[GitHub]
```

## 1. Configurer Argo

Utilisez cet exemple pour remplir les champs vides de [deploy/values.yaml](../deploy/values.yaml).
Conservez les autres valeurs par défaut. L’exemple limite le jeton GitHub à un seul dépôt, `acme/orders-api`.

```yaml
argo-workflows:
  controller:
    persistence:
      postgresql:
        host: postgres.example.com
        database: workflows
  server:
    ingress:
      hosts: [argo.example.com]
    sso:
      issuer: https://sso.example.com
      redirectUrl: https://argo.example.com/oauth2/callback
      rbac:
        adminGroup: "acme:platform"
        runnerGroup: "acme:developers"

githubApp:
  owner: acme
  appID: "12345"
  installID: "67890"

release:
  services: [orders-api]
```

- **Ingress** — Configurez DNS et TLS pour l’ALB interne. Enregistrez la valeur exacte de `redirectUrl` auprès de votre fournisseur OIDC.
- **Accès** — Faites correspondre les deux noms de groupe à la revendication `groups` d’OIDC. Les utilisateurs du rôle runner peuvent soumettre des workflows et lire les journaux. Les administrateurs disposent d’un accès administrateur à l’espace de noms.
- **GitHub** — Installez l’App sur les dépôts de `release.services`. Accordez les droits d’écriture sur **Contents** et **Pull requests**.

## 2. Configurer les secrets

External Secrets Operator utilise le ClusterSecretStore `aws-secrets` et le générateur `GithubAccessToken`.
Stockez ces trois propriétés dans le secret `argo-workflows` d’AWS Secrets Manager.

```text
ARGO_WORKFLOWS_SSO_CLIENT_ID
ARGO_WORKFLOWS_SSO_CLIENT_SECRET
ARGO_WORKFLOWS_GITHUB_APP_PRIVATE_KEY
```

Synchronisez séparément les identifiants PostgreSQL vers le Secret Kubernetes `db-secret` dans l’espace de noms `argo`.
Il doit contenir les clés `username` et `password`.

## 3. Installer Argo Workflows

Utilisez Helm, [Helmfile](../helmfile.yaml) et le plugin Helm Diff.
Remplacez `my-cluster` par votre contexte Kubernetes. Exécutez cette commande depuis la racine du dépôt.

```sh
helmfile --kube-context my-cluster apply
```

La première installation enregistre les CRD Argo et crée la release `argo-workflows` dans l’espace de noms `argo`.
Le chart ne contient aucun modèle de workflow.

## 4. Exécuter votre premier workflow

Enregistrez [cet exemple](../deploy/examples/hello.yaml) dans `deploy/wf-templates/hello.yaml`. Créez le répertoire si nécessaire.

```yaml
apiVersion: argoproj.io/v1alpha1
kind: WorkflowTemplate
metadata:
  name: hello
spec:
  serviceAccountName: argo-workflow
  entrypoint: greet
  templates:
    - name: greet
      container:
        image: busybox:1.37
        command: [echo]
        args: ["Hello from {{workflow.name}}"]
```

1. Exécutez à nouveau la même commande Helmfile pour enregistrer `hello`.
2. Ouvrez l’interface Argo à l’adresse de votre ingress et connectez-vous.
3. Sélectionnez **Workflow Templates → hello → Submit**. Vérifiez que le journal du pod affiche `Hello from` suivi du nom du workflow.

**Le pod reste en état Pending ?** Par défaut, les pods de workflow nécessitent un nœud portant le label `intent=temp-node`.
Si votre groupe de nœuds utilise un autre label ou taint, modifiez `nodeSelector` et `tolerations` sous `argo-workflows.controller.workflowDefaults.spec`.

## Licence

Ce projet utilise la [licence MIT](../LICENSE).

## Contribuer

Les pull requests et les traductions de la documentation sont les bienvenues. Décrivez le changement et sa vérification. Gardez les README traduits alignés sur la version anglaise et préservez les clés de configuration, les commandes et les exemples.

Utilisez [GitHub Issues](https://github.com/BradleyDavel/foundations-argo-workflows/issues) pour signaler un bug ou proposer une fonctionnalité, ou [ouvrez une pull request](https://github.com/BradleyDavel/foundations-argo-workflows/pulls).

Posez vos questions de configuration dans [GitHub Discussions](https://github.com/BradleyDavel/foundations-argo-workflows/discussions).
