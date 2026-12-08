---
title: MicroK8s
description: Instrucciones para configurar MicroK8s para usarlo con Istio.
weight: 45
skip_seealso: true
aliases:
    - /docs/setup/kubernetes/prepare/platform-setup/MicroK8s/
    - /docs/setup/kubernetes/platform-setup/MicroK8s/
keywords: [platform-setup,kubernetes,MicroK8s]
owner: istio/wg-environments-maintainers
test: no
---

Esta página se actualizó por última vez el 28 de agosto de 2019.

{{< boilerplate untested-document >}}

Sigue estas instrucciones para preparar MicroK8s para usar Istio.

{{< warning >}}
Se requieren privilegios de administrador para ejecutar MicroK8s.
{{< /warning >}}

1.  Instala la versión más reciente de [MicroK8s](https://microk8s.io) con el comando

    {{< text bash >}}
    $ sudo snap install microk8s --classic
    {{< /text >}}

1.  Habilita Istio con el siguiente comando:

    {{< text bash >}}
    $ microk8s.enable istio
    {{< /text >}}

1.  Cuando se te pregunte, elige si quieres exigir la autenticación con TLS mutuo entre sidecars.
    Si tienes un despliegue mixto con servicios con y sin Istio habilitado, o no estás seguro, elige No.

Ejecuta el siguiente comando para comprobar el progreso del despliegue:

    {{< text bash >}}
    $ watch microk8s.kubectl get all --all-namespaces
    {{< /text >}}
