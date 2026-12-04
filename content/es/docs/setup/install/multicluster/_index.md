---
title: Instalación multiclúster
description: Instala un mesh de Istio en varios clústeres de Kubernetes.
weight: 40
aliases:
    - /docs/setup/kubernetes/multicluster-install/
    - /docs/setup/kubernetes/multicluster/
    - /docs/setup/kubernetes/install/multicluster/
    - /docs/setup/install/multicluster/gateways/
    - /docs/setup/install/multicluster/shared/
keywords: [kubernetes,multicluster]
simple_list: true
content_above: true
test: table-of-contents
owner: istio/wg-environments-maintainers
---
Sigue esta guía para instalar un {{< gloss >}}service mesh{{< /gloss >}} de Istio
que abarque varios {{< gloss "cluster" >}}clústeres{{< /gloss >}}.

Esta guía cubre algunas de las cuestiones más comunes al crear un
mesh {{< gloss "multicluster" >}}multiclúster{{< /gloss >}}:

- [Topologías de red](/es/docs/ops/deployment/deployment-models#network-models):
  una o dos redes

- [Topologías del control plane](/es/docs/ops/deployment/deployment-models#control-plane-models):
  varios {{< gloss "primary cluster" >}}clústeres primarios{{< /gloss >}},
  un clúster primario y un {{< gloss "remote cluster" >}}clúster remoto{{< /gloss >}}

{{< tip >}}
Para meshes que abarcan más de dos clústeres, puedes ampliar los pasos de esta
guía para configurar topologías más complejas.

Consulta [modelos de despliegue](/es/docs/ops/deployment/deployment-models) para obtener más
información.
{{< /tip >}}
