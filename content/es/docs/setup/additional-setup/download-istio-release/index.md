---
title: Descargar la versión de Istio
description: Obtén los archivos necesarios para instalar y explorar Istio.
weight: 30
keywords: [profiles,install,release,istioctl]
owner: istio/wg-environments-maintainers
test: n/a
---

Cada versión de Istio incluye un _archivo de la versión_ que contiene:

- el binario [`istioctl`](/es/docs/ops/diagnostic-tools/istioctl/)
- [perfiles de instalación](/es/docs/setup/additional-setup/config-profiles/) y [charts de Helm](/es/docs/setup/install/helm)
- ejemplos, incluida la aplicación [Bookinfo](/es/docs/examples/bookinfo/)

Se genera un archivo de la versión para cada arquitectura de procesador y sistema operativo compatibles.

## Descargar Istio {#download}

1.  Ve a la página de [versiones de Istio]({{< istio_release_url >}}) para
    descargar el archivo de instalación para tu sistema operativo, o descarga y
    extrae automáticamente la versión más reciente (Linux o macOS):

    {{< text bash >}}
    $ curl -L https://istio.io/downloadIstio | sh -
    {{< /text >}}

    {{< tip >}}
    El comando anterior descarga la versión más reciente (en orden numérico) de Istio.
    Puedes pasar variables en la línea de comandos para descargar una versión específica
    o para sobrescribir la arquitectura del procesador.
    Por ejemplo, para descargar Istio {{< istio_full_version >}} para la arquitectura x86_64,
    ejecuta:

    {{< text bash >}}
    $ curl -L https://istio.io/downloadIstio | ISTIO_VERSION={{< istio_full_version >}} TARGET_ARCH=x86_64 sh -
    {{< /text >}}

    {{< /tip >}}

1.  Muévete al directorio del paquete de Istio. Por ejemplo, si el paquete es
    `istio-{{< istio_full_version >}}`:

    {{< text syntax=bash snip_id=none >}}
    $ cd istio-{{< istio_full_version >}}
    {{< /text >}}

    El directorio de instalación contiene:

    - Aplicaciones de ejemplo en `samples/`
    - El binario cliente [`istioctl`](/es/docs/reference/commands/istioctl) en el
      directorio `bin/`.

1.  Agrega el cliente `istioctl` a tu path (Linux o macOS):

    {{< text bash >}}
    $ export PATH=$PWD/bin:$PATH
    {{< /text >}}
