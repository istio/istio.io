---
title: kind
description: Instrucciones para configurar kind para Istio.
weight: 30
skip_seealso: true
keywords: [platform-setup,kubernetes,kind]
owner: istio/wg-environments-maintainers
test: no
---

[kind](https://kind.sigs.k8s.io/) es una herramienta para ejecutar clústeres de Kubernetes locales usando contenedores de Docker como `nodes`.
kind se diseñó principalmente para probar el propio Kubernetes, pero se puede usar para el desarrollo local o para CI.
Sigue estas instrucciones para preparar un clúster de kind para la instalación de Istio.

## Prerrequisitos {#prerequisites}

- Usa la versión más reciente de Go.
- Para usar kind, también necesitarás [instalar docker](https://docs.docker.com/install/).
- Instala la versión más reciente de [kind](https://kind.sigs.k8s.io/docs/user/quick-start/).
- Aumenta el [límite de memoria](/es/docs/setup/platform-setup/docker/) de Docker.

## Pasos de instalación {#installation-steps}

1.  Crea un clúster con el siguiente comando:

    {{< text bash >}}
    $ kind create cluster --name istio-testing
    {{< /text >}}

    `--name` se usa para asignar un nombre específico al clúster. Por defecto, el clúster recibirá el nombre "kind".

1.  Para ver la lista de clústeres de kind, usa el siguiente comando:

    {{< text bash >}}
    $ kind get clusters
    istio-testing
    {{< /text >}}

1.  Para listar los contextos locales de Kubernetes, usa el siguiente comando.

    {{< text bash >}}
    $ kubectl config get-contexts
    CURRENT   NAME                 CLUSTER              AUTHINFO             NAMESPACE
    *         kind-istio-testing   kind-istio-testing   kind-istio-testing
              minikube             minikube             minikube
    {{< /text >}}

    {{< tip >}}
    Se agrega el prefijo `kind` a los nombres del contexto y del clúster, por ejemplo: `kind-istio-testing`
    {{< /tip >}}

1.  Si ejecutas varios clústeres, debes elegir con qué clúster se comunica `kubectl`. Puedes establecer un clúster por defecto
    para `kubectl` configurando el contexto actual en el archivo [kubeconfig de Kubernetes](https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/). Además, puedes ejecutar el siguiente comando
    para establecer el contexto actual de `kubectl`.

    {{< text bash >}}
    $ kubectl config use-context kind-istio-testing
    Switched to context "kind-istio-testing".
    {{< /text >}}

    Una vez que hayas terminado de configurar un clúster de kind, puedes proceder a [instalar Istio](/es/docs/setup/additional-setup/download-istio-release/)
    en él.

1.  Cuando termines de experimentar y quieras eliminar el clúster existente, usa el siguiente comando:

    {{< text bash >}}
    $ kind delete cluster --name istio-testing
    Deleting cluster "istio-testing" ...
    {{< /text >}}

## Configurar un LoadBalancer para kind {#setup-loadbalancer-for-kind}

kind no tiene ninguna forma integrada de proporcionar direcciones IP a tus servicios de tipo `Loadbalancer`; para garantizar la asignación de direcciones IP a los Services de `Gateway`, consulta [esta guía](https://kind.sigs.k8s.io/docs/user/loadbalancer/) para obtener más información.

## Configurar la UI de Dashboard para kind {#setup-dashboard-ui-for-kind}

kind no tiene una UI de Dashboard integrada como minikube. Pero aun así puedes configurar Dashboard, una UI web de Kubernetes, para ver tu clúster.
Sigue estas instrucciones para configurar Dashboard para kind.

1.  Para desplegar Dashboard, ejecuta el siguiente comando:

    {{< text bash >}}
    $ kubectl apply -f https://raw.githubusercontent.com/kubernetes/dashboard/v2.7.0/aio/deploy/recommended.yaml
    {{< /text >}}

1.  Verifica que Dashboard esté desplegado y en ejecución.

    {{< text bash >}}
    $ kubectl get pod -n kubernetes-dashboard
    NAME                                         READY   STATUS    RESTARTS   AGE
    dashboard-metrics-scraper-76585494d8-zdb66   1/1     Running   0          39s
    kubernetes-dashboard-b7ffbc8cb-zl8zg         1/1     Running   0          39s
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

    Haz clic en [Kubernetes Dashboard](http://localhost:8001/api/v1/namespaces/kubernetes-dashboard/services/https:kubernetes-dashboard:/proxy/) para
    ver tus despliegues y servicios.

    {{< warning >}}
    Debes guardar tu token en algún lugar; de lo contrario, tendrás que ejecutar el paso número 4 cada vez que necesites un token para iniciar sesión en tu Dashboard.
    {{< /warning >}}
