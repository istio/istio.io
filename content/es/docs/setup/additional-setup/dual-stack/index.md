---
title: Instalar Istio en modo de doble pila
description: Instala y usa Istio en modo de doble pila en un clúster de Kubernetes de doble pila.
weight: 70
keywords: [dual-stack]
owner: istio/wg-networking-maintainers
test: yes
---

## Prerrequisitos {#prerequisites}

* Istio 1.17 o posterior.
* Kubernetes 1.23 o posterior [configurado para operar en doble pila](https://kubernetes.io/docs/concepts/services-networking/dual-stack/).

## Pasos de instalación {#installation-steps}

Si quieres usar `kind` para tus pruebas, puedes crear un clúster de doble pila con el siguiente comando:

{{< text syntax=bash snip_id=none >}}
$ kind create cluster --name istio-ds --config - <<EOF
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
networking:
  ipFamily: dual
EOF
{{< /text >}}

Para habilitar la doble pila en Istio, debes modificar tu `IstioOperator` o los valores de Helm con la siguiente configuración.

{{< tabset category-name="dualstack" >}}

{{< tab name="IstioOperator" category-value="iop" >}}

{{< text syntax=yaml snip_id=none >}}
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
spec:
  meshConfig:
    defaultConfig:
      proxyMetadata:
        ISTIO_DUAL_STACK: "true"
  values:
    pilot:
      env:
        ISTIO_DUAL_STACK: "true"
      ipFamilyPolicy: RequireDualStack
    # The below values are optional and can be used based on your requirements
    gateways:
      istio-ingressgateway:
        ipFamilyPolicy: RequireDualStack
      istio-egressgateway:
        ipFamilyPolicy: RequireDualStack
{{< /text >}}

{{< /tab >}}

{{< tab name="Helm" category-value="helm" >}}

{{< text syntax=yaml snip_id=none >}}
meshConfig:
  defaultConfig:
    proxyMetadata:
      ISTIO_DUAL_STACK: "true"
pilot:
  env:
    ISTIO_DUAL_STACK: "true"
  ipFamilyPolicy: RequireDualStack
# The below values are optional and can be used based on your requirements
gateways:
  istio-ingressgateway:
    ipFamilyPolicy: RequireDualStack
  istio-egressgateway:
    ipFamilyPolicy: RequireDualStack
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

## Verificación {#verification}

1. Crea tres namespaces:

    * `dual-stack`: `tcp-echo` escuchará tanto en una dirección IPv4 como en una IPv6.
    * `ipv4`: `tcp-echo` escuchará solo en una dirección IPv4.
    * `ipv6`: `tcp-echo` escuchará solo en una dirección IPv6.

    {{< text bash >}}
    $ kubectl create namespace dual-stack
    $ kubectl create namespace ipv4
    $ kubectl create namespace ipv6
    {{< /text >}}

1. Habilita la inyección de sidecars en todos esos namespaces, así como en el namespace `default`:

    {{< text bash >}}
    $ kubectl label --overwrite namespace default istio-injection=enabled
    $ kubectl label --overwrite namespace dual-stack istio-injection=enabled
    $ kubectl label --overwrite namespace ipv4 istio-injection=enabled
    $ kubectl label --overwrite namespace ipv6 istio-injection=enabled
    {{< /text >}}

1. Crea despliegues de [tcp-echo]({{< github_tree >}}/samples/tcp-echo) en los namespaces:

    {{< text bash >}}
    $ kubectl apply --namespace dual-stack -f @samples/tcp-echo/tcp-echo-dual-stack.yaml@
    $ kubectl apply --namespace ipv4 -f @samples/tcp-echo/tcp-echo-ipv4.yaml@
    $ kubectl apply --namespace ipv6 -f @samples/tcp-echo/tcp-echo-ipv6.yaml@
    {{< /text >}}

1. Despliega la aplicación de ejemplo [curl]({{< github_tree >}}/samples/curl) para usarla como origen de prueba desde el que enviar solicitudes.

    {{< text bash >}}
    $ kubectl apply -f @samples/curl/curl.yaml@
    {{< /text >}}

1. Verifica que el tráfico llegue a los pods de doble pila:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=curl -o jsonpath='{.items[0].metadata.name}')" -- sh -c "echo dualstack | nc tcp-echo.dual-stack 9000"
    hello dualstack
    {{< /text >}}

1. Verifica que el tráfico llegue a los pods IPv4:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=curl -o jsonpath='{.items[0].metadata.name}')" -- sh -c "echo ipv4 | nc tcp-echo.ipv4 9000"
    hello ipv4
    {{< /text >}}

1. Verifica que el tráfico llegue a los pods IPv6:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=curl -o jsonpath='{.items[0].metadata.name}')" -- sh -c "echo ipv6 | nc tcp-echo.ipv6 9000"
    hello ipv6
    {{< /text >}}

1. Verifica los listeners de Envoy:

    {{< text syntax=bash snip_id=none >}}
    $ istioctl proxy-config listeners "$(kubectl get pod -n dual-stack -l app=tcp-echo -o jsonpath='{.items[0].metadata.name}')" -n dual-stack --port 9000 -ojson | jq '.[] | {name: .name, address: .address, additionalAddresses: .additionalAddresses}'
    {{< /text >}}

    Verás que ahora los listeners están vinculados a varias direcciones, pero solo en los servicios de doble pila. Los demás servicios solo escucharán en una única dirección IP.

    {{< text syntax=json snip_id=none >}}
        "name": "fd00:10:96::f9fc_9000",
        "address": {
            "socketAddress": {
                "address": "fd00:10:96::f9fc",
                "portValue": 9000
            }
        },
        "additionalAddresses": [
            {
                "address": {
                    "socketAddress": {
                        "address": "10.96.106.11",
                        "portValue": 9000
                    }
                }
            }
        ],
    {{< /text >}}

1. Verifica que las direcciones virtuales de entrada estén configuradas para escuchar tanto en `0.0.0.0` como en `[::]`.

    {{< text syntax=bash snip_id=none >}}
    $ istioctl proxy-config listeners "$(kubectl get pod -n dual-stack -l app=tcp-echo -o jsonpath='{.items[0].metadata.name}')" -n dual-stack -o json | jq '.[] | select(.name=="virtualInbound") | {name: .name, address: .address, additionalAddresses: .additionalAddresses}'
    {{< /text >}}

    {{< text syntax=json snip_id=none >}}
    "name": "virtualInbound",
    "address": {
        "socketAddress": {
            "address": "0.0.0.0",
            "portValue": 15006
        }
    },
    "additionalAddresses": [
        {
            "address": {
                "socketAddress": {
                    "address": "::",
                    "portValue": 15006
                }
            }
        }
    ],
    {{< /text >}}

1. Verifica que los endpoints de Envoy estén configurados para enrutar tanto a IPv4 como a IPv6:

    {{< text syntax=bash snip_id=none >}}
    $ istioctl proxy-config endpoints "$(kubectl get pod -l app=curl -o jsonpath='{.items[0].metadata.name}')" --port 9000
    ENDPOINT                 STATUS      OUTLIER CHECK     CLUSTER
    10.244.0.19:9000         HEALTHY     OK                outbound|9000||tcp-echo.ipv4.svc.cluster.local
    10.244.0.26:9000         HEALTHY     OK                outbound|9000||tcp-echo.dual-stack.svc.cluster.local
    fd00:10:244::1a:9000     HEALTHY     OK                outbound|9000||tcp-echo.dual-stack.svc.cluster.local
    fd00:10:244::18:9000     HEALTHY     OK                outbound|9000||tcp-echo.ipv6.svc.cluster.local
    {{< /text >}}

¡Ahora puedes experimentar con servicios de doble pila en tu entorno!

## Limpieza {#cleanup}

1. Limpia los namespaces y los despliegues de la aplicación

    {{< text bash >}}
    $ kubectl delete -f @samples/curl/curl.yaml@
    $ kubectl delete ns dual-stack ipv4 ipv6
    {{< /text >}}
