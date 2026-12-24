# ingress-nginx to Gateway API

## Contents
- Concept mapping
- Behavior differences with YAML
- ingress2gateway
- Annotation mapping
- Annotations with no conversion
- Pre-cutover test matrix

## Concept mapping
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/getting-started/migrating-from-ingress.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/getting-started/migrating-from-ingress-nginx.md

| Ingress | Gateway API | Consequence |
|---|---|---|
| IngressClass | GatewayClass | |
| `ingressClassName` | `parentRefs` to a Gateway | Add `sectionName` to choose the listener |
| Implicit ports 80 and 443 | Explicit listeners | Nothing listens unless declared |
| `spec.tls` | Listener `tls.certificateRefs` | The same Secret can be reused. TLS moves from the app team to the Gateway owner, unless you use ListenerSets |
| `rules[].host` | `hostnames` | All rules apply to all hostnames: one HTTPRoute per host when paths differ |
| `rules[].http.paths` | `rules[].matches` | |
| `defaultBackend` | Explicit `/` rule | |

Native in Gateway API: redirects including HTTPS redirect, header changes, traffic splitting, and header, query and method matching. Authentication, connection timeouts and health checks need implementation policies or `extensionRef` filters.

## Behavior differences with YAML
> Source: https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2026/ingress-nginx-before-you-migrate.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/httproute_types.go

### 1 to 3. Regex mode is host-wide, case-insensitive and prefix

Given these two Ingresses for one host, `/Login`, `/login-old` and `/LOGIN/x` all reach `auth`, because the first Ingress puts the whole host in regex mode:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: legacy
  annotations:
    nginx.ingress.kubernetes.io/use-regex: "true"
spec:
  ingressClassName: nginx
  rules:
    - host: app.example.com
      http:
        paths:
          - path: /v[0-9]+/items
            pathType: ImplementationSpecific
            backend: {service: {name: items, port: {number: 80}}}
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: auth
spec:
  ingressClassName: nginx
  rules:
    - host: app.example.com
      http:
        paths:
          - path: /login
            pathType: Exact
            backend: {service: {name: auth, port: {number: 80}}}
```

`rewrite-target` on any Ingress for the host has the same effect.

To keep the old behavior on an implementation with full, case-sensitive matching:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: app
spec:
  parentRefs:
    - name: shared
      sectionName: https
  hostnames: [app.example.com]
  rules:
    - matches:
        - path: {type: RegularExpression, value: "(?i)/v[0-9]+/items.*"}
      backendRefs:
        - {name: items, port: 80}
    - matches:
        - path: {type: RegularExpression, value: "(?i)/login.*"}
      backendRefs:
        - {name: auth, port: 80}
```

Prefer to find out from access logs whether anyone uses the accidental paths, then use `Exact` and `PathPrefix`. Regex semantics **and precedence** are implementation-specific, so regex rules are the least portable part of a migration.

### 4. Trailing slash

With only `/docs/` defined (`Exact` or `Prefix`, not regex), ingress-nginx answers `/docs` with a 301 to `/docs/`. Add this rule:

```yaml
rules:
  - matches:
      - path: {type: Exact, value: /docs}
    filters:
      - type: RequestRedirect
        requestRedirect:
          path: {type: ReplaceFullPath, replaceFullPath: /docs/}
          statusCode: 301
```

`filters` is a **list** of typed entries. The Kubernetes blog example for this case writes it as a map, which the schema rejects.

### 5. URL normalization

ingress-nginx resolves `.`, `..` and duplicate slashes before matching. Gateway API has no standard setting. Most implementations normalize some of these; check yours. This matters for security when path rules carry access control: `/public/../admin` may match a different rule than before.

### 6. HTTP to HTTPS

TLS on an Ingress brings an automatic 308. Gateway API needs a route on the `:80` listener. `ingress2gateway` generates one with 308 to mimic nginx. Since v1.6.2 the spec classes 303, 307 and 308 as Extended, so confirm support, or use 301.

### 7. Timeouts

`proxy-connect-timeout`, `proxy-send-timeout` and `proxy-read-timeout` act at TCP level. `timeouts.request` limits the whole transaction and `timeouts.backendRequest` limits a single backend attempt; `backendRequest` must not exceed `request`. The conversion is an approximation. Review every route that streams, uploads or holds long polls. `"0s"` disables a timeout.

## ingress2gateway
> Source: https://github.com/kubernetes-sigs/ingress2gateway/blob/main/README.md ; https://github.com/kubernetes-sigs/ingress2gateway/blob/main/CHANGELOG.md ; https://github.com/kubernetes-sigs/ingress2gateway/blob/main/docs/emitters.md ; https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2026/ingress2gateway-v1-0-release.md

```bash
go install github.com/kubernetes-sigs/ingress2gateway@v1.2.0    # or: brew install ingress2gateway
ingress2gateway print --providers=ingress-nginx -n shop > gwapi.yaml
ingress2gateway print --providers=ingress-nginx --input-file ingress.yaml --emitter envoy-gateway
```

- Versions: v1.0.0 (2026-03-21), v1.1.0 (2026-04-29), v1.2.0 (2026-07-07). The README and its support table still describe only v1.0, paired with Gateway API v1.5.0. Check the output against your installed CRDs.
- v1.1.0 added the traefik provider, `from-to-www-redirect`, `app-root` and `ssl-passthrough` as a standard TLSRoute.
- Flags: `--emitter` (`standard` default, `agentgateway`, `airlock-microgateway`, `envoy-gateway`, `gce`, `kgateway`, `nginx`), `--ingress-nginx-ingress-class` (default `nginx`), `--allow-experimental-gw-api`, `-o yaml|json|kyaml`, `--kubeconfig`, `-A`, `-n`, `--input-file`.
- Providers: apisix, cilium, ingress-nginx, istio, gce, kong, nginx, openapi3, traefik. `nginx` is a separate provider from `ingress-nginx`; choose by the controller you run.
- On conflicts the oldest `creationTimestamp` wins, so convert all Ingresses for a host together.
- It warns rather than fails on lost behavior, such as `configuration-snippet`, `proxy-body-size` and URL normalization. Save the warnings with the manifest and close each one.
- It prints; it does not apply. Review, then `kubectl diff -f gwapi.yaml`.

## Annotation mapping
> Source: https://github.com/kubernetes-sigs/ingress2gateway/blob/main/pkg/i2gw/providers/ingressnginx/README.md ; https://github.com/kubernetes/ingress-nginx/blob/main/docs/user-guide/nginx-configuration/annotations.md

Prefix `nginx.ingress.kubernetes.io/`. Results are those of the ingress2gateway `ingress-nginx` provider.

| Annotation | Result |
|---|---|
| `canary`, `canary-by-header`, `canary-by-header-value` | Header match |
| `canary-weight`, `canary-weight-total` (default 100) | Backend weights |
| `canary-by-header-pattern`, `canary-by-cookie` | Warning, not converted |
| `rewrite-target` | `URLRewrite` with `ReplaceFullPath`; capture groups flagged as unsupported |
| `app-root` | 302 redirect on `Exact /` |
| `permanent-redirect(-code)`, `temporal-redirect(-code)` | `RequestRedirect`, default 301 / 302 |
| `ssl-redirect: "false"` | Suppresses the generated 308 route |
| `proxy-redirect-from`, `proxy-redirect-to`, `custom-headers` | Warning, not converted |
| `upstream-vhost`, `connection-proxy-header`, `x-forwarded-prefix` | `RequestHeaderModifier` |
| `proxy-connect-timeout`, `proxy-send-timeout`, `proxy-read-timeout` | `timeouts` (approximation) |
| `proxy-body-size`, `client-body-buffer-size` | Parsed; takes effect only with an emitter that has a policy for it |
| `backend-protocol` | `GRPC`, `GRPCS`: GRPCRoute. `HTTPS`, `GRPCS`: BackendTLSPolicy. `FCGI`: warning |
| `use-regex` | `RegularExpression` paths |
| `enable-cors`, `cors-*` | `CORS` filter; carries nginx defaults (origin `*`, credentials `true`, max-age 1728000) |
| `whitelist-source-range`, `denylist-source-range` | Listed as supported; output depends on the emitter, so confirm that a rule was generated |
| `proxy-ssl-verify: on`, `proxy-ssl-secret`, `proxy-ssl-name`, `proxy-ssl-server-name: on` | BackendTLSPolicy, only when **all four** are set |
| `proxy-ssl-verify-depth`, `proxy-ssl-protocols` | Not converted |
| `ssl-passthrough` | TLSRoute plus a `Passthrough` listener on 443 |

**Prefix strip.** The usual pattern is path `/api(/|$)(.*)` with `rewrite-target: /$2`. The tool cannot convert it. Write `PathPrefix: /api` with `ReplacePrefixMatch: /`, and allow for the lost host-wide regex mode. `ReplacePrefixMatch` requires exactly one `PathPrefix` match in the rule.

**Canary.** ingress-nginx uses a second Ingress, at most one canary per rule, with precedence header, then cookie, then weight. In Gateway API, put both backends in one rule with weights, and put the header match in its own rule.

**Backend HTTPS.** BackendTLSPolicy requires a verified hostname and a CA. A backend with a self-signed certificate that nobody verified before needs a CA ConfigMap and a hostname that matches the certificate.

## Annotations with no conversion
> Source: https://github.com/kubernetes/ingress-nginx/blob/main/docs/user-guide/nginx-configuration/annotations.md ; https://github.com/kubernetes-sigs/ingress2gateway/blob/main/pkg/i2gw/providers/ingressnginx/README.md

The provider README does not list these. Plan a manual equivalent, and let them drive the choice of implementation:

- `auth-*`, `auth-url` (external auth), `auth-tls-*` (client certificates). For client certificates see frontend validation in `encryption.md`; it applies per Gateway or port, not per route.
- `limit-rps`, `limit-connections` and the other `limit-*`
- `affinity`, `session-cookie-*`, `upstream-hash-by`, `load-balance`. Whether the tool converts affinity is unclear: the code refers to it and the README does not. Check the output.
- `*-snippet`, `modsecurity` and related, `mirror-*`, `proxy-buffering`, `ssl-ciphers`, `server-alias`

If a security annotation (`auth-*`, source ranges, `modsecurity`) has no working equivalent, block that host's cutover. A lost redirect is visible. Lost authentication is not.

## Pre-cutover test matrix
> Source: https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2026/ingress-nginx-before-you-migrate.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/getting-started/migrating-from-ingress-nginx.md

Send each request to both addresses and compare status, `Location` and backend.

| Request | Catches |
|---|---|
| Every declared path, plus a longer suffix | Prefix versus full match |
| The same path in another case | Case-insensitive regex |
| Path without its trailing slash | Lost 301 |
| `//path`, `/x/../path` with `curl --path-as-is` | Normalization |
| `http://` for each host | Redirect, or cleartext exposure |
| Unknown path and unknown host | Default backend |
| Request without credentials, and from a blocked address | Lost auth or source ranges |
| Large upload, long stream, WebSocket, gRPC | Body size, timeouts, protocol |

## Sources
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/getting-started/migrating-from-ingress.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/getting-started/migrating-from-ingress-nginx.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/httproute_types.go
- https://github.com/kubernetes-sigs/ingress2gateway/blob/main/README.md
- https://github.com/kubernetes-sigs/ingress2gateway/blob/main/CHANGELOG.md
- https://github.com/kubernetes-sigs/ingress2gateway/blob/main/docs/emitters.md
- https://github.com/kubernetes-sigs/ingress2gateway/blob/main/pkg/i2gw/providers/ingressnginx/README.md
- https://github.com/kubernetes/ingress-nginx/blob/main/docs/user-guide/nginx-configuration/annotations.md
- https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2026/ingress-nginx-before-you-migrate.md
- https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2026/ingress2gateway-v1-0-release.md

Fetched: 2026-12-24
