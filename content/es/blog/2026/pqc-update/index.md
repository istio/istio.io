---
title: "Actualización de Istio sobre PQC"
description: Análisis del reciente aviso de la NSA sobre criptografía poscuántica y sus implicaciones para Istio.
publishdate: 2026-12-09
attribution: "Jackie Maertens, Mitch Connors y Francisco Herrera en nombre del Istio PSWG, el Steering Committee y el Technical Oversight Committee"
keywords: [istio, post-quantum cryptography]
---

El Istio Product Security Working Group (PSWG), el Steering Committee y el Technical Oversight Committee quieren reconocer y analizar el reciente [aviso de la NSA](https://media.defense.gov/2026/Dec/01/2004039413/-1/-1/0/CSA_Immediate_Actions_Push_Toward_PQC.PDF) que recomienda la adopción inmediata de la criptografía poscuántica.

## Resumen

Istio 1.32+ admite de forma predeterminada la curva híbrida recomendada por la NSA en todas las conexiones TLS. En versiones anteriores (1.26+), puedes añadirla a los ingress y egress gateways configurando `meshConfig.tlsDefaults.ecdhCurves`.
El mTLS de la mesh no tiene una opción de curva, por lo que eliminar las curvas clásicas independientes del tráfico de la mesh requiere la [política de cumplimiento PQC](/docs/reference/commands/pilot-discovery/#compliance-policy), que puede romper clientes que no son de Istio.

## ¿Cómo afecta esto a Istio?

Istio depende de la criptografía para mantener la confidencialidad del tráfico y garantizar que las conexiones y las solicitudes provienen de participantes legítimos. Según el aviso, los algoritmos de curva elíptica de 256 bits como `P-256`, `X25519` y `Ed25519` deben considerarse debilitados. `RSA 3072` y `P-384` son aceptables como paso intermedio, y los algoritmos poscuánticos `ML-KEM` y `ML-DSA` son el objetivo. Esto no es evidencia de que la criptografía actual de Istio haya sido explotada, pero el tráfico grabado hoy podría descifrarse más adelante.

Los flujos criptográficos relevantes de Istio se agrupan en las categorías de intercambio de claves, firmas y certificados:
- *Conexiones TLS entre servicios, de gateway y del control plane:* Un atacante podría grabar el tráfico protegido por un intercambio de claves vulnerable a la computación cuántica y descifrarlo más adelante, exponiendo solicitudes, respuestas y credenciales sensibles.
- *Autenticación basada en certificados:* Un atacante podría romper las claves de firma relacionadas con los certificados y suplantar workloads, gateways o endpoints del control plane. Comprometer una clave de firma de la CA también podría permitir la falsificación de certificados.
- *Autenticación de workloads para obtener certificados:* Los tokens de service account de Kubernetes falsificados podrían socavar la autenticación ante la CA de Istiod y, potencialmente, permitir la emisión no autorizada de certificados de workload.
- *Autenticación de solicitudes basada en JWT:* Los tokens falsificados podrían suplantar a usuarios o servicios y, potencialmente, obtener acceso allí donde las políticas de autorización confíen en sus identidades o claims. Esto afecta a los despliegues que usan autenticación de solicitudes JWT.

Para reforzar los flujos criptográficos de Istio, los usuarios deben proteger el tráfico y las identidades con criptografía poscuántica.

## ¿Qué pasos deberían seguir los usuarios de Istio para proteger su mesh con PQC?

Recomendamos un proceso de tres pasos para proteger tu mesh: empezar añadiendo PQC a tus capacidades TLS, después eliminar el soporte de algunas curvas clásicas y, por último, migrar las firmas y los certificados a PQC.

### 1. Añadir soporte para el intercambio de claves TLS aprobado (inmediato)

Puedes añadir soporte para el intercambio de claves TLS híbrido aprobado X25519MLKEM768 en todos los componentes de Istio actualizando a Istio 1.32+. Las versiones anteriores pueden añadir soporte para X25519MLKEM768 en sus egress e ingress gateways incluyéndolo en la lista `tlsDefaults.ecdhCurves` [(documentación aquí)](/es/docs/reference/config/istio.mesh.v1alpha1/#MeshConfig-TLSConfig-ecdh_curves).

### 2. Eliminar el soporte para el intercambio de claves TLS debilitado (antes de enero de 2027)

Para eliminar el soporte del intercambio de claves TLS P-256 y X25519, recomendamos configurar `tlsDefaults.ecdhCurves` [(documentación aquí)](/es/docs/reference/config/istio.mesh.v1alpha1/#MeshConfig-TLSConfig-ecdh_curves) con `[X25519MLKEM768, P-384]`.
Ten en cuenta que eliminar el soporte de P-256 y X25519 puede romper las conexiones de sistemas más antiguos a los ingress y egress gateways de Istio. El mTLS de la mesh (sidecars, waypoints y ztunnel) no tiene una opción de curva. La única forma de eliminar allí las curvas clásicas es la [política de cumplimiento PQC](/docs/reference/commands/pilot-discovery/#compliance-policy), configurada en istiod, los sidecars y ztunnel. En istiod se aplica a todos los proxies que configura, incluidos los ingress y egress gateways, por lo que anula la configuración `ecdhCurves` anterior y los gateways solo aceptarán X25519MLKEM768.

### 3. Migrar las firmas y los certificados a curvas aprobadas (antes de marzo de 2027)

Las instalaciones seguras de Istio siempre deben usar una CA aportada por el usuario o un plugin, en lugar de la CA autofirmada que Istio instala de forma predeterminada con fines de demostración. Si aún no lo has hecho, rota tu raíz de confianza a un
certificado P-384. A continuación, usa `meshConfig` para actualizar las curvas de generación de certificados de Envoy:

{{< text yaml >}}
meshConfig:
  defaultConfig:
    proxyMetadata:
      ECC_SIGNATURE_ALGORITHM: "ECDSA"
      ECC_CURVE: "P384"
{{< /text >}}

Busca el soporte de certificados P-384 en una próxima versión de istio/ztunnel.

## ¿Qué componentes y dependencias de Istio usan las curvas afectadas?

### Intercambio de claves TLS

- *Control plane (Istiod):* Istiod acepta los grupos de intercambio de claves predeterminados de Go en sus servidores TLS ([xDS]({{< github_blob >}}/pilot/pkg/bootstrap/server.go#L821-L839), [webhooks]({{< github_blob >}}/pilot/pkg/bootstrap/webhook.go#L55-L64)). Desde Go 1.24, esos valores predeterminados [incluyen el intercambio de claves poscuántico híbrido `X25519MLKEM768`](https://pkg.go.dev/crypto/tls#Config), junto con curvas clásicas para los clientes que no lo admiten. Por lo tanto, el híbrido está disponible desde el primer momento, pero no es obligatorio. Ten en cuenta que las [políticas de cumplimiento]({{< github_blob >}}/pkg/model/fips.go#L53-L80) `fips-140-2` y `fips-140-3` restringen Istiod a curvas clásicas.
- *Gateways y originación de TLS hacia servicios externos:* Configura `meshConfig.tlsDefaults.ecdhCurves`, o `tls.ecdhCurves` en un servidor de Gateway, con `X25519MLKEM768` primero, seguido de curvas clásicas como `P-384` para los clientes que aún no lo admiten. Para los recursos de Kubernetes Gateway API, usa la configuración global de la mesh `meshConfig.tlsDefaults.ecdhCurves`; todavía no hay una opción por gateway.
- *mTLS de la mesh (sidecar y ambient):* Hoy no existe una opción de curva para el mTLS de la mesh. La única opción es la variable de entorno experimental [`COMPLIANCE_POLICY=pqc`](/docs/reference/commands/pilot-discovery/#compliance-policy), configurada en Istiod, los sidecars y ztunnel. Impone TLS 1.3 con intercambio de claves únicamente `X25519MLKEM768`, sin alternativa, por lo que cualquier par que no lo admita no podrá conectarse. No cambia los tipos de clave de los certificados. Pruébala con cuidado antes de habilitarla.
- Independientemente de la configuración del intercambio de claves, usa `PeerAuthentication` en modo `STRICT` siempre que sea posible para que no se envíe tráfico de la mesh en texto plano.

### Certificados

- *CA raíz:* Usa una CA conectada (plug-in CA, `cacerts`) con una clave `P-384` o `RSA 3072+`. Para la CA autofirmada integrada, `CITADEL_SELF_SIGNED_CA_RSA_KEY_SIZE=3072` se aplica solo a las raíces recién creadas. Cambiar la raíz de una mesh en ejecución es una rotación de raíz y debe planificarse para evitar tiempo de inactividad.
- *Certificados de workload (sidecars):* El valor predeterminado es `RSA 2048`. Configura `ECC_SIGNATURE_ALGORITHM=ECDSA` y `ECC_CURVE=P384` en los metadatos del proxy.
- *Certificados de workload (ambient):* ztunnel usa hoy `P-256`. Se ha integrado una opción `P-384` (`ECC_CURVE=P384`) que estará disponible en una próxima versión.
- Las firmas poscuánticas (`ML-DSA`) aún no son compatibles con los certificados de Istio.

### Fuera de Istio

- *Tokens de service account:* Consulta con tu proveedor de Kubernetes qué clave firma los tokens de service account en tu clúster.
- *Autenticación de solicitudes JWT:* Comprueba qué algoritmos de firma y tamaños de clave usa tu proveedor de identidad.

## ¿Qué acciones está llevando a cabo el proyecto Istio?

El proyecto Istio trabaja con mantenedores, contribuidores y la comunidad del ecosistema en general para reforzar las protecciones criptográficas y dar a los usuarios más control sobre su configuración de seguridad:
- Estamos evaluando convertir el intercambio de claves poscuántico híbrido en el valor predeterminado preferido para el mTLS de la mesh y los gateways, con alternativa clásica para que los pares existentes sigan funcionando.
- Estamos añadiendo opciones `P-384` para los certificados de workload en ambient en [`istio/ztunnel#2297`](https://github.com/istio/ztunnel/pull/2297) (integrado) y para la CA autofirmada integrada en [`istio/istio#63165`](https://github.com/istio/istio/pull/63165) (integrado, disponible en 1.31.6 y 1.32.2).
- Estamos estudiando simplificar la configuración, de modo que pasar a ajustes más robustos no requiera muchas opciones independientes.
- Estamos siguiendo el trabajo relacionado en Go: un perfil CNSA 2.0 ([`golang/go#79406`](https://github.com/golang/go/issues/79406)) y el refuerzo del intercambio de claves ([`golang/go#83640`](https://github.com/golang/go/issues/83640), [`golang/go#83641`](https://github.com/golang/go/issues/83641)).

Sigue el repositorio de Istio en GitHub y las notas de las versiones para estar al tanto de las novedades.
