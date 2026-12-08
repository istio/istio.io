---
title: Instalar Istio con Pod Security Admission
description: Instala y usa Istio con el controlador de admisión Pod Security.
weight: 70
aliases:
    - /docs/setup/kubernetes/install/pod-security-admission
    - /docs/setup/kubernetes/additional-setup/pod-security-admission
keywords: [psa]
owner: istio/wg-networking-maintainers
test: yes
---

Sigue esta guía para instalar, configurar y usar un mesh de Istio con el controlador de admisión Pod Security
([PSA](https://kubernetes.io/docs/concepts/security/pod-security-admission/)) aplicando la [política](https://kubernetes.io/docs/concepts/security/pod-security-standards/) `baseline` en los namespaces del mesh.

Por defecto, Istio inyecta un init container, `istio-init`, en los pods desplegados en
el mesh. El `istio-init` requiere que el usuario o la
service account que despliega pods en el mesh tenga suficientes permisos de RBAC de Kubernetes
para desplegar [contenedores con las capacidades `NET_ADMIN` y `NET_RAW`](https://kubernetes.io/docs/tasks/configure-pod-container/security-context/#set-capabilities-for-a-container).

Sin embargo, la política `baseline` no incluye `NET_ADMIN` ni `NET_RAW` entre sus [capacidades permitidas](https://kubernetes.io/docs/concepts/security/pod-security-standards/#baseline). Para evitar aplicar la política `privileged` en todos los namespaces incluidos en el mesh, es necesario usar el mesh de Istio con el [plugin Container Network Interface de Istio](/es/docs/setup/additional-setup/cni/). El DaemonSet `istio-cni-node` del namespace `istio-system` requiere volúmenes `hostPath` para acceder a los directorios locales de CNI. Como esto no está permitido en la política `baseline`, el namespace donde se desplegará el DaemonSet de CNI debe aplicar la [política](https://kubernetes.io/docs/concepts/security/pod-security-standards/#privileged) `privileged`. Por defecto, este namespace es `istio-system`.

{{< warning >}}
Los namespaces del mesh también pueden usar la [política](https://kubernetes.io/docs/concepts/security/pod-security-standards/#baseline) `restricted`. Tendrás que configurar el `seccompProfile` de tus aplicaciones según las especificaciones de la política.
{{< /warning >}}

## Instalar Istio con PSA {#install-istio-with-psa}

1. Crea el namespace `istio-system` y etiquétalo para aplicar la política `privileged`.

    {{< text bash >}}
    $ kubectl create namespace istio-system
    $ kubectl label --overwrite ns istio-system \
        pod-security.kubernetes.io/enforce=privileged \
        pod-security.kubernetes.io/enforce-version=latest
    namespace/istio-system labeled
    {{< /text >}}

1. [Instala Istio con CNI](/es/docs/setup/additional-setup/cni/#install-cni) en un clúster de Kubernetes versión 1.25 o posterior.

    {{< text bash >}}
    $ istioctl install --set components.cni.enabled=true -y
    ✔ Istio core installed
    ✔ Istiod installed
    ✔ Ingress gateways installed
    ✔ CNI installed
    ✔ Installation complete
    {{< /text >}}

## Desplegar la aplicación de ejemplo {#deploy-the-sample-application}

1.  Agrega una etiqueta al namespace default, donde se ejecutará la aplicación de demostración, para aplicar la política `baseline`:

    {{< text bash >}}
    $ kubectl label --overwrite ns default \
        pod-security.kubernetes.io/enforce=baseline \
        pod-security.kubernetes.io/enforce-version=latest
    namespace/default labeled
    {{< /text >}}

1. Despliega la aplicación de ejemplo con los recursos de configuración preparados para PSA:

    {{< text bash >}}
    $ kubectl apply -f @samples/bookinfo/platform/kube/bookinfo-psa.yaml@
    service/details created
    serviceaccount/bookinfo-details created
    deployment.apps/details-v1 created
    service/ratings created
    serviceaccount/bookinfo-ratings created
    deployment.apps/ratings-v1 created
    service/reviews created
    serviceaccount/bookinfo-reviews created
    deployment.apps/reviews-v1 created
    deployment.apps/reviews-v2 created
    deployment.apps/reviews-v3 created
    service/productpage created
    serviceaccount/bookinfo-productpage created
    deployment.apps/productpage-v1 created
    {{< /text >}}

1. Verifica que la aplicación se esté ejecutando dentro del clúster y sirviendo páginas HTML
    comprobando el título de la página en la respuesta:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=ratings -o jsonpath='{.items[0].metadata.name}')" -c ratings -- curl -sS productpage:9080/productpage | grep -o "<title>.*</title>"
    <title>Simple Bookstore App</title>
    {{< /text >}}

## Desinstalar {#uninstall}

1. Elimina la aplicación de ejemplo

    {{< text bash >}}
    $ kubectl delete -f samples/bookinfo/platform/kube/bookinfo-psa.yaml
    {{< /text >}}

1. Elimina las etiquetas del namespace default

    {{< text bash >}}
    $ kubectl label namespace default pod-security.kubernetes.io/enforce- pod-security.kubernetes.io/enforce-version-
    {{< /text >}}

1. Desinstala Istio

    {{< text bash >}}
    $ istioctl uninstall -y --purge
    {{< /text >}}

1. Elimina el namespace `istio-system`

    {{< text bash >}}
    $ kubectl delete namespace istio-system
    {{< /text >}}
