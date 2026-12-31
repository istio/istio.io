---
title: Prerrequisitos específicos de la plataforma
description: Prerrequisitos específicos de la plataforma para instalar Istio en modo ambient.
weight: 2
aliases:
  - /docs/ops/ambient/install/platform-prerequisites
  - /latest/docs/ops/ambient/install/platform-prerequisites
owner: istio/wg-environments-maintainers
test: no
---

Este documento cubre cualquier prerrequisito específico de la plataforma o del entorno para instalar Istio en modo ambient.

## Plataforma

Ciertos entornos de Kubernetes requieren que establezcas varias opciones de configuración de Istio para admitirlos.

### Google Kubernetes Engine (GKE)

#### Perfil de plataforma

Cuando uses GKE, debes agregar el valor de `platform` correcto a tus comandos de instalación, ya que GKE usa ubicaciones no estándar para los binarios de CNI, lo que requiere anulaciones de Helm.

{{< tabset category-name="install-method" >}}

{{< tab name="Helm" category-value="helm" >}}

    {{< text syntax=bash >}}
    $ helm install istio-cni istio/cni -n istio-system --set profile=ambient --set global.platform=gke --wait
    {{< /text >}}

{{< /tab >}}

{{< tab name="istioctl" category-value="istioctl" >}}

    {{< text syntax=bash >}}
    $ istioctl install --set profile=ambient --set values.global.platform=gke
    {{< /text >}}

{{< /tab >}}

{{< /tabset >}}

#### Restricciones de namespaces

En GKE, cualquier pod con la `priorityClassName` [system-node-critical](https://kubernetes.io/docs/tasks/administer-cluster/guaranteed-scheduling-critical-addon-pods/) solo se puede instalar en namespaces que tengan definida una [`ResourceQuota`](https://kubernetes.io/docs/concepts/policy/resource-quotas/). Tanto el agente de nodo CNI de Istio como `ztunnel` requieren la clase `node-critical`.

En GKE, por defecto solo `kube-system` tiene definida una `ResourceQuota` para la clase `node-critical`. Al instalar Istio con el perfil `ambient`, se crea una `ResourceQuota` en el namespace `istio-system`.

Para instalar Istio en cualquier otro namespace, debes crear una `ResourceQuota` manualmente:

{{< text syntax=yaml >}}
apiVersion: v1
kind: ResourceQuota
metadata:
  name: gcp-critical-pods
  namespace: istio-system
spec:
  hard:
    pods: 1000
  scopeSelector:
    matchExpressions:
    - operator: In
      scopeName: PriorityClass
      values:
      - system-node-critical
{{< /text >}}

### Amazon Elastic Kubernetes Service (EKS)

Si estás usando EKS:

- con el CNI de VPC de Amazon
- con el enlace troncal de ENI de pod habilitado
- **y** estás usando SecurityGroups adjuntos a pods de EKS a través de [SecurityGroupPolicy](https://aws.github.io/aws-eks-best-practices/networking/sgpp/#enforcing-mode-use-strict-mode-for-isolating-pod-and-node-traffic)

[`POD_SECURITY_GROUP_ENFORCING_MODE` debe establecerse explícitamente en `standard`](https://github.com/aws/amazon-vpc-cni-k8s/blob/master/README.md#pod_security_group_enforcing_mode-v1110), o las sondas de estado del pod fallarán. Esto se debe a que Istio usa una dirección SNAT de enlace local para identificar las sondas de estado de kubelet, y el CNI de VPC actualmente enruta incorrectamente los paquetes de enlace local en el modo `strict` de Pod Security Group. Agregar explícitamente una exclusión de CIDR para la dirección de enlace local a tu SecurityGroup no funcionará, porque el modo de Pod Security Group del CNI de VPC funciona enrutando silenciosamente el tráfico a través de enlaces y haciéndolo pasar por el `pod ENI` troncal para aplicar la política de SecurityGroup. Dado que [el tráfico de enlace local no se puede enrutar a través de enlaces](https://datatracker.ietf.org/doc/html/rfc3927#section-2.6.2), la característica de Pod Security Group no puede, por diseño, aplicar políticas a ese tráfico y descarta los paquetes en modo `strict`.

Hay un [problema abierto en el componente CNI de VPC](https://github.com/aws/amazon-vpc-cni-k8s/issues/2797) para esta limitación. La recomendación actual del equipo de CNI de VPC es deshabilitar el modo `strict` para solucionarlo, si estás usando Pod Security Groups, o usar sondas de Kubernetes basadas en `exec` para tus pods en lugar de las basadas en kubelet.

Puedes verificar si tienes habilitado el enlace troncal de ENI de pod ejecutando el siguiente comando:

{{< text syntax=bash >}}
$ kubectl set env daemonset aws-node -n kube-system --list | grep ENABLE_POD_ENI
{{< /text >}}

Puedes verificar si tienes algún grupo de seguridad adjunto a un pod en tu clúster ejecutando el siguiente comando:

{{< text syntax=bash >}}
$ kubectl get securitygrouppolicies.vpcresources.k8s.aws
{{< /text >}}

Puedes establecer `POD_SECURITY_GROUP_ENFORCING_MODE=standard` ejecutando el siguiente comando y reciclando los pods afectados:

{{< text syntax=bash >}}
$ kubectl set env daemonset aws-node -n kube-system POD_SECURITY_GROUP_ENFORCING_MODE=standard
{{< /text >}}

### k3d

Cuando uses [k3d](https://k3d.io/) con el CNI de Flannel predeterminado, debes agregar el valor de `platform` correcto a tus comandos de instalación, ya que k3d usa ubicaciones no estándar para la configuración y los binarios de CNI, lo que requiere algunas anulaciones de Helm.

1. Crea un clúster con Traefik deshabilitado para que no entre en conflicto con los ingress gateways de Istio:

    {{< text bash >}}
    $ k3d cluster create --api-port 6550 -p '9080:80@loadbalancer' -p '9443:443@loadbalancer' --agents 2 --k3s-arg '--disable=traefik@server:*'
    {{< /text >}}

1.  Establece `global.platform=k3d` al instalar los charts de Istio. Por ejemplo:

    {{< tabset category-name="install-method" >}}

    {{< tab name="Helm" category-value="helm" >}}

        {{< text syntax=bash >}}
        $ helm install istio-cni istio/cni -n istio-system --set profile=ambient --set global.platform=k3d --wait
        {{< /text >}}

    {{< /tab >}}

    {{< tab name="istioctl" category-value="istioctl" >}}

        {{< text syntax=bash >}}
        $ istioctl install --set profile=ambient --set values.global.platform=k3d
        {{< /text >}}

    {{< /tab >}}

    {{< /tabset >}}

### K3s

Cuando uses [K3s](https://k3s.io/) y uno de sus CNI incluidos, debes agregar el valor de `platform` correcto a tus comandos de instalación, ya que K3s usa ubicaciones no estándar para la configuración y los binarios de CNI, lo que requiere algunas anulaciones de Helm. Para las rutas predeterminadas de K3s, Istio proporciona anulaciones integradas basadas en el valor `global.platform`.

{{< tabset category-name="install-method" >}}

{{< tab name="Helm" category-value="helm" >}}

    {{< text syntax=bash >}}
    $ helm install istio-cni istio/cni -n istio-system --set profile=ambient --set global.platform=k3s --wait
    {{< /text >}}

{{< /tab >}}

{{< tab name="istioctl" category-value="istioctl" >}}

    {{< text syntax=bash >}}
    $ istioctl install --set profile=ambient --set values.global.platform=k3s
    {{< /text >}}

{{< /tab >}}

{{< /tabset >}}

Sin embargo, estas ubicaciones se pueden anular en K3s, [según la documentación de K3s](https://docs.k3s.io/cli/server#k3s-server-cli-help). Si estás usando K3s con un CNI personalizado no incluido, K3s no establece las rutas de CNI para `containerd`, por lo que `containerd` usa sus valores predeterminados, `/etc/cni/net.d` y `/opt/cni/bin`. En ese caso, no establezcas `global.platform=k3s` y define las rutas que usa tu CNI; [consulta la documentación de K3s para obtener más detalles](https://docs.k3s.io/networking/basic-network-options#custom-cni). Si `/var/lib/rancher/k3s/agent/etc/containerd/config.toml` en un nodo define `bin_dir` (o `bin_dirs`) y `conf_dir`, `containerd` usa esos directorios en su lugar. Por ejemplo:

{{< tabset category-name="install-method" >}}

{{< tab name="Helm" category-value="helm" >}}

    {{< text syntax=bash >}}
    $ helm install istio-cni istio/cni -n istio-system --set profile=ambient --wait --set cniConfDir=/etc/cni/net.d --set cniBinDir=/opt/cni/bin
    {{< /text >}}

{{< /tab >}}

{{< tab name="istioctl" category-value="istioctl" >}}

    {{< text syntax=bash >}}
    $ istioctl install --set profile=ambient --set values.cni.cniConfDir=/etc/cni/net.d --set values.cni.cniBinDir=/opt/cni/bin
    {{< /text >}}

{{< /tab >}}

{{< /tabset >}}

### MicroK8s

Si estás instalando Istio en [MicroK8s](https://microk8s.io/), debes agregar el valor de `platform` correcto a tus comandos de instalación, ya que MicroK8s [usa ubicaciones no estándar para la configuración y los binarios de CNI](https://microk8s.io/docs/change-cidr). Por ejemplo:

{{< tabset category-name="install-method" >}}

{{< tab name="Helm" category-value="helm" >}}

    {{< text syntax=bash >}}
    $ helm install istio-cni istio/cni -n istio-system --set profile=ambient --set global.platform=microk8s --wait

    {{< /text >}}

{{< /tab >}}

{{< tab name="istioctl" category-value="istioctl" >}}

    {{< text syntax=bash >}}
    $ istioctl install --set profile=ambient --set values.global.platform=microk8s
    {{< /text >}}

{{< /tab >}}

{{< /tabset >}}

### minikube

Si estás usando [minikube](https://kubernetes.io/docs/tasks/tools/install-minikube/) con el [controlador de Docker](https://minikube.sigs.k8s.io/docs/drivers/docker/),
debes agregar el valor de `platform` correcto a tus comandos de instalación, ya que minikube con Docker usa una ruta de montaje de enlace no estándar para los contenedores.
Por ejemplo:

{{< tabset category-name="install-method" >}}

{{< tab name="Helm" category-value="helm" >}}

    {{< text syntax=bash >}}
    $ helm install istio-cni istio/cni -n istio-system --set profile=ambient --set global.platform=minikube --wait
    {{< /text >}}

{{< /tab >}}

{{< tab name="istioctl" category-value="istioctl" >}}

    {{< text syntax=bash >}}
    $ istioctl install --set profile=ambient --set values.global.platform=minikube
    {{< /text >}}

{{< /tab >}}

{{< /tabset >}}

### Red Hat OpenShift

OpenShift requiere que los componentes `ztunnel` e `istio-cni` se instalen en el namespace `kube-system`, y que establezcas `global.platform=openshift` para todos los charts.

Al desplegar Istio en modo ambient en OpenShift, establece `routingViaHost: true` en el spec de `gatewayConfig` para habilitar el modo de gateway
`local` de OVN-Kubernetes. Esta configuración se hace una sola vez y es necesaria si los manifiestos de tus pods incluyen sondas de liveness o readiness, ya que garantiza
que el tráfico de las sondas se enrute a través del host y siga su tabla de enrutamiento, algo necesario para que las sondas funcionen
correctamente. Para configurar el modo de gateway en tiempo de ejecución, sigue los pasos que se describen
[aquí](https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/ovn-kubernetes_network_plugin/configuring-gateway).

{{< tabset category-name="install-method" >}}

{{< tab name="Helm" category-value="helm" >}}

    Debes usar `--set global.platform=openshift` en **cada** chart que instales, por ejemplo, con el chart `istiod`:

    {{< text syntax=bash >}}
    $ helm install istiod istio/istiod -n istio-system --set profile=ambient --set global.platform=openshift --wait
    {{< /text >}}

    Además, debes instalar `istio-cni` y `ztunnel` en el namespace `kube-system`, por ejemplo:

    {{< text syntax=bash >}}
    $ helm install istio-cni istio/cni -n kube-system --set profile=ambient --set global.platform=openshift --wait
    $ helm install ztunnel istio/ztunnel -n kube-system --set profile=ambient --set global.platform=openshift --wait
    {{< /text >}}

{{< /tab >}}

{{< tab name="istioctl" category-value="istioctl" >}}

    {{< text syntax=bash >}}
    $ istioctl install --set profile=openshift-ambient --skip-confirmation
    {{< /text >}}

{{< /tab >}}

{{< /tabset >}}

## Complementos de CNI

Las siguientes configuraciones se aplican a todas las plataformas, cuando se utilizan ciertos complementos de {{< gloss "CNI" >}}CNI{{< /gloss >}}:

### Cilium

1. Actualmente, Cilium elimina por defecto y de forma proactiva otros complementos de CNI y su configuración, y debe configurarse con
`cni.exclusive = false` para admitir correctamente el encadenamiento. Consulta [la documentación de Cilium](https://docs.cilium.io/en/stable/helm-reference/) para obtener más detalles.
1. El enmascaramiento BPF de Cilium está actualmente deshabilitado por defecto y tiene problemas con el uso que hace Istio de direcciones IP de enlace local para las verificaciones de estado de Kubernetes. Habilitar el enmascaramiento BPF mediante `bpf.masquerade=true` no se admite actualmente y hace que las verificaciones de estado de los pods no funcionen en Istio ambient. La implementación de enmascaramiento con iptables predeterminada de Cilium debería seguir funcionando correctamente.
1. Debido a cómo Cilium administra la identidad del nodo e internamente permite las sondas de estado a nivel de nodo a los pods,
aplicar cualquier `NetworkPolicy` de DENEGACIÓN predeterminada en una instalación de Cilium CNI subyacente a Istio en modo ambient hará que las sondas de estado de `kubelet` (que por defecto están exentas silenciosamente de toda aplicación de políticas por parte de Cilium) se bloqueen. Esto se debe a que Istio usa una dirección SNAT de enlace local para las sondas de estado de kubelet, de la que Cilium no tiene conocimiento, y Cilium no tiene una opción para eximir las direcciones de enlace local de la aplicación de políticas.

    Esto se puede resolver aplicando la siguiente `CiliumClusterWideNetworkPolicy`:

    {{< text syntax=yaml >}}
    apiVersion: "cilium.io/v2"
    kind: CiliumClusterwideNetworkPolicy
    metadata:
      name: "allow-ambient-hostprobes"
    spec:
      description: "Allows SNAT-ed kubelet health check probes into ambient pods"
      enableDefaultDeny:
        egress: false
        ingress: false
      endpointSelector: {}
      ingress:
      - fromCIDR:
        - "169.254.7.127/32"
    {{< /text >}}

    Esta anulación de política *no* es necesaria a menos que ya tengas otras `NetworkPolicies` o `CiliumNetworkPolicies` de denegación predeterminada aplicadas en tu clúster.

    Consulta [el problema #49277](https://github.com/istio/istio/issues/49277) y [CiliumClusterWideNetworkPolicy](https://docs.cilium.io/en/stable/network/kubernetes/policy/#ciliumclusterwidenetworkpolicy) para obtener más detalles.

Cuando se utiliza Cilium para reemplazar kube-proxy, ten en cuenta las opciones de configuración adicionales necesarias para que Istio funcione correctamente en modo ambient, descritas en la [documentación de Cilium](https://docs.cilium.io/en/stable/network/servicemesh/istio/).

### Antrea

Cuando Antrea se ejecuta en modo de encadenamiento de CNI (`trafficEncapMode: networkPolicyOnly`), copia el archivo de configuración del CNI primario en `05-antrea.conflist` y, a partir de ese momento, solo vigila ese archivo primario.
La compatibilidad de Istio con este modo de encadenamiento requiere Istio 1.32.1, 1.31.5, 1.30.9 o posterior (consulta el [PR #62550 de Istio](https://github.com/istio/istio/pull/62550)).

Mantén el complemento de CNI de Istio en su modo encadenado por defecto y haz que apunte al archivo de configuración del CNI primario, para que ambos complementos se encadenen sobre el mismo archivo sin importar cuál se inicie primero en un nodo:

{{< text syntax=bash >}}
$ helm install istio-cni istio/cni -n istio-system --set profile=ambient --set cniConfFileName=10-aws.conflist --wait
{{< /text >}}

Usa el nombre del archivo de configuración de tu CNI primario, por ejemplo `10-aws.conflist` en EKS o `10-azure.conflist` en AKS.

Como alternativa, puedes habilitar `istioOwnedCNIConfig`, siempre que `cniConfFileName` no esté configurado: en ese caso, el agente CNI de Istio sigue automáticamente el archivo de configuración de Antrea. No combines `istioOwnedCNIConfig` con un `cniConfFileName` explícito: el archivo de configuración propio de Istio se ordena antes que `05-antrea.conflist`, por lo que el runtime de contenedores nunca usa el archivo de Antrea y las políticas de red de Antrea no se aplican a los pods nuevos.
