---
title: Docker Desktop
description: Instrucciones para configurar Docker Desktop para Istio.
weight: 15
skip_seealso: true
aliases:
    - /docs/setup/kubernetes/prepare/platform-setup/docker-for-desktop/
    - /docs/setup/kubernetes/prepare/platform-setup/docker/
    - /docs/setup/kubernetes/platform-setup/docker/
keywords: [platform-setup,kubernetes,docker-desktop]
owner: istio/wg-environments-maintainers
test: no
---

1. Para ejecutar Istio con Docker Desktop, instala una versión que incluya una [versión de Kubernetes soportada](/es/docs/releases/supported-releases#support-status-of-istio-releases)
    ({{< supported_kubernetes_versions >}}).

1. Si quieres ejecutar Istio en el Kubernetes integrado de Docker Desktop, debes aumentar el límite de memoria de Docker
    en el panel *Resources->Advanced* de *Settings...* de Docker Desktop. Asigna al menos 8.0 `GB` de memoria y 4 `CPUs`.

    {{< image width="60%" link="./dockerprefs.png"  caption="Preferencias de Docker"  >}}

    {{< warning >}}
    Los requisitos mínimos de memoria varían. 8 `GB` son suficientes para ejecutar
    Istio y Bookinfo. Si no tienes suficiente memoria asignada en Docker Desktop,
    podrían producirse los siguientes errores:

    - fallos al descargar imágenes
    - fallos por tiempo de espera agotado en los healthchecks
    - fallos de kubectl en el host
    - inestabilidad general de la red del hipervisor

    Puedes liberar recursos adicionales de Docker Desktop con:

    {{< text bash >}}
    $ docker system prune
    {{< /text >}}

    {{< /warning >}}
