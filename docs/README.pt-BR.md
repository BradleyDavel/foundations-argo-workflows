<p align="center">
  <img src="assets/foundations-brick.webp" width="148" alt="Foundations">
</p>

<h1 align="center">FOUNDATIONS · Argo Workflows</h1>

<p align="center">Implante o Argo Workflows com login OIDC, arquivamento no PostgreSQL e um GitHub App para acessar os repositórios.</p>

<p align="center">
  <a href="https://argo-workflows.readthedocs.io/"><img src="https://img.shields.io/badge/Argo_Workflows-v4.1.8-EF7B4D?style=flat-square" alt="Argo Workflows v4.1.8"></a>
  <a href="../deploy/Chart.lock"><img src="https://img.shields.io/badge/Helm_chart-2.0.22-0f1689?style=flat-square" alt="Argo Workflows Helm chart 2.0.22"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-green?style=flat-square" alt="MIT License"></a>
</p>

<p align="center">
  <a href="../README.md" lang="en">English</a> &nbsp;·&nbsp; <a href="README.es.md" lang="es">Español</a> &nbsp;·&nbsp; <a href="README.fr.md" lang="fr">Français</a> &nbsp;·&nbsp; <strong>Português (Brasil)</strong> &nbsp;·&nbsp; <a href="README.zh-CN.md" lang="zh-CN">简体中文</a>
</p>

## Como um workflow é executado

```mermaid
flowchart TD
    user([Usuário]) -->|HTTPS via ALB interno| server[Servidor Argo]
    server <-->|Login| oidc[Provedor OIDC]
    server -->|Criar Workflow| api[API do Kubernetes]
    api -->|Eventos de Workflow| controller[Controlador de workflows]
    controller -->|Iniciar tarefas| pods[Pods de workflow]
    controller -->|Arquivar execuções| db[(PostgreSQL)]
    pods -.->|Acesso opcional via GitHub App| github[GitHub]
```

## 1. Configurar o Argo

Use este exemplo para preencher os campos vazios de [deploy/values.yaml](../deploy/values.yaml).
Mantenha os demais valores padrão. O exemplo limita o token do GitHub a um único repositório, `acme/orders-api`.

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

- **Ingress** — Configure DNS e TLS para o ALB interno. Registre o valor exato de `redirectUrl` no seu provedor OIDC.
- **Acesso** — Faça os dois nomes de grupo corresponderem à claim `groups` do OIDC. Usuários com o papel runner podem submeter workflows e ler logs. Administradores têm acesso administrativo ao namespace.
- **GitHub** — Instale o App nos repositórios de `release.services`. Conceda acesso de escrita a **Contents** e **Pull requests**.

## 2. Configurar os secrets

O External Secrets Operator usa o ClusterSecretStore `aws-secrets` e o gerador `GithubAccessToken`.
Armazene estas três propriedades no secret `argo-workflows` do AWS Secrets Manager.

```text
ARGO_WORKFLOWS_SSO_CLIENT_ID
ARGO_WORKFLOWS_SSO_CLIENT_SECRET
ARGO_WORKFLOWS_GITHUB_APP_PRIVATE_KEY
```

Sincronize separadamente as credenciais do PostgreSQL com o Secret do Kubernetes `db-secret` no namespace `argo`.
Ele precisa das chaves `username` e `password`.

## 3. Instalar o Argo Workflows

Use Helm, [Helmfile](../helmfile.yaml) e o plugin Helm Diff.
Substitua `my-cluster` pelo seu contexto do Kubernetes. Execute este comando na raiz do repositório.

```sh
helmfile --kube-context my-cluster apply
```

A primeira instalação registra os CRDs do Argo e cria a release `argo-workflows` no namespace `argo`.
O chart não inclui templates de workflow.

## 4. Executar seu primeiro workflow

Salve [este exemplo](../deploy/examples/hello.yaml) como `deploy/wf-templates/hello.yaml`. Crie o diretório se necessário.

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

1. Execute novamente o mesmo comando do Helmfile para registrar `hello`.
2. Abra a interface do Argo no hostname do seu ingress e faça login.
3. Selecione **Workflow Templates → hello → Submit**. Confira se o log do pod mostra `Hello from` seguido do nome do workflow.

**O pod ficou em Pending?** Por padrão, os pods de workflow exigem um nó com o label `intent=temp-node`.
Se o seu grupo de nós usa outro label ou taint, atualize `nodeSelector` e `tolerations` em `argo-workflows.controller.workflowDefaults.spec`.

## Licença

Este projeto usa a [licença MIT](../LICENSE).

## Como contribuir

Pull requests e traduções da documentação são bem-vindos. Descreva a alteração e como você a verificou. Mantenha os READMEs traduzidos alinhados com a versão em inglês e preserve as chaves de configuração, os comandos e os exemplos.

Use [GitHub Issues](https://github.com/BradleyDavel/foundations-argo-workflows/issues) para relatar bugs e solicitar funcionalidades, ou [abra um pull request](https://github.com/BradleyDavel/foundations-argo-workflows/pulls).

Tire dúvidas sobre a configuração no [GitHub Discussions](https://github.com/BradleyDavel/foundations-argo-workflows/discussions).
