---
title: Anuncio de Istio 1.31.5
linktitle: 1.31.5
subtitle: Versión de Parche
description: Parche de Istio 1.31.5.
publishdate: 2026-12-02
release: 1.31.5
aliases:
    - /news/announcing-1.31.5
---

Esta versión contiene correcciones de seguridad y correcciones de errores para mejorar la robustez. Estas notas de versión describen las diferencias entre Istio 1.31.4 e Istio 1.31.5.

{{< relnote >}}

## Actualización de seguridad

Para más información, consulta [ISTIO-SECURITY-2026-010](/es/news/security/istio-security-2026-010).

### CVE de Istio

- __[GHSA-r567-vfff-9c27](https://github.com/istio/istio/security/advisories/GHSA-r567-vfff-9c27)__ (puntuación CVSS 8.6, Alta): Un NACK de xDS para un tipo al que el stream nunca se había suscrito hacía que istiod desreferenciara un recurso observado nulo y finalizara su ejecución. La solicitud no requiere credenciales en el puerto 15010 (y en el puerto 15012 basta con cualquier identidad de workload), y repetirla mantenía caído el control plane, interrumpiendo la distribución de la configuración, la emisión de certificados y los webhooks de inyección y validación en toda la mesh. Se corrigen tanto la ruta state-of-the-world como la ruta delta de ADS. **Crédito**: Esta vulnerabilidad fue descubierta y reportada por [@ryu11235](https://github.com/ryu11235).
- __[GHSA-jjv7-h974-mjch](https://github.com/istio/istio/security/advisories/GHSA-jjv7-h974-mjch)__ (puntuación CVSS 8.2, Alta): Cuando Istio usaba un firmante externo que copia los nombres alternativos del sujeto (SAN) de la CSR en el certificado emitido, un workload podía obtener un certificado con su identidad real más una segunda identidad oculta en un SAN mal codificado. istiod autenticaba al workload como esa otra cuenta de servicio, lo que, según el RBAC de la cuenta, podía revelar a través de SDS la clave privada TLS de otro namespace y, en la disposición documentada de `istio-csr`, la clave de firma de la CA de la mesh. Ahora el análisis de SAN solo acepta entradas codificadas correctamente, e istiod toma la identidad del certificado de un peer únicamente de los SAN de tipo URI del certificado verificado. **Crédito**: Esta vulnerabilidad fue descubierta y reportada por Dave Aitel, OpenAI Security Research.
- __[GHSA-vwc3-94w5-r373](https://github.com/istio/istio/security/advisories/GHSA-vwc3-94w5-r373)__ (puntuación CVSS 7.7, Alta): Cuando el soporte de la Gateway API de Kubernetes estaba deshabilitado (`PILOT_ENABLE_GATEWAY_API=false`), un usuario con permisos limitados a un namespace podía hacer que istiod entrara en un bucle de fallos, ya sea añadiendo la etiqueta `gateway.networking.k8s.io/gateway-name` a un pod de un workload de la mesh o creando un `Gateway` de Istio cuyo `credentialName` de TLS hace referencia a un `Secret` de otro namespace. Ahora se omite la búsqueda de `ExtProc` de `InferencePool` cuando el controlador de Gateway API no está inicializado, y se rechazan las referencias a secretos entre namespaces. **Crédito**: Esta vulnerabilidad fue descubierta y reportada por [Marco Cadetg](https://github.com/domcyrus).
- __[GHSA-7vw6-2xxx-fch6](https://github.com/istio/istio/security/advisories/GHSA-7vw6-2xxx-fch6)__ (puntuación CVSS 7.7, Alta): istiod leía las respuestas de JWKS y de descubrimiento de OpenID sin límite de tamaño. Un principal con permiso para crear o actualizar una `RequestAuthentication` podía apuntar su `jwksUri` o su emisor a un endpoint que devolviera una respuesta arbitrariamente grande, haciendo que istiod fuera terminado por OOM (OOM-killed) e interrumpiendo la distribución de la configuración en toda la mesh. Ahora istiod rechaza las respuestas de JWKS o de descubrimiento de OpenID mayores que `PILOT_JWKS_RESOLVER_MAX_RESPONSE_BYTES` (1 MiB por defecto). **Crédito**: Esta vulnerabilidad fue descubierta y reportada por [@Reload3d](https://github.com/Reload3d).
- __[GHSA-g435-phf9-7g5m](https://github.com/istio/istio/security/advisories/GHSA-g435-phf9-7g5m)__ (puntuación CVSS 7.7, Alta): Un usuario con permiso para crear un `ServiceEntry` en un namespace inscrito en un waypoint podía hacer fallar istiod con un `ServiceEntry` `DNS` o `DNS_ROUND_ROBIN` sin endpoints, provocando una denegación de servicio del control plane para toda la mesh. Ahora se omiten esos clusters. **Crédito**: Esta vulnerabilidad fue descubierta y reportada por [@Kuromesi](https://github.com/Kuromesi).
- __[GHSA-2crx-44xc-8wq7](https://github.com/istio/istio/security/advisories/GHSA-2crx-44xc-8wq7)__ (puntuación CVSS 6.8, Moderada): En modo ambient, ztunnel no aplicaba los campos `trustDomains` y `notTrustDomains` ni la condición `source.trustDomain` de una `AuthorizationPolicy`, y no expandía los alias de trust domain en `principals`, `notPrincipals` y la condición `source.principal`. Como resultado, una política `DENY` podía no aplicarse, y una política `ALLOW` podía admitir identidades que debía excluir. Los sidecars y los proxies de waypoint no se vieron afectados. Ahora ztunnel aplica estas restricciones, por lo que las políticas `ALLOW` y `DENY` que las usan pueden coincidir con más o menos tráfico que antes. Cuando ztunnel no puede aplicar una restricción tal como está escrita, por ejemplo `principals` combinado con `trustDomains` cuando los principals son comodines o ninguno pertenece a los trust domains, o un comodín distinto de `*` o de un único comodín final, se omiten las reglas `ALLOW` y las reglas `DENY` pueden denegar más tráfico del solicitado, incluido todo el tráfico dentro de su ámbito. Revisa estas políticas antes de actualizar y comprueba su estado después. **Crédito**: Esta vulnerabilidad fue descubierta y reportada por [Kadirhan Emre Memis](https://github.com/kassvl).
- __[GHSA-94hp-7c48-x2x3](https://github.com/istio/istio/security/advisories/GHSA-94hp-7c48-x2x3)__ (puntuación CVSS 6.4, Moderada): Los recursos de Istio podían llevar las anotaciones `internal.istio.io/gateway-semantics` e `internal.istio.io/service-account-name`, que están reservadas para uso interno y podían usarse para alterar el comportamiento de la validación o escalar privilegios. Ahora la validación las rechaza e istiod las ignora cuando las lee del clúster. Los recursos existentes que ya lleven cualquiera de las dos anotaciones no superarán la validación la próxima vez que se actualicen. **Crédito**: Esta vulnerabilidad fue descubierta y reportada por [Maoyi Xie](https://github.com/maoyixie).

### Otras correcciones de seguridad de Istio

- **Corregido** que la ruta de suplantación de nodos de confianza de la CA de Istio (`CA_TRUSTED_NODE_ACCOUNTS`) aceptara una identidad suplantada en cualquier trust domain de SPIFFE en lugar de solo en el trust domain configurado para la mesh. **Crédito**: Este problema fue reportado por eric-owo.

## Aviso de actualización

Antes de actualizar a 1.31.5:

- **Modo ambient:** revisa los recursos `AuthorizationPolicy` que usan campos de trust domain o principals. Pueden coincidir con más o menos tráfico que antes, e incluso denegar más tráfico. Comprueba su estado después de actualizar.
- **JWKS:** se rechazan las respuestas mayores de 1 MiB. Si las tuyas son mayores, ajusta `PILOT_JWKS_RESOLVER_MAX_RESPONSE_BYTES`.
- **Anotaciones internas:** elimina `internal.istio.io/gateway-semantics` e `internal.istio.io/service-account-name` de tus recursos de Istio.

## Cambios

- **Añadida** la opción de CNI experimental `AMBIENT_ENABLE_HOST_PROBE_LOCAL_ROUTE`, deshabilitada por defecto, para la compatibilidad entre las sondas de salud de ambient y las configuraciones de host-routing BPF de Cilium que eluden el netfilter del host en la ruta de respuesta de las sondas. Las respuestas de las sondas deben llegar al conntrack del kernel del host para revertir el SNAT de sondas de Istio. La opción instala rutas locales exactas para las direcciones SNAT de sondas de IPv4 y, si está habilitado, de IPv6, haciendo que los datapaths de Cilium compatibles pasen las respuestas a la pila del host. Esto requiere la búsqueda en la FIB y el fallback a destino local. Las configuraciones de Cilium que usan `ENABLE_SKIP_FIB` no se corrigen solo con estas rutas. El manejo de sondas de los sidecars no cambia.

- **Añadido** `AMBIENT_RECONCILE_ENROLLMENT_INTERVAL` al agente de CNI (deshabilitado por defecto). Cuando se define, el agente también vuelve a comprobar periódicamente el namespace de red de cada pod inscrito, cubriendo la deriva que ninguna actualización de pod reporta: un namespace reemplazado sin cambio de IP del pod y un evento de alta que nunca llegó al agente. ([Issue #61182](https://github.com/istio/istio/issues/61182))

- **Corregido** un mensaje de estado incorrecto para los recursos `AuthorizationPolicy` `DENY` que solo tienen atributos HTTP en modo ambient. ztunnel no aplica estas políticas (se omiten las coincidencias vacías), por lo que ahora el estado indica que no tienen efecto y recomienda desplegar un proxy de waypoint con un `targetRef`. ([Issue #61126](https://github.com/istio/istio/issues/61126))

- **Corregido** que los waypoints se configuraran con los recursos de doble HBONE incluso cuando `AMBIENT_ENABLE_MULTI_NETWORK` estaba deshabilitado. ([Issue #61728](https://github.com/istio/istio/issues/61728))

- **Corregido** istiod para que siga esperando a que aparezca su certificado TLS cuando no encuentra ninguno al arrancar y `PILOT_CERT_PROVIDER` no coincide con un proveedor conocido, de modo que un certificado creado poco después por una fuente externa como `istio-csr` de cert-manager se detecta sin requerir un reinicio, y el servicio de descubrimiento seguro (puerto 15012) también pasa a estar disponible cuando eso ocurre. ([Issue #62309](https://github.com/istio/istio/issues/62309))

- **Corregido** un problema por el que los waypoints y gateways de ambient podían seguir enviando solicitudes por conexiones HBONE muertas a pods que desaparecieron sin cerrar la conexión. Ahora se envían pings de keepalive de HTTP/2 en estas conexiones salientes. ([Issue #62334](https://github.com/istio/istio/issues/62334))

- **Corregido** que la inyección del sidecar generara una anotación `k8s.v1.cni.cncf.io/networks` no válida cuando el pod ya la tiene definida como una lista JSON vacía (`[]`). ([Issue #62653](https://github.com/istio/istio/issues/62653))

- **Corregido** que los pods ambient quedaran fuera de la mesh después de que se reemplazara su namespace de red. Un pod así conserva su UID, por lo que no genera ningún evento de alta ni de baja, mientras que sus reglas de redirección y su proxy ztunnel quedan atrás en el namespace que ya no existe. Entonces el pod se ejecuta sin redirección de tráfico y fuera de su propia política de autorización durante el resto de su vida. Ahora el agente de CNI vuelve a comprobar el namespace de un pod inscrito cuando cambian sus IP, que es el efecto observable de un sandbox reemplazado, y lo vuelve a inscribir si no coinciden. ([Issue #61182](https://github.com/istio/istio/issues/61182))

- **Corregido** que `global.trustBundleName` no se aplicara al nombre del `ClusterTrustBundle` cuando `ENABLE_CLUSTER_TRUST_BUNDLE_API` estaba habilitado. Los workloads inyectados y ztunnel hacían referencia a un trust bundle que istiod no creaba, lo que impedía que sus pods arrancaran.

- **Corregido** `istio-cni` con un CNI en modo de encadenamiento, como Antrea, que copia la configuración CNI que escribe `istio-cni`. Con `istioOwnedCNIConfig` habilitado, `istio-cni` ahora sigue una configuración encadenada por delante de la suya en lugar de mantenerla sin usar hasta el reinicio, de modo que se aplican las políticas de red de ese CNI. Sin `istioOwnedCNIConfig`, `istio-cni` vuelve a añadirse a una configuración CNI escrita por delante de la que detectó al arrancar, en lugar de solo registrar una advertencia mientras los nuevos pods omiten el plugin `istio-cni`. Ahora `istio-cni` genera un evento `close_write` en las configuraciones CNI que reescribe, para que ese CNI detecte el cambio, y no reescribe una configuración que ya está actualizada; solo corrige su modo de archivo si es necesario. Al desinstalar, `istio-cni` se elimina de cualquier configuración que todavía lo incluya.

- **Corregido** que un agente de nodo `istio-cni` reemplazado mientras aún se estaba apagando, por ejemplo tras un borrado forzado, eliminara los recursos de su reemplazo: el socket del plugin, el socket de ztunnel, el ipset del host y la configuración CNI. Ningún pod ambient nuevo podía arrancar en el nodo hasta que se reiniciaba `istio-cni`, mientras el agente seguía reportando Ready.

- **Corregidos** los errores transitorios `CERTIFICATE_VERIFY_FAILED` (`SAN matcher`) cuando los endpoints de un `Service` cambian a workloads con una cuenta de servicio diferente mientras hay un push en curso. Istiod ya no envía endpoints cuya identidad aún no está permitida por la lista de SAN del cluster; el siguiente push envía ambos juntos.

- **Corregido** que el `ConfigMap` `istio-ca-crl` no se montara en los waypoints, los gateways de Gateway API y los gateways inyectados, por lo que esos proxies no aplicaban una CRL configurada para una CA conectada. Los sidecars ya lo montaban. ([Issue #63021](https://github.com/istio/istio/issues/63021))

- **Corregido** que istiod renombrara repetidamente un puerto del `Service` de un gateway cuando varios listener sets adjuntan listeners con nombres diferentes al mismo puerto. Los cambios no relacionados en listener sets ya no provocan actualizaciones del `Service`.

- **Corregido** un caso en el que CDS no se actualizaba cuando cambiaba el modo de auto-mTLS inferido para un `Service` headless, o para un `Service` cuya `DestinationRule` usa un balanceador de carga `PASSTHROUGH`. El modo depende de los endpoints de todos los clústeres, por lo que puede cambiar cuando los endpoints aparecen, desaparecen o cambian de modo TLS.

- **Corregido** que la llamada gRPC de ext_proc de `InferencePool` enviara el nombre del cluster de Envoy (`outbound|9002||<epp>.<ns>.svc.cluster.local`) como encabezado `:authority`. Los endpoint pickers que validan `:authority` según el RFC 9113 (por ejemplo, servidores HTTP/2 construidos sobre `h2`) rechazaban todas las solicitudes con `PROTOCOL_ERROR`, lo que hacía que todas las solicitudes a través del pool fallaran con 500. Ahora el gateway envía el FQDN del servicio de endpoint picker.

- **Corregida** una condición de carrera en ambient multiclúster por la que, tras actualizarse las credenciales de un clúster remoto, istiod podía seguir construyendo partes de la configuración de ese clúster a partir de su estado anterior hasta que se reiniciaba. Como resultado, un waypoint añadido después podía pasarse por alto, y el tráfico enviado a la IP de un pod remoto lo eludía.

- **Corregido** un problema por el que la localidad no se actualizaba cuando cambiaban las etiquetas de topología de un nodo (`topology.kubernetes.io/region`, `topology.kubernetes.io/zone`, `topology.istio.io/subzone`), o cuando un nodo se eliminaba y se volvía a añadir con etiquetas diferentes. Los endpoints de los pods del nodo (incluidos los de `EndpointSlices` gestionados manualmente y los workloads de `workloadSelector` de `ServiceEntry`) y la localidad de los sidecars que se ejecutan en el nodo ahora toman la nueva localidad sin esperar a una reconexión o a una actualización no relacionada.

- **Corregido** el registro por defecto de las imágenes de las versiones de Istio y de los ejemplos para que use `docker.io/istio`, y el de los charts de Helm OCI para que use `ghcr.io/istio/release`, ya que `registry.istio.io/release` se está retirando. Los registros de imágenes de pruebas y desarrollo no cambian. ([Issue #61467](https://github.com/istio/istio/issues/61467))

- **Corregido** que las conexiones upstream de TLS mutuo descartaran el `caCrl` (CRL) configurado en los `ClientTLSSettings` de una `DestinationRule` cuando el proxy usaba certificados de cliente proporcionados por metadatos (`ISTIO_META_TLS_CLIENT_CERT_CHAIN`/`TLS_CLIENT_ROOT_CERT`), omitiendo silenciosamente las comprobaciones de revocación de certificados en esas conexiones.

- **Corregida** una regresión en el trazado de waypoints con los proveedores de OpenTelemetry y Datadog que atribuía los spans al nombre de service-cluster del proxy del waypoint. Los spans del waypoint vuelven a atribuirse al nombre de host completamente cualificado del servicio de destino. Los proveedores de OpenTelemetry que usan `serviceAttributeEnrichment: OTEL_SEMANTIC_CONVENTIONS` conservan su comportamiento actual de nomenclatura de servicios. ([Issue #62981](https://github.com/istio/istio/issues/62981))

- **Optimizado** el procesamiento de endpoints en istiod cuando cambian las etiquetas de un pod, reconstruyendo solo los `EndpointSlices` que contienen el pod modificado, lo que reduce el uso de CPU y las asignaciones de memoria para `Services` con un gran número de endpoints.
