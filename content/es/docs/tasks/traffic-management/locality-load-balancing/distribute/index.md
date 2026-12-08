---
title: Distribución ponderada por localidad
description: Esta guía muestra cómo configurar la distribución por localidad.
weight: 20
keywords: [locality,load balancing,kubernetes,multicluster]
test: yes
owner: istio/wg-networking-maintainers
---
Sigue esta guía para configurar la distribución del tráfico entre localidades.

Antes de continuar, asegúrate de completar los pasos indicados en
[Antes de empezar](/es/docs/tasks/traffic-management/locality-load-balancing/before-you-begin).

En esta tarea, usarás el pod `curl` en `region1` `zone1` como origen de las
solicitudes al servicio `HelloWorld`. Configurarás Istio con la siguiente
distribución entre localidades:

Región | Zona | % del tráfico
------ | ---- | ------------
`region1` | `zone1` | 70
`region1` | `zone2` | 20
`region2` | `zone3` | 0
`region3` | `zone4` | 10

{{< tip >}}
Istio lee la localidad del nodo en el que se ejecuta el pod. Usa la etiqueta de [localidad de topología](/docs/reference/config/labels/#TopologyLocality) para sobrescribirla.
{{< /tip >}}

## Configurar la distribución ponderada {#configure-weighted-distribution}

Aplica una `DestinationRule` que configure lo siguiente:

- [Detección de anomalías](/es/docs/reference/config/networking/destination-rule/#OutlierDetection)
  para el servicio `HelloWorld`. Esto es necesario para que la distribución
  funcione correctamente. En particular, configura los proxies sidecar para que sepan
  cuándo los endpoints de un servicio no están saludables.

- [Distribución ponderada](https://www.envoyproxy.io/docs/envoy/latest/intro/arch_overview/upstream/load_balancing/locality_weight.html?highlight=weight)
  para el servicio `HelloWorld`, como se describe en la tabla anterior.

{{< text bash >}}
$ kubectl --context="${CTX_PRIMARY}" apply -n sample -f - <<EOF
apiVersion: networking.istio.io/v1
kind: DestinationRule
metadata:
  name: helloworld
spec:
  host: helloworld.sample.svc.cluster.local
  trafficPolicy:
    loadBalancer:
      localityLbSetting:
        enabled: true
        distribute:
        - from: region1/zone1/*
          to:
            "region1/zone1/*": 70
            "region1/zone2/*": 20
            "region3/zone4/*": 10
    outlierDetection:
      consecutive5xxErrors: 100
      interval: 1s
      baseEjectionTime: 1m
EOF
{{< /text >}}

## Verificar la distribución {#verify-the-distribution}

Llama al servicio `HelloWorld` desde el pod `curl`:

{{< text bash >}}
$ kubectl exec --context="${CTX_R1_Z1}" -n sample -c curl \
  "$(kubectl get pod --context="${CTX_R1_Z1}" -n sample -l \
  app=curl -o jsonpath='{.items[0].metadata.name}')" \
  -- curl -sSL helloworld.sample:5000/hello
{{< /text >}}

Repite esto varias veces y verifica que el número de respuestas
de cada pod coincida con el porcentaje esperado de la tabla al principio de
esta guía.

**¡Felicitaciones!** ¡Configuraste correctamente la distribución por localidad!

## Próximos pasos {#next-steps}

[Limpia](/es/docs/tasks/traffic-management/locality-load-balancing/cleanup)
los recursos y archivos de esta tarea.
