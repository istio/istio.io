---
title: Announcing Istio 1.32.1
linktitle: 1.32.1
subtitle: Patch Release
description: Istio 1.32.1 patch release.
publishdate: 2026-12-02
release: 1.32.1
aliases:
    - /news/announcing-1.32.1
---

This release contains security fixes and bug fixes to improve robustness. This release note describes what's different between Istio 1.32.0 and 1.32.1.

{{< relnote >}}

## Security update

For more information, see [ISTIO-SECURITY-2026-010](/news/security/istio-security-2026-010).

### Istio CVEs

- __[CVE-2026-145368](https://nvd.nist.gov/vuln/detail/CVE-2026-145368)__ / __[GHSA-r567-vfff-9c27](https://github.com/istio/istio/security/advisories/GHSA-r567-vfff-9c27)__ (CVSS score 8.6, High): An xDS NACK for a type the stream had never subscribed to caused istiod to dereference a nil watched resource and exit. The request requires no credentials on port 15010 (or any workload identity on port 15012), and repeating it kept the control plane down, disrupting configuration distribution, certificate issuance, and the injection and validation webhooks mesh-wide. Both the state-of-the-world and delta ADS paths are fixed. **Credit**: This vulnerability was discovered and reported by [@ryu11235](https://github.com/ryu11235).
- __[CVE-2026-145366](https://nvd.nist.gov/vuln/detail/CVE-2026-145366)__ / __[GHSA-jjv7-h974-mjch](https://github.com/istio/istio/security/advisories/GHSA-jjv7-h974-mjch)__ (CVSS score 8.2, High): When Istio used an external signer that copies the CSR subject alternative names into the issued certificate, a workload could obtain a certificate carrying its real identity plus a second identity hidden in a mis-encoded SAN. istiod authenticated the workload as that other service account, which, depending on the account's RBAC, could disclose another namespace's TLS private key through SDS and, in the documented `istio-csr` layout, the mesh CA signing key. SAN parsing now accepts only correctly encoded entries, and istiod takes a peer certificate's identity only from the URI SANs of the verified certificate. **Credit**: This vulnerability was discovered and reported by Dave Aitel, OpenAI Security Research.
- __[CVE-2026-145372](https://nvd.nist.gov/vuln/detail/CVE-2026-145372)__ / __[GHSA-vwc3-94w5-r373](https://github.com/istio/istio/security/advisories/GHSA-vwc3-94w5-r373)__ (CVSS score 7.7, High): When Kubernetes Gateway API support was disabled (`PILOT_ENABLE_GATEWAY_API=false`), a user with namespace-scoped permissions could crash-loop istiod, either by adding the `gateway.networking.k8s.io/gateway-name` label to a mesh workload pod, or by creating an Istio `Gateway` whose TLS `credentialName` references a `Secret` in another namespace. The `InferencePool` `ExtProc` lookup is now skipped when the Gateway API controller is not initialized, and cross-namespace secret references are rejected. **Credit**: This vulnerability was discovered and reported by [Marco Cadetg](https://github.com/domcyrus).
- __[CVE-2026-145370](https://nvd.nist.gov/vuln/detail/CVE-2026-145370)__ / __[GHSA-7vw6-2xxx-fch6](https://github.com/istio/istio/security/advisories/GHSA-7vw6-2xxx-fch6)__ (CVSS score 7.7, High): istiod read JWKS and OpenID discovery responses without a size limit. A principal able to create or update a `RequestAuthentication` could point its `jwksUri` or issuer at an endpoint returning an arbitrarily large response, causing istiod to be OOM-killed and disrupting config distribution mesh-wide. istiod now rejects a JWKS or OpenID discovery response larger than `PILOT_JWKS_RESOLVER_MAX_RESPONSE_BYTES` (default 1 MiB). **Credit**: This vulnerability was discovered and reported by [@Reload3d](https://github.com/Reload3d).
- __[CVE-2026-145371](https://nvd.nist.gov/vuln/detail/CVE-2026-145371)__ / __[GHSA-g435-phf9-7g5m](https://github.com/istio/istio/security/advisories/GHSA-g435-phf9-7g5m)__ (CVSS score 7.7, High): A user able to create a `ServiceEntry` in a namespace enrolled in a waypoint could crash istiod with a `DNS` or `DNS_ROUND_ROBIN` `ServiceEntry` that has no endpoints, causing a denial of service of the control plane for the whole mesh. Such clusters are now skipped. **Credit**: This vulnerability was discovered and reported by [@Kuromesi](https://github.com/Kuromesi).
- __[CVE-2026-145367](https://nvd.nist.gov/vuln/detail/CVE-2026-145367)__ / __[GHSA-2crx-44xc-8wq7](https://github.com/istio/istio/security/advisories/GHSA-2crx-44xc-8wq7)__ (CVSS score 6.8, Moderate): In ambient mode, ztunnel did not enforce the `trustDomains` and `notTrustDomains` fields or the `source.trustDomain` condition of an `AuthorizationPolicy`, and did not expand trust domain aliases in `principals`, `notPrincipals` and the `source.principal` condition. As a result, a `DENY` policy could fail to apply, and an `ALLOW` policy could admit identities it was meant to exclude. Sidecars and waypoint proxies were not affected. ztunnel now enforces these restrictions, so `ALLOW` and `DENY` policies that use them can match more or less traffic than before. Where ztunnel cannot enforce a restriction as written, such as `principals` combined with `trustDomains` when the principals are wildcards or none belong to the trust domains, or a wildcard other than `*` or a single trailing one, `ALLOW` rules are omitted and `DENY` rules can deny more traffic than requested, including all traffic in their scope. Review these policies before upgrading and check their status afterwards. **Credit**: This vulnerability was discovered and reported by [Kadirhan Emre Memis](https://github.com/kassvl).
- __[CVE-2026-145369](https://nvd.nist.gov/vuln/detail/CVE-2026-145369)__ / __[GHSA-94hp-7c48-x2x3](https://github.com/istio/istio/security/advisories/GHSA-94hp-7c48-x2x3)__ (CVSS score 6.4, Moderate): Istio resources could carry the `internal.istio.io/gateway-semantics` and `internal.istio.io/service-account-name` annotations, which are reserved for internal use and could be used to alter validation behavior or escalate privileges. They are now rejected by validation and ignored by istiod when read from the cluster. Existing resources that already carry either annotation will fail validation the next time they are updated. **Credit**: This vulnerability was discovered and reported by [Maoyi Xie](https://github.com/maoyixie).

### Other Istio Security Fixes

- **Fixed** the Istio CA's trusted-node impersonation path (`CA_TRUSTED_NODE_ACCOUNTS`) accepting an impersonated identity in any SPIFFE trust domain instead of only the mesh's configured trust domain. **Credit**: This issue was reported by eric-owo.

## Upgrade Notice

Before upgrading to 1.32.1:

- **Ambient mode:** review `AuthorizationPolicy` resources that use trust domain fields or principals. They can match more or less traffic than before, including denying more. Check their status after upgrading.
- **JWKS:** responses larger than 1 MiB are rejected. If yours are larger, adjust `PILOT_JWKS_RESOLVER_MAX_RESPONSE_BYTES`.
- **Internal annotations:** remove `internal.istio.io/gateway-semantics` and `internal.istio.io/service-account-name` from your Istio resources.

## Changes

- **Updated** Gateway API version to `1.7.0` from `1.6.1`. In `v1.7.0`, the experimental `XBackend` resource replaced `spec.port.port` with `spec.port.number` and renamed the status `parents` field to `ancestors`. Istio now reads and writes the new fields.

- **Added** the experimental, default-disabled `AMBIENT_ENABLE_HOST_PROBE_LOCAL_ROUTE` CNI option for compatibility between ambient health probes and Cilium BPF host-routing configurations that bypass host netfilter on the probe-reply path. Probe replies must reach host kernel conntrack to reverse Istio's probe SNAT. The option installs exact local routes for the IPv4 and enabled IPv6 probe SNAT addresses, causing compatible Cilium datapaths to pass replies to the host stack. This requires FIB lookup and local-destination fallback. Cilium configurations using `ENABLE_SKIP_FIB` are not fixed by these routes alone. Sidecar probe handling is unchanged.

- **Added** `AMBIENT_RECONCILE_ENROLLMENT_INTERVAL` to the CNI agent (disabled by default). When set, the agent also periodically re-checks the network namespace of every enrolled pod, covering the drift no pod update reports: a namespace replaced without a pod IP change, and an add that never reached the agent. ([Issue #61182](https://github.com/istio/istio/issues/61182))

- **Fixed** waypoints being configured with the double HBONE resources even when `AMBIENT_ENABLE_MULTI_NETWORK` was disabled. ([Issue #61728](https://github.com/istio/istio/issues/61728))

- **Fixed** istiod to keep watching for its TLS certificate when none is found at startup and `PILOT_CERT_PROVIDER` does not match a known provider, so a certificate created shortly after by an external source like cert-manager `istio-csr` is picked up without requiring a restart, and the secure discovery service (port 15012) also becomes available once that happens. ([Issue #62309](https://github.com/istio/istio/issues/62309))

- **Fixed** an issue where ambient waypoints and gateways could keep sending requests over dead HBONE connections to pods that disappeared without closing the connection. HTTP/2 keepalive pings are now sent on these outbound connections. ([Issue #62334](https://github.com/istio/istio/issues/62334))

- **Fixed** sidecar injection producing an invalid `k8s.v1.cni.cncf.io/networks` annotation when the pod already has it set to an empty JSON list (`[]`). ([Issue #62653](https://github.com/istio/istio/issues/62653))

- **Fixed** an issue where, after an istiod restart in meshes with many `ServiceEntry` resources, clusters for `ServiceEntry` hosts with `resolution: DNS` could be missing from every proxy's configuration (requests failed with `503 cluster_not_found`) until an unrelated configuration change or proxy reconnect. ([Issue #62998](https://github.com/istio/istio/issues/62998))

- **Fixed** ambient pods staying outside the mesh after their network namespace was replaced. Such a pod keeps its UID, so it produces no add or delete event, while its redirection rules and its ztunnel proxy stay behind in the namespace that is gone. The pod then runs without traffic redirection and outside its own authorization policy for the rest of its life. The CNI agent now re-checks the namespace of an enrolled pod when its IPs change, which is the observable side of a replaced sandbox, and re-enrolls it on a mismatch. ([Issue #61182](https://github.com/istio/istio/issues/61182))

- **Fixed** `global.trustBundleName` not being applied to the `ClusterTrustBundle` name when `ENABLE_CLUSTER_TRUST_BUNDLE_API` was enabled. Injected workloads and ztunnel referenced a trust bundle that istiod did not create, causing their pods to fail to start.

- **Fixed** `istio-cni` with a CNI in chaining mode, such as Antrea, which copies the CNI config `istio-cni` writes. With `istioOwnedCNIConfig` enabled, `istio-cni` now follows a config chained in front of its own instead of keeping it unused until restart, so that CNI's network policies are enforced. Without `istioOwnedCNIConfig`, `istio-cni` again adds itself to a CNI config written ahead of the one it detected at startup, instead of only logging a warning while new pods skip the `istio-cni` plugin. `istio-cni` now raises a `close_write` event on CNI configs it rewrites, so such a CNI picks up the change, and does not rewrite a config that is already current, only correcting its file mode if needed. On uninstall, `istio-cni` is removed from any config that still lists it.

- **Fixed** an `istio-cni` node agent that is replaced while still shutting down, for example after a force delete, removing its replacement's plugin socket, ztunnel socket, host ipset and CNI config. No new ambient pod could start on the node until `istio-cni` was restarted, while the agent kept reporting Ready.

- **Fixed** transient `CERTIFICATE_VERIFY_FAILED` (`SAN matcher`) errors when a `Service`'s endpoints change to workloads with a different service account while a push is in progress. Istiod no longer sends endpoints whose identity is not yet allowed by the cluster's SAN list; the following push sends both together.

- **Fixed** the `istio-ca-crl` `ConfigMap` not being mounted into waypoints, Gateway API gateways and injected gateways, so a CRL configured for a plugged-in CA was not applied by those proxies. Sidecars already mounted it. ([Issue #63021](https://github.com/istio/istio/issues/63021))

- **Fixed** istiod repeatedly renaming a gateway `Service` port when several listener sets attach listeners with different names to the same port. Unrelated listener set changes no longer cause `Service` updates.

- **Fixed** premature connection readiness during HBONE establishment that could prevent configured `connect-failure` retries from handling connection refusals during ambient workload rollouts. Set `ISTIO_META_ENABLE_HBONE_CONNECT_WAIT: "true"` in `proxyMetadata` to delay application connection readiness until CONNECT acceptance. This fix supports single HBONE on sidecars, waypoints, and ingress gateways, and native double-HBONE origination on waypoints and ingress gateways. CONNECT 4xx responses return the same status to HTTP clients without retries, except CONNECT 401 returns 403 while retaining 401 in diagnostics. This setting requires a proxy built with the `envoy.transport_sockets.istio_hbone` and `envoy.upstreams.istio_hbone` extensions. istiod ignores the setting, and logs a warning, for proxies that do not report both extensions. ([Issue #58514](https://github.com/istio/istio/issues/58514))

- **Fixed** a case where CDS did not update when the auto-mTLS mode inferred for a headless `Service`, or a `Service` whose `DestinationRule` uses a `PASSTHROUGH` load balancer, changed. The mode depends on the endpoints in all clusters, so it can change when endpoints appear, disappear, or change TLS mode.

- **Fixed** the `InferencePool` ext_proc gRPC call sending the Envoy cluster name (`outbound|9002||<epp>.<ns>.svc.cluster.local`) as the `:authority` header. Endpoint pickers that validate `:authority` per RFC 9113 (for example HTTP/2 servers built on `h2`) rejected every request with `PROTOCOL_ERROR`, causing all requests through the pool to fail with 500. The gateway now sends the endpoint picker service FQDN.

- **Fixed** a race in ambient multicluster where, after a remote cluster's credentials were updated, istiod could keep building parts of that cluster's configuration from its previous state until restarted. As a result, a waypoint added afterwards could be missed, and traffic sent to a remote pod IP bypassed it.

- **Fixed** an issue where locality was not updated when a node's topology labels (`topology.kubernetes.io/region`, `topology.kubernetes.io/zone`, `topology.istio.io/subzone`) changed, or when a node was deleted and re-added with different labels. Endpoints for pods on the node (including those in manually managed `EndpointSlices` and `ServiceEntry` `workloadSelector` workloads) and the locality of sidecars running on the node now pick up the new locality without waiting for a reconnect or an unrelated update.

- **Fixed** the default registry for Istio release images and samples to use `docker.io/istio` and OCI Helm charts to use `ghcr.io/istio/release`, since `registry.istio.io/release` is being retired. Testing and development image registries are unchanged. ([Issue #61467](https://github.com/istio/istio/issues/61467))

- **Fixed** upstream mutual TLS connections dropping the `caCrl` (CRL) configured on a `DestinationRule`'s `ClientTLSSettings` when the proxy used metadata-provided client certificates (`ISTIO_META_TLS_CLIENT_CERT_CHAIN`/`TLS_CLIENT_ROOT_CERT`), silently skipping certificate revocation checks on those connections.

- **Fixed** a regression in waypoint tracing with OpenTelemetry and Datadog providers that attributed spans to the waypoint's proxy service-cluster name. Waypoint spans are again attributed to the destination service's fully qualified hostname. OpenTelemetry providers using `serviceAttributeEnrichment: OTEL_SEMANTIC_CONVENTIONS` retain their existing service naming behavior. ([Issue #62981](https://github.com/istio/istio/issues/62981))

- **Optimized** endpoint processing in istiod when pod labels change by rebuilding only the `EndpointSlices` containing the changed pod, reducing CPU usage and allocations for `Services` with large numbers of endpoints.
