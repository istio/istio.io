---
title: Minikube
description: Instrucciones para configurar minikube para Istio.
weight: 50
skip_seealso: true
aliases:
    - /docs/setup/kubernetes/prepare/platform-setup/minikube/
    - /docs/setup/kubernetes/platform-setup/minikube/
keywords: [platform-setup,kubernetes,minikube]
owner: istio/wg-environments-maintainers
test: no
---

Sigue estas instrucciones para preparar minikube para la instalación de Istio con recursos
suficientes para ejecutar Istio y algunas aplicaciones básicas.

## Prerrequisitos {#prerequisites}

- Se requieren privilegios de administrador para ejecutar minikube.

- Para habilitar el [Secret Discovery Service](https://www.envoyproxy.io/docs/envoy/latest/configuration/security/secret#sds-configuration) (SDS) para tu mesh, debes agregar [configuraciones adicionales](https://kubernetes.io/docs/tasks/configure-pod-container/configure-service-account/#service-account-token-volume-projection) a tu despliegue de Kubernetes.
Consulta la [documentación de referencia de `api-server`](https://kubernetes.io/docs/reference/command-line-tools-reference/kube-apiserver/) para ver los flags más actualizados.

## Pasos de instalación {#installation-steps}

1.  Instala la versión más reciente de
    [minikube](https://kubernetes.io/docs/tasks/tools/#minikube) y un
    [driver de hipervisor para minikube](https://minikube.sigs.k8s.io/docs/start/#install-a-hypervisor).

1.  Si no usas el driver por defecto, configura el driver de hipervisor de minikube.

    Por ejemplo, si instalaste el hipervisor KVM, configura el `driver`
    en la configuración de minikube con el siguiente comando:

    {{< text bash >}}
    $ minikube config set driver kvm2
    {{< /text >}}

1.  Inicia minikube con 16384 `MB` de memoria y 4 `CPUs`. Este ejemplo usa la versión **1.26.1** de Kubernetes.
    Puedes cambiar la versión por cualquier versión de Kubernetes soportada por Istio modificando el
    valor de `--kubernetes-version`:

    {{< text bash >}}
    $ minikube start --memory=16384 --cpus=4 --kubernetes-version=v1.26.1
    {{< /text >}}

    Según el hipervisor que uses y la plataforma en la que se ejecute el hipervisor,
    los requisitos mínimos de memoria varían. 16384 `MB` son suficientes para ejecutar
    Istio y bookinfo.

    {{< tip >}}
    Si no tienes suficiente RAM asignada a la máquina
    virtual de minikube, podrían producirse los siguientes errores:

    - fallos al descargar imágenes
    - fallos por tiempo de espera agotado en los healthchecks
    - fallos de kubectl en el host
    - inestabilidad general de la red de la máquina virtual y del host
    - bloqueo completo de la máquina virtual
    - reinicios del host por el watchdog de NMI

    Una forma eficaz de monitorear el uso de memoria en minikube es conectarte por `ssh` a la máquina virtual de minikube
    y, desde ese prompt, ejecutar el comando top:

    {{< text bash >}}
    $ minikube ssh
    {{< /text >}}

    {{< text bash >}}
    $ top
    GiB Mem : 12.4/15.7
    {{< /text >}}

    Esto muestra 12.4GiB usados de los 15.7 GiB de RAM disponibles en la máquina
    virtual. Estos datos se generaron con el hipervisor VMWare Fusion en una
    Macbook Pro 13" con 16GiB de RAM ejecutando Istio 1.2 con bookinfo instalado.
    {{< /tip >}}

1.  (Opcional, recomendado) Si quieres que minikube proporcione un balanceador de carga para que lo use
    Istio, puedes usar la funcionalidad
    [minikube tunnel](https://minikube.sigs.k8s.io/docs/tasks/loadbalancer/#using-minikube-tunnel).
    Ejecuta este comando en otra terminal, ya que la funcionalidad minikube tunnel bloqueará tu
    terminal para mostrar información de diagnóstico sobre la red:

    {{< text bash >}}
    $ minikube tunnel
    {{< /text >}}

    {{< warning >}}
    A veces minikube no limpia correctamente la red del túnel. Para forzar una limpieza
    correcta:

    {{< text bash >}}
    $ minikube tunnel --cleanup
    {{< /text >}}

    {{< /warning >}}
