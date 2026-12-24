# 1Password Secrets Automation: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| First-party clients (desktop/mobile apps, browser extension, web app) to 1Password API | TLS key exchange | Harvest-now-decrypt-later (HNDL) on encrypted vault traffic | Urgent; vendor reports hybrid PQ is done |
| `op` CLI, SDKs (Go, Python, JS), service accounts to 1Password API | TLS key exchange | HNDL | Urgent |
| Connect Server to 1Password.com | TLS key exchange | HNDL | Urgent |
| Your apps, operator, Terraform, GitHub Actions to Connect Server (`OP_CONNECT_HOST`) | TLS you configure (or plain HTTP inside the cluster) | HNDL on plaintext secrets returned by Connect | Urgent; customer-controlled |
| Vault data encryption (items, vault keys) | Symmetric AES-256-GCM for item data (Security Design, fetched 2026-12-05) | Not quantum-vulnerable at 256 bits | None |
| Vault-key sharing between users / service accounts (keysets) | Public-key wrapping of vault keys: RSA-OAEP, 2048-bit modulus (Security Design, fetched 2026-12-05) | HNDL: wrapped vault keys stored server-side could be unwrapped by a future CRQC that also has the server data | High; vendor-controlled |
| Account sign-in (SRP, Secret Key, 2SKD) | SRP + PBKDF2 / Secret Key | Classical PAKE; no PQC statement found in 1Password's SRP or PQC blog pages as of 2026-12-05 | Medium |
| Service account tokens, Connect tokens (JWT) | Bearer credentials; JWT signatures | HNDL via TLS (token replay); forgery later for signatures | High |
| SSO (Unlock with SSO), SCIM bridge | IdP signatures; SCIM bridge TLS | Forgery later / HNDL on bridge TLS | Medium |

## Vendor PQC status

- **Hybrid PQ TLS, all first-party clients (1Password blog, 2026-09-21).** Connections use `X25519MLKEM768`. On 2026-03-31 the web app began negotiating it with PQC-capable browsers (1Password PQC blog). As of the post, "every first-party 1Password client can negotiate hybrid PQ-TLS". Server side: one AWS Application Load Balancer policy change across all API endpoints. Native clients use Rustls with the aws-lc-rs provider (replacing ring), which made `X25519MLKEM768` the preferred group. No customer action is required. The post gives no per-app, CLI, SDK, or Connect version numbers.
- **Whether "every first-party client" includes the `op` CLI, the SDKs, and Connect Server** is not stated explicitly [UNVERIFIED]. Verify with the steps below.
- **Data at rest / vault crypto.** The same post covers only data in transit and says future priorities come from a cryptographic inventory. No PQC change to vault-key wrapping, SRP, or the Secret Key design is published as of 2026-12-04.
- **Go integrations (public repos).** `onepassword-operator` declares `go 1.24.0` (toolchain go1.26.10), `onepassword-sdk-go` declares `go 1.24.0`, and `terraform-provider-onepassword` declares `go 1.25.0`, so their Go TLS clients offer `X25519MLKEM768` by default. `connect-sdk-go` declares `go 1.20`. It is a library, so the PQ default is set by your application's `go.mod` line, which must be 1.24+.

## Configuration

Nothing needs enabling on 1Password's side. Control what you own:

- **Connect Server exposure.** Connect returns plaintext secrets. Always terminate client-to-Connect TLS on a PQ-capable proxy or ingress (NGINX/Envoy on OpenSSL 3.5+ or BoringSSL with `X25519MLKEM768`, or a cloud LB with a PQ policy such as AWS ALB `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`; see the `aws-lb` skill), or keep Connect reachable only on a node-local or service-mesh path. Never expose Connect over plain HTTP across networks.
- **Mesh.** If Connect runs in Kubernetes behind a service mesh, the mesh's mTLS stack decides PQ (for example Istio/Envoy builds with hybrid groups). See the service mesh skills.
- **Go apps using `connect-sdk-go` or the Go SDK:** declare `go 1.24` or later in `go.mod`, and never set a `CurvePreferences` list that omits `X25519MLKEM768`.
- **Python and JS SDKs, `op` in containers:** use base images with OpenSSL 3.5+ (Python), Node 22.20+/24.9+ (JS; see the `nodejs` skill) [UNVERIFIED whether these SDKs use the host TLS stack or a bundled core].

## Verification

```bash
# 1Password API edge (OpenSSL 3.5+); replace with your sign-in domain if different
openssl s_client -connect my.1password.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 \
  | grep -E 'Negotiated TLS1.3 group|Server Temp Key'

# Your Connect Server ingress
openssl s_client -connect connect.example.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 \
  | grep 'Negotiated TLS1.3 group'
```

For `op` and the SDKs, capture a handshake from the host (`tcpdump -w op.pcap port 443`) and check that the ClientHello key share includes group `0x11ec` (`X25519MLKEM768`) in Wireshark (`tls.handshake.extensions_key_share_group`).

## Interim hardening

- Always scope service accounts to the minimum vaults, read-only, with expiry, and rotate tokens. A token captured over a classical link is replayable until revoked.
- Never let `op inject` / `op read` output land in files, logs, or CI artifacts. Use `op run` or `op://` references so plaintext exists only in memory.
- Rotate the underlying credentials stored in 1Password on a schedule. Vault-level crypto is vendor-controlled, and rotation limits the value of any future decryption.
- Require TLS 1.3 on the Connect ingress. Hybrid groups do not exist in TLS 1.2.
- Keep `op`, Connect, the operator, and SDKs current, since PQ capability arrives through client updates.

## Gaps and roadmap

- No published PQC plan for vault-key sharing (public-key wrapping), SRP sign-in, or passkey/SSH-agent keys stored in 1Password.
- No per-client version list for hybrid PQ TLS. CLI, SDK, and Connect coverage is [UNVERIFIED].
- Connect Server can terminate TLS itself (`OP_HTTPS_PORT`, `OP_TLS_CERT_FILE`, `OP_TLS_KEY_FILE`, or `OP_TLS_USE_LETSENCRYPT`), but its TLS groups and PQ support are not documented [UNVERIFIED]. Prefer a PQ-capable proxy in front.

## Sources

- https://1password.com/blog/post-quantum-tls-without-code-changes (fetched 2026-12-04)
- https://1password.com/blog/post-quantum-cryptography (web app hybrid PQ, 2026-03-31; fetched 2026-12-05)
- https://agilebits.github.io/security-design/secureItems.html (1Password Security Design: AES-256-GCM items, RSA-OAEP-2048 vault keys; fetched 2026-12-05)
- https://www.1password.dev/connect/server-configuration (Connect TLS env vars; fetched 2026-12-05)
- https://github.com/1Password/onepassword-operator/blob/main/go.mod, https://github.com/1Password/onepassword-sdk-go/blob/main/go.mod, https://github.com/1Password/connect-sdk-go/blob/main/go.mod, https://github.com/1Password/terraform-provider-onepassword/blob/main/go.mod (fetched 2026-12-04)
- https://docs.aws.amazon.com/elasticloadbalancing/latest/application/describe-ssl-policies.html (AWS ALB PQ policy names; documented in the `aws-lb` skill, not re-fetched)
- https://go.dev/doc/godebug (tlsmlkem default and go.mod-derived defaults; fetched 2026-12-04)
- https://csrc.nist.gov/pubs/fips/203/final (ML-KEM)
