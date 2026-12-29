---
title: Egress using Wildcard Hosts
description: Describes how to enable egress traffic for a set of hosts in a common domain, instead of configuring each and every host separately.
keywords: [traffic-management,egress]
weight: 50
aliases:
  - /docs/examples/advanced-gateways/wildcard-egress-hosts/
owner: istio/wg-networking-maintainers
test: yes
---

The [Accessing External Services](/docs/tasks/traffic-management/egress/egress-control) task and
the [Configure an Egress Gateway](/docs/tasks/traffic-management/egress/egress-gateway/) example
describe how to configure egress traffic for specific hostnames, like `edition.cnn.com`.
This example shows how to enable egress traffic for a set of hosts in a common domain, for
example `*.wikipedia.org`, instead of configuring each and every host separately.

## Background

Suppose you want to enable egress traffic in Istio for the `wikipedia.org` sites in all languages.
Each version of `wikipedia.org` in a particular language has its own hostname, e.g., `en.wikipedia.org` and
`de.wikipedia.org` in the English and the German languages, respectively.
You want to enable egress traffic by common configuration items for all the Wikipedia sites,
without the need to specify every language's site separately.

{{< boilerplate gateway-api-support >}}

## Before you begin

*   Install Istio with access logging enabled and with the blocking-by-default outbound traffic policy:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text bash >}}
$ istioctl install --set profile=demo --set meshConfig.outboundTrafficPolicy.mode=REGISTRY_ONLY
{{< /text >}}

{{< tip >}}
You can run this task on an Istio configuration other than the `demo` profile as long as you make sure to
[deploy the Istio egress gateway](/docs/tasks/traffic-management/egress/egress-gateway/#deploy-istio-egress-gateway),
[enable Envoy’s access logging](/docs/tasks/observability/logs/access-log/#enable-envoy-s-access-logging), and
[apply the blocking-by-default outbound traffic policy](/docs/tasks/traffic-management/egress/egress-control/#change-to-the-blocking-by-default-policy)
in your installation.
{{< /tip >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ istioctl install --set profile=minimal -y \
    --set values.pilot.env.PILOT_ENABLE_ALPHA_GATEWAY_API=true \
    --set meshConfig.accessLogFile=/dev/stdout \
    --set meshConfig.outboundTrafficPolicy.mode=REGISTRY_ONLY
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

*   Deploy the [curl]({{< github_tree >}}/samples/curl) sample app to use as a test source for sending requests.
    If you have
    [automatic sidecar injection](/docs/setup/additional-setup/sidecar-injection/#automatic-sidecar-injection)
    enabled, run the following command to deploy the sample app:

    {{< text bash >}}
    $ kubectl apply -f @samples/curl/curl.yaml@
    {{< /text >}}

    Otherwise, manually inject the sidecar before deploying the `curl` application with the following command:

    {{< text bash >}}
    $ kubectl apply -f <(istioctl kube-inject -f @samples/curl/curl.yaml@)
    {{< /text >}}

    {{< tip >}}
    You can use any pod with `curl` installed as a test source.
    {{< /tip >}}

*   Set the `SOURCE_POD` environment variable to the name of your source pod:

    {{< text bash >}}
    $ export SOURCE_POD=$(kubectl get pod -l app=curl -o jsonpath={.items..metadata.name})
    {{< /text >}}

## Configure direct traffic to a wildcard host

The first, and simplest, way to access a set of hosts within a common domain is by configuring
a simple `ServiceEntry` with a wildcard host and calling the services directly from the sidecar.
When calling services directly (i.e., not via an egress gateway), the configuration for
a wildcard host is no different than that of any other (e.g., fully qualified) host,
only much more convenient when there are many hosts within the common domain.

{{< warning >}}
Note that the configuration below can be easily bypassed by a malicious application. For a secure egress traffic control,
direct the traffic through an egress gateway.
{{< /warning >}}

{{< warning >}}
Note that the `DNS` resolution cannot be used for wildcard hosts. This is why the `NONE` resolution (omitted since it is
the default) is used in the service entry below.
{{< /warning >}}

1.  Define a `ServiceEntry` for `*.wikipedia.org`:

    {{< text bash >}}
    $ kubectl apply -f - <<EOF
    apiVersion: networking.istio.io/v1
    kind: ServiceEntry
    metadata:
      name: wikipedia
    spec:
      hosts:
      - "*.wikipedia.org"
      ports:
      - number: 443
        name: https
        protocol: HTTPS
    EOF
    {{< /text >}}

1.  Send HTTPS requests to
    [https://en.wikipedia.org](https://en.wikipedia.org) and [https://de.wikipedia.org](https://de.wikipedia.org):

    {{< text bash >}}
    $ kubectl exec "$SOURCE_POD" -c curl -- sh -c 'curl -s https://en.wikipedia.org/wiki/Main_Page | grep -o "<title>.*</title>"; curl -s https://de.wikipedia.org/wiki/Wikipedia:Hauptseite | grep -o "<title>.*</title>"'
    <title>Wikipedia, the free encyclopedia</title>
    <title>Wikipedia – Die freie Enzyklopädie</title>
    {{< /text >}}

### Cleanup direct traffic to a wildcard host

{{< text bash >}}
$ kubectl delete serviceentry wikipedia
{{< /text >}}

## Configure direct traffic using `DYNAMIC_DNS` resolution {#dynamic-dns}

The `ServiceEntry` in the previous section uses `NONE` resolution, so the sidecar forwards each request to the
IP address that the application resolved. With `DYNAMIC_DNS` resolution, the proxy ignores that address. It reads the
hostname from the request, resolves the hostname itself, and connects to the result:

* For HTTP traffic, the proxy uses the `Host` header.
* For TLS traffic, the proxy uses the [SNI](https://en.wikipedia.org/wiki/Server_Name_Indication) value and
  does not decrypt the connection.

In sidecar mode, the sidecar of the calling workload does this work. In {{< gloss "ambient" >}}ambient mode{{< /gloss >}},
ztunnel answers the application's DNS query with a virtual IP address that belongs to the `ServiceEntry`, and sends the
traffic to a {{< gloss "waypoint" >}}waypoint proxy{{< /gloss >}}. The waypoint reads and resolves the hostname.

Sidecars support `DYNAMIC_DNS` resolution in Istio 1.30 and later. Waypoints support it for HTTP traffic in Istio 1.28 and
later, and for TLS traffic in Istio 1.29 and later. Wildcard hosts for TLS traffic are an
[alpha](/docs/releases/feature-stages/) feature.

The steps below use sidecar mode. For ambient mode, see
[Configure `DYNAMIC_DNS` resolution in ambient mode](#dynamic-dns-ambient).

{{< warning >}}
The client chooses the SNI value, and the proxy cannot read the encrypted request. A malicious client can set the SNI value
to one hostname and request a different hostname inside the connection. Do not rely on a wildcard `ServiceEntry` alone to
secure egress traffic.
{{< /warning >}}

### Use `DYNAMIC_DNS` in sidecar mode

1.  Define a `ServiceEntry` for `*.wikipedia.org` with `DYNAMIC_DNS` resolution:

    {{< text syntax=bash snip_id=dynamic_dns_sidecar_apply >}}
    $ kubectl apply -f - <<EOF
    apiVersion: networking.istio.io/v1
    kind: ServiceEntry
    metadata:
      name: wikipedia-dynamic
    spec:
      hosts:
      - "*.wikipedia.org"
      location: MESH_EXTERNAL
      ports:
      - number: 80
        name: http
        protocol: HTTP
      - number: 443
        name: tls
        protocol: TLS
      resolution: DYNAMIC_DNS
    EOF
    {{< /text >}}

1.  Send HTTPS requests to two of the Wikipedia sites:

    {{< text syntax=bash snip_id=dynamic_dns_sidecar_request >}}
    $ kubectl exec deploy/curl -c curl -- sh -c 'curl -s https://en.wikipedia.org/wiki/Main_Page | grep -o "<title>.*</title>"; curl -s https://de.wikipedia.org/wiki/Wikipedia:Hauptseite | grep -o "<title>.*</title>"'
    <title>Wikipedia, the free encyclopedia</title>
    <title>Wikipedia – Die freie Enzyklopädie</title>
    {{< /text >}}

1.  Confirm that the sidecar resolves the hostname itself. The following command makes `curl` connect to `203.0.113.1`, an
    address that is reserved for documentation, and the request still reaches Wikipedia:

    {{< text syntax=bash snip_id=dynamic_dns_sidecar_resolve >}}
    $ kubectl exec deploy/curl -c curl -- curl -s -o /dev/null -w "%{http_code}\n" --resolve en.wikipedia.org:443:203.0.113.1 https://en.wikipedia.org/wiki/Main_Page
    200
    {{< /text >}}

1.  Delete the `ServiceEntry`:

    {{< text syntax=bash snip_id=dynamic_dns_sidecar_cleanup >}}
    $ kubectl delete serviceentry wikipedia-dynamic
    {{< /text >}}

### Limitations of `DYNAMIC_DNS` resolution {#dynamic-dns-limitations}

* Every entry in `hosts` must be a wildcard. A wildcard does not match its parent domain: `*.wikipedia.org` matches
  `en.wikipedia.org`, but not `wikipedia.org`.
* The `addresses` and `endpoints` fields must be empty.
* Raw TCP traffic is not supported, because it has no hostname for the proxy to read. The port `protocol` must be `HTTP`,
  `HTTP2`, `GRPC`, or `TLS`. For HTTPS traffic, use `TLS`; Istio rejects `HTTPS`.

Ambient mode has [more limitations](#dynamic-dns-ambient-limitations).

## Configure egress gateway traffic to a wildcard host

When all wildcard hosts are served by a single server, the configuration for
egress gateway-based access to a wildcard host is very similar to that of any host, with one exception:
the configured route destination will not be the same as the configured host,
i.e., the wildcard. It will instead be configured with the host of the single server for
the set of domains.

1.  Create an egress `Gateway` for _*.wikipedia.org_ and route rules
    to direct the traffic through the egress gateway and from the egress gateway to the external service:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text bash >}}
$ kubectl apply -f - <<EOF
apiVersion: networking.istio.io/v1
kind: Gateway
metadata:
  name: istio-egressgateway
spec:
  selector:
    istio: egressgateway
  servers:
  - port:
      number: 443
      name: https
      protocol: HTTPS
    hosts:
    - "*.wikipedia.org"
    tls:
      mode: PASSTHROUGH
---
apiVersion: networking.istio.io/v1
kind: DestinationRule
metadata:
  name: egressgateway-for-wikipedia
spec:
  host: istio-egressgateway.istio-system.svc.cluster.local
  subsets:
    - name: wikipedia
---
apiVersion: networking.istio.io/v1
kind: VirtualService
metadata:
  name: direct-wikipedia-through-egress-gateway
spec:
  hosts:
  - "*.wikipedia.org"
  gateways:
  - mesh
  - istio-egressgateway
  tls:
  - match:
    - gateways:
      - mesh
      port: 443
      sniHosts:
      - "*.wikipedia.org"
    route:
    - destination:
        host: istio-egressgateway.istio-system.svc.cluster.local
        subset: wikipedia
        port:
          number: 443
      weight: 100
  - match:
    - gateways:
      - istio-egressgateway
      port: 443
      sniHosts:
      - "*.wikipedia.org"
    route:
    - destination:
        host: www.wikipedia.org
        port:
          number: 443
      weight: 100
EOF
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ kubectl apply -f - <<EOF
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: wikipedia-egress-gateway
  annotations:
    networking.istio.io/service-type: ClusterIP
spec:
  gatewayClassName: istio
  listeners:
  - name: tls
    hostname: "*.wikipedia.org"
    port: 443
    protocol: TLS
    tls:
      mode: Passthrough
    allowedRoutes:
      namespaces:
        from: Same
---
apiVersion: gateway.networking.k8s.io/v1alpha2
kind: TLSRoute
metadata:
  name: direct-wikipedia-to-egress-gateway
spec:
  parentRefs:
  - kind: ServiceEntry
    group: networking.istio.io
    name: wikipedia
  rules:
  - backendRefs:
    - name: wikipedia-egress-gateway-istio
      port: 443
---
apiVersion: gateway.networking.k8s.io/v1alpha2
kind: TLSRoute
metadata:
  name: forward-wikipedia-from-egress-gateway
spec:
  parentRefs:
  - name: wikipedia-egress-gateway
  hostnames:
  - "*.wikipedia.org"
  rules:
  - backendRefs:
    - kind: Hostname
      group: networking.istio.io
      name: www.wikipedia.org
      port: 443
---
apiVersion: networking.istio.io/v1
kind: ServiceEntry
metadata:
  name: wikipedia
spec:
  hosts:
  - "*.wikipedia.org"
  ports:
  - number: 443
    name: https
    protocol: HTTPS
EOF
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

2)  Create a `ServiceEntry` for the destination server, _[www.wikipedia.org](https://www.wikipedia.org)_:

    {{< text bash >}}
    $ kubectl apply -f - <<EOF
    apiVersion: networking.istio.io/v1
    kind: ServiceEntry
    metadata:
      name: www-wikipedia
    spec:
      hosts:
      - www.wikipedia.org
      ports:
      - number: 443
        name: https
        protocol: HTTPS
      resolution: DNS
    EOF
    {{< /text >}}

3)  Send HTTPS requests to
    [https://en.wikipedia.org](https://en.wikipedia.org) and [https://de.wikipedia.org](https://de.wikipedia.org):

    {{< text bash >}}
    $ kubectl exec "$SOURCE_POD" -c curl -- sh -c 'curl -s https://en.wikipedia.org/wiki/Main_Page | grep -o "<title>.*</title>"; curl -s https://de.wikipedia.org/wiki/Wikipedia:Hauptseite | grep -o "<title>.*</title>"'
    <title>Wikipedia, the free encyclopedia</title>
    <title>Wikipedia – Die freie Enzyklopädie</title>
    {{< /text >}}

4)  Check the statistics of the egress gateway's proxy for the counter that corresponds to your
    requests to _*.wikipedia.org_:

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text bash >}}
$ kubectl exec "$(kubectl get pod -l istio=egressgateway -n istio-system -o jsonpath='{.items[0].metadata.name}')" -c istio-proxy -n istio-system -- pilot-agent request GET clusters | grep '^outbound|443||www.wikipedia.org.*cx_total:'
outbound|443||www.wikipedia.org::208.80.154.224:443::cx_total::2
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ kubectl exec "$(kubectl get pod -l gateway.networking.k8s.io/gateway-name=wikipedia-egress-gateway -o jsonpath='{.items[0].metadata.name}')" -c istio-proxy -- pilot-agent request GET clusters | grep '^outbound|443||www.wikipedia.org.*cx_total:'
outbound|443||www.wikipedia.org::208.80.154.224:443::cx_total::2
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

### Cleanup egress gateway traffic to a wildcard host

{{< tabset category-name="config-api" >}}

{{< tab name="Istio APIs" category-value="istio-apis" >}}

{{< text bash >}}
$ kubectl delete serviceentry www-wikipedia
$ kubectl delete gateway istio-egressgateway
$ kubectl delete virtualservice direct-wikipedia-through-egress-gateway
$ kubectl delete destinationrule egressgateway-for-wikipedia
{{< /text >}}

{{< /tab >}}

{{< tab name="Gateway API" category-value="gateway-api" >}}

{{< text bash >}}
$ kubectl delete se wikipedia
$ kubectl delete se www-wikipedia
$ kubectl delete gtw wikipedia-egress-gateway
$ kubectl delete tlsroute direct-wikipedia-to-egress-gateway
$ kubectl delete tlsroute forward-wikipedia-from-egress-gateway
{{< /text >}}

{{< /tab >}}

{{< /tabset >}}

## Wildcard configuration for arbitrary domains

The configuration in the previous section worked because all the `*.wikipedia.org` sites can be served by any one
of the `wikipedia.org` servers. However, this is not always the case. For example, you may want to configure egress
control for access to more general wildcard domains like `*.com` or `*.org`. Configuring traffic to arbitrary
wildcard domains introduces a challenge for Istio gateways; an Istio gateway can only be configured to route traffic
to predefined hosts, predefined IP addresses, or to the original destination IP address of the request.

In the previous section you configured the virtual service to direct traffic to the predefined host `www.wikipedia.org`.
In the general case, however, you don't know the host or IP address that can serve an arbitrary host received in a
request, which leaves the original destination address of the request as the only value with which to route the request.
Unfortunately, when using an egress gateway, the original destination address of the request is lost since the original
request is redirected to the gateway, causing the destination IP address to become the IP address of the gateway.

Although not as easy and somewhat fragile as it relies on Istio implementation details, you can use
[Envoy filters](/docs/reference/config/networking/envoy-filter/) to configure a gateway to support arbitrary domains
by using the [SNI](https://en.wikipedia.org/wiki/Server_Name_Indication) value in an HTTPS, or any TLS, request to
identify the original destination to which to route the request. One example of this configuration approach can be
found in [routing egress traffic to wildcard destinations](/blog/2023/egress-sni/).

## Configure `DYNAMIC_DNS` resolution in ambient mode {#dynamic-dns-ambient}

This section does the same as [Configure direct traffic using `DYNAMIC_DNS` resolution](#dynamic-dns), but in ambient mode.
It needs a different Istio installation from the one in [Before you begin](#before-you-begin). If you followed the previous
sections, complete the [Cleanup](#cleanup) steps first. Then delete the `istio-system` namespace, and remove the
`istio-injection` label from the `default` namespace if you added it:

{{< text syntax=bash snip_id=none >}}
$ kubectl delete namespace istio-system
$ kubectl label namespace default istio-injection-
{{< /text >}}

1.  Install Istio with the ambient profile, and turn on wildcard TLS support for waypoints:

    {{< text syntax=bash snip_id=dynamic_dns_ambient_install >}}
    $ istioctl install --set profile=ambient --skip-confirmation \
        --set values.pilot.env.ENABLE_WILDCARD_HOST_SERVICE_ENTRIES_FOR_TLS=true
    {{< /text >}}

    [`ENABLE_WILDCARD_HOST_SERVICE_ENTRIES_FOR_TLS`](/docs/reference/commands/pilot-discovery/#enable-wildcard-host-service-entries-for-tls)
    is off by default because of the [SNI risk](#dynamic-dns). Turn it on only if you trust the clients in your mesh.
    Without it, HTTP requests to the wildcard host work, but the waypoint closes TLS connections.

1.  Add the `default` namespace to the ambient mesh, and deploy the [curl]({{< github_tree >}}/samples/curl) sample app:

    {{< text syntax=bash snip_id=dynamic_dns_ambient_deploy >}}
    $ kubectl label namespace default istio.io/dataplane-mode=ambient
    $ kubectl apply -f @samples/curl/curl.yaml@
    {{< /text >}}

1.  Deploy a waypoint.

    {{< boilerplate gateway-api-install-crds >}}

    {{< text syntax=bash snip_id=dynamic_dns_ambient_waypoint >}}
    $ istioctl waypoint apply -n default
    ✅ waypoint default/waypoint applied
    {{< /text >}}

1.  Define the `ServiceEntry`, with the `istio.io/use-waypoint` label to attach it to the waypoint:

    {{< text syntax=bash snip_id=dynamic_dns_ambient_apply >}}
    $ kubectl apply -f - <<EOF
    apiVersion: networking.istio.io/v1
    kind: ServiceEntry
    metadata:
      name: wikipedia-dynamic
      labels:
        istio.io/use-waypoint: waypoint
    spec:
      hosts:
      - "*.wikipedia.org"
      location: MESH_EXTERNAL
      ports:
      - number: 80
        name: http
        protocol: HTTP
      - number: 443
        name: tls
        protocol: TLS
      resolution: DYNAMIC_DNS
    EOF
    {{< /text >}}

1.  Send HTTPS requests to two of the Wikipedia sites:

    {{< text syntax=bash snip_id=dynamic_dns_ambient_request >}}
    $ kubectl exec deploy/curl -c curl -- sh -c 'curl -s https://en.wikipedia.org/wiki/Main_Page | grep -o "<title>.*</title>"; curl -s https://de.wikipedia.org/wiki/Wikipedia:Hauptseite | grep -o "<title>.*</title>"'
    <title>Wikipedia, the free encyclopedia</title>
    <title>Wikipedia – Die freie Enzyklopädie</title>
    {{< /text >}}

1.  Confirm that the requests went through the waypoint. The output has one line for each hostname that the waypoint
    connected to:

    {{< text syntax=bash snip_id=dynamic_dns_ambient_check >}}
    $ kubectl exec deploy/waypoint -- pilot-agent request GET clusters | grep '^inbound-vip|443|.*wikipedia.org.*:443::cx_total:'
    inbound-vip|443|tcp|*.wikipedia.org::208.80.154.224:443::cx_total::1
    inbound-vip|443|tcp|*.wikipedia.org::208.80.154.224:443::cx_total::1
    {{< /text >}}

1.  Delete the `ServiceEntry` and the waypoint, and remove the `default` namespace from the ambient mesh:

    {{< text syntax=bash snip_id=dynamic_dns_ambient_cleanup >}}
    $ kubectl delete serviceentry wikipedia-dynamic
    $ istioctl waypoint delete waypoint -n default
    $ kubectl label namespace default istio.io/dataplane-mode-
    {{< /text >}}

### Limitations of `DYNAMIC_DNS` resolution in ambient mode {#dynamic-dns-ambient-limitations}

These limitations are in addition to the [limitations of `DYNAMIC_DNS` resolution](#dynamic-dns-limitations):

* The `ServiceEntry` must use a waypoint. Without one, connections to the matching hosts fail, even if they worked
  before you created the `ServiceEntry`.
* The waypoint supports only `HTTP` and `TLS` ports. Istio accepts `HTTP2` and `GRPC` ports, but requests to them fail.
* The `location` must be `MESH_EXTERNAL`.
* The `REGISTRY_ONLY` outbound traffic policy does not block hosts that have no `ServiceEntry`.

## Cleanup

* Shutdown the [curl]({{< github_tree >}}/samples/curl) service:

    {{< text bash >}}
    $ kubectl delete -f @samples/curl/curl.yaml@
    {{< /text >}}

* Uninstall Istio from your cluster:

    {{< text bash >}}
    $ istioctl uninstall --purge -y
    {{< /text >}}
