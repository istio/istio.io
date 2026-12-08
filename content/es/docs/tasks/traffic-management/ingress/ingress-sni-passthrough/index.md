---
title: Ingress gateway sin terminación TLS
description: Describe cómo configurar el SNI passthrough para un ingress gateway.
weight: 30
keywords: [traffic-management,ingress,https]
aliases:
  - /docs/examples/advanced-gateways/ingress-sni-passthrough/
owner: istio/wg-networking-maintainers
test: yes
---

La tarea [Proteger gateways con HTTPS](/es/docs/tasks/traffic-management/ingress/secure-ingress/) describe cómo configurar el acceso de entrada HTTPS
a un servicio HTTP. Este ejemplo describe cómo configurar el acceso de entrada HTTPS a un servicio HTTPS,
es decir, cómo configurar un ingress gateway para que realice SNI passthrough en lugar de terminar TLS en las solicitudes entrantes.

El servicio HTTPS de ejemplo que se usa en esta tarea es un servidor [NGINX](https://www.nginx.com) sencillo.
En los siguientes pasos, primero despliegas el servicio NGINX en tu clúster de Kubernetes.
Luego configuras un gateway para proporcionar acceso de entrada al servicio a través del host `nginx.example.com`.

{{< boilerplate gateway-api-gamma-experimental >}}

## Antes de empezar {#before-you-begin}

Configura Istio siguiendo las instrucciones de la [guía de instalación](/es/docs/setup/).

## Generar certificados y claves de cliente y servidor {#generate-client-and-server-certificates-and-keys}

Para esta tarea puedes usar tu herramienta favorita para generar certificados y claves. Los comandos siguientes usan
[openssl](https://man.openbsd.org/openssl.1):

1.  Crea un certificado raíz y una clave privada para firmar el certificado de tus servicios:

    {{< text bash >}}
    $ mkdir -p example_certs
    $ openssl req -x509 -sha256 -nodes -days 365 -newkey rsa:2048 -subj '/O=example Inc./CN=example.com' -keyout example_certs/example.com.key -out example_certs/example.com.crt
    {{< /text >}}

1.  Crea un certificado y una clave privada para `nginx.example.com`:

    {{< text bash >}}
    $ openssl req -out example_certs/nginx.example.com.csr -newkey rsa:2048 -nodes -keyout example_certs/nginx.example.com.key -subj "/CN=nginx.example.com/O=some organization"
    $ openssl x509 -req -sha256 -days 365 -CA example_certs/example.com.crt -CAkey example_certs/example.com.key -set_serial 0 -in example_certs/nginx.example.com.csr -out example_certs/nginx.example.com.crt
    {{< /text >}}

## Desplegar un servidor NGINX {#deploy-an-nginx-server}

1. Crea un [Secret](https://kubernetes.io/docs/concepts/configuration/secret/) de Kubernetes para guardar el certificado
   del servidor.

    {{< text bash >}}
    $ kubectl create secret tls nginx-server-certs \
      --key example_certs/nginx.example.com.key \
      --cert example_certs/nginx.example.com.crt
    {{< /text >}}

1.  Crea un archivo de configuración para el servidor NGINX:

    {{< text bash >}}
    $ cat <<\EOF > ./nginx.conf
    events {
    }

    http {
      log_format main '$remote_addr - $remote_user [$time_local]  $status '
      '"$request" $body_bytes_sent "$http_referer" '
      '"$http_user_agent" "$http_x_forwarded_for"';
      access_log /var/log/nginx/access.log main;
      error_log  /var/log/nginx/error.log;

      server {
        listen 443 ssl;
        listen [::]:443 ssl;

        root /usr/share/nginx/html;
        index index.html;

        server_name nginx.example.com;
        ssl_certificate /etc/nginx-server-certs/tls.crt;
        ssl_certificate_key /etc/nginx-server-certs/tls.key;
      }
    }
    EOF
    {{< /text >}}

1.  Crea un [ConfigMap](https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/) de Kubernetes
para guardar la configuración del servidor NGINX:

    {{< text bash >}}
    $ kubectl create configmap nginx-configmap --from-file=nginx.conf=./nginx.conf
    {{< /text >}}

1.  Despliega el servidor NGINX:

    {{< text bash >}}
    $ cat <<EOF | kubectl apply -f -
    apiVersion: v1
    kind: Service
    metadata:
      name: my-nginx
      labels:
        run: my-nginx
    spec:
      ports:
      - port: 443
        protocol: TCP
      selector:
        run: my-nginx
    ---
    apiVersion: apps/v1
    kind: Deployment
    metadata:
      name: my-nginx
    spec:
      selector:
        matchLabels:
          run: my-nginx
      replicas: 1
      template:
        metadata:
          labels:
            run: my-nginx
            sidecar.istio.io/inject: "true"
        spec:
          containers:
          - name: my-nginx
            image: nginx
            ports:
            - containerPort: 443
            volumeMounts:
            - name: nginx-config
              mountPath: /etc/nginx
              readOnly: true
            - name: nginx-server-certs
              mountPath: /etc/nginx-server-certs
              readOnly: true
          volumes:
          - name: nginx-config
            configMap:
              name: nginx-configmap
          - name: nginx-server-certs
            secret:
              secretName: nginx-server-certs
    EOF
    {{< /text >}}

1.  Para comprobar que el servidor NGINX se desplegó correctamente, envía una solicitud al servidor desde su proxy sidecar
    sin verificar el certificado del servidor (usa la opción `-k` de `curl`). Asegúrate de que el certificado del servidor
    se muestre correctamente, es decir, que el `common name (CN)` sea igual a `nginx.example.com`.

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod  -l run=my-nginx -o jsonpath={.items..metadata.name})" -c istio-proxy -- curl -sS -v -k --resolve nginx.example.com:443:127.0.0.1 https://nginx.example.com
    ...
    SSL connection using TLSv1.2 / ECDHE-RSA-AES256-GCM-SHA384
    ALPN, server accepted to use http/1.1
    Server certificate:
      subject: CN=nginx.example.com; O=some organization
      start date: May 27 14:18:47 2020 GMT
      expire date: May 27 14:18:47 2021 GMT
      issuer: O=example Inc.; CN=example.com
      SSL certificate verify result: unable to get local issuer certificate (20), continuing anyway.

    > GET / HTTP/1.1
    > User-Agent: curl/7.58.0
    > Host: nginx.example.com
    ...
    < HTTP/1.1 200 OK

    < Server: nginx/1.17.10
    ...
    <!DOCTYPE html>
    <html>
    <head>
    <title>Welcome to nginx!</title>
    ...
    {{< /text >}}

## Configurar un ingress gateway {#configure-an-ingress-gateway}

1.  Define un `Gateway` que exponga el puerto 443 con el modo TLS passthrough. Esto le indica
    al gateway que deje pasar el tráfico de entrada "tal cual", sin terminar TLS:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text bash >}}
$ kubectl apply -f - <<EOF
apiVersion: networking.istio.io/v1
kind: Gateway
metadata:
  name: mygateway
spec:
  selector:
    istio: ingressgateway # use istio default ingress gateway
  servers:
  - port:
      number: 443
      name: https
      protocol: HTTPS
    tls:
      mode: PASSTHROUGH
    hosts:
    - nginx.example.com
EOF
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ kubectl apply -f - <<EOF
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: mygateway
spec:
  gatewayClassName: istio
  listeners:
  - name: https
    hostname: "nginx.example.com"
    port: 443
    protocol: TLS
    tls:
      mode: Passthrough
    allowedRoutes:
      namespaces:
        from: All
EOF
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

2)  Configura las rutas para el tráfico que entra a través del `Gateway`:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text bash >}}
$ kubectl apply -f - <<EOF
apiVersion: networking.istio.io/v1
kind: VirtualService
metadata:
  name: nginx
spec:
  hosts:
  - nginx.example.com
  gateways:
  - mygateway
  tls:
  - match:
    - port: 443
      sniHosts:
      - nginx.example.com
    route:
    - destination:
        host: my-nginx
        port:
          number: 443
EOF
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ kubectl apply -f - <<EOF
apiVersion: gateway.networking.k8s.io/v1alpha2
kind: TLSRoute
metadata:
  name: nginx
spec:
  parentRefs:
  - name: mygateway
  hostnames:
  - "nginx.example.com"
  rules:
  - backendRefs:
    - name: my-nginx
      port: 443
EOF
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

3)  Determina la IP y el puerto de entrada:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

Sigue las instrucciones de
[Determinación de la IP y los puertos de entrada](/es/docs/tasks/traffic-management/ingress/ingress-control/#determining-the-ingress-ip-and-ports)
para establecer las variables de entorno `SECURE_INGRESS_PORT` e `INGRESS_HOST`.

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

Usa los siguientes comandos para establecer las variables de entorno `SECURE_INGRESS_PORT` e `INGRESS_HOST`:

{{< text bash >}}
$ kubectl wait --for=condition=programmed gtw mygateway
$ export INGRESS_HOST=$(kubectl get gtw mygateway -o jsonpath='{.status.addresses[0].value}')
$ export SECURE_INGRESS_PORT=$(kubectl get gtw mygateway -o jsonpath='{.spec.listeners[?(@.name=="https")].port}')
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

4)  Accede al servicio NGINX desde fuera del clúster. Observa que el servidor devuelve el certificado correcto y
    que este se verifica correctamente (se imprime _SSL certificate verify ok_).

    {{< text bash >}}
    $ curl -v --resolve "nginx.example.com:$SECURE_INGRESS_PORT:$INGRESS_HOST" --cacert example_certs/example.com.crt "https://nginx.example.com:$SECURE_INGRESS_PORT"
    Server certificate:
      subject: CN=nginx.example.com; O=some organization
      start date: Wed, 15 Aug 2018 07:29:07 GMT
      expire date: Sun, 25 Aug 2019 07:29:07 GMT
      issuer: O=example Inc.; CN=example.com
      SSL certificate verify ok.

      < HTTP/1.1 200 OK
      < Server: nginx/1.15.2
      ...
      <html>
      <head>
      <title>Welcome to nginx!</title>
    {{< /text >}}

## Limpieza {#cleanup}

1.  Elimina la configuración del gateway y la ruta:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text bash >}}
$ kubectl delete gateway mygateway
$ kubectl delete virtualservice nginx
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ kubectl delete gtw mygateway
$ kubectl delete tlsroute nginx
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

2)  Elimina los recursos de NGINX y el archivo de configuración:

    {{< text bash >}}
    $ kubectl delete secret nginx-server-certs
    $ kubectl delete configmap nginx-configmap
    $ kubectl delete service my-nginx
    $ kubectl delete deployment my-nginx
    $ rm ./nginx.conf
    {{< /text >}}

1)  Elimina los certificados y las claves:

    {{< text bash >}}
    $ rm -rf ./example_certs
    {{< /text >}}
