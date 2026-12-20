<p align="center">
  <img src="docs/assets/foundations-brick.webp" width="148" alt="Foundations">
</p>

<h1 align="center">FOUNDATIONS · Argo Workflows</h1>

<p align="center">Deploy Argo Workflows with OIDC sign-in, a PostgreSQL archive and a GitHub App for repository access.</p>

<p align="center">
  <a href="https://argo-workflows.readthedocs.io/"><img src="https://img.shields.io/badge/Argo_Workflows-v4.1.8-EF7B4D?style=flat-square" alt="Argo Workflows v4.1.8"></a>
  <a href="deploy/Chart.lock"><img src="https://img.shields.io/badge/Helm_chart-2.0.22-0f1689?style=flat-square" alt="Argo Workflows Helm chart 2.0.22"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-green?style=flat-square" alt="MIT License"></a>
</p>

<p align="center">
  <strong>English</strong> &nbsp;·&nbsp; <a href="docs/README.es.md" lang="es">Español</a> &nbsp;·&nbsp; <a href="docs/README.fr.md" lang="fr">Français</a> &nbsp;·&nbsp; <a href="docs/README.pt-BR.md" lang="pt-BR">Português (Brasil)</a> &nbsp;·&nbsp; <a href="docs/README.zh-CN.md" lang="zh-CN">简体中文</a>
</p>

## How a workflow runs

```mermaid
flowchart TD
    user([User]) -->|HTTPS via internal ALB| server[Argo Server]
    server <-->|Sign in| oidc[OIDC provider]
    server -->|Create Workflow| api[Kubernetes API]
    api -->|Workflow events| controller[Workflow Controller]
    controller -->|Start tasks| pods[Workflow pods]
    controller -->|Archive runs| db[(PostgreSQL)]
    pods -.->|Optional GitHub App access| github[GitHub]
```

## 1. Configure Argo

Use this example to fill in the blank fields in [deploy/values.yaml](deploy/values.yaml).
Keep the other defaults. The example scopes the GitHub token to one repository, `acme/orders-api`.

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

- **Ingress** — Configure DNS and TLS for the internal ALB. Register the exact `redirectUrl` with your OIDC provider.
- **Access** — Match both group names to the OIDC `groups` claim. Runners can submit workflows and read logs. Admins have namespace admin access.
- **GitHub** — Install the App on the repositories in `release.services`. Grant write access to **Contents** and **Pull requests**.

## 2. Set up secrets

External Secrets Operator uses the `aws-secrets` ClusterSecretStore and the `GithubAccessToken` generator.
Store these three properties in the `argo-workflows` secret in AWS Secrets Manager.

```text
ARGO_WORKFLOWS_SSO_CLIENT_ID
ARGO_WORKFLOWS_SSO_CLIENT_SECRET
ARGO_WORKFLOWS_GITHUB_APP_PRIVATE_KEY
```

Sync the PostgreSQL credentials separately to the Kubernetes Secret `db-secret` in the `argo` namespace.
It needs the keys `username` and `password`.

## 3. Install Argo Workflows

Use Helm, [Helmfile](helmfile.yaml) and the Helm Diff plugin.
Replace `my-cluster` with your Kubernetes context. Run this command from the repository root.

```sh
helmfile --kube-context my-cluster apply
```

The first install registers the Argo CRDs and creates the `argo-workflows` release in the `argo` namespace.
The chart ships without workflow templates.

## 4. Run your first workflow

Save [this example](deploy/examples/hello.yaml) as `deploy/wf-templates/hello.yaml`. Create the directory if needed.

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

1. Run the same Helmfile command again to register `hello`.
2. Open the Argo UI at your ingress hostname and sign in.
3. Select **Workflow Templates → hello → Submit**. Check the pod log for `Hello from` followed by the workflow name.

**Pod stuck in Pending?** Workflow pods require a node labelled `intent=temp-node` by default.
If your pool uses a different label or taint, update `nodeSelector` and `tolerations` under `argo-workflows.controller.workflowDefaults.spec`.

## Upgrade from Argo Workflows 4.0

The controller, server and CRD installer are pinned to v4.1.8. Review the
[upstream upgrade notes](https://argo-workflows.readthedocs.io/en/latest/upgrading/)
before syncing. Existing SSO users need to sign in again after the upgrade.

## License

This project uses the [MIT License](LICENSE).

## Contributing

Pull requests and documentation translations are welcome. Describe the change and how you verified it. Keep the translated READMEs aligned with the English version and preserve configuration keys, commands and examples.

Use [GitHub Issues](https://github.com/BradleyDavel/foundations-argo-workflows/issues) for bug reports and feature requests, or [open a pull request](https://github.com/BradleyDavel/foundations-argo-workflows/pulls).

Ask setup questions in [GitHub Discussions](https://github.com/BradleyDavel/foundations-argo-workflows/discussions).
