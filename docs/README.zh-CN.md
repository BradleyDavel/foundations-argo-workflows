<p align="center">
  <img src="assets/foundations-brick.webp" width="148" alt="Foundations">
</p>

<h1 align="center">FOUNDATIONS · Argo Workflows</h1>

<p align="center">部署 Argo Workflows，集成 OIDC 登录、PostgreSQL 工作流归档，以及用于访问仓库的 GitHub App。</p>

<p align="center">
  <a href="https://argo-workflows.readthedocs.io/"><img src="https://img.shields.io/badge/Argo_Workflows-v4.1.8-EF7B4D?style=flat-square" alt="Argo Workflows v4.1.8"></a>
  <a href="../deploy/Chart.lock"><img src="https://img.shields.io/badge/Helm_chart-2.0.22-0f1689?style=flat-square" alt="Argo Workflows Helm chart 2.0.22"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-green?style=flat-square" alt="MIT License"></a>
</p>

<p align="center">
  <a href="../README.md" lang="en">English</a> &nbsp;·&nbsp; <a href="README.es.md" lang="es">Español</a> &nbsp;·&nbsp; <a href="README.fr.md" lang="fr">Français</a> &nbsp;·&nbsp; <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a> &nbsp;·&nbsp; <strong>简体中文</strong>
</p>

## 工作流如何运行

```mermaid
flowchart TD
    user([用户]) -->|通过内部 ALB 使用 HTTPS| server[Argo 服务器]
    server <-->|登录| oidc[OIDC 提供商]
    server -->|创建 Workflow| api[Kubernetes API]
    api -->|Workflow 事件| controller[工作流控制器]
    controller -->|启动任务| pods[工作流 Pod]
    controller -->|归档运行记录| db[(PostgreSQL)]
    pods -.->|可选的 GitHub App 访问| github[GitHub]
```

## 1. 配置 Argo

参照以下示例，填写 [deploy/values.yaml](../deploy/values.yaml) 中的空白字段。
其余配置保持默认值。此示例将 GitHub 令牌的访问范围限制为单个仓库 `acme/orders-api`。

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

- **Ingress** — 为内部 ALB 配置 DNS 和 TLS。在 OIDC 提供商中注册与 `redirectUrl` 完全一致的回调地址。
- **访问权限** — 将两个组名分别设置为 OIDC `groups` 声明中的对应值。runner 角色的用户可以提交工作流并读取日志；管理员拥有命名空间管理权限。
- **GitHub** — 在 `release.services` 列出的仓库中安装 App，并授予 **Contents** 和 **Pull requests** 写入权限。

## 2. 配置密钥

External Secrets Operator 使用 `aws-secrets` ClusterSecretStore 和 `GithubAccessToken` 生成器。
在 AWS Secrets Manager 的 `argo-workflows` 密钥中保存以下三个属性。

```text
ARGO_WORKFLOWS_SSO_CLIENT_ID
ARGO_WORKFLOWS_SSO_CLIENT_SECRET
ARGO_WORKFLOWS_GITHUB_APP_PRIVATE_KEY
```

将 PostgreSQL 凭据单独同步到 `argo` 命名空间中的 Kubernetes Secret `db-secret`。
该 Secret 必须包含 `username` 和 `password` 两个键。

## 3. 安装 Argo Workflows

使用 Helm、[Helmfile](../helmfile.yaml) 和 Helm Diff 插件。
将 `my-cluster` 替换为你的 Kubernetes 上下文，并在仓库根目录运行以下命令。

```sh
helmfile --kube-context my-cluster apply
```

首次安装会注册 Argo CRD，并在 `argo` 命名空间中创建名为 `argo-workflows` 的 release。
此 chart 默认不包含工作流模板。

## 4. 运行第一个工作流

将[以下示例](../deploy/examples/hello.yaml)保存为 `deploy/wf-templates/hello.yaml`。如果目录不存在，请先创建。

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

1. 再次运行相同的 Helmfile 命令以注册 `hello`。
2. 使用 ingress 主机名打开 Argo 界面并登录。
3. 选择 **Workflow Templates → hello → Submit**。检查 Pod 日志，确认其中包含 `Hello from` 及其后的工作流名称。

**Pod 一直处于 Pending 状态？** 默认情况下，工作流 Pod 需要调度到带有 `intent=temp-node` 标签的节点。
如果你的节点池使用其他标签或污点，请更新 `argo-workflows.controller.workflowDefaults.spec` 下的 `nodeSelector` 和 `tolerations`。

## 许可证

本项目采用 [MIT 许可证](../LICENSE)。

## 参与贡献

欢迎提交 pull request 和文档翻译。请说明改动内容及验证方式。翻译版 README 应与英文版保持一致，并保留配置键、命令和示例。

请通过 [GitHub Issues](https://github.com/BradleyDavel/foundations-argo-workflows/issues) 报告问题或提出功能需求，也可以[提交 pull request](https://github.com/BradleyDavel/foundations-argo-workflows/pulls)。

如有配置问题，请在 [GitHub Discussions](https://github.com/BradleyDavel/foundations-argo-workflows/discussions) 中提问。
