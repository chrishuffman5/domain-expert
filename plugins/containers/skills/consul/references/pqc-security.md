# Consul: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Consul has two separate TLS planes. **Agent TLS** covers server/client RPC, HTTPS API, and gRPC (Go `crypto/tls`, configured in agent config). **Service mesh TLS** covers Envoy sidecars and gateways, using certificates from the Connect CA, configured in the `mesh` config entry. HashiCorp documents hybrid PQ key exchange for both, from **Consul 2.1**.

## Quantum exposure inventory

| Channel | Crypto | Risk | Priority |
|---|---|---|---|
| Agent internal RPC (server <-> server Raft/RPC, client -> server) | Go TLS | Harvest-now-decrypt-later (HNDL) of KV, ACL tokens, catalog | Urgent: key exchange |
| HTTPS API / UI (8501), gRPC (8502/8503) | Go TLS | HNDL of tokens, KV, xDS to Dataplane | Urgent |
| Mesh mTLS: sidecar inbound/outbound, terminating gateway mesh side, ingress/API gateway upstreams | Envoy (BoringSSL) | HNDL of service traffic | Urgent |
| External ingress / API gateway TLS listeners | Envoy defaults (no group setting) | HNDL at the edge | Urgent; not configurable in Consul |
| WAN federation / cluster peering via mesh gateways | Mesh gateways pass TCP/SNI through; endpoints negotiate | Inherits endpoint settings | Urgent |
| Gossip encryption (Serf, `encrypt` key) | Symmetric AES-GCM with a pre-shared key | Not public-key; not quantum-broken by Shor | Low; keep a 32-byte key and rotate it |
| Connect CA root/intermediate (built-in, Vault, AWS ACM PCA) and agent TLS CA | RSA/ECDSA signatures | Forgery later | Medium; roots are long-lived |
| ACL tokens | Random secrets, not signatures | n/a | Protect in transit |

## Vendor PQC status

- **Consul 2.1+** supports the `X25519MLKEM768` hybrid group for **key exchange only**. Certificates, mTLS verification, ACLs, and intentions are unchanged, and no PQ signatures (ML-DSA) are offered.
- **Defaults in 2.1**:
  - Mesh: when a direction's minimum is TLS 1.3 and the group list is empty or omitted, Consul selects `["X25519MLKEM768", "X25519"]`. Setting only the maximum does not trigger this. The mesh maximum is not raised automatically, so Envoy upstream may stay at TLS 1.2 unless you set it.
  - Agent: any protocol with an effective TLS 1.3 minimum and no explicit groups gets the same pair. An explicit empty string may defer to Go's defaults.
- **Accepted group names**: `X25519MLKEM768`, `X25519`, `P-256`, `P-384`, `P-521`.
- **Envoy builds exercised by HashiCorp** (observed, not minimums): Envoy BoringSSL 1.37.6, 1.38.4, 1.39.1; BoringSSL-FIPS 1.38.4 and 1.39.1 (`fips1403` image variants); `hashicorp/consul-dataplane:2.1.0-rc1`.
- **FIPS**: HashiCorp states that an allowed group name does not establish FIPS compliance, and that negotiating in a FIPS build does not prove it. The classical `X25519` fallback is not FIPS guidance. Check the cryptographic module and approved mode separately.
- **Consul 1.x** (1.21 LTS, 1.22): no documented `ECDHCurves`/`tls_ecdh_curves` support. Do not write these fields to releases that do not support them. Agent TLS on 1.x may still get Go's default hybrid group if built with Go 1.24+ and TLS 1.3 is negotiated [UNVERIFIED].

## Configuration

**Mesh config entry** (CLI/API; read, edit, write with CAS):

```hcl
Kind = "mesh"
TLS {
  Incoming {
    TLSMinVersion = "TLSv1_3"
    TLSMaxVersion = "TLSv1_3"
    ECDHCurves    = ["X25519MLKEM768", "X25519"]
  }
  Outgoing {
    TLSMinVersion = "TLSv1_3"
    TLSMaxVersion = "TLSv1_3"
    ECDHCurves    = ["X25519MLKEM768", "X25519"]
  }
}
```

```bash
consul config read -kind mesh -name mesh > mesh-current.json
consul config write -cas -modify-index=MODIFY_INDEX mesh-updated.json
```

In 2.1.1, a new or changed outgoing `ECDHCurves` list without `P-256` is rejected while TLS 1.2 can be negotiated (mesh certificates use ECDSA P-256), so keep the TLS 1.3 minimum. Writes with `ECDHCurves` are also rejected while any server in any WAN-federated datacenter is older than 2.1.0.

**Agent config** (`tls` stanza):

```hcl
tls {
  defaults {
    tls_min_version = "TLSv1_3"
    tls_ecdh_curves = "X25519MLKEM768,X25519"   # comma-separated string
  }
}
```

Then run `consul validate <dir>` and `consul reload`. Reloads affect only new handshakes.

**Kubernetes** (chart, controller, and Mesh CRD must expose `ecdhCurves`; a server image bump alone is not enough):

```yaml
apiVersion: consul.hashicorp.com/v1alpha1
kind: Mesh
metadata:
  name: mesh
spec:
  tls:
    incoming:
      tlsMinVersion: TLSv1_3
      tlsMaxVersion: TLSv1_3
      ecdhCurves: ["X25519MLKEM768", "X25519"]
    outgoing:
      tlsMinVersion: TLSv1_3
      tlsMaxVersion: TLSv1_3
      ecdhCurves: ["X25519MLKEM768", "X25519"]
```

Put agent TLS JSON in Helm `server.extraConfig` (and `client.extraConfig` only if you run client agents; Dataplane does not use it). Never edit a Kubernetes-owned mesh entry through the CLI/API. Remove explicit TLS 1.2 `CipherSuites` where the minimum becomes TLS 1.3. A hybrid-only list (dropping `X25519`) is a separate decision to make after compatibility testing.

ACLs: mesh writes need `mesh:write` or `operator:write`.

## Verification

```bash
# Envoy config and counters (sidecar or gateway admin port)
curl --fail --silent --show-error http://127.0.0.1:ADMIN_PORT/config_dump | grep -i -A3 ecdh_curves
curl --fail --silent --show-error 'http://127.0.0.1:ADMIN_PORT/stats?filter=ssl'
#   rising ssl.curves.X25519MLKEM768 = hybrid; rising ssl.curves.X25519 = classical fallback

# Agent HTTPS listener (OpenSSL 3.5+; keep verification on)
openssl s_client -connect consul.example:8501 -tls1_3 -groups X25519MLKEM768:X25519 -brief -CAfile consul-agent-ca.pem </dev/null
openssl s_client -connect consul.example:8501 -tls1_3 -groups X25519 -brief -CAfile consul-agent-ca.pem </dev/null   # fallback check

# Kubernetes schema
kubectl explain mesh.spec.tls.incoming.ecdhCurves
```

HashiCorp cautions that accepted config and successful traffic do not prove hybrid negotiation. Test **fresh full handshakes**, because pooled or resumed connections keep old parameters. The OpenSSL test covers only HTTPS, not internal RPC or gRPC.

## Interim hardening (Consul 1.x or uncovered paths)

- Upgrade to 2.1+ with a compatible Envoy/Dataplane build, following HashiCorp's migration order: inventory, baseline, upgrade proxies, mesh entry, agents, verify, expand.
- Set TLS 1.3 minimums on agent and mesh where all peers allow it.
- Keep the gossip key at 32 bytes (AES-256) and rotate it with `consul keyring`.
- Use Vault as the Connect CA with short-lived intermediates so the root can be swapped centrally later. Keep leaf TTLs short.
- Front external ingress/API gateway listeners with a PQC-capable load balancer. Consul has no group setting for them.

## Gaps and roadmap

- No PQ signatures or ML-DSA Connect CA.
- External ingress and API gateway listeners have no group setting and use Envoy defaults.
- Plaintext interfaces, gossip, and app-to-local-proxy traffic are unaffected by these settings.
- FIPS compliance of the ML-KEM component is not established by HashiCorp's doc.

## Sources

- HashiCorp, "Configure post-quantum TLS" (Consul): https://developer.hashicorp.com/consul/docs/secure/encryption/post-quantum (fetched 2026-12-04)
- HashiCorp, "Migrate to post-quantum TLS" (Consul): https://developer.hashicorp.com/consul/docs/secure/encryption/migrate-post-quantum (fetched 2026-12-04)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not re-fetched in this pass)
