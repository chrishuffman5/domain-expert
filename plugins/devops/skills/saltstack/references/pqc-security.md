# Salt: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Salt runs its **own key infrastructure and transport**. The master and every minion hold RSA key pairs (`master.pem`/`master.pub`, `minion.pem`/`minion.pub`, accepted with `salt-key`), and the ZeroMQ transport on ports 4505 (publish) and 4506 (request) protects traffic with a symmetric session key that is distributed to minions **encrypted with RSA** [UNVERIFIED exact handshake and padding per release]. There is no ECDHE or ML-KEM in that design, so recorded Salt traffic plus a future break of the RSA keys exposes the session keys and everything they protected. This is the highest-priority harvest-now-decrypt-later (HNDL) item in this skill. No Salt project (Broadcom/VMware) PQC statement or roadmap was found as of 2026-12-04 (no web fetch was made in this pass).

## Quantum exposure inventory

| Channel | Crypto | Quantum risk | Priority |
|---|---|---|---|
| Master <-> minion over ZeroMQ (4505/4506): job publications, returns, pillar delivery, file server | RSA-wrapped symmetric session keys [UNVERIFIED details] | **HNDL**: recorded traffic becomes decryptable once the RSA keys are broken; pillar secrets are in this stream | **Urgent** |
| Master/minion key authentication (`salt-key` acceptance, master signing of publications) | RSA signatures | Impersonation of master or minions later | Medium |
| TCP transport with TLS (`transport: tcp` plus `ssl` options) | Python `ssl` (system OpenSSL) [UNVERIFIED option names per release] | HNDL unless the OpenSSL build offers ML-KEM | Urgent |
| salt-ssh (agentless) | OpenSSH client on the master, `sshd` on targets | Hybrid KEX with OpenSSH 10 on both ends; otherwise HNDL | Urgent, easy win |
| salt-api (REST, CherryPy) | Python `ssl` / OpenSSL | HNDL of eauth tokens and commands | High |
| GPG-encrypted pillar (`#!yaml|gpg` renderer) in Git | OpenPGP public-key encryption | **HNDL of every encrypted value in Git history** | **Urgent**: stored ciphertext |
| `ssl_cert` / private keys distributed through pillar (see the SKILL's pillar example) | Whatever transport carries the pillar | Inherits the ZeroMQ exposure above | Urgent |

## Vendor PQC status (inherited)

- **ZeroMQ transport**: no PQC option found [UNVERIFIED]. The ZeroMQ channel's protection is Salt's own RSA/AES scheme, not TLS, so OpenSSL upgrades do not change it.
- **TLS-based paths (salt-api, TCP transport with TLS, HTTP fileserver/ext_pillar backends)**: Python's `ssl` module uses the system OpenSSL. OpenSSL 3.5+ offers `X25519MLKEM768` by default; Debian 13 and Ubuntu 26.04 ship OpenSSL 3.5; RHEL 10.1+ includes PQ in the DEFAULT crypto policy and RHEL 9.7 offers `DEFAULT:PQ`. Onedir Salt packages bundle their own Python/OpenSSL [UNVERIFIED version per release]. Sources: OpenSSL 3.5 notes, Debian, Ubuntu, Red Hat.
- **salt-ssh**: OpenSSH 10.0 defaults to `mlkem768x25519-sha256`; OpenSSH 9.0+ defaults to `sntrup761x25519-sha512`. Source: OpenSSH release notes.
- **Signatures/keys**: no PQ key type for master/minion keys [UNVERIFIED].

## Configuration

**1. Move the most sensitive operations to salt-ssh** with OpenSSH 10+ on the master and targets; it negotiates hybrid KEX by default (see the roster example in SKILL.md; prefer `priv: /root/.ssh/id_ed25519`).

```bash
salt-ssh 'db*' state.apply secrets -l debug 2>&1 | grep -i 'kex: algorithm'   # [UNVERIFIED that ssh debug output is passed through]
```

**2. Keep ZeroMQ traffic on a protected network.** Run 4505/4506 only on a management VLAN, or inside a tunnel whose key exchange is PQ (for example IPsec with an ML-KEM-capable IKE implementation, or SSH tunnels on OpenSSH 10). Do not expose the master's ports to the internet.

**3. Take secrets out of the pillar stream.** Fetch secrets on the minion at runtime from a secret manager over hybrid TLS (Vault 1.19.4+/1.20+ listeners negotiate `X25519MLKEM768` with clients that offer it; AWS KMS/Secrets Manager endpoints accept hybrid ML-KEM), instead of rendering them into pillar data that crosses ZeroMQ.

**4. Replace GPG-encrypted pillar** for high-value secrets with runtime lookups, and rotate every credential that was ever committed GPG-encrypted.

**5. salt-api**: put it behind a PQ-capable reverse proxy (OpenSSL 3.5+ nginx/HAProxy, TLS 1.3 only), and bind CherryPy to localhost.

**6. Rotate keys.** Re-key the master and minions on a schedule (`salt-key` workflows) and use RSA-4096 where configurable (`keysize` option) [UNVERIFIED option name/default]. This does not make the channel quantum-safe but limits the window per key.

## Verification

```bash
salt --versions-report | grep -iE 'salt:|python|openssl|zmq|pyzmq|cryptography'   # runtime and library versions
ss -tlnp | grep -E ':4505|:4506'                    # confirm which interfaces expose ZeroMQ
salt-key -F master                                  # master key fingerprint (inventory)
openssl rsa -in /etc/salt/pki/master/master.pem -noout -text | head -1   # key size

# salt-api endpoint (OpenSSL 3.5+ client)
openssl s_client -connect salt-api.example.com:8000 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group

# salt-ssh targets
salt-ssh '*' cmd.run 'ssh -V' 
```

## Interim hardening

- Assume ZeroMQ captures are decryptable in the future: minimize secrets in pillar and job arguments; prefer runtime fetches over hybrid TLS.
- Network-isolate the master; restrict 4505/4506 with host firewalls to known minion subnets.
- Use `auto_accept: False` and verify minion fingerprints out-of-band so key acceptance cannot be abused.
- Inventory every GPG pillar key and repository holding GPG ciphertext.
- Track Salt release notes for transport changes (TLS/websocket transports, key algorithm options) [UNVERIFIED].

## Gaps and roadmap

- No PQ key exchange for the ZeroMQ transport [UNVERIFIED roadmap].
- Exact ZeroMQ authentication handshake and options per Salt version [UNVERIFIED]; read your release's transport docs before relying on details above.
- Bundled OpenSSL version in onedir packages [UNVERIFIED].

## Sources

- OpenSSH release notes (9.0 `sntrup761x25519-sha512`; 10.0 `mlkem768x25519-sha256` default): https://www.openssh.com/releasenotes.html (fetched 2026-12-04 by an earlier agent)
- OpenSSL 3.5 release notes: https://openssl-library.org/news/openssl-3.5-notes (located via search 2026-12-04 by an earlier agent, not fetched)
- Red Hat, PQC in RHEL: https://access.redhat.com/security/pqc/rhel (fetched 2026-12-04 by an earlier agent)
- Debian 13 release notes: https://www.debian.org/releases/stable/release-notes/whats-new.html (fetched 2026-12-04 by an earlier agent)
- Ubuntu 26.04 PQ support: https://discourse.ubuntu.com/t/post-quantum-support-in-the-upcoming-26-04-lts/76840 (fetched 2026-12-04 by an earlier agent)
- HashiCorp Vault TCP listener (post-quantum key exchange section): https://developer.hashicorp.com/vault/docs/configuration/listener/tcp (fetched 2026-12-04 by an earlier agent)
- AWS Secrets Manager hybrid PQ TLS: https://docs.aws.amazon.com/secretsmanager/latest/userguide/pqtls.html (fetched 2026-12-04 by an earlier agent)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard)
- NIST IR 8547 (quantum-vulnerable public-key algorithms, RSA included, deprecated after 2030 and disallowed after 2035): https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (fetched 2026-12-04 by an earlier agent)
