---
title: Alibaba Cloud
description: Instrucciones para configurar un clúster de Kubernetes de Alibaba Cloud para Istio.
weight: 5
skip_seealso: true
aliases:
    - /docs/setup/kubernetes/prepare/platform-setup/alicloud/
    - /docs/setup/kubernetes/platform-setup/alicloud/
keywords: [platform-setup,alibaba-cloud,aliyun,alicloud]
owner: istio/wg-environments-maintainers
test: n/a
---

{{< boilerplate untested-document >}}

Sigue estas instrucciones para preparar un clúster de
[Alibaba Cloud Kubernetes Container Service](https://www.alibabacloud.com/product/kubernetes)
para Istio.
Puedes desplegar un clúster de Kubernetes en Alibaba Cloud de forma rápida y sencilla desde la
`Container Service console`, que es totalmente compatible con Istio.

{{< tip >}}
Alibaba Cloud ofrece una plataforma de service mesh totalmente gestionada llamada Alibaba Cloud Service Mesh (ASM),
 que es totalmente compatible con Istio. Consulta
 [Alibaba Cloud Service Mesh](https://www.alibabacloud.com/help/doc-detail/147513.htm) para ver
 detalles e instrucciones.
{{< /tip >}}

## Prerrequisitos {#prerequisites}

1. [Sigue las instrucciones de Alibaba Cloud](https://www.alibabacloud.com/help/doc-detail/95108.htm)
para activar los siguientes servicios: Container Service, Resource Orchestration
 Service (ROS) y RAM.

## Procedimiento {#procedure}

1. Inicia sesión en la `Container Service console` y haz clic en **Clusters** dentro de
**Kubernetes** en el panel de navegación de la izquierda para entrar en la página **Cluster List**.

1. Haz clic en el botón **Create Kubernetes Cluster** en la esquina superior derecha.

1. Introduce el nombre del clúster. El nombre del clúster puede tener entre 1 y 63 caracteres y
puede contener números, caracteres chinos, letras del alfabeto inglés y guiones (-).

1. Selecciona la **región** y la **zona** en las que se encuentra el clúster.

1. Configura el tipo de red del clúster. Por ahora, los clústeres de Kubernetes solo admiten el tipo de red
VPC.

1. Configura el tipo de nodo; se admiten los tipos Pay-As-You-Go y Subscription.

1. Configura los nodos master. Selecciona la generación, la familia y el tipo de los
nodos master.

1. Configura los nodos worker. Elige si quieres crear un nodo worker o agregar una
 instancia ECS existente como nodo worker.

1. Configura el modo de inicio de sesión, así como el Pod Network CIDR y el Service
CIDR.
