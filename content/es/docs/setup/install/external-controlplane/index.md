---
title: Instalar Istio con un control plane externo
description: Instala Istio con un control plane externo y un data plane en un clúster remoto.
weight: 50
aliases:
    - /docs/setup/additional-setup/external-controlplane/
    - /latest/docs/setup/additional-setup/external-controlplane/
keywords: [external,control,istiod,remote]
owner: istio/wg-environments-maintainers
test: yes
---

Esta guía te lleva paso a paso por el proceso de instalar un {{< gloss "external control plane" >}}control plane externo{{< /gloss >}}
y luego conectar a él uno o más {{< gloss "remote cluster" >}}clústeres remotos{{< /gloss >}}.
El [modelo de despliegue](/es/docs/ops/deployment/deployment-models/#control-plane-models) de control plane externo
permite que un operador del mesh instale y gestione un control plane en un clúster externo, separado del clúster
del data plane (o de los varios clústeres) que conforman el mesh. Este modelo de despliegue permite una separación clara
entre los operadores del mesh y los administradores del mesh. Los operadores del mesh instalan y gestionan los control planes de Istio, mientras que los
administradores del mesh solo necesitan configurar el mesh.

{{< image width="75%"
    link="external-controlplane.svg"
    caption="Clúster del control plane externo y clúster remoto"
    >}}

Los proxies de Envoy (sidecars y gateways) que se ejecutan en el clúster remoto acceden al istiod externo a través de un ingress gateway
que expone los endpoints necesarios para el descubrimiento, la CA, la inyección y la validación.

Aunque la configuración y la gestión del control plane externo las realiza el operador del mesh en el clúster externo,
el primer clúster remoto conectado a un control plane externo actúa como clúster de configuración del propio mesh.
El administrador del mesh usará el clúster de configuración para configurar los recursos del mesh (gateways, virtual services, etc.),
además de los propios servicios del mesh. El control plane externo accederá de forma remota a esta configuración desde
el servidor de API de Kubernetes, como se muestra en el diagrama anterior.

## Antes de empezar {#before-you-begin}

### Clústeres {#clusters}

Esta guía requiere que tengas dos clústeres de Kubernetes con cualquiera de las
[versiones de Kubernetes soportadas:](/es/docs/releases/supported-releases#support-status-of-istio-releases) {{< supported_kubernetes_versions >}}.

El primer clúster alojará el {{< gloss "external control plane" >}}control plane externo{{< /gloss >}} instalado en el
namespace `external-istiod`. También se instala un ingress gateway en el namespace `istio-system` para proporcionar
acceso entre clústeres al control plane externo.

El segundo clúster es un {{< gloss "remote cluster" >}}clúster remoto{{< /gloss >}} que ejecutará los workloads de las aplicaciones del mesh.
Su servidor de API de Kubernetes también proporciona la configuración del mesh que usa el control plane externo (istiod)
para configurar los proxies de los workloads.

### Acceso al servidor de API {#api-server-access}

El servidor de API de Kubernetes del clúster remoto debe ser accesible desde el clúster del control plane
externo. Muchos proveedores de nube hacen que los servidores de API sean accesibles públicamente
mediante balanceadores de carga de red (NLB). Si el servidor de API no es accesible directamente,
tendrás que modificar el procedimiento de instalación para habilitar el acceso. Por ejemplo, el gateway
[east-west](https://en.wikipedia.org/wiki/East-west_traffic) que se usa en una
[configuración multiclúster](#adding-clusters) también podría usarse para habilitar el acceso
al servidor de API.

### Variables de entorno {#environment-variables}

Las siguientes variables de entorno se usarán a lo largo de la guía para simplificar las instrucciones:

Variable | Descripción
-------- | -----------
`CTX_EXTERNAL_CLUSTER` | El nombre del contexto en el [archivo de configuración de Kubernetes](https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/) por defecto que se usa para acceder al clúster del control plane externo.
`CTX_REMOTE_CLUSTER` | El nombre del contexto en el [archivo de configuración de Kubernetes](https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/) por defecto que se usa para acceder al clúster remoto.
`REMOTE_CLUSTER_NAME` | El nombre del clúster remoto.
`EXTERNAL_ISTIOD_ADDR` | El nombre de host del ingress gateway en el clúster del control plane externo. El clúster remoto lo usa para acceder al control plane externo.
`SSL_SECRET_NAME` | El nombre del secreto que contiene los certificados TLS del ingress gateway en el clúster del control plane externo.

Define ahora `CTX_EXTERNAL_CLUSTER`, `CTX_REMOTE_CLUSTER` y `REMOTE_CLUSTER_NAME`. Las demás las definirás más adelante.

{{< text syntax=bash snip_id=none >}}
$ export CTX_EXTERNAL_CLUSTER=<your external cluster context>
$ export CTX_REMOTE_CLUSTER=<your remote cluster context>
$ export REMOTE_CLUSTER_NAME=<your remote cluster name>
{{< /text >}}

## Configuración de los clústeres {#cluster-configuration}

### Pasos del operador del mesh {#mesh-operator-steps}

Un operador del mesh es responsable de instalar y gestionar el control plane externo de Istio en el clúster externo.
Esto incluye configurar un ingress gateway en el clúster externo, que permite al clúster remoto acceder al control plane,
e instalar la configuración del webhook del inyector de sidecars en el clúster remoto para que use el control plane externo.

#### Configurar un gateway en el clúster externo {#set-up-a-gateway-in-the-external-cluster}

1. Crea la configuración de instalación de Istio para el ingress gateway que expondrá los puertos del control plane externo a otros clústeres:

    {{< text bash >}}
    $ cat <<EOF > controlplane-gateway.yaml
    apiVersion: install.istio.io/v1alpha1
    kind: IstioOperator
    metadata:
      namespace: istio-system
    spec:
      components:
        ingressGateways:
          - name: istio-ingressgateway
            enabled: true
            k8s:
              service:
                ports:
                  - port: 15021
                    targetPort: 15021
                    name: status-port
                  - port: 15012
                    targetPort: 15012
                    name: tls-xds
                  - port: 15017
                    targetPort: 15017
                    name: tls-webhook
    EOF
    {{< /text >}}

    Luego, instala el gateway en el namespace `istio-system` del clúster externo:

    {{< text bash >}}
    $ istioctl install -f controlplane-gateway.yaml --context="${CTX_EXTERNAL_CLUSTER}"
    {{< /text >}}

1. Ejecuta el siguiente comando para confirmar que el ingress gateway está en funcionamiento:

    {{< text bash >}}
    $ kubectl get po -n istio-system --context="${CTX_EXTERNAL_CLUSTER}"
    NAME                                   READY   STATUS    RESTARTS   AGE
    istio-ingressgateway-9d4c7f5c7-7qpzz   1/1     Running   0          29s
    istiod-68488cd797-mq8dn                1/1     Running   0          38s
    {{< /text >}}

    Verás que también se crea un deployment de istiod en el namespace `istio-system`. Se usa para configurar el ingress gateway
    y NO es el control plane que usan los clústeres remotos.

    {{< tip >}}
    Este ingress gateway podría configurarse para alojar varios control planes externos, en distintos namespaces del clúster externo,
    aunque en este ejemplo solo desplegarás un único istiod externo en el namespace `external-istiod`.
    {{< /tip >}}

1. Configura tu entorno para exponer el servicio del ingress gateway de Istio mediante un nombre de host público con TLS.

     Define la variable de entorno `EXTERNAL_ISTIOD_ADDR` con el nombre de host y la variable de entorno `SSL_SECRET_NAME` con el secreto que contiene los certificados TLS:

    {{< text syntax=bash snip_id=none >}}
    $ export EXTERNAL_ISTIOD_ADDR=<your external istiod host>
    $ export SSL_SECRET_NAME=<your external istiod secret>
    {{< /text >}}

    Estas instrucciones asumen que expones el gateway del clúster externo mediante un nombre de host con certificados DNS correctamente firmados,
    ya que este es el enfoque recomendado en un entorno de producción.
    Consulta la [tarea de ingress seguro](/es/docs/tasks/traffic-management/ingress/secure-ingress/#configure-a-tls-ingress-gateway-for-a-single-host)
    para obtener más información sobre cómo exponer un gateway seguro.

    Tus variables de entorno deberían verse más o menos así:

    {{< text bash >}}
    $ echo "$EXTERNAL_ISTIOD_ADDR" "$SSL_SECRET_NAME"
    myhost.example.com myhost-example-credential
    {{< /text >}}

    {{< tip >}}
    Si no tienes un nombre de host DNS pero quieres experimentar con un control plane externo en un entorno de prueba,
    puedes acceder al gateway usando la dirección IP externa de su balanceador de carga:

    {{< text bash >}}
    $ export EXTERNAL_ISTIOD_ADDR=$(kubectl -n istio-system --context="${CTX_EXTERNAL_CLUSTER}" get svc istio-ingressgateway -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
    $ export SSL_SECRET_NAME=NONE
    {{< /text >}}

    Hacer esto también requerirá algunos otros cambios en la configuración. Asegúrate de seguir todos los pasos relacionados
    en las instrucciones siguientes.
    {{< /tip >}}

#### Configurar el clúster remoto de configuración {#set-up-the-remote-config-cluster}

1. Usa el perfil `remote` para configurar la instalación de Istio del clúster remoto. Esto instala un webhook de
    inyección que usa el inyector del control plane externo, en lugar de uno desplegado localmente. Como este clúster
    también actuará como clúster de configuración, los CRDs de Istio y los demás recursos que se necesitarán en el clúster remoto
    también se instalan al establecer `global.configCluster` y `pilot.configMap` en `true`:

    {{< text syntax=bash snip_id=get_remote_config_cluster_iop >}}
    $ cat <<EOF > remote-config-cluster.yaml
    apiVersion: install.istio.io/v1alpha1
    kind: IstioOperator
    metadata:
      namespace: external-istiod
    spec:
      profile: remote
      values:
        global:
          istioNamespace: external-istiod
          configCluster: true
        pilot:
          configMap: true
        istiodRemote:
          injectionURL: https://${EXTERNAL_ISTIOD_ADDR}:15017/inject/cluster/${REMOTE_CLUSTER_NAME}/net/network1
        base:
          validationURL: https://${EXTERNAL_ISTIOD_ADDR}:15017/validate
    EOF
    {{< /text >}}

    {{< tip >}}
    Si el nombre de tu clúster contiene caracteres `/` (barra), reemplázalos por `--slash--` en `injectionURL`,
    por ejemplo, `injectionURL: https://1.2.3.4:15017/inject/cluster/`<mark>`cluster--slash--1`</mark>`/net/network1`.
    {{< /tip >}}

1.  Si usas una dirección IP para `EXTERNAL_ISTIOD_ADDR`, en lugar de un nombre de host DNS real,
    modifica la configuración para especificar la dirección de descubrimiento y las rutas, en lugar de URLs:

    {{< warning >}}
    Esto no se recomienda en un entorno de producción.
    {{< /warning >}}

    {{< text bash >}}
    $ sed  -i'.bk' \
      -e "s|injectionURL: https://${EXTERNAL_ISTIOD_ADDR}:15017|injectionPath: |" \
      -e "/istioNamespace:/a\\
          remotePilotAddress: ${EXTERNAL_ISTIOD_ADDR}" \
      -e '/base:/,+1d' \
      remote-config-cluster.yaml; rm remote-config-cluster.yaml.bk
    {{< /text >}}

1.  Instala la configuración en el clúster remoto:

    {{< text bash >}}
    $ kubectl create namespace external-istiod --context="${CTX_REMOTE_CLUSTER}"
    $ istioctl install -f remote-config-cluster.yaml --set values.defaultRevision=default --context="${CTX_REMOTE_CLUSTER}"
    {{< /text >}}

1. Confirma que se haya instalado la configuración del webhook de inyección del clúster remoto:

    {{< text bash >}}
    $ kubectl get mutatingwebhookconfiguration --context="${CTX_REMOTE_CLUSTER}"
    NAME                                         WEBHOOKS   AGE
    istio-revision-tag-default-external-istiod   4          2m2s
    istio-sidecar-injector-external-istiod       4          2m5s
    {{< /text >}}

1. Confirma que se hayan instalado las configuraciones de los webhooks de validación del clúster remoto:

    {{< text bash >}}
    $ kubectl get validatingwebhookconfiguration --context="${CTX_REMOTE_CLUSTER}"
    NAME                              WEBHOOKS   AGE
    istio-validator-external-istiod   1          6m53s
    istiod-default-validator          1          6m53s
    {{< /text >}}

#### Configurar el control plane en el clúster externo {#set-up-the-control-plane-in-the-external-cluster}

1. Crea el namespace `external-istiod`, que se usará para alojar el control plane externo:

    {{< text bash >}}
    $ kubectl create namespace external-istiod --context="${CTX_EXTERNAL_CLUSTER}"
    {{< /text >}}

1. El control plane del clúster externo necesita acceso al clúster remoto para descubrir servicios, endpoints
    y atributos de los pods. Crea un secreto con credenciales para acceder al `kube-apiserver` del clúster remoto e instálalo
    en el clúster externo:

    {{< text bash >}}
    $ istioctl create-remote-secret \
      --context="${CTX_REMOTE_CLUSTER}" \
      --type=config \
      --namespace=external-istiod \
      --service-account=istiod \
      --create-service-account=false | \
      kubectl apply -f - --context="${CTX_EXTERNAL_CLUSTER}"
    {{< /text >}}

    {{< tip >}}
    Si ejecutas en `kind`, tendrás que pasar `--server https://<api-server-node-ip>:6443` al comando `istioctl create-remote-secret`,
    donde `<api-server-node-ip>` es la dirección IP del nodo que ejecuta el servidor de API.
    {{< /tip >}}

1. Crea la configuración de Istio para instalar el control plane en el namespace `external-istiod` del clúster externo.
   Observa que istiod está configurado para usar el configmap `istio` montado localmente y que la variable de entorno `SHARED_MESH_CONFIG`
   está establecida en `istio`. Esto le indica a istiod que combine los valores definidos por el administrador del mesh en el configmap
   del clúster de configuración con los valores del configmap local definidos aquí por el operador del mesh, que tendrán prioridad
   si hay algún conflicto:

    {{< text syntax=bash snip_id=get_external_istiod_iop >}}
    $ cat <<EOF > external-istiod.yaml
    apiVersion: install.istio.io/v1alpha1
    kind: IstioOperator
    metadata:
      namespace: external-istiod
    spec:
      profile: empty
      meshConfig:
        rootNamespace: external-istiod
        defaultConfig:
          discoveryAddress: $EXTERNAL_ISTIOD_ADDR:15012
          proxyMetadata:
            XDS_ROOT_CA: /etc/ssl/certs/ca-certificates.crt
            CA_ROOT_CA: /etc/ssl/certs/ca-certificates.crt
      components:
        pilot:
          enabled: true
          k8s:
            overlays:
            - kind: Deployment
              name: istiod
              patches:
              - path: spec.template.spec.volumes[100]
                value: |-
                  name: config-volume
                  configMap:
                    name: istio
              - path: spec.template.spec.volumes[100]
                value: |-
                  name: inject-volume
                  configMap:
                    name: istio-sidecar-injector
              - path: spec.template.spec.containers[0].volumeMounts[100]
                value: |-
                  name: config-volume
                  mountPath: /etc/istio/config
              - path: spec.template.spec.containers[0].volumeMounts[100]
                value: |-
                  name: inject-volume
                  mountPath: /var/lib/istio/inject
            env:
            - name: INJECTION_WEBHOOK_CONFIG_NAME
              value: ""
            - name: VALIDATION_WEBHOOK_CONFIG_NAME
              value: ""
            - name: EXTERNAL_ISTIOD
              value: "true"
            - name: LOCAL_CLUSTER_SECRET_WATCHER
              value: "true"
            - name: CLUSTER_ID
              value: ${REMOTE_CLUSTER_NAME}
            - name: SHARED_MESH_CONFIG
              value: istio
      values:
        global:
          externalIstiod: true
          caAddress: $EXTERNAL_ISTIOD_ADDR:15012
          istioNamespace: external-istiod
          operatorManageWebhooks: true
          configValidation: false
          meshID: mesh1
          multiCluster:
            clusterName: ${REMOTE_CLUSTER_NAME}
          network: network1
    EOF
    {{< /text >}}

1.  Si usas una dirección IP para `EXTERNAL_ISTIOD_ADDR`, en lugar de un nombre de host DNS real,
    elimina en la configuración los metadatos del proxy y actualiza las variables de entorno de configuración de los webhooks:

    {{< warning >}}
    Esto no se recomienda en un entorno de producción.
    {{< /warning >}}

    {{< text bash >}}
    $ sed  -i'.bk' \
      -e '/proxyMetadata:/,+2d' \
      -e '/INJECTION_WEBHOOK_CONFIG_NAME/{n;s/value: ""/value: istio-sidecar-injector-external-istiod/;}' \
      -e '/VALIDATION_WEBHOOK_CONFIG_NAME/{n;s/value: ""/value: istio-validator-external-istiod/;}' \
      external-istiod.yaml ; rm external-istiod.yaml.bk
    {{< /text >}}

1.  Aplica la configuración de Istio en el clúster externo:

    {{< text bash >}}
    $ istioctl install -f external-istiod.yaml --context="${CTX_EXTERNAL_CLUSTER}"
    {{< /text >}}

1. Confirma que el istiod externo se haya desplegado correctamente:

    {{< text bash >}}
    $ kubectl get po -n external-istiod --context="${CTX_EXTERNAL_CLUSTER}"
    NAME                      READY   STATUS    RESTARTS   AGE
    istiod-779bd6fdcf-bd6rg   1/1     Running   0          70s
    {{< /text >}}

1. Crea la configuración de `Gateway`, `VirtualService` y `DestinationRule` de Istio para enrutar el tráfico desde el ingress
    gateway hacia el control plane externo:

    {{< text syntax=bash snip_id=get_external_istiod_gateway_config >}}
    $ cat <<EOF > external-istiod-gw.yaml
    apiVersion: networking.istio.io/v1
    kind: Gateway
    metadata:
      name: external-istiod-gw
      namespace: external-istiod
    spec:
      selector:
        istio: ingressgateway
      servers:
        - port:
            number: 15012
            protocol: https
            name: https-XDS
          tls:
            mode: SIMPLE
            credentialName: $SSL_SECRET_NAME
          hosts:
          - $EXTERNAL_ISTIOD_ADDR
        - port:
            number: 15017
            protocol: https
            name: https-WEBHOOK
          tls:
            mode: SIMPLE
            credentialName: $SSL_SECRET_NAME
          hosts:
          - $EXTERNAL_ISTIOD_ADDR
    ---
    apiVersion: networking.istio.io/v1
    kind: VirtualService
    metadata:
       name: external-istiod-vs
       namespace: external-istiod
    spec:
        hosts:
        - $EXTERNAL_ISTIOD_ADDR
        gateways:
        - external-istiod-gw
        http:
        - match:
          - port: 15012
          route:
          - destination:
              host: istiod.external-istiod.svc.cluster.local
              port:
                number: 15012
        - match:
          - port: 15017
          route:
          - destination:
              host: istiod.external-istiod.svc.cluster.local
              port:
                number: 443
    ---
    apiVersion: networking.istio.io/v1
    kind: DestinationRule
    metadata:
      name: external-istiod-dr
      namespace: external-istiod
    spec:
      host: istiod.external-istiod.svc.cluster.local
      trafficPolicy:
        portLevelSettings:
        - port:
            number: 15012
          tls:
            mode: SIMPLE
          connectionPool:
            http:
              h2UpgradePolicy: UPGRADE
        - port:
            number: 443
          tls:
            mode: SIMPLE
    EOF
    {{< /text >}}

1.  Si usas una dirección IP para `EXTERNAL_ISTIOD_ADDR`, en lugar de un nombre de host DNS real,
    modifica la configuración.
    Elimina el `DestinationRule`, no termines TLS en el `Gateway` y usa enrutamiento TLS en el `VirtualService`:

    {{< warning >}}
    Esto no se recomienda en un entorno de producción.
    {{< /warning >}}

    {{< text bash >}}
    $ sed  -i'.bk' \
      -e '55,$d' \
      -e 's/mode: SIMPLE/mode: PASSTHROUGH/' -e '/credentialName:/d' -e "s/${EXTERNAL_ISTIOD_ADDR}/\"*\"/" \
      -e 's/http:/tls:/' -e 's/https/tls/' -e '/route:/i\
            sniHosts:\
            - "*"' \
      external-istiod-gw.yaml; rm external-istiod-gw.yaml.bk
    {{< /text >}}

1.  Aplica la configuración en el clúster externo:

    {{< text bash >}}
    $ kubectl apply -f external-istiod-gw.yaml --context="${CTX_EXTERNAL_CLUSTER}"
    {{< /text >}}

### Pasos del administrador del mesh {#mesh-admin-steps}

Ahora que Istio está en funcionamiento, un administrador del mesh solo necesita desplegar y configurar servicios en el mesh,
incluidos los gateways, si es necesario.

{{< tip >}}
Algunos comandos de la CLI `istioctl` no funcionarán por defecto en un clúster remoto,
aunque puedes configurar `istioctl` fácilmente para que sea totalmente funcional.
Consulta el [proyecto Istioctl-proxy del ecosistema de Istio](https://github.com/istio-ecosystem/istioctl-proxy-sample) para más detalles.
{{< /tip >}}

#### Desplegar una aplicación de ejemplo {#deploy-a-sample-application}

1. Crea el namespace `sample` en el clúster remoto y etiquétalo para la inyección:

    {{< text bash >}}
    $ kubectl create --context="${CTX_REMOTE_CLUSTER}" namespace sample
    $ kubectl label --context="${CTX_REMOTE_CLUSTER}" namespace sample istio-injection=enabled
    {{< /text >}}

1. Despliega los ejemplos `helloworld` (`v1`) y `curl`:

    {{< text bash >}}
    $ kubectl apply -f @samples/helloworld/helloworld.yaml@ -l service=helloworld -n sample --context="${CTX_REMOTE_CLUSTER}"
    $ kubectl apply -f @samples/helloworld/helloworld.yaml@ -l version=v1 -n sample --context="${CTX_REMOTE_CLUSTER}"
    $ kubectl apply -f @samples/curl/curl.yaml@ -n sample --context="${CTX_REMOTE_CLUSTER}"
    {{< /text >}}

1. Espera unos segundos a que los pods de `helloworld` y `curl` estén en ejecución con los sidecars inyectados:

    {{< text bash >}}
    $ kubectl get pod -n sample --context="${CTX_REMOTE_CLUSTER}"
    NAME                             READY   STATUS    RESTARTS   AGE
    curl-64d7d56698-wqjnm            2/2     Running   0          9s
    helloworld-v1-776f57d5f6-s7zfc   2/2     Running   0          10s
    {{< /text >}}

1. Envía una solicitud desde el pod `curl` al servicio `helloworld`:

    {{< text bash >}}
    $ kubectl exec --context="${CTX_REMOTE_CLUSTER}" -n sample -c curl \
        "$(kubectl get pod --context="${CTX_REMOTE_CLUSTER}" -n sample -l app=curl -o jsonpath='{.items[0].metadata.name}')" \
        -- curl -sS helloworld.sample:5000/hello
    Hello version: v1, instance: helloworld-v1-776f57d5f6-s7zfc
    {{< /text >}}

#### Habilitar gateways {#enable-gateways}

{{< tip >}}
{{< boilerplate gateway-api-future >}}
Si usas la Gateway API, no necesitarás instalar ningún componente de gateway. Puedes
omitir las siguientes instrucciones y pasar directamente a [configurar y probar un ingress gateway](#configure-and-test-an-ingress-gateway).
{{< /tip >}}

Habilita un ingress gateway en el clúster remoto:

{{< tabset category-name="ingress-gateway-install-type" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

{{< text bash >}}
$ cat <<EOF > istio-ingressgateway.yaml
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
metadata:
  name: ingress-install
spec:
  profile: empty
  components:
    ingressGateways:
    - namespace: external-istiod
      name: istio-ingressgateway
      enabled: true
  values:
    gateways:
      istio-ingressgateway:
        injectionTemplate: gateway
EOF
$ istioctl install -f istio-ingressgateway.yaml --set values.global.istioNamespace=external-istiod --context="${CTX_REMOTE_CLUSTER}"
{{< /text >}}

{{< /tab >}}

{{< tab name="Helm" category-value="helm" >}}

{{< text bash >}}
$ helm install istio-ingressgateway istio/gateway -n external-istiod --kube-context="${CTX_REMOTE_CLUSTER}"
{{< /text >}}

Consulta [Instalar gateways](/es/docs/setup/additional-setup/gateway/) para ver documentación detallada sobre la instalación de gateways.

{{< /tab >}}
{{< /tabset >}}

Opcionalmente, también puedes habilitar otros gateways. Por ejemplo, un egress gateway:

{{< tabset category-name="egress-gateway-install-type" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

{{< text bash >}}
$ cat <<EOF > istio-egressgateway.yaml
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
metadata:
  name: egress-install
spec:
  profile: empty
  components:
    egressGateways:
    - namespace: external-istiod
      name: istio-egressgateway
      enabled: true
  values:
    gateways:
      istio-egressgateway:
        injectionTemplate: gateway
EOF
$ istioctl install -f istio-egressgateway.yaml --set values.global.istioNamespace=external-istiod --context="${CTX_REMOTE_CLUSTER}"
{{< /text >}}

{{< /tab >}}

{{< tab name="Helm" category-value="helm" >}}

{{< text bash >}}
$ helm install istio-egressgateway istio/gateway -n external-istiod --kube-context="${CTX_REMOTE_CLUSTER}" --set service.type=ClusterIP
{{< /text >}}

Consulta [Instalar gateways](/es/docs/setup/additional-setup/gateway/) para ver documentación detallada sobre la instalación de gateways.

{{< /tab >}}
{{< /tabset >}}

#### Configurar y probar un ingress gateway {#configure-and-test-an-ingress-gateway}

{{< tip >}}
{{< boilerplate gateway-api-choose >}}
{{< /tip >}}

1. Asegúrate de que el clúster esté listo para configurar el gateway:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

Confirma que el ingress gateway de Istio esté en ejecución:

{{< text bash >}}
$ kubectl get pod -l app=istio-ingressgateway -n external-istiod --context="${CTX_REMOTE_CLUSTER}"
NAME                                    READY   STATUS    RESTARTS   AGE
istio-ingressgateway-7bcd5c6bbd-kmtl4   1/1     Running   0          8m4s
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

Los CRDs de la Gateway API de Kubernetes no vienen instalados por defecto en la mayoría de los clústeres de Kubernetes, así que asegúrate de que estén
instalados antes de usar la Gateway API:

{{< text syntax=bash snip_id=install_crds >}}
$ kubectl get crd gateways.gateway.networking.k8s.io --context="${CTX_REMOTE_CLUSTER}" &> /dev/null || \
  { kubectl kustomize "github.com/kubernetes-sigs/gateway-api/config/crd?ref={{< k8s_gateway_api_version >}}" | kubectl apply -f - --context="${CTX_REMOTE_CLUSTER}"; }
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

2) Expón la aplicación `helloworld` en un ingress gateway:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text bash >}}
$ kubectl apply -f @samples/helloworld/helloworld-gateway.yaml@ -n sample --context="${CTX_REMOTE_CLUSTER}"
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ kubectl apply -f @samples/helloworld/gateway-api/helloworld-gateway.yaml@ -n sample --context="${CTX_REMOTE_CLUSTER}"
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

3) Define la variable de entorno `GATEWAY_URL`
    (consulta [determinar la IP y los puertos de entrada](/es/docs/tasks/traffic-management/ingress/ingress-control/#determining-the-ingress-ip-and-ports) para más detalles):

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text bash >}}
$ export INGRESS_HOST=$(kubectl -n external-istiod --context="${CTX_REMOTE_CLUSTER}" get service istio-ingressgateway -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
$ export INGRESS_PORT=$(kubectl -n external-istiod --context="${CTX_REMOTE_CLUSTER}" get service istio-ingressgateway -o jsonpath='{.spec.ports[?(@.name=="http2")].port}')
$ export GATEWAY_URL=$INGRESS_HOST:$INGRESS_PORT
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ kubectl -n sample --context="${CTX_REMOTE_CLUSTER}" wait --for=condition=programmed gtw helloworld-gateway
$ export INGRESS_HOST=$(kubectl -n sample --context="${CTX_REMOTE_CLUSTER}" get gtw helloworld-gateway -o jsonpath='{.status.addresses[0].value}')
$ export GATEWAY_URL=$INGRESS_HOST:80
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

4) Confirma que puedes acceder a la aplicación `helloworld` a través del ingress gateway:

    {{< text bash >}}
    $ curl -s "http://${GATEWAY_URL}/hello"
    Hello version: v1, instance: helloworld-v1-776f57d5f6-s7zfc
    {{< /text >}}

## Agregar clústeres al mesh (opcional) {#adding-clusters}

Esta sección te muestra cómo ampliar a multiclúster un mesh existente con control plane externo, agregando otro clúster remoto.
Esto te permite distribuir servicios fácilmente y usar [enrutamiento según la ubicación y failover](/es/docs/tasks/traffic-management/locality-load-balancing/) para ofrecer alta disponibilidad a tu aplicación.

{{< image width="75%"
    link="external-multicluster.svg"
    caption="Control plane externo con varios clústeres remotos"
    >}}

A diferencia del primer clúster remoto, el segundo clúster y los siguientes que se agregan al mismo control plane externo no
proporcionan configuración del mesh, sino que solo son fuentes de configuración de endpoints, igual que los clústeres remotos en una
configuración multiclúster de Istio [primary-remote](/es/docs/setup/install/multicluster/primary-remote_multi-network/).

Para continuar, necesitarás otro clúster de Kubernetes que será el segundo clúster remoto del mesh. Define las siguientes
variables de entorno con el nombre de contexto y el nombre de ese clúster:

{{< text syntax=bash snip_id=none >}}
$ export CTX_SECOND_CLUSTER=<your second remote cluster context>
$ export SECOND_CLUSTER_NAME=<your second remote cluster name>
{{< /text >}}

### Registrar el nuevo clúster {#register-the-new-cluster}

1. Crea la configuración de instalación remota de Istio, que instala el webhook de inyección que usa el
    inyector del control plane externo, en lugar de uno desplegado localmente:

    {{< text syntax=bash snip_id=get_second_remote_cluster_iop >}}
    $ cat <<EOF > second-remote-cluster.yaml
    apiVersion: install.istio.io/v1alpha1
    kind: IstioOperator
    metadata:
      namespace: external-istiod
    spec:
      profile: remote
      values:
        global:
          istioNamespace: external-istiod
        istiodRemote:
          injectionURL: https://${EXTERNAL_ISTIOD_ADDR}:15017/inject/cluster/${SECOND_CLUSTER_NAME}/net/network2
    EOF
    {{< /text >}}

1.  Si usas una dirección IP para `EXTERNAL_ISTIOD_ADDR`, en lugar de un nombre de host DNS real,
    modifica la configuración para especificar la dirección de descubrimiento y la ruta, en lugar de una URL de inyección:

    {{< warning >}}
    Esto no se recomienda en un entorno de producción.
    {{< /warning >}}

    {{< text bash >}}
    $ sed  -i'.bk' \
      -e "s|injectionURL: https://${EXTERNAL_ISTIOD_ADDR}:15017|injectionPath: |" \
      -e "/istioNamespace:/a\\
          remotePilotAddress: ${EXTERNAL_ISTIOD_ADDR}" \
      second-remote-cluster.yaml; rm second-remote-cluster.yaml.bk
    {{< /text >}}

1. Crea y anota el namespace del sistema en el clúster remoto:

    {{< text bash >}}
    $ kubectl create namespace external-istiod --context="${CTX_SECOND_CLUSTER}"
    $ kubectl annotate namespace external-istiod "topology.istio.io/controlPlaneClusters=${REMOTE_CLUSTER_NAME}" --context="${CTX_SECOND_CLUSTER}"
    {{< /text >}}

    La anotación `topology.istio.io/controlPlaneClusters` especifica el ID de clúster del control plane externo que
    debe gestionar este clúster remoto. Observa que es el nombre del primer clúster remoto (de configuración), que se usó
    para establecer el ID de clúster del control plane externo cuando se instaló antes en el clúster externo.

1. Instala la configuración en el clúster remoto:

    {{< text bash >}}
    $ istioctl install -f second-remote-cluster.yaml --context="${CTX_SECOND_CLUSTER}"
    {{< /text >}}

1. Confirma que se haya instalado la configuración del webhook de inyección del clúster remoto:

    {{< text bash >}}
    $ kubectl get mutatingwebhookconfiguration --context="${CTX_SECOND_CLUSTER}"
    NAME                                     WEBHOOKS   AGE
    istio-sidecar-injector-external-istiod   4          4m13s
    {{< /text >}}

1. Crea un secreto con credenciales que permita al control plane acceder a los endpoints del segundo clúster remoto
    e instálalo:

    {{< text bash >}}
    $ istioctl create-remote-secret \
      --context="${CTX_SECOND_CLUSTER}" \
      --name="${SECOND_CLUSTER_NAME}" \
      --type=remote \
      --namespace=external-istiod \
      --create-service-account=false | \
      kubectl apply -f - --context="${CTX_EXTERNAL_CLUSTER}"
    {{< /text >}}

    Ten en cuenta que, a diferencia del primer clúster remoto del mesh, que también actúa como clúster de configuración, esta vez el argumento `--type`
    se establece en `remote`, en lugar de `config`.

### Configurar los east-west gateways {#setup-east-west-gateways}

1. Despliega los east-west gateways en ambos clústeres remotos:

    {{< text bash >}}
    $ @samples/multicluster/gen-eastwest-gateway.sh@ \
        --network network1 > eastwest-gateway-1.yaml
    $ istioctl manifest generate -f eastwest-gateway-1.yaml \
        --set values.global.istioNamespace=external-istiod | \
        kubectl apply --context="${CTX_REMOTE_CLUSTER}" -f -
    {{< /text >}}

    {{< text bash >}}
    $ @samples/multicluster/gen-eastwest-gateway.sh@ \
        --network network2 > eastwest-gateway-2.yaml
    $ istioctl manifest generate -f eastwest-gateway-2.yaml \
        --set values.global.istioNamespace=external-istiod | \
        kubectl apply --context="${CTX_SECOND_CLUSTER}" -f -
    {{< /text >}}

1. Espera a que se asignen direcciones IP externas a los east-west gateways:

    {{< text bash >}}
    $ kubectl --context="${CTX_REMOTE_CLUSTER}" get svc istio-eastwestgateway -n external-istiod
    NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
    istio-eastwestgateway   LoadBalancer   10.0.12.121   34.122.91.98   ...       51s
    {{< /text >}}

    {{< text bash >}}
    $ kubectl --context="${CTX_SECOND_CLUSTER}" get svc istio-eastwestgateway -n external-istiod
    NAME                    TYPE           CLUSTER-IP    EXTERNAL-IP    PORT(S)   AGE
    istio-eastwestgateway   LoadBalancer   10.0.12.121   34.122.91.99   ...       51s
    {{< /text >}}

1. Expón los servicios a través de los east-west gateways:

    {{< text bash >}}
    $ kubectl --context="${CTX_REMOTE_CLUSTER}" apply -n external-istiod -f \
        @samples/multicluster/expose-services.yaml@
    {{< /text >}}

### Validar la instalación {#validate-the-installation}

1. Crea el namespace `sample` en el clúster remoto y etiquétalo para la inyección:

    {{< text bash >}}
    $ kubectl create --context="${CTX_SECOND_CLUSTER}" namespace sample
    $ kubectl label --context="${CTX_SECOND_CLUSTER}" namespace sample istio-injection=enabled
    {{< /text >}}

1. Despliega los ejemplos `helloworld` (`v2`) y `curl`:

    {{< text bash >}}
    $ kubectl apply -f @samples/helloworld/helloworld.yaml@ -l service=helloworld -n sample --context="${CTX_SECOND_CLUSTER}"
    $ kubectl apply -f @samples/helloworld/helloworld.yaml@ -l version=v2 -n sample --context="${CTX_SECOND_CLUSTER}"
    $ kubectl apply -f @samples/curl/curl.yaml@ -n sample --context="${CTX_SECOND_CLUSTER}"
    {{< /text >}}

1. Espera unos segundos a que los pods de `helloworld` y `curl` estén en ejecución con los sidecars inyectados:

    {{< text bash >}}
    $ kubectl get pod -n sample --context="${CTX_SECOND_CLUSTER}"
    NAME                            READY   STATUS    RESTARTS   AGE
    curl-557747455f-wtdbr           2/2     Running   0          9s
    helloworld-v2-54df5f84b-9hxgw   2/2     Running   0          10s
    {{< /text >}}

1. Envía una solicitud desde el pod `curl` al servicio `helloworld`:

    {{< text bash >}}
    $ kubectl exec --context="${CTX_SECOND_CLUSTER}" -n sample -c curl \
        "$(kubectl get pod --context="${CTX_SECOND_CLUSTER}" -n sample -l app=curl -o jsonpath='{.items[0].metadata.name}')" \
        -- curl -sS helloworld.sample:5000/hello
    Hello version: v2, instance: helloworld-v2-54df5f84b-9hxgw
    {{< /text >}}

1. Confirma que, al acceder varias veces a la aplicación `helloworld` a través del ingress gateway, ahora se llama tanto a la versión `v1`
   como a la `v2`:

    {{< text bash >}}
    $ for i in {1..10}; do curl -s "http://${GATEWAY_URL}/hello"; done
    Hello version: v1, instance: helloworld-v1-776f57d5f6-s7zfc
    Hello version: v2, instance: helloworld-v2-54df5f84b-9hxgw
    Hello version: v1, instance: helloworld-v1-776f57d5f6-s7zfc
    Hello version: v2, instance: helloworld-v2-54df5f84b-9hxgw
    ...
    {{< /text >}}

## Limpieza {#cleanup}

Limpia el clúster del control plane externo:

{{< text bash >}}
$ kubectl delete -f external-istiod-gw.yaml --context="${CTX_EXTERNAL_CLUSTER}"
$ istioctl uninstall -y --purge -f external-istiod.yaml --context="${CTX_EXTERNAL_CLUSTER}"
$ kubectl delete ns istio-system external-istiod --context="${CTX_EXTERNAL_CLUSTER}"
$ rm controlplane-gateway.yaml external-istiod.yaml external-istiod-gw.yaml
{{< /text >}}

Limpia el clúster remoto de configuración:

{{< text bash >}}
$ kubectl delete ns sample --context="${CTX_REMOTE_CLUSTER}"
$ istioctl uninstall -y --purge -f remote-config-cluster.yaml --set values.defaultRevision=default --context="${CTX_REMOTE_CLUSTER}"
$ kubectl delete ns external-istiod --context="${CTX_REMOTE_CLUSTER}"
$ rm remote-config-cluster.yaml istio-ingressgateway.yaml
$ rm istio-egressgateway.yaml eastwest-gateway-1.yaml || true
{{< /text >}}

Limpia el segundo clúster remoto opcional, si lo instalaste:

{{< text bash >}}
$ kubectl delete ns sample --context="${CTX_SECOND_CLUSTER}"
$ istioctl uninstall -y --purge -f second-remote-cluster.yaml --context="${CTX_SECOND_CLUSTER}"
$ kubectl delete ns external-istiod --context="${CTX_SECOND_CLUSTER}"
$ rm second-remote-cluster.yaml eastwest-gateway-2.yaml
{{< /text >}}
