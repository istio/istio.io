---
title: ISTIO-SECURITY-2026-011
subtitle: Boletín de Seguridad
description: Correcciones de seguridad de Istio para la denegación de servicio en istiod, la suplantación de identidad de workloads en modo ambient, la aplicación de políticas en modo ambient y el acceso a secretos en entornos multiclúster.
cves: []
cvss: "8.6"
vector: "CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:C/C:N/I:N/A:H"
releases: ["1.32.0 to 1.32.1", "1.31.0 to 1.31.5", "1.30.0 to 1.30.9"]
publishdate: 2026-12-17
keywords: [CVE]
skip_seealso: true
---

{{< security_bulletin >}}

## CVE

### CVE de Istio

- __[GHSA-9437-hqf7-89h4](https://github.com/istio/istio/security/advisories/GHSA-9437-hqf7-89h4)__ (puntuación CVSS 8.6, Alta): istiod conservaba en memoria cada valor de `ISTIO_VERSION` que reportaba un cliente xDS, incluso después de que el cliente se desconectara. Un cliente podía enviar valores únicos y muy grandes en conexiones repetidas hasta que istiod se quedara sin memoria. La solicitud no requiere credenciales en el puerto 15010 (y en el puerto 15012 basta con cualquier identidad de workload), y repetirla mantenía caído el control plane, interrumpiendo la distribución de la configuración, la emisión de certificados y los webhooks de inyección y validación en todo el mesh.
  Reportado por [Micah Nagel](https://github.com/mjnagel).
- __[GHSA-232f-jhpg-rvj4](https://github.com/istio/istio/security/advisories/GHSA-232f-jhpg-rvj4)__ (puntuación CVSS 8.2, Alta): ztunnel aceptaba entradas `SubjectAltName` que no están codificadas como valores primitivos específicos del contexto. Cuando Istio usa un firmante externo que copia los nombres alternativos del sujeto (SAN) de la CSR en el certificado emitido, un workload podía obtener un certificado con su identidad real más una segunda identidad oculta en un SAN mal codificado, y ztunnel autenticaba al peer como esa otra identidad. Es el equivalente en ztunnel de GHSA-jjv7-h974-mjch, que corrigió la misma brecha de análisis en istiod.
  Reportado por Dave Aitel, OpenAI Security Research.
- __[GHSA-6v6w-3mxm-pq9g](https://github.com/istio/istio/security/advisories/GHSA-6v6w-3mxm-pq9g)__ (puntuación CVSS 6.8, Moderada): En modo ambient, una `PeerAuthentication` o una `AuthorizationPolicy` escrita con un `selector: {}` vacío no se aplicaba, sin ningún aviso. Una política de todo el mesh o de todo un namespace escrita de esa forma perdía su efecto, por lo que no se exigía mTLS `STRICT` ni se aplicaban las reglas de autorización, y se aceptaba tráfico que esas políticas debían haber bloqueado.
  Reportado por [Hüseyin Tunay Çelik](https://github.com/Tunaycel).
- __[GHSA-5fmr-m6jq-h632](https://github.com/istio/istio/security/advisories/GHSA-5fmr-m6jq-h632)__ (puntuación CVSS 6.3, Moderada): En instalaciones multiclúster, un proxy autenticado por certificado, XFCC u OIDC podía declarar el `CLUSTER_ID` de otro clúster y recibir los secretos `kubernetes://` de ese clúster a través de SDS, eludiendo la corrección de GHSA-gf6w-6mxv-5fj4.

### Otras correcciones de seguridad de Istio

- Una brecha en [GHSA-2crx-44xc-8wq7](https://github.com/istio/istio/security/advisories/GHSA-2crx-44xc-8wq7) / CVE-2026-145367, publicada en [ISTIO-SECURITY-2026-010](/es/news/security/istio-security-2026-010): en las versiones de parche anteriores, ztunnel seguía sin aplicar, silenciosamente, una `AuthorizationPolicy` `DENY` que usara la condición `source.trustDomain`. Esta versión completa la corrección.
- istiod obtenía destinos `jwksUri` de `RequestAuthentication` que se resuelven a una dirección de loopback. istiod obtiene los JWKS del lado del servidor, por lo que un `jwksUri` de loopback podía alcanzar endpoints del pod de istiod que confían en los clientes de localhost, como los propios endpoints de depuración de istiod. Ahora las direcciones de loopback se bloquean por defecto.
  Reportado por Kai Martin (`kg3n`).
- El tamaño declarado por una entrada tar en un módulo WASM descargado se usaba como tamaño de asignación de memoria sin ningún límite, lo que permitía que un servidor de módulos hiciera fallar `istio-agent` o agotara su memoria.
- En modo ambient, un workload podía perder mTLS `STRICT` en todos los puertos cuando su `PeerAuthentication` tenía el modo de nivel superior sin definir y un puerto en `PERMISSIVE` o `DISABLE`, y la `PeerAuthentication` del namespace también tenía el modo sin definir, bajo una política `STRICT` de todo el mesh.

## ¿Estoy afectado?

- **Denegación de servicio:** Todas las instalaciones están potencialmente afectadas por `GHSA-9437-hqf7-89h4`.
- **Identidad de workload:** Estás potencialmente afectado por `GHSA-232f-jhpg-rvj4` si usas el modo ambient con un firmante externo que copia los nombres alternativos del sujeto de la CSR en el certificado emitido, como `istio-csr` con el CA Issuer de cert-manager.
- **Políticas en modo ambient:** Estás potencialmente afectado por `GHSA-6v6w-3mxm-pq9g` si alguno de tus recursos `PeerAuthentication` o `AuthorizationPolicy` aplicados por ztunnel está escrito con un `selector: {}` vacío. La corrección hace que estas políticas surtan efecto, así que revísalas antes de actualizar.
- **Secretos multiclúster:** Estás potencialmente afectado por `GHSA-5fmr-m6jq-h632` si ejecutas un mesh multiclúster en el que istiod es accesible desde otros clústeres, por ejemplo a través de un east-west gateway.

## Mitigación

- Para usuarios de Istio 1.32: actualiza a **1.32.2** o posterior.
- Para usuarios de Istio 1.31: actualiza a **1.31.6** o posterior.
- Para usuarios de Istio 1.30: actualiza a **1.30.10** o posterior.
- Consulta la información del aviso de cada GHSA indicado arriba para obtener más detalles sobre las vulnerabilidades y sus mitigaciones.
