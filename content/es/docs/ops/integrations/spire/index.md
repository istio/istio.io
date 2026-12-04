---
title: SPIRE
description: Cómo configurar Istio para integrarlo con SPIRE y obtener identidades criptográficas a través de la API SDS de Envoy.
weight: 31
keywords: [kubernetes,spiffe,spire]
aliases:
owner: istio/wg-networking-maintainers
test: yes
---

[SPIRE](https://spiffe.io/docs/latest/spire-about/spire-concepts/) es una implementación lista para producción de la especificación SPIFFE que realiza la atestación de nodos y workloads para emitir de forma segura
identidades criptográficas a los workloads que se ejecutan en entornos heterogéneos. SPIRE se puede configurar como fuente de identidades criptográficas para los workloads de Istio mediante una integración con la
[API SDS de Envoy](https://www.envoyproxy.io/docs/envoy/latest/configuration/security/secret). Istio puede detectar la existencia de un socket de dominio UNIX que implementa la API SDS de Envoy en una ruta de socket
definida, lo que permite que Envoy se comunique con él y obtenga identidades directamente de él.

Esta integración con SPIRE ofrece opciones de atestación flexibles que no están disponibles con la gestión de identidades por defecto de Istio, a la vez que aprovecha la potente gestión de servicios de Istio.
Por ejemplo, la arquitectura de plugins de SPIRE permite diversas opciones de atestación de workloads más allá de la atestación por namespace y cuenta de servicio de Kubernetes que ofrece Istio.
La atestación de nodos de SPIRE extiende la atestación al hardware físico o virtual en el que se ejecutan los workloads.

Para ver una demostración rápida de cómo funciona esta integración de SPIRE con Istio, consulta [Integrar SPIRE como CA a través de la API SDS de Envoy]({{< github_tree >}}/samples/security/spire).

## Instalar SPIRE {#install-spire}

Te recomendamos seguir las instrucciones de instalación y las mejores prácticas de SPIRE para instalar SPIRE y para desplegarlo en entornos de producción.

Para los ejemplos de esta guía, se usarán los [charts de Helm de SPIRE](https://artifacthub.io/packages/helm/spiffe/spire) con los valores por defecto de upstream, para centrarnos solo en la configuración necesaria para integrar SPIRE e Istio.

{{< text syntax=bash snip_id=install_spire_crds >}}
$ helm upgrade --install -n spire-server spire-crds spire-crds --repo https://spiffe.github.io/helm-charts-hardened/ --create-namespace
{{< /text >}}

{{< text syntax=bash snip_id=install_spire_istio_overrides >}}
$ helm upgrade --install -n spire-server spire spire --repo https://spiffe.github.io/helm-charts-hardened/ --wait --set global.spire.trustDomain="example.org"
{{< /text >}}

{{< tip >}}
Consulta la documentación del [chart de Helm de SPIRE](https://artifacthub.io/packages/helm/spiffe/spire) para ver otros valores que puedes configurar en tu instalación.

Es importante que SPIRE e Istio se configuren exactamente con el mismo trust domain, para evitar errores de autenticación y autorización, y que el [driver CSI de SPIFFE](https://github.com/spiffe/spiffe-csi) esté habilitado e instalado.
{{< /tip >}}

Por defecto, lo anterior también instalará:

- El [driver CSI de SPIFFE](https://github.com/spiffe/spiffe-csi), que se usa para montar en los proxies un socket SDS compatible con Envoy. Tanto Istio como SPIRE recomiendan encarecidamente usar el driver CSI de SPIFFE para montar los sockets SDS, ya que los `hostMounts` suponen un mayor riesgo de seguridad e introducen obstáculos operativos. Esta guía asume el uso del driver CSI de SPIFFE.

- El [SPIRE Controller Manager](https://github.com/spiffe/spire-controller-manager), que facilita la creación de registros SPIFFE para los workloads.

## Registrar workloads {#register-workloads}

Por diseño, SPIRE solo otorga identidades a los workloads que se han registrado en el servidor de SPIRE; esto incluye tanto los workloads de usuario como los componentes de Istio. Los sidecars y gateways de Istio, una vez configurados para la integración con SPIRE, no pueden obtener identidades y, por lo tanto, no pueden alcanzar el estado READY, a menos que exista un registro de SPIRE coincidente creado previamente para ellos.

Consulta la [documentación de SPIRE sobre el registro de workloads](https://spiffe.io/docs/latest/deploying/registering/) para obtener más información sobre cómo usar varios selectores para reforzar los criterios de atestación, y sobre los selectores disponibles.

Esta sección describe las opciones disponibles para registrar workloads de Istio en un SPIRE Server y proporciona algunos ejemplos de registros de workloads.

{{< warning >}}
Actualmente, Istio requiere un formato de SPIFFE ID específico para los workloads. Todos los registros deben seguir el patrón de SPIFFE ID de Istio: `spiffe://<trust.domain>/ns/<namespace>/sa/<service-account>`
{{< /warning >}}

### Opción 1: Registro automático con el SPIRE Controller Manager {#option-1-auto-registration-using-the-spire-controller-manager}

Se registrarán automáticamente nuevas entradas para cada pod nuevo que coincida con el selector definido en un recurso personalizado [ClusterSPIFFEID](https://github.com/spiffe/spire-controller-manager/blob/main/docs/clusterspiffeid-crd.md).

Tanto los sidecars de Istio como los gateways de Istio deben registrarse en SPIRE para poder solicitar identidades.

#### `ClusterSPIFFEID` del gateway de Istio {#istio-gateway-clusterspiffeid}

Lo siguiente creará un `ClusterSPIFFEID` que registrará automáticamente en SPIRE cualquier pod del ingress gateway de Istio si se programa en el namespace `istio-system` y tiene una cuenta de servicio llamada `istio-ingressgateway-service-account`. Estos selectores se usan como un ejemplo sencillo; consulta la [documentación del SPIRE Controller Manager](https://github.com/spiffe/spire-controller-manager/blob/main/docs/clusterspiffeid-crd.md) para obtener más detalles.

{{< text syntax=bash snip_id=spire_csid_istio_gateway >}}
$ kubectl apply -f - <<EOF
apiVersion: spire.spiffe.io/v1alpha1
kind: ClusterSPIFFEID
metadata:
  name: istio-ingressgateway-reg
spec:
  spiffeIDTemplate: "spiffe://{{ .TrustDomain }}/ns/{{ .PodMeta.Namespace }}/sa/{{ .PodSpec.ServiceAccountName }}"
  workloadSelectorTemplates:
    - "k8s:ns:istio-system"
    - "k8s:sa:istio-ingressgateway-service-account"
EOF
{{< /text >}}

#### `ClusterSPIFFEID` del sidecar de Istio {#istio-sidecar-clusterspiffeid}

Lo siguiente creará un `ClusterSPIFFEID` que registrará automáticamente en SPIRE cualquier pod con la etiqueta `spiffe.io/spire-managed-identity: true` que se despliegue en el namespace `default`. Estos selectores se usan como un ejemplo sencillo; consulta la [documentación del SPIRE Controller Manager](https://github.com/spiffe/spire-controller-manager/blob/main/docs/clusterspiffeid-crd.md) para obtener más detalles.

{{< text syntax=bash snip_id=spire_csid_istio_sidecar >}}
$ kubectl apply -f - <<EOF
apiVersion: spire.spiffe.io/v1alpha1
kind: ClusterSPIFFEID
metadata:
  name: istio-sidecar-reg
spec:
  spiffeIDTemplate: "spiffe://{{ .TrustDomain }}/ns/{{ .PodMeta.Namespace }}/sa/{{ .PodSpec.ServiceAccountName }}"
  podSelector:
    matchLabels:
      spiffe.io/spire-managed-identity: "true"
  workloadSelectorTemplates:
    - "k8s:ns:default"
EOF
{{< /text >}}

### Opción 2: Registro manual {#option-2-manual-registration}

Si prefieres crear tus registros de SPIRE manualmente, en lugar de usar el SPIRE Controller Manager mencionado en [la opción recomendada](#option-1-auto-registration-using-the-spire-controller-manager), consulta la [documentación de SPIRE sobre el registro manual](https://spiffe.io/docs/latest/deploying/registering/).

A continuación se muestran los registros manuales equivalentes a los registros automáticos de la [Opción 1](#option-1-auto-registration-using-the-spire-controller-manager). Los siguientes pasos asumen que [ya seguiste la documentación de SPIRE para registrar manualmente tu agente de SPIRE y la atestación de nodos](https://spiffe.io/docs/latest/deploying/registering/#1-defining-the-spiffe-id-of-the-agent) y que tu agente de SPIRE se registró con la identidad SPIFFE `spiffe://example.org/ns/spire/sa/spire-agent`.

1. Obtén el pod `spire-server`:

    {{< text syntax=bash snip_id=set_spire_server_pod_name_var >}}
    $ SPIRE_SERVER_POD=$(kubectl get pod -l statefulset.kubernetes.io/pod-name=spire-server-0 -n spire-server -o jsonpath="{.items[0].metadata.name}")
    {{< /text >}}

1. Registra una entrada para el pod del ingress gateway de Istio:

    {{< text bash >}}
    $ kubectl exec -n spire "$SPIRE_SERVER_POD" -- \
    /opt/spire/bin/spire-server entry create \
        -spiffeID spiffe://example.org/ns/istio-system/sa/istio-ingressgateway-service-account \
        -parentID spiffe://example.org/ns/spire/sa/spire-agent \
        -selector k8s:sa:istio-ingressgateway-service-account \
        -selector k8s:ns:istio-system \
        -socketPath /run/spire/sockets/server.sock

    Entry ID         : 6f2fe370-5261-4361-ac36-10aae8d91ff7
    SPIFFE ID        : spiffe://example.org/ns/istio-system/sa/istio-ingressgateway-service-account
    Parent ID        : spiffe://example.org/ns/spire/sa/spire-agent
    Revision         : 0
    TTL              : default
    Selector         : k8s:ns:istio-system
    Selector         : k8s:sa:istio-ingressgateway-service-account
    {{< /text >}}

1. Registra una entrada para los workloads inyectados con un sidecar de Istio:

    {{< text bash >}}
    $ kubectl exec -n spire "$SPIRE_SERVER_POD" -- \
    /opt/spire/bin/spire-server entry create \
        -spiffeID spiffe://example.org/ns/default/sa/curl \
        -parentID spiffe://example.org/ns/spire/sa/spire-agent \
        -selector k8s:ns:default \
        -selector k8s:pod-label:spiffe.io/spire-managed-identity:true \
        -socketPath /run/spire/sockets/server.sock
    {{< /text >}}

## Instalar Istio {#install-istio}

1. [Descarga la versión de Istio](/es/docs/setup/additional-setup/download-istio-release/).

1. Crea la configuración de Istio con parches personalizados para el Ingress Gateway y `istio-proxy`. El componente Ingress Gateway incluye la etiqueta `spiffe.io/spire-managed-identity: "true"`.

    {{< text syntax=bash snip_id=define_istio_operator_for_auto_registration >}}
    $ cat <<EOF > ./istio.yaml
    apiVersion: install.istio.io/v1alpha1
    kind: IstioOperator
    metadata:
      namespace: istio-system
    spec:
      profile: default
      meshConfig:
        trustDomain: example.org
      values:
        # This is used to customize the sidecar template.
        # It adds both the label to indicate that SPIRE should manage the
        # identity of this pod, as well as the CSI driver mounts.
        # With native sidecars (default on Kubernetes 1.33+), istio-proxy is
        # injected as an initContainer, so patch it there.
        sidecarInjectorWebhook:
          templates:
            spire: |
              labels:
                spiffe.io/spire-managed-identity: "true"
              spec:
                initContainers:
                - name: istio-proxy
                  volumeMounts:
                  - name: workload-socket
                    mountPath: /run/secrets/workload-spiffe-uds
                    readOnly: true
                volumes:
                  - name: workload-socket
                    csi:
                      driver: "csi.spiffe.io"
                      readOnly: true
      components:
        ingressGateways:
          - name: istio-ingressgateway
            enabled: true
            label:
              istio: ingressgateway
            k8s:
              overlays:
                # This is used to customize the ingress gateway template.
                # It adds the CSI driver mounts, as well as an init container
                # to stall gateway startup until the CSI driver mounts the socket.
                - apiVersion: apps/v1
                  kind: Deployment
                  name: istio-ingressgateway
                  patches:
                    - path: spec.template.spec.volumes.[name:workload-socket]
                      value:
                        name: workload-socket
                        csi:
                          driver: "csi.spiffe.io"
                          readOnly: true
                    - path: spec.template.spec.containers.[name:istio-proxy].volumeMounts.[name:workload-socket]
                      value:
                        name: workload-socket
                        mountPath: "/run/secrets/workload-spiffe-uds"
                        readOnly: true
    EOF
    {{< /text >}}

    {{< warning >}}
    La plantilla de sidecar anterior aplica un parche a `initContainers` porque los [sidecars nativos](/blog/2023/native-sidecars/) (el comportamiento por defecto en Kubernetes 1.33+) inyectan `istio-proxy` como un initContainer. Si deshabilitaste explícitamente la compatibilidad con sidecars nativos en el control plane de Istio, vuelve a cambiar `initContainers` por `containers` en la plantilla `spire`.
    **NOTA:** La plantilla de SPIRE para gateways debe seguir usando `containers` normales, independientemente del modo de sidecar nativo.
    {{< /warning >}}

1. Aplica la configuración:

    {{< text syntax=bash snip_id=apply_istio_operator_configuration >}}
    $ istioctl install --skip-confirmation -f ./istio.yaml
    {{< /text >}}

1. Comprueba el estado del pod del Ingress Gateway:

    {{< text syntax=bash snip_id=none >}}
    $ kubectl get pods -n istio-system
    NAME                                    READY   STATUS    RESTARTS   AGE
    istio-ingressgateway-5b45864fd4-lgrxs   1/1     Running   0          17s
    istiod-989f54d9c-sg7sn                  1/1     Running   0          23s
    {{< /text >}}

    El pod del Ingress Gateway está `Ready` porque la entrada de registro correspondiente se crea automáticamente para él en el SPIRE Server. Envoy puede obtener identidades criptográficas de SPIRE.

    Esta configuración también agrega al gateway un `initContainer` que esperará a que SPIRE cree el socket de dominio UNIX antes de iniciar `istio-proxy`. Si el agente de SPIRE no está listo, o no se ha configurado correctamente con la misma ruta de socket, el `initContainer` del Ingress Gateway esperará indefinidamente.

1. Despliega un workload de ejemplo:

    {{< text syntax=bash snip_id=apply_curl >}}
    $ istioctl kube-inject --filename @samples/security/spire/curl-spire.yaml@ | kubectl apply -f -
    {{< /text >}}

    Además de necesitar la etiqueta `spiffe.io/spire-managed-identity`, el workload necesitará el volumen del driver CSI de SPIFFE para acceder al socket del SPIRE Agent. Para ello,
    puedes aprovechar la plantilla de anotación de pod `spire` de la sección [Instalar Istio](#install-istio) o agregar el volumen CSI a
    la especificación del despliegue de tu workload. Ambas alternativas se destacan en el siguiente fragmento de ejemplo:

    {{< text syntax=yaml snip_id=none >}}
    apiVersion: apps/v1
    kind: Deployment
    metadata:
      name: curl
    spec:
      replicas: 1
      selector:
          matchLabels:
            app: curl
      template:
          metadata:
            labels:
              app: curl
            # Injects custom sidecar template
            annotations:
                inject.istio.io/templates: "sidecar,spire"
          spec:
            terminationGracePeriodSeconds: 0
            serviceAccountName: curl
            containers:
            - name: curl
              image: curlimages/curl
              command: ["/bin/sleep", "3650d"]
              imagePullPolicy: IfNotPresent
              volumeMounts:
                - name: tmp
                  mountPath: /tmp
              securityContext:
                runAsUser: 1000
            volumes:
              - name: tmp
                emptyDir: {}
              # CSI volume
              - name: workload-socket
                csi:
                  driver: "csi.spiffe.io"
                  readOnly: true
    {{< /text >}}

La configuración de Istio comparte el `spiffe-csi-driver` con el Ingress Gateway y con los sidecars que se inyectarán en los pods de los workloads, lo que les da acceso al socket de dominio UNIX del SPIRE Agent.

Consulta [Verificar que se crearon identidades para los workloads](#verifying-that-identities-were-created-for-workloads)
para comprobar las identidades emitidas.

## Verificar que se crearon identidades para los workloads {#verifying-that-identities-were-created-for-workloads}

Usa el siguiente comando para confirmar que se crearon identidades para los workloads:

{{< text syntax=bash snip_id=none >}}
$ kubectl exec -t "$SPIRE_SERVER_POD" -n spire-server -c spire-server -- ./bin/spire-server entry show
Found 2 entries
Entry ID         : c8dfccdc-9762-4762-80d3-5434e5388ae7
SPIFFE ID        : spiffe://example.org/ns/istio-system/sa/istio-ingressgateway-service-account
Parent ID        : spiffe://example.org/spire/agent/k8s_psat/demo-cluster/bea19580-ae04-4679-a22e-472e18ca4687
Revision         : 0
X509-SVID TTL    : default
JWT-SVID TTL     : default
Selector         : k8s:pod-uid:88b71387-4641-4d9c-9a89-989c88f7509d

Entry ID         : af7b53dc-4cc9-40d3-aaeb-08abbddd8e54
SPIFFE ID        : spiffe://example.org/ns/default/sa/curl
Parent ID        : spiffe://example.org/spire/agent/k8s_psat/demo-cluster/bea19580-ae04-4679-a22e-472e18ca4687
Revision         : 0
X509-SVID TTL    : default
JWT-SVID TTL     : default
Selector         : k8s:pod-uid:ee490447-e502-46bd-8532-5a746b0871d6
{{< /text >}}

Comprueba el estado del pod del Ingress gateway:

{{< text syntax=bash snip_id=none >}}
$ kubectl get pods -n istio-system
NAME                                    READY   STATUS    RESTARTS   AGE
istio-ingressgateway-5b45864fd4-lgrxs   1/1     Running   0          60s
istiod-989f54d9c-sg7sn                  1/1     Running   0          45s
{{< /text >}}

Después de registrar una entrada para el pod del Ingress gateway, Envoy recibe la identidad emitida por SPIRE y la usa para todas las comunicaciones TLS y mTLS.

### Comprobar que SPIRE emitió la identidad del workload {#check-that-the-workload-identity-was-issued-by-spire}

1. Obtén la información del pod:

    {{< text syntax=bash snip_id=set_curl_pod_var >}}
    $ CURL_POD=$(kubectl get pod -l app=curl -o jsonpath="{.items[0].metadata.name}")
    {{< /text >}}

1. Recupera el documento de identidad SVID de curl con el comando istioctl proxy-config secret:

    {{< text syntax=bash snip_id=get_curl_svid >}}
    $ istioctl proxy-config secret "$CURL_POD" -o json | jq -r \
    '.dynamicActiveSecrets[0].secret.tlsCertificate.certificateChain.inlineBytes' | base64 --decode > chain.pem
    {{< /text >}}

1. Inspecciona el certificado y verifica que SPIRE fue el emisor:

    {{< text syntax=bash snip_id=get_svid_subject >}}
    $ openssl x509 -in chain.pem -text | grep SPIRE
        Subject: C = US, O = SPIRE, CN = curl-5f4d47c948-njvpk
    {{< /text >}}

## Federación SPIFFE {#spiffe-federation}

Los SPIRE Server pueden autenticar identidades SPIFFE que provienen de distintos trust domains. Esto se conoce como federación SPIFFE.

El SPIRE Agent se puede configurar para enviar bundles federados a Envoy a través de la API SDS de Envoy, lo que permite que Envoy use el [contexto de validación](https://spiffe.io/docs/latest/microservices/envoy/#validation-context)
para verificar los certificados de los peers y confiar en un workload de otro trust domain.
Para que Istio pueda federar identidades SPIFFE mediante la integración con SPIRE, consulta la [configuración SDS del SPIRE Agent](https://github.com/spiffe/spire/blob/main/doc/spire_agent.md#sds-configuration) y establece los siguientes
valores de configuración SDS en el archivo de configuración de tu SPIRE Agent.

| Configuración              | Descripción                                                                                      | Nombre del recurso |
|----------------------------|--------------------------------------------------------------------------------------------------|---------------|
| `default_svid_name`        | El nombre del recurso de certificado TLS que se usa para el `X509-SVID` por defecto con Envoy SDS | default       |
| `default_bundle_name`      | El nombre del recurso de contexto de validación que se usa para el bundle X.509 por defecto con Envoy SDS | null          |
| `default_all_bundles_name` | El nombre del recurso de contexto de validación que se usa para todos los bundles (incluidos los federados) con Envoy SDS | ROOTCA        |

Esto permitirá que Envoy obtenga los bundles federados directamente de SPIRE.

### Crear entradas de registro federadas {#create-federated-registration-entries}

- Si usas el SPIRE Controller Manager, crea entradas federadas para los workloads estableciendo el campo `federatesWith` del [CR ClusterSPIFFEID](https://github.com/spiffe/spire-controller-manager/blob/main/docs/clusterspiffeid-crd.md) con los trust domains con los que quieres que el pod se federe:

    {{< text syntax=yaml snip_id=none >}}
    apiVersion: spire.spiffe.io/v1alpha1
    kind: ClusterSPIFFEID
    metadata:
      name: federation
    spec:
      spiffeIDTemplate: "spiffe://{{ .TrustDomain }}/ns/{{ .PodMeta.Namespace }}/sa/{{ .PodSpec.ServiceAccountName }}"
      podSelector:
        matchLabels:
          spiffe.io/spire-managed-identity: "true"
      federatesWith: ["example.io", "example.ai"]
    {{< /text >}}

- Para el registro manual, consulta [Crear entradas de registro para la federación](https://spiffe.io/docs/latest/architecture/federation/readme/#create-registration-entries-for-federation).

## Limpiar SPIRE {#cleanup-spire}

Elimina SPIRE desinstalando sus charts de Helm:

{{< text syntax=bash snip_id=uninstall_spire >}}
$ helm delete -n spire-server spire
{{< /text >}}

{{< text syntax=bash snip_id=uninstall_spire_crds >}}
$ helm delete -n spire-server spire-crds
{{< /text >}}
