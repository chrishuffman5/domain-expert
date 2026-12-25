# NATS: Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web research budget was exhausted for this pass. Go `crypto/tls` facts were verified by earlier agents in this effort; NATS-specific statements (nats-server `go.mod`, `curve_preferences` names) could not be checked and are marked. For algorithm standards and certificate strategy, see the `pki` skill in the security plugin.

## Quantum exposure inventory

| Channel | Crypto | HNDL risk (key exchange) | Signature/auth risk |
|---|---|---|---|
| Client connections (4222), WebSocket, MQTT listeners | TLS, optional mTLS | High when JetStream streams hold long-lived data | Server cert, client certs |
| Cluster routes (6222) | TLS/mTLS | High: JetStream RAFT replication of every stream | Route certs |
| Gateways (superclusters, cross-region) | TLS/mTLS | Very high: WAN traffic | Gateway certs |
| Leaf nodes (edge to hub) | TLS/mTLS | Very high: often over the internet | Leaf certs |
| Decentralized auth (operator / account / user JWTs) | Ed25519 signatures (NKeys) | None (no key exchange) | **Forgery later**: operator and account signing keys are long-lived roots of trust |
| NKey challenge-response | Ed25519 signature over server nonce | None | Forgery later |
| Auth callout | Signed JWT request/response (Ed25519) | None | Forgery later |
| JetStream at-rest encryption (`jetstream { key, cipher }`) | Symmetric (ChaCha20-Poly1305 default / AES-GCM with `cipher: aes`) | Not quantum-vulnerable at 256-bit keys | Key material handling only |

Priority: key exchange on routes, gateways and leaf nodes (HNDL), then the Ed25519 operator/account key hierarchy (signature forgery once a quantum adversary exists; no PQ alternative yet).

## Vendor PQC status

- **NATS server**: no PQC-specific feature, statement or roadmap found in NATS documentation as of 2026-12-04 [UNVERIFIED: research budget exhausted].
- **Inherited from Go `crypto/tls`**: Go 1.24+ offers `X25519MLKEM768` by default in TLS 1.3 when `tls.Config.CurvePreferences` is nil, **and** only if the main module's `go.mod` `go` line is >= 1.24 (otherwise the `tlsmlkem` GODEBUG default keeps it off). `GODEBUG=tlsmlkem=0` disables it.
- **nats-server build**: recent nats-server releases are built with current Go toolchains; the `go.mod` of 2.12.0 declares `go 1.24.0`, 2.14.7 declares `go 1.26.0` and 2.15.4 declares `go 1.27.0` (Go module proxy, checked 2026-12-25). A default 2.15.4 server negotiated `X25519MLKEM768` with a Go client in a local test the same day. For other builds, check it (Verification). If it does, the server offers and accepts `X25519MLKEM768` out of the box unless `curve_preferences` is set.
- **`curve_preferences`**: the nats-server `tls {}` block accepts a `curve_preferences` list (documented in the TLS reference, which names no ML-KEM value as of 2026-12-05). Setting it replaces Go's default list; whether nats-server's name parser accepts an ML-KEM hybrid name is not confirmed [UNVERIFIED]. If it does not, any explicit `curve_preferences` disables PQ key exchange.
- **NKeys / JWTs**: Ed25519 only; no ML-DSA option found [UNVERIFIED].
- **Clients**: nats.go (Go defaults as above), nats.java (JDK: hybrid in JDK 27+ and 25.0.5+ (JEP 527)), nats.js on Node (Node 22.20+/24.9+ bundle OpenSSL 3.5), nats.py / nats.c (linked OpenSSL; 3.5+ needed), nats.net (.NET: SChannel hybrid groups are off by default on Windows, see the os plugin's `windows-server` / `windows-client` skills; OpenSSL 3.5+ on Linux).

## Configuration

```hcl
tls {
  cert_file: "/etc/nats/server.pem"
  key_file:  "/etc/nats/server-key.pem"
  ca_file:   "/etc/nats/ca.pem"
  verify:    true
  # min_version: "1.3"   # documented in the NATS TLS reference; TLS 1.2 cannot carry ML-KEM
  # Do NOT set curve_preferences unless you have confirmed it accepts the hybrid name;
  # omitting it keeps Go's default list, which leads with X25519MLKEM768.
}

cluster  { tls { cert_file: "...", key_file: "...", ca_file: "...", verify: true } }
gateway  { tls { cert_file: "...", key_file: "...", ca_file: "...", verify: true } }
leafnodes{ tls { cert_file: "...", key_file: "...", ca_file: "...", verify: true } }
```

Rules:

- Never set `GODEBUG=tlsmlkem=0` in the server or client environment (systemd unit, container env, Helm values).
- Never copy a classical `curve_preferences` list from older hardening guides; in Go an explicit list replaces the PQ default.
- Upgrade every server in a cluster/supercluster and every leaf node: one old Go build keeps that route/gateway/leaf link classical.
- Go clients you build: keep `go.mod` at `go 1.24`+ and leave `CurvePreferences` nil.
- Protect operator and account signing keys offline (they are the long-lived signature roots); use scoped signing keys so rotation is cheap when a PQ signature scheme arrives.

## Verification

```bash
# Which Go the binary was built with and its go.mod go line / GODEBUG settings
go version -m $(command -v nats-server) | grep -Ei '^\S+: go|godebug|DefaultGODEBUG'

# NATS sends INFO in plaintext first, then upgrades; s_client cannot do that dance.
# Use a client that handles NATS TLS, or test with handshake_first (if enabled on the listener):
openssl s_client -connect nats.example.com:4222 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -Ei 'Negotiated TLS1.3 group'   # works only when the listener uses TLS-first

# Leaf node / WebSocket listeners that are TLS-first can be tested the same way.
```

When `go version -m` lists `DefaultGODEBUG=...tlsmlkem=0...`, the build has PQ disabled by its `go.mod` line. A packet capture of the ServerHello `key_share` (codepoint 0x11EC = X25519MLKEM768) is the definitive check for STARTTLS-style NATS connections.

## Interim hardening

- TLS 1.3 only on every listener once clients allow.
- Run routes, gateways and leaf nodes over private links or a PQ-capable IPsec/WireGuard tunnel when the build or a peer is classical.
- Enable JetStream encryption at rest (`jetstream { key: $JS_KEY }`, optional `cipher: aes`); symmetric crypto is not the quantum weak point.
- Short-lived TLS certificates with automated rotation.
- Keep stream retention (`max_age`) no longer than needed for sensitive subjects.

## Gaps and roadmap

- No NATS PQC statement or roadmap confirmed [UNVERIFIED].
- `curve_preferences`: 2.15.4 accepts `"X25519MLKEM768"` (config check, 2026-12-25); the TLS reference still does not list it.
- PQ signatures for NKeys/JWTs: none found [UNVERIFIED].

## Sources

- Go GODEBUG history (`tlsmlkem`, go.mod `go` line semantics): https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent in this effort)
- NATS docs, TLS configuration: https://docs.nats.io/running-a-nats-service/configuration/securing_nats/tls (fetched 2026-12-05)
- NATS docs, TLS config reference: https://docs.nats.io/reference/config/tls (fetched 2026-12-05)
- NATS docs, JetStream encryption at rest: https://docs.nats.io/running-a-nats-service/nats_admin/jetstream_admin/encryption_at_rest (fetched 2026-12-05)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final
