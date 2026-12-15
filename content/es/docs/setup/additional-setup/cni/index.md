---
title: Instalar el agente de nodo CNI de Istio
description: Instala y usa el agente de nodo CNI de Istio, que permite a los operadores desplegar workloads con menos privilegios.
weight: 70
aliases:
    - /docs/setup/kubernetes/additional-setup/cni
    - /docs/setup/additional-setup/cni
keywords: [cni]
owner: istio/wg-networking-maintainers
test: yes
---

El agente de nodo {{< gloss="cni" >}}CNI{{< /gloss >}} de Istio se usa para configurar la redirección del tráfico de los pods del mesh. Se ejecuta como un DaemonSet, en cada nodo, con privilegios elevados. Los dos modos de {{< gloss >}}data plane{{< /gloss >}} de Istio usan el agente de nodo CNI.

En el modo de data plane {{< gloss >}}sidecar{{< /gloss >}}, el agente de nodo CNI de Istio es opcional. Elimina la necesidad de ejecutar init containers privilegiados en cada pod del mesh y reemplaza ese modelo por un único pod privilegiado del agente de nodo en cada nodo de Kubernetes.

El agente de nodo CNI de Istio es **obligatorio** en el modo de data plane {{< gloss >}}ambient{{< /gloss >}}.

Esta guía se centra en el uso del agente de nodo CNI de Istio como parte opcional del modo de data plane sidecar. Consulta [la documentación del modo ambient](/es/docs/ambient/) para obtener información sobre el uso del modo de data plane ambient.

{{< tip >}}
Nota: el agente de nodo CNI de Istio _no_ reemplaza el {{< gloss="cni" >}}CNI{{< /gloss >}} existente de tu clúster. Entre otras cosas, instala un plugin CNI _encadenado_, diseñado para funcionar sobre otro CNI de interfaz primaria instalado previamente, como [Calico](https://docs.projectcalico.org), o el CNI del clúster que usa tu proveedor de nube.
Consulta [compatibilidad con otros CNI](/es/docs/setup/additional-setup/cni/#compatibility-with-other-cnis) para más detalles.
{{< /tip >}}

Sigue esta guía para instalar, configurar y usar el agente de nodo CNI de Istio con el modo de data plane sidecar.

## Cómo funciona la redirección del tráfico con sidecars {#how-sidecar-traffic-redirection-works}

### Usar el init container (sin el agente de nodo CNI de Istio) {#using-the-init-container-without-the-istio-cni-node-agent}

Por defecto, Istio inyecta un init container, `istio-init`, en los pods desplegados en
el mesh. El contenedor `istio-init` configura la redirección del tráfico de red del pod
hacia y desde el proxy sidecar de Istio. Esto requiere que el usuario o la
service account que despliega pods en el mesh tenga suficientes permisos de RBAC de Kubernetes
para desplegar [contenedores con las capacidades `NET_ADMIN` y `NET_RAW`](https://kubernetes.io/docs/tasks/configure-pod-container/security-context/#set-capabilities-for-a-container).

### Usar el agente de nodo CNI de Istio {#using-the-istio-cni-node-agent}

Requerir que los usuarios de Istio tengan permisos elevados de RBAC de Kubernetes es
problemático para el cumplimiento de seguridad de algunas organizaciones, igual que la necesidad de desplegar init containers privilegiados con cada workload.

El agente de nodo `istio-cni` reemplaza en la práctica al contenedor `istio-init` y ofrece la misma
funcionalidad de red, pero sin requerir el uso ni el despliegue de init containers privilegiados en cada workload. En su lugar, el propio `istio-cni` se ejecuta como un único pod privilegiado en el nodo. Usa ese privilegio para instalar un [plugin CNI encadenado](https://www.cni.dev/docs/spec/#section-2-execution-protocol) en el nodo, que se invoca después de tu plugin CNI de interfaz "primaria". Kubernetes invoca los plugins CNI de forma dinámica como un proceso privilegiado en el nodo host cada vez que se crea un pod nuevo, y estos pueden configurar la red del pod.

El plugin CNI encadenado de Istio siempre se ejecuta después de los plugins de interfaz primaria, identifica los pods de aplicaciones de usuario con sidecars que necesitan redirección de tráfico y configura esa redirección en la fase de configuración de red del ciclo de vida del pod de Kubernetes. De este modo elimina la necesidad de init containers privilegiados y el [requisito de las capacidades `NET_ADMIN` y `NET_RAW`](/es/docs/ops/deployment/application-requirements/)
para los usuarios y los despliegues de pods.

{{< image width="60%" link="./cni.svg" caption="CNI de Istio" >}}

## Prerrequisitos de uso {#prerequisites-for-use}

1. Instala Kubernetes con un plugin CNI de interfaz primaria configurado correctamente. Como [el soporte de plugins CNI es necesario para implementar el modelo de red de Kubernetes](https://kubernetes.io/docs/concepts/extend-kubernetes/compute-storage-net/network-plugins/), probablemente ya lo tengas si cuentas con un clúster de Kubernetes razonablemente reciente con red de pods funcional.
    * Los clústeres de AWS EKS, Azure AKS e IBM Cloud IKS tienen esta capacidad.
    * Los clústeres de Google Cloud GKE tienen CNI habilitado cuando está habilitada alguna de las siguientes funciones:
       [política de red](https://cloud.google.com/kubernetes-engine/docs/how-to/network-policy),
       [visibilidad intranodo](https://cloud.google.com/kubernetes-engine/docs/how-to/intranode-visibility),
       [Workload Identity](https://cloud.google.com/kubernetes-engine/docs/how-to/workload-identity),
       [política de seguridad de pods](https://cloud.google.com/kubernetes-engine/docs/how-to/pod-security-policies#overview),
       o [Dataplane V2](https://cloud.google.com/kubernetes-engine/docs/concepts/dataplane-v2).
    * Kind tiene CNI habilitado por defecto.
    * OpenShift tiene CNI habilitado por defecto.

1. Instala Kubernetes con el [controlador de admisión ServiceAccount](https://kubernetes.io/docs/reference/access-authn-authz/admission-controllers/#serviceaccount) habilitado.
    * La documentación de Kubernetes lo recomienda encarecidamente para todas las instalaciones de Kubernetes
      en las que se usan `ServiceAccounts`.

## Instalar el agente de nodo CNI {#installing-the-cni-node-agent}

### Instalar Istio con el componente `istio-cni` {#install-istio-with-the-istio-cni-component}

En la mayoría de los entornos, puedes instalar un clúster básico de Istio con el componente `istio-cni` habilitado usando los siguientes comandos:

{{< tabset category-name="gateway-install-type" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

{{< text syntax=bash snip_id=cni_agent_operator_install >}}
$ cat <<EOF > istio-cni.yaml
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  components:
    cni:
      namespace: istio-system
      enabled: true
EOF
$ istioctl install -f istio-cni.yaml -y
{{< /text >}}

{{< /tab >}}

{{< tab name="Helm" category-value="helm" >}}

{{< text syntax=bash snip_id=cni_agent_helm_install >}}
$ helm install istio-cni istio/cni -n istio-system --wait
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

Esto despliega un DaemonSet `istio-cni` en el clúster, que crea un pod en cada nodo activo, despliega el binario del plugin CNI de Istio en cada uno y aplica la configuración a nivel de nodo que necesita el plugin.
El DaemonSet de CNI se ejecuta con la `PriorityClass` [`system-node-critical`](https://kubernetes.io/docs/tasks/administer-cluster/guaranteed-scheduling-critical-addon-pods/). Esto se debe a que es el único medio para reconfigurar realmente la red de los pods y agregarlos al mesh de Istio.

{{< tip >}}
Puedes instalar `istio-cni` en cualquier namespace de Kubernetes, pero el namespace debe permitir que se programen en él pods con la PriorityClass `system-node-critical`. Algunos proveedores de nube (en particular GKE) no permiten por defecto programar pods `system-node-critical` en ningún namespace salvo en algunos específicos, como `kube-system`.

Puedes instalar `istio-cni` en `kube-system` o bien (recomendado) definir una ResourceQuota para tu clúster de GKE que permita usar pods `system-node-critical` dentro de `istio-system`. Consulta [aquí](/es/docs/ambient/install/platform-prerequisites#google-kubernetes-engine-gke) para más detalles.
{{< /tip >}}

Ten en cuenta que, si instalas `istiod` con el chart de Helm según la guía [Instalar con Helm](/es/docs/setup/install/helm/#installation-steps), debes instalar `istiod` con el siguiente valor de sobrescritura adicional para deshabilitar la inyección del init container privilegiado:

{{< text syntax=bash snip_id=cni_agent_helm_istiod_install >}}
$ helm install istiod istio/istiod -n istio-system --set pilot.cni.enabled=true --wait
{{< /text >}}

### Configuración adicional {#additional-configuration}

Además de la configuración básica anterior, hay flags de configuración adicionales que puedes establecer:

* `values.cni.cniBinDir` y `values.cni.cniConfDir` configuran las rutas de los directorios donde se instala el binario del plugin y se crea su configuración.
* `values.cni.cniConfFileName` configura el nombre del archivo de configuración del plugin.
* `values.cni.chained` controla si el plugin se configura como un plugin CNI encadenado.

Normalmente no es necesario cambiarlos, pero algunas plataformas pueden usar rutas no estándar. Consulta las indicaciones para tu plataforma específica, si las hay, [aquí](/es/docs/ambient/install/platform-prerequisites).

{{< tip >}}
Hay un intervalo de tiempo entre el momento en que un nodo pasa a estar disponible para programar pods y el momento en que el plugin CNI de Istio está listo en ese nodo.
Si un pod de aplicación se inicia durante ese intervalo, es posible que la redirección del tráfico no quede bien configurada y que el tráfico pueda eludir el sidecar de Istio.

En el modo de data plane sidecar, esta condición de carrera se mitiga con un método de "detección y reparación".
Consulta la sección [condición de carrera y mitigación](/es/docs/setup/additional-setup/cni/#race-condition--mitigation) para entender las implicaciones de esta mitigación y ver las instrucciones de configuración.
{{< /tip >}}

### Gestionar la inyección del init container para revisiones {#handling-init-container-injection-for-revisions}

Al instalar control planes con revisión y el componente CNI habilitado,
debes establecer `values.pilot.cni.enabled=true` en cada revisión instalada, para que el inyector de sidecars no intente inyectar el init container `istio-init` en esa revisión.

{{< text yaml >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  revision: REVISION_NAME
  ...
  values:
    pilot:
      cni:
        enabled: true
  ...
{{< /text >}}

El plugin CNI en la versión `1.x` es compatible con el control plane en las versiones `1.x-1`, `1.x` y `1.x+1`,
lo que significa que el CNI y el control plane pueden actualizarse en cualquier orden, siempre que la diferencia entre sus versiones no supere una versión menor.

## Operar clústeres con el agente de nodo CNI instalado {#operating-clusters-with-the-cni-node-agent-installed}

### Actualización {#upgrading}

Al actualizar Istio con una [actualización in-place](/es/docs/setup/upgrade/in-place/), el
componente CNI puede actualizarse junto con el control plane usando un único recurso `IstioOperator`.

Al actualizar Istio con una [actualización canary](/es/docs/setup/upgrade/canary/), como el componente CNI se ejecuta como un singleton del clúster,
se recomienda operar y actualizar el componente CNI por separado del control plane con revisión.

Puedes usar el siguiente `IstioOperator` para actualizar el componente CNI de forma independiente.

{{< text yaml >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  profile: empty # Do not include other components
  components:
    cni:
      enabled: true
  values:
    cni:
      excludeNamespaces:
        - istio-system
{{< /text >}}

Esto no es un problema con Helm, ya que istio-cni se instala por separado y puede actualizarse mediante Helm:

{{< text syntax=bash snip_id=cni_agent_helm_upgrade >}}
$ helm upgrade istio-cni istio/cni -n istio-system --wait
{{< /text >}}

### Condición de carrera y mitigación {#race-condition--mitigation}

El DaemonSet de CNI de Istio instala el plugin de red CNI en cada nodo.
Sin embargo, existe un intervalo de tiempo entre el momento en que el pod del DaemonSet se programa en un nodo y el momento en que el plugin CNI está instalado y listo para usarse.
Es posible que un pod de aplicación se inicie durante ese intervalo y que el `kubelet` no tenga conocimiento del plugin CNI de Istio.
Como resultado, el pod de aplicación arranca sin la redirección de tráfico de Istio y elude el sidecar de Istio.

Para mitigar la carrera entre un pod de aplicación y el DaemonSet de CNI de Istio,
se agrega un init container `istio-validation` como parte de la inyección del sidecar,
que detecta si la redirección del tráfico está configurada correctamente y, si no lo está, impide que el pod arranque.
El DaemonSet de CNI detecta y gestiona cualquier pod que quede atascado en ese estado; cómo se gestiona el pod depende de la configuración que se describe a continuación.
Esta mitigación está habilitada por defecto y se puede desactivar estableciendo `values.cni.repair.enabled` en false.

Esta capacidad de reparación puede configurarse además con distintos permisos de RBAC para ayudar a mitigar el vector de ataque teórico descrito en [`ISTIO-SECURITY-2023-005`](/news/security/istio-security-2023-005/). Si estableces los siguientes campos en true/false según sea necesario, puedes elegir los permisos de RBAC de Kubernetes que se conceden al CNI de Istio.

| Configuración                  | Roles       | Comportamiento ante errores                                                                                                               | Notas                            |
| ------------------------------ | ----------- | ----------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------- |
| `values.cni.repair.deletePods` | DELETE pods | Los pods se eliminan; cuando se vuelven a programar, tienen la configuración correcta.                                                    | Por defecto en 1.20 y anteriores |
| `values.cni.repair.labelPods`  | UPDATE pods | Los pods solo se etiquetan. El usuario tendrá que intervenir manualmente para resolverlo.                                                 |
| `values.cni.repair.repairPods` | Ninguno     | Los pods se reconfiguran dinámicamente para que tengan la configuración adecuada. Cuando el contenedor se reinicia, el pod continúa su ejecución normal. | Por defecto en 1.21 y posteriores |

### Controlador untaint {#untaint-controller}

El mecanismo de reparación descrito anteriormente se ocupa de los pods ya programados en un nodo cuando el agente
CNI aún no está listo. Sin embargo, en algunos entornos (sobre todo cuando se usan autoescaladores), los nodos nuevos pueden quedar
disponibles para programar pods antes de que el pod del `DaemonSet` `istio-cni` se haya programado en ese nodo. Los pods
que se inician en esos nodos —especialmente los que tienen `restartPolicy: Never`, como los pods de `Job`
de Kubernetes— pueden fallar de forma permanente antes de que el mecanismo de reparación pueda intervenir.

El controlador untaint ataca esta causa raíz controlando de forma proactiva cuándo los nodos nuevos
aceptan pods de workloads. El operador o propietario del clúster es responsable de que su proveedor de infraestructura establezca el taint cuando
se agregan nodos nuevos al clúster. Cuando está habilitado, el controlador untaint indica a `istiod` que elimine automáticamente el
[taint `NoSchedule`](https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/)
, `cni.istio.io/not-ready`, de los nodos en cuanto el agente de nodo `istio-cni` de ese nodo informa que está listo,
lo que garantiza que no se programe ningún pod de workload antes de que la redirección de CNI esté disponible.

{{< tip >}}
El controlador untaint complementa al mecanismo de reparación, no lo reemplaza.
Usa ambos para una cobertura completa: el controlador untaint evita la carrera en los nodos nuevos,
y el mecanismo de reparación gestiona los casos límite en los nodos que ya están en ejecución.
{{< /tip >}}

#### Cuándo usar el controlador untaint {#when-to-use-the-untaint-controller}

Habilita el controlador untaint si tu clúster usa autoescalado de nodos y tienes workloads
sensibles a fallos de arranque de pods causados por la falta de configuración de red de CNI, especialmente pods de `Job`
con `restartPolicy: Never`.

#### Habilitar el controlador untaint {#enabling-the-untaint-controller}

El controlador untaint requiere dos ajustes: habilitar el comportamiento de taint/untaint en el chart
de CNI y habilitar el controlador en `istiod`:

{{< tabset category-name="gateway-install-type" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

{{< text syntax=yaml snip_id=none >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  values:
    pilot:
      taint:
        enabled: true
      env:
        PILOT_ENABLE_NODE_UNTAINT_CONTROLLERS: "true"
{{< /text >}}

{{< /tab >}}

{{< tab name="Helm" category-value="helm" >}}

Al instalar `istiod` con Helm, pasa los siguientes valores:

{{< text syntax=bash snip_id=none >}}
$ helm install istiod istio/istiod -n istio-system \
 --set pilot.taint.enabled=true \
 --set pilot.env.PILOT_ENABLE_NODE_UNTAINT_CONTROLLERS=true \
 --wait
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

#### Referencia de configuración {#configuration-reference}

| Ajuste                                                   | Descripción                                                                                                                                       | Valor por defecto   |
| -------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------- |
| `values.pilot.taint.enabled`                             | Instala las reglas de RBAC que `istiod` necesita para quitar el taint de los nodos.                                                               | `false`             |
| `values.pilot.env.PILOT_ENABLE_NODE_UNTAINT_CONTROLLERS` | Activa el controlador untaint en `istiod`.                                                                                                        | `""` (deshabilitado) |
| `values.pilot.taint.namespace`                           | El namespace donde se ejecuta `istio-cni`; se usa para observar si el DaemonSet de CNI está listo. Si no se establece, se usa por defecto el mismo namespace que `istiod`. | `""`                |

### Parámetros de redirección del tráfico {#traffic-redirection-parameters}

Para redirigir el tráfico del namespace de red del pod de aplicación hacia y desde el proxy sidecar de Istio,
el plugin CNI de Istio configura las iptables de ese namespace.
Puedes ajustar los parámetros de redirección del tráfico con las mismas anotaciones de pod de siempre,
como los puertos y rangos de IP que se incluyen o excluyen de la redirección.
Consulta [anotaciones de recursos](/es/docs/reference/config/annotations) para ver los parámetros disponibles.

### Compatibilidad con los init containers de aplicaciones {#compatibility-with-application-init-containers}

El plugin CNI de Istio puede causar problemas de conectividad de red en los init containers de las aplicaciones en el modo de data plane sidecar. Al usar el CNI de Istio, el `kubelet`
inicia un pod con los siguientes pasos:

1. El plugin CNI de interfaz por defecto configura las interfaces de red del pod y asigna las IP del pod.
1. El plugin CNI de Istio configura la redirección del tráfico al proxy sidecar de Istio dentro del pod.
1. Todos los init containers se ejecutan y terminan correctamente.
1. El proxy sidecar de Istio se inicia en el pod junto con los demás contenedores del pod.

Los init containers se ejecutan antes de que se inicie el proxy sidecar, lo que puede provocar pérdida de tráfico durante su ejecución.
Evita esta pérdida de tráfico con uno de los siguientes ajustes:

1. Establece el `uid` del init container en `1337` usando `runAsUser`.
   `1337` es el [`uid` que usa el proxy sidecar](/es/docs/ops/deployment/application-requirements/#pod-requirements).
   La regla de `iptables` de Istio no captura el tráfico que envía este `uid`.
   El tráfico de los contenedores de la aplicación se seguirá capturando como siempre.
1. Establece la anotación `traffic.sidecar.istio.io/excludeOutboundIPRanges` para deshabilitar la redirección del tráfico hacia cualquier
   CIDR con el que se comuniquen los init containers.
1. Establece la anotación `traffic.sidecar.istio.io/excludeOutboundPorts` para deshabilitar la redirección del tráfico hacia los
   puertos de salida específicos que usan los init containers.

{{< tip >}}
Debes usar la solución alternativa `runAsUser 1337` si el [proxy de DNS](/es/docs/ops/configuration/traffic-management/dns-proxy/) está habilitado y un init container envía tráfico a un nombre de host que requiere resolución DNS.
{{< /tip >}}

{{< tip >}}
Algunas plataformas (p. ej., OpenShift) no usan `1337` como `uid` del sidecar, sino un número pseudoaleatorio que solo se conoce en tiempo de ejecución. En esos casos, puedes indicar al proxy que se ejecute con un `uid` predefinido aprovechando la [función de inyección personalizada](/es/docs/setup/additional-setup/sidecar-injection/#customizing-injection), y usar ese mismo `uid` para el init container.
{{< /tip >}}

{{< warning >}}
Usa las exclusiones de captura de tráfico con precaución, ya que las anotaciones de exclusión de IP/puerto no solo se aplican al tráfico de los init containers,
sino también al tráfico de los contenedores de la aplicación. Es decir, el tráfico de la aplicación enviado a la IP/puerto configurados eludirá el sidecar de Istio.
{{< /warning >}}

### Compatibilidad con otros CNI {#compatibility-with-other-cnis}

El plugin CNI de Istio sigue la [especificación CNI](https://www.cni.dev/docs/spec/#container-network-interface-cni-specification) y debería ser compatible con cualquier CNI, runtime de contenedores
u otro plugin que también siga la especificación.

El plugin CNI de Istio funciona como un plugin CNI encadenado. Esto significa que su configuración se agrega a la lista de configuraciones de plugins CNI existentes.
Consulta la [referencia de la especificación CNI](https://www.cni.dev/docs/spec/#section-1-network-configuration-format) para más detalles.

Cuando se crea o elimina un pod, el runtime de contenedores invoca en orden cada plugin de la lista.

El plugin CNI de Istio realiza acciones para configurar la redirección del tráfico del pod de aplicación: en el modo de data plane sidecar, esto implica aplicar reglas de `iptables` en el namespace de red del pod
para redirigir el tráfico dentro del pod al proxy sidecar de Istio inyectado.
