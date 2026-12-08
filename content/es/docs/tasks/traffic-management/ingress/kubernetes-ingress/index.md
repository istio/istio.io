---
title: Kubernetes Ingress
description: Describe cómo configurar un objeto Ingress de Kubernetes para exponer un servicio fuera del service mesh.
weight: 40
keywords: [traffic-management,ingress]
owner: istio/wg-networking-maintainers
test: yes
---

Esta tarea describe cómo configurar Istio para exponer un servicio fuera del clúster del service mesh usando el [recurso Ingress](https://kubernetes.io/docs/concepts/services-networking/ingress/) de Kubernetes.

{{< tip >}}
Se recomienda usar un [Gateway](/es/docs/tasks/traffic-management/ingress/ingress-control/) en lugar de Ingress
para aprovechar todas las funcionalidades que ofrece Istio, como sus completas capacidades de gestión de tráfico y de seguridad.
{{< /tip >}}

## Antes de empezar {#before-you-begin}

Sigue las instrucciones de las secciones [Antes de empezar](/es/docs/tasks/traffic-management/ingress/ingress-control/#before-you-begin) y [Determinación de la IP y los puertos de entrada](/es/docs/tasks/traffic-management/ingress/ingress-control/#determining-the-ingress-ip-and-ports) de la [tarea de ingress gateways](/es/docs/tasks/traffic-management/ingress/ingress-control/).

## Configurar la entrada con un recurso Ingress {#configuring-ingress-using-an-ingress-resource}

Un [recurso Ingress de Kubernetes](https://kubernetes.io/docs/concepts/services-networking/ingress/) expone rutas HTTP y HTTPS desde fuera del clúster hacia servicios dentro del clúster.

Veamos cómo puedes configurar un `Ingress` en el puerto 80 para el tráfico HTTP.

1.  Crea un recurso `Ingress` y una `IngressClass`:

    {{< text bash >}}
    $ kubectl apply -f - <<EOF
    apiVersion: networking.k8s.io/v1
    kind: IngressClass
    metadata:
      name: istio
    spec:
      controller: istio.io/ingress-controller
    ---
    apiVersion: networking.k8s.io/v1
    kind: Ingress
    metadata:
      name: ingress
    spec:
      ingressClassName: istio
      rules:
      - host: httpbin.example.com
        http:
          paths:
          - path: /status
            pathType: Prefix
            backend:
              service:
                name: httpbin
                port:
                  number: 8000
    EOF
    {{< /text >}}

    El recurso `IngressClass` identifica ante Kubernetes al controlador de gateway de Istio, y el valor `ingressClassName: istio` le indica a Kubernetes que el controlador de gateway de Istio debe gestionar el siguiente `Ingress`.

    Las versiones anteriores de la API de Ingress usaban la anotación `kubernetes.io/ingress.class` y, aunque todavía funciona, [está obsoleta en Kubernetes](https://kubernetes.io/docs/concepts/services-networking/ingress/#deprecated-annotation) desde hace tiempo.

1.  Accede al servicio _httpbin_ usando _curl_:

    {{< text bash >}}
    $ curl -s -I -HHost:httpbin.example.com "http://$INGRESS_HOST:$INGRESS_PORT/status/200"
    ...
    HTTP/1.1 200 OK
    ...
    server: istio-envoy
    ...
    {{< /text >}}

    Ten en cuenta que usas el flag `-H` para establecer la cabecera HTTP _Host_ en
    "httpbin.example.com". Esto es necesario porque el `Ingress` está configurado para gestionar "httpbin.example.com",
    pero en tu entorno de prueba no tienes un registro DNS para ese host y simplemente estás enviando la solicitud a la IP de entrada.

1.  Accede a cualquier otra URL que no se haya expuesto explícitamente. Deberías ver un error HTTP 404:

    {{< text bash >}}
    $ curl -s -I -HHost:httpbin.example.com "http://$INGRESS_HOST:$INGRESS_PORT/headers"
    HTTP/1.1 404 Not Found
    ...
    {{< /text >}}

## Próximos pasos {#next-steps}

### TLS

`Ingress` admite [especificar la configuración de TLS](https://kubernetes.io/docs/concepts/services-networking/ingress/#tls). Istio lo admite, pero el `Secret` referenciado debe existir en el namespace del deployment `istio-ingressgateway` (normalmente `istio-system`). Puedes usar [cert-manager](/es/docs/ops/integrations/certmanager/) para generar estos certificados.

### Especificar el tipo de ruta {#specifying-path-type}

Por defecto, Istio tratará las rutas como coincidencias exactas, a menos que terminen en `/*` o `.*`, en cuyo caso se convertirán en coincidencias de prefijo. No se admiten otras expresiones regulares.

En Kubernetes 1.18 se agregó un nuevo campo, `pathType`, que permite declarar explícitamente una ruta como `Exact` o `Prefix`.

## Limpieza {#cleanup}

Elimina las configuraciones de `IngressClass` e `Ingress`, y detén el servicio [httpbin]({{< github_tree >}}/samples/httpbin):

{{< text bash >}}
$ kubectl delete ingress ingress
$ kubectl delete ingressclass istio
$ kubectl delete --ignore-not-found=true -f @samples/httpbin/httpbin.yaml@
{{< /text >}}
