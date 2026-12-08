---
title: Kops
description: Instrucciones para configurar Kops para usarlo con Istio.
weight: 33
skip_seealso: true
keywords: [platform-setup,kubernetes,kops]
owner: istio/wg-environments-maintainers
test: no
---

{{< tip >}}
No se requiere ninguna configuración especial para ejecutar Istio en clústeres de Kubernetes de la versión 1.22 o posterior. Para versiones anteriores de Kubernetes, tendrás que seguir realizando estos pasos.
{{< /tip >}}

Si quieres ejecutar el [Secret Discovery Service](https://www.envoyproxy.io/docs/envoy/latest/configuration/security/secret#sds-configuration) (SDS) de Istio para tu mesh en clústeres gestionados por Kops, debes agregar [configuraciones adicionales](https://kubernetes.io/docs/tasks/configure-pod-container/configure-service-account/#service-account-token-volume-projection) para habilitar los volúmenes proyectados de tokens de service account en el api-server.

1. Abre el archivo de configuración:

    {{< text bash >}}
    $ kops edit cluster $YOURCLUSTER
    {{< /text >}}

1. Agrega lo siguiente en el archivo de configuración:

    {{< text yaml >}}
    kubeAPIServer:
        apiAudiences:
        - api
        - istio-ca
        serviceAccountIssuer: kubernetes.default.svc
    {{< /text >}}

1. Realiza la actualización:

    {{< text bash >}}
    $ kops update cluster
    $ kops update cluster --yes
    {{< /text >}}

1. Inicia la actualización continua:

    {{< text bash >}}
    $ kops rolling-update cluster
    $ kops rolling-update cluster --yes
    {{< /text >}}
