---
title: Instalar Multi-Primary en redes diferentes
description: Instala un mesh de Istio en varios clústeres primarios en redes diferentes.
weight: 30
keywords: [kubernetes,multicluster]
test: yes
owner: istio/wg-environments-maintainers
---
Sigue esta guía para instalar el control plane de Istio tanto en `cluster1` como en
`cluster2`, de modo que cada uno sea un {{< gloss "primary cluster" >}}clúster primario{{< /gloss >}}. El clúster
`cluster1` está en la red `network1`, mientras que `cluster2` está en la
red `network2`. Esto significa que no hay conectividad directa entre los pods
de clústeres distintos.

Antes de continuar, asegúrate de completar los pasos de
[antes de empezar](/es/docs/setup/install/multicluster/before-you-begin).

{{< boilerplate multi-cluster-with-metallb >}}

En esta configuración, tanto `cluster1` como `cluster2` observan los API Servers
de cada clúster para obtener los endpoints.

Los workloads de los servicios de clústeres distintos se comunican indirectamente, mediante
gateways dedicados al tráfico [east-west](https://en.wikipedia.org/wiki/East-west_traffic).
El gateway de cada clúster debe ser accesible desde el otro clúster.

{{< image width="75%"
    link="arch.svg"
    caption="Varios clústeres primarios en redes separadas"
    >}}

## Establecer la red por defecto de `cluster1` {#set-the-default-network-for-cluster1}

Si el namespace istio-system ya está creado, debes establecer allí la red del clúster:

{{< text bash >}}
$ kubectl --context="${CTX_CLUSTER1}" get namespace istio-system && \
  kubectl --context="${CTX_CLUSTER1}" label namespace istio-system topology.istio.io/network=network1
{{< /text >}}

## Configurar `cluster1` como primario {#configure-cluster1-as-a-primary}

Crea la configuración de `istioctl` para `cluster1`:

{{< tabset category-name="multicluster-install-type-cluster-1" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

Instala Istio como primario en `cluster1` usando istioctl y la API `IstioOperator`.

{{< text bash >}}
$ cat <<EOF > cluster1.yaml
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  values:
    global:
      meshID: mesh1
      multiCluster:
        clusterName: cluster1
      network: network1
EOF
{{< /text >}}

Aplica la configuración a `cluster1`:

{{< text bash >}}
$ istioctl install --context="${CTX_CLUSTER1}" -f cluster1.yaml
{{< /text >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

Instala Istio como primario en `cluster1` con los siguientes comandos de Helm:

Instala el chart `base` en `cluster1`:

{{< text bash >}}
$ helm install istio-base istio/base -n istio-system --kube-context "${CTX_CLUSTER1}"
{{< /text >}}

Luego, instala el chart `istiod` en `cluster1` con la siguiente configuración multiclúster:

{{< text bash >}}
$ helm install istiod istio/istiod -n istio-system --kube-context "${CTX_CLUSTER1}" --set global.meshID=mesh1 --set global.multiCluster.clusterName=cluster1 --set global.network=network1
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

## Instalar el east-west gateway en `cluster1` {#install-the-east-west-gateway-in-cluster1}

Instala un gateway en `cluster1` dedicado al tráfico
[east-west](https://en.wikipedia.org/wiki/East-west_traffic). Por
defecto, este gateway será público en Internet. Los sistemas en producción pueden
requerir restricciones de acceso adicionales (p. ej., mediante reglas de firewall) para evitar
ataques externos. Consulta con tu proveedor de nube qué opciones hay
disponibles.

{{< warning >}}
Los balanceadores de carga de capa 7 terminan TLS y son incompatibles con `AUTO_PASSTHROUGH`, lo que puede provocar fallos en el handshake de mTLS y errores 503. No expongas un east-west gateway con un balanceador de carga de capa 7.
{{< /warning >}}

{{< tabset category-name="east-west-gateway-install-type-cluster-1" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

{{< text bash >}}
$ @samples/multicluster/gen-eastwest-gateway.sh@ \
    --network network1 | \
    istioctl --context="${CTX_CLUSTER1}" install -y -f -
{{< /text >}}

{{< warning >}}
Si el control plane se instaló con una revisión, agrega el flag `--revision rev` al comando `gen-eastwest-gateway.sh`.
{{< /warning >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

Instala el east-west gateway en `cluster1` con el siguiente comando de Helm:

{{< text bash >}}
$ helm install istio-eastwestgateway istio/gateway -n istio-system --kube-context "${CTX_CLUSTER1}" --set name=istio-eastwestgateway --set networkGateway=network1
{{< /text >}}

{{< warning >}}
Si el control plane se instaló con una revisión, debes agregar el flag `--set revision=<my-revision>` al comando de instalación de Helm.
{{< /warning >}}

{{< /tab >}}

{{< /tabset >}}

Espera a que se asigne una dirección IP externa al east-west gateway:

{{< text bash >}}
$ kubectl --context="${CTX_CLUSTER1}" get svc istio-eastwestgateway -n istio-system
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
istio-eastwestgateway   LoadBalancer   10.80.6.124   34.75.71.237   ...       51s
{{< /text >}}

## Exponer los servicios en `cluster1` {#expose-services-in-cluster1}

Como los clústeres están en redes separadas, hay que exponer todos los servicios
(*.local) en el east-west gateway de ambos clústeres. Aunque este gateway es
público en Internet, a los servicios que hay detrás de él solo pueden acceder los servicios
que tengan un certificado mTLS de confianza y un ID de workload, igual que si estuvieran en la
misma red.

{{< text bash >}}
$ kubectl --context="${CTX_CLUSTER1}" apply -n istio-system -f \
    @samples/multicluster/expose-services.yaml@
{{< /text >}}

## Establecer la red por defecto de `cluster2` {#set-the-default-network-for-cluster2}

Si el namespace istio-system ya está creado, debes establecer allí la red del clúster:

{{< text bash >}}
$ kubectl --context="${CTX_CLUSTER2}" get namespace istio-system && \
  kubectl --context="${CTX_CLUSTER2}" label namespace istio-system topology.istio.io/network=network2
{{< /text >}}

## Configurar cluster2 como primario {#configure-cluster2-as-a-primary}

Crea la configuración de `istioctl` para `cluster2`:

{{< tabset category-name="multicluster-install-type-cluster-2" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

Instala Istio como primario en `cluster2` usando istioctl y la API `IstioOperator`.

{{< text bash >}}
$ cat <<EOF > cluster2.yaml
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  values:
    global:
      meshID: mesh1
      multiCluster:
        clusterName: cluster2
      network: network2
EOF
{{< /text >}}

Aplica la configuración a `cluster2`:

{{< text bash >}}
$ istioctl install --context="${CTX_CLUSTER2}" -f cluster2.yaml
{{< /text >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

Instala Istio como primario en `cluster2` con los siguientes comandos de Helm:

Instala el chart `base` en `cluster2`:

{{< text bash >}}
$ helm install istio-base istio/base -n istio-system --kube-context "${CTX_CLUSTER2}"
{{< /text >}}

Luego, instala el chart `istiod` en `cluster2` con la siguiente configuración multiclúster:

{{< text bash >}}
$ helm install istiod istio/istiod -n istio-system --kube-context "${CTX_CLUSTER2}" --set global.meshID=mesh1 --set global.multiCluster.clusterName=cluster2 --set global.network=network2
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

## Instalar el east-west gateway en `cluster2` {#install-the-east-west-gateway-in-cluster2}

Como hicimos antes con `cluster1`, instala un gateway en `cluster2` dedicado
al tráfico east-west.

{{< tabset category-name="east-west-gateway-install-type-cluster-2" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

{{< text bash >}}
$ @samples/multicluster/gen-eastwest-gateway.sh@ \
    --network network2 | \
    istioctl --context="${CTX_CLUSTER2}" install -y -f -
{{< /text >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

Instala el east-west gateway en `cluster2` con el siguiente comando de Helm:

{{< text bash >}}
$ helm install istio-eastwestgateway istio/gateway -n istio-system --kube-context "${CTX_CLUSTER2}" --set name=istio-eastwestgateway --set networkGateway=network2
{{< /text >}}

{{< warning >}}
Si el control plane se instaló con una revisión, debes agregar el flag `--set revision=<my-revision>` al comando de instalación de Helm.
{{< /warning >}}

{{< /tab >}}

{{< /tabset >}}

Espera a que se asigne una dirección IP externa al east-west gateway:

{{< text bash >}}
$ kubectl --context="${CTX_CLUSTER2}" get svc istio-eastwestgateway -n istio-system
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
istio-eastwestgateway   LoadBalancer   10.0.12.121   34.122.91.98   ...       51s
{{< /text >}}

## Exponer los servicios en `cluster2` {#expose-services-in-cluster2}

Como hicimos antes con `cluster1`, expón los servicios a través del east-west gateway.

{{< text bash >}}
$ kubectl --context="${CTX_CLUSTER2}" apply -n istio-system -f \
    @samples/multicluster/expose-services.yaml@
{{< /text >}}

## Habilitar el descubrimiento de endpoints {#enable-endpoint-discovery}

Instala un remote secret en `cluster2` que dé acceso al API server de `cluster1`.

{{< text bash >}}
$ istioctl create-remote-secret \
  --context="${CTX_CLUSTER1}" \
  --name=cluster1 | \
  kubectl apply -f - --context="${CTX_CLUSTER2}"
{{< /text >}}

Instala un remote secret en `cluster1` que dé acceso al API server de `cluster2`.

{{< text bash >}}
$ istioctl create-remote-secret \
  --context="${CTX_CLUSTER2}" \
  --name=cluster2 | \
  kubectl apply -f - --context="${CTX_CLUSTER1}"
{{< /text >}}

**¡Felicidades!** ¡Instalaste correctamente un mesh de Istio en varios
clústeres primarios en redes diferentes!

## Próximos pasos {#next-steps}

Ahora puedes [verificar la instalación](/es/docs/setup/install/multicluster/verify).

## Limpieza {#cleanup}

Desinstala Istio de `cluster1` y de `cluster2` usando el mismo mecanismo con el que lo instalaste (istioctl o Helm).

{{< tabset category-name="multicluster-uninstall-type-cluster-1" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

Desinstala Istio en `cluster1`:

{{< text syntax=bash snip_id=none >}}
$ istioctl uninstall --context="${CTX_CLUSTER1}" -y --purge
$ kubectl delete ns istio-system --context="${CTX_CLUSTER1}"
{{< /text >}}

Desinstala Istio en `cluster2`:

{{< text syntax=bash snip_id=none >}}
$ istioctl uninstall --context="${CTX_CLUSTER2}" -y --purge
$ kubectl delete ns istio-system --context="${CTX_CLUSTER2}"
{{< /text >}}

{{< /tab >}}

{{< tab name="Helm" category-value="helm" >}}

Elimina la instalación de Istio con Helm de `cluster1`:

{{< text syntax=bash >}}
$ helm delete istiod -n istio-system --kube-context "${CTX_CLUSTER1}"
$ helm delete istio-eastwestgateway -n istio-system --kube-context "${CTX_CLUSTER1}"
$ helm delete istio-base -n istio-system --kube-context "${CTX_CLUSTER1}"
{{< /text >}}

Elimina el namespace `istio-system` de `cluster1`:

{{< text syntax=bash >}}
$ kubectl delete ns istio-system --context="${CTX_CLUSTER1}"
{{< /text >}}

Elimina la instalación de Istio con Helm de `cluster2`:

{{< text syntax=bash >}}
$ helm delete istiod -n istio-system --kube-context "${CTX_CLUSTER2}"
$ helm delete istio-eastwestgateway -n istio-system --kube-context "${CTX_CLUSTER2}"
$ helm delete istio-base -n istio-system --kube-context "${CTX_CLUSTER2}"
{{< /text >}}

Elimina el namespace `istio-system` de `cluster2`:

{{< text syntax=bash >}}
$ kubectl delete ns istio-system --context="${CTX_CLUSTER2}"
{{< /text >}}

(Opcional) Elimina los CRDs instalados por Istio:

Eliminar los CRDs borra de forma permanente todos los recursos de Istio que hayas creado en tus clústeres.
Para eliminar los CRDs de Istio instalados en tus clústeres:

{{< text syntax=bash snip_id=delete_crds >}}
$ kubectl get crd -oname --context "${CTX_CLUSTER1}" | grep --color=never 'istio.io' | xargs kubectl delete --context "${CTX_CLUSTER1}"
$ kubectl get crd -oname --context "${CTX_CLUSTER2}" | grep --color=never 'istio.io' | xargs kubectl delete --context "${CTX_CLUSTER2}"
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}
