---
title: Instalar Multi-Primary
description: Instala un mesh de Istio en varios clústeres primarios.
weight: 10
keywords: [kubernetes,multicluster]
test: yes
owner: istio/wg-environments-maintainers
---
Sigue esta guía para instalar el control plane de Istio tanto en `cluster1` como en
`cluster2`, de modo que cada uno sea un {{< gloss "primary cluster" >}}clúster primario{{< /gloss >}}. Ambos
clústeres están en la red `network1`, lo que significa que hay conectividad
directa entre los pods de ambos clústeres.

Antes de continuar, asegúrate de completar los pasos de
[antes de empezar](/es/docs/setup/install/multicluster/before-you-begin).

En esta configuración, cada control plane observa los API Servers de ambos
clústeres para obtener los endpoints.

Los workloads de los servicios se comunican directamente (de pod a pod) entre clústeres.

{{< image width="75%"
    link="arch.svg"
    caption="Varios clústeres primarios en la misma red"
    >}}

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

## Configurar `cluster2` como primario {#configure-cluster2-as-a-primary}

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
      network: network1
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
$ helm install istiod istio/istiod -n istio-system --kube-context "${CTX_CLUSTER2}" --set global.meshID=mesh1 --set global.multiCluster.clusterName=cluster2 --set global.network=network1
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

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
clústeres primarios!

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
$ helm delete istio-base -n istio-system --kube-context "${CTX_CLUSTER1}"
{{< /text >}}

Elimina el namespace `istio-system` de `cluster1`:

{{< text syntax=bash >}}
$ kubectl delete ns istio-system --context="${CTX_CLUSTER1}"
{{< /text >}}

Elimina la instalación de Istio con Helm de `cluster2`:

{{< text syntax=bash >}}
$ helm delete istiod -n istio-system --kube-context "${CTX_CLUSTER2}"
$ helm delete istio-base -n istio-system --kube-context "${CTX_CLUSTER2}"
{{< /text >}}

Elimina el namespace `istio-system` de `cluster2`:

{{< text syntax=bash >}}
$ kubectl delete ns istio-system --context="${CTX_CLUSTER2}"
{{< /text >}}

(Opcional) Elimina los CRDs instalados por Istio:

Eliminar los CRDs borra de forma permanente todos los recursos de Istio que hayas creado en tus clústeres.
Elimina los CRDs de Istio instalados en tus clústeres ejecutando:

{{< text syntax=bash snip_id=delete_crds >}}
$ kubectl get crd -oname --context "${CTX_CLUSTER1}" | grep --color=never 'istio.io' | xargs kubectl delete --context "${CTX_CLUSTER1}"
$ kubectl get crd -oname --context "${CTX_CLUSTER2}" | grep --color=never 'istio.io' | xargs kubectl delete --context "${CTX_CLUSTER2}"
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}
