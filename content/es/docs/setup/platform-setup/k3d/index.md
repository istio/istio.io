---
title: k3d
description: Instrucciones para configurar k3d para Istio.
weight: 28
skip_seealso: true
keywords: [platform-setup,kubernetes,k3d,k3s]
owner: istio/wg-environments-maintainers
test: no
---

k3d es un wrapper ligero para ejecutar [k3s](https://github.com/rancher/k3s) (la distribución mínima de Kubernetes de Rancher Lab) en docker.
k3d hace que sea muy fácil crear clústeres de k3s de uno o varios nodos en docker, por ejemplo, para el desarrollo local en Kubernetes.

## Prerrequisitos {#prerequisites}

- Para usar k3d, también necesitarás [instalar docker](https://docs.docker.com/install/).
- Instala la versión más reciente de [k3d](https://k3d.io/v5.4.7/#installation).
- Para interactuar con el clúster de Kubernetes, [kubectl](https://kubernetes.io/docs/tasks/tools/#kubectl)
- (Opcional) [Helm](https://helm.sh/docs/intro/install/) es el gestor de paquetes de Kubernetes

## Instalación {#installation}

1.  Crea un clúster y deshabilita `Traefik` con el siguiente comando:

    {{< text bash >}}
    $ k3d cluster create --api-port 6550 -p '9080:80@loadbalancer' -p '9443:443@loadbalancer' --agents 2 --k3s-arg '--disable=traefik@server:*'
    {{< /text >}}

1.  Para ver la lista de clústeres de k3d, usa el siguiente comando:

    {{< text bash >}}
    $ k3d cluster list
    k3s-default
    {{< /text >}}

1.  Para listar los contextos locales de Kubernetes, usa el siguiente comando.

    {{< text bash >}}
    $ kubectl config get-contexts
    CURRENT   NAME                 CLUSTER              AUTHINFO             NAMESPACE
    *         k3d-k3s-default      k3d-k3s-default      k3d-k3s-default
    {{< /text >}}

    {{< tip >}}
    Se agrega el prefijo `k3d-` a los nombres del contexto y del clúster, por ejemplo: `k3d-k3s-default`
    {{< /tip >}}

1.  Si ejecutas varios clústeres, debes elegir con qué clúster se comunica `kubectl`. Puedes establecer un clúster por defecto
    para `kubectl` configurando el contexto actual en el archivo [kubeconfig de Kubernetes](https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/). Además, puedes ejecutar el siguiente comando
    para establecer el contexto actual de `kubectl`.

    {{< text bash >}}
    $ kubectl config use-context k3d-k3s-default
    Switched to context "k3d-k3s-default".
    {{< /text >}}

## Configurar Istio para k3d {#set-up-istio-for-k3d}

1.  Una vez que hayas terminado de configurar un clúster de k3d, puedes proceder a [instalar Istio con Helm 3](/es/docs/setup/install/helm/) en él.

    {{< text bash >}}
    $ kubectl create namespace istio-system
    $ helm install istio-base istio/base -n istio-system --wait
    $ helm install istiod istio/istiod -n istio-system --wait
    {{< /text >}}

1.  (Opcional) Instala un ingress gateway:

    {{< text bash >}}
    $ helm install istio-ingressgateway istio/gateway -n istio-system --wait
    {{< /text >}}

## Configurar la UI de Dashboard para k3d {#set-up-dashboard-ui-for-k3d}

k3d no tiene una UI de Dashboard integrada como minikube. Pero aun así puedes configurar Dashboard, una UI web de Kubernetes, para ver tu clúster.
Sigue estas instrucciones para configurar Dashboard para k3d.

1.  Para desplegar Dashboard, ejecuta el siguiente comando:

    {{< text bash >}}
    $ helm repo add kubernetes-dashboard https://kubernetes.github.io/dashboard/
    $ helm upgrade --install kubernetes-dashboard kubernetes-dashboard/kubernetes-dashboard --create-namespace --namespace kubernetes-dashboard
    {{< /text >}}

1.  Verifica que Dashboard esté desplegado y en ejecución.

    {{< text bash >}}
    $ kubectl get pod -n kubernetes-dashboard
    NAME                                         READY   STATUS    RESTARTS   AGE
    dashboard-metrics-scraper-8c47d4b5d-dd2ks    1/1     Running   0          25s
    kubernetes-dashboard-67bd8fc546-4xfmm        1/1     Running   0          25s
    {{< /text >}}

1.  Crea un `ServiceAccount` y un `ClusterRoleBinding` para proporcionar acceso de administrador al clúster recién creado.

    {{< text bash >}}
    $ kubectl create serviceaccount -n kubernetes-dashboard admin-user
    $ kubectl create clusterrolebinding -n kubernetes-dashboard admin-user --clusterrole cluster-admin --serviceaccount=kubernetes-dashboard:admin-user
    {{< /text >}}

1.  Para iniciar sesión en tu Dashboard, necesitas un Bearer Token. Usa el siguiente comando para guardar el token en una variable.

    {{< text bash >}}
    $ token=$(kubectl -n kubernetes-dashboard create token admin-user)
    {{< /text >}}

    Muestra el token con el comando `echo` y cópialo para usarlo al iniciar sesión en tu Dashboard.

    {{< text bash >}}
    $ echo $token
    {{< /text >}}

1.  Puedes acceder a tu Dashboard con la herramienta de línea de comandos kubectl ejecutando el siguiente comando:

    {{< text bash >}}
    $ kubectl proxy
    Starting to serve on 127.0.0.1:8001
    {{< /text >}}

    Haz clic en [Kubernetes Dashboard](http://localhost:8001/api/v1/namespaces/kubernetes-dashboard/services/http:kubernetes-dashboard-web:web/proxy/) para
    ver tus despliegues y servicios.

    {{< warning >}}
    Debes guardar tu token en algún lugar; de lo contrario, tendrás que ejecutar el paso número 4 cada vez que necesites un token para iniciar sesión en tu Dashboard.
    {{< /warning >}}

## Desinstalar {#uninstall}

1.  Cuando termines de experimentar y quieras eliminar el clúster existente, usa el siguiente comando:

    {{< text bash >}}
    $ k3d cluster delete k3s-default
    Deleting cluster "k3s-default" ...
    {{< /text >}}
