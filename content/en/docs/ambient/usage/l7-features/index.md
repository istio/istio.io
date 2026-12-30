---
title: Use Layer 7 features
description: Supported features when using a L7 waypoint proxy.
weight: 50
owner: istio/wg-networking-maintainers
test: no
---

By adding a waypoint proxy to your traffic flow you can enable more of [Istio's features](/docs/concepts). Waypoints are configured using the {{< gloss "gateway api" >}}Kubernetes Gateway API{{< /gloss >}}.

{{< warning >}}
Usage of VirtualService with the ambient data plane mode is considered Alpha. Mixing with Gateway API configuration is not supported, and will lead to undefined behavior.
{{< /warning >}}

{{< warning >}}
`EnvoyFilter` is Istio's break-glass API for advanced configuration of Envoy proxies. Please note that *`EnvoyFilter` is not currently supported for any existing Istio version with waypoint proxies*. While it may be possible to use `EnvoyFilter` with waypoints in limited scenarios, its use is not supported, and is actively discouraged by the maintainers. The alpha API may break in future releases as it evolves. We expect official support will be provided at a later date.
{{< /warning >}}

## Route and policy attachment

The Gateway API defines the relationship between objects (such as routes and gateways) in terms of *attachment*.

* Route objects (such as [HTTPRoute](https://gateway-api.sigs.k8s.io/api-types/httproute/)) include a way to reference the **parent** resources it wants to attach to.
* Policy objects are considered [*metaresources*](https://gateway-api.sigs.k8s.io/geps/gep-713/): objects that augments the behavior of a **target** object in a standard way.

The tables below show the type of attachment that is configured for each object.

## Traffic routing

With a waypoint proxy deployed, you can use the following traffic route types:

|  Name  | Feature Status | Attachment |
| --- | --- | --- |
| [`HTTPRoute`](https://gateway-api.sigs.k8s.io/guides/http-routing/) | Beta | `parentRefs` |
| [`TLSRoute`](https://gateway-api.sigs.k8s.io/guides/tls) | Alpha | `parentRefs` |
| [`TCPRoute`](https://gateway-api.sigs.k8s.io/guides/tcp/) | Alpha | `parentRefs` |

Refer to the [traffic management](/docs/tasks/traffic-management/) documentation to see the range of features that can be implemented using these routes.

## Security

Without a waypoint installed, you can only use [Layer 4 security policies](/docs/ambient/usage/l4-policy/). By adding a waypoint, you gain access to the following policies:

|  Name  | Feature Status | Attachment |
| --- | --- | --- |
| [`AuthorizationPolicy`](/docs/reference/config/security/authorization-policy/) (including L7 features) | Beta | `targetRefs` |
| [`RequestAuthentication`](/docs/reference/config/security/request_authentication/) | Beta | `targetRefs` |

### Considerations for authorization policies {#considerations}

In ambient mode, authorization policies can either be *targeted* (for ztunnel enforcement) or *attached* (for waypoint enforcement). For waypoint enforcement, use `targetRefs` to attach policies to supported resources, such as the `Gateway` defining the waypoint, or a `Service` which uses that waypoint. With experimental HTTPRoute authorization enabled, you can also [attach a policy to an HTTPRoute](#attach-to-an-httproute).

The ztunnel cannot enforce L7 policies. If a policy with rules matching L7 attributes is targeted with a workload selector (rather than attached with a `targetRef`), such that it is enforced by a ztunnel, it fails closed: rules matching L7 attributes are omitted from `ALLOW` policies, while `DENY` policies treat L7 attributes as matching all traffic and are enforced on their remaining L4 attributes. Both outcomes are more restrictive than the policy as written.

A policy attached to a waypoint is only enforced for traffic that actually reaches the waypoint. Traffic can bypass the waypoint, and its Layer 7 policies, when the waypoint does not exist or has no address, or when the traffic type does not match the traffic the waypoint handles (see [Waypoint traffic types](/docs/ambient/usage/waypoint/#waypoint-traffic-types)). To require that traffic traverses the waypoint, pair the waypoint policy with an `AuthorizationPolicy` enforced by ztunnel that allows only the waypoint's identity. See [Require traffic to traverse the waypoint](/docs/ambient/usage/waypoint/#require-waypoint).

See [the L4 policy guide](/docs/ambient/usage/l4-policy/) for more information, including when to attach policies to waypoints for TCP-only use cases.

## Observability

The [full set of Istio traffic metrics](/docs/reference/config/metrics/) are exported by a waypoint proxy.

## Extension

As the waypoint proxy is a deployment of {{< gloss >}}Envoy{{< /gloss >}}, some of the extension mechanisms that are available for Envoy in {{< gloss "sidecar">}}sidecar mode{{< /gloss >}} are also available to waypoint proxies.

|  Name  | Feature Status | Attachment |
| --- | --- | --- |
| `TrafficExtension` ‡ | Alpha | `targetRefs` |
| `WasmPlugin` † | Alpha | `targetRefs` |

‡ [Read more on how to extend waypoints with Lua scripts](/docs/ambient/usage/extend-waypoint-lua/).
† [Read more on how to extend waypoints with WebAssembly plugins](/docs/ambient/usage/extend-waypoint-wasm/).

Extension configurations are considered policy by the Gateway API definition.

## Scoping routes or policies

A route or policy can be scoped to apply to all traffic traversing a waypoint proxy, or only specific services. An authorization policy can also be scoped to requests matching a specific `HTTPRoute`.

### Attach to the entire waypoint proxy

To attach a route or a policy to the entire waypoint — so that it applies to all traffic enrolled to use it — set `Gateway` as the `parentRefs` or `targetRefs` value, depending on the type.

To scope an `AuthorizationPolicy` policy to apply to the waypoint named `default` for the `default` namespace:

{{< text yaml >}}
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: view-only
  namespace: default
spec:
  targetRefs:
  - kind: Gateway
    group: gateway.networking.k8s.io
    name: default
  action: ALLOW
  rules:
  - from:
    - source:
        namespaces: ["default", "istio-system"]
    to:
    - operation:
        methods: ["GET"]
{{< /text >}}

### Attach to a specific service

You can also attach a route to one or more specific services within the waypoint. Set `Service` as the `parentRefs` or `targetRefs` value, as appropriate.

To apply the `reviews` HTTPRoute to the `reviews` service in the `default` namespace:

{{< text yaml >}}
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: reviews
  namespace: default
spec:
  parentRefs:
  - group: ""
    kind: Service
    name: reviews
    port: 9080
  rules:
  - backendRefs:
    - name: reviews-v1
      port: 9080
      weight: 90
    - name: reviews-v2
      port: 9080
      weight: 10
{{< /text >}}

### Attach to an HTTPRoute

{{< warning >}}
HTTPRoute-targeted authorization is experimental and requires `ENABLE_GATEWAY_API_HTTPROUTE_AUTH=true` on `istiod`. Use a control plane version that supports this feature for waypoints, and enable it on each revision managing the affected waypoints before applying these policies.
{{< /warning >}}

To authorize requests matching a particular route, set `kind: HTTPRoute` and `group: gateway.networking.k8s.io` in the authorization policy's `targetRefs`. The policy and route must be in the same namespace. Only the `ALLOW` and `DENY` actions are currently supported, and a policy targeting HTTPRoutes cannot also target resources of other kinds.

The route must be attached to a supported parent and processed by a waypoint. For example, the `reviews` route above attaches to the `reviews` Service; that Service must be enrolled to use a waypoint. Attaching an authorization policy to a route does not deploy a waypoint or enroll a Service.

The following policy allows requests from the `productpage` service account in the `default` namespace when they match the `reviews` HTTPRoute:

{{< text yaml >}}
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: reviews-route
  namespace: default
spec:
  targetRefs:
  - kind: HTTPRoute
    group: gateway.networking.k8s.io
    name: reviews
  action: ALLOW
  rules:
  - from:
    - source:
        serviceAccounts: ["default/productpage"]
{{< /text >}}

If there are no other applicable `ALLOW` policies, requests matching this route from other service accounts are denied. Requests that do not match this route are unaffected by this policy.

The policy attaches to the entire targeted HTTPRoute, not an individual matching rule or backend. Its `spec.rules` further constrain which requests match the policy's action, for example by HTTP method or path. In this example, the `ALLOW` rule applies whether the route selects `reviews-v1` or `reviews-v2`. If the route is attached to multiple supported parents, the policy follows the route; it is not limited to one parent.

#### Combine route policies with service and waypoint policies

Route policies use the same additive authorization semantics as other Istio authorization policies:

* A matching `DENY` policy denies the request, whether attached to the route or otherwise applicable to the request.
* If any applicable `ALLOW` policies exist, matching any one of them is sufficient to pass the `ALLOW` check. Route-level `ALLOW` policies are combined with applicable service- and waypoint-level `ALLOW` policies, not checked as an additional requirement.
* If no applicable `ALLOW` policies exist, the request passes the `ALLOW` check. Existing `CUSTOM` authorization still applies.

For example, the waypoint-wide `view-only` policy above allows `GET` requests from the `default` and `istio-system` namespaces. Adding the `reviews-route` policy does **not** restrict those requests to the `productpage` service account. Instead, it additionally allows that service account to use other methods on the `reviews` route, unless an applicable policy denies them.

To deny `POST` requests on this route even when another `ALLOW` policy permits them, attach a separate `DENY` policy:

{{< text yaml >}}
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: reviews-route-deny-post
  namespace: default
spec:
  targetRefs:
  - kind: HTTPRoute
    group: gateway.networking.k8s.io
    name: reviews
  action: DENY
  rules:
  - to:
    - operation:
        methods: ["POST"]
{{< /text >}}

Route-targeted policies do not secure other routes or traffic that bypasses the waypoint. Use service- or waypoint-scoped policies for a baseline that applies across routes, and [require traffic to traverse the waypoint](/docs/ambient/usage/waypoint/#require-waypoint) when enforcing Layer 7 access control.
