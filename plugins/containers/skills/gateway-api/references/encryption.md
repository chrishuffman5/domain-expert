# Gateway API Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-24. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption
> Source: https://github.com/kubernetes/website/blob/main/content/en/docs/concepts/configuration/secret.md ; https://github.com/kubernetes/website/blob/main/content/en/docs/tasks/administer-cluster/encrypt-data.md

- Gateway API stores only its objects, through the API server. TLS private keys live in Kubernetes Secrets.
- **Secrets are unencrypted in etcd by default.** The default provider, `identity`, gives no confidentiality.
- Turn on `EncryptionConfiguration`. KMS v2 keeps the key-encryption key in an external KMS; local providers such as `aescbc` also exist. Encrypted values in etcd start with `k8s:enc:<provider>:`.
- On managed clusters the provider controls this. See the `aks`, `eks` or `gke` skill.
- The Gateway API docs say nothing about certificate copies held in the data plane's memory or on its disk.

## Transport encryption
> Source: https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/user-guides/security/tls.md ; https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/gateway_types.go ; https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/policy/backendtlspolicy.md

| Hop | Default | To secure it |
|---|---|---|
| Client to Gateway | Whatever the listener declares. No automatic HTTPS redirect | HTTPS listener with `tls`, and a redirect route on `:80` |
| Gateway to backend | TLS is **not** configured | BackendTLSPolicy in the Service's namespace |
| Gateway to backend, mutual | No client certificate | Gateway `spec.tls.backend.clientCertificateRef` (Extended). Applies to all of that Gateway's upstream connections |
| Client certificates | Not requested | Gateway-level frontend validation (Extended), as a default or per port |
| `Passthrough` listener | The backend terminates TLS | The listener's TLS settings do not apply |

- Core support is exactly one `certificateRef` to a `kubernetes.io/tls` Secret. More are implementation-specific. The longest matching SNI wins.
- **There is no API field for minimum TLS version or ciphers,** and the API states no default. Use listener `tls.options` with implementation-specific, domain-prefixed keys, or an implementation policy. Carry over ingress-nginx's TLS version and cipher settings deliberately.
- Frontend validation `mode` defaults to `AllowValidOnly`. `AllowInsecureFallback` accepts missing or invalid certificates and leaves the decision to the backend; the Gateway then shows `InsecureFrontendValidationMode`.
- Client-certificate checks are per Gateway or port, not per hostname, because HTTP/2 clients can reuse one connection for several hostnames. `OverlappingTLSConfig` warns of the same risk. Do not depend on a listener hostname to separate mTLS from non-mTLS traffic; use another port or Gateway.

Confirm the exact frontend validation field names in the installed CRD with `kubectl explain gateway.spec.tls --recursive`.

## Post-quantum status
> Source: https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2025/pqc-in-k8s.md ; https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2026/kubernetes-v1-38-release/index.md

- The Gateway API spec, docs and changelogs contain no mention of quantum, ML-KEM or X25519 (text search, 2026-12-24). Each implementation chooses TLS groups.
- Kubernetes control plane: components built with Go 1.24 (v1.33+) negotiate hybrid `X25519MLKEM768` by default. This does **not** cover Gateway data planes.
- v1.32 used the older `X25519Kyber768Draft00`, so v1.32 mixed with v1.33+ falls back to classical key exchange.
- The larger ML-KEM ClientHello can break some middleboxes. Test load balancers and firewalls in front of the Gateway.
- Kubernetes v1.38 lets the kubelet use ML-DSA keys. That does not apply to Gateway certificates.

```bash
# OpenSSL 3.5+
openssl s_client -connect shop.example.com:443 -servername shop.example.com </dev/null 2>/dev/null | grep 'Negotiated TLS1.3 group'
```

## Actions

1. Encrypt Secrets at rest with KMS v2 before moving certificates into shared Gateways.
2. Add BackendTLSPolicy wherever ingress-nginx used `backend-protocol: HTTPS` or GRPCS.
3. Set the minimum TLS version explicitly through the implementation, then verify it from outside.
4. Pin application routes to HTTPS listeners and add the `:80` redirect.
5. Scope any ReferenceGrant on Secrets to a single name.
6. Measure the negotiated group per data plane before claiming post-quantum protection.

## Verification gaps

- Default minimum TLS version: the API states none.
- At-rest protection of certificates cached by data planes: not stated.
- Transport security between a Gateway and an inference endpoint picker: not stated in the pages read.
- Post-quantum support in any individual implementation: not assessed; use that vendor's docs.

## Sources
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/guides/user-guides/security/tls.md (fetched 2026-12-24)
- https://github.com/kubernetes-sigs/gateway-api/blob/main/apis/v1/gateway_types.go (fetched 2026-12-24)
- https://github.com/kubernetes-sigs/gateway-api/blob/main/site/content/en/reference/api-types/policy/backendtlspolicy.md (fetched 2026-12-24)
- https://github.com/kubernetes/website/blob/main/content/en/docs/concepts/configuration/secret.md (fetched 2026-12-24)
- https://github.com/kubernetes/website/blob/main/content/en/docs/tasks/administer-cluster/encrypt-data.md (fetched 2026-12-24)
- https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2025/pqc-in-k8s.md (fetched 2026-12-24)
- https://github.com/kubernetes/website/blob/main/content/en/blog/_posts/2026/kubernetes-v1-38-release/index.md (fetched 2026-12-24)

Fetched: 2026-12-24
