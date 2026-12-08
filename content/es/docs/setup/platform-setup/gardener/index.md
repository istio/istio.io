---
title: Kubernetes Gardener
description: Instrucciones para configurar un clúster de Gardener para Istio.
weight: 35
aliases:
    - /docs/setup/kubernetes/platform-setup/gardener/
skip_seealso: true
keywords: [platform-setup,kubernetes,gardener,sap]
owner: istio/wg-environments-maintainers
test: no
---

## Puesta en marcha de Gardener {#bootstrapping-gardener}

Para configurar tu propio [Gardener](https://gardener.cloud) para las necesidades de Kubernetes-as-a-Service de tu organización, sigue la
[documentación](https://github.com/gardener/gardener/blob/master/docs/README.md).
Para hacer pruebas, puedes configurar [Gardener en tu laptop](https://github.com/gardener/gardener/blob/master/docs/development/getting_started_locally.md) clonando el repositorio del código fuente y ejecutando simplemente `make kind-up gardener-up` (¡la forma más sencilla de probar Gardener como desarrollador!).

Como alternativa, [`23 Technologies GmbH`](https://23technologies.cloud/) ofrece un servicio de Gardener totalmente gestionado que funciona cómodamente con todos los proveedores de nube soportados e incluye una prueba gratuita: [`Okeanos`](https://okeanos.dev/). Del mismo modo, proveedores de nube como [`STACKIT`](https://stackit.de/), [`B'Nerd`](https://bnerd.com/), [`MetalStack`](https://metalstack.cloud/) y muchos otros usan Gardener como su Kubernetes Engine.

Para saber más sobre el origen de este proyecto de código abierto, lee [Gardener Project Update](https://kubernetes.io/blog/2019/12/02/gardener-project-update/) y [Gardener - The Kubernetes Botanist](https://kubernetes.io/blog/2018/05/17/gardener/) en [`kubernetes.io`](https://kubernetes.io/blog).

[Gardener yourself a Shoot with Istio, custom Domains, and Certificates](https://gardener.cloud/docs/extensions/others/gardener-extension-shoot-cert-service/tutorials/tutorial-custom-domain-with-istio/) es un tutorial detallado para el usuario final de Gardener.

### Instalar y configurar `kubectl` {#install-and-configure-kubectl}

1.  Si ya tienes la CLI `kubectl`, ejecuta `kubectl version --short` para comprobar
    la versión. Necesitas una versión actual que coincida al menos con la versión del clúster
    de Kubernetes que quieres solicitar. Si tu `kubectl` es más antiguo, sigue el
    siguiente paso para instalar una versión más reciente.

1.  [Instala la CLI `kubectl`](https://kubernetes.io/docs/tasks/tools/).

### Acceder a Gardener {#access-gardener}

1.  Crea un proyecto en el dashboard de Gardener. Esto creará básicamente un
    namespace de Kubernetes con el nombre `garden-<my-project>`.

1.  [Configura el acceso a tu proyecto de Gardener](https://gardener.cloud/docs/dashboard/usage/gardener-api/)
    usando un kubeconfig.

    {{< tip >}}
    Puedes omitir este paso si piensas crear tu clúster e interactuar con él usando el dashboard de Gardener y la terminal web integrada; este paso solo es necesario para el acceso programático.
    {{< /tip >}}

    Si todavía no eres el administrador de Gardener, puedes crear un usuario técnico en el dashboard de Gardener:
    ve a la sección "Members" y agrega una service account. Después puedes descargar el kubeconfig de tu proyecto.
    Asegúrate de ejecutar `export KUBECONFIG=garden-my-project.yaml` en tu shell.
    ![Descargar el kubeconfig de Gardener](https://raw.githubusercontent.com/gardener/dashboard/master/docs/images/01-add-service-account.png "descarga del kubeconfig usando una service account")

### Crear un clúster de Kubernetes {#creating-a-kubernetes-cluster}

Puedes crear tu clúster con la CLI `kubectl` proporcionando un archivo yaml
con la especificación del clúster. Puedes encontrar un ejemplo para GCP
[aquí](https://github.com/gardener/gardener/blob/master/example/90-shoot.yaml).
Asegúrate de que el namespace coincida con el de tu proyecto. Luego aplica el
manifiesto preparado del llamado clúster "shoot" con `kubectl`:

{{< text bash >}}
$ kubectl apply --filename my-cluster.yaml
{{< /text >}}

Una alternativa más sencilla es crear el clúster con el asistente de creación
de clústeres del dashboard de Gardener:
![creación del shoot](https://raw.githubusercontent.com/gardener/dashboard/master/docs/images/dashboard-demo.gif "creación del shoot desde el dashboard")

### Configurar `kubectl` para tu clúster {#configure-kubectl-for-your-cluster}

Ahora puedes descargar el kubeconfig de tu clúster recién creado desde el
dashboard de Gardener o mediante la CLI de la siguiente manera:

{{< text bash >}}
$ kubectl --namespace shoot--my-project--my-cluster get secret kubecfg --output jsonpath={.data.kubeconfig} | base64 --decode > my-cluster.yaml
{{< /text >}}

Este archivo kubeconfig tiene acceso completo de administrador a tu clúster.
Para cualquier actividad con el clúster de payload, asegúrate de tener configurado `export KUBECONFIG=my-cluster.yaml`.

## Limpieza {#cleaning-up}

Usa el dashboard de Gardener para eliminar tu clúster, o ejecuta lo siguiente con
`kubectl` apuntando a tu kubeconfig `garden-my-project.yaml`:

{{< text bash >}}
$ kubectl --kubeconfig garden-my-project.yaml --namespace garden--my-project annotate shoot my-cluster confirmation.garden.sapcloud.io/deletion=true
$ kubectl --kubeconfig garden-my-project.yaml --namespace garden--my-project delete shoot my-cluster
{{< /text >}}
