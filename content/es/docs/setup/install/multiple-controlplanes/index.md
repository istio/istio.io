---
title: Instalar varios control planes de Istio en un solo clúster
description: Instala varios control planes de Istio en un solo clúster usando revisiones y discoverySelectors.
weight: 55
keywords: [multiple,control,istiod,local]
owner: istio/wg-environments-maintainers
test: yes
---

{{< boilerplate experimental-feature-warning >}}

Esta guía te lleva paso a paso por el proceso de instalar varios control planes de Istio en un solo clúster y, luego, te muestra una forma de limitar el alcance de los workloads a control planes específicos. Este modelo de despliegue tiene un único control plane de Kubernetes con varios control planes y meshes de Istio. La separación entre los meshes la proporcionan los namespaces y el RBAC de Kubernetes.

{{< image width="90%"
    link="single-cluster-multiple-istiods.svg"
    caption="Varios meshes en un solo clúster"
    >}}

Con `discoverySelectors`, puedes limitar el alcance de los recursos de Kubernetes de un clúster a namespaces específicos gestionados por un control plane de Istio. Esto incluye los recursos personalizados de Istio (por ejemplo, Gateway, VirtualService, DestinationRule, etc.) que se usan para configurar el mesh. Además, `discoverySelectors` se puede usar para configurar qué namespaces deben incluir el config map `istio-ca-root-cert` de un control plane de Istio concreto. En conjunto, estas funciones permiten a los operadores del mesh especificar los namespaces de un control plane determinado, lo que habilita una soft multi-tenancy para varios meshes, basada en los límites de uno o más namespaces. Esta guía usa `discoverySelectors`, junto con la capacidad de revisiones de Istio, para demostrar cómo se pueden desplegar dos meshes en un solo clúster, cada uno trabajando con un subconjunto de los recursos del clúster con el alcance adecuado.

## Antes de empezar {#before-you-begin}

Esta guía requiere que tengas un clúster de Kubernetes con cualquiera de las
[versiones de Kubernetes soportadas:](/es/docs/releases/supported-releases#support-status-of-istio-releases) {{< supported_kubernetes_versions >}}.

Este clúster alojará dos control planes instalados en dos namespaces del sistema distintos. Los workloads de las aplicaciones del mesh se ejecutarán en varios namespaces específicos de cada aplicación, y cada namespace estará asociado a uno u otro control plane según la configuración de la revisión y de los discovery selectors.

## Configuración del clúster {#cluster-configuration}

### Desplegar varios control planes {#deploying-multiple-control-planes}

Para desplegar varios control planes de Istio en un solo clúster, puedes usar un namespace del sistema distinto para cada control plane.
Luego, las revisiones de Istio y `discoverySelectors` se usan para limitar el alcance de los recursos y workloads que gestiona cada control plane.

1. Crea el primer namespace del sistema, `usergroup-1`, y despliega istiod en él:

    {{< text bash >}}
    $ kubectl create ns usergroup-1
    $ kubectl label ns usergroup-1 usergroup=usergroup-1
    $ istioctl install -y -f - <<EOF
    apiVersion: install.istio.io/v1alpha1
    kind: IstioOperator
    metadata:
      namespace: usergroup-1
    spec:
      profile: minimal
      revision: usergroup-1
      meshConfig:
        discoverySelectors:
          - matchLabels:
              usergroup: usergroup-1
      values:
        global:
          istioNamespace: usergroup-1
    EOF
    {{< /text >}}

1. Crea el segundo namespace del sistema, `usergroup-2`, y despliega istiod en él:

    {{< text bash >}}
    $ kubectl create ns usergroup-2
    $ kubectl label ns usergroup-2 usergroup=usergroup-2
    $ istioctl install -y -f - <<EOF
    apiVersion: install.istio.io/v1alpha1
    kind: IstioOperator
    metadata:
      namespace: usergroup-2
    spec:
      profile: minimal
      revision: usergroup-2
      meshConfig:
        discoverySelectors:
          - matchLabels:
              usergroup: usergroup-2
      values:
        global:
          istioNamespace: usergroup-2
    EOF
    {{< /text >}}

1. Despliega una política para que los workloads del namespace `usergroup-1` solo acepten tráfico con TLS mutuo:

    {{< text bash >}}
    $ kubectl apply -f - <<EOF
    apiVersion: security.istio.io/v1
    kind: PeerAuthentication
    metadata:
      name: "usergroup-1-peerauth"
      namespace: "usergroup-1"
    spec:
      mtls:
        mode: STRICT
    EOF
    {{< /text >}}

1. Despliega una política para que los workloads del namespace `usergroup-2` solo acepten tráfico con TLS mutuo:

    {{< text bash >}}
    $ kubectl apply -f - <<EOF
    apiVersion: security.istio.io/v1
    kind: PeerAuthentication
    metadata:
      name: "usergroup-2-peerauth"
      namespace: "usergroup-2"
    spec:
      mtls:
        mode: STRICT
    EOF
    {{< /text >}}

### Verificar la creación de varios control planes {#verify-the-multiple-control-plane-creation}

1. Revisa las etiquetas de los namespaces del sistema de cada control plane:

    {{< text bash >}}
    $ kubectl get ns usergroup-1 usergroup-2 --show-labels
    NAME              STATUS   AGE     LABELS
    usergroup-1       Active   13m     kubernetes.io/metadata.name=usergroup-1,usergroup=usergroup-1
    usergroup-2       Active   12m     kubernetes.io/metadata.name=usergroup-2,usergroup=usergroup-2
    {{< /text >}}

1. Verifica que los control planes estén desplegados y en ejecución:

    {{< text bash >}}
    $ kubectl get pods -n usergroup-1
    NAMESPACE     NAME                                     READY   STATUS    RESTARTS         AGE
    usergroup-1   istiod-usergroup-1-5ccc849b5f-wnqd6      1/1     Running   0                12m
    {{< /text >}}

    {{< text bash >}}
    $ kubectl get pods -n usergroup-2
    NAMESPACE     NAME                                     READY   STATUS    RESTARTS         AGE
    usergroup-2   istiod-usergroup-2-658d6458f7-slpd9      1/1     Running   0                12m
    {{< /text >}}

    Verás que se crea un deployment de istiod por cada grupo de usuarios en los namespaces especificados.

1. Ejecuta los siguientes comandos para listar los webhooks instalados:

    {{< text bash >}}
    $ kubectl get validatingwebhookconfiguration
    NAME                                      WEBHOOKS   AGE
    istio-validator-usergroup-1-usergroup-1   1          18m
    istio-validator-usergroup-2-usergroup-2   1          18m
    istiod-default-validator                  1          18m
    {{< /text >}}

    {{< text bash >}}
    $ kubectl get mutatingwebhookconfiguration
    NAME                                             WEBHOOKS   AGE
    istio-revision-tag-default-usergroup-1           4          18m
    istio-sidecar-injector-usergroup-1-usergroup-1   2          19m
    istio-sidecar-injector-usergroup-2-usergroup-2   2          18m
    {{< /text >}}

    Ten en cuenta que la salida incluye `istiod-default-validator` e `istio-revision-tag-default-usergroup-1`, que son las configuraciones de webhook por defecto que se usan para gestionar las solicitudes provenientes de recursos que no están asociados a ninguna revisión. En un entorno con el alcance totalmente delimitado, donde cada control plane está asociado a sus recursos mediante el etiquetado adecuado de los namespaces, estas configuraciones de webhook por defecto no son necesarias. Nunca deberían invocarse.

### Desplegar los workloads de las aplicaciones por grupo de usuarios {#deploy-application-workloads-per-usergroup}

1.  Crea tres namespaces de aplicación:

    {{< text bash >}}
    $ kubectl create ns app-ns-1
    $ kubectl create ns app-ns-2
    $ kubectl create ns app-ns-3
    {{< /text >}}

1.  Etiqueta cada namespace para asociarlo con su control plane correspondiente:

    {{< text bash >}}
    $ kubectl label ns app-ns-1 usergroup=usergroup-1 istio.io/rev=usergroup-1
    $ kubectl label ns app-ns-2 usergroup=usergroup-2 istio.io/rev=usergroup-2
    $ kubectl label ns app-ns-3 usergroup=usergroup-2 istio.io/rev=usergroup-2
    {{< /text >}}

1.  Despliega una aplicación `curl` y una `httpbin` por namespace:

    {{< text bash >}}
    $ kubectl -n app-ns-1 apply -f samples/curl/curl.yaml
    $ kubectl -n app-ns-1 apply -f samples/httpbin/httpbin.yaml
    $ kubectl -n app-ns-2 apply -f samples/curl/curl.yaml
    $ kubectl -n app-ns-2 apply -f samples/httpbin/httpbin.yaml
    $ kubectl -n app-ns-3 apply -f samples/curl/curl.yaml
    $ kubectl -n app-ns-3 apply -f samples/httpbin/httpbin.yaml
    {{< /text >}}

1.  Espera unos segundos a que los pods de `httpbin` y `curl` estén en ejecución con los sidecars inyectados:

    {{< text bash >}}
    $ kubectl get pods -n app-ns-1
    NAME                      READY   STATUS    RESTARTS   AGE
    httpbin-9dbd644c7-zc2v4   2/2     Running   0          115m
    curl-78ff5975c6-fml7c     2/2     Running   0          115m
    {{< /text >}}

    {{< text bash >}}
    $ kubectl get pods -n app-ns-2
    NAME                      READY   STATUS    RESTARTS   AGE
    httpbin-9dbd644c7-sd9ln   2/2     Running   0          115m
    curl-78ff5975c6-sz728     2/2     Running   0          115m
    {{< /text >}}

    {{< text bash >}}
    $ kubectl get pods -n app-ns-3
    NAME                      READY   STATUS    RESTARTS   AGE
    httpbin-9dbd644c7-8ll27   2/2     Running   0          115m
    curl-78ff5975c6-sg4tq     2/2     Running   0          115m
    {{< /text >}}

### Verificar la asignación de las aplicaciones a los control planes {#verify-the-application-to-control-plane-mapping}

Ahora que las aplicaciones están desplegadas, puedes usar el comando `istioctl ps` para confirmar que los workloads de las aplicaciones están gestionados por su control plane correspondiente, es decir, `app-ns-1` está gestionado por `usergroup-1`, y `app-ns-2` y `app-ns-3` están gestionados por `usergroup-2`:

{{< text bash >}}
$ istioctl ps -i usergroup-1
NAME                                 CLUSTER        CDS        LDS        EDS        RDS          ECDS         ISTIOD                                  VERSION
httpbin-9dbd644c7-hccpf.app-ns-1     Kubernetes     SYNCED     SYNCED     SYNCED     SYNCED       NOT SENT     istiod-usergroup-1-5ccc849b5f-wnqd6     1.17-alpha.f5212a6f7df61fd8156f3585154bed2f003c4117
curl-78ff5975c6-9zb77.app-ns-1       Kubernetes     SYNCED     SYNCED     SYNCED     SYNCED       NOT SENT     istiod-usergroup-1-5ccc849b5f-wnqd6     1.17-alpha.f5212a6f7df61fd8156f3585154bed2f003c4117
{{< /text >}}

{{< text bash >}}
$ istioctl ps -i usergroup-2
NAME                                 CLUSTER        CDS        LDS        EDS        RDS          ECDS         ISTIOD                                  VERSION
httpbin-9dbd644c7-vvcqj.app-ns-3     Kubernetes     SYNCED     SYNCED     SYNCED     SYNCED       NOT SENT     istiod-usergroup-2-658d6458f7-slpd9     1.17-alpha.f5212a6f7df61fd8156f3585154bed2f003c4117
httpbin-9dbd644c7-xzgfm.app-ns-2     Kubernetes     SYNCED     SYNCED     SYNCED     SYNCED       NOT SENT     istiod-usergroup-2-658d6458f7-slpd9     1.17-alpha.f5212a6f7df61fd8156f3585154bed2f003c4117
curl-78ff5975c6-fthmt.app-ns-2       Kubernetes     SYNCED     SYNCED     SYNCED     SYNCED       NOT SENT     istiod-usergroup-2-658d6458f7-slpd9     1.17-alpha.f5212a6f7df61fd8156f3585154bed2f003c4117
curl-78ff5975c6-nxtth.app-ns-3       Kubernetes     SYNCED     SYNCED     SYNCED     SYNCED       NOT SENT     istiod-usergroup-2-658d6458f7-slpd9     1.17-alpha.f5212a6f7df61fd8156f3585154bed2f003c4117
{{< /text >}}

### Verificar que la conectividad de las aplicaciones existe SOLO dentro de su grupo de usuarios {#verify-the-application-connectivity-is-only-within-the-respective-usergroup}

1.  Envía una solicitud desde el pod `curl` de `app-ns-1` en `usergroup-1` al servicio `httpbin` de `app-ns-2` en `usergroup-2`. La comunicación debería fallar:

    {{< text bash >}}
    $ kubectl -n app-ns-1 exec "$(kubectl -n app-ns-1 get pod -l app=curl -o jsonpath={.items..metadata.name})" -c curl -- curl -sIL http://httpbin.app-ns-2.svc.cluster.local:8000
    HTTP/1.1 503 Service Unavailable
    content-length: 95
    content-type: text/plain
    date: Sat, 24 Dec 2022 06:54:54 GMT
    server: envoy
    {{< /text >}}

1.  Envía una solicitud desde el pod `curl` de `app-ns-2` en `usergroup-2` al servicio `httpbin` de `app-ns-3` en `usergroup-2`. La comunicación debería funcionar:

    {{< text bash >}}
    $ kubectl -n app-ns-2 exec "$(kubectl -n app-ns-2 get pod -l app=curl -o jsonpath={.items..metadata.name})" -c curl -- curl -sIL http://httpbin.app-ns-3.svc.cluster.local:8000
    HTTP/1.1 200 OK
    server: envoy
    date: Thu, 22 Dec 2022 15:01:36 GMT
    content-type: text/html; charset=utf-8
    content-length: 9593
    access-control-allow-origin: *
    access-control-allow-credentials: true
    x-envoy-upstream-service-time: 3
    {{< /text >}}

## Limpieza {#cleanup}

1.  Limpia el primer grupo de usuarios:

    {{< text bash >}}
    $ istioctl uninstall --revision usergroup-1 --set values.global.istioNamespace=usergroup-1
    $ kubectl delete ns app-ns-1 usergroup-1
    {{< /text >}}

1.  Limpia el segundo grupo de usuarios:

    {{< text bash >}}
    $ istioctl uninstall --revision usergroup-2 --set values.global.istioNamespace=usergroup-2
    $ kubectl delete ns app-ns-2 app-ns-3 usergroup-2
    {{< /text >}}

{{< warning >}}
Un administrador del clúster debe asegurarse de que los administradores del mesh NO tengan permiso para invocar el comando global `istioctl uninstall --purge`,
porque eso desinstalaría todos los control planes del clúster.
{{< /warning >}}
