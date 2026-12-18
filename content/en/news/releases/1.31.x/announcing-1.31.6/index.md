---
title: Announcing Istio 1.31.6
linktitle: 1.31.6
subtitle: Patch Release
description: Istio 1.31.6 patch release.
publishdate: 2026-12-17
release: 1.31.6
aliases:
    - /news/announcing-1.31.6
---

This release contains security fixes and bug fixes to improve robustness. This release note describes what's different between Istio 1.31.5 and 1.31.6.

{{< relnote >}}

## Security update

For more information, see [ISTIO-SECURITY-2026-011](/news/security/istio-security-2026-011).

### Istio CVEs

- __[GHSA-9437-hqf7-89h4](https://github.com/istio/istio/security/advisories/GHSA-9437-hqf7-89h4)__ (CVSS score 8.6, High): istiod kept every `ISTIO_VERSION` value reported by an xDS client in memory, even after the client disconnected. A client could send very large, unique values on repeated connections until istiod ran out of memory. The request requires no credentials on port 15010 (or any workload identity on port 15012), and repeating it kept the control plane down, disrupting configuration distribution, certificate issuance, and the injection and validation webhooks mesh-wide. istiod now rejects xDS connections whose `ISTIO_VERSION` is longer than 256 characters, limits the `version` label of the `pilot_xds` metric to plausible version strings, and no longer tracks versions with no connected clients. **Credit**: This vulnerability was discovered and reported by [Micah Nagel](https://github.com/mjnagel).
- __[GHSA-232f-jhpg-rvj4](https://github.com/istio/istio/security/advisories/GHSA-232f-jhpg-rvj4)__ (CVSS score 8.2, High): ztunnel accepted `SubjectAltName` entries that are not encoded as context-specific primitive values. When Istio uses an external signer that copies the CSR subject alternative names into the issued certificate, a workload could obtain a certificate carrying its real identity plus a second identity hidden in a mis-encoded SAN, and ztunnel authenticated the peer as that other identity. This is the ztunnel counterpart of GHSA-jjv7-h974-mjch, which fixed the same parsing gap in istiod. ztunnel now accepts only correctly encoded SAN entries. **Credit**: This vulnerability was discovered and reported by Dave Aitel, OpenAI Security Research.
- __[GHSA-6v6w-3mxm-pq9g](https://github.com/istio/istio/security/advisories/GHSA-6v6w-3mxm-pq9g)__ (CVSS score 6.8, Moderate): In ambient mode, a `PeerAuthentication` or `AuthorizationPolicy` written with an empty `selector: {}` was silently not enforced. A mesh-wide or namespace-wide policy written that way lost its effect, so `STRICT` mTLS was not required and authorization rules were not applied, and traffic those policies should have blocked was accepted. A policy written with an empty `selector: {}` is now treated the same as one with no selector, applying to the whole namespace, or the whole mesh in the root namespace. **Credit**: This vulnerability was discovered and reported by [Hüseyin Tunay Çelik](https://github.com/Tunaycel).
- __[GHSA-5fmr-m6jq-h632](https://github.com/istio/istio/security/advisories/GHSA-5fmr-m6jq-h632)__ (CVSS score 6.3, Moderate): In multicluster installations, a certificate, XFCC or OIDC authenticated proxy could claim another cluster's `CLUSTER_ID` and receive that cluster's `kubernetes://` secrets over SDS, bypassing the fix for GHSA-gf6w-6mxv-5fj4. istiod now rejects an xDS connection whose claimed `CLUSTER_ID` does not match the authenticated caller's cluster.

### Other Istio Security Fixes

- **Fixed** a gap in [GHSA-2crx-44xc-8wq7](https://github.com/istio/istio/security/advisories/GHSA-2crx-44xc-8wq7) / CVE-2026-145367, published in [ISTIO-SECURITY-2026-010](/news/security/istio-security-2026-010): a `DENY` `AuthorizationPolicy` using the `source.trustDomain` condition was still silently unenforced by ztunnel in the previous patch releases. This release completes the fix.

- **Fixed** istiod fetching `RequestAuthentication` `jwksUri` targets that resolve to a loopback address. istiod fetches JWKS server-side, so a loopback `jwksUri` could reach endpoints on the istiod pod that trust localhost callers, such as istiod's own debug endpoints. Loopback addresses are now blocked at the dial level by default; set `BLOCK_LOOPBACK_IN_JWKS_URIS=false` to restore the previous behavior. Private ranges remain reachable and can be blocked with `BLOCKED_CIDRS_IN_JWKS_URIS`. **Credit**: This issue was reported by Kai Martin (`kg3n`).
- **Fixed** the size declared by a tar entry in a fetched WASM module being used as an allocation size without being bounded, which let a module server crash or exhaust the memory of `istio-agent`.
- **Fixed** an issue in ambient mode where a workload could lose `STRICT` mTLS on all ports when its `PeerAuthentication` had an unset top-level mode and a `PERMISSIVE` or `DISABLE` port, and the namespace `PeerAuthentication` also had an unset mode, under a mesh-wide `STRICT` policy.

## Upgrade Notice

Before upgrading to 1.31.6:

- **Ambient mode policies:** `PeerAuthentication` and `AuthorizationPolicy` resources written with an empty `selector: {}` were previously ignored and are now enforced. Review such policies before upgrading.
- **ztunnel `DENY` policies:** ztunnel now enforces `DENY` `AuthorizationPolicy` rules that include HTTP attributes on their L4 attributes alone, which is more restrictive than requested, so traffic allowed before the upgrade may be denied after it. The change takes effect on each node when its ztunnel is upgraded. To enforce HTTP attributes as written, bind the policy to a waypoint proxy.
- **JWKS:** `jwksUri` targets resolving to a loopback address are now blocked by default; set `BLOCK_LOOPBACK_IN_JWKS_URIS=false` to restore the previous behavior.
- **ztunnel certificates:** ztunnel now rejects peer certificates that do not contain exactly one valid URI SAN. If you use an external signer, check the certificates it issues before upgrading.

## Changes

- **Added** support for generating ECDSA self-signed Istio CA roots. Set `CITADEL_SELF_SIGNED_CA_ECC_CURVE` on Istiod to `P256` or `P384` to select the curve when generating a new root key. RSA is the default. Istiod reuses existing root keys when loading or renewing a self-signed CA.

- **Improved** ztunnel to prefer the hybrid post-quantum key exchange `X25519MLKEM768` by default. Before, ztunnel to ztunnel connections still picked `X25519` unless `COMPLIANCE_POLICY=pqc` was set.

- **Fixed** the managed gateway deployment controller stalling on Kubernetes 1.36: a failed controller-version annotation write no longer blocks rendering and applying the gateway `Deployment` and `Service`. ([Issue #61940](https://github.com/istio/istio/issues/61940))

- **Fixed** `hostPort` traffic being dropped for ambient mesh pods on AWS EKS with Security Groups for Pods when `AMBIENT_ENABLE_AWS_BRANCH_ENI_PROBE` is enabled. The ip rule `istio-cni` adds for branch ENI pods now only matches host-originated traffic, and rules left by older versions are replaced.

- **Fixed** ztunnel failing to start with `<jemalloc>: Unsupported system page size` on arm64 nodes whose kernel uses 16K or 64K pages, such as the Raspberry Pi 5. The arm64 ztunnel is now built for 64K pages, so it runs on 4K, 16K and 64K page kernels. ([Issue #2231](https://github.com/istio/ztunnel/issues/2231))

- **Fixed** an issue where istiod could stop pushing configuration to proxies during heavy endpoint or address churn when `PILOT_ENABLE_EDS_DEBOUNCE` or `PILOT_ENABLE_WDS_DEBOUNCE` is set to `false`. Each such update started its own push, and under sustained churn these pushes piled up on the push queue, driving istiod CPU and memory up and blocking regular pushes, so proxies kept stale configuration. Updates that arrive while a push is running are now merged into the next push. The new `pilot_debounce_bypass_events` metric reports how many updates each such push carried.

- **Fixed** an issue where a variant was appended after a digest in an image tag, producing an invalid reference. ([Issue #63078](https://github.com/istio/istio/issues/63078))

- **Fixed** an issue where istiod kept an empty endpoint index entry for a deleted `Service`.

- **Fixed** an issue where a `BackendTLSPolicy` with an unresolved `sectionName` reported `Accepted=False` for the targeted `Service`, but not for the `Gateway` resources that route to it. Those `Gateway` resources now get the same status condition.

- **Fixed** an issue where gateways with the DNS proxy enabled (`ISTIO_META_ENABLE_DNS_SERVER`) received an empty DNS name table. The name table is built from the proxy's egress listeners, and the default gateway scope has none, so no services were included. Gateways now get every service visible to them, as a sidecar with the default scope does.

- **Fixed** an issue where istiod could keep an out-of-date list of Gateway API `Gateway` resources after a `Gateway` changed or istiod started. Gateways connecting to that istiod could get no listeners, with their TLS secrets refused as "cross namespace secret reference requires ReferenceGrant", until the `Gateway` changed again or istiod restarted. ([Issue #63181](https://github.com/istio/istio/issues/63181))

- **Fixed** stale `Gateway` and `ListenerSet` status after a revision tag moves to a different istiod revision. ([Issue #62969](https://github.com/istio/istio/issues/62969))

- **Fixed** premature connection readiness during HBONE establishment that could prevent configured `connect-failure` retries from handling connection refusals during ambient workload rollouts. Set `ISTIO_META_ENABLE_HBONE_CONNECT_WAIT: "true"` in `proxyMetadata` to delay application connection readiness until CONNECT acceptance. This fix supports single HBONE on sidecars, waypoints, and ingress gateways, and native double-HBONE origination on waypoints and ingress gateways. CONNECT 4xx responses return the same status to HTTP clients without retries, except CONNECT 401 returns 403 while retaining 401 in diagnostics. This setting requires a proxy built with the `envoy.transport_sockets.istio_hbone` and `envoy.upstreams.istio_hbone` extensions. istiod ignores the setting, and logs a warning, for proxies that do not report both extensions. ([Issue #58514](https://github.com/istio/istio/issues/58514))

- **Fixed** an issue where a mesh `TCPRoute` or `TLSRoute` attached to a `Service` in a different namespace was applied to sidecars in all namespaces, which could black-hole traffic to that `Service` for unrelated clients. Such consumer routes now only apply to sidecars in the route's own namespace, consistent with `HTTPRoute`. ([Issue #63251](https://github.com/istio/istio/issues/63251))

- **Fixed** an istiod crash (nil pointer dereference) when a remote cluster is added, updated or removed while `PILOT_ENABLE_REMOTE_CREDENTIALS_CONTROLLER=false`.

- **Fixed** ztunnel enforcement of `DENY` `AuthorizationPolicy` resources that include HTTP attributes. ztunnel cannot evaluate HTTP attributes, so it now enforces these rules on their L4 attributes alone, which is more restrictive than requested. Previously, some of these rules were not applied. The policy status message has been updated to describe this behavior. ([Issue #61126](https://github.com/istio/istio/issues/61126))
