---
title: Antes de empezar
description: Pasos iniciales antes de instalar Istio en varios clústeres.
weight: 1
keywords: [kubernetes,multicluster]
test: n/a
owner: istio/wg-environments-maintainers
---
Antes de empezar una instalación multiclúster, revisa la
[guía de modelos de despliegue](/es/docs/ops/deployment/deployment-models),
que describe los conceptos fundamentales que se usan a lo largo de esta guía.

Además, revisa los requisitos y realiza los pasos iniciales que se indican a continuación.

## Requisitos {#requirements}

### Clúster {#cluster}

Esta guía requiere que tengas dos clústeres de Kubernetes con cualquiera de las
[versiones de Kubernetes soportadas:](/es/docs/releases/supported-releases#support-status-of-istio-releases) {{< supported_kubernetes_versions >}}.

{{< tip >}}
Si estás probando una configuración multiclúster en `kind`, puedes usar el script `samples/kind-lb/setupkind.sh` para crear rápidamente clústeres con soporte de balanceador de carga:

{{< text bash >}}
$ @samples/kind-lb/setupkind.sh@ --cluster-name cluster-1 --ip-space 254
$ @samples/kind-lb/setupkind.sh@ --cluster-name cluster-2 --ip-space 255
{{< /text >}}

Para despliegues de una sola red, debes configurar CIDR de pods y de servicios que no se solapen, y configurar el enrutamiento entre clústeres:

{{< text bash >}}
$ @samples/kind-lb/setupkind.sh@ --cluster-name cluster-1 --ip-space 254 --pod-subnet 10.10.0.0/16 --service-subnet 10.96.0.0/20
$ @samples/kind-lb/setupkind.sh@ --cluster-name cluster-2 --ip-space 255 --pod-subnet 10.20.0.0/16 --service-subnet 10.96.16.0/20
{{< /text >}}

Luego configura las rutas para la conectividad de pod a pod y de pod a servicio:

{{< text bash >}}
$ CLUSTER1_NODE_IP=$(docker inspect cluster-1-control-plane --format '{{.NetworkSettings.Networks.kind.IPAddress}}')
$ CLUSTER2_NODE_IP=$(docker inspect cluster-2-control-plane --format '{{.NetworkSettings.Networks.kind.IPAddress}}')
$ docker exec cluster-1-control-plane ip route add 10.20.0.0/16 via $CLUSTER2_NODE_IP
$ docker exec cluster-1-control-plane ip route add 10.96.16.0/20 via $CLUSTER2_NODE_IP
$ docker exec cluster-2-control-plane ip route add 10.10.0.0/16 via $CLUSTER1_NODE_IP
$ docker exec cluster-2-control-plane ip route add 10.96.0.0/20 via $CLUSTER1_NODE_IP
{{< /text >}}

{{< /tip >}}

### Acceso al API Server {#api-server-access}

El API Server de cada clúster debe ser accesible para los demás clústeres del
mesh. Muchos proveedores de nube hacen que los API Servers sean accesibles públicamente mediante
balanceadores de carga de red (NLB). Si el API Server no es directamente accesible, tendrás
que modificar el procedimiento de instalación para habilitar el acceso. Por ejemplo, el
[east-west](https://en.wikipedia.org/wiki/East-west_traffic) gateway que se usa en
las configuraciones multi-network y primary-remote también podría usarse
para habilitar el acceso al API Server.

## Variables de entorno {#environment-variables}

Esta guía hará referencia a dos clústeres: `cluster1` y `cluster2`. Las siguientes
variables de entorno se usarán a lo largo de la guía para simplificar las instrucciones:

Variable | Descripción
-------- | -----------
`CTX_CLUSTER1` | El nombre del contexto en el [archivo de configuración de Kubernetes](https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/) por defecto que se usa para acceder al clúster `cluster1`.
`CTX_CLUSTER2` | El nombre del contexto en el [archivo de configuración de Kubernetes](https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/) por defecto que se usa para acceder al clúster `cluster2`.

Establece las dos variables antes de continuar:

{{< text syntax=bash snip_id=none >}}
$ export CTX_CLUSTER1=<your cluster1 context>
$ export CTX_CLUSTER2=<your cluster2 context>
{{< /text >}}

{{< tip >}}
Si usas `kind`, establece los siguientes contextos:

{{< text bash >}}
$ export CTX_CLUSTER1=$(kubectl config get-contexts -o name | grep kind-cluster-1)
$ export CTX_CLUSTER2=$(kubectl config get-contexts -o name | grep kind-cluster-2)
{{< /text >}}

{{< /tip >}}

## Configurar la confianza {#configure-trust}

Un despliegue multiclúster de un service mesh requiere que establezcas confianza
entre todos los clústeres del mesh. Según los requisitos de tu
sistema, puede haber varias opciones disponibles para establecer la confianza.
Consulta [gestión de certificados](/es/docs/tasks/security/cert-management/) para ver
descripciones detalladas e instrucciones de todas las opciones disponibles.
Según la opción que elijas, las instrucciones de instalación de
Istio pueden cambiar ligeramente.

{{< tip >}}
Si planeas desplegar un solo clúster primario (es decir, una de las
instalaciones Primary-Remote que se describen más abajo), solo tendrás una CA
(es decir, `istiod` en `cluster1`) que emite certificados para ambos clústeres.
En ese caso, puedes omitir el siguiente paso de generación de certificados de CA
y simplemente usar la CA autofirmada por defecto para la instalación.
{{< /tip >}}

Esta guía asume que usas una raíz común para generar certificados
intermedios para cada clúster primario.
Sigue las [instrucciones](/es/docs/tasks/security/cert-management/plugin-ca-cert/)
para generar y enviar un secret con el certificado de CA a los clústeres `cluster1` y
`cluster2`.

{{< tip >}}
Si actualmente tienes un solo clúster con una CA autofirmada (como se describe
en [Comenzando](/es/docs/setup/getting-started/)), necesitas
cambiar la CA usando uno de los métodos descritos en
[gestión de certificados](/es/docs/tasks/security/cert-management/). Cambiar la
CA normalmente requiere reinstalar Istio. Es posible que tengas que modificar las instrucciones
de instalación que aparecen más abajo según la CA que elijas.
{{< /tip >}}

{{< tip >}}
Si usas `kind`, puedes generar rápidamente certificados de CA autofirmados
para tus clústeres con el Makefile incluido:

{{< text bash >}}
$ make -f @tools/certs/Makefile.selfsigned.mk@ \
    ROOTCA_CN="Root CA" \
    ROOTCA_ORG=istio.io \
    root-ca
$ make -f @tools/certs/Makefile.selfsigned.mk@ \
    INTERMEDIATE_CN="Cluster 1 Intermediate CA" \
    INTERMEDIATE_ORG=istio.io \
    cluster1-cacerts
$ make -f @tools/certs/Makefile.selfsigned.mk@ \
    INTERMEDIATE_CN="Cluster 2 Intermediate CA" \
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

## Próximos pasos {#next-steps}

Ya puedes instalar un mesh de Istio en varios clústeres. Los
pasos concretos dependerán de tus requisitos de topología de red y
del control plane.

Elige la instalación que mejor se adapte a tus necesidades:

- [Instalar Multi-Primary](/es/docs/setup/install/multicluster/multi-primary)

- [Instalar Primary-Remote](/es/docs/setup/install/multicluster/primary-remote)

- [Instalar Multi-Primary en redes diferentes](/es/docs/setup/install/multicluster/multi-primary_multi-network)

- [Instalar Primary-Remote en redes diferentes](/es/docs/setup/install/multicluster/primary-remote_multi-network)

{{< tip >}}
Si planeas instalar Istio multiclúster con Helm, sigue primero los
[prerrequisitos de Helm](/es/docs/setup/install/helm/#prerequisites) de la guía de instalación con Helm.
{{< /tip >}}

{{< tip >}}
Para meshes que abarcan más de dos clústeres, es posible que necesites usar más de
una de estas opciones. Por ejemplo, puedes tener un clúster primario por región
(es decir, multi-primary) donde cada zona tiene un clúster remoto que usa el
control plane del clúster primario regional (es decir, primary-remote).

Consulta [modelos de despliegue](/es/docs/ops/deployment/deployment-models) para obtener más
información.
{{< /tip >}}
