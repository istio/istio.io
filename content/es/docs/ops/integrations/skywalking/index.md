---
title: Apache SkyWalking
description: Cómo integrarse con Apache SkyWalking.
weight: 32
keywords: [integration,skywalking,tracing]
owner: istio/wg-environments-maintainers
test: no
---

[Apache SkyWalking](http://skywalking.apache.org) es un sistema de monitoreo del rendimiento de aplicaciones (APM), diseñado especialmente para
arquitecturas de microservicios, cloud native y basadas en contenedores. SkyWalking es una solución integral de observabilidad que no solo
proporciona capacidad de trazado distribuido como Jaeger y Zipkin, capacidad de métricas como Prometheus y Grafana, y capacidad de logs como Kiali,
sino que también extiende la observabilidad a muchos otros escenarios, como asociar los logs con las trazas, recopilar eventos del sistema,
asociar los eventos con las métricas, perfilar el rendimiento de los servicios con eBPF, etc.

## Instalación {#installation}

### Opción 1: Inicio rápido {#option-1-quick-start}

Istio proporciona una instalación de ejemplo básica para poner en marcha SkyWalking rápidamente:

{{< text bash >}}
$ kubectl apply -f @samples/addons/extras/skywalking.yaml@
{{< /text >}}

Esto desplegará SkyWalking en tu clúster. Está pensado solo para demostraciones y no está ajustado para rendimiento ni seguridad.

Por defecto, los proxies de Istio no envían trazas a SkyWalking. También tendrás que habilitar el proveedor de extensión de trazado de SkyWalking agregando
los siguientes campos a tu configuración:

{{< text yaml >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  meshConfig:
    extensionProviders:
      - skywalking:
          service: tracing.istio-system.svc.cluster.local
          port: 11800
        name: skywalking
    defaultProviders:
        tracing:
        - "skywalking"
{{< /text >}}

### Opción 2: Instalación personalizable {#option-2-customizable-install}

Consulta la [documentación de SkyWalking](http://skywalking.apache.org) para empezar. No se necesitan cambios especiales para que SkyWalking funcione con Istio.

Una vez instalado SkyWalking, recuerda modificar la opción `--set meshConfig.extensionProviders[0].skywalking.service` para que apunte al despliegue `skywalking-oap`.
Consulta [`ProxyConfig.Tracing`](/es/docs/reference/config/istio.mesh.v1alpha1/#Tracing) para ver configuraciones avanzadas, como los ajustes de TLS.

## Uso {#usage}

Para obtener información sobre cómo usar SkyWalking, consulta la [tarea de SkyWalking](/es/docs/tasks/observability/distributed-tracing/skywalking/).
