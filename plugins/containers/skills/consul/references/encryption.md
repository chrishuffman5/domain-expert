# Consul Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. HashiCorp states Consul "is not secure-by-default": every setting below must be turned on.

## Storage encryption

- **Data directory**: on servers it holds the full cluster state, including ACL tokens, certificates and secrets; clients cache ACL tokens and mesh certificates there. The security model does not describe at-rest encryption of the data directory or Raft snapshots, and puts data-directory access outside Consul's threat model. Encrypt the volume (LUKS, cloud disk encryption) and restrict file permissions.
- **Snapshots** (`consul snapshot save`): treat as secret-bearing; at-rest encryption of snapshot files is not stated on the page read.
- **Connect CA keys**: use the Vault CA provider (see Vault Integration in SKILL.md) to keep the mesh CA private key out of Consul's state.
- **Gossip key**: a shared base64 key (16, 24 or 32 bytes selects AES-128/192/256; `consul keygen` makes 32 bytes). Rotate it with keyring management.

## Transport encryption

- **Gossip (Serf, LAN/WAN)**: AES-GCM with the shared key. `encrypt_verify_incoming` and `encrypt_verify_outgoing` default to true once a key is set.
- **RPC / HTTPS / gRPC (agent TLS, Go `crypto/tls`)**: all verification defaults are false. Set:
  - `tls.defaults.verify_incoming`, `tls.internal_rpc.verify_incoming`, `tls.https.verify_incoming`, `tls.grpc.verify_incoming` = true
  - `tls.internal_rpc.verify_outgoing` = true (servers still accept plaintext clients unless `verify_incoming` is on)
  - `tls.internal_rpc.verify_server_hostname` = true (otherwise only the CA signature is checked)
  - `enable_agent_tls_for_checks` = true; `auto_encrypt` (`allow_tls` on servers, `tls` on clients) to distribute client certs
  - `tls_min_version` / `tls_cipher_suites`: tune them; the security model gives no defaults.
- **Service mesh**: Envoy sidecars and gateways use mTLS with Connect CA certificates; TLS versions and groups are set in the `mesh` config entry.
- **Script checks**: keep `enable_script_checks` false if the HTTP API is reachable beyond localhost (remote code execution).

## Post-quantum status

- Consul 2.1+ supports hybrid `X25519MLKEM768` for agent TLS (`tls_ecdh_curves`) and mesh TLS (`ECDHCurves`), auto-selected with a TLS 1.3 minimum and no explicit groups. Certificates stay classical. Consul 1.x has no documented PQC setting.
- Gossip is symmetric AES-GCM and is not exposed to Shor-type attacks; its key distribution is manual.
- Read `pqc-security.md` for configuration, Envoy verification, FIPS caveats and gaps.

## Actions

1. Turn on every `verify_*` setting, `verify_server_hostname`, and a gossip key on all agents (staged with `encrypt_verify_*` false during rollout).
2. On Consul 2.1+, set TLS 1.3 minimum (and maximum on mesh directions) and verify `X25519MLKEM768` in Envoy stats.
3. Encrypt server data volumes and snapshot storage, and restrict access: the data directory holds ACL tokens and secrets.
4. Use the Vault CA provider for mesh CA keys and rotate the gossip key on a schedule.

## Verification gaps

- At-rest encryption of the data directory and snapshots, and the default `tls_min_version`: not stated in the Consul security model as of 2026-12-05.

## Sources

- https://developer.hashicorp.com/consul/docs/secure/security-model/core (fetched 2026-12-05)
- https://developer.hashicorp.com/consul/docs/secure/encryption (located via search 2026-12-05, not fetched)
- https://developer.hashicorp.com/consul/docs/secure/encryption/post-quantum (fetched 2026-12-04)
- https://developer.hashicorp.com/consul/docs/secure/encryption/migrate-post-quantum (fetched 2026-12-04)
