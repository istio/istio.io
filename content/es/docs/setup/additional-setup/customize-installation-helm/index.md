---
title: Personalización avanzada de charts de Helm
description: Describe cómo personalizar las opciones de configuración de la instalación al instalar con helm.
weight: 55
keywords: [profiles,install,helm]
owner: istio/wg-environments-maintainers
test: n/a
---

## Prerrequisitos {#prerequisites}

Antes de comenzar, verifica los siguientes prerrequisitos:

1. [Descarga la versión de Istio](/es/docs/setup/additional-setup/download-istio-release/).
1. Realiza la [configuración específica de la plataforma](/es/docs/setup/platform-setup/) que sea necesaria.
1. Verifica los [requisitos para pods y servicios](/es/docs/ops/deployment/application-requirements/).
1. [Uso de helm para la instalación de Istio](/es/docs/setup/install/helm).
1. Una versión de Helm que admita post-renderizado (>= 3.1).
1. kubectl o kustomize.

## Personalización avanzada de charts de Helm {#advanced-helm-chart-customization}

El chart de Helm de Istio intenta incorporar la mayoría de los atributos que los usuarios necesitan para sus requisitos específicos. Sin embargo, no
contiene todos los valores de Kubernetes que quizás quieras ajustar. Como no es práctico contar con un mecanismo así, en este
documento mostraremos un método que te permite hacer una personalización avanzada del chart de Helm sin necesidad de
modificar directamente el chart de Helm de Istio.

### Usar Helm con kustomize para post-renderizar los charts de Istio {#using-helm-with-kustomize-to-post-render-istio-charts}

Con la capacidad `post-renderer` de Helm, puedes ajustar fácilmente los manifiestos de instalación para que cumplan tus requisitos.
El `Post-rendering` ofrece la flexibilidad de manipular, configurar o validar los manifiestos renderizados antes de que Helm los instale.
Esto permite que los usuarios con necesidades de configuración avanzadas usen herramientas como Kustomize para aplicar cambios de configuración sin necesidad
de ningún soporte adicional por parte de los mantenedores del chart original.

### Agregar un valor a un chart existente {#adding-a-value-to-an-already-existing-chart}

En este ejemplo, agregaremos un valor `sysctl` al despliegue `ingress-gateway` de Istio. Vamos a:

1. Crear una plantilla de parche de personalización del despliegue para `sysctl`.
1. Aplicar el parche con el `post-rendering` de Helm.
1. Verificar que el parche `sysctl` se haya aplicado correctamente a los pods.

## Crear la Kustomization {#create-the-kustomization}

Primero, creamos un archivo de parche `sysctl` que agrega un `securityContext` al pod `ingress-gateway` con el atributo adicional:

{{< text bash >}}
$ cat > sysctl-ingress-gw-customization.yaml <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: istio-ingress
  namespace: istio-ingress
spec:
  template:
    spec:
      securityContext:
          sysctls:
          - name: net.netfilter.nf_conntrack_tcp_timeout_close_wait
            value: "10"
EOF
{{< /text >}}

El siguiente script de shell ayuda a salvar la diferencia entre el `post-renderer` de Helm y Kustomize, ya que el primero trabaja con `stdin/stdout`
y el segundo, con archivos.

{{< text bash >}}
$ cat > kustomize.sh <<EOF
#!/bin/sh
cat > base.yaml
exec kubectl kustomize # you can also use "kustomize build ." if you have it installed.
EOF
$ chmod +x ./kustomize.sh
{{< /text >}}

Por último, creemos el archivo yaml `kustomization`, que es la entrada para `kustomize`
con el conjunto de recursos y los detalles de personalización asociados.

{{< text bash >}}
$ cat > kustomization.yaml <<EOF
resources:
- base.yaml
patchesStrategicMerge:
- sysctl-ingress-gw-customization.yaml
EOF
{{< /text >}}

## Aplicar la Kustomization {#apply-the-kustomization}

Ahora que el archivo de Kustomization está listo, usemos Helm para asegurarnos de que se aplique correctamente.

### Agregar el repositorio de Helm de Istio {#add-the-helm-repository-for-istio}

{{< text bash >}}
$ helm repo add istio https://blob.istio.io/istio-release/charts
$ helm repo update
{{< /text >}}

### Renderizar y verificar con Helm Template {#render-and-verify-using-helm-template}

Podemos usar el `post-renderer` de Helm para validar los manifiestos renderizados antes de que Helm los instale

{{< text bash >}}
$ helm template istio-ingress istio/gateway --namespace istio-ingress --post-renderer ./kustomize.sh | grep -B 2 -A 1 netfilter.nf_conntrack_tcp_timeout_close_wait
{{< /text >}}

En la salida, busca el atributo `sysctl` recién agregado para el pod `ingress-gateway`:

{{< text yaml >}}
    securityContext:
      sysctls:
      - name: net.netfilter.nf_conntrack_tcp_timeout_close_wait
        value: "10"
{{< /text >}}

### Aplicar el parche con el `Post-Renderer` de Helm {#apply-the-patch-using-helm-post-renderer}

Usa el siguiente comando para instalar un ingress gateway de Istio y aplicar nuestra personalización con el `post-renderer` de Helm:

{{< text bash >}}
$ kubectl create ns istio-ingress
$ helm upgrade -i istio-ingress istio/gateway --namespace istio-ingress --wait --post-renderer ./kustomize.sh
{{< /text >}}

## Verificar la Kustomization {#verify-the-kustomization}

Examina el despliegue de ingress-gateway; verás el valor `sysctl` recién modificado:

{{< text bash >}}
$ kubectl -n istio-ingress get deployment istio-ingress -o yaml
{{< /text >}}

{{< text yaml >}}
apiVersion: apps/v1
kind: Deployment
metadata:
  …
  name: istio-ingress
  namespace: istio-ingress
spec:
  template:
    metadata:
      …
    spec:
      securityContext:
        sysctls:
        - name: net.netfilter.nf_conntrack_tcp_timeout_close_wait
          value: "10"
{{< /text >}}

## Información adicional {#additional-information}

Para obtener información más detallada sobre los conceptos y las técnicas que se describen en este documento, consulta:

1. [IstioOperator - Personalizar la instalación](/es/docs/setup/additional-setup/customize-installation)
1. [Técnicas avanzadas de Helm](https://helm.sh/docs/topics/advanced/)
1. [Kustomize](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/)
