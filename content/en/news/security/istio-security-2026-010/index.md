---
title: ISTIO-SECURITY-2026-010
subtitle: Security Bulletin
description: Istio security fixes for istiod denial of service, workload identity impersonation, ambient mode authorization bypass, and internal annotation issues.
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

### Istio CVEs

- __[CVE-2026-145368](https://nvd.nist.gov/vuln/detail/CVE-2026-145368)__ / __[GHSA-r567-vfff-9c27](https://github.com/istio/istio/security/advisories/GHSA-r567-vfff-9c27)__ (CVSS score 8.6, High): An xDS NACK for a type the stream had never subscribed to caused istiod to dereference a nil watched resource and exit. The request requires no credentials on port 15010 (or any workload identity on port 15012), and repeating it kept the control plane down, disrupting configuration distribution, certificate issuance, and the injection and validation webhooks mesh-wide.
  Reported by [@ryu11235](https://github.com/ryu11235).
- __[CVE-2026-145366](https://nvd.nist.gov/vuln/detail/CVE-2026-145366)__ / __[GHSA-jjv7-h974-mjch](https://github.com/istio/istio/security/advisories/GHSA-jjv7-h974-mjch)__ (CVSS score 8.2, High): When Istio used an external signer that copies the CSR subject alternative names into the issued certificate, a workload could obtain a certificate carrying its real identity plus a second identity hidden in a mis-encoded SAN. istiod authenticated the workload as that other service account, which, depending on the account's RBAC, could disclose another namespace's TLS private key through SDS and, in the documented `istio-csr` layout, the mesh CA signing key.
  Reported by Dave Aitel, OpenAI Security Research.
- __[CVE-2026-145372](https://nvd.nist.gov/vuln/detail/CVE-2026-145372)__ / __[GHSA-vwc3-94w5-r373](https://github.com/istio/istio/security/advisories/GHSA-vwc3-94w5-r373)__ (CVSS score 7.7, High): When Kubernetes Gateway API support was disabled (`PILOT_ENABLE_GATEWAY_API=false`), a user with namespace-scoped permissions could crash-loop istiod, either by adding the `gateway.networking.k8s.io/gateway-name` label to a mesh workload pod, or by creating an Istio `Gateway` whose TLS `credentialName` references a `Secret` in another namespace.
  Reported by [Marco Cadetg](https://github.com/domcyrus).
- __[CVE-2026-145370](https://nvd.nist.gov/vuln/detail/CVE-2026-145370)__ / __[GHSA-7vw6-2xxx-fch6](https://github.com/istio/istio/security/advisories/GHSA-7vw6-2xxx-fch6)__ (CVSS score 7.7, High): istiod read JWKS and OpenID discovery responses without a size limit. A principal able to create or update a `RequestAuthentication` could point its `jwksUri` or issuer at an endpoint returning an arbitrarily large response, causing istiod to be OOM-killed and disrupting config distribution mesh-wide.
  Reported by [@Reload3d](https://github.com/Reload3d).
- __[CVE-2026-145371](https://nvd.nist.gov/vuln/detail/CVE-2026-145371)__ / __[GHSA-g435-phf9-7g5m](https://github.com/istio/istio/security/advisories/GHSA-g435-phf9-7g5m)__ (CVSS score 7.7, High): A user able to create a `ServiceEntry` in a namespace enrolled in a waypoint could crash istiod with a `DNS` or `DNS_ROUND_ROBIN` `ServiceEntry` that has no endpoints, causing a denial of service of the control plane for the whole mesh.
  Reported by [@Kuromesi](https://github.com/Kuromesi).
- __[CVE-2026-145367](https://nvd.nist.gov/vuln/detail/CVE-2026-145367)__ / __[GHSA-2crx-44xc-8wq7](https://github.com/istio/istio/security/advisories/GHSA-2crx-44xc-8wq7)__ (CVSS score 6.8, Moderate): In ambient mode, ztunnel did not enforce the `trustDomains` and `notTrustDomains` fields or the `source.trustDomain` condition of an `AuthorizationPolicy`, and did not expand trust domain aliases in `principals`, `notPrincipals` and the `source.principal` condition. As a result, a `DENY` policy could fail to apply, and an `ALLOW` policy could admit identities it was meant to exclude. Sidecars and waypoint proxies were not affected.
  Reported by [Kadirhan Emre Memis](https://github.com/kassvl).
- __[CVE-2026-145369](https://nvd.nist.gov/vuln/detail/CVE-2026-145369)__ / __[GHSA-94hp-7c48-x2x3](https://github.com/istio/istio/security/advisories/GHSA-94hp-7c48-x2x3)__ (CVSS score 6.4, Moderate): Istio resources could carry the `internal.istio.io/gateway-semantics` and `internal.istio.io/service-account-name` annotations, which are reserved for internal use and could be used to alter validation behavior or escalate privileges. They are now rejected by validation and ignored by istiod when read from the cluster.
  Reported by [Maoyi Xie](https://github.com/maoyixie).

### Other Istio Security Fixes

- The Istio CA's trusted-node impersonation path (`CA_TRUSTED_NODE_ACCOUNTS`) accepted an impersonated identity in any SPIFFE trust domain. Only the mesh's configured trust domain is now accepted.
  Reported by eric-owo.

## Am I Impacted?

- **Denial of service:** All installations are potentially impacted by `GHSA-r567-vfff-9c27`. You are potentially impacted by `GHSA-vwc3-94w5-r373` if you set `PILOT_ENABLE_GATEWAY_API=false`, by `GHSA-7vw6-2xxx-fch6` if untrusted users can create or update `RequestAuthentication` resources, and by `GHSA-g435-phf9-7g5m` if you use waypoints and untrusted users can create `ServiceEntry` resources.
- **Workload identity:** You are potentially impacted by `GHSA-jjv7-h974-mjch` if you use an external signer that copies the CSR subject alternative names into the issued certificate, such as `istio-csr` with the cert-manager CA Issuer.
- **Ambient mode authorization:** You are potentially impacted by `GHSA-2crx-44xc-8wq7` if your `AuthorizationPolicy` resources enforced by ztunnel use trust domain fields or conditions, or principals relying on trust domain aliases. The fix changes how these policies match traffic, so review them before upgrading. See the [1.32.1 release announcement](/news/releases/1.32.x/announcing-1.32.1).
- **Internal annotations:** You are potentially impacted by `GHSA-94hp-7c48-x2x3` if untrusted users can create Istio resources.

## Mitigation

- For Istio 1.32 users: upgrade to **1.32.1** or later.
- For Istio 1.31 users: upgrade to **1.31.5** or later.
- For Istio 1.30 users: upgrade to **1.30.9** or later.
- Please check the advisory information for each GHSA listed above for more details on the vulnerabilities and their mitigations.

## Update (December 17, 2026)

The fix for `GHSA-2crx-44xc-8wq7` in these releases was incomplete: a `DENY` `AuthorizationPolicy` using the `source.trustDomains` condition was still silently unenforced by ztunnel. The fix is completed in Istio 1.32.2, 1.31.6 and 1.30.10. See [ISTIO-SECURITY-2026-011](/news/security/istio-security-2026-011).
