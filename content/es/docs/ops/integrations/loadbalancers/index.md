---
title: Balanceadores de carga de terceros
description: Cómo integrar Istio con balanceadores de carga de terceros.
weight: 90
keywords: [traffic-management,ingress]
owner: istio/wg-networking-maintainers
test: n/a
---

Istio proporciona tanto una implementación de ingress como una de service mesh, que se pueden usar
juntas o por separado. Aunque están diseñadas para funcionar juntas sin problemas, hay
ocasiones en las que se requiere la integración con un ingress de terceros. Esto puede deberse a
motivos de migración, a requisitos de funcionalidades o a preferencias personales.

## Modos de integración {#integration-modes}

En el modo "independiente", el ingress de terceros envía directamente a los backends.
En este caso, se supone que los backends tienen sidecars de Istio inyectados.

{{< mermaid >}}
graph LR
    cc((Client))
    tpi(Third Party Ingress)
    a(Backend)
    cc-->tpi-->a
{{< /mermaid >}}

En este modo, por lo general todo funciona sin más.
Los clientes de un service mesh no necesitan saber que el backend al que se conectan tiene un sidecar.
Sin embargo, el ingress no usará mTLS, lo que puede provocar un comportamiento no deseado.
Por ello, la mayor parte de la configuración de este escenario gira en torno a habilitar mTLS.

En el modo "encadenado", usamos en secuencia tanto el ingress de terceros *como* el propio Gateway de Istio.
Esto puede ser útil cuando quieres la funcionalidad de ambas capas.
En particular, resulta útil con los balanceadores de carga gestionados en la nube, que tienen funcionalidades como direcciones globales y certificados gestionados.

{{< mermaid >}}
graph LR
    cc((Client))
    tpi(Third Party Ingress)
    ii(Istio Gateway)
    a(Backend)
    cc-->tpi
    tpi-->ii
    ii-->a
{{< /mermaid >}}

## Balanceadores de carga en la nube {#cloud-load-balancers}

Por lo general, los balanceadores de carga en la nube funcionan sin configuración adicional en modo independiente sin mTLS.
Se requiere configuración específica del proveedor para admitir el modo encadenado o el modo independiente con mTLS.

### Balanceador de carga HTTP(S) de Google {#google-https-load-balancer}

La integración con los balanceadores de carga HTTP(S) de Google solo funciona sin configuración adicional en modo independiente
si no se requiere mTLS, ya que no se admite mTLS.

El modo encadenado es posible. Consulta la
[documentación de Google](https://cloud.google.com/architecture/exposing-service-mesh-apps-through-gke-ingress)
para ver las instrucciones de configuración.

## Balanceadores de carga dentro del clúster {#in-cluster-load-balancers}

Por lo general, los balanceadores de carga dentro del clúster funcionan sin configuración adicional en modo independiente sin mTLS.

El modo independiente con mTLS se puede lograr insertando un sidecar en el Pod del balanceador de carga dentro del clúster.
Normalmente, esto implica dos pasos además de la inyección estándar del sidecar:

1. Deshabilitar la redirección del tráfico entrante.
   Aunque no es obligatorio, normalmente solo queremos usar el sidecar para el tráfico *saliente*: el propio balanceador de carga ya gestiona la conexión entrante de los clientes.
   Esto también permite conservar la dirección IP original del cliente, que de otro modo el sidecar perdería.
   Este modo se puede habilitar insertando la anotación `traffic.sidecar.istio.io/includeInboundPorts: ""` en los `Pod` del balanceador de carga.
1. Habilitar el enrutamiento a Services.
   Los sidecars de Istio solo pueden funcionar correctamente cuando las solicitudes se envían a Services, no a IPs específicas de pods.
   La mayoría de los balanceadores de carga envían por defecto a IPs específicas de pods, lo que rompe mTLS.
   Los pasos para hacerlo dependen de cada proveedor; a continuación se enumeran algunos ejemplos, pero se recomienda consultar la documentación del proveedor concreto.

   Como alternativa, establecer el encabezado `Host` con el nombre del servicio también puede funcionar.
   Sin embargo, esto puede provocar un comportamiento inesperado; el balanceador de carga elegirá un pod específico, pero Istio lo ignorará.
   Consulta [aquí](/es/docs/ops/configuration/traffic-management/traffic-routing/#http) para obtener más información sobre por qué funciona.

### ingress-nginx

`ingress-nginx` se puede configurar para hacer enrutamiento a Services insertando una anotación en los recursos `Ingress`:

{{< text yaml >}}
nginx.ingress.kubernetes.io/service-upstream: "true"
{{< /text >}}

### Emissary-Ingress

Emissary-ingress usa por defecto el enrutamiento a Services, por lo que no se requieren pasos adicionales.
