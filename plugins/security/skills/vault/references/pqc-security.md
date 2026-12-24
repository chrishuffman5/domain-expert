# HashiCorp Vault: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| API/UI listener (`listener "tcp"`, :8200) | TLS key exchange + server cert signature | Harvest-now-decrypt-later (HNDL) on every secret read/written | Urgent: key exchange |
| Cluster port (:8201), Raft, replication (DR/perf) | Vault-to-Vault mTLS | HNDL on replicated secrets and Raft log | Urgent |
| Vault Agent / VSO / plugins to Vault | TLS client | HNDL | Urgent |
| Auto-unseal (AWS KMS, Azure Key Vault, GCP KMS, Transit, PKCS#11 HSM) | Symmetric wrap inside the KMS; TLS to the KMS API | Symmetric key is fine; the TLS channel to the KMS is HNDL-exposed | High |
| Shamir unseal / recovery keys | Secret sharing (information-theoretic) | Not quantum-vulnerable | None |
| Barrier / KV storage encryption | AES-256-GCM | Grover only; 256-bit keys stay adequate | None |
| Transit `encrypt`/`decrypt` with `aes256-gcm96`, `chacha20-poly1305` | Symmetric | Not vulnerable at 256 bits | None |
| Transit `rsa-*` encrypt (key wrapping for apps) | RSA-OAEP | HNDL: ciphertexts stored today are breakable later | High |
| Transit `sign`/`verify` (`rsa-*`, `ecdsa-*`, `ed25519`) | Classical signatures | Forgery once a CRQC exists; long-lived signatures matter | Medium |
| PKI secrets engine (root/intermediate CAs, leaf certs, ACME, EST/SCEP/CMPv2) | RSA/ECDSA/Ed25519 certificate signatures | Forgery later; long-lived roots are the main concern | Medium (roots: plan now) |
| SSH secrets engine (CA-signed SSH certs) | RSA/ECDSA/Ed25519 | Forgery later | Medium |
| Auth: JWT/OIDC, TLS cert auth, Kubernetes SA tokens, AWS IAM signatures | Classical signatures validated by Vault | Forgery later (inherited from the issuer) | Medium |
| Identity tokens / OIDC provider (Vault signs JWTs) | RSA/ECDSA | Forgery later | Medium |
| PKI CA key export (`/pki/keys/:uuid/export`, Enterprise, 2.2) | RSA-OAEP, ECDH-ES, or ML-KEM wrapping | HNDL if RSA/ECDH is chosen for a long-lived CA key | High |

## Vendor PQC status

- **TLS key exchange (all editions).** Vault is built with Go, and the listener does not set `CurvePreferences`, so Go's default groups apply. Vault 1.19.4 and 1.20.0 changelogs: "core: support for X25519MLKEM768 (post quantum key agreement) in the Go TLS stack" (GH-30603). The current TCP listener docs state Vault uses hybrid `X25519MLKEM768` for TLS 1.3 when the peer supports it, covering Vault-to-Vault, Vault Agent-to-Vault, external plugins built with Go 1.24+, and any other TLS 1.3 client that offers the group, and falls back to classical X25519 otherwise. "No configuration is required."
- **Go runtime.** Go 1.24 enabled `X25519MLKEM768` by default (revert with GODEBUG `tlsmlkem=0`). Go derives this default from the `go` line in the main module's `go.mod`, not only from the toolchain: a program declaring `go 1.23` or lower keeps `tlsmlkem=0` even when built with a newer toolchain. Separately, Go 1.26 added `SecP256r1MLKEM768` and `SecP384r1MLKEM1024` (GODEBUG `tlssecpmlkem`). Vault 2.2.2 is built with Go 1.27.4. Upstream `go.mod` on main declares `go 1.26.4` (fetched 2026-12-05), so the ML-KEM default is not suppressed by the go-line rule. The TCP listener page (re-fetched 2026-12-05) still states hybrid `X25519MLKEM768` with "No configuration is required"; `tls_min_version` defaults to `tls12`.
- **Transit signatures (Enterprise).** Vault 1.19.0: "Experimental support for PQC signatures with ML-DSA in Transit". Vault 1.21.0 adds experimental SLH-DSA. The 1.21.x docs warned "ML-DSA and hybrid schemes are considered experimental functionality and should not be used in production environments". The 2.x docs list `ml-dsa`, `hybrid`, and `slh-dsa` as Enterprise key types without the experimental label. Vault 2.0.1 switched Transit PQC signatures to Trail of Bits libraries; Vault 2.1.0 added SLH-DSA as the PQC half of `hybrid` keys. Transit has no ML-KEM encryption key type.
- **PKI (2.2.0, released 2026-10-15).** "ML-DSA Support in PKI: Add support for post-quantum signatures with ML-DSA keys in the PKI secrets engine." The release notes list it as an Enterprise feature; the changelog entry carries no "(enterprise)" tag, so confirm for Community builds [UNVERIFIED]. The PKI API uses `key_type=ml-dsa` with `parameter_set` `ml-dsa-44` (default), `ml-dsa-65`, or `ml-dsa-87`. ML-DSA (and Ed25519) CAs are not supported for OCSP requests.
- **PKI CA key export (Enterprise, 2.2.0).** Wrapping-key types include `ml-kem-768` and `ml-kem-1024`.
- **Not found in vendor docs:** SLH-DSA, LMS/XMSS, or composite/hybrid certificates in PKI; PQC SSH certificates in the SSH engine; ML-DSA-signed identity tokens or JWTs; a FIPS 140-3 validation that covers Vault's ML-DSA/SLH-DSA implementations.
- **Roadmap.** HashiCorp's 2024 plan was a staged rollout starting with Transit, then hybrid schemes "once ... the Go programming language and the standards bodies arrive at consensus". The Oct 2026 blog adds that Transit separates logical key use from the algorithm of each key version, so a key can move from ECDSA to ML-DSA versions.

## Configuration

### TLS listener (hybrid ML-KEM key exchange)

The listener has no group/curve setting. You enable PQC by running a Go 1.24+ build and allowing TLS 1.3:

```hcl
listener "tcp" {
  address         = "0.0.0.0:8200"
  tls_cert_file   = "/etc/vault/tls/vault.crt"
  tls_key_file    = "/etc/vault/tls/vault.key"
  tls_min_version = "tls13"   # hybrid groups are TLS 1.3 only; tls12 clients get classical ECDHE
}
```

- Never set `GODEBUG=tlsmlkem=0` in the service environment unless you are working around a middlebox that breaks large ClientHellos. The setting silently disables PQC for every listener and client in the process.
- Clients inherit their own stack. Go clients whose `go.mod` declares Go 1.24+ (Vault CLI, Agent, VSO, Terraform provider, your own Go apps) offer `X25519MLKEM768`. Python, Java, and Node clients need OpenSSL 3.5+, a JDK with hybrid TLS, or Node 22.20+/24.9+. If a load balancer terminates TLS in front of Vault, that device decides PQC; the Vault listener only sees the LB.

### Transit PQC signing keys (Enterprise)

```shell
# Pure ML-DSA (parameter sets 44 | 65 | 87)
vault write transit/keys/release-signing type=ml-dsa parameter_set=65

# SLH-DSA (hash-based; small keys, large/slow signatures)
vault write transit/keys/fw-signing type=slh-dsa parameter_set=slh-dsa-sha2-128s

# Hybrid ML-DSA + EC (both signatures must verify)
vault write transit/keys/hybrid-signing type=hybrid parameter_set=65 \
    hybrid_key_type_pqc=ml-dsa hybrid_key_type_ec=ecdsa-p256

vault write transit/sign/release-signing input=$(base64 -w0 artifact.tar.gz)
```

The import endpoint does not accept `ml-dsa`, `slh-dsa`, or `hybrid`. Generate these keys in Vault.

### PKI ML-DSA CA and certificates (2.2+)

```shell
vault write pki/root/generate/internal common_name="Example PQ Root" \
    key_type=ml-dsa parameter_set=ml-dsa-87 ttl=87600h
vault write pki_int/intermediate/generate/internal common_name="Example PQ Issuing" \
    key_type=ml-dsa parameter_set=ml-dsa-65
vault write pki_int/roles/svc key_type=ml-dsa allowed_domains=svc.example.com allow_subdomains=true
```

- Always run ML-DSA hierarchies as a separate issuer or mount next to the RSA/ECDSA one. Most TLS clients cannot validate ML-DSA chains yet, so a single PQ-only chain breaks relying parties.
- Never rely on OCSP for ML-DSA issuers. Vault does not answer OCSP for them, so publish CRLs.

## Verification

```shell
# Negotiated group against the Vault listener (OpenSSL 3.5+)
openssl s_client -connect vault.example.com:8200 -groups X25519MLKEM768 -tls1_3 </dev/null 2>&1 \
  | grep -E 'Negotiated TLS1.3 group|Server Temp Key|Protocol'

# Confirm the Go toolchain of the running binary (needs >= go1.24)
go version -m "$(command -v vault)" | head -1
vault version

# Transit key algorithm and versions
vault read transit/keys/release-signing

# PKI issuer key type
vault read pki/issuer/default | grep -E 'key_type|parameter_set'
openssl x509 -in leaf.pem -noout -text | grep 'Signature Algorithm'   # expect ML-DSA-65 with OpenSSL 3.5+
```

In a packet capture, filter `tls.handshake.extensions_key_share_group == 0x11ec` (X25519MLKEM768) in Wireshark.

## Interim hardening

- Always set `tls_min_version = "tls13"` on API and cluster listeners where clients allow it. Hybrid groups do not exist in TLS 1.2.
- Always keep Transit encryption keys on `aes256-gcm96` (the default). Never use `rsa-*` Transit keys to encrypt long-lived data; RSA-OAEP ciphertext is HNDL-exposed. Use Transit `datakey` with AES-256 instead.
- Use Transit key versioning (`rotate`, `min_decryption_version`, `rewrap`) as the crypto-agility path: add PQ versions, rewrap, then raise the minimum version.
- Keep classical PKI lifetimes short (leaf certs measured in days, intermediates 1 to 3 years) so the PQ cut-over is a re-issue, not a migration.
- For auto-unseal, keep the cloud KMS key symmetric. Make sure the KMS endpoint path negotiates hybrid TLS (Vault's Go SDK client offers it; AWS KMS accepts it). See the `aws-secrets` and `azure-key-vault` skills.
- Inventory which auth methods trust external signers (OIDC, JWT, cert, Kubernetes). Their PQ timelines are set by those issuers, not by Vault.
- Front Vault with a PQC-capable proxy only if you must keep an old Vault build. Re-encrypt to Vault behind it so the hop is not plaintext.

## Gaps and roadmap

- PKI ML-DSA arrived only in 2.2. There is no SLH-DSA or composite (ML-DSA + ECDSA) certificate issuance in PKI per the 2.x API docs.
- Transit has no ML-KEM encrypt/decrypt or KEM key type. Hybrid Transit signatures are a Vault-specific construction, not an IETF composite signature format [UNVERIFIED].
- Whether the FIPS 140-3 Vault builds negotiate `X25519MLKEM768` depends on the validated Go module in that build [UNVERIFIED]. Test FIPS builds explicitly.
- Whether ML-DSA PKI is available in Community Edition [UNVERIFIED]. The release notes place it under Enterprise.
- SSH secrets engine: no PQC SSH certificate algorithms documented.

## Sources

- https://developer.hashicorp.com/vault/docs/configuration/listener/tcp (Post-quantum key exchange section; fetched 2026-12-04, re-fetched 2026-12-05)
- https://developer.hashicorp.com/vault/api-docs/secret/transit (fetched 2026-12-04)
- https://developer.hashicorp.com/vault/docs/secrets/transit (fetched 2026-12-04)
- https://developer.hashicorp.com/vault/docs/v1.21.x/secrets/transit (experimental warning; fetched 2026-12-04)
- https://developer.hashicorp.com/vault/api-docs/secret/pki (fetched 2026-12-04)
- https://developer.hashicorp.com/vault/docs/updates/release-notes (fetched 2026-12-04)
- https://github.com/hashicorp/vault/blob/main/CHANGELOG.md (1.19.0, 1.19.4, 1.20.0, 1.21.0, 2.0.1, 2.1.0, 2.2.0, 2.2.2 entries; fetched 2026-12-04)
- https://github.com/hashicorp/vault/blob/main/go.mod (`go 1.26.4`; fetched 2026-12-05)
- https://github.com/hashicorp/go-secure-stdlib/blob/main/listenerutil/listener.go (no CurvePreferences set; fetched 2026-12-04)
- https://www.hashicorp.com/en/blog/modernize-pki-improve-crypto-agility-and-prepare-for-post-quantum-readiness (fetched 2026-12-04)
- https://www.hashicorp.com/en/blog/vault-enterprise-advances-identity-security-pki-and-crypto-agility (fetched 2026-12-04)
- https://www.hashicorp.com/en/blog/nist-s-post-quantum-cryptography-standards-our-plans (fetched 2026-12-04)
- https://go.dev/doc/godebug (tlsmlkem, tlssecpmlkem; fetched 2026-12-04)
- https://csrc.nist.gov/pubs/fips/203/final, https://csrc.nist.gov/pubs/fips/204/final, https://csrc.nist.gov/pubs/fips/205/final (standards)
