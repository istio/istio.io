---
title: cert-manager
description: Información sobre cómo integrarse con cert-manager.
weight: 26
keywords: [integration,cert-manager]
aliases:
  - /docs/tasks/traffic-management/ingress/ingress-certmgr/
  - /docs/examples/advanced-gateways/ingress-certmgr/
owner: istio/wg-environments-maintainers
test: no
---

[cert-manager](https://cert-manager.io/) es una herramienta que automatiza la gestión de certificados.
Se puede integrar con los gateways de Istio para gestionar certificados TLS.

## Configuración {#configuration}

Consulta la [documentación de instalación de cert-manager](https://cert-manager.io/docs/installation/kubernetes/)
para empezar. No se necesitan cambios especiales para que funcione con Istio.

## Uso {#usage}

### Gateway de Istio {#istio-gateway}

cert-manager se puede usar para escribir un secreto en Kubernetes, al que luego puede hacer referencia un Gateway.

1. Para empezar, configura un recurso `Issuer` siguiendo la [documentación de emisores de cert-manager](https://cert-manager.io/docs/configuration/). Los `Issuer` son recursos de Kubernetes que representan autoridades de certificación (CA) capaces de generar certificados firmados al atender solicitudes de firma de certificados. Por ejemplo, un `Issuer` puede tener este aspecto:

    {{< text yaml >}}
    apiVersion: cert-manager.io/v1
    kind: Issuer
    metadata:
      name: ca-issuer
      namespace: istio-system
    spec:
      ca:
        secretName: ca-key-pair
    {{< /text >}}

    {{< tip >}}
    Para un tipo de emisor habitual, ACME, se crean un pod y un servicio que responden a las solicitudes de desafío para verificar que el cliente es el propietario del dominio. Para responder a esos desafíos, un endpoint en `http://<YOUR_DOMAIN>/.well-known/acme-challenge/<TOKEN>` deberá ser accesible. Esa configuración puede depender de la implementación.
    {{< /tip >}}

1. A continuación, configura un recurso `Certificate` siguiendo la
[documentación de cert-manager](https://cert-manager.io/docs/usage/certificate/).
El `Certificate` debe crearse en el mismo namespace que el despliegue `istio-ingressgateway`.
Por ejemplo, un `Certificate` puede tener este aspecto:

    {{< text yaml >}}
    apiVersion: cert-manager.io/v1
    kind: Certificate
    metadata:
      name: ingress-cert
      namespace: istio-system
    spec:
      secretName: ingress-cert
      commonName: my.example.com
      dnsNames:
      - my.example.com
      ...
    {{< /text >}}

1. Una vez creado el certificado, deberías ver el secreto creado en el namespace `istio-system`.
  Luego puedes hacer referencia a él en la configuración `tls` de un Gateway, en `credentialName`:

    {{< text yaml >}}
    apiVersion: networking.istio.io/v1
    kind: Gateway
    metadata:
      name: gateway
    spec:
      selector:
        istio: ingressgateway
      servers:
      - port:
          number: 443
          name: https
          protocol: HTTPS
        tls:
          mode: SIMPLE
          credentialName: ingress-cert # This should match the Certificate secretName
        hosts:
        - my.example.com # This should match a DNS name in the Certificate
    {{< /text >}}

### Ingress de Kubernetes {#kubernetes-ingress}

cert-manager ofrece integración directa con Kubernetes Ingress mediante la configuración de una
[anotación en el objeto Ingress](https://cert-manager.io/docs/usage/ingress/).
Si se usa este método, el Ingress debe estar en el mismo namespace que el
despliegue `istio-ingressgateway`, ya que los secretos solo se leen dentro del mismo namespace.

Como alternativa, se puede crear un `Certificate` como se describe en [Gateway de Istio](#istio-gateway)
y luego hacer referencia a él en el objeto `Ingress`:

{{< text yaml >}}
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: ingress
  annotations:
    kubernetes.io/ingress.class: istio
spec:
  rules:
  - host: my.example.com
    http: ...
  tls:
  - hosts:
    - my.example.com # This should match a DNS name in the Certificate
    secretName: ingress-cert # This should match the Certificate secretName
{{< /text >}}
