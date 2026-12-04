---
title: "Istio PQC Update"
description: Discussion regarding the recent NSA advisory on post-quantum cryptography and its implications for Istio.
publishdate: 2026-12-04
attribution: "Jackie Maertens and Francisco Herrera on behalf of the Istio PSWG, Steering Committee, and Technical Oversight Committee"
keywords: [istio, post-quantum cryptography]
---

The Istio Product Security Working Group (PSWG), Steering Committee and Technical Oversight Committee would like to acknowledge and discuss the recent [NSA advisory](https://media.defense.gov/2026/Dec/01/2004039413/-1/-1/0/CSA_Immediate_Actions_Push_Toward_PQC.PDF) recommending the immediate adoption of post-quantum cryptography.

## How does this impact Istio?

Istio relies on cryptography to keep traffic confidential and ensure connections and requests come from legitimate participants. Per the advisory, 256-bit elliptic curve algorithms such as `P-256`, `X25519` and `Ed25519` should be treated as weakened. `RSA 3072` and `P-384` are acceptable as an interim step, and post-quantum algorithms `ML-KEM` and `ML-DSA` are the target. This is not evidence that Istio's current cryptography has been exploited, but traffic recorded today could be decrypted later.

The relevant Istio cryptographic workflows fall under the categories of key establishment, signatures, and certificates:
- *Service-to-service, gateway, and control-plane TLS connections:* An attacker could record traffic protected by quantum-vulnerable key exchange and decrypt it later, exposing sensitive requests, responses, and credentials.
- *Certificate-based authentication:* An attacker could break certificate-related signing keys and impersonate workloads, gateways, or control-plane endpoints. Compromising a CA signing key could also enable certificate forgery.
- *Workload authentication to obtain certificates:* Forged Kubernetes service account tokens could undermine authentication to Istiod’s CA and potentially enable unauthorized issuance of workload certificates.
- *JWT-based request authentication:* Forged tokens could impersonate users or services and potentially gain access where authorization policies trust their identities or claims. This affects deployments using JWT request authentication.

To harden Istio’s cryptographic workflows, users must protect traffic and identities with post-quantum cryptography.

## What options do Istio users have today to secure their communication and resources?

Istio users can reduce quantum-related risk now, but there are gaps which are addressed in the subsequent section.

### TLS key exchange

- *Control plane (Istiod):* Istiod accepts the Go default key exchange groups on its TLS servers ([xDS]({{< github_blob >}}/pilot/pkg/bootstrap/server.go#L821-L839), [webhooks]({{< github_blob >}}/pilot/pkg/bootstrap/webhook.go#L55-L64)). Since Go 1.24, those defaults [include the hybrid post-quantum key exchange `X25519MLKEM768`](https://pkg.go.dev/crypto/tls#Config), alongside classical curves for clients that do not support it. The hybrid is therefore available out of the box, but it is not required. Note that the `fips-140-2` and `fips-140-3` [compliance policies]({{< github_blob >}}/pkg/model/fips.go#L53-L80) restrict Istiod to classical curves.
- *Gateways and TLS origination to external services:* Set `meshConfig.tlsDefaults.ecdhCurves`, or `tls.ecdhCurves` on a Gateway server, with `X25519MLKEM768` first, followed by classical curves such as `P-384` for clients that do not support it yet. For Kubernetes Gateway API resources, use the mesh-wide `meshConfig.tlsDefaults.ecdhCurves` setting; a per-gateway option is not available yet.
- *Mesh mTLS (sidecar and ambient):* There is no curve setting for mesh mTLS today. The only option is the experimental [`COMPLIANCE_POLICY=pqc`](/docs/reference/commands/pilot-discovery/#compliance-policy), set on Istiod, sidecars, and ztunnel. It enforces TLS 1.3 with `X25519MLKEM768` key exchange only, with no fallback, so any peer that does not support it will fail to connect. It does not change certificate key types. Test carefully before enabling it.
- Independently of the key exchange settings, use `PeerAuthentication` in `STRICT` mode where possible so that no mesh traffic is sent in plain text.

### Certificates

- *Root CA:* Use a plug-in CA (`cacerts`) with a `P-384` or `RSA 3072+` key. For the built-in self-signed CA, `CITADEL_SELF_SIGNED_CA_RSA_KEY_SIZE=3072` applies to newly created roots only. Changing the root of a running mesh is a root rotation and must be planned to avoid downtime.
- *Workload certificates (sidecars):* The default is `RSA 2048`. Set `ECC_SIGNATURE_ALGORITHM=ECDSA` and `ECC_CURVE=P384` in the proxy metadata.
- *Workload certificates (ambient):* ztunnel uses `P-256` today. A `P-384` option (`ECC_CURVE=P384`) has been merged and will be available in an upcoming release.
- Post-quantum signatures (`ML-DSA`) are not yet supported for Istio certificates.

### Outside Istio

- *Service account tokens:* Check with your Kubernetes provider which key signs service account tokens in your cluster.
- *JWT request authentication:* Check which signing algorithms and key sizes your identity provider uses.

## What actions are being taken by the Istio project?

The Istio project is working with maintainers, contributors, and the broader ecosystem community to strengthen cryptographic protections and give users more control over their security configuration:
- We are evaluating making hybrid post-quantum key exchange the preferred default for mesh mTLS and gateways, with classical fallback so existing peers keep working.
- We are adding `P-384` options for ambient workload certificates on [`istio/ztunnel#2297`](https://github.com/istio/ztunnel/pull/2297) (merged) and for the built-in self-signed CA on [`istio/istio#63165`](https://github.com/istio/istio/pull/63165) (in review).
- We are looking at simplifying configuration, so that moving to stronger settings does not require many separate flags.
- We are following the related work in Go: a CNSA 2.0 profile ([`golang/go#79406`](https://github.com/golang/go/issues/79406)) and key exchange hardening ([`golang/go#83640`](https://github.com/golang/go/issues/83640), [`golang/go#83641`](https://github.com/golang/go/issues/83641)).

Please follow the Istio GitHub repository and release notes for updates.

The Istio PSWG, Steering Committee, and Technical Oversight Committee
