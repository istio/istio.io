---
title: Huawei Cloud
description: Instrucciones para configurar un clúster de Kubernetes de Huawei Cloud para Istio.
weight: 23
skip_seealso: true
aliases:
    - /docs/setup/kubernetes/prepare/platform-setup/huaweicloud/
    - /docs/setup/kubernetes/platform-setup/huaweicloud/
keywords: [platform-setup,huawei,huaweicloud,cce]
owner: istio/wg-environments-maintainers
test: no
---

Sigue estas instrucciones para preparar un clúster para Istio usando
[Huawei Cloud Container Engine](https://www.huaweicloud.com/intl/product/cce.html).
Puedes desplegar un clúster de Kubernetes en Huawei Cloud de forma rápida y sencilla desde la
`Cloud Container Engine Console`, que es totalmente compatible con Istio.

{{< tip >}}
Huawei ofrece un complemento de {{< gloss >}}control plane gestionado{{< /gloss >}} para Huawei Cloud Container Engine,
que puedes usar en lugar de instalar Istio manualmente.
Consulta [Huawei Application Service Mesh](https://support.huaweicloud.com/asm/index.html)
para ver detalles e instrucciones.
{{< /tip >}}

Siguiendo las [instrucciones de Huawei Cloud](https://support.huaweicloud.com/en-us/qs-cce/cce_qs_0008.html) para preparar un clúster antes de instalar Istio manualmente, procede de la siguiente manera:

1.  Inicia sesión en la consola de CCE. Elige **Dashboard** > **Buy Cluster** para abrir la página **Buy Hybrid Cluster**. Otra forma de abrir esa página es elegir **Resource Management** > **Clusters** en el panel de navegación y hacer clic en **Buy** junto a **Hybrid Cluster**.

1.  En la página **Configure Cluster**, configura los parámetros del clúster.
    En este ejemplo, la mayoría de los parámetros conservan sus valores por defecto. Una vez completada la configuración del clúster, haz clic en Next: **Create Node** para ir a la página de creación de nodos.

    {{< tip >}}
    Las versiones de Istio tienen algunos requisitos respecto a la versión de Kubernetes;
    selecciona la versión de acuerdo con la [política de soporte](/es/docs/releases/supported-releases#support-status-of-istio-releases) de Istio.
    {{< /tip >}}

    La siguiente imagen muestra la interfaz gráfica donde creas y configuras el clúster:

    {{< image link="./create-cluster.png" caption="Configurar el clúster" >}}

1.  En la página de creación de nodos, configura los siguientes parámetros

    {{< tip >}}
    Istio agrega cierto consumo adicional de recursos;
    según nuestra experiencia, reserva al menos 4 vCPU y 8 GB de memoria para empezar a experimentar.
    {{< /tip >}}

    La siguiente imagen muestra la interfaz gráfica donde creas y configuras el nodo:

    {{< image link="./create-node.png" caption="Configurar el nodo" >}}

1.  [Configura kubectl](https://support.huaweicloud.com/intl/en-us/cce_faq/cce_faq_00041.html)

1.  Ahora puedes instalar Istio en el clúster de CCE siguiendo la [guía de instalación](/es/docs/setup/install).

1.  Configura [ELB](https://support.huaweicloud.com/intl/productdesc-elb/en-us_topic_0015479966.html) para exponer el ingress gateway de Istio si es necesario.

    - [Crea un Elastic Load Balancer](https://console.huaweicloud.com/vpc/?region=ap-southeast-1#/elbs/createEnhanceElb)

    - Vincula la instancia de ELB al servicio `istio-ingressgateway`

      Configura el ID de la instancia de ELB y `loadBalancerIP` en `istio-ingressgateway`.

{{< text bash >}}
$ kubectl apply -f - <<EOF
apiVersion: v1
kind: Service
metadata:
  annotations:
    kubernetes.io/elb.class: union
    kubernetes.io/elb.id: 4ee43d2b-cec5-4100-89eb-2f77837daa63 # ELB ID
    kubernetes.io/elb.lb-algorithm: ROUND_ROBIN
  labels:
    app: istio-ingressgateway
    install.operator.istio.io/owning-resource: unknown
    install.operator.istio.io/owning-resource-namespace: istio-system
    istio: ingressgateway
    istio.io/rev: default
    operator.istio.io/component: IngressGateways
    operator.istio.io/managed: Reconcile
    operator.istio.io/version: 1.9.0
    release: istio
  name: istio-ingressgateway
  namespace: istio-system
spec:
  clusterIP: 10.247.7.192
  externalTrafficPolicy: Cluster
  loadBalancerIP: 119.8.36.132     ## ELB EIP
  ports:
  - name: status-port
    nodePort: 32484
    port: 15021
    protocol: TCP
    targetPort: 15021
  - name: http2
    nodePort: 30294
    port: 80
    protocol: TCP
    targetPort: 8080
  - name: https
    nodePort: 31301
    port: 443
    protocol: TCP
    targetPort: 8443
  - name: tcp
    nodePort: 30229
    port: 31400
    protocol: TCP
    targetPort: 31400
  - name: tls
    nodePort: 32028
    port: 15443
    protocol: TCP
    targetPort: 15443
  selector:
    app: istio-ingressgateway
    istio: ingressgateway
  sessionAffinity: None
  type: LoadBalancer
EOF
{{< /text >}}

Empieza a experimentar con Istio probando las distintas [tareas](/es/docs/tasks).
