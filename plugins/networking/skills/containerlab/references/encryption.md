# Containerlab Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the installed containerlab release and each node image.

## Storage encryption

- Containerlab has no at-rest encryption. Everything lives in the lab directory (`clab-<lab-name>/` next to the topology file) on the host filesystem: node startup/saved configs, inventories and the `.tls` directory.
- **Lab CA**: containerlab creates a CA and stores its certificate **and private key** in `<lab-dir>/.tls`, then signs per-node certificates and installs them on the node. Defaults: `settings.certificate-authority.key-size` 2048, `validity-duration` 8760h (one year). Key algorithm and on-disk key protection are not stated; treat the files as unencrypted secrets.
- Node certificate issuance: always on for Nokia SR Linux; `certificate.issue` defaults to `false` for other kinds.
- **External CA**: `settings.certificate-authority.cert`/`.key` or `CLAB_CA_CERT_FILE`/`CLAB_CA_KEY_FILE` make containerlab sign with your CA instead of generating one. Never point these at a production CA key.
- Saved node configs (`clab save`) contain device passwords, keys and secrets in whatever form each NOS uses.

## Transport encryption

- Containerlab itself does not encrypt lab traffic: data-plane links are veth pairs/bridges inside the host, and management is a Docker bridge network. Protocol encryption (SSH, gNMI/TLS, NETCONF, IPsec, MACsec) is whatever each node image implements and is configured to use.
- `clab tools cert ca create` and `clab tools cert sign` produce a CA and host certificates for TLS services such as gNMI.
- The containerlab API server (`clab tools api-server start`) exposes lab control over HTTP(S); review its TLS settings before exposing it beyond localhost [UNVERIFIED: TLS defaults not read in this pass].
- Remote labs reached over SSH to the host inherit the host's OpenSSH.

## Post-quantum status

- Containerlab has no crypto role of its own; it is a test bench for PQC interop (for example OpenSSH 10 `mlkem768x25519-sha256` or strongSwan ML-KEM nodes against vendor NOS images).
- The lab CA issues classical certificates (2048-bit key size by default); no ML-DSA option is documented.
- Lab results do not prove production hardware behaviour: crypto offload and FIPS modes differ [UNVERIFIED per vendor].

## Actions

1. Treat `<lab-dir>/.tls` and saved configs as secrets: restrict host permissions and keep them out of Git and CI artifacts.
2. Use a dedicated, short-lived lab CA (`validity-duration`), never a production CA key.
3. Pin node image versions in PQC tests and verify negotiated groups on the wire (tcpdump/Wireshark on the veth).
4. Keep the API server bound to localhost or behind TLS + authentication.

## Verification gaps

- Not stated on containerlab.dev pages read: CA key algorithm, file permissions of `.tls`, API server TLS defaults.

## Sources

- https://containerlab.dev/manual/cert/ (fetched 2026-12-05)
- https://containerlab.dev/manual/conf-artifacts/ (located via search 2026-12-05, not fetched)
- https://containerlab.dev/manual/api-server/ (located via search 2026-12-05, not fetched)
