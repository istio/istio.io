---
title: ISTIO-SECURITY-2026-010
subtitle: Boletín de Seguridad
description: Correcciones de seguridad de Istio para la denegación de servicio en istiod, la suplantación de identidad de workloads, la omisión de autorización en modo ambient y problemas con anotaciones internas.
cves: [CVE-2026-145368, CVE-2026-145366, CVE-2026-145372, CVE-2026-145370, CVE-2026-145371, CVE-2026-145367, CVE-2026-145369]
cvss: "8.6"
vector: "CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:C/C:N/I:N/A:H"
releases: ["1.32.0", "1.31.0 to 1.31.4", "1.30.0 to 1.30.8"]
publishdate: 2026-12-02
keywords: [CVE]
skip_seealso: true
---

{{< security_bulletin >}}

## CVE

### CVE de Istio

- __[CVE-2026-145368](https://nvd.nist.gov/vuln/detail/CVE-2026-145368)__ / __[GHSA-r567-vfff-9c27](https://github.com/istio/istio/security/advisories/GHSA-r567-vfff-9c27)__ (puntuación CVSS 8.6, Alta): Un NACK de xDS para un tipo al que el stream nunca se había suscrito hacía que istiod desreferenciara un recurso observado nulo y finalizara su ejecución. La solicitud no requiere credenciales en el puerto 15010 (y en el puerto 15012 basta con cualquier identidad de workload), y repetirla mantenía caído el control plane, interrumpiendo la distribución de la configuración, la emisión de certificados y los webhooks de inyección y validación en todo el mesh.
  Reportado por [@ryu11235](https://github.com/ryu11235).
- __[CVE-2026-145366](https://nvd.nist.gov/vuln/detail/CVE-2026-145366)__ / __[GHSA-jjv7-h974-mjch](https://github.com/istio/istio/security/advisories/GHSA-jjv7-h974-mjch)__ (puntuación CVSS 8.2, Alta): Cuando Istio usaba un firmante externo que copia los nombres alternativos del sujeto (SAN) de la CSR en el certificado emitido, un workload podía obtener un certificado con su identidad real más una segunda identidad oculta en un SAN mal codificado. istiod autenticaba al workload como esa otra cuenta de servicio, lo que, según el RBAC de la cuenta, podía revelar a través de SDS la clave privada TLS de otro namespace y, en la disposición documentada de `istio-csr`, la clave de firma de la CA del mesh.
  Reportado por Dave Aitel, OpenAI Security Research.
- __[CVE-2026-145372](https://nvd.nist.gov/vuln/detail/CVE-2026-145372)__ / __[GHSA-vwc3-94w5-r373](https://github.com/istio/istio/security/advisories/GHSA-vwc3-94w5-r373)__ (puntuación CVSS 7.7, Alta): Cuando el soporte de la Gateway API de Kubernetes estaba deshabilitado (`PILOT_ENABLE_GATEWAY_API=false`), un usuario con permisos limitados a un namespace podía hacer que istiod entrara en un bucle de fallos, ya sea añadiendo la etiqueta `gateway.networking.k8s.io/gateway-name` a un pod de un workload del mesh o creando un `Gateway` de Istio cuyo `credentialName` de TLS hace referencia a un `Secret` de otro namespace.
  Reportado por [Marco Cadetg](https://github.com/domcyrus).
- __[CVE-2026-145370](https://nvd.nist.gov/vuln/detail/CVE-2026-145370)__ / __[GHSA-7vw6-2xxx-fch6](https://github.com/istio/istio/security/advisories/GHSA-7vw6-2xxx-fch6)__ (puntuación CVSS 7.7, Alta): istiod leía las respuestas de JWKS y de descubrimiento de OpenID sin límite de tamaño. Un principal con permiso para crear o actualizar una `RequestAuthentication` podía apuntar su `jwksUri` o su emisor a un endpoint que devolviera una respuesta arbitrariamente grande, haciendo que istiod fuera terminado por OOM (OOM-killed) e interrumpiendo la distribución de la configuración en todo el mesh.
  Reportado por [@Reload3d](https://github.com/Reload3d).
- __[CVE-2026-145371](https://nvd.nist.gov/vuln/detail/CVE-2026-145371)__ / __[GHSA-g435-phf9-7g5m](https://github.com/istio/istio/security/advisories/GHSA-g435-phf9-7g5m)__ (puntuación CVSS 7.7, Alta): Un usuario con permiso para crear un `ServiceEntry` en un namespace inscrito en un waypoint podía hacer fallar istiod con un `ServiceEntry` `DNS` o `DNS_ROUND_ROBIN` sin endpoints, provocando una denegación de servicio del control plane para todo el mesh.
  Reportado por [@Kuromesi](https://github.com/Kuromesi).
- __[CVE-2026-145367](https://nvd.nist.gov/vuln/detail/CVE-2026-145367)__ / __[GHSA-2crx-44xc-8wq7](https://github.com/istio/istio/security/advisories/GHSA-2crx-44xc-8wq7)__ (puntuación CVSS 6.8, Moderada): En modo ambient, ztunnel no aplicaba los campos `trustDomains` y `notTrustDomains` ni la condición `source.trustDomain` de una `AuthorizationPolicy`, y no expandía los alias de trust domain en `principals`, `notPrincipals` y la condición `source.principal`. Como resultado, una política `DENY` podía no aplicarse, y una política `ALLOW` podía admitir identidades que debía excluir. Los sidecars y los proxies de waypoint no se vieron afectados.
  Reportado por [Kadirhan Emre Memis](https://github.com/kassvl).
- __[CVE-2026-145369](https://nvd.nist.gov/vuln/detail/CVE-2026-145369)__ / __[GHSA-94hp-7c48-x2x3](https://github.com/istio/istio/security/advisories/GHSA-94hp-7c48-x2x3)__ (puntuación CVSS 6.4, Moderada): Los recursos de Istio podían llevar las anotaciones `internal.istio.io/gateway-semantics` e `internal.istio.io/service-account-name`, que están reservadas para uso interno y podían usarse para alterar el comportamiento de la validación o escalar privilegios. Ahora la validación las rechaza e istiod las ignora cuando las lee del clúster.
  Reportado por [Maoyi Xie](https://github.com/maoyixie).

### Otras correcciones de seguridad de Istio

- La ruta de suplantación de nodos de confianza de la CA de Istio (`CA_TRUSTED_NODE_ACCOUNTS`) aceptaba una identidad suplantada en cualquier trust domain de SPIFFE. Ahora solo se acepta el trust domain configurado para el mesh.
  Reportado por eric-owo.

## ¿Estoy afectado?

- **Denegación de servicio:** Todas las instalaciones están potencialmente afectadas por `GHSA-r567-vfff-9c27`. Estás potencialmente afectado por `GHSA-vwc3-94w5-r373` si configuras `PILOT_ENABLE_GATEWAY_API=false`, por `GHSA-7vw6-2xxx-fch6` si usuarios que no son de confianza pueden crear o actualizar recursos `RequestAuthentication`, y por `GHSA-g435-phf9-7g5m` si usas waypoints y usuarios que no son de confianza pueden crear recursos `ServiceEntry`.
- **Identidad de workload:** Estás potencialmente afectado por `GHSA-jjv7-h974-mjch` si usas un firmante externo que copia los nombres alternativos del sujeto de la CSR en el certificado emitido, como `istio-csr` con el CA Issuer de cert-manager.
- **Autorización en modo ambient:** Estás potencialmente afectado por `GHSA-2crx-44xc-8wq7` si tus recursos `AuthorizationPolicy` aplicados por ztunnel usan campos o condiciones de trust domain, o principals que dependen de alias de trust domain. La corrección cambia la forma en que estas políticas coinciden con el tráfico, así que revísalas antes de actualizar. Consulta el [anuncio de la versión 1.32.1](/es/news/releases/1.32.x/announcing-1.32.1).
- **Anotaciones internas:** Estás potencialmente afectado por `GHSA-94hp-7c48-x2x3` si usuarios que no son de confianza pueden crear recursos de Istio.

## Mitigación

- Para usuarios de Istio 1.32: actualiza a **1.32.1** o posterior.
- Para usuarios de Istio 1.31: actualiza a **1.31.5** o posterior.
- Para usuarios de Istio 1.30: actualiza a **1.30.9** o posterior.
- Consulta la información del aviso de cada GHSA indicado arriba para obtener más detalles sobre las vulnerabilidades y sus mitigaciones.
