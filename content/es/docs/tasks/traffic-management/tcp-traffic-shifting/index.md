---
title: Desplazamiento de tráfico TCP
description: Te muestra cómo migrar tráfico TCP de una versión antigua a una nueva versión de un servicio TCP.
weight: 31
keywords: [traffic-management,tcp-traffic-shifting]
aliases:
    - /docs/tasks/traffic-management/tcp-version-migration.html
owner: istio/wg-networking-maintainers
test: yes
---

Esta tarea te muestra cómo desplazar tráfico TCP de una versión de un microservicio a otra.

Un caso de uso común es migrar tráfico TCP gradualmente de una versión antigua de un microservicio a una nueva.
En Istio, logras este objetivo configurando una secuencia de reglas de enrutamiento que redirigen un porcentaje del tráfico TCP
de un destino a otro.

En esta tarea, enviarás el 100% del tráfico TCP a `tcp-echo:v1`.
Luego, enrutarás el 20% del tráfico TCP a `tcp-echo:v2` usando la característica
de enrutamiento ponderado de Istio.

{{< boilerplate gateway-api-gamma-experimental >}}

## Antes de empezar {#before-you-begin}

* Configura Istio siguiendo las instrucciones de la [guía de instalación](/es/docs/setup/).

* Revisa el documento de conceptos de [gestión de tráfico](/es/docs/concepts/traffic-management).

## Configurar el entorno de prueba {#set-up-the-test-environment}

1.  Para comenzar, crea un namespace para probar el desplazamiento de tráfico TCP.

    {{< text bash >}}
    $ kubectl create namespace istio-io-tcp-traffic-shifting
    {{< /text >}}

1.  Despliega la aplicación de ejemplo [curl]({{< github_tree >}}/samples/curl) para usarla como origen de prueba al enviar solicitudes.

    {{< text bash >}}
    $ kubectl apply -f @samples/curl/curl.yaml@ -n istio-io-tcp-traffic-shifting
    {{< /text >}}

1.  Despliega las versiones `v1` y `v2` del microservicio `tcp-echo`.

    {{< text bash >}}
    $ kubectl apply -f @samples/tcp-echo/tcp-echo-services.yaml@ -n istio-io-tcp-traffic-shifting
    {{< /text >}}

## Aplicar enrutamiento TCP basado en peso {#apply-weight-based-tcp-routing}

1.  Enruta todo el tráfico TCP a la versión `v1` del microservicio `tcp-echo`.

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text bash >}}
$ kubectl apply -f @samples/tcp-echo/tcp-echo-all-v1.yaml@ -n istio-io-tcp-traffic-shifting
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ kubectl apply -f @samples/tcp-echo/gateway-api/tcp-echo-all-v1.yaml@ -n istio-io-tcp-traffic-shifting
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

2)  Determina la IP y el puerto de entrada:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

Sigue las instrucciones de
[Determinación de la IP y los puertos de entrada](/es/docs/tasks/traffic-management/ingress/ingress-control/#determining-the-ingress-ip-and-ports)
para establecer las variables de entorno `TCP_INGRESS_PORT` e `INGRESS_HOST`.

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

Usa los siguientes comandos para establecer las variables de entorno `SECURE_INGRESS_PORT` e `INGRESS_HOST`:

{{< text bash >}}
$ kubectl wait --for=condition=programmed gtw tcp-echo-gateway -n istio-io-tcp-traffic-shifting
$ export INGRESS_HOST=$(kubectl get gtw tcp-echo-gateway -n istio-io-tcp-traffic-shifting -o jsonpath='{.status.addresses[0].value}')
$ export TCP_INGRESS_PORT=$(kubectl get gtw tcp-echo-gateway -n istio-io-tcp-traffic-shifting -o jsonpath='{.spec.listeners[?(@.name=="tcp-31400")].port}')
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

3)  Confirma que el servicio `tcp-echo` está en funcionamiento enviando algo de tráfico TCP.

    {{< text bash >}}
    $ export CURL=$(kubectl get pod -l app=curl -n istio-io-tcp-traffic-shifting -o jsonpath={.items..metadata.name})
    $ for i in {1..20}; do \
    kubectl exec "$CURL" -c curl -n istio-io-tcp-traffic-shifting -- sh -c "(date; sleep 1) | nc $INGRESS_HOST $TCP_INGRESS_PORT"; \
    done
    one Mon Nov 12 23:24:57 UTC 2022
    one Mon Nov 12 23:25:00 UTC 2022
    one Mon Nov 12 23:25:02 UTC 2022
    one Mon Nov 12 23:25:05 UTC 2022
    one Mon Nov 12 23:25:07 UTC 2022
    one Mon Nov 12 23:25:10 UTC 2022
    one Mon Nov 12 23:25:12 UTC 2022
    one Mon Nov 12 23:25:15 UTC 2022
    one Mon Nov 12 23:25:17 UTC 2022
    one Mon Nov 12 23:25:19 UTC 2022
    ...
    {{< /text >}}

    Deberías notar que todas las marcas de tiempo tienen el prefijo _one_, lo que significa que todo el tráfico
    se enrutó a la versión `v1` del servicio `tcp-echo`.

4)  Transfiere el 20% del tráfico de `tcp-echo:v1` a `tcp-echo:v2` con el siguiente comando:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text bash >}}
$ kubectl apply -f @samples/tcp-echo/tcp-echo-20-v2.yaml@ -n istio-io-tcp-traffic-shifting
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ kubectl apply -f @samples/tcp-echo/gateway-api/tcp-echo-20-v2.yaml@ -n istio-io-tcp-traffic-shifting
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

5) Espera unos segundos a que las nuevas reglas se propaguen y luego confirma que la regla se reemplazó:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text bash yaml >}}
$ kubectl get virtualservice tcp-echo -o yaml -n istio-io-tcp-traffic-shifting
apiVersion: networking.istio.io/v1
kind: VirtualService
  ...
spec:
  ...
  tcp:
  - match:
    - port: 31400
    route:
    - destination:
        host: tcp-echo
        port:
          number: 9000
        subset: v1
      weight: 80
    - destination:
        host: tcp-echo
        port:
          number: 9000
        subset: v2
      weight: 20
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ kubectl get tcproute tcp-echo -o yaml -n istio-io-tcp-traffic-shifting
apiVersion: gateway.networking.k8s.io/v1
kind: TCPRoute
  ...
spec:
  parentRefs:
  - group: gateway.networking.k8s.io
    kind: Gateway
    name: tcp-echo-gateway
    sectionName: tcp-31400
  rules:
  - backendRefs:
    - group: ""
      kind: Service
      name: tcp-echo-v1
      port: 9000
      weight: 80
    - group: ""
      kind: Service
      name: tcp-echo-v2
      port: 9000
      weight: 20
...
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

6)  Envía algo más de tráfico TCP al microservicio `tcp-echo`.

    {{< text bash >}}
    $ export CURL=$(kubectl get pod -l app=curl -n istio-io-tcp-traffic-shifting -o jsonpath={.items..metadata.name})
    $ for i in {1..20}; do \
    kubectl exec "$CURL" -c curl -n istio-io-tcp-traffic-shifting -- sh -c "(date; sleep 1) | nc $INGRESS_HOST $TCP_INGRESS_PORT"; \
    done
    one Mon Nov 12 23:38:45 UTC 2022
    two Mon Nov 12 23:38:47 UTC 2022
    one Mon Nov 12 23:38:50 UTC 2022
    one Mon Nov 12 23:38:52 UTC 2022
    one Mon Nov 12 23:38:55 UTC 2022
    two Mon Nov 12 23:38:57 UTC 2022
    one Mon Nov 12 23:39:00 UTC 2022
    one Mon Nov 12 23:39:02 UTC 2022
    one Mon Nov 12 23:39:05 UTC 2022
    one Mon Nov 12 23:39:07 UTC 2022
    ...
    {{< /text >}}

    Ahora deberías notar que aproximadamente el 20% de las marcas de tiempo tienen el prefijo _two_, lo que significa que
    el 80% del tráfico TCP se enrutó a la versión `v1` del servicio `tcp-echo`, mientras que el 20% se
    enrutó a `v2`.

## Comprender lo que sucedió {#understanding-what-happened}

En esta tarea migraste parcialmente tráfico TCP de una versión antigua a una nueva versión del
servicio `tcp-echo` usando la característica de enrutamiento ponderado de Istio. Ten en cuenta que esto es
muy diferente de hacer la migración de versiones con las características de despliegue de
las plataformas de orquestación de contenedores, que usan el escalado de instancias para gestionar el
tráfico.

Con Istio, puedes permitir que las dos versiones del servicio `tcp-echo` escalen hacia arriba
y hacia abajo de forma independiente, sin afectar la distribución del tráfico entre ellas.

Para más información sobre el enrutamiento de versiones con autoescalado, consulta el artículo
del blog [Despliegues canary con Istio](/blog/2017/0.1-canary/).

## Limpieza {#cleanup}

1. Elimina las reglas de enrutamiento:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text bash >}}
$ kubectl delete -f @samples/tcp-echo/tcp-echo-all-v1.yaml@ -n istio-io-tcp-traffic-shifting
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ kubectl delete -f @samples/tcp-echo/gateway-api/tcp-echo-all-v1.yaml@ -n istio-io-tcp-traffic-shifting
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

2) Elimina el ejemplo `curl`, la aplicación `tcp-echo` y el namespace de prueba:

    {{< text bash >}}
    $ kubectl delete -f @samples/curl/curl.yaml@ -n istio-io-tcp-traffic-shifting
    $ kubectl delete -f @samples/tcp-echo/tcp-echo-services.yaml@ -n istio-io-tcp-traffic-shifting
    $ kubectl delete namespace istio-io-tcp-traffic-shifting
    {{< /text >}}
