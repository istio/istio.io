---
title: Jaeger
description: Cómo integrarse con Jaeger.
weight: 28
keywords: [integration,jaeger,tracing]
owner: istio/wg-environments-maintainers
test: n/a
---

[Jaeger](https://www.jaegertracing.io/) es un sistema de trazado distribuido de extremo a extremo y de código abierto
que permite a los usuarios monitorear y solucionar problemas de transacciones en sistemas distribuidos complejos.

## Instalación {#installation}

### Opción 1: Inicio rápido {#option-1-quick-start}

Istio proporciona una instalación de ejemplo básica para poner en marcha Jaeger rápidamente:

{{< text bash >}}
$ kubectl apply -f {{< github_file >}}/samples/addons/jaeger.yaml
{{< /text >}}

Esto desplegará Jaeger en tu clúster. Está pensado solo para demostraciones
y no está ajustado para rendimiento ni seguridad.

### Opción 2: Instalación personalizable {#option-2-customizable-install}

Consulta la [documentación de Jaeger](https://www.jaegertracing.io/) para empezar.
No se necesitan cambios especiales para que Jaeger funcione con Istio.

## Uso {#usage}

Para obtener información sobre cómo usar Jaeger, consulta la
[tarea de Jaeger](/es/docs/tasks/observability/distributed-tracing/jaeger/).
