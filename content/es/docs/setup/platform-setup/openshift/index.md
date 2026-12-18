---
title: OpenShift
description: Instrucciones para configurar un clúster de OpenShift para Istio.
weight: 55
skip_seealso: true
aliases:
    - /docs/setup/kubernetes/prepare/platform-setup/openshift/
    - /docs/setup/kubernetes/platform-setup/openshift/
keywords: [platform-setup,openshift]
owner: istio/wg-environments-maintainers
test: no
---

Sigue estas instrucciones para preparar un clúster de OpenShift para Istio.

Instala Istio con el perfil de OpenShift:

{{< text bash >}}
$ istioctl install --set profile=openshift
{{< /text >}}

Una vez completada la instalación, expón una ruta de OpenShift para el ingress gateway.

{{< text bash >}}
$ oc -n istio-system expose svc/istio-ingressgateway --port=http2
{{< /text >}}
