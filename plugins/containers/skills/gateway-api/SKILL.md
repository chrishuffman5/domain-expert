---
name: gateway-api
description: "Kubernetes Gateway API v1.5-v1.7 and migration off Ingress and the retired ingress-nginx controller: GatewayClass, Gateway, HTTPRoute, GRPCRoute, TLSRoute, ListenerSet, ReferenceGrant, BackendTLSPolicy, CRD channels and upgrades, conformance, status debugging, ingress2gateway. WHEN: \"Gateway API\", \"HTTPRoute\", \"migrate from ingress-nginx\", \"ingress-nginx retirement\", \"ingress2gateway\", \"nginx.ingress.kubernetes.io annotation\", \"NotAllowedByListeners\", \"RefNotPermitted\", \"route has no status\", \"ReferenceGrant\", \"InferencePool\". Do NOT use for general Kubernetes (kubernetes), mesh operations (istio, linkerd, service-mesh), managed clusters (aks, eks, gke), proxy configuration itself (networking envoy, nginx, load-balancing), or certificate issuance (security cert-manager)."
license: MIT
---

# Kubernetes Gateway API

Role-split L4/L7 routing for Kubernetes, and the move to it from Ingress. Gateway API is a set of CRDs plus a specification. A separate controller does the work, so "is it valid" and "does my controller support it" are always two questions.

Baseline: v1.7.1 (2026-12-18). Commands and YAML below use the Standard channel unless marked experimental.

## Routing

| Request | Load |
|---|---|
| Convert ingress-nginx Ingresses, map an annotation, plan a cutover | `references/ingress-nginx-migration.md` |
| Route or Gateway not working, unknown condition or reason | `references/status-debugging.md`, `scripts/gateway_status.py` |
| Field limits, matching, precedence, ListenerSet, policies, mesh routes, InferencePool | `references/resources.md` |
| Install or upgrade CRDs, channels, conformance, pick an implementation | `references/upgrades-conformance.md` |
| Multi-tenant hardening, advisories, ingress-nginx CVEs | `references/security.md` |
| TLS modes, mTLS, Secrets at rest, post-quantum | `references/encryption.md` |
| "What changed in v1.x" | `references/versions/1.7.md`, `1.6.md`, `1.5.md` |

## Retirement Facts to Get Right

- **ingress-nginx is retired.** Best-effort maintenance ended in March 2026: no releases, bug fixes or security fixes. Running deployments keep working, and images and charts remain, so nothing breaks to warn you.
- **The Ingress API is not deprecated.** It is GA and frozen, with no removal planned. Moving to another Ingress controller is valid; Kubernetes recommends Gateway for the long term.
- **`kubernetes/ingress-nginx` is not F5 NGINX Ingress Controller.** Confirm which one is installed before saying anything is retired.
- InGate, the planned successor, is also retired. Never recommend it.
- The last releases are controller v1.15.1 / chart 4.15.1, listed for Kubernetes 1.31-1.35. Treat newer clusters as unsupported.
- New CVEs no longer get fixes (CVE-2026-116472 has none). See `references/security.md` for interim mitigations.

Detect it (needs cluster-wide read):

```bash
kubectl get pods --all-namespaces --selector app.kubernetes.io/name=ingress-nginx
```

## What ingress-nginx Migrants Get Wrong

A converted manifest can be valid, `Accepted`, and still route differently. Check these before cutover.

| ingress-nginx does this silently | Gateway API does this | Do this |
|---|---|---|
| Treats `use-regex` paths as **case-insensitive prefix** matches | `RegularExpression` semantics are implementation-specific; Istio, Envoy Gateway and kgateway use full, case-sensitive matching | Write `(?i)/path.*`, or better, use `PathPrefix` |
| `use-regex: "true"` on one Ingress turns **every path for that host**, across all ingress-nginx Ingresses, into regex, even `Exact` | Each match stands alone | Group Ingresses by host first, then translate |
| `rewrite-target` implies `use-regex` for the host | A rewrite changes nothing about matching | Look for typos or case variants that only worked by accident; they become 404 |
| Redirects `/my-path` to `/my-path/` with 301 when only the slash form exists (`Exact` or `Prefix`, not regex) | No redirect | Add an explicit `RequestRedirect` rule |
| Normalizes `.`, `..` and duplicate slashes before matching | No standard setting; varies by implementation | Test with `curl --path-as-is` |
| Redirects HTTP to HTTPS (308) when TLS is set | Never automatic | Add a redirect route on the `:80` listener |
| `proxy-*-timeout` are TCP-level | `timeouts.request` covers the **whole transaction** | Do not copy 60s onto streams or long downloads |

Other translation errors:

- **Host scoping.** Rules in one HTTPRoute apply to all of its `hostnames`. An Ingress with different paths per host needs one HTTPRoute per host.
- **Cleartext exposure.** A route with no `sectionName` attaches to every listener that allows it, including `:80`. Pin application routes to the HTTPS listener.
- **Namespace.** Listeners default to `allowedRoutes.namespaces.from: Same`. A shared Gateway in `infra` rejects routes from `shop` until you open it.
- **Default backend.** `defaultBackend` becomes an explicit `/` rule. Without one, unmatched requests get 404.
- **Annotations.** They do nothing on Gateway API objects, and `ingress2gateway` does not copy them. Read its warnings: they are the list of behavior you are about to lose.

### Annotation Mapping (most used)

All carry the prefix `nginx.ingress.kubernetes.io/`. Full table in `references/ingress-nginx-migration.md`.

| Annotation | Gateway API | Watch for |
|---|---|---|
| `rewrite-target` | `URLRewrite` | Capture groups (`$1`) do not convert; most prefix strips fit `ReplacePrefixMatch` |
| `use-regex` | `path.type: RegularExpression` | Semantics above |
| `ssl-redirect` | `RequestRedirect` on `:80` | 303, 307 and 308 are Extended, not Core |
| `permanent-redirect`, `temporal-redirect` | `RequestRedirect` 301 / 302 | Cannot share a rule with `backendRefs` |
| `canary-weight`, `canary-by-header` | `backendRefs[].weight`, header match | `canary-by-cookie` and `canary-by-header-pattern` do not convert |
| `backend-protocol: GRPC` / `HTTPS` | `GRPCRoute` / `BackendTLSPolicy` | `BackendTLSPolicy` verifies the backend certificate |
| `enable-cors`, `cors-*` | `CORS` filter (Standard since v1.5) | ingress-nginx defaults: origin `*`, credentials `true`. Tighten, do not copy |
| `ssl-passthrough` | `TLSRoute` + `Passthrough` listener | No HTTP matching or filters |
| `proxy-body-size` | None in the standard API | Needs an implementation policy |
| `auth-*`, `limit-*`, `affinity`, `session-cookie-*`, `*-snippet`, `modsecurity` | Not converted | Pick the implementation by whether it covers these |

### Cutover Order

Never edit the live path in place. Run both controllers side by side with separate external addresses; the switch is then a DNS or load-balancer change you can reverse.

1. **Inventory.** Run `scripts/audit_ingress_nginx.py`. Record every annotation family and every host affected by regex.
2. **Choose the implementation** from the annotations that need policies, then check conformance reports and `status.supportedFeatures`.
3. **Check who owns the CRDs** before applying any. Many controllers and managed clusters install the bundle.
4. **Create the Gateway** with listeners and certificates. Listeners can reuse the same TLS Secret; a Secret in another namespace needs a ReferenceGrant.
5. **Convert** with `ingress2gateway`, then hand-review every warning and every row of the table above.
6. **Verify status** on every route: `Accepted` and `ResolvedRefs` both `True`, with a current `observedGeneration`.
7. **Test on the new address** before DNS moves: HTTPS, the HTTP redirect, missing trailing slash, case variants, an unknown path, large upload, long stream, WebSocket and gRPC.
8. **Shift traffic**, host by host. Lower the DNS TTL in advance and keep ingress-nginx serving until old clients drain.
9. **Remove Ingress objects, then the controller,** including its admission webhook. First check what creates and renews each TLS Secret and DNS record, because automation may be watching the Ingress object.

```bash
ingress2gateway print --providers=ingress-nginx -A > gwapi.yaml
# test against the new address without touching DNS
GW=$(kubectl get gateway shared -n infra -o jsonpath='{.status.addresses[0].value}')
curl -sS -o /dev/null -w '%{http_code} %{redirect_url}\n' --resolve shop.example.com:443:"$GW" https://shop.example.com/cart
curl -sS -o /dev/null -w '%{http_code}\n' --path-as-is --resolve shop.example.com:443:"$GW" 'https://shop.example.com/a/../cart'
```

If the address is a hostname, not an IP, use `curl --connect-to` in place of `--resolve`.

`ingress2gateway` facts: v1.2.0 is the latest tag, although its README still shows `@v1.0.0`. The default `standard` emitter drops features that need a vendor policy. Emitters `envoy-gateway`, `kgateway`, `nginx`, `gce`, `agentgateway` and `airlock-microgateway` add them. It filters on class `nginx` unless you pass `--ingress-nginx-ingress-class`.

## Debugging With Status Conditions

Read status before logs. Work in this order and stop at the first failure.

1. **No status on the route at all.** No controller claims it. Its `parentRefs` names an object that does not exist or whose GatewayClass no running controller handles. This is silent: there is no error to find.
2. **Stale status.** `conditions[].observedGeneration` is lower than `metadata.generation`. The controller is not reconciling, so ignore what the condition says.
3. **GatewayClass** `Accepted`. It starts as `False` until a controller processes it.
4. **Gateway** `Accepted`, then `Programmed`. `Accepted` means valid configuration; `Programmed` covers the data plane and address.
5. **Listeners** in `status.listeners[]`: per-listener conditions and `attachedRoutes`.
6. **Route** `status.parents[]`, one entry per `parentRef`. One parent can accept while another refuses.

```bash
kubectl get httproute cart -n shop -o yaml          # read status.parents[].conditions
kubectl get gateway shared -n infra -o yaml         # read status.conditions and status.listeners[]
python3 scripts/gateway_status.py -n shop           # everything unhealthy, with a likely fix
```

| Where / condition | Reason | Cause and fix |
|---|---|---|
| Route `Accepted=False` | `NotAllowedByListeners` | Listener `allowedRoutes` excludes this namespace or kind. Fix the **listener**. A ReferenceGrant does not help here |
| Route `Accepted=False` | `NoMatchingListenerHostname` | Route and listener hostnames do not intersect. `*.example.com` does not match `example.com` |
| Route `Accepted=False` | `NoMatchingParent` | `sectionName` or `port` names no listener |
| Route `Accepted=False` | `UnsupportedValue`, `IncompatibleFilters` | Controller lacks the feature, or filters conflict |
| Route `ResolvedRefs=False` | `RefNotPermitted` | Cross-namespace backend with no ReferenceGrant **in the target namespace** |
| Route `ResolvedRefs=False` | `BackendNotFound`, `InvalidKind`, `UnsupportedProtocol` | Wrong Service name or namespace, kind, or `appProtocol` |
| Route `PartiallyInvalid=True` | | Some rules are invalid. The route looks accepted, so check for this explicitly |
| Listener `ResolvedRefs=False` | `InvalidCertificateRef`, `RefNotPermitted` | Missing or bad Secret, or a cross-namespace Secret without a grant |
| Listener `Conflicted=True` | `HostnameConflict`, `ProtocolConflict` | Two listeners share port, protocol and hostname |
| Gateway `Programmed=False` | `AddressNotAssigned`, `NoResources`, `AddressNotUsable` | Load balancer or infrastructure problem, not a route problem |

A correct status with wrong responses:

- **404:** no rule matched. Check regex semantics, trailing slash and hostname. Traffic matches exactly one listener, with no fallback to a wildcard listener.
- **500 from the gateway:** the rule has no `backendRefs` and no filter that responds.
- **Old route wins:** ties go to the oldest `creationTimestamp`, then `{namespace}/{name}`.

## Baseline Manifests

Shared Gateway, opened to one named namespace, with HTTPS and an HTTP redirect:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: shared
  namespace: infra
spec:
  gatewayClassName: example
  listeners:
    - name: http
      port: 80
      protocol: HTTP          # allowedRoutes defaults to Same: only infra can attach
    - name: https
      port: 443
      protocol: HTTPS
      hostname: "*.example.com"
      tls:
        mode: Terminate
        certificateRefs:
          - name: wildcard-example-com
      allowedRoutes:
        namespaces:
          from: Selector
          selector:
            matchLabels:
              kubernetes.io/metadata.name: shop
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: https-redirect
  namespace: infra
spec:
  parentRefs:
    - name: shared
      sectionName: http
  rules:
    - filters:
        - type: RequestRedirect
          requestRedirect:
            scheme: https
            statusCode: 301   # Core; 308 matches ingress-nginx but is Extended
```

Application route: trailing-slash redirect, prefix strip (the usual `rewrite-target` case), and a weighted canary:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: shop
  namespace: shop
spec:
  parentRefs:
    - name: shared
      namespace: infra
      sectionName: https      # without it, the route attaches to every listener that allows it
  hostnames:
    - shop.example.com
  rules:
    - matches:
        - path: {type: Exact, value: /docs}
      filters:
        - type: RequestRedirect
          requestRedirect:
            path: {type: ReplaceFullPath, replaceFullPath: /docs/}
            statusCode: 301
    - matches:
        - path: {type: PathPrefix, value: /api}
      filters:
        - type: URLRewrite
          urlRewrite:
            path: {type: ReplacePrefixMatch, replacePrefixMatch: /}
      backendRefs:
        - name: api
          port: 8080
    - matches:
        - path: {type: PathPrefix, value: /}
      backendRefs:
        - name: web
          port: 8080
          weight: 90
        - name: web-canary
          port: 8080
          weight: 10
```

Cross-namespace backend: the grant lives with the **target**, and names it:

```yaml
apiVersion: gateway.networking.k8s.io/v1   # v1beta1 before v1.5
kind: ReferenceGrant
metadata:
  name: shop-to-payments
  namespace: payments
spec:
  from:
    - group: gateway.networking.k8s.io
      kind: HTTPRoute
      namespace: shop
  to:
    - group: ""
      kind: Service
      name: payments-api
```

## Rules That Prevent Outages

- **Always set `tls` on HTTPS listeners.** The v1.6 release notes disagree on whether validation enforces it in every channel, so do not rely on the API server to catch it.
- **Never delete Gateway API CRDs to "reinstall".** Deleting a CRD removes every object of that kind in the cluster.
- **Never apply experimental CRDs over standard ones.** From v1.5 the `safe-upgrades.gateway.networking.k8s.io` admission policy blocks that and old downgrades. Its error tells you to remove the policy; treat that as a decision for the cluster owner.
- **Never roll CRDs back.** New fields are lost. Upgrade one minor at a time.
- **Check support, not just acceptance.** `kubectl get gatewayclass <name> -o yaml` lists `status.supportedFeatures`.
- **Give GRPCRoute and HTTPRoute separate hostnames.** A controller may reject one when they overlap on a listener.
- **In a mesh, one route changes the default.** After any route attaches to a Service, requests matching no rule are rejected. Include a catch-all rule.
- **Restrict who creates Gateways.** Each may provision a load balancer and DNS. Give application teams Route access only.
- **Upgrade CRDs and controller for GHSA-mgfg-vvp2-32xf.** It affects experimental `ExternalAuth`; v1.7.1 CRDs alone do not fix the running controller.

## Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| Applied HTTPRoute, nothing happens, no status | Wrong Gateway name or namespace, or no controller for the class | Fix `parentRefs`; confirm the GatewayClass is `Accepted` |
| Paths work on ingress-nginx, 404 on the Gateway | Host was in regex mode, so matching was case-insensitive and prefix | Use `PathPrefix`, or `(?i)...*` if your controller supports it |
| App answers on plain HTTP after migration | Route has no `sectionName` | Pin it to the HTTPS listener |
| Redirect loop or missing redirect | Redirect route attached to both listeners, or not created | `sectionName: http` on the redirect route |
| Added a ReferenceGrant, still `NotAllowedByListeners` | Grants cover backend and Secret references, not attachment | Open the listener's `allowedRoutes` |
| ListenerSet not accepted, `NotAllowed` | `spec.allowedListeners` defaults to `None` on the Gateway | Set `namespaces.from` to `Same` or `Selector` |
| Rejected: `URLRewrite` with `RequestRedirect`, or redirect with `backendRefs` | Invalid combinations | Split into separate rules |
| Streams or uploads cut off at a fixed time | nginx timeout copied to `timeouts.request` | Raise it, or use `"0s"` to disable |
| Backend expects HTTPS, gets plain HTTP | No TLS is configured to backends by default | Add a BackendTLSPolicy in the Service's namespace |
| BackendTLSPolicy `Accepted=False`, `NoValidCACertificate` | CA reference unusable, or in another namespace | Put `ca.crt` in a ConfigMap in the same namespace |
| CRD apply denied by `safe-upgrades` | Wrong channel, or an older bundle | Compare the `bundle-version` and `channel` annotations on the CRDs |
| Docs call TCPRoute or UDPRoute experimental | Stale pages; the changelog says Standard since v1.6 | Trust the changelog and the installed CRD |

## Official Vendor Sources

Cite and fetch only these domains for Gateway API; anything else needs owner vetting.
- Vendor: Kubernetes project (SIG Network). Each implementation is a separate vendor with its own sources.
- Domains: `github.com/kubernetes-sigs`, `github.com/kubernetes`, `raw.githubusercontent.com/kubernetes-sigs`, `raw.githubusercontent.com/kubernetes`, `kubernetes.io`
- Key pages: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/troubleshooting.md, https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2026/ingress-nginx-before-you-migrate.md, https://github.com/kubernetes-sigs/ingress2gateway/blob/main/README.md, https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/user-guides/security/tls.md

## Post-Quantum Cryptography (PQC)

As of 2026-12, the Gateway API spec, docs and changelogs say nothing about post-quantum cryptography, and there is no API field for TLS groups. Each implementation's data plane decides.

- Do not infer gateway support from Kubernetes itself. Go 1.24 builds (v1.33+) negotiate `X25519MLKEM768` for **control-plane** TLS only.
- Test each hop with OpenSSL 3.5+ `openssl s_client` and read `Negotiated TLS1.3 group`.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/ingress-nginx-migration.md` -- Concept and full annotation mapping, the five behavior differences with before/after YAML, ingress2gateway. Read before converting anything.
- `references/status-debugging.md` -- Every condition and reason by object, with fixes. Read when a reason is not in the table above.
- `references/resources.md` -- Fields, limits, matching precedence, ListenerSet, policies, mesh routes, InferencePool. Read when writing manifests.
- `references/upgrades-conformance.md` -- Channels, install and upgrade rules, admission policy, conformance, choosing an implementation.
- `references/security.md` -- Tenant isolation, ReferenceGrant scoping, ExternalAuth advisory, ingress-nginx CVEs.
- `references/encryption.md` -- Storage and transport encryption, PQ status, actions, verification gaps.
- `references/versions/1.7.md`, `references/versions/1.6.md`, `references/versions/1.5.md` -- Graduations and breaking changes per minor.

## Scripts

Both are read-only, need Python 3.13+, call `kubectl` with your current context, and accept `--file` with saved `kubectl get ... -o json` output. Exit code 1 means there are findings.

- `scripts/gateway_status.py [-n NS]` -- Lists unhealthy or stale conditions, parents with no status, and a likely fix. Run first on any routing fault.
- `scripts/audit_ingress_nginx.py [-n NS]` -- Classifies ingress-nginx annotations by migration effort and finds hosts forced into regex mode. Prints annotation names, never values.

## Sources

- https://github.com/kubernetes-sigs/gateway-api/blob/main/README.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/CHANGELOG/1.7-CHANGELOG.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/CHANGELOG/1.6-CHANGELOG.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/CHANGELOG/1.5-CHANGELOG.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/troubleshooting.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/traffic-matching.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/hostnames.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/security.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/httproute.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/referencegrant.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/crd-management/_index.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/getting-started/migrating-from-ingress.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/getting-started/migrating-from-ingress-nginx.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/user-guides/security/tls.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/mesh/gamma.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/gateway_types.go
- https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/shared_types.go
- https://github.com/kubernetes-sigs/gateway-api/security/advisories/GHSA-mgfg-vvp2-32xf
- https://github.com/kubernetes-sigs/ingress2gateway/blob/main/README.md
- https://github.com/kubernetes-sigs/ingress2gateway/blob/main/CHANGELOG.md
- https://github.com/kubernetes-sigs/ingress2gateway/blob/main/docs/emitters.md
- https://github.com/kubernetes-sigs/ingress2gateway/blob/main/pkg/i2gw/providers/ingressnginx/README.md
- https://github.com/kubernetes/ingress-nginx/blob/main/README.md
- https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2025/ingress-nginx-retirement.md
- https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2026/ingress-nginx-before-you-migrate.md
- https://github.com/kubernetes/website/blob/main/content/en/docs/concepts/services-networking/ingress.md
- https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2025/pqc-in-k8s.md
- https://github.com/kubernetes/kubernetes/issues/143852

Fetched: 2026-12-24
