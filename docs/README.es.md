<p align="center">
  <img src="assets/foundations-brick.webp" width="148" alt="Foundations">
</p>

<h1 align="center">FOUNDATIONS · Argo Workflows</h1>

<p align="center">Despliega Argo Workflows con inicio de sesión OIDC, un archivo en PostgreSQL y una GitHub App para acceder a los repositorios.</p>

<p align="center">
  <a href="https://argo-workflows.readthedocs.io/"><img src="https://img.shields.io/badge/Argo_Workflows-v4.0.8-EF7B4D?style=flat-square" alt="Argo Workflows v4.0.8"></a>
  <a href="../deploy/Chart.lock"><img src="https://img.shields.io/badge/Helm_chart-1.0.24-0f1689?style=flat-square" alt="Argo Workflows Helm chart 1.0.24"></a>
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MIT-green?style=flat-square" alt="MIT License"></a>
</p>

<p align="center">
  <a href="../README.md" lang="en">English</a> &nbsp;·&nbsp; <strong>Español</strong> &nbsp;·&nbsp; <a href="README.fr.md" lang="fr">Français</a> &nbsp;·&nbsp; <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a> &nbsp;·&nbsp; <a href="README.zh-CN.md" lang="zh-CN">简体中文</a>
</p>

## Cómo se ejecuta un flujo de trabajo

```mermaid
flowchart TD
    user([Usuario]) -->|HTTPS mediante ALB interno| server[Servidor de Argo]
    server <-->|Inicio de sesión| oidc[Proveedor OIDC]
    server -->|Crear Workflow| api[API de Kubernetes]
    api -->|Eventos de Workflow| controller[Controlador de workflows]
    controller -->|Iniciar tareas| pods[Pods de workflow]
    controller -->|Archivar ejecuciones| db[(PostgreSQL)]
    pods -.->|Acceso opcional mediante GitHub App| github[GitHub]
```

## 1. Configurar Argo

Usa este ejemplo para completar los campos vacíos de [deploy/values.yaml](../deploy/values.yaml).
Mantén los demás valores predeterminados. El ejemplo limita el token de GitHub a un único repositorio, `acme/orders-api`.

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

- **Ingress** — Configura DNS y TLS para el ALB interno. Registra el valor exacto de `redirectUrl` en tu proveedor OIDC.
- **Acceso** — Haz coincidir ambos nombres de grupo con el claim `groups` de OIDC. Los usuarios con el rol runner pueden enviar workflows y leer los logs. Los administradores tienen acceso de administración al espacio de nombres.
- **GitHub** — Instala la App en los repositorios de `release.services`. Concede permisos de escritura para **Contents** y **Pull requests**.

## 2. Configurar los secretos

External Secrets Operator utiliza el ClusterSecretStore `aws-secrets` y el generador `GithubAccessToken`.
Guarda estas tres propiedades en el secreto `argo-workflows` de AWS Secrets Manager.

```text
ARGO_WORKFLOWS_SSO_CLIENT_ID
ARGO_WORKFLOWS_SSO_CLIENT_SECRET
ARGO_WORKFLOWS_GITHUB_APP_PRIVATE_KEY
```

Sincroniza por separado las credenciales de PostgreSQL con el Secret de Kubernetes `db-secret` en el espacio de nombres `argo`.
Debe contener las claves `username` y `password`.

## 3. Instalar Argo Workflows

Usa Helm, [Helmfile](../helmfile.yaml) y el plugin Helm Diff.
Sustituye `my-cluster` por tu contexto de Kubernetes. Ejecuta este comando desde la raíz del repositorio.

```sh
helmfile --kube-context my-cluster apply
```

La primera instalación registra los CRD de Argo y crea la release `argo-workflows` en el espacio de nombres `argo`.
El chart no incluye plantillas de workflow.

## 4. Ejecutar tu primer flujo de trabajo

Guarda [este ejemplo](../deploy/examples/hello.yaml) como `deploy/wf-templates/hello.yaml`. Crea el directorio si es necesario.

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

1. Vuelve a ejecutar el mismo comando de Helmfile para registrar `hello`.
2. Abre la interfaz de Argo en el nombre de host de tu ingress e inicia sesión.
3. Selecciona **Workflow Templates → hello → Submit**. Comprueba que el log del pod muestre `Hello from` seguido del nombre del workflow.

**¿El pod está atascado en Pending?** De forma predeterminada, los pods de workflow requieren un nodo con la etiqueta `intent=temp-node`.
Si tu grupo de nodos utiliza otra etiqueta o taint, actualiza `nodeSelector` y `tolerations` en `argo-workflows.controller.workflowDefaults.spec`.

## Licencia

Este proyecto utiliza la [licencia MIT](../LICENSE).

## Cómo contribuir

Se aceptan pull requests y traducciones de la documentación. Describe el cambio y cómo lo verificaste. Mantén los README traducidos alineados con la versión en inglés y conserva las claves de configuración, los comandos y los ejemplos.

Usa [GitHub Issues](https://github.com/BradleyDavel/foundations-argo-workflows/issues) para informar de errores y solicitar funciones, o [abre un pull request](https://github.com/BradleyDavel/foundations-argo-workflows/pulls).

Para consultas de configuración, usa [GitHub Discussions](https://github.com/BradleyDavel/foundations-argo-workflows/discussions).
