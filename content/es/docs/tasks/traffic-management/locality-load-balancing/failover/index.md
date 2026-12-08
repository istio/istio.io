---
title: Failover por localidad
description: Esta tarea muestra cómo configurar tu mesh para el failover por localidad.
weight: 10
keywords: [locality,load balancing,priority,prioritized,kubernetes,multicluster]
test: yes
owner: istio/wg-networking-maintainers
---
Sigue esta guía para configurar tu mesh para el failover por localidad.

Antes de continuar, asegúrate de completar los pasos indicados en
[Antes de empezar](/es/docs/tasks/traffic-management/locality-load-balancing/before-you-begin).

En esta tarea, usarás el pod `curl` en `region1.zone1` como origen de las
solicitudes al servicio `HelloWorld`. Luego provocarás fallos que
causarán un failover entre localidades en la siguiente secuencia:

{{< image width="75%"
    link="sequence.svg"
    caption="Secuencia de failover por localidad"
    >}}

Internamente, se usan las [prioridades de Envoy](https://www.envoyproxy.io/docs/envoy/latest/intro/arch_overview/upstream/load_balancing/priority.html)
para controlar el failover. Estas prioridades se asignarán de la siguiente manera para
el tráfico que se origina en el pod `curl` (en `region1` `zone1`):

Prioridad | Localidad | Detalles
-------- | -------- | -------
0 | `region1.zone1` | Coinciden la región, la zona y la subzona.
1 | Ninguna | Como esta tarea no usa subzonas, no hay coincidencias para una subzona diferente.
2 | `region1.zone2` | Zona diferente dentro de la misma región.
3 | `region2.zone3` | No hay coincidencia; sin embargo, hay un failover definido para `region1`->`region2`.
4 | `region3.zone4` | No hay coincidencia ni failover definido para `region1`->`region3`.

## Configurar el failover por localidad {#configure-locality-failover}

Aplica una `DestinationRule` que configure lo siguiente:

- [Detección de anomalías](/es/docs/reference/config/networking/destination-rule/#OutlierDetection)
  para el servicio `HelloWorld`. Esto es necesario para que el failover
  funcione correctamente. En particular, configura los proxies sidecar para que sepan
  cuándo los endpoints de un servicio no están saludables, lo que termina provocando un failover
  a la siguiente localidad.

- Política de [failover](/es/docs/reference/config/networking/destination-rule/#LocalityLoadBalancerSetting-Failover)
  entre regiones. Esto garantiza que el failover más allá del límite de una región
  se comporte de forma predecible.

- Política de [pool de conexiones](/es/docs/reference/config/networking/destination-rule/#ConnectionPoolSettings-http)
  que obliga a cada solicitud HTTP a usar una conexión nueva. Esta tarea utiliza
  la función de [drenado](https://www.envoyproxy.io/docs/envoy/latest/intro/arch_overview/operations/draining) de Envoy
  para forzar un failover a la siguiente localidad. Una vez drenado, Envoy rechazará
  las nuevas solicitudes de conexión. Como cada solicitud usa una conexión nueva, esto provoca un failover
  inmediatamente después del drenado. **Esta configuración se usa solo con fines de demostración.**

{{< text bash >}}
$ kubectl --context="${CTX_PRIMARY}" apply -n sample -f - <<EOF
apiVersion: networking.istio.io/v1
kind: DestinationRule
metadata:
  name: helloworld
spec:
  host: helloworld.sample.svc.cluster.local
  trafficPolicy:
    connectionPool:
      http:
        maxRequestsPerConnection: 1
    loadBalancer:
      simple: ROUND_ROBIN
      localityLbSetting:
        enabled: true
        failover:
          - from: region1
            to: region2
    outlierDetection:
      consecutive5xxErrors: 1
      interval: 1s
      baseEjectionTime: 1m
EOF
{{< /text >}}

## Verificar que el tráfico permanece en `region1.zone1` {#verify-traffic-stays-in-region1zone1}

Llama al servicio `HelloWorld` desde el pod `curl`:

{{< text bash >}}
$ kubectl exec --context="${CTX_R1_Z1}" -n sample -c curl \
  "$(kubectl get pod --context="${CTX_R1_Z1}" -n sample -l \
  app=curl -o jsonpath='{.items[0].metadata.name}')" \
  -- curl -sSL helloworld.sample:5000/hello
Hello version: region1.zone1, instance: helloworld-region1.zone1-86f77cd7b-cpxhv
{{< /text >}}

Verifica que la `version` en la respuesta sea `region1.zone`.

Repite esto varias veces y verifica que la respuesta sea siempre la misma.

## Failover a `region1.zone2` {#failover-to-region1zone2}

A continuación, provoca un failover a `region1.zone2`. Para ello,
[drena el proxy sidecar de Envoy](https://www.envoyproxy.io/docs/envoy/latest/intro/arch_overview/operations/draining#draining)
de `HelloWorld` en `region1.zone1`:

{{< text bash >}}
$ kubectl --context="${CTX_R1_Z1}" exec \
  "$(kubectl get pod --context="${CTX_R1_Z1}" -n sample -l app=helloworld \
  -l version=region1.zone1 -o jsonpath='{.items[0].metadata.name}')" \
  -n sample -c istio-proxy -- curl -sSL -X POST localhost:15000/drain_listeners
{{< /text >}}

Llama al servicio `HelloWorld` desde el pod `curl`:

{{< text bash >}}
$ kubectl exec --context="${CTX_R1_Z1}" -n sample -c curl \
  "$(kubectl get pod --context="${CTX_R1_Z1}" -n sample -l \
  app=curl -o jsonpath='{.items[0].metadata.name}')" \
  -- curl -sSL helloworld.sample:5000/hello
Hello version: region1.zone2, instance: helloworld-region1.zone2-86f77cd7b-cpxhv
{{< /text >}}

La primera llamada fallará, lo que provoca el failover. Repite el comando
varias veces más y verifica que la `version` en la respuesta sea siempre
`region1.zone2`.

## Failover a `region2.zone3` {#failover-to-region2zone3}

Ahora provoca un failover a `region2.zone3`. Como hiciste antes, configura
el `HelloWorld` de `region1.zone2` para que falle al recibir llamadas:

{{< text bash >}}
$ kubectl --context="${CTX_R1_Z2}" exec \
  "$(kubectl get pod --context="${CTX_R1_Z2}" -n sample -l app=helloworld \
  -l version=region1.zone2 -o jsonpath='{.items[0].metadata.name}')" \
  -n sample -c istio-proxy -- curl -sSL -X POST localhost:15000/drain_listeners
{{< /text >}}

Llama al servicio `HelloWorld` desde el pod `curl`:

{{< text bash >}}
$ kubectl exec --context="${CTX_R1_Z1}" -n sample -c curl \
  "$(kubectl get pod --context="${CTX_R1_Z1}" -n sample -l \
  app=curl -o jsonpath='{.items[0].metadata.name}')" \
  -- curl -sSL helloworld.sample:5000/hello
Hello version: region2.zone3, instance: helloworld-region2.zone3-86f77cd7b-cpxhv
{{< /text >}}

La primera llamada fallará, lo que provoca el failover. Repite el comando
varias veces más y verifica que la `version` en la respuesta sea siempre
`region2.zone3`.

## Failover a `region3.zone4` {#failover-to-region3zone4}

Ahora provoca un failover a `region3.zone4`. Como hiciste antes, configura
el `HelloWorld` de `region2.zone3` para que falle al recibir llamadas:

{{< text bash >}}
$ kubectl --context="${CTX_R2_Z3}" exec \
  "$(kubectl get pod --context="${CTX_R2_Z3}" -n sample -l app=helloworld \
  -l version=region2.zone3 -o jsonpath='{.items[0].metadata.name}')" \
  -n sample -c istio-proxy -- curl -sSL -X POST localhost:15000/drain_listeners
{{< /text >}}

Llama al servicio `HelloWorld` desde el pod `curl`:

{{< text bash >}}
$ kubectl exec --context="${CTX_R1_Z1}" -n sample -c curl \
  "$(kubectl get pod --context="${CTX_R1_Z1}" -n sample -l \
  app=curl -o jsonpath='{.items[0].metadata.name}')" \
  -- curl -sSL helloworld.sample:5000/hello
Hello version: region3.zone4, instance: helloworld-region3.zone4-86f77cd7b-cpxhv
{{< /text >}}

La primera llamada fallará, lo que provoca el failover. Repite el comando
varias veces más y verifica que la `version` en la respuesta sea siempre
`region3.zone4`.

**¡Felicitaciones!** ¡Configuraste correctamente el failover por localidad!

## Próximos pasos {#next-steps}

[Limpia](/es/docs/tasks/traffic-management/locality-load-balancing/cleanup)
los recursos y archivos de esta tarea.
