---
title: TLS origination para el tráfico de salida
description: Describe cómo configurar Istio para realizar la TLS origination del tráfico hacia servicios externos.
keywords: [traffic-management,egress]
weight: 20
owner: istio/wg-networking-maintainers
test: yes
aliases:
  - /docs/examples/advanced-gateways/egress-tls-origination/
---

La tarea [Acceso a servicios externos](/es/docs/tasks/traffic-management/egress/egress-control) muestra cómo las aplicaciones dentro del mesh
pueden acceder a servicios HTTP y HTTPS externos, es decir, fuera del service mesh. Como se describe
en esa tarea, se usa un [`ServiceEntry`](/es/docs/reference/config/networking/service-entry/) para configurar Istio
de modo que acceda a servicios externos de forma controlada.
Este ejemplo muestra cómo configurar Istio para realizar la {{< gloss >}}TLS origination{{< /gloss >}}
del tráfico hacia un servicio externo. Istio abrirá conexiones HTTPS hacia el servicio externo mientras que el tráfico
original es HTTP.

## Caso de uso {#use-case}

Considera una aplicación heredada que realiza llamadas HTTP a sitios externos. Supón que la organización que opera la
aplicación recibe un nuevo requisito que establece que todo el tráfico externo debe estar cifrado. Con Istio,
este requisito se puede cumplir solo con configuración, sin cambiar nada del código de la aplicación.
La aplicación puede enviar solicitudes HTTP sin cifrar e Istio se encargará de cifrarlas por ella.

Otro beneficio de enviar solicitudes HTTP sin cifrar desde el origen y dejar que Istio realice la actualización a TLS
es que Istio puede producir mejor telemetría y ofrecer más control de enrutamiento para las solicitudes que no están cifradas.

## Antes de empezar {#before-you-begin}

* Configura Istio siguiendo las instrucciones de la [guía de instalación](/es/docs/setup/).

*   Inicia el ejemplo [curl]({{< github_tree >}}/samples/curl), que se usará como origen de prueba para las llamadas externas.

    Si habilitaste la [inyección automática de sidecar](/es/docs/setup/additional-setup/sidecar-injection/#automatic-sidecar-injection), despliega la aplicación `curl`:

    {{< text bash >}}
    $ kubectl apply -f @samples/curl/curl.yaml@
    {{< /text >}}

    De lo contrario, tienes que inyectar manualmente el sidecar antes de desplegar la aplicación `curl`:

    {{< text bash >}}
    $ kubectl apply -f <(istioctl kube-inject -f @samples/curl/curl.yaml@)
    {{< /text >}}

    Ten en cuenta que cualquier pod desde el que puedas ejecutar `exec` y `curl` servirá para los procedimientos siguientes.

*   Crea una variable de shell para guardar el nombre del pod de origen desde el que se enviarán solicitudes a servicios externos.
    Si usaste el ejemplo [curl]({{< github_tree >}}/samples/curl), ejecuta:

    {{< text bash >}}
    $ export SOURCE_POD=$(kubectl get pod -l app=curl -o jsonpath={.items..metadata.name})
    {{< /text >}}

## Configurar el acceso a un servicio externo {#configuring-access-to-an-external-service}

Empieza configurando el acceso a un servicio externo, `edition.cnn.com`,
con la misma técnica que se muestra en la tarea [Acceso a servicios externos](/es/docs/tasks/traffic-management/egress/egress-control).
Esta vez, sin embargo, usa un solo `ServiceEntry` para habilitar el acceso HTTP y HTTPS al servicio.

1.  Crea un `ServiceEntry` para habilitar el acceso a `edition.cnn.com`:

    {{< text syntax=bash snip_id=apply_simple >}}
    $ kubectl apply -f - <<EOF
    apiVersion: networking.istio.io/v1
    kind: ServiceEntry
    metadata:
      name: edition-cnn-com
    spec:
      hosts:
      - edition.cnn.com
      ports:
      - number: 80
        name: http-port
        protocol: HTTP
      - number: 443
        name: https-port
        protocol: HTTPS
      resolution: DNS
    EOF
    {{< /text >}}

1.  Haz una solicitud al servicio HTTP externo:

    {{< text syntax=bash snip_id=curl_simple >}}
    $ kubectl exec "${SOURCE_POD}" -c curl -- curl -sSL -o /dev/null -D - http://edition.cnn.com/politics
    HTTP/1.1 301 Moved Permanently
    ...
    location: https://edition.cnn.com/politics
    ...

    HTTP/2 200
    ...
    {{< /text >}}

    La salida debería ser similar a la anterior (algunos detalles se reemplazaron por puntos suspensivos).

Observa el flag `-L` de _curl_, que le indica a _curl_ que siga las redirecciones.
En este caso, el servidor devolvió una respuesta de redirección ([301 Moved Permanently](https://tools.ietf.org/html/rfc2616#section-10.3.2))
a la solicitud HTTP a `http://edition.cnn.com/politics`.
La respuesta de redirección le indica al cliente que envíe una solicitud adicional, esta vez usando HTTPS, a `https://edition.cnn.com/politics`.
En la segunda solicitud, el servidor devolvió el contenido solicitado y un código de estado _200 OK_.

Aunque el comando _curl_ manejó la redirección de forma transparente, aquí hay dos problemas.
El primero es la solicitud redundante, que duplica la latencia para obtener el contenido de `http://edition.cnn.com/politics`.
El segundo es que la ruta de la URL, _politics_ en este caso, se envía en texto plano.
Si un atacante intercepta la comunicación entre tu aplicación y `edition.cnn.com`,
sabría qué temas específicos de `edition.cnn.com` obtuvo la aplicación.
Por razones de privacidad, quizás quieras evitar que se revele esa información.

Ambos problemas se pueden resolver configurando Istio para que realice la TLS origination.

## TLS origination para el tráfico de salida {#tls-origination-for-egress-traffic}

1.  Redefine el `ServiceEntry` de la sección anterior para redirigir las solicitudes HTTP al puerto 443:

    {{< text syntax=bash snip_id=apply_origination_serviceentry >}}
    $ kubectl apply -f - <<EOF
    apiVersion: networking.istio.io/v1
    kind: ServiceEntry
    metadata:
      name: edition-cnn-com
    spec:
      hosts:
      - edition.cnn.com
      ports:
      - number: 80
        name: http-port
        protocol: HTTP
        targetPort: 443
      - number: 443
        name: https-port
        protocol: HTTPS
      resolution: DNS
    EOF
    {{< /text >}}

1.  Agrega una política para realizar la TLS origination:

    {{< tabset category-name="tls-origination" >}}

    {{< tab name="Istio API" category-value="istio-api" >}}

    {{< text syntax=bash snip_id=apply_origination_destinationrule >}}
    $ kubectl apply -f - <<EOF
    apiVersion: networking.istio.io/v1
    kind: DestinationRule
    metadata:
      name: edition-cnn-com
    spec:
      host: edition.cnn.com
      trafficPolicy:
        portLevelSettings:
        - port:
            number: 80
          tls:
            mode: SIMPLE # initiates HTTPS when accessing edition.cnn.com
    EOF
    {{< /text >}}

    La `DestinationRule` anterior realizará la TLS origination de las solicitudes HTTP en el puerto 80 y el `ServiceEntry`
    luego redirigirá las solicitudes del puerto 80 al puerto de destino 443.

    {{< /tab >}}

    {{< tab name="Gateway API" category-value="gateway-api" >}}

    {{< text syntax=bash snip_id=apply_origination_backendtlspolicy >}}
    $ kubectl apply -f - <<EOF
    apiVersion: gateway.networking.k8s.io/v1
    kind: BackendTLSPolicy
    metadata:
      name: edition-cnn-com
    spec:
      targetRefs:
      - group: networking.istio.io
        kind: ServiceEntry
        name: edition-cnn-com
        sectionName: http-port
      validation:
        hostname: edition.cnn.com
        wellKnownCACertificates: System
    EOF
    {{< /text >}}

    La `BackendTLSPolicy` anterior realizará la TLS origination de las solicitudes HTTP en el puerto `http` y el `ServiceEntry`
    luego redirigirá las solicitudes del puerto 80 al puerto de destino 443.

    {{< /tab >}}

    {{< /tabset >}}

1. Envía una solicitud HTTP a `http://edition.cnn.com/politics`, como en la sección anterior:

    {{< text syntax=bash snip_id=curl_origination_http >}}
    $ kubectl exec "${SOURCE_POD}" -c curl -- curl -sSL -o /dev/null -D - http://edition.cnn.com/politics
    HTTP/1.1 200 OK
    ...
    {{< /text >}}

    Esta vez recibes _200 OK_ como primera y única respuesta. Istio realizó la TLS origination para _curl_, así que
    la solicitud HTTP original se reenvió a `edition.cnn.com` como HTTPS. El servidor devolvió el contenido directamente,
    sin necesidad de redirección. Eliminaste el doble viaje de ida y vuelta entre el cliente y el servidor, y la
    solicitud salió del mesh cifrada, sin revelar que tu aplicación obtuvo la sección _politics_
    de `edition.cnn.com`.

    Ten en cuenta que usaste el mismo comando que en la sección anterior. En las aplicaciones que acceden a servicios externos
    de forma programática, no hace falta cambiar el código. Obtienes los beneficios de la TLS origination configurando Istio,
    sin cambiar una sola línea de código.

1.  Ten en cuenta que las aplicaciones que usaban HTTPS para acceder al servicio externo siguen funcionando como antes:

    {{< text syntax=bash snip_id=curl_origination_https >}}
    $ kubectl exec "${SOURCE_POD}" -c curl -- curl -sSL -o /dev/null -D - https://edition.cnn.com/politics
    HTTP/2 200
    ...
    {{< /text >}}

## Consideraciones de seguridad adicionales {#additional-security-considerations}

Como el tráfico entre el pod de la aplicación y el proxy sidecar en el host local sigue sin cifrar,
un atacante capaz de penetrar en el nodo de tu aplicación aún podría ver la comunicación sin cifrar
en la red local del nodo. En algunos entornos, un requisito de seguridad estricto
podría establecer que todo el tráfico debe estar cifrado, incluso en la red local de los nodos.
Con un requisito tan estricto, las aplicaciones deberían usar solo HTTPS (TLS). La TLS origination descrita en este
ejemplo no sería suficiente.

Ten en cuenta también que, incluso con HTTPS originado por la aplicación, un atacante podría saber que se están enviando solicitudes a `edition.cnn.com`
inspeccionando el [Server Name Indication (SNI)](https://en.wikipedia.org/wiki/Server_Name_Indication).
El campo _SNI_ se envía sin cifrar durante el handshake TLS. Usar HTTPS evita que los atacantes conozcan los temas
y artículos específicos, pero no evita que sepan que se está accediendo a `edition.cnn.com`.

### Limpiar la configuración de TLS origination {#cleanup-the-tls-origination-configuration}

Elimina los elementos de configuración de Istio que creaste:

{{< tabset category-name="cleanup-tls-origination" >}}

{{< tab name="Istio API" category-value="istio-api" >}}

{{< text bash >}}
$ kubectl delete serviceentry edition-cnn-com
$ kubectl delete destinationrule edition-cnn-com
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ kubectl delete serviceentry edition-cnn-com
$ kubectl delete backendtlspolicy edition-cnn-com
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

## TLS origination con TLS mutuo para el tráfico de salida {#mutual-tls-origination-for-egress-traffic}

Esta sección describe cómo configurar un sidecar para realizar la TLS origination hacia un servicio externo, esta vez usando un
servicio que requiere TLS mutuo. Este ejemplo es bastante más complejo porque requiere la siguiente configuración:

1. Generar certificados de cliente y servidor
1. Desplegar un servicio externo que admita el protocolo TLS mutuo
1. Configurar el cliente (pod curl) para que use las credenciales creadas en el paso 1

Una vez completada esta configuración, puedes configurar el tráfico externo para que pase por el sidecar, que realizará
la TLS origination.

### Generar certificados y claves de cliente y servidor {#generate-client-and-server-certificates-and-keys}

Para esta tarea puedes usar tu herramienta favorita para generar certificados y claves. Los comandos siguientes usan
[openssl](https://man.openbsd.org/openssl.1)

1.  Crea un certificado raíz y una clave privada para firmar el certificado de tus servicios:

    {{< text bash >}}
    $ openssl req -x509 -sha256 -nodes -days 365 -newkey rsa:2048 -subj '/O=example Inc./CN=example.com' -keyout example.com.key -out example.com.crt
    {{< /text >}}

1.  Crea un certificado y una clave privada para `my-nginx.mesh-external.svc.cluster.local`:

    {{< text bash >}}
    $ openssl req -out my-nginx.mesh-external.svc.cluster.local.csr -newkey rsa:2048 -nodes -keyout my-nginx.mesh-external.svc.cluster.local.key -subj "/CN=my-nginx.mesh-external.svc.cluster.local/O=some organization"
    $ openssl x509 -req -sha256 -days 365 -CA example.com.crt -CAkey example.com.key -set_serial 0 -in my-nginx.mesh-external.svc.cluster.local.csr -out my-nginx.mesh-external.svc.cluster.local.crt
    {{< /text >}}

    Opcionalmente, puedes agregar `SubjectAltNames` al certificado si quieres habilitar la validación de SAN para el destino. Por ejemplo:

    {{< text syntax=bash snip_id=none >}}
    $ cat > san.conf <<EOF
    [req]
    distinguished_name = req_distinguished_name
    req_extensions = v3_req
    x509_extensions = v3_req
    prompt = no
    [req_distinguished_name]
    countryName = US
    [v3_req]
    keyUsage = critical, digitalSignature, keyEncipherment
    extendedKeyUsage = serverAuth, clientAuth
    basicConstraints = critical, CA:FALSE
    subjectAltName = critical, @alt_names
    [alt_names]
    DNS = my-nginx.mesh-external.svc.cluster.local
    EOF
    $
    $ openssl req -out my-nginx.mesh-external.svc.cluster.local.csr -newkey rsa:4096 -nodes -keyout my-nginx.mesh-external.svc.cluster.local.key -subj "/CN=my-nginx.mesh-external.svc.cluster.local/O=some organization" -config san.conf
    $ openssl x509 -req -sha256 -days 365 -CA example.com.crt -CAkey example.com.key -set_serial 0 -in my-nginx.mesh-external.svc.cluster.local.csr -out my-nginx.mesh-external.svc.cluster.local.crt -extfile san.conf -extensions v3_req
    {{< /text >}}

1.  Genera el certificado y la clave privada del cliente:

    {{< text bash >}}
    $ openssl req -out client.example.com.csr -newkey rsa:2048 -nodes -keyout client.example.com.key -subj "/CN=client.example.com/O=client organization"
    $ openssl x509 -req -sha256 -days 365 -CA example.com.crt -CAkey example.com.key -set_serial 1 -in client.example.com.csr -out client.example.com.crt
    {{< /text >}}

### Desplegar un servidor con TLS mutuo {#deploy-a-mutual-tls-server}

Para simular un servicio externo real que admita el protocolo TLS mutuo,
despliega un servidor [NGINX](https://www.nginx.com) en tu clúster de Kubernetes, pero ejecutándose fuera
del service mesh de Istio, es decir, en un namespace sin la inyección del proxy sidecar de Istio habilitada.

1.  Crea un namespace para representar los servicios fuera del mesh de Istio, llamado `mesh-external`. Ten en cuenta que el proxy sidecar
    no se inyectará automáticamente en los pods de este namespace, ya que la inyección automática de sidecar no se
    [habilitó](/es/docs/setup/additional-setup/sidecar-injection/#deploying-an-app) en él.

    {{< text bash >}}
    $ kubectl create namespace mesh-external
    {{< /text >}}

1. Crea [Secrets](https://kubernetes.io/docs/concepts/configuration/secret/) de Kubernetes para guardar los certificados del servidor y
   de la CA.

    {{< text bash >}}
    $ kubectl create -n mesh-external secret tls nginx-server-certs --key my-nginx.mesh-external.svc.cluster.local.key --cert my-nginx.mesh-external.svc.cluster.local.crt
    $ kubectl create -n mesh-external secret generic nginx-ca-certs --from-file=example.com.crt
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

        root /usr/share/nginx/html;
        index index.html;

        server_name my-nginx.mesh-external.svc.cluster.local;
        ssl_certificate /etc/nginx-server-certs/tls.crt;
        ssl_certificate_key /etc/nginx-server-certs/tls.key;
        ssl_client_certificate /etc/nginx-ca-certs/example.com.crt;
        ssl_verify_client on;
      }
    }
    EOF
    {{< /text >}}

1.  Crea un [ConfigMap](https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/) de Kubernetes
para guardar la configuración del servidor NGINX:

    {{< text bash >}}
    $ kubectl create configmap nginx-configmap -n mesh-external --from-file=nginx.conf=./nginx.conf
    {{< /text >}}

1.  Despliega el servidor NGINX:

    {{< text bash >}}
    $ kubectl apply -f - <<EOF
    apiVersion: v1
    kind: Service
    metadata:
      name: my-nginx
      namespace: mesh-external
      labels:
        run: my-nginx
      annotations:
        "networking.istio.io/exportTo": "." # simulate an external service by not exporting outside this namespace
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
      namespace: mesh-external
    spec:
      selector:
        matchLabels:
          run: my-nginx
      replicas: 1
      template:
        metadata:
          labels:
            run: my-nginx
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
            - name: nginx-ca-certs
              mountPath: /etc/nginx-ca-certs
              readOnly: true
          volumes:
          - name: nginx-config
            configMap:
              name: nginx-configmap
          - name: nginx-server-certs
            secret:
              secretName: nginx-server-certs
          - name: nginx-ca-certs
            secret:
              secretName: nginx-ca-certs
    EOF
    {{< /text >}}

### Configurar el cliente (pod curl) {#configure-the-client-curl-pod}

1.  Crea [Secrets](https://kubernetes.io/docs/concepts/configuration/secret/) de Kubernetes para guardar los certificados del cliente:

    {{< text bash >}}
    $ kubectl create secret generic client-credential --from-file=tls.key=client.example.com.key \
      --from-file=tls.crt=client.example.com.crt --from-file=ca.crt=example.com.crt
    {{< /text >}}

    El secreto **debe** crearse en el mismo namespace en el que está desplegado el pod cliente, `default` en este caso.

    {{< tip >}}
    {{< boilerplate crl-tip >}}
    {{< /tip >}}

1. Crea el `RBAC` necesario para asegurarte de que el secreto creado en el paso anterior sea accesible para el pod cliente, que en este caso es `curl`.

    {{< text bash >}}
    $ kubectl create role client-credential-role --resource=secret --verb=list
    $ kubectl create rolebinding client-credential-role-binding --role=client-credential-role --serviceaccount=default:curl
    {{< /text >}}

### Configurar la TLS origination con TLS mutuo para el tráfico de salida en el sidecar {#configure-mutual-tls-origination-for-egress-traffic-at-sidecar}

1.  Agrega un `ServiceEntry` para redirigir las solicitudes HTTP al puerto 443 y una `DestinationRule` para realizar la TLS origination con TLS mutuo:

    {{< text bash >}}
    $ kubectl apply -f - <<EOF
    apiVersion: networking.istio.io/v1
    kind: ServiceEntry
    metadata:
      name: originate-mtls-for-nginx
    spec:
      hosts:
      - my-nginx.mesh-external.svc.cluster.local
      ports:
      - number: 80
        name: http-port
        protocol: HTTP
        targetPort: 443
      - number: 443
        name: https-port
        protocol: HTTPS
      resolution: DNS
    ---
    apiVersion: networking.istio.io/v1
    kind: DestinationRule
    metadata:
      name: originate-mtls-for-nginx
    spec:
      workloadSelector:
        matchLabels:
          app: curl
      host: my-nginx.mesh-external.svc.cluster.local
      trafficPolicy:
        loadBalancer:
          simple: ROUND_ROBIN
        portLevelSettings:
        - port:
            number: 80
          tls:
            mode: MUTUAL
            credentialName: client-credential # this must match the secret created earlier to hold client certs, and works only when DR has a workloadSelector
            sni: my-nginx.mesh-external.svc.cluster.local
            # subjectAltNames: # can be enabled if the certificate was generated with SAN as specified in previous section
            # - my-nginx.mesh-external.svc.cluster.local
    EOF
    {{< /text >}}

    La `DestinationRule` anterior realizará la TLS origination con mTLS de las solicitudes HTTP en el puerto 80 y el `ServiceEntry`
    luego redirigirá las solicitudes del puerto 80 al puerto de destino 443.

    {{< boilerplate auto-san-validation >}}

1.  Verifica que la credencial se haya proporcionado al sidecar y esté activa.

    {{< text bash >}}
    $ istioctl proxy-config secret deploy/curl | grep client-credential
    kubernetes://client-credential            Cert Chain     ACTIVE     true           1                                          2024-06-04T12:15:20Z     2023-06-05T12:15:20Z
    kubernetes://client-credential-cacert     Cert Chain     ACTIVE     true           10792363984292733914                       2024-06-04T12:15:19Z     2023-06-05T12:15:19Z
    {{< /text >}}

1.  Envía una solicitud HTTP a `http://my-nginx.mesh-external.svc.cluster.local`:

    {{< text bash >}}
    $ kubectl exec "$(kubectl get pod -l app=curl -o jsonpath={.items..metadata.name})" -c curl -- curl -sS http://my-nginx.mesh-external.svc.cluster.local
    <!DOCTYPE html>
    <html>
    <head>
    <title>Welcome to nginx!</title>
    ...
    {{< /text >}}

1.  Revisa el registro del pod `curl` en busca de una línea que corresponda a nuestra solicitud.

    {{< text bash >}}
    $ kubectl logs -l app=curl -c istio-proxy | grep 'my-nginx.mesh-external.svc.cluster.local'
    {{< /text >}}

    Deberías ver una línea similar a la siguiente:

    {{< text plain>}}
    [2022-05-19T10:01:06.795Z] "GET / HTTP/1.1" 200 - via_upstream - "-" 0 615 1 0 "-" "curl/7.83.1-DEV" "96e8d8a7-92ce-9939-aa47-9f5f530a69fb" "my-nginx.mesh-external.svc.cluster.local:443" "10.107.176.65:443"
    {{< /text >}}

### Limpiar la configuración de TLS origination con TLS mutuo {#cleanup-the-mutual-tls-origination-configuration}

1.  Elimina los recursos de Kubernetes creados:

    {{< text bash >}}
    $ kubectl delete secret nginx-server-certs nginx-ca-certs -n mesh-external
    $ kubectl delete secret client-credential
    $ kubectl delete rolebinding client-credential-role-binding
    $ kubectl delete role client-credential-role
    $ kubectl delete configmap nginx-configmap -n mesh-external
    $ kubectl delete service my-nginx -n mesh-external
    $ kubectl delete deployment my-nginx -n mesh-external
    $ kubectl delete namespace mesh-external
    $ kubectl delete serviceentry originate-mtls-for-nginx
    $ kubectl delete destinationrule originate-mtls-for-nginx
    {{< /text >}}

1.  Elimina los certificados y las claves privadas:

    {{< text bash >}}
    $ rm example.com.crt example.com.key my-nginx.mesh-external.svc.cluster.local.crt my-nginx.mesh-external.svc.cluster.local.key my-nginx.mesh-external.svc.cluster.local.csr client.example.com.crt client.example.com.csr client.example.com.key
    {{< /text >}}

1.  Elimina los archivos de configuración generados que se usaron en este ejemplo:

    {{< text bash >}}
    $ rm ./nginx.conf
    {{< /text >}}

## Limpiar la configuración común {#cleanup-common-configuration}

Elimina el servicio y el deployment de `curl`:

{{< text bash >}}
$ kubectl delete service curl
$ kubectl delete deployment curl
{{< /text >}}
