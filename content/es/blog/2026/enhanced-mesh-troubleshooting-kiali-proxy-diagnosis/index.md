---
title: "Diagnóstico mejorado de la mesh: cómo Kiali te ayuda a diagnosticar problemas de proxy"
description: Kiali v2.34 muestra la presión de memoria de Envoy en workloads y waypoints, clasifica las causas probables y relaciona los diagnósticos con el historial de salud y la investigación asistida por IA.
publishdate: 2026-11-19
attribution: "Josune Córdoba"
keywords: [istio, kiali, envoy, observability, troubleshooting, ambient, waypoint]
---

Mantener sana tu service mesh significa detectar los problemas antes de que se manifiesten como solicitudes fallidas o bucles de reinicio. [Kiali](https://kiali.io/) lleva tiempo ayudándote a visualizar el tráfico y la configuración; a partir de Kiali v2.34, el diagnóstico da un paso más al resaltar la presión de memoria de `istio-proxy` y orientarte hacia el siguiente paso adecuado mientras el proxy todavía está sano.

En el modelo clásico de sidecar de Istio, ese proxy es [Envoy](https://www.envoyproxy.io/): el contenedor `istio-proxy` inyectado ejecuta Envoy en nombre de tu aplicación. Los ingress gateways y los waypoints de ambient usan el mismo data plane basado en Envoy. A lo largo de este artículo, `proxy`, `sidecar` e `istio-proxy` se refieren a ese proceso de Envoy, salvo que mencionemos explícitamente `ztunnel` de ambient, que es un componente aparte.

El uso elevado de memoria en Envoy es fácil de pasar por alto en producción. Hasta que un pod alcanza su límite o el kubelet lo desaloja, puede que no notes nada raro a menos que estés mirando los dashboards adecuados. Kiali añade un indicador de memoria a nivel de workload que avisa cuando un proxy se acerca a sus límites:

{{< image width="90%" link="./envoy-indicator-workload-details.png" caption="Indicador de Envoy en la página de detalles del workload" >}}

Desde ese indicador puedes saltar directamente a la página dedicada de Envoy Overview. Allí, Kiali resume las señales de configuración y rendimiento, resalta posibles cuellos de botella de memoria y conecta las tendencias relacionadas para que puedas decidir si limitar el alcance de la configuración, ajustar los límites o atender la carga antes de que la memoria provoque una interrupción.

{{< image width="50%" link="./envoy-tooltip-degraded-state.png" caption="Tooltip de Envoy mostrando una causa probable de un estado degradado de memoria" >}}

## Dentro de Envoy Overview

La pestaña Envoy Overview es un dashboard enfocado: un resumen de la configuración, un estado basado en umbrales en un banner y gráficas que responden a una pregunta práctica: ¿por qué este proxy usa tanta memoria? Cuando la memoria es alta, Kiali clasifica la situación en una de estas categorías de orientación:

- **Configuraciones grandes**: Configuración dinámica pesada (muchos clusters, listeners o rutas), que a menudo puedes reducir con el [alcance de configuración](/es/docs/ops/configuration/mesh/configuration-scoping/) de Istio.
- **Tráfico activo intenso**: El proxy simplemente está gestionando un gran volumen de solicitudes o conexiones en vivo.

{{< image width="90%" link="./envoy-overview-tab.png" caption="Pestaña Envoy Overview con el estado de la memoria y su contexto" >}}

### Cómo se calcula el estado de la memoria

Kiali marca la memoria como alta cuando el pico de memoria de istio-proxy en el rango de tiempo seleccionado supera un umbral de advertencia para el pod con más presión del workload. Da preferencia a las métricas del working set del contenedor; si no están disponibles, recurre a la memoria asignada por Envoy. Los límites se evalúan por pod, usando las anotaciones del sidecar y/o `container_spec_memory_limit_bytes`.

Cuando se establece un límite de memoria para el proxy (por ejemplo, en los [waypoint proxies](/es/docs/ambient/overview/#waypoint-proxies)), el umbral de advertencia es el 70 % de ese límite. Si no hay límite, Kiali usa valores predeterminados fijos que difieren entre sidecars y gateways o waypoints.

La advertencia solo significa que la memoria está por encima del umbral. Etiquetas como "configuración" frente a "tráfico" provienen de indicios independientes (número de clusters, tasas de solicitudes, conexiones y tasas de bytes); no modifican el cálculo de memoria subyacente.

### Configuración grande de Envoy

Si la memoria está por encima del umbral y los clusters activos superan el límite de configuración grande (100 para sidecars, 150 para gateways y waypoints), eso suele correlacionarse con una mayor memoria del proxy. Cuando el tráfico no es intenso, Kiali señala la configuración como la causa más probable.

{{< image width="90%" link="./large-envoy-configuration-clusters.png" caption="Un gran número de clusters activos puede elevar la memoria del proxy" >}}

### Tráfico activo

Si la memoria está por encima del umbral y hay al menos una señal de "intensidad", Kiali pone el énfasis en la carga. Intenso significa aproximadamente ≥ 100 solicitudes HTTP/s, ≥ 10 conexiones activas (cuando Kiali puede medirlas) o ≥ 256 KiB/s de bytes TCP (habitual en los waypoints). Cuando la huella del clúster ya es grande, cualquier señal de intensidad inclina la etiqueta hacia el tráfico; con una huella pequeña, el tráfico intenso es la razón principal para culpar a la carga en lugar de a la configuración.

{{< image width="90%" link="./high-traffic-proxy-memory.png" caption="Las tasas altas de tráfico pueden elevar la memoria del proxy" >}}

### Cuando la causa no está clara

La memoria puede ser alta sin que la huella de configuración sea grande ni se alcance ningún umbral de intensidad, o pueden faltar las métricas de memoria. En esos casos la interfaz sigue mostrando la memoria elevada, pero la clasificación se mantiene neutral.

Estas etiquetas son orientativas, no un veredicto definitivo sobre la causa raíz. Los umbrales no son configurables en v2.34; si necesitas límites ajustables para tu entorno, comparte tus comentarios con la [comunidad de Kiali](https://github.com/kiali/kiali/issues).

### Gráfica de memoria frente a conexiones

La gráfica de Envoy Overview muestra a lo largo del tiempo el working set de istio-proxy y la memoria asignada por Envoy. Cuando se establece un límite de memoria, la gráfica también muestra el límite y una línea de advertencia al 70 %. El eje derecho muestra las conexiones activas en el mismo rango para que puedas correlacionar el crecimiento de la memoria con la carga.

## Ambient mesh y waypoint proxies

En modo ambient, los workloads no ejecutan un sidecar, por lo que no verás el indicador de memoria de Envoy en los pods de aplicación. Kiali sigue ofreciendo los mismos diagnósticos para los waypoint proxies, que pueden soportar una carga L4 (y algunas cargas L7) elevada y necesitan señales de dimensionamiento precisas.

{{< image width="90%" link="./waypoint-envoy-overview.png" caption="Envoy Overview de un waypoint proxy" >}}

Los waypoints dependen más de las métricas L4 y usan umbrales de tráfico distintos porque se espera una carga mayor:

- **Sidecars y gateways**: La clasificación da prioridad a las solicitudes HTTP/s; si el tráfico HTTP es cero pero hay bytes TCP, se usan las tasas de bytes.
- **Waypoints**: El tráfico se clasifica siempre usando las tasas de bytes TCP, porque el waypoint suele operar en L4 y las estadísticas HTTP de downstream pueden no estar presentes; las métricas TCP de Istio (y las métricas HTTP cuando están disponibles) cubren ese vacío.

Estos diagnósticos de memoria se incluyen a partir de Kiali v2.34.

## Investigaciones en profundidad

Más allá de la visibilidad de la memoria del proxy, v2.34 mejora la forma de investigar problemas de la mesh a lo largo del tiempo. Cuando el almacenamiento de métricas de salud está habilitado, Kiali puede conservar hasta siete días de historial de salud de workloads, aplicaciones, servicios y namespaces. Desde la vista general de diagnóstico puedes reproducir el historial del grafo o saltar a los logs, trazas y métricas relacionados.

{{< image width="90%" link="./health-status-ribbon.png" caption="Cinta de estado de salud con contexto histórico" >}}

Cuando el [asistente de Kiali](https://kiali.io/docs/ai/kiali-chatbot/) está habilitado, puedes ejecutar análisis basados en prompts para ventanas de tiempo concretas. Esto ayuda cuando estás correlacionando un pico de memoria con despliegues o cambios de tráfico.

{{< image width="30%"
    link="./kiali-ai-investigation-prompt.png"
    caption="Prompt con un clic para iniciar una investigación asistida por IA"
>}}

Con estas capacidades, Kiali te ayuda a detectar a tiempo los problemas de rendimiento del proxy y te da el contexto para resolver más rápido los problemas de la service mesh, ya sea que uses sidecars clásicos, gateways o waypoints de ambient.

_Una versión de este artículo se publicó por primera vez en [el blog de Kiali en Medium](https://medium.com/kialiproject/enhanced-mesh-troubleshooting-how-kiali-can-help-you-diagnose-proxy-issues-1f4e65104c40). Síguenos allí para recibir actualizaciones con más frecuencia._
