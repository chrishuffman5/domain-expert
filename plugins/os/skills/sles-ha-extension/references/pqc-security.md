# SLES HA Extension Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

The HA stack (Corosync/knet, Pacemaker, crmsh, Hawk2, SBD, DRBD) has no PQC settings of its own. Its quantum exposure splits into symmetric pre-shared-key channels (already quantum-resistant at AES-256) and public-key channels (TLS, SSH) that inherit PQC from the SLES base OS. SUSE has published no HA-specific PQC statement as of 2026-12-04.

## Quantum exposure inventory

| Channel | Crypto | Threat | Priority |
|---|---|---|---|
| Corosync totem traffic over knet (UDP 5405) | Symmetric: cipher + HMAC keyed from the shared `/etc/corosync/authkey` [UNVERIFIED: no public-key exchange in knet] | Not exposed to Shor; Grover halves effective key strength | Low, if AES-256 is used and authkey distribution is protected |
| Distribution of `authkey` (`crm cluster join`, scp/ssh, config management) | SSH | Harvest-now-decrypt-later (HNDL): a recorded join session exposes the authkey and therefore all future cluster traffic | **Urgent** |
| crmsh node-to-node SSH (cluster init/join, `crm report`, `crm cluster run`) | OpenSSH | HNDL | Urgent |
| Hawk2 web UI (HTTPS 7630) | TLS (server cert in `/etc/hawk/`) | HNDL on admin sessions; forgery on cert | Medium-high |
| Pacemaker Remote (TCP 3121) | TLS with a pre-shared key (`/etc/pacemaker/authkey`) [UNVERIFIED] | PSK-only TLS has no public-key exchange; depends on PSK secrecy | Low-medium |
| DRBD replication | Shared-secret peer authentication; payload unencrypted unless tunnelled [UNVERIFIED] | Data exposure on the wire regardless of quantum | Medium (encrypt the link) |
| SAP / application resources | Inherit each application's TLS | Per application | See application skills |

The key point: the HA stack is only as quantum-safe as the SSH sessions used to bootstrap it.

## Vendor PQC status

- Corosync/Pacemaker/crmsh/Hawk2: no PQC statement or roadmap found in SUSE or ClusterLabs documentation as of 2026-12-04.
- Inherited from SLES (SUSE end-2025 status): SLES 16.0 provides native ML-KEM/ML-DSA and hybrid `x25519mlkem768` TLS in OpenSSL, GnuTLS and mozilla-nss; SLES 15 SP6/SP7 only via the oqs provider, Go 1.24+ and mozilla-nss. OpenSSH 10 (ML-KEM SSH KEX) was "not yet available in SUSE Linux Enterprise products" at end-2025. See the `sles` skill for detail.
- No FIPS 140-3 PQC validation for SLES crypto modules found [UNVERIFIED].

## Configuration

```bash
# Corosync: use the strongest symmetric settings (corosync.conf, totem section) [UNVERIFIED option values]
totem {
    crypto_cipher: aes256
    crypto_hash: sha256        # sha384/sha512 also acceptable
}
# Regenerate and redistribute the authkey after any suspected exposure
corosync-keygen                 # writes /etc/corosync/authkey
crm cluster copy /etc/corosync/authkey   # or your config management, over SSH
```

- Always set `crypto_cipher: aes256` (never `none`) on every cluster, including test clusters that later get promoted.
- Always copy `authkey` and run `crm cluster join` over SSH sessions that use the strongest KEX the OpenSSH build supports: keep `sntrup761x25519-sha512@openssh.com` (OpenSSH 9.x [UNVERIFIED for SUSE builds]) or `mlkem768x25519-sha256` (when shipped) at the front of `KexAlgorithms`; never pin `curve25519-sha256` alone in `/etc/ssh/sshd_config` on cluster nodes.
- Rotate the Corosync authkey on a schedule and after node rebuilds; treat it as a long-lived secret whose compromise is retroactive.
- Hawk2: on SLES 16 nodes, let the system OpenSSL offer `X25519MLKEM768`; restrict Hawk2 to a management network and keep its certificate short-lived.
- DRBD: tunnel replication over IPsec/WireGuard with a PQ-capable key exchange, or a dedicated isolated link.

## Verification

```bash
corosync-cmapctl | grep -E 'totem\.crypto_(cipher|hash)'      # expect aes256 / sha256+
sha256sum /etc/corosync/authkey                               # identical on all nodes
ssh -v <peer-node> exit 2>&1 | grep 'kex: algorithm'           # what the cluster SSH actually negotiates
ssh -Q kex | grep -E 'mlkem|sntrup'
openssl s_client -connect <node>:7630 -tls1_3 </dev/null 2>&1 | grep -iE 'group|Temp Key'
openssl s_client -connect <node>:7630 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group   # SLES 16 only
```

`scripts/04-corosync-health.sh` and `scripts/05-hawk-status.sh` already report authkey presence and the Hawk2 certificate; add the `corosync-cmapctl` crypto check above when auditing.

## Interim hardening

- AES-256 for Corosync and any storage replication tunnel.
- Bootstrap and authkey distribution only over a trusted management network; never over the internet or shared tenant networks.
- Short-lived Hawk2 certificates from an internal CA; TLS 1.3 only.
- Move cluster nodes to SLES 16 for native hybrid TLS; track SUSE maintenance updates for a newer OpenSSH.

## Gaps and roadmap

- No published PQC roadmap for Corosync/knet, Pacemaker Remote, Hawk2 or crmsh.
- ML-KEM SSH KEX on SLES depends on OpenSSH 10 arriving in SLE products.
- Corosync and Pacemaker Remote option values above should be confirmed against the installed `corosync.conf(5)` and Pacemaker documentation (vendor pages could not be re-fetched in this pass) [UNVERIFIED].

## Sources

- https://www.suse.com/c/suse-state-of-and-strategy-for-post-quantum-cryptography-at-the-end-of-2025 (fetched 2026-12-04)
- https://www.mankier.com/5/corosync.conf (corosync.conf(5); located via search 2026-12-04, not fetched, fetch budget exhausted)
- https://csrc.nist.gov/pubs/fips/203/final (ML-KEM standard; not re-fetched in this pass)
