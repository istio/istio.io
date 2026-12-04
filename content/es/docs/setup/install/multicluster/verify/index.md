---
title: Verificar la instalación
description: Verifica que Istio se haya instalado correctamente en varios clústeres.
weight: 50
keywords: [kubernetes,multicluster]
test: yes
owner: istio/wg-environments-maintainers
---
Sigue esta guía para verificar que tu instalación multiclúster de Istio funciona
correctamente.

Antes de continuar, asegúrate de completar los pasos de
[antes de empezar](/es/docs/setup/install/multicluster/before-you-begin), además de
elegir y seguir una de las guías de instalación multiclúster.

En esta guía, verificaremos que la configuración multiclúster funciona y desplegaremos la versión `V1` de la aplicación `HelloWorld`
en `cluster1` y la `V2` en `cluster2`. Al recibir una solicitud,
`HelloWorld` incluirá su versión en la respuesta.

También desplegaremos el contenedor `curl` en ambos clústeres. Usaremos estos
pods como origen de las solicitudes al servicio `HelloWorld`,
simulando tráfico dentro del mesh. Por último, después de generar tráfico, observaremos
qué clúster recibió las solicitudes.

## Verificar la configuración multiclúster {#verify-multicluster}

Para confirmar que Istiod ya puede comunicarse con el control plane de Kubernetes
del clúster remoto:

{{< text bash >}}
$ istioctl remote-clusters --context="${CTX_CLUSTER1}"
NAME         SECRET                                        STATUS     ISTIOD                      REVISION
cluster1                                                   synced     istiod-7b74b769db-kb4kj     default
cluster2     istio-system/istio-remote-secret-cluster2     synced     istiod-7b74b769db-kb4kj     default
{{< /text >}}

Todos los clústeres deberían indicar su estado como `synced`. Si un clúster aparece con
un `STATUS` de `timeout`, significa que Istiod en el clúster primario no puede
comunicarse con el clúster remoto. Consulta los logs de Istiod para ver mensajes
de error detallados.

Nota: si ves problemas de `timeout` y hay un host intermediario (como el [proxy de autenticación de Rancher](https://ranchermanager.docs.rancher.com/how-to-guides/new-user-guides/manage-clusters/access-clusters/authorized-cluster-endpoint#two-authentication-methods-for-rke-clusters))
entre Istiod en el clúster primario y el control plane de Kubernetes en
el clúster remoto, es posible que tengas que actualizar el campo `certificate-authority-data`
del kubeconfig que genera `istioctl create-remote-secret` para que
coincida con el certificado que usa el host intermediario.

## Desplegar el servicio `HelloWorld` {#deploy-the-helloworld-service}

Para que el servicio `HelloWorld` se pueda llamar desde cualquier clúster, la búsqueda
DNS debe resolverse correctamente en cada clúster (consulta
[modelos de despliegue](/es/docs/ops/deployment/deployment-models#dns-with-multiple-clusters)
para más detalles). Para resolverlo, desplegaremos el servicio `HelloWorld` en
cada clúster del mesh.

Para empezar, crea el namespace `sample` en cada clúster:

{{< text bash >}}
$ kubectl create --context="${CTX_CLUSTER1}" namespace sample
$ kubectl create --context="${CTX_CLUSTER2}" namespace sample
{{< /text >}}

Habilita la inyección automática de sidecar para el namespace `sample`:

{{< text bash >}}
$ kubectl label --context="${CTX_CLUSTER1}" namespace sample \
    istio-injection=enabled
$ kubectl label --context="${CTX_CLUSTER2}" namespace sample \
    istio-injection=enabled
{{< /text >}}

Crea el servicio `HelloWorld` en ambos clústeres:

{{< text bash >}}
$ kubectl apply --context="${CTX_CLUSTER1}" \
    -f @samples/helloworld/helloworld.yaml@ \
    -l service=helloworld -n sample
$ kubectl apply --context="${CTX_CLUSTER2}" \
    -f @samples/helloworld/helloworld.yaml@ \
    -l service=helloworld -n sample
{{< /text >}}

## Desplegar `HelloWorld` `V1` {#deploy-helloworld-v1}

Despliega la aplicación `helloworld-v1` en `cluster1`:

{{< text bash >}}
$ kubectl apply --context="${CTX_CLUSTER1}" \
    -f @samples/helloworld/helloworld.yaml@ \
    -l version=v1 -n sample
{{< /text >}}

Confirma el estado del pod `helloworld-v1`:

{{< text bash >}}
$ kubectl get pod --context="${CTX_CLUSTER1}" -n sample -l app=helloworld
NAME                            READY     STATUS    RESTARTS   AGE
helloworld-v1-86f77cd7bd-cpxhv  2/2       Running   0          40s
{{< /text >}}

Espera hasta que el estado de `helloworld-v1` sea `Running`.

## Desplegar `HelloWorld` `V2` {#deploy-helloworld-v2}

Despliega la aplicación `helloworld-v2` en `cluster2`:

{{< text bash >}}
$ kubectl apply --context="${CTX_CLUSTER2}" \
    -f @samples/helloworld/helloworld.yaml@ \
    -l version=v2 -n sample
{{< /text >}}

Confirma el estado del pod `helloworld-v2`:

{{< text bash >}}
$ kubectl get pod --context="${CTX_CLUSTER2}" -n sample -l app=helloworld
NAME                            READY     STATUS    RESTARTS   AGE
helloworld-v2-758dd55874-6x4t8  2/2       Running   0          40s
{{< /text >}}

Espera hasta que el estado de `helloworld-v2` sea `Running`.

## Desplegar `curl` {#deploy-curl}

Despliega la aplicación `curl` en ambos clústeres:

{{< text bash >}}
$ kubectl apply --context="${CTX_CLUSTER1}" \
    -f @samples/curl/curl.yaml@ -n sample
$ kubectl apply --context="${CTX_CLUSTER2}" \
    -f @samples/curl/curl.yaml@ -n sample
{{< /text >}}

Confirma el estado del pod `curl` en `cluster1`:

{{< text bash >}}
$ kubectl get pod --context="${CTX_CLUSTER1}" -n sample -l app=curl
NAME                             READY   STATUS    RESTARTS   AGE
curl-754684654f-n6bzf            2/2     Running   0          5s
{{< /text >}}

Espera hasta que el estado del pod `curl` sea `Running`.

Confirma el estado del pod `curl` en `cluster2`:

{{< text bash >}}
$ kubectl get pod --context="${CTX_CLUSTER2}" -n sample -l app=curl
NAME                             READY   STATUS    RESTARTS   AGE
curl-754684654f-dzl9j            2/2     Running   0          5s
{{< /text >}}

Espera hasta que el estado del pod `curl` sea `Running`.

## Verificar el tráfico entre clústeres {#verifying-cross-cluster-traffic}

Para verificar que el balanceo de carga entre clústeres funciona como se espera, llama
varias veces al servicio `HelloWorld` desde el pod `curl`. Para asegurarte de que el balanceo
de carga funciona correctamente, llama al servicio `HelloWorld` desde todos los
clústeres de tu despliegue.

Envía una solicitud desde el pod `curl` de `cluster1` al servicio `HelloWorld`:

{{< text bash >}}
$ kubectl exec --context="${CTX_CLUSTER1}" -n sample -c curl \
    "$(kubectl get pod --context="${CTX_CLUSTER1}" -n sample -l \
    app=curl -o jsonpath='{.items[0].metadata.name}')" \
    -- curl -sS helloworld.sample:5000/hello
{{< /text >}}

Repite esta solicitud varias veces y verifica que la versión de `HelloWorld`
alterna entre `v1` y `v2`:

{{< text plain >}}
Hello version: v2, instance: helloworld-v2-758dd55874-6x4t8
Hello version: v1, instance: helloworld-v1-86f77cd7bd-cpxhv
...
{{< /text >}}

Ahora repite este proceso desde el pod `curl` de `cluster2`:

{{< text bash >}}
$ kubectl exec --context="${CTX_CLUSTER2}" -n sample -c curl \
    "$(kubectl get pod --context="${CTX_CLUSTER2}" -n sample -l \
    app=curl -o jsonpath='{.items[0].metadata.name}')" \
    -- curl -sS helloworld.sample:5000/hello
{{< /text >}}

Repite esta solicitud varias veces y verifica que la versión de `HelloWorld`
alterna entre `v1` y `v2`:

{{< text plain >}}
Hello version: v2, instance: helloworld-v2-758dd55874-6x4t8
Hello version: v1, instance: helloworld-v1-86f77cd7bd-cpxhv
...
{{< /text >}}

**¡Felicidades!** ¡Instalaste y verificaste correctamente Istio en varios
clústeres!

## Próximos pasos {#next-steps}

Consulta las [tareas de balanceo de carga por localidad](/es/docs/tasks/traffic-management/locality-load-balancing)
para aprender a controlar el tráfico en un mesh multiclúster.
