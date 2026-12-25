# Falco Encryption and Post-Quantum Status

> Baseline from vendor documentation as of December 2026 (`falco.yaml` on the falcosecurity GitHub master branch, Falco release posts through 0.45.2). Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Falco stores almost nothing**: rules and `falco.yaml` are plain files (ConfigMaps under Helm). `file_output` (default `enabled: false`, `filename: ./events.txt`) writes alerts in plain text and does not rotate; Falco reopens it on SIGUSR1.
- No Falco setting encrypts files or secrets. TLS keys and certificates are referenced by path only (`webserver.ssl_certificate`, `http_output.client_cert` / `client_key`). Under Kubernetes, mount them from Secrets and rely on cluster etcd encryption (see the `kubernetes` skill).
- Alert stores downstream (Falcosidekick targets such as Elasticsearch, S3, Loki) carry their own at-rest encryption.

## Transport encryption

| Channel | Default in `falco.yaml` | Notes |
|---|---|---|
| Embedded webserver (health, metrics) | `enabled: true`, `ssl_enabled: false`, `listen_address: 0.0.0.0`, `listen_port: 8765` | **Plain HTTP on all interfaces by default**. TLS uses one combined cert+key file, `ssl_certificate: /etc/falco/falco.pem` |
| `http_output` (to Falcosidekick or a collector) | `enabled: false`, `insecure: false` (verifies the server), `mtls: false` | Set `mtls: true` with `client_cert`, `client_key` and `ca_cert`/`ca_bundle`/`ca_path` (`/etc/ssl/certs`) |
| gRPC server/output | removed in 0.44.0 | Use `http_output` or Falcosidekick |
| falcoctl artifact pulls (rules, plugins) | registry TLS plus Cosign signature verification | 0.43 adds Cosign v3 bundle support and fixes verification on full-reference and authenticated-registry pulls |

- `falco.yaml` exposes no TLS version or cipher settings: protocol and groups come from the bundled OpenSSL (3.5.9 LTS in 0.45.2, default security level 2).

## Post-quantum status

- No Falco PQC documentation. Falco 0.45.2 bundles OpenSSL 3.5.9, which supports ML-KEM, but the negotiated groups of the webserver and `http_output` are not documented; test the handshake.
- Falcosidekick is Go: Go 1.24+ with a go.mod `go` line >= 1.24 offers X25519MLKEM768 by default.
- Cosign/Sigstore signatures on artifacts are classical; see the `pki` skill.

## Actions

1. Bind the webserver to localhost or the pod network only, or set `ssl_enabled: true`; never leave plain HTTP on `0.0.0.0` on a routable host network.
2. Enable `http_output` with `mtls: true` to a node-local Falcosidekick; never set `insecure: true`.
3. Move any remaining gRPC consumers to `http_output` before upgrading past 0.43.
4. Keep `file_output` off on shared hosts, or restrict file permissions and rotate externally.
5. Verify falcoctl signatures on every rules/plugin pull.

## Verification gaps

- TLS groups negotiated by Falco's endpoints are not documented.
- No TLS minimum-version knob documented for the webserver or `http_output`.

## Sources

- https://github.com/falcosecurity/falco/blob/master/falco.yaml
- https://falco.org/blog/falco-0-44-0/
- https://falco.org/blog/falco-0-45-2/
