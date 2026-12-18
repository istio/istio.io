---
title: Tencent Cloud
description: Instrucciones para configurar Istio rápidamente en Tencent Cloud.
weight: 65
skip_seealso: true
keywords: [platform-setup,tencent-cloud-mesh,tcm,tencent-cloud,tencentcloud]
owner: istio/wg-environments-maintainers
test: n/a
---

## Prerrequisitos {#prerequisites}

Sigue estas instrucciones para preparar un clúster de [Tencent Kubernetes Engine](https://intl.cloud.tencent.com/products/tke) o de [Elastic Kubernetes Service](https://intl.cloud.tencent.com/product/eks) para Istio.

Puedes desplegar un clúster de Kubernetes en Tencent Cloud mediante [Tencent Kubernetes Engine](https://intl.cloud.tencent.com/document/product/457/40029) o [Elastic Kubernetes Service](https://intl.cloud.tencent.com/document/product/457/34048), que son totalmente compatibles con Istio.

{{< image link="./tke.png" caption="Crear el clúster" >}}

## Procedimiento {#procedure}

Después de crear un clúster de Tencent Kubernetes Engine o de Elastic Kubernetes Service, puedes empezar rápidamente a desplegar y usar Istio con [Tencent Cloud Mesh](https://cloud.tencent.com/product/tcm):

{{< image link="./tcm.png" caption="Crear un Tencent Cloud Mesh" >}}

1. Inicia sesión en la `Container Service console` y haz clic en **Service Mesh** en el panel de navegación de la izquierda para entrar en la página **Service Mesh**.

1. Haz clic en el botón **Create** en la esquina superior izquierda.

1. Introduce el nombre del mesh.

    {{< tip >}}
    El nombre del mesh puede tener entre 1 y 60 caracteres y puede contener números, caracteres chinos, letras del alfabeto inglés y guiones (-).
    {{< /tip >}}

1. Selecciona la **Region** y la **Zone** en las que se encuentra el clúster.

1. Elige la versión de Istio.

1. Elige el modo del service mesh: `Managed Mesh` o `Stand-Alone Mesh`.

    {{< tip >}}
    Tencent Cloud Mesh admite **Stand-Alone Mesh** (Istiod se ejecuta en el clúster del usuario y lo gestionan los usuarios) y **Managed Mesh** (Istiod lo gestiona el equipo de Tencent Cloud Mesh).
    {{< /tip >}}

1. Configura la política de tráfico de egress: `Register Only` o `Allow Any`.

1. Elige el clúster de **Tencent Kubernetes Engine** o de **Elastic Kubernetes Service** relacionado.

1. Elige si quieres habilitar la inyección de sidecar en los namespaces seleccionados.

1. Configura el bloque de direcciones IP al que las solicitudes externas acceden directamente sin pasar por el sidecar; el tráfico de esas solicitudes externas no podrá usar la gestión de tráfico, la observabilidad ni otras funcionalidades de Istio.

1. Elige si quieres habilitar **SideCar Readiness Guarantee**. Si está habilitado, los contenedores de la aplicación se crearán después de que el sidecar esté en ejecución.

1. Configura el Ingress Gateway y el Egress Gateway.

{{< image link="./tps.png" caption="Configurar la observabilidad" >}}

1. Configura la observabilidad de métricas, trazado y logs.

    {{< tip >}}
    Además de los servicios de Cloud Monitor por defecto, puedes elegir habilitar servicios externos avanzados como [Managed Service for Prometheus](https://intl.cloud.tencent.com/document/product/457/38824?has_map=1) y [Cloud Log Service](https://intl.cloud.tencent.com/product/cls).
    {{< /tip >}}

Después de completar estos pasos, puedes confirmar la creación de Istio y empezar a usar Istio en Tencent Cloud Mesh.
