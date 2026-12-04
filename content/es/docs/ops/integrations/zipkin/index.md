---
title: Zipkin
description: Cómo integrarse con Zipkin.
weight: 32
keywords: [integration,zipkin,tracing]
owner: istio/wg-environments-maintainers
test: n/a
---

[Zipkin](https://zipkin.io/) es un sistema de trazado distribuido. Ayuda a recopilar los datos de tiempos necesarios para solucionar problemas de latencia en arquitecturas de servicios. Sus funcionalidades incluyen tanto la recopilación como la consulta de estos datos.

## Instalación {#installation}

### Opción 1: Inicio rápido {#option-1-quick-start}

Istio proporciona una instalación de ejemplo básica para poner en marcha Zipkin rápidamente:

{{< text bash >}}
$ kubectl apply -f {{< github_file >}}/samples/addons/extras/zipkin.yaml
{{< /text >}}

Esto desplegará Zipkin en tu clúster. Está pensado solo para demostraciones y no está ajustado para rendimiento ni seguridad.

### Opción 2: Instalación personalizable {#option-2-customizable-install}

Consulta la [documentación de Zipkin](https://zipkin.io/) para empezar. No se necesitan cambios especiales para que Zipkin funcione con Istio.

## Uso {#usage}

Para obtener información sobre cómo usar Zipkin, consulta la [tarea de Zipkin](/es/docs/tasks/observability/distributed-tracing/zipkin/).
