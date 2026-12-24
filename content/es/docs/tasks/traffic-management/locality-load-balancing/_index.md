---
title: Balanceo de carga por localidad
description: Esta serie de tareas muestra cómo configurar el balanceo de carga por localidad en Istio.
weight: 65
keywords: [locality,load balancing,priority,prioritized,kubernetes,multicluster]
list_below: true
simple_list: true
content_above: true
aliases:
  - /help/ops/traffic-management/locality-load-balancing
  - /help/ops/locality-load-balancing
  - /help/tasks/traffic-management/locality-load-balancing
  - /docs/ops/traffic-management/locality-load-balancing
  - /docs/ops/configuration/traffic-management/locality-load-balancing
owner: istio/wg-networking-maintainers
test: n/a
---
Una *localidad* define la ubicación geográfica de una
{{< gloss "workload instance" >}}instancia de workload{{</ gloss >}} dentro de tu mesh. La siguiente
tripleta define una localidad:

- **Región**: representa un área geográfica amplia, como *us-east*. Una región
  normalmente contiene varias *zonas* de disponibilidad. En Kubernetes, la etiqueta
  [`topology.kubernetes.io/region`](https://kubernetes.io/docs/reference/kubernetes-api/labels-annotations-taints/#topologykubernetesioregion)
  determina la región de un nodo.

- **Zona**: un conjunto de recursos de cómputo dentro de una región. Al ejecutar servicios en
  varias zonas dentro de una región, el failover puede ocurrir entre zonas de la
  región mientras se mantiene la localidad de los datos respecto al usuario final. En Kubernetes, la
  etiqueta [`topology.kubernetes.io/zone`](https://kubernetes.io/docs/reference/kubernetes-api/labels-annotations-taints/#topologykubernetesiozone)
  determina la zona de un nodo.

- **Subzona**: permite a los administradores subdividir aún más las zonas para lograr un
  control más detallado, como "mismo rack". El concepto de subzona no existe
  en Kubernetes. Por eso, Istio introdujo la etiqueta de nodo personalizada
  [`topology.istio.io/subzone`](/es/docs/reference/config/labels/#:~:text=topology.istio.io/subzone)
  para definir una subzona.

{{< tip >}}
Si usas un servicio de Kubernetes gestionado, tu proveedor de nube debería
configurar las etiquetas de región y zona por ti. Si ejecutas tu propio
clúster de Kubernetes, tendrás que agregar estas etiquetas a tus nodos.
{{< /tip >}}

Las localidades son jerárquicas, en el siguiente orden de coincidencia:

1. Región

1. Zona

1. Subzona

Esto significa que un pod que se ejecuta en la zona `bar` de la región `foo`
**no** se considera local respecto a un pod que se ejecuta en la zona `bar` de la región
`baz`.

Istio usa esta información de localidad para controlar el comportamiento del balanceo de carga.
Sigue una de las tareas de esta serie para configurar el balanceo de carga por localidad en
tu mesh.

{{< tip >}}
La configuración por defecto del mesh de Istio habilita el balanceo de carga por localidad
(`localityLbSetting.enabled: true`). Esto significa que configurar
[`OutlierDetection`](/es/docs/reference/config/networking/destination-rule/#OutlierDetection)
en una `DestinationRule` **activará automáticamente el failover por localidad**,
aunque no hayas definido explícitamente un `localityLbSetting` en la regla. Envoy
se basa en la detección de anomalías para identificar los endpoints no saludables y activar el failover
hacia la siguiente localidad. Para desactivar este comportamiento implícito, define
`localityLbSetting.enabled: false` en la configuración del balanceador de carga
de la `DestinationRule`.
{{< /tip >}}
