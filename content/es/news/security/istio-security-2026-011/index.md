---
title: ISTIO-SECURITY-2026-011
subtitle: Security Bulletin
description: Istio security fixes for istiod denial of service, ambient workload identity impersonation, ambient policy enforcement, and multicluster secret access.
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

### Istio CVEs

- __[GHSA-9437-hqf7-89h4](https://github.com/istio/istio/security/advisories/GHSA-9437-hqf7-89h4)__ (CVSS score 8.6, High): istiod kept every `ISTIO_VERSION` value reported by an xDS client in memory, even after the client disconnected. A client could send very large, unique values on repeated connections until istiod ran out of memory. The request requires no credentials on port 15010 (or any workload identity on port 15012), and repeating it kept the control plane down, disrupting configuration distribution, certificate issuance, and the injection and validation webhooks mesh-wide.
  Reported by [Micah Nagel](https://github.com/mjnagel).
- __[GHSA-232f-jhpg-rvj4](https://github.com/istio/istio/security/advisories/GHSA-232f-jhpg-rvj4)__ (CVSS score 8.2, High): ztunnel accepted `SubjectAltName` entries that are not encoded as context-specific primitive values. When Istio uses an external signer that copies the CSR subject alternative names into the issued certificate, a workload could obtain a certificate carrying its real identity plus a second identity hidden in a mis-encoded SAN, and ztunnel authenticated the peer as that other identity. This is the ztunnel counterpart of GHSA-jjv7-h974-mjch, which fixed the same parsing gap in istiod.
  Reported by Dave Aitel, OpenAI Security Research.
- __[GHSA-6v6w-3mxm-pq9g](https://github.com/istio/istio/security/advisories/GHSA-6v6w-3mxm-pq9g)__ (CVSS score 6.8, Moderate): In ambient mode, a `PeerAuthentication` or `AuthorizationPolicy` written with an empty `selector: {}` was silently not enforced. A mesh-wide or namespace-wide policy written that way lost its effect, so `STRICT` mTLS was not required and authorization rules were not applied, and traffic those policies should have blocked was accepted.
  Reported by [Hüseyin Tunay Çelik](https://github.com/Tunaycel).
- __[GHSA-5fmr-m6jq-h632](https://github.com/istio/istio/security/advisories/GHSA-5fmr-m6jq-h632)__ (CVSS score 6.3, Moderate): In multicluster installations, a certificate, XFCC or OIDC authenticated proxy could claim another cluster's `CLUSTER_ID` and receive that cluster's `kubernetes://` secrets over SDS, bypassing the fix for GHSA-gf6w-6mxv-5fj4.

### Other Istio Security Fixes

- A gap in [GHSA-2crx-44xc-8wq7](https://github.com/istio/istio/security/advisories/GHSA-2crx-44xc-8wq7) / CVE-2026-145367, published in [ISTIO-SECURITY-2026-010](/news/security/istio-security-2026-010): a `DENY` `AuthorizationPolicy` using the `source.trustDomain` condition was still silently unenforced by ztunnel in the previous patch releases. This release completes the fix.
- istiod fetched `RequestAuthentication` `jwksUri` targets that resolve to a loopback address. istiod fetches JWKS server-side, so a loopback `jwksUri` could reach endpoints on the istiod pod that trust localhost callers, such as istiod's own debug endpoints. Loopback addresses are now blocked by default.
  Reported by Kai Martin (`kg3n`).
- The size declared by a tar entry in a fetched WASM module was used as an allocation size without being bounded, which let a module server crash or exhaust the memory of `istio-agent`.
- In ambient mode, a workload could lose `STRICT` mTLS on all ports when its `PeerAuthentication` had an unset top-level mode and a `PERMISSIVE` or `DISABLE` port, and the namespace `PeerAuthentication` also had an unset mode, under a mesh-wide `STRICT` policy.

## Am I Impacted?

- **Denial of service:** All installations are potentially impacted by `GHSA-9437-hqf7-89h4`.
- **Workload identity:** You are potentially impacted by `GHSA-232f-jhpg-rvj4` if you use ambient mode with an external signer that copies the CSR subject alternative names into the issued certificate, such as `istio-csr` with the cert-manager CA Issuer.
- **Ambient mode policy:** You are potentially impacted by `GHSA-6v6w-3mxm-pq9g` if any of your `PeerAuthentication` or `AuthorizationPolicy` resources enforced by ztunnel are written with an empty `selector: {}`. The fix makes these policies take effect, so review them before upgrading.
- **Multicluster secrets:** You are potentially impacted by `GHSA-5fmr-m6jq-h632` if you run a multicluster mesh where istiod is reachable from other clusters, for example through an east-west gateway.

## Mitigation

- For Istio 1.32 users: upgrade to **1.32.2** or later.
- For Istio 1.31 users: upgrade to **1.31.6** or later.
- For Istio 1.30 users: upgrade to **1.30.10** or later.
- Please check the advisory information for each GHSA listed above for more details on the vulnerabilities and their mitigations.
