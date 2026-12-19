---
title: Istio Post-Quantum Key Exchange Configuration
description: Shows how to require the hybrid post-quantum key exchange X25519MLKEM768 with the pqc compliance policy.
weight: 100
keywords: [security,TLS,post-quantum,pqc,compliance]
owner: istio/wg-security-maintainers
test: yes
status: Experimental
---

{{< boilerplate experimental >}}

This task shows how to make Istio use only the hybrid post-quantum key exchange
[`X25519MLKEM768`](https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/) for TLS in the data
plane and the control plane. To do this, set the
[`COMPLIANCE_POLICY`](/docs/reference/commands/pilot-discovery/#compliance-policy) environment
variable to `pqc` (post-quantum cryptography).

When you set `COMPLIANCE_POLICY=pqc` on istiod:

- The Envoy proxies that istiod configures (sidecars, gateways, and waypoints) use TLS 1.3 and accept
  only `X25519MLKEM768`, for both incoming and outgoing TLS. This overrides the `ecdhCurves`,
  `cipherSuites`, and minimum TLS version set in
  [`meshConfig.meshMTLS`](/docs/reference/config/istio.mesh.v1alpha1/#MeshConfig-mesh_mTLS),
  [`meshConfig.tlsDefaults`](/docs/reference/config/istio.mesh.v1alpha1/#MeshConfig-tls_defaults),
  or the [TLS settings of an Istio `Gateway` server](/docs/reference/config/networking/gateway/#ServerTLSSettings).
- The TLS servers in istiod (xDS on port 15012 and the webhooks) accept only TLS 1.3 with
  `X25519MLKEM768`.
- Sidecars, and gateways that use the gateway injection template, get the same variable when istiod
  injects them. Gateway API gateways and waypoints do not get the variable and do not need it,
  because istiod sets their TLS settings.

In ambient mode, also set the variable on ztunnel. It does not get the variable from istiod.

The policy does not change certificates. They keep their classical RSA or ECDSA keys. For
the certificate steps, see the [Istio PQC update](/blog/2026/pqc-update/).

{{< warning >}}
The `pqc` policy has no fallback. A TLS peer that does not support `X25519MLKEM768` cannot connect.
The policy also applies to outgoing TLS, so TLS origination from a sidecar or an egress gateway to
an external server fails if that server does not support `X25519MLKEM768`.
To offer `X25519MLKEM768` on gateways and still accept classical clients, set
`meshConfig.tlsDefaults.ecdhCurves` instead and do not use this policy.
{{< /warning >}}

## Before you begin

- Use Kubernetes 1.33 or later.

    {{< warning >}}
    With the `pqc` policy, the istiod webhook server accepts only `X25519MLKEM768`. The Kubernetes
    API server calls this webhook, so the API server must offer `X25519MLKEM768`. Kubernetes 1.33
    and later offer it by default. Kubernetes 1.32 and earlier do not, even when they are built with
    Go 1.24, because they keep the Go 1.23 TLS defaults. On Kubernetes 1.32 and earlier:

    - Sidecar injection fails, so you cannot create pods in namespaces that have injection enabled.
    - The validation webhook does not run, so the API server accepts invalid Istio configuration
      without an error.

    Some providers build their own API server. If you use a managed or custom Kubernetes
    distribution, test the policy in a non-production cluster first.
    {{< /warning >}}

- Make sure that every TLS peer outside the mesh supports `X25519MLKEM768`. This includes clients of
  your ingress gateways, external services that sidecars or egress gateways originate TLS to, and
  any application that connects to istiod directly. TLS that an application starts itself passes
  through the sidecar unchanged, so the policy does not affect it.

- [Download Istio](/docs/setup/additional-setup/download-istio-release/) and change to the Istio
  directory.

## Install Istio with the PQC policy {#install}

Install Istio with `COMPLIANCE_POLICY=pqc` set on istiod:

{{< text syntax=bash snip_id=install_sidecar >}}
$ istioctl install --set values.pilot.env.COMPLIANCE_POLICY=pqc -y
{{< /text >}}

For ambient mode, set the variable on ztunnel too:

{{< text syntax=bash snip_id=install_ambient >}}
$ istioctl install --set profile=ambient --set values.pilot.env.COMPLIANCE_POLICY=pqc --set values.ztunnel.env.COMPLIANCE_POLICY=pqc -y
{{< /text >}}

If you install with Helm, follow the [Helm install guide](/docs/setup/install/helm/) or, for ambient
mode, the [ambient Helm install guide](/docs/ambient/install/helm/). Add this option to the `helm install`
command for the `istiod` chart and, in ambient mode, for the `ztunnel` chart:

{{< text syntax=plain snip_id=none >}}
--set env.COMPLIANCE_POLICY=pqc
{{< /text >}}

## Deploy the sample applications

1. Create the `foo` namespace and add it to the mesh. For sidecar mode:

    {{< text syntax=bash snip_id=label_sidecar >}}
    $ kubectl create namespace foo
    $ kubectl label namespace foo istio-injection=enabled
    {{< /text >}}

    For ambient mode:

    {{< text syntax=bash snip_id=label_ambient >}}
    $ kubectl create namespace foo
    $ kubectl label namespace foo istio.io/dataplane-mode=ambient
    {{< /text >}}

1. Deploy the `httpbin` and `curl` samples:

    {{< text syntax=bash snip_id=deploy_samples >}}
    $ kubectl apply -n foo -f @samples/httpbin/httpbin.yaml@
    $ kubectl apply -n foo -f @samples/curl/curl.yaml@
    {{< /text >}}

1. Create a `probe` namespace that is not part of the mesh, and deploy a second `curl` pod in it.
   You use this pod to connect with a chosen key exchange:

    {{< text syntax=bash snip_id=deploy_probe >}}
    $ kubectl create namespace probe
    $ kubectl apply -n probe -f @samples/curl/curl.yaml@
    {{< /text >}}

1. Send a request from `curl` to `httpbin` inside the mesh. The request succeeds, because both sides
   support `X25519MLKEM768`:

    {{< text syntax=bash snip_id=mesh_request >}}
    $ kubectl exec -n foo deploy/curl -- curl -s -o /dev/null -w "%{http_code}\n" http://httpbin.foo:8000/get
    200
    {{< /text >}}

## Check the key exchange on istiod

From the `probe` pod, connect to the xDS port of istiod with `X25519MLKEM768`. The TLS handshake
succeeds. The server returns HTTP status 415 as expected, because the request is not a gRPC request:

{{< text syntax=bash snip_id=istiod_pqc >}}
$ kubectl exec -n probe deploy/curl -- curl -sk -o /dev/null -w "%{http_code}\n" --curves X25519MLKEM768 https://istiod.istio-system:15012/
415
{{< /text >}}

Connect again with the classical `P-256` key exchange. The handshake fails:

{{< text syntax=bash snip_id=istiod_classical >}}
$ kubectl exec -n probe deploy/curl -- curl -sSk -o /dev/null --curves P-256 https://istiod.istio-system:15012/
curl: (35) TLS connect error: error:0A000410:SSL routines::ssl/tls alert handshake failure
command terminated with exit code 35
{{< /text >}}

## Check the key exchange in sidecar mode

1. Check the TLS settings that istiod sends to the `curl` sidecar for `httpbin`:

    {{< text syntax=bash snip_id=sidecar_config >}}
    $ istioctl proxy-config cluster deploy/curl -n foo --fqdn httpbin.foo.svc.cluster.local -o json | grep -A2 -E '"(ecdhCurves|tlsMinimumProtocolVersion)"'
                                "tlsMinimumProtocolVersion": "TLSv1_3",
                                "tlsMaximumProtocolVersion": "TLSv1_3",
                                "cipherSuites": [
    --
                                "ecdhCurves": [
                                    "X25519MLKEM768"
                                ]
    {{< /text >}}

1. By default, Istio does not enable the Envoy TLS statistics. Enable them on `httpbin` with the
   `proxy.istio.io/config` annotation:

    {{< text syntax=bash snip_id=sidecar_enable_stats >}}
    $ kubectl patch deployment httpbin -n foo --type merge -p '{"spec":{"template":{"metadata":{"annotations":{"proxy.istio.io/config":"proxyStatsMatcher:\n  inclusionRegexps:\n  - \".*ssl.*\"\n"}}}}}'
    $ kubectl rollout status deployment httpbin -n foo
    {{< /text >}}

1. Send a request from `curl` to `httpbin`, then read the key exchange counters on the `httpbin`
   sidecar. The `X25519MLKEM768` counter grows with each mutual TLS connection:

    {{< text syntax=bash snip_id=sidecar_stats >}}
    $ kubectl exec -n foo deploy/curl -- curl -s -o /dev/null http://httpbin.foo:8000/get
    $ kubectl exec -n foo deploy/httpbin -c istio-proxy -- pilot-agent request GET stats | grep -E 'ssl\.(curves|versions)\.' | grep -v ': 0$'
    listener.0.0.0.0_15006.ssl.curves.X25519MLKEM768: 1
    listener.0.0.0.0_15006.ssl.versions.TLSv1.3: 1
    {{< /text >}}

## Check the key exchange in ambient mode

In ambient mode, ztunnel accepts HBONE connections on port 15008 of each pod in the mesh. Connect
to that port from the `probe` pod.

1. Get the IP address of the `httpbin` pod:

    {{< text syntax=bash snip_id=ambient_pod_ip >}}
    $ export HTTPBIN_IP=$(kubectl get pod -n foo -l app=httpbin -o jsonpath='{.items[0].status.podIP}')
    {{< /text >}}

1. Connect with `X25519MLKEM768`. The key exchange succeeds. After that, ztunnel closes the
   connection, because the `probe` pod has no mesh certificate:

    {{< text syntax=bash snip_id=ambient_pqc >}}
    $ kubectl exec -n probe deploy/curl -- curl -sSk -o /dev/null --curves X25519MLKEM768 "https://${HTTPBIN_IP}:15008/"
    curl: (56) OpenSSL SSL_read: OpenSSL/3.5.2: error:0A00045C:SSL routines::tlsv13 alert certificate required, errno 0
    command terminated with exit code 56
    {{< /text >}}

1. Connect with `P-256`. The handshake fails before ztunnel asks for a certificate:

    {{< text syntax=bash snip_id=ambient_classical >}}
    $ kubectl exec -n probe deploy/curl -- curl -sSk -o /dev/null --curves P-256 "https://${HTTPBIN_IP}:15008/"
    curl: (35) TLS connect error: error:0A000410:SSL routines::ssl/tls alert handshake failure
    command terminated with exit code 35
    {{< /text >}}

## Check the key exchange on an ingress gateway

If you have an ingress gateway with a TLS listener, for example from
[Secure Gateways](/docs/tasks/traffic-management/ingress/secure-ingress/), you can check it from
outside the cluster with OpenSSL 3.5 or later. Set `INGRESS_HOST` and `SECURE_INGRESS_PORT`
as described in that task:

{{< text syntax=bash snip_id=none >}}
$ openssl s_client -connect "${INGRESS_HOST}:${SECURE_INGRESS_PORT}" -servername httpbin.example.com -groups X25519MLKEM768 </dev/null 2>&1 | grep "Negotiated TLS1.3 group"
Negotiated TLS1.3 group: X25519MLKEM768
$ openssl s_client -connect "${INGRESS_HOST}:${SECURE_INGRESS_PORT}" -servername httpbin.example.com -groups P-256 </dev/null 2>&1 | grep "alert"
...:error:0A000410:SSL routines:ssl3_read_bytes:ssl/tls alert handshake failure:...
{{< /text >}}

## Cleanup

1. Delete the namespaces:

    {{< text syntax=bash snip_id=cleanup_namespaces >}}
    $ kubectl delete namespace foo probe
    {{< /text >}}

1. Uninstall Istio:

    {{< text syntax=bash snip_id=cleanup_istio >}}
    $ istioctl uninstall --purge -y
    $ kubectl delete namespace istio-system
    {{< /text >}}
