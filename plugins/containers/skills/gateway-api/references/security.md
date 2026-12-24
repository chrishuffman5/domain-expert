# Hardening and Advisories

## Tenant isolation
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/security.md

- **Restrict Gateway creation with RBAC.** Each Gateway can cost money, create a load balancer and publish DNS. Do not let ordinary users write `status` on Gateway API objects.
- **Prevent hostname takeover.** Two routes can claim one hostname, and the older object usually wins. An old route that adds a hostname later can take it from a newer one. Give each tenant a listener with its own `hostname` and an `allowedRoutes` selector.
- **Select namespaces by `kubernetes.io/metadata.name`.** With a custom label, anyone who can label a namespace can join the listener.
- **Avoid `from: All` on HTTP listeners.**
- With ListenerSets, or more than 64 listeners, listener scoping no longer covers hostnames. Enforce them with a ValidatingAdmissionPolicy that checks `spec.hostnames` against an allowlist on the namespace.
- Restrict which namespaces may use a GatewayClass, for example internal-only classes, with an admission policy too.

## ReferenceGrant scope
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/security.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/referencegrant.md

- Always set `group`, `kind` **and `name`** in `to`. Without `name`, a grant on `Secret` exposes every Secret in the namespace to the named kind.
- Limit who can create grants. The docs' example policy allows them only in namespaces labelled for it.
- An implementation may skip ReferenceGrant if it documents another control. Check before relying on it as a boundary.

## GHSA-mgfg-vvp2-32xf: ExternalAuth request smuggling
> Source: https://github.com/kubernetes-sigs/gateway-api/security/advisories/GHSA-mgfg-vvp2-32xf ; https://github.com/kubernetes-sigs/gateway-api/blob/main/CHANGELOG/1.7-CHANGELOG.md

High severity, published 2026-12-18. **Experimental channel only:** HTTPRoute since v1.4.0, Gateway and ListenerSet since v1.7.0.

- Cause: an empty `allowedResponseHeaders` copied nearly every auth-server response header to the backend request, including `Content-Length` and `Transfer-Encoding`.
- Fixed rule in v1.7.1: an empty list copies nothing, and connection-control headers must be rejected.
- **Upgrading the CRDs is not enough.** The behavior is in the implementation: upgrade it to a release that names this advisory.
- Until then, list only the headers you need. To copy none on an unpatched controller, list a placeholder header the auth server never sends. Leaving the list empty is the vulnerable setting.

## While ingress-nginx still runs
> Source: https://github.com/kubernetes/ingress-nginx/blob/main/README.md ; https://github.com/kubernetes/kubernetes/issues/137893 ; https://github.com/kubernetes/kubernetes/issues/143852 ; https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2025/ingress-nginx-cve-2025-1974.md

| CVE | Effect | Fixed in |
|---|---|---|
| CVE-2025-1974 (9.8) and related CVE-2025-1097, -1098, -24513, -24514 | Unauthenticated takeover from the Pod network through the admission webhook | v1.11.5, v1.12.1 |
| CVE-2026-4342 (8.8) | Annotation combination injects nginx configuration: code execution, Secret disclosure | v1.13.9, v1.14.5, v1.15.1 |
| CVE-2026-116472 (2.7) | `mirror-target` causes a self-inflicted denial of service | **No fix**; maintenance has ended |

1. Move to v1.15.1 at once, as a stopgap and not a destination.
2. Treat anyone who can create an Ingress as a cluster admin. The controller can read all Secrets by default, and its README says not to use it for multi-tenant production.
3. Reject `mirror-target` with an admission policy, or lower `annotations-risk-level` to `Medium` or `Low`.
4. Block Pod-network access to the admission webhook. This is general hardening for the CVE-2025-1974 class.
5. New issues will not be patched. Other 2026 CVEs exist (CVE-2026-1580, CVE-2026-24512, CVE-2026-3288); check the Kubernetes CVE feed.

## Sources
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/docs/concepts/security.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/referencegrant.md
- https://github.com/kubernetes-sigs/gateway-api/blob/main/CHANGELOG/1.7-CHANGELOG.md
- https://github.com/kubernetes-sigs/gateway-api/security/advisories/GHSA-mgfg-vvp2-32xf
- https://github.com/kubernetes/ingress-nginx/blob/main/README.md
- https://github.com/kubernetes/kubernetes/issues/137893
- https://github.com/kubernetes/kubernetes/issues/143852
- https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2025/ingress-nginx-cve-2025-1974.md

Fetched: 2026-12-24
