---
title: Antes de empezar
description: Pasos iniciales antes de configurar el balanceo de carga por localidad.
weight: 1
keywords: [locality,load balancing,priority,prioritized,kubernetes,multicluster]
test: yes
owner: istio/wg-networking-maintainers
---
Antes de empezar las tareas de balanceo de carga por localidad, primero debes
[instalar Istio en varios clústeres](/es/docs/setup/install/multicluster). Los
clústeres deben abarcar tres regiones, con cuatro zonas de disponibilidad. El
número de clústeres necesarios puede variar según las capacidades que ofrezca
tu proveedor de nube.

{{< tip >}}
Por simplicidad, asumiremos que hay un único
{{< gloss "primary cluster" >}}clúster primario{{< /gloss >}} en el mesh. Esto simplifica
el proceso de configurar el control plane, ya que los cambios solo deben
aplicarse a un único clúster.
{{< /tip >}}

Desplegaremos varias instancias de la aplicación `HelloWorld` de la siguiente manera:

{{< image width="75%"
    link="setup.svg"
    caption="Configuración para las tareas de balanceo de carga por localidad"
    >}}

{{< tip >}}
En un entorno de un solo clúster con varias zonas, el balanceo de carga por localidad también se puede configurar para hacer failover a otra zona dentro del mismo clúster.
Para probarlo, tendrás que crear un clúster con workers en varias zonas y desplegar una instancia de istiod y la aplicación en cada zona.

1: Si no tienes un clúster de Kubernetes con varias zonas, puedes desplegar uno localmente usando `kind` con el siguiente comando:

{{< text syntax=bash snip_id=none >}}
$ kind create cluster --config=- <<EOF
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
- role: control-plane
- role: worker
- role: worker
- role: worker
EOF
{{< /text >}}

2: Usa `topology.kubernetes.io/zone` para etiquetar cada worker con un nombre de zona:

{{< text syntax=bash snip_id=none >}}
$ kubectl label node kind-worker topology.kubernetes.io/zone=us-south10
$ kubectl label node kind-worker2 topology.kubernetes.io/zone=us-south12
$ kubectl label node kind-worker3 topology.kubernetes.io/zone=us-south13
{{< /text >}}

3: Despliega istiod en el nodo control-plane y la aplicación helloworld en cada uno de los nodos worker.

{{< /tip >}}

## Variables de entorno {#environment-variables}

Esta guía asume que se accederá a todos los clústeres a través de contextos del
[archivo de configuración de Kubernetes](https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/) por defecto.
Se usarán las siguientes variables de entorno para los distintos contextos:

Variable | Descripción
-------- | -----------
`CTX_PRIMARY` | El contexto usado para aplicar la configuración al clúster primario.
`CTX_R1_Z1` | El contexto usado para interactuar con los pods de `region1.zone1`.
`CTX_R1_Z2` | El contexto usado para interactuar con los pods de `region1.zone2`.
`CTX_R2_Z3` | El contexto usado para interactuar con los pods de `region2.zone3`.
`CTX_R3_Z4` | El contexto usado para interactuar con los pods de `region3.zone4`.

## Crear el namespace `sample` {#create-the-sample-namespace}

Para comenzar, genera el YAML del namespace `sample` con la inyección automática
de sidecar habilitada:

{{< text bash >}}
$ cat <<EOF > sample.yaml
apiVersion: v1
kind: Namespace
metadata:
  name: sample
  labels:
    istio-injection: enabled
EOF
{{< /text >}}

Agrega el namespace `sample` a cada clúster:

{{< text bash >}}
$ for CTX in "$CTX_PRIMARY" "$CTX_R1_Z1" "$CTX_R1_Z2" "$CTX_R2_Z3" "$CTX_R3_Z4"; \
  do \
    kubectl --context="$CTX" apply -f sample.yaml; \
  done
{{< /text >}}

## Desplegar `HelloWorld` {#deploy-helloworld}

Genera el YAML de `HelloWorld` para cada localidad, usando la
localidad como cadena de versión:

{{< text bash >}}
$ for LOC in "region1.zone1" "region1.zone2" "region2.zone3" "region3.zone4"; \
  do \
    ./@samples/helloworld/gen-helloworld.sh@ \
      --version "$LOC" > "helloworld-${LOC}.yaml"; \
  done
{{< /text >}}

Aplica el YAML de `HelloWorld` al clúster correspondiente a cada localidad:

{{< text bash >}}
$ kubectl apply --context="${CTX_R1_Z1}" -n sample \
  -f helloworld-region1.zone1.yaml
{{< /text >}}

{{< text bash >}}
$ kubectl apply --context="${CTX_R1_Z2}" -n sample \
  -f helloworld-region1.zone2.yaml
{{< /text >}}

{{< text bash >}}
$ kubectl apply --context="${CTX_R2_Z3}" -n sample \
  -f helloworld-region2.zone3.yaml
{{< /text >}}

{{< text bash >}}
$ kubectl apply --context="${CTX_R3_Z4}" -n sample \
  -f helloworld-region3.zone4.yaml
{{< /text >}}

## Desplegar `curl` {#deploy-curl}

Despliega la aplicación `curl` en `region1` `zone1`:

{{< text bash >}}
$ kubectl apply --context="${CTX_R1_Z1}" \
  -f @samples/curl/curl.yaml@ -n sample
{{< /text >}}

## Esperar a los pods de `HelloWorld` {#wait-for-helloworld-pods}

Espera hasta que los pods de `HelloWorld` de cada zona estén en estado `Running`:

{{< text bash >}}
$ kubectl get pod --context="${CTX_R1_Z1}" -n sample -l app="helloworld" \
  -l version="region1.zone1"
NAME                                       READY   STATUS    RESTARTS   AGE
helloworld-region1.zone1-86f77cd7b-cpxhv   2/2     Running   0          30s
{{< /text >}}

{{< text bash >}}
$ kubectl get pod --context="${CTX_R1_Z2}" -n sample -l app="helloworld" \
  -l version="region1.zone2"
NAME                                       READY   STATUS    RESTARTS   AGE
helloworld-region1.zone2-86f77cd7b-cpxhv   2/2     Running   0          30s
{{< /text >}}

{{< text bash >}}
$ kubectl get pod --context="${CTX_R2_Z3}" -n sample -l app="helloworld" \
  -l version="region2.zone3"
NAME                                       READY   STATUS    RESTARTS   AGE
helloworld-region2.zone3-86f77cd7b-cpxhv   2/2     Running   0          30s
{{< /text >}}

{{< text bash >}}
$ kubectl get pod --context="${CTX_R3_Z4}" -n sample -l app="helloworld" \
  -l version="region3.zone4"
NAME                                       READY   STATUS    RESTARTS   AGE
helloworld-region3.zone4-86f77cd7b-cpxhv   2/2     Running   0          30s
{{< /text >}}

**¡Felicitaciones!** ¡Configuraste correctamente el sistema y ya estás listo
para empezar las tareas de balanceo de carga por localidad!

## Próximos pasos {#next-steps}

Ahora puedes configurar una de las siguientes opciones de balanceo de carga:

- [Failover por localidad](/es/docs/tasks/traffic-management/locality-load-balancing/failover)

- [Distribución ponderada por localidad](/es/docs/tasks/traffic-management/locality-load-balancing/distribute)

{{< warning >}}
Solo debes configurar una de las opciones de balanceo de carga, ya que son
mutuamente excluyentes. Intentar configurar ambas puede provocar un comportamiento
inesperado.
{{< /warning >}}
