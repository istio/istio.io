---
title: Personalizar la configuración de instalación
description: Describe cómo personalizar las opciones de configuración de la instalación.
weight: 50
keywords: [profiles,install,helm]
owner: istio/wg-environments-maintainers
test: n/a
---

## Prerrequisitos {#prerequisites}

Antes de comenzar, verifica los siguientes prerrequisitos:

1. [Descarga la versión de Istio](/es/docs/setup/additional-setup/download-istio-release/).
1. Realiza la [configuración específica de la plataforma](/es/docs/setup/platform-setup/) que sea necesaria.
1. Verifica los [requisitos para pods y servicios](/es/docs/ops/deployment/application-requirements/).

Además de instalar cualquiera de los
[perfiles de configuración](/es/docs/setup/additional-setup/config-profiles/) incorporados de Istio,
`istioctl install` proporciona una API completa para personalizar la configuración.

- [La API de `IstioOperator`](/es/docs/reference/config/istio.operator.v1alpha1/)

Los parámetros de configuración de esta API se pueden establecer individualmente con opciones `--set` en la línea
de comandos. Por ejemplo, para habilitar el registro de depuración en un perfil de configuración por defecto, usa este comando:

{{< text bash >}}
$ istioctl install --set values.global.logging.level=debug
{{< /text >}}

Como alternativa, la configuración de `IstioOperator` se puede especificar en un archivo YAML y pasar a
`istioctl` con la opción `-f`:

{{< text bash >}}
$ istioctl install -f samples/operator/pilot-k8s.yaml
{{< /text >}}

El archivo de este ejemplo no está incluido en el paquete de Istio. Créalo con el contenido
del overlay que quieras, como se muestra más abajo en [Personalizar la configuración de Kubernetes](#customize-kubernetes-settings).

{{< tip >}}
Por compatibilidad con versiones anteriores, las [opciones de instalación de Helm](https://archive.istio.io/v1.4/docs/reference/config/installation-options/) previas, con excepción de la configuración de recursos de Kubernetes,
también se admiten por completo. Para establecerlas en la línea de comandos, antepón "`values.`" al nombre de la opción.
Por ejemplo, el siguiente comando sobrescribe la opción de configuración de Helm `pilot.traceSampling`:

{{< text bash >}}
$ istioctl install --set values.pilot.traceSampling=0.1
{{< /text >}}

Los valores de Helm también se pueden establecer en un CR `IstioOperator` (archivo YAML), como se describe más abajo en
[Personalizar la configuración de Istio con la API de Helm](/es/docs/setup/additional-setup/customize-installation/#customize-istio-settings-using-the-helm-api).

Si quieres establecer la configuración de recursos de Kubernetes, usa la API de `IstioOperator` como se describe en
 [Personalizar la configuración de Kubernetes](/es/docs/setup/additional-setup/customize-installation/#customize-kubernetes-settings).
{{< /tip >}}

### Identificar un componente de Istio {#identify-an-istio-component}

La API de `IstioOperator` define los componentes que se muestran en la siguiente tabla:

| Componentes |
| ------------|
`base` |
`pilot` |
`ingressGateways` |
`egressGateways` |
`cni` |
`istiodRemote` |

Los ajustes configurables de cada uno de estos componentes están disponibles en la API bajo `components.<component name>`.
Por ejemplo, para usar la API y cambiar (a false) el ajuste `enabled` del componente `pilot`, usa
`--set components.pilot.enabled=false` o establécelo en un recurso `IstioOperator` así:

{{< text yaml >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  components:
    pilot:
      enabled: false
{{< /text >}}

Todos los componentes comparten además una API común para cambiar los ajustes específicos de Kubernetes, bajo
`components.<component name>.k8s`, como se describe en la siguiente sección.

### Personalizar la configuración de Kubernetes {#customize-kubernetes-settings}

La API de `IstioOperator` permite personalizar los ajustes de Kubernetes de cada componente de forma coherente.

Cada componente tiene un [`KubernetesResourceSpec`](/es/docs/reference/config/istio.operator.v1alpha1/#KubernetesResourcesSpec),
que permite cambiar los siguientes ajustes. Usa esta lista para identificar el ajuste que quieres personalizar:

1. [Recursos](https://kubernetes.io/docs/concepts/configuration/manage-compute-resources-container/#resource-requests-and-limits-of-pod-and-container)
1. [Sondas de readiness](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-probes/)
1. [Número de réplicas](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
1. [`HorizontalPodAutoscaler`](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/)
1. [`PodDisruptionBudget`](https://kubernetes.io/docs/concepts/workloads/pods/disruptions/#how-disruption-budgets-work)
1. [Anotaciones de pods](https://kubernetes.io/docs/concepts/overview/working-with-objects/annotations/)
1. [Anotaciones de Service](https://kubernetes.io/docs/concepts/overview/working-with-objects/annotations/)
1. [`ImagePullPolicy`](https://kubernetes.io/docs/concepts/containers/images/)
1. [Nombre de la clase de prioridad](https://kubernetes.io/docs/concepts/configuration/pod-priority-preemption/#priorityclass)
1. [Selector de nodos](https://kubernetes.io/docs/concepts/configuration/assign-pod-node/#nodeselector)
1. [Afinidad y antiafinidad](https://kubernetes.io/docs/concepts/configuration/assign-pod-node/#affinity-and-anti-affinity)
1. [Service](https://kubernetes.io/docs/concepts/services-networking/service/)
1. [Tolerancia](https://kubernetes.io/docs/concepts/configuration/taint-and-toleration/)
1. [Estrategia](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
1. [Env](https://kubernetes.io/docs/tasks/inject-data-application/define-environment-variable-container/)
1. [Contexto de seguridad del pod](https://kubernetes.io/docs/tasks/configure-pod-container/security-context/#set-the-security-context-for-a-pod)
1. [Volúmenes y montajes de volúmenes](https://kubernetes.io/docs/concepts/storage/volumes/)

Todos estos ajustes de Kubernetes usan las definiciones de la API de Kubernetes, así que puedes consultar la [documentación de Kubernetes](https://kubernetes.io/docs/concepts/) como referencia.

El siguiente archivo overlay de ejemplo, guardado como `samples/operator/pilot-k8s.yaml`, ajusta los
recursos y la configuración de autoescalado horizontal de pods de Pilot:

{{< text yaml >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  components:
    pilot:
      k8s:
        resources:
          requests:
            cpu: 1000m # override from default 500m
            memory: 4096Mi # ... default 2048Mi
        hpaSpec:
          maxReplicas: 10 # ... default 5
          minReplicas: 2  # ... default 1
{{< /text >}}

Usa `istioctl install` para aplicar la configuración modificada al clúster:

{{< text syntax="bash" repo="operator" >}}
$ istioctl install -f samples/operator/pilot-k8s.yaml
{{< /text >}}

### Personalizar la configuración de Istio con la API de Helm {#customize-istio-settings-using-the-helm-api}

La API de `IstioOperator` incluye una interfaz pass-through hacia la [API de Helm](https://archive.istio.io/v1.4/docs/reference/config/installation-options/)
mediante el campo `values`.

El siguiente archivo YAML configura el muestreo de trazas de Pilot mediante la API de Helm:

{{< text yaml >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  values:
    pilot:
      traceSampling: 0.1 # override from 1.0
{{< /text >}}

Algunos parámetros existirán temporalmente tanto en la API de Helm como en la de `IstioOperator`, incluidos los recursos de Kubernetes,
los namespaces y los ajustes de habilitación. La comunidad de Istio recomienda usar la API de `IstioOperator`, ya que es más
coherente, está validada y sigue el [proceso de graduación de la comunidad](https://github.com/istio/community/blob/master/FEATURE-LIFECYCLE-CHECKLIST.md#feature-lifecycle-checklist).

### Configurar gateways {#configure-gateways}

Los gateways son un tipo especial de componente, ya que se pueden definir varios ingress y egress gateways. En la
[API de `IstioOperator`](/es/docs/reference/config/istio.operator.v1alpha1/), los gateways se definen como un tipo lista.
El perfil `default` instala un ingress gateway llamado `istio-ingressgateway`. Puedes [inspeccionar los valores por defecto
de este gateway]({{< github_tree >}}/manifests/charts/gateways/istio-ingress/values.yaml). Los gateways incorporados se pueden personalizar igual que cualquier otro componente.

{{< warning >}}
A partir de la versión 1.7, siempre se debe especificar el nombre del gateway al aplicar un overlay. Si no se especifica ningún nombre, ya no
se usa por defecto `istio-ingressgateway` ni `istio-egressgateway`.
{{< /warning >}}

Se puede crear un nuevo gateway de usuario agregando una nueva entrada a la lista:

{{< text yaml >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  components:
    ingressGateways:
      - name: istio-ingressgateway
        enabled: true
      - namespace: user-ingressgateway-ns
        name: ilb-gateway
        enabled: true
        k8s:
          resources:
            requests:
              cpu: 200m
          serviceAnnotations:
            cloud.google.com/load-balancer-type: "internal"
          service:
            ports:
            - port: 8060
              targetPort: 8060
              name: tcp-citadel-grpc-tls
            - port: 5353
              name: tcp-dns
{{< /text >}}

Ten en cuenta que los valores de Helm (`spec.values.gateways.istio-ingressgateway/egressgateway`) se comparten entre todos los ingress/egress
gateways. Si deben personalizarse por gateway, se recomienda usar un CR IstioOperator aparte para generar
un manifiesto para los gateways de usuario, separado de la instalación principal de Istio.

Por ejemplo, para establecer el nivel de registro de Envoy en `error` solo en `ilb-gateway`, usa el perfil `empty` y genera
un manifiesto aparte para este gateway.

{{< text yaml >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  profile: empty
  components:
    ingressGateways:
      - name: ilb-gateway
        namespace: user-ingressgateway-ns
        enabled: true
        # Copy settings from istio-ingressgateway as needed.
  values:
    global:
      proxy:
        logLevel: error
{{< /text >}}

## Personalización avanzada de la instalación {#advanced-install-customization}

### Personalizar charts y perfiles externos {#customizing-external-charts-and-profiles}

Los comandos `install`, `manifest generate` y `profile` de `istioctl` pueden usar cualquiera de las siguientes fuentes para charts y
perfiles:

- charts compilados. Es la opción por defecto si no se establece la opción `--manifests`. Los charts compilados son los mismos que
los del directorio `manifests/` del `.tgz` de la versión de Istio.
- charts del sistema de archivos local, por ejemplo, `istioctl install --manifests istio-{{< istio_full_version >}}/manifests`.

Los charts y perfiles del sistema de archivos local se pueden personalizar editando los archivos de `manifests/`. Para cambios extensos,
recomendamos hacer una copia del directorio `manifests` y realizar los cambios allí. Ten en cuenta, sin embargo, que se debe conservar
la estructura del contenido del directorio `manifests`.

Los perfiles, que se encuentran en `manifests/profiles/`, se pueden editar, y se pueden agregar perfiles nuevos creando archivos con el
nombre de perfil deseado y la extensión `.yaml`. `istioctl` examina el subdirectorio `profiles`, y todos los perfiles que encuentre allí
se pueden referenciar por nombre en el campo de perfil de `IstioOperatorSpec`. Los perfiles incorporados se superponen al YAML del perfil por defecto antes de aplicar los
overlays del usuario. Por ejemplo, puedes crear un nuevo archivo de perfil llamado `custom1.yaml` que personalice algunos ajustes
del perfil `default` y luego aplicar encima un archivo overlay de usuario:

{{< text bash >}}
$ istioctl manifest generate --manifests mycharts/ --set profile=custom1 -f path-to-user-overlay.yaml
{{< /text >}}

En este caso, los archivos `custom1.yaml` y `user-overlay.yaml` se superpondrán al archivo `default.yaml` para obtener los
valores finales que se usan como entrada para la generación del manifiesto.

En general, no es necesario crear perfiles nuevos, ya que se puede lograr un resultado similar pasando varios archivos
overlay. Por ejemplo, el comando anterior equivale a pasar dos archivos overlay de usuario:

{{< text bash >}}
$ istioctl manifest generate --manifests mycharts/ -f manifests/profiles/custom1.yaml -f path-to-user-overlay.yaml
{{< /text >}}

Crear un perfil personalizado solo es necesario si tienes que referirte al perfil por nombre a través de `IstioOperatorSpec`.

### Aplicar parches al manifiesto de salida {#patching-the-output-manifest}

El CR `IstioOperator`, que es la entrada de `istioctl`, se usa para generar el manifiesto de salida que contiene los
recursos de Kubernetes que se aplicarán al clúster. El manifiesto de salida se puede personalizar aún más para agregar, modificar o eliminar recursos
mediante la API de [overlays](/es/docs/reference/config/istio.operator.v1alpha1/#K8sObjectOverlay) de `IstioOperator`, después de
generarlo pero antes de aplicarlo al clúster.

El siguiente archivo overlay de ejemplo (`patch.yaml`) muestra el tipo de parches que se pueden aplicar al manifiesto de salida:

{{< text yaml >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  profile: empty
  hub: docker.io/istio
  tag: 1.1.6
  components:
    pilot:
      enabled: true
      namespace: istio-control
      k8s:
        overlays:
          - kind: Deployment
            name: istiod
            patches:
              # Select list item by value
              - path: spec.template.spec.containers.[name:discovery].args.[30m]
                value: "60m" # overridden from 30m
              # Select list item by key:value
              - path: spec.template.spec.containers.[name:discovery].ports.[containerPort:8080].containerPort
                value: 1234
              # Override with object (note | on value: first line)
              - path: spec.template.spec.containers.[name:discovery].env.[name:POD_NAMESPACE].valueFrom
                value: |
                  fieldRef:
                    apiVersion: v2
                    fieldPath: metadata.myPath
              # Deletion of list item
              - path: spec.template.spec.containers.[name:discovery].env.[name:REVISION]
              # Deletion of map item
              - path: spec.template.spec.containers.[name:discovery].securityContext
          - kind: Service
            name: istiod
            patches:
              - path: spec.ports.[name:https-dns].port
                value: 11111 # OVERRIDDEN
{{< /text >}}

Al pasar el archivo a `istioctl manifest generate -f patch.yaml`, se aplican los parches anteriores al manifiesto de salida
del perfil por defecto. Los dos recursos parcheados se modificarán como se muestra a continuación (se omiten algunas partes de los recursos por
brevedad):

{{< text yaml >}}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: istiod
spec:
  template:
    spec:
      containers:
      - args:
        - 60m
        env:
        - name: POD_NAMESPACE
          valueFrom:
            fieldRef:
              apiVersion: v2
              fieldPath: metadata.myPath
        name: discovery
        ports:
        - containerPort: 1234
---
apiVersion: v1
kind: Service
metadata:
  name: istiod
spec:
  ports:
  - name: https-dns
    port: 11111
---
{{< /text >}}

Ten en cuenta que los parches se aplican en el orden indicado. Cada parche se aplica sobre la salida del
parche anterior. Las rutas de los parches que no existan en el manifiesto de salida se crearán.

### Selección de elementos de lista en rutas {#list-item-path-selection}

Tanto el flag `istioctl --set` como el campo `k8s.overlays` del CR `IstioOperator` admiten la selección de elementos de lista por `[index]`, `[value]` o por `[key:value]`.
El flag --set también crea los nodos intermedios de la ruta que falten en el recurso.
