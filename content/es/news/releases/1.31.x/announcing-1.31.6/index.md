---
title: Anuncio de Istio 1.31.6
linktitle: 1.31.6
subtitle: Versión de Parche
description: Parche de Istio 1.31.6.
publishdate: 2026-12-17
release: 1.31.6
aliases:
    - /news/announcing-1.31.6
---

Esta versión contiene correcciones de seguridad y correcciones de errores para mejorar la robustez. Estas notas de versión describen las diferencias entre Istio 1.31.5 e Istio 1.31.6.

{{< relnote >}}

## Actualización de seguridad

Para más información, consulta [ISTIO-SECURITY-2026-011](/es/news/security/istio-security-2026-011).

### CVE de Istio

- __[GHSA-9437-hqf7-89h4](https://github.com/istio/istio/security/advisories/GHSA-9437-hqf7-89h4)__ (puntuación CVSS 8.6, Alta): istiod conservaba en memoria cada valor de `ISTIO_VERSION` que reportaba un cliente xDS, incluso después de que el cliente se desconectara. Un cliente podía enviar valores únicos y muy grandes en conexiones repetidas hasta que istiod se quedara sin memoria. La solicitud no requiere credenciales en el puerto 15010 (y en el puerto 15012 basta con cualquier identidad de workload), y repetirla mantenía caído el control plane, interrumpiendo la distribución de la configuración, la emisión de certificados y los webhooks de inyección y validación en todo el mesh. Ahora istiod rechaza las conexiones xDS cuyo `ISTIO_VERSION` tenga más de 256 caracteres, limita la etiqueta `version` de la métrica `pilot_xds` a cadenas de versión plausibles y ya no hace seguimiento de las versiones sin clientes conectados. **Crédito**: Esta vulnerabilidad fue descubierta y reportada por [Micah Nagel](https://github.com/mjnagel).
- __[GHSA-232f-jhpg-rvj4](https://github.com/istio/istio/security/advisories/GHSA-232f-jhpg-rvj4)__ (puntuación CVSS 8.2, Alta): ztunnel aceptaba entradas `SubjectAltName` que no están codificadas como valores primitivos específicos del contexto. Cuando Istio usa un firmante externo que copia los nombres alternativos del sujeto (SAN) de la CSR en el certificado emitido, un workload podía obtener un certificado con su identidad real más una segunda identidad oculta en un SAN mal codificado, y ztunnel autenticaba al peer como esa otra identidad. Es el equivalente en ztunnel de GHSA-jjv7-h974-mjch, que corrigió la misma brecha de análisis en istiod. Ahora ztunnel solo acepta entradas SAN codificadas correctamente. **Crédito**: Esta vulnerabilidad fue descubierta y reportada por Dave Aitel, OpenAI Security Research.
- __[GHSA-6v6w-3mxm-pq9g](https://github.com/istio/istio/security/advisories/GHSA-6v6w-3mxm-pq9g)__ (puntuación CVSS 6.8, Moderada): En modo ambient, una `PeerAuthentication` o una `AuthorizationPolicy` escrita con un `selector: {}` vacío no se aplicaba, sin ningún aviso. Una política de todo el mesh o de todo un namespace escrita de esa forma perdía su efecto, por lo que no se exigía mTLS `STRICT` ni se aplicaban las reglas de autorización, y se aceptaba tráfico que esas políticas debían haber bloqueado. Ahora una política escrita con un `selector: {}` vacío se trata igual que una sin selector y se aplica a todo el namespace, o a todo el mesh si está en el namespace raíz. **Crédito**: Esta vulnerabilidad fue descubierta y reportada por [Hüseyin Tunay Çelik](https://github.com/Tunaycel).
- __[GHSA-5fmr-m6jq-h632](https://github.com/istio/istio/security/advisories/GHSA-5fmr-m6jq-h632)__ (puntuación CVSS 6.3, Moderada): En instalaciones multiclúster, un proxy autenticado por certificado, XFCC u OIDC podía declarar el `CLUSTER_ID` de otro clúster y recibir los secretos `kubernetes://` de ese clúster a través de SDS, eludiendo la corrección de GHSA-gf6w-6mxv-5fj4. Ahora istiod rechaza una conexión xDS cuyo `CLUSTER_ID` declarado no coincida con el clúster del cliente autenticado.

### Otras correcciones de seguridad de Istio

- **Corregida** una brecha en [GHSA-2crx-44xc-8wq7](https://github.com/istio/istio/security/advisories/GHSA-2crx-44xc-8wq7) / CVE-2026-145367, publicada en [ISTIO-SECURITY-2026-010](/es/news/security/istio-security-2026-010): en las versiones de parche anteriores, ztunnel seguía sin aplicar, silenciosamente, una `AuthorizationPolicy` `DENY` que usara la condición `source.trustDomain`. Esta versión completa la corrección.

- **Corregido** que istiod obtuviera destinos `jwksUri` de `RequestAuthentication` que se resuelven a una dirección de loopback. istiod obtiene los JWKS del lado del servidor, por lo que un `jwksUri` de loopback podía alcanzar endpoints del pod de istiod que confían en los clientes de localhost, como los propios endpoints de depuración de istiod. Ahora las direcciones de loopback se bloquean a nivel de dial por defecto; define `BLOCK_LOOPBACK_IN_JWKS_URIS=false` para restaurar el comportamiento anterior. Los rangos privados siguen siendo accesibles y pueden bloquearse con `BLOCKED_CIDRS_IN_JWKS_URIS`. **Crédito**: Este problema fue reportado por Kai Martin (`kg3n`).

- **Corregido** que el tamaño declarado por una entrada tar en un módulo WASM descargado se usara como tamaño de asignación de memoria sin ningún límite, lo que permitía que un servidor de módulos hiciera fallar `istio-agent` o agotara su memoria.

- **Corregido** un problema en modo ambient por el que un workload podía perder mTLS `STRICT` en todos los puertos cuando su `PeerAuthentication` tenía el modo de nivel superior sin definir y un puerto en `PERMISSIVE` o `DISABLE`, y la `PeerAuthentication` del namespace también tenía el modo sin definir, bajo una política `STRICT` de todo el mesh.

## Aviso de actualización

Antes de actualizar a 1.31.6:

- **Políticas en modo ambient:** los recursos `PeerAuthentication` y `AuthorizationPolicy` escritos con un `selector: {}` vacío antes se ignoraban y ahora se aplican. Revisa esas políticas antes de actualizar.
- **Políticas `DENY` en ztunnel:** ahora ztunnel aplica las reglas de `AuthorizationPolicy` `DENY` que incluyen atributos HTTP basándose solo en sus atributos de L4, lo que es más restrictivo de lo solicitado, por lo que el tráfico permitido antes de la actualización puede denegarse después de ella. El cambio surte efecto en cada nodo cuando se actualiza su ztunnel. Para aplicar los atributos HTTP tal como están escritos, vincula la política a un proxy de waypoint.
- **JWKS:** los destinos `jwksUri` que se resuelven a una dirección de loopback ahora se bloquean por defecto; define `BLOCK_LOOPBACK_IN_JWKS_URIS=false` para restaurar el comportamiento anterior.
- **Certificados en ztunnel:** ahora ztunnel rechaza los certificados de peers que no contienen exactamente un SAN de tipo URI válido. Si usas un firmante externo, antes de actualizar comprueba los certificados que emite.

## Cambios

- **Añadido** soporte para generar raíces autofirmadas ECDSA de la CA de Istio. Define `CITADEL_SELF_SIGNED_CA_ECC_CURVE` en Istiod como `P256` o `P384` para seleccionar la curva al generar una nueva clave raíz. RSA es el valor por defecto. Istiod reutiliza las claves raíz existentes al cargar o renovar una CA autofirmada.

- **Mejorado** ztunnel para que prefiera por defecto el intercambio de claves poscuántico híbrido `X25519MLKEM768`. Antes, las conexiones de ztunnel a ztunnel seguían eligiendo `X25519` salvo que se definiera `COMPLIANCE_POLICY=pqc`.

- **Corregido** que el controlador de despliegue de gateways gestionados se bloqueara en Kubernetes 1.36: un fallo al escribir la anotación con la versión del controlador ya no impide generar y aplicar el `Deployment` y el `Service` del gateway. ([Issue #61940](https://github.com/istio/istio/issues/61940))

- **Corregido** que se descartara el tráfico `hostPort` hacia los pods del mesh ambient en AWS EKS con Security Groups for Pods cuando `AMBIENT_ENABLE_AWS_BRANCH_ENI_PROBE` está habilitado. La regla de enrutamiento (ip rule) que `istio-cni` añade para los pods con branch ENI ahora solo coincide con el tráfico originado en el host, y se reemplazan las reglas que dejaron versiones anteriores.

- **Corregido** que ztunnel no arrancara con `<jemalloc>: Unsupported system page size` en nodos arm64 cuyo kernel usa páginas de 16K o 64K, como la Raspberry Pi 5. Ahora el ztunnel para arm64 se compila para páginas de 64K, por lo que funciona en kernels con páginas de 4K, 16K y 64K. ([Issue #2231](https://github.com/istio/ztunnel/issues/2231))

- **Corregido** un problema por el que istiod podía dejar de enviar configuración a los proxies durante una rotación intensa de endpoints o direcciones cuando `PILOT_ENABLE_EDS_DEBOUNCE` o `PILOT_ENABLE_WDS_DEBOUNCE` tiene el valor `false`. Cada una de esas actualizaciones iniciaba su propio push y, con una rotación sostenida, esos pushes se acumulaban en la cola de push, lo que aumentaba el uso de CPU y memoria de istiod y bloqueaba los pushes normales, de modo que los proxies conservaban una configuración obsoleta. Ahora las actualizaciones que llegan mientras hay un push en curso se combinan en el siguiente push. La nueva métrica `pilot_debounce_bypass_events` reporta cuántas actualizaciones incluyó cada uno de esos pushes.

- **Corregido** un problema por el que se añadía una variante después del digest en la etiqueta de una imagen, lo que producía una referencia no válida. ([Issue #63078](https://github.com/istio/istio/issues/63078))

- **Corregido** un problema por el que istiod conservaba una entrada vacía en el índice de endpoints para un `Service` eliminado.

- **Corregido** un problema por el que un `BackendTLSPolicy` con un `sectionName` sin resolver reportaba `Accepted=False` para el `Service` de destino, pero no para los recursos `Gateway` que enrutan hacia él. Ahora esos recursos `Gateway` reciben la misma condición de estado.

- **Corregido** un problema por el que los gateways con el proxy DNS habilitado (`ISTIO_META_ENABLE_DNS_SERVER`) recibían una tabla de nombres DNS vacía. La tabla de nombres se construye a partir de los listeners de egress del proxy, y el ámbito por defecto de los gateways no tiene ninguno, por lo que no se incluía ningún servicio. Ahora los gateways reciben todos los servicios visibles para ellos, igual que un sidecar con el ámbito por defecto.

- **Corregido** un problema por el que istiod podía conservar una lista desactualizada de recursos `Gateway` de Gateway API después de que cambiara un `Gateway` o de que istiod arrancara. Los gateways que se conectaban a ese istiod podían quedarse sin listeners, y sus secretos TLS se rechazaban con el mensaje "cross namespace secret reference requires ReferenceGrant", hasta que el `Gateway` volvía a cambiar o istiod se reiniciaba. ([Issue #63181](https://github.com/istio/istio/issues/63181))

- **Corregido** el estado obsoleto de `Gateway` y `ListenerSet` después de que una etiqueta de revisión pasara a otra revisión de istiod. ([Issue #62969](https://github.com/istio/istio/issues/62969))

- **Corregida** la disponibilidad prematura de la conexión durante el establecimiento de HBONE, que podía impedir que los reintentos `connect-failure` configurados gestionaran los rechazos de conexión durante los rollouts de workloads ambient. Define `ISTIO_META_ENABLE_HBONE_CONNECT_WAIT: "true"` en `proxyMetadata` para retrasar la disponibilidad de la conexión de la aplicación hasta que se acepte el CONNECT. Esta corrección admite HBONE simple en sidecars, waypoints e ingress gateways, y la originación nativa de doble HBONE en waypoints e ingress gateways. Las respuestas 4xx de CONNECT devuelven el mismo estado a los clientes HTTP sin reintentos, excepto CONNECT 401, que devuelve 403 y conserva 401 en los diagnósticos. Esta opción requiere un proxy compilado con las extensiones `envoy.transport_sockets.istio_hbone` y `envoy.upstreams.istio_hbone`. istiod ignora la opción, y registra una advertencia, para los proxies que no reportan ambas extensiones. ([Issue #58514](https://github.com/istio/istio/issues/58514))

- **Corregido** un problema por el que un `TCPRoute` o `TLSRoute` del mesh asociado a un `Service` de otro namespace se aplicaba a los sidecars de todos los namespaces, lo que podía hacer que el tráfico de clientes no relacionados hacia ese `Service` se descartara silenciosamente. Ahora esas rutas de consumidor solo se aplican a los sidecars del propio namespace de la ruta, igual que `HTTPRoute`. ([Issue #63251](https://github.com/istio/istio/issues/63251))

- **Corregido** un fallo de istiod (desreferencia de puntero nulo) cuando se añade, actualiza o elimina un clúster remoto con `PILOT_ENABLE_REMOTE_CREDENTIALS_CONTROLLER=false`.

- **Corregida** la aplicación en ztunnel de los recursos `AuthorizationPolicy` `DENY` que incluyen atributos HTTP. ztunnel no puede evaluar atributos HTTP, así que ahora aplica esas reglas basándose solo en sus atributos de L4, lo que es más restrictivo de lo solicitado. Antes, algunas de esas reglas no se aplicaban. El mensaje de estado de la política se actualizó para describir este comportamiento. ([Issue #61126](https://github.com/istio/istio/issues/61126))
