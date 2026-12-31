---
title: Oracle Cloud Infrastructure
description: Instrucciones para preparar un clúster para Istio usando Oracle Container Engine for Kubernetes (OKE).
weight: 60
skip_seealso: true
aliases:
    - /docs/setup/kubernetes/prepare/platform-setup/oci/
    - /docs/setup/kubernetes/platform-setup/oci/
keywords: [platform-setup,kubernetes,oke,oci,oracle]
owner: istio/wg-environments-maintainers
test: no
---

Esta página se actualizó por última vez el 19 de diciembre de 2026.

{{< boilerplate untested-document >}}

Sigue estas instrucciones para preparar un clúster de Oracle Container Engine for Kubernetes
(OKE) para Istio.

## Crear un clúster de OKE {#create-an-oke-cluster}

Para crear un clúster de OKE, debes pertenecer al grupo de administradores del tenancy
o a un grupo al que una política le otorgue el permiso `CLUSTER_MANAGE`.

La forma más sencilla de [crear un clúster de OKE][CREATE] es usar el
[Quick Create Workflow][QUICK] disponible en la
[consola de Oracle Cloud Infrastructure (OCI)][CONSOLE]. Otros métodos son el
[Custom Create Workflow][CUSTOM] y la [API de Oracle Cloud Infrastructure (OCI)][API].

También puedes crear un clúster con la [CLI de OCI][OCICLI], como en el
siguiente ejemplo:

{{< text bash >}}
$ oci ce cluster create \
      --name <oke-cluster-name> \
      --kubernetes-version <kubernetes-version> \
      --compartment-id <compartment-ocid> \
      --vcn-id <vcn-ocid>
{{< /text >}}

| Parámetro             | Valor esperado                                              |
|-----------------------|------------------------------------------------------------ |
| `oke-cluster-name`    | Un nombre para asignar a tu nuevo clúster de OKE            |
| `kubernetes-version`  | Una [versión soportada de Kubernetes][K8S] para desplegar   |
| `compartment-ocid`    | El [OCID][CONCEPTS] de un [compartimento][CONCEPTS] existente |
| `vcn-ocid`            | El [OCID][CONCEPTS] de una [red virtual en la nube][CONCEPTS] (VCN) existente |

## Configurar el acceso local a un clúster de OKE {#setting-up-local-access-to-an-oke-cluster}

[Instala `kubectl`][KUBECTL] y la [CLI de OCI][OCICLI] (`oci`) para acceder a un clúster
de OKE desde tu máquina local.

Usa el siguiente comando de la CLI de OCI para crear o actualizar tu archivo `kubeconfig` de modo
que incluya un comando `oci` que genera e inserta dinámicamente un token de autenticación
de corta duración que permite a `kubectl` acceder al clúster:

{{< text bash >}}
$ oci ce cluster create-kubeconfig \
      --cluster-id <cluster-ocid> \
      --file $HOME/.kube/config  \
      --token-version 2.0.0 \
      --kube-endpoint [PRIVATE_ENDPOINT|PUBLIC_ENDPOINT]
{{< /text >}}

{{< tip >}}
Aunque un clúster de OKE puede tener varios endpoints expuestos, solo uno puede usarse como destino
en el archivo `kubeconfig`.
{{< /tip >}}

Los valores soportados para `kube-endpoint` son `PUBLIC_ENDPOINT` o `PRIVATE_ENDPOINT`.
Es posible que también tengas que configurar un túnel SSH a través de un [host bastión][BASTION] para
acceder a clústeres que solo tienen un endpoint privado.

Reemplaza `cluster-ocid` por el [OCID][CONCEPTS] del clúster de OKE de destino.

## Verificar el acceso al clúster {#verify-access-to-the-cluster}

Usa el comando `kubectl get nodes` para verificar que `kubectl` puede conectarse al
clúster:

{{< text bash >}}
$ kubectl get nodes
{{< /text >}}

Ahora puedes instalar Istio usando [`istioctl`](../../install/istioctl/),
[Helm](../../install/helm/) o de forma manual. En OKE también puedes desplegar Istio
como un [add-on del clúster][ADDON] gestionado por Oracle, en lugar de instalarlo
por tu cuenta. El add-on requiere un clúster mejorado y no es compatible con
los pools de nodos virtuales.

[CREATE]: https://docs.oracle.com/en-us/iaas/Content/ContEng/Tasks/contengcreatingclusterusingoke.htm
[API]: https://docs.oracle.com/en-us/iaas/Content/ContEng/Tasks/contengcreatingclusterusingoke_topic-Using_the_API.htm
[QUICK]: https://docs.oracle.com/en-us/iaas/Content/ContEng/Tasks/contengcreatingclusterusingoke_topic-Using_the_Console_to_create_a_Quick_Cluster_with_Default_Settings.htm
[CUSTOM]: https://docs.oracle.com/en-us/iaas/Content/ContEng/Tasks/contengcreatingclusterusingoke_topic-Using_the_Console_to_create_a_Custom_Cluster_with_Explicitly_Defined_Settings.htm
[OCICLI]: https://docs.oracle.com/en-us/iaas/Content/API/SDKDocs/cliinstall.htm
[K8S]: https://docs.oracle.com/en-us/iaas/Content/ContEng/Concepts/contengaboutk8sversions.htm
[KUBECTL]: https://kubernetes.io/docs/tasks/tools/
[CONCEPTS]: https://docs.oracle.com/en-us/iaas/Content/GSG/Concepts/concepts.htm
[BASTION]: https://docs.oracle.com/en-us/iaas/Content/ContEng/Tasks/contengdownloadkubeconfigfile.htm#localdownload
[CONSOLE]: https://docs.oracle.com/en-us/iaas/Content/GSG/Concepts/console.htm
[ADDON]: https://docs.oracle.com/en-us/iaas/Content/ContEng/Tasks/contengistio-cluster-add-on.htm
