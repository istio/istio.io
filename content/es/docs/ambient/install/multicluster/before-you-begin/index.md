---
title: Antes de comenzar
description: Pasos iniciales antes de instalar Istio en múltiples clústeres.
weight: 1
keywords: [kubernetes,multicluster,ambient]
test: n/a
owner: istio/wg-environments-maintainers
next: /docs/ambient/install/multicluster/multi-primary_multi-network
prev: /docs/ambient/install/multicluster
---

Antes de comenzar una instalación multiclúster, revisa la
[guía de modelos de despliegue](/es/docs/ops/deployment/deployment-models)
que describe los conceptos fundamentales usados a lo largo de esta guía.

Además, revisa los requisitos y realiza los pasos iniciales a continuación.

## Requisitos

### Clúster

Esta guía requiere que tengas dos clústeres de Kubernetes con soporte para Services de tipo `LoadBalancer` en cualquiera de las
[versiones de Kubernetes soportadas:](/es/docs/releases/supported-releases#support-status-of-istio-releases) {{< supported_kubernetes_versions >}}.

{{< tip >}}
Si estás probando una configuración multiclúster en `kind`, puedes usar el script `samples/kind-lb/setupkind.sh` para crear rápidamente clústeres con soporte de balanceador de carga:

{{< text bash >}}
$ @samples/kind-lb/setupkind.sh@ --cluster-name cluster1 --ip-space 254
$ @samples/kind-lb/setupkind.sh@ --cluster-name cluster2 --ip-space 255
{{< /text >}}

{{< /tip >}}

### Acceso al API Server

El API Server en cada clúster debe ser accesible para los otros clústeres de la mesh. Muchos proveedores de nube hacen que los API Servers sean públicamente accesibles a través de balanceadores de carga de red (NLB). El gateway east-west en modo ambient no puede usarse para exponer el API Server ya que solo soporta tráfico HBONE doble. Un gateway [east-west](https://en.wikipedia.org/wiki/East-west_traffic) no-ambient podría usarse para habilitar el acceso al API Server.

## Variables de entorno

Esta guía hará referencia a dos clústeres: `cluster1` y `cluster2`. Las siguientes
variables de entorno se usarán a lo largo de la guía para simplificar las instrucciones:

Variable | Descripción
-------- | -----------
`CTX_CLUSTER1` | El nombre del contexto en el [archivo de configuración de Kubernetes](https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/) predeterminado usado para acceder al clúster `cluster1`.
`CTX_CLUSTER2` | El nombre del contexto en el [archivo de configuración de Kubernetes](https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/) predeterminado usado para acceder al clúster `cluster2`.

Establece las dos variables antes de proceder:

{{< text syntax=bash snip_id=none >}}
$ export CTX_CLUSTER1=<tu contexto del cluster1>
$ export CTX_CLUSTER2=<tu contexto del cluster2>
{{< /text >}}

{{< tip >}}
Si usas `kind`, establece los siguientes contextos:

{{< text bash >}}
$ export CTX_CLUSTER1=kind-cluster1
$ export CTX_CLUSTER2=kind-cluster2
{{< /text >}}

{{< /tip >}}

## Configurar la confianza

Un despliegue de mesh de servicio multiclúster requiere que establezcas confianza
entre todos los clústeres de la mesh. Dependiendo de los requisitos de tu
sistema, puede haber múltiples opciones disponibles para establecer confianza.
Consulta [gestión de certificados](/es/docs/tasks/security/cert-management/) para
descripciones detalladas e instrucciones de todas las opciones disponibles.
Dependiendo de la opción que elijas, las instrucciones de instalación de
Istio pueden cambiar ligeramente.

Esta guía asumirá que usas una raíz común para generar certificados intermedios
para cada clúster primario.
Sigue las [instrucciones](/es/docs/tasks/security/cert-management/plugin-ca-cert/)
para generar y enviar un secreto de certificado CA a ambos clústeres `cluster1` y `cluster2`.

{{< tip >}}
Si actualmente tienes un solo clúster con una CA auto-firmada (como se describe
en [Comenzando](/es/docs/setup/getting-started/)), necesitas
cambiar la CA usando uno de los métodos descritos en
[gestión de certificados](/es/docs/tasks/security/cert-management/). Cambiar la
CA generalmente requiere reinstalar Istio. Las instrucciones de instalación
a continuación pueden necesitar modificarse según tu elección de CA.
{{< /tip >}}

{{< tip >}}
Para hacer pruebas, puedes generar rápidamente certificados de CA autofirmados
para tus clústeres con el Makefile incluido:

{{< text bash >}}
$ make -f @tools/certs/Makefile.selfsigned.mk@ root-ca
$ make -f @tools/certs/Makefile.selfsigned.mk@ \
    INTERMEDIATE_ORG=istio.io \
    cluster1-cacerts
$ make -f @tools/certs/Makefile.selfsigned.mk@ \
    INTERMEDIATE_ORG=istio.io \
    cluster2-cacerts
{{< /text >}}

Esto creará una CA raíz y certificados de CA intermedios para cada clúster, que luego puedes usar para establecer la confianza entre tus clústeres.

Para crear el secret `cacerts` en cada clúster, usa el siguiente comando después de generar los certificados:

{{< text bash >}}
$ kubectl --context="${CTX_CLUSTER1}" create namespace istio-system
$ kubectl --context="${CTX_CLUSTER1}" create secret generic cacerts -n istio-system \
    --from-file=ca-cert.pem=cluster1/ca-cert.pem \
    --from-file=ca-key.pem=cluster1/ca-key.pem \
    --from-file=root-cert.pem=cluster1/root-cert.pem \
    --from-file=cert-chain.pem=cluster1/cert-chain.pem
$ kubectl --context="${CTX_CLUSTER2}" create namespace istio-system
$ kubectl --context="${CTX_CLUSTER2}" create secret generic cacerts -n istio-system \
    --from-file=ca-cert.pem=cluster2/ca-cert.pem \
    --from-file=ca-key.pem=cluster2/ca-key.pem \
    --from-file=root-cert.pem=cluster2/root-cert.pem \
    --from-file=cert-chain.pem=cluster2/cert-chain.pem
{{< /text >}}

Esto creará el secret `cacerts` en el namespace `istio-system` de cada clúster, lo que permite que Istio use tus certificados de CA personalizados.

{{< /tip >}}

## Próximos pasos

Ahora estás listo para instalar una mesh ambient de Istio en múltiples clústeres.

- [Instalar multi-primary en redes diferentes](/es/docs/ambient/install/multicluster/multi-primary_multi-network)

{{< tip >}}
Si planeas instalar Istio multiclúster usando Helm, primero sigue los
[prerrequisitos de Helm](/es/docs/setup/install/helm/#prerequisites) en la guía de instalación con Helm.
{{< /tip >}}
