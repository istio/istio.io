---
title: Kiali
description: Información sobre cómo integrarse con Kiali.
weight: 29
keywords: [integration,kiali]
owner: istio/wg-environments-maintainers
test: no
---

[Kiali](https://kiali.io/) es una consola de observabilidad para Istio con capacidades de configuración y validación del service mesh.
Te ayuda a entender la estructura y el estado de tu service mesh monitoreando el flujo de tráfico para inferir la topología e informar de errores.
Kiali proporciona métricas detalladas y una integración básica con [Grafana](/es/docs/ops/integrations/grafana), que se puede usar para consultas avanzadas.
El trazado distribuido se proporciona mediante la integración con [Jaeger](/es/docs/ops/integrations/jaeger).

## Instalación {#installation}

### Opción 1: Inicio rápido {#option-1-quick-start}

Istio proporciona una instalación de ejemplo básica para poner en marcha Kiali rápidamente:

{{< text bash >}}
$ kubectl apply -f {{< github_file >}}/samples/addons/kiali.yaml
{{< /text >}}

Esto desplegará Kiali en tu clúster. Está pensado solo para demostraciones y no está ajustado para rendimiento ni seguridad.

{{< idea >}}
Si usas este YAML de ejemplo y planeas exponer públicamente la instalación de Kiali
resultante, asegúrate de cambiar la `signing_key` en el ConfigMap de Kiali cuando uses una
estrategia de autenticación distinta de `anonymous`.
{{< /idea >}}

### Opción 2: Instalación personalizable {#option-2-customizable-install}

El proyecto Kiali ofrece su propia [guía de inicio rápido](https://kiali.io/docs/installation/quick-start)
y [métodos de instalación personalizables](https://kiali.io/docs/installation/installation-guide).
Recomendamos que los usuarios en producción sigan esas instrucciones para asegurarse de mantenerse al día con las últimas versiones y las mejores prácticas.

## Uso {#usage}

Para obtener más información sobre cómo usar Kiali, consulta la tarea [Visualizar tu mesh](/es/docs/tasks/observability/kiali/).
