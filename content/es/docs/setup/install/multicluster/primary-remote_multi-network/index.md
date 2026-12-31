---
title: Instalar Primary-Remote en redes diferentes
description: Instala un mesh de Istio en clústeres primarios y remotos en redes diferentes.
weight: 40
keywords: [kubernetes,multicluster]
test: yes
owner: istio/wg-environments-maintainers
---
Sigue esta guía para instalar el control plane de Istio en `cluster1` (el
{{< gloss "primary cluster" >}}clúster primario{{< /gloss >}}) y configurar `cluster2` (el
{{< gloss "remote cluster" >}}clúster remoto{{< /gloss >}}) para que use el control plane de
`cluster1`. El clúster `cluster1` está en la red `network1`, mientras que `cluster2`
está en la red `network2`. Esto significa que no hay conectividad directa
entre los pods de clústeres distintos.

Antes de continuar, asegúrate de completar los pasos de
[antes de empezar](/es/docs/setup/install/multicluster/before-you-begin).

{{< boilerplate multi-cluster-with-metallb >}}

En esta configuración, el clúster `cluster1` observará los API Servers de
ambos clústeres para obtener los endpoints. De esta forma, el control plane podrá
proporcionar descubrimiento de servicios a los workloads de ambos clústeres.

Los workloads de los servicios de clústeres distintos se comunican indirectamente, mediante
gateways dedicados al tráfico [east-west](https://en.wikipedia.org/wiki/East-west_traffic).
El gateway de cada clúster debe ser accesible desde el otro clúster.

Los servicios de `cluster2` llegarán al control plane de `cluster1` a través del
mismo east-west gateway.

{{< image width="75%"
    link="arch.svg"
    caption="Clústeres primario y remoto en redes separadas"
    >}}

## Establecer la red por defecto de `cluster1` {#set-the-default-network-for-cluster1}

Si el namespace istio-system ya está creado, debes establecer allí la red del clúster:

{{< text syntax=bash snip_id=set_default_network_for_cluster1 >}}
$ kubectl --context="${CTX_CLUSTER1}" get namespace istio-system && \
  kubectl --context="${CTX_CLUSTER1}" label namespace istio-system topology.istio.io/network=network1
{{< /text >}}

## Configurar `cluster1` como primario {#configure-cluster1-as-a-primary}

Crea la configuración de `istioctl` para `cluster1`:

{{< tabset category-name="multicluster-primary-remote-install-type-primary-cluster" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

Instala Istio como primario en `cluster1` usando istioctl y la API `IstioOperator`.

{{< text bash >}}
$ cat <<EOF > cluster1.yaml
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  values:
    global:
      meshID: mesh1
      multiCluster:
        clusterName: cluster1
      network: network1
      externalIstiod: true
EOF
{{< /text >}}

Aplica la configuración a `cluster1`:

{{< text bash >}}
$ istioctl install --context="${CTX_CLUSTER1}" -f cluster1.yaml
{{< /text >}}

Observa que `values.global.externalIstiod` está establecido en `true`. Esto permite que el control plane
instalado en `cluster1` también funcione como control plane externo para otros clústeres remotos.
Cuando esta función está habilitada, `istiod` intentará adquirir el bloqueo de liderazgo y, en consecuencia, gestionar
los clústeres remotos [anotados adecuadamente](#set-the-control-plane-cluster-for-cluster2) que estén
conectados a él (en este caso, `cluster2`).

{{< /tab >}}

{{< tab name="Helm" category-value="helm" >}}

Instala Istio como primario en `cluster1` con los siguientes comandos de Helm:

Instala el chart `base` en `cluster1`:

{{< text bash >}}
$ helm install istio-base istio/base -n istio-system --kube-context "${CTX_CLUSTER1}"
{{< /text >}}

Luego, instala el chart `istiod` en `cluster1` con la siguiente configuración multiclúster:

{{< text bash >}}
$ helm install istiod istio/istiod -n istio-system --kube-context "${CTX_CLUSTER1}" --set global.meshID=mesh1 --set global.externalIstiod=true --set global.multiCluster.clusterName=cluster1 --set global.network=network1
{{< /text >}}

Observa que `values.global.externalIstiod` está establecido en `true`. Esto permite que el control plane
instalado en `cluster1` también funcione como control plane externo para otros clústeres remotos.
Cuando esta función está habilitada, `istiod` intentará adquirir el bloqueo de liderazgo y, en consecuencia, gestionar
los clústeres remotos [anotados adecuadamente](#set-the-control-plane-cluster-for-cluster2) que estén
conectados a él (en este caso, `cluster2`).

{{< /tab >}}

{{< /tabset >}}

## Instalar el east-west gateway en `cluster1` {#install-the-east-west-gateway-in-cluster1}

Instala un gateway en `cluster1` dedicado al tráfico east-west. Por
defecto, este gateway será público en Internet. Los sistemas en producción pueden
requerir restricciones de acceso adicionales (p. ej., mediante reglas de firewall) para evitar
ataques externos. Consulta con tu proveedor de nube qué opciones hay
disponibles.

{{< tabset category-name="east-west-gateway-install-type-cluster-1" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

{{< text syntax=bash snip_id=install_eastwest_gateway_iop_cluster1 >}}
$ @samples/multicluster/gen-eastwest-gateway.sh@ \
    --network network1 | \
    istioctl --context="${CTX_CLUSTER1}" install -y -f -
{{< /text >}}

{{< warning >}}
Si el control plane se instaló con una revisión, agrega el flag `--revision rev` al comando `gen-eastwest-gateway.sh`.
{{< /warning >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

Instala el east-west gateway en `cluster1` con el siguiente comando de Helm:

{{< text syntax=bash snip_id=install_eastwest_gateway_helm_cluster1 >}}
$ helm install istio-eastwestgateway istio/gateway -n istio-system --kube-context "${CTX_CLUSTER1}" --set name=istio-eastwestgateway --set networkGateway=network1
{{< /text >}}

{{< warning >}}
Si el control plane se instaló con una revisión, debes agregar el flag `--set revision=<my-revision>` al comando de instalación de Helm.
{{< /warning >}}

{{< /tab >}}

{{< /tabset >}}

Espera a que se asigne una dirección IP externa al east-west gateway:

{{< text syntax=bash snip_id=wait_eastwest_gateway_cluster1 >}}
$ kubectl --context="${CTX_CLUSTER1}" get svc istio-eastwestgateway -n istio-system
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
istio-eastwestgateway   LoadBalancer   10.80.6.124   34.75.71.237   ...       51s
{{< /text >}}

## Exponer el control plane en `cluster1` {#expose-the-control-plane-in-cluster1}

Antes de poder instalar en `cluster2`, primero tenemos que exponer el control plane de
`cluster1` para que los servicios de `cluster2` puedan acceder al descubrimiento de servicios.

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text syntax=bash snip_id=expose_istiod_iop >}}
$ kubectl apply --context="${CTX_CLUSTER1}" -n istio-system -f \
    @samples/multicluster/expose-istiod.yaml@
{{< /text >}}

{{< warning >}}
Si el control plane se instaló con una revisión `rev`, usa en su lugar el siguiente comando:

{{< text syntax=bash snip_id=expose_istiod_iop_revision >}}
$ sed 's/{{.Revision}}/rev/g' @samples/multicluster/expose-istiod-rev.yaml.tmpl@ | kubectl apply --context="${CTX_CLUSTER1}" -n istio-system -f -
{{< /text >}}

{{< /warning >}}

{{< /tab >}}
{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< tip >}}
Aquí, la Gateway API de Kubernetes se usa solo para configurar los gateways, no para instalarlos.
En una topología primary-remote, solo `cluster1` ejecuta un control plane, y los controladores de Istio para la Gateway API
solo funcionan en el clúster que tiene el control plane. Por lo tanto, ignorarían un
recurso `Gateway` aplicado en `cluster2` y no podrían desplegar un gateway allí. Instalar ambos
gateways de la misma forma, con `istioctl` o Helm, mantiene la coherencia entre los dos clústeres.

Esto es distinto de un mesh [multi-primary](/es/docs/setup/install/multicluster/multi-primary_multi-network/),
donde cada clúster ejecuta un control plane y un recurso `Gateway` despliega el east-west
gateway en cada uno de ellos.
{{< /tip >}}

Los CRDs de la Gateway API de Kubernetes no vienen instalados por defecto en la mayoría de los clústeres de Kubernetes, así que
asegúrate de que estén instalados en `cluster1` antes de usar la Gateway API. No son necesarios en
`cluster2`:

{{< text syntax=bash snip_id=install_gateway_api_crds_cluster1 >}}
$ kubectl get crd tlsroutes.gateway.networking.k8s.io --context="${CTX_CLUSTER1}" &> /dev/null || \
  { kubectl kustomize "github.com/kubernetes-sigs/gateway-api/config/crd?ref={{< k8s_gateway_api_version >}}" | kubectl apply -f - --context="${CTX_CLUSTER1}"; }
{{< /text >}}

Aplica un recurso `Gateway` no gestionado que se asocie al `Service` del east-west gateway y exponga
el control plane. El valor de `addresses` debe coincidir exactamente con el `Service` existente, y el `Gateway`
debe permanecer en `istio-system`, el namespace del `Service`. Istio usa esa vinculación para asociar la
configuración al `Service` existente en lugar de desplegar un gateway nuevo. Como ambos clústeres
tienen un `Service` llamado `istio-eastwestgateway` en `istio-system`, este recurso configura el
east-west gateway de ambos clústeres:

{{< text syntax="bash yaml" snip_id=expose_istiod_gtwapi >}}
$ kubectl apply --context="${CTX_CLUSTER1}" -f - <<EOF
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: eastwestgateway-istiod
  namespace: istio-system
spec:
  gatewayClassName: istio
  addresses:
  - type: Hostname
    value: istio-eastwestgateway.istio-system.svc.cluster.local
  listeners:
  - name: tls-istiod
    port: 15012
    protocol: TLS
    tls:
      mode: Passthrough
  - name: tls-istiodwebhook
    port: 15017
    protocol: TLS
    tls:
      mode: Passthrough
---
apiVersion: gateway.networking.k8s.io/v1
kind: TLSRoute
metadata:
  name: istiod-xds
  namespace: istio-system
spec:
  hostnames:
  - istiod.istio-system.svc
  parentRefs:
  - name: eastwestgateway-istiod
    sectionName: tls-istiod
  rules:
  - backendRefs:
    - name: istiod
      port: 15012
---
apiVersion: gateway.networking.k8s.io/v1
kind: TLSRoute
metadata:
  name: istiod-webhook
  namespace: istio-system
spec:
  hostnames:
  - istiod.istio-system.svc
  parentRefs:
  - name: eastwestgateway-istiod
    sectionName: tls-istiodwebhook
  rules:
  - backendRefs:
    - name: istiod
      port: 443
EOF
{{< /text >}}

{{< warning >}}
Si el control plane se instaló con una revisión `rev`, el servicio `istiod` se llama
`istiod-rev`. Ajusta ambas rutas en consecuencia: establece `hostnames` en
`istiod-rev.istio-system.svc` y `backendRefs[0].name` en `istiod-rev`.

A diferencia de `expose-istiod.yaml`, estas rutas no pueden usar un comodín para el SNI, porque la Gateway API
rechaza `*` en `hostnames`.
{{< /warning >}}

{{< /tab >}}

{{< /tabset >}}

## Establecer el clúster del control plane para `cluster2` {#set-the-control-plane-cluster-for-cluster2}

Tenemos que identificar el clúster del control plane externo que debe gestionar `cluster2` anotando el
namespace istio-system:

{{< text syntax=bash snip_id=set_control_plane_cluster_for_cluster2 >}}
$ kubectl --context="${CTX_CLUSTER2}" create namespace istio-system
$ kubectl --context="${CTX_CLUSTER2}" annotate namespace istio-system topology.istio.io/controlPlaneClusters=cluster1
{{< /text >}}

Establecer la anotación de namespace `topology.istio.io/controlPlaneClusters` en `cluster1` indica al `istiod`
que se ejecuta en el mismo namespace (istio-system en este caso) en `cluster1` que gestione `cluster2` cuando este
se [conecte como clúster remoto](#attach-cluster2-as-a-remote-cluster-of-cluster1).

## Establecer la red por defecto de `cluster2` {#set-the-default-network-for-cluster2}

Establece la red de `cluster2` agregando una etiqueta al namespace istio-system:

{{< text syntax=bash snip_id=set_default_network_for_cluster2 >}}
$ kubectl --context="${CTX_CLUSTER2}" label namespace istio-system topology.istio.io/network=network2
{{< /text >}}

## Configurar `cluster2` como remoto {#configure-cluster2-as-a-remote}

Guarda la dirección del east-west gateway de `cluster1`.

{{< text syntax=bash snip_id=get_discovery_address >}}
$ export DISCOVERY_ADDRESS=$(kubectl \
    --context="${CTX_CLUSTER1}" \
    -n istio-system get svc istio-eastwestgateway \
    -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
{{< /text >}}

Ahora crea una configuración remota en `cluster2`.

{{< tabset category-name="multicluster-primary-remote-install-type-remote-cluster" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

{{< text syntax=bash snip_id=create_cluster2_istio_operator_config >}}
$ cat <<EOF > cluster2.yaml
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  profile: remote
  values:
    istiodRemote:
      injectionPath: /inject/cluster/cluster2/net/network2
    global:
      remotePilotAddress: ${DISCOVERY_ADDRESS}
EOF
{{< /text >}}

Aplica la configuración a `cluster2`:

{{< text syntax=bash snip_id=install_istioctl_cluster2 >}}
$ istioctl install --context="${CTX_CLUSTER2}" -f cluster2.yaml
{{< /text >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

Instala Istio como remoto en `cluster2` con los siguientes comandos de Helm:

Instala el chart `base` en `cluster2`:

{{< text syntax=bash snip_id=install_base_chart_cluster2 >}}
$ helm install istio-base istio/base -n istio-system --set profile=remote --kube-context "${CTX_CLUSTER2}"
{{< /text >}}

Luego, instala el chart `istiod` en `cluster2` con la siguiente configuración multiclúster:

{{< text syntax=bash snip_id=install_istiod_chart_cluster2 >}}
$ helm install istiod istio/istiod -n istio-system --set profile=remote --set global.multiCluster.clusterName=cluster2 --set global.network=network2 --set istiodRemote.injectionPath=/inject/cluster/cluster2/net/network2 --set global.remotePilotAddress="${DISCOVERY_ADDRESS}" --kube-context "${CTX_CLUSTER2}"
{{< /text >}}

{{< tip >}}

El perfil `remote` de los charts de Helm `base` e `istiod` solo está disponible a partir de la versión 1.24 de Istio.

{{< /tip >}}

{{< /tab >}}

{{< /tabset >}}

{{< tip >}}
Aquí configuramos la ubicación del control plane mediante los parámetros `injectionPath` y
`remotePilotAddress`. Aunque es práctico para una demostración, en un entorno de
producción se recomienda configurar en su lugar el parámetro `injectionURL` con
certificados DNS firmados correctamente, de forma similar a la configuración que se muestra en las
[instrucciones del control plane externo](/es/docs/setup/install/external-controlplane/#register-the-new-cluster).
{{< /tip >}}

## Conectar `cluster2` como clúster remoto de `cluster1` {#attach-cluster2-as-a-remote-cluster-of-cluster1}

Para conectar el clúster remoto a su control plane, damos al control
plane de `cluster1` acceso al API Server de `cluster2`. Esto hará lo
siguiente:

- Permite que el control plane autentique las solicitudes de conexión de los
  workloads que se ejecutan en `cluster2`. Sin acceso al API Server, el control
  plane rechazará las solicitudes.

- Habilita el descubrimiento de los endpoints de los servicios que se ejecutan en `cluster2`.

Como se ha incluido en la anotación de namespace `topology.istio.io/controlPlaneClusters`,
el control plane de `cluster1` también:

- Parchea los certificados de los webhooks de `cluster2`.

- Inicia el controlador de namespaces, que escribe configmaps en los namespaces de `cluster2`.

Para dar acceso al API Server de `cluster2`, generamos un remote secret y
lo aplicamos a `cluster1`:

{{< text syntax=bash snip_id=attach_cluster2_as_remote_cluster >}}
$ istioctl create-remote-secret \
    --context="${CTX_CLUSTER2}" \
    --name=cluster2 | \
    kubectl apply -f - --context="${CTX_CLUSTER1}"
{{< /text >}}

## Instalar el east-west gateway en `cluster2` {#install-the-east-west-gateway-in-cluster2}

Como hicimos antes con `cluster1`, instala un gateway en `cluster2` dedicado
al tráfico east-west y expón los servicios de usuario.

{{< tabset category-name="east-west-gateway-install-type-cluster-2" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

{{< text syntax=bash snip_id=install_eastwest_gateway_iop_cluster2 >}}
$ @samples/multicluster/gen-eastwest-gateway.sh@ \
    --network network2 | \
    istioctl --context="${CTX_CLUSTER2}" install -y -f -
{{< /text >}}

{{< /tab >}}
{{< tab name="Helm" category-value="helm" >}}

Instala el east-west gateway en `cluster2` con el siguiente comando de Helm:

{{< text syntax=bash snip_id=install_eastwest_gateway_helm_cluster2 >}}
$ helm install istio-eastwestgateway istio/gateway -n istio-system --kube-context "${CTX_CLUSTER2}" --set name=istio-eastwestgateway --set networkGateway=network2
{{< /text >}}

{{< warning >}}
Si el control plane se instaló con una revisión, debes agregar `--set revision=<my-revision>` al comando de instalación de Helm.
{{< /warning >}}

{{< /tab >}}

{{< /tabset >}}

Espera a que se asigne una dirección IP externa al east-west gateway:

{{< text syntax=bash snip_id=wait_eastwest_gateway_cluster2 >}}
$ kubectl --context="${CTX_CLUSTER2}" get svc istio-eastwestgateway -n istio-system
NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
istio-eastwestgateway   LoadBalancer   10.0.12.121   34.122.91.98   ...       51s
{{< /text >}}

## Exponer los servicios en `cluster1` y `cluster2` {#expose-services-in-cluster1-and-cluster2}

Como los clústeres están en redes separadas, también hay que exponer todos los
servicios de usuario (*.local) en el east-west gateway de ambos clústeres. Aunque estos
gateways son públicos en Internet, a los servicios que hay detrás de ellos solo pueden acceder
los servicios que tengan un certificado mTLS de confianza y un ID de workload, igual que si estuvieran
en la misma red.

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text syntax=bash snip_id=expose_services >}}
$ kubectl --context="${CTX_CLUSTER1}" apply -n istio-system -f \
    @samples/multicluster/expose-services.yaml@
{{< /text >}}

{{< tip >}}
Como `cluster2` está instalado con el perfil `remote`, exponer los servicios en el clúster primario los expondrá en los east-west gateways de ambos clústeres.
{{< /tip >}}

{{< /tab >}}
{{< tab name="Gateway API" category-value="gateway-api" >}}

Aplica un recurso `Gateway` no gestionado que se asocie al `Service` del east-west gateway y exponga
los servicios de usuario. Usa el mismo valor de `addresses` y el mismo namespace `istio-system` que en el `Gateway`
que expone el control plane. El listener `auto-passthrough` de este recurso expone los servicios de usuario en los east-west gateways de ambos
clústeres:

{{< text syntax="bash yaml" snip_id=expose_services_gtwapi >}}
$ kubectl apply --context="${CTX_CLUSTER1}" -f - <<EOF
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: eastwestgateway-services
  namespace: istio-system
spec:
  gatewayClassName: istio
  addresses:
  - type: Hostname
    value: istio-eastwestgateway.istio-system.svc.cluster.local
  listeners:
  - name: tls-passthrough
    hostname: "*.local"
    port: 15443
    protocol: TLS
    tls:
      mode: Passthrough
      options:
        gateway.istio.io/listener-protocol: auto-passthrough
EOF
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

**¡Felicidades!** ¡Instalaste correctamente un mesh de Istio en clústeres primarios
y remotos en redes diferentes!

## Próximos pasos {#next-steps}

Ahora puedes [verificar la instalación](/es/docs/setup/install/multicluster/verify).

## Limpieza {#cleanup}

Desinstala Istio de `cluster1` y de `cluster2` usando el mismo mecanismo con el que lo instalaste (istioctl o Helm).

{{< tabset category-name="multicluster-uninstall-type-cluster-1" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

Desinstala Istio en `cluster1`:

{{< text syntax=bash snip_id=none >}}
$ istioctl uninstall --context="${CTX_CLUSTER1}" -y --purge
$ kubectl delete ns istio-system --context="${CTX_CLUSTER1}"
{{< /text >}}

Desinstala Istio en `cluster2`:

{{< text syntax=bash snip_id=none >}}
$ istioctl uninstall --context="${CTX_CLUSTER2}" -y --purge
$ kubectl delete ns istio-system --context="${CTX_CLUSTER2}"
{{< /text >}}

{{< /tab >}}

{{< tab name="Helm" category-value="helm" >}}

Elimina la instalación de Istio con Helm de `cluster1`:

{{< text syntax=bash snip_id=cleanup_helm_cluster1 >}}
$ helm delete istiod -n istio-system --kube-context "${CTX_CLUSTER1}"
$ helm delete istio-eastwestgateway -n istio-system --kube-context "${CTX_CLUSTER1}"
$ helm delete istio-base -n istio-system --kube-context "${CTX_CLUSTER1}"
{{< /text >}}

Elimina el namespace `istio-system` de `cluster1`:

{{< text syntax=bash snip_id=delete_istio_system_cluster1 >}}
$ kubectl delete ns istio-system --context="${CTX_CLUSTER1}"
{{< /text >}}

Elimina la instalación de Istio con Helm de `cluster2`:

{{< text syntax=bash snip_id=cleanup_helm_cluster2 >}}
$ helm delete istiod -n istio-system --kube-context "${CTX_CLUSTER2}"
$ helm delete istio-eastwestgateway -n istio-system --kube-context "${CTX_CLUSTER2}"
$ helm delete istio-base -n istio-system --kube-context "${CTX_CLUSTER2}"
{{< /text >}}

Elimina el namespace `istio-system` de `cluster2`:

{{< text syntax=bash snip_id=delete_istio_system_cluster2 >}}
$ kubectl delete ns istio-system --context="${CTX_CLUSTER2}"
{{< /text >}}

(Opcional) Elimina los CRDs instalados por Istio:

Eliminar los CRDs borra de forma permanente todos los recursos de Istio que hayas creado en tus clústeres.
Para eliminar los CRDs de Istio instalados en tus clústeres:

{{< text syntax=bash snip_id=delete_crds >}}
$ kubectl get crd -oname --context "${CTX_CLUSTER1}" | grep --color=never 'istio.io' | xargs kubectl delete --context "${CTX_CLUSTER1}"
$ kubectl get crd -oname --context "${CTX_CLUSTER2}" | grep --color=never 'istio.io' | xargs kubectl delete --context "${CTX_CLUSTER2}"
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

(Opcional) Si usaste la Gateway API e instalaste sus CRDs para esta guía, elimínalos también de
`cluster1`:

{{< text syntax=bash snip_id=delete_gateway_api_crds >}}
$ kubectl get crd -oname --context "${CTX_CLUSTER1}" | grep --color=never 'gateway.networking.k8s.io' | xargs kubectl delete --context "${CTX_CLUSTER1}"
{{< /text >}}
