# Resources, Matching and Limits

## Availability and roles
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/README.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/CHANGELOG/1.7-CHANGELOG.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/roles-and-personas.md

| Resource | Standard since |
|---|---|
| GatewayClass, Gateway, HTTPRoute | v0.5.0 |
| ReferenceGrant | v0.6.0 (`v1` from v1.5) |
| GRPCRoute | v1.1.0 |
| BackendTLSPolicy | v1.4.0 |
| TLSRoute, ListenerSet | v1.5.0 |
| TCPRoute, UDPRoute | v1.6.0 |

Ownership: the infrastructure provider writes GatewayClass, the cluster operator writes Gateway, and application developers write Routes only.

## Gateway and listeners
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/gateway_types.go ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/gateway.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/gatewayclass.md

- Creating a Gateway may provision a cloud load balancer or proxy. Treat it as an infrastructure change.
- Up to 64 listeners per Gateway; use ListenerSets beyond that.
- `tls` is required for HTTPS and TLS and invalid for HTTP, TCP and UDP.
- `allowedRoutes.namespaces.from` defaults to `Same`; other values are `All` and `Selector`.
- Set labels and annotations for generated resources, such as cloud load balancer settings, in `spec.infrastructure` (Extended).
- `GatewayClass.spec.parametersRef` points to an implementation-specific custom resource or ConfigMap.

## Attachment and hostnames
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/traffic-matching.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/hostnames.md

- `parentRefs` can name a Gateway, a ListenerSet or, in a mesh, a Service. `sectionName` or `port` narrows it. With neither, the route attaches to all listeners.
- A wildcard is allowed only as the leftmost label. `*.example.com` matches `a.example.com` and `a.b.example.com`, not `example.com`. IP addresses are never valid hostnames.
- A request goes to exactly one listener. If no route there matches, it is dropped; no other listener is tried.

## HTTPRoute
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/httproute_types.go ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/httproute.md

- Limits: 16 hostnames, 16 rules, 64 matches per rule, 128 matches in total. Split a large Ingress into several HTTPRoutes; routes for one hostname merge.
- Matches in a rule are ORed; conditions inside one match are ANDed. The default match is `PathPrefix /`.
- Precedence: more specific hostname, `Exact` path, longest prefix, method, most headers, most query parameters, oldest route, `{namespace}/{name}`, first rule. The place of `RegularExpression` in this order is implementation-specific.
- `URLRewrite` and `RequestRedirect` cannot be combined. `RequestRedirect` cannot be used with `backendRefs`. `ReplacePrefixMatch` needs exactly one `PathPrefix` match.
- `timeouts.request` covers the whole transaction, `timeouts.backendRequest` one attempt. `"0s"` disables; other values must be at least 1ms.
- `retry` is Standard since v1.7. `attempts` defaults to 1 and 0 disables retries. Backoff behavior is implementation-specific.
- Service port `appProtocol` selects the backend protocol. Conformance covers `kubernetes.io/h2c` and `kubernetes.io/ws`.

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: orders
  namespace: shop
spec:
  parentRefs:
    - name: shared
      namespace: infra
      sectionName: https
  hostnames: [orders.example.com]
  rules:
    - name: beta
      matches:
        - path: {type: PathPrefix, value: /}
          headers:
            - {name: x-beta, value: "true"}
      backendRefs:
        - {name: orders-beta, port: 8080}
    - name: main
      timeouts:
        request: 30s
        backendRequest: 10s
      retry:
        attempts: 2
        codes: [502, 503]
      backendRefs:
        - {name: orders, port: 8080}
```

## GRPCRoute, TLSRoute, TCPRoute, UDPRoute
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/grpcroute.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/tlsroute.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/tcproute.md

- **GRPCRoute:** keep it on a different hostname from any HTTPRoute on the same listener. For plain gRPC load balancing, HTTPRoute is enough.
- **TLSRoute:** routes on SNI, and `hostnames` is required. `Passthrough` is mandatory for conformance; `Terminate` and both modes on one port (`TLSRouteModeMixed`) are optional features. `tls.mode` must be set on TLS listeners. In `Terminate` mode the backend receives unencrypted TCP unless a BackendTLSPolicy applies.
- **TCPRoute:** one rule, 1 to 16 backends, no hostnames, matches or filters. Weight applies per connection, and is Extended.

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: TLSRoute
metadata:
  name: vault
  namespace: vault
spec:
  parentRefs:
    - name: shared
      namespace: infra
      sectionName: tls-passthrough    # listener: protocol TLS, tls.mode Passthrough
  hostnames: [vault.example.com]
  rules:
    - backendRefs:
        - {name: vault, port: 8200}
```

## ListenerSet
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/listenerset.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/listenerset_types.go

Lets a team add its own hostname and certificate to a shared Gateway. This is the closest match to per-Ingress `spec.tls`.

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: shared
  namespace: infra
spec:
  gatewayClassName: example
  allowedListeners:
    namespaces:
      from: Selector            # default is None
      selector:
        matchLabels:
          kubernetes.io/metadata.name: shop
  listeners:
    - {name: http, port: 80, protocol: HTTP}
---
apiVersion: gateway.networking.k8s.io/v1
kind: ListenerSet
metadata:
  name: shop-tls
  namespace: shop
spec:
  parentRef:
    group: gateway.networking.k8s.io
    kind: Gateway
    name: shared
    namespace: infra
  listeners:
    - name: shop
      port: 443
      protocol: HTTPS
      hostname: shop.example.com
      tls:
        certificateRefs:
          - name: shop-example-com
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: shop
  namespace: shop
spec:
  parentRefs:
    - group: gateway.networking.k8s.io
      kind: ListenerSet         # not the Gateway
      name: shop-tls
      sectionName: shop
  hostnames: [shop.example.com]
  rules:
    - backendRefs:
        - {name: web, port: 8080}
```

Conflict priority: Gateway listeners, then the older ListenerSet, then `{namespace}/{name}` alphabetically. The loser gets no traffic.

## ReferenceGrant
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/referencegrant.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/security.md

- Create it in the **target** namespace. Each `from` entry names one namespace; `to` can name one object. Grants add up, and removing one takes effect at runtime.
- Needed for cross-namespace certificate Secrets and backend Services. Not used for attaching a Route to a Gateway.
- An implementation may skip the check only if another mechanism protects the target, and must document that.

## Policy attachment and BackendTLSPolicy
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/policy-attachment.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/policy/backendtlspolicy.md

- The policy attachment pattern is still described as experimental. Policies point at Gateway API objects; to point the other way, use an `extensionRef` filter.
- BackendTLSPolicy: same namespace as the Service. `validation.hostname` is required, with no wildcard or IP. Set exactly one of `caCertificateRefs` or `wellKnownCACertificates: System`. At most 5 `subjectAltNames` (Extended).
- Use one `targetRef` per policy. The v1.7.1 schema accepts up to 16, but the API says implementations should not support more than one.

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: BackendTLSPolicy
metadata:
  name: payments-api
  namespace: payments
spec:
  targetRefs:
    - group: ""
      kind: Service
      name: payments-api
  validation:
    hostname: payments-api.payments.svc
    caCertificateRefs:
      - group: ""
        kind: ConfigMap
        name: internal-ca        # key: ca.crt
```

## Mesh routes (GAMMA)
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/mesh/mesh-overview.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/mesh/gamma.md

- Attach a route with `parentRefs` of `kind: Service`, `group: ""`. No Gateway or GatewayClass is involved.
- Once a Service has any route, requests matching none are **rejected**.
- A producer route, in the Service's namespace, affects all clients. A consumer route, in another namespace, affects only clients in that namespace.
- For installing or operating the mesh itself, use the `istio`, `linkerd` or `service-mesh` skill.

## Inference Extension
> Source: https://github.com/kubernetes-sigs/gateway-api-inference-extension/blob/main/README.md ; https://github.com/kubernetes-sigs/gateway-api-inference-extension/blob/main/site-src/api-types/inferencepool.md

- `InferencePool` (`inference.networking.k8s.io/v1`) selects model-serving pods and is used as an HTTPRoute `backendRef`. It needs a Gateway that supports ext-proc.
- Fields: `selector`, `targetPorts`, `endpointPickerRef` (optional since extension v1.5.0). With `failureMode: FailOpen`, the gateway picks an endpoint itself when the picker is down.
- The repository is being split. The InferencePool API and its conformance tests are moving to `kubernetes-sigs/gateway-api`. The endpoint picker, InferenceObjective and InferenceModelRewrite moved to the separate llm-d project. Do not write new manifests for those from this repository's older docs.

## Sources
- https://github.com/kubernetes-sigs/gateway-api/blob/main/README.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/CHANGELOG/1.7-CHANGELOG.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/gateway_types.go
- https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/httproute_types.go
- https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/listenerset_types.go
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/roles-and-personas.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/traffic-matching.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/hostnames.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/security.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/mesh/mesh-overview.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/mesh/gamma.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/gateway.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/gatewayclass.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/httproute.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/grpcroute.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/tlsroute.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/tcproute.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/listenerset.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/referencegrant.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/policy-attachment.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/policy/backendtlspolicy.md
- https://github.com/kubernetes-sigs/gateway-api-inference-extension/blob/main/README.md
- https://github.com/kubernetes-sigs/gateway-api-inference-extension/blob/main/site-src/api-types/inferencepool.md

Fetched: 2026-12-24
