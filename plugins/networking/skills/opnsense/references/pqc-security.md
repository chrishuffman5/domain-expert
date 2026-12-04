# OPNsense Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-search and web-fetch budgets ran out during this pass. The strongSwan proposal syntax below was fetched from strongSwan's own docs. No OPNsense page was reached, so every OPNsense-specific version or UI statement is [UNVERIFIED]. Check the OPNsense release notes for your version before you rely on them.

## Quantum exposure inventory

| OPNsense surface | Crypto engine | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|---|
| IPsec site-to-site / road warrior (IKEv1/IKEv2) | strongSwan (swanctl) | (EC)DH key exchange; PSK, RSA/ECDSA cert or EAP auth | Harvest-now-decrypt-later (HNDL) | **Urgent** |
| OpenVPN instances (site-to-site, road warrior) | OpenVPN + OpenSSL | TLS ECDHE + certificates from the built-in CA | HNDL | **Urgent** |
| WireGuard | Kernel WireGuard (Noise IK, X25519) | X25519 only, no negotiation | HNDL unless a per-peer pre-shared key is set | **Urgent** |
| Web GUI and REST API (HTTPS) | lighttpd + OpenSSL | TLS ECDHE, GUI certificate | HNDL on admin sessions, API keys and config | Medium |
| SSH console | OpenSSH from the FreeBSD/HardenedBSD base | SSH KEX + host keys | HNDL on admin sessions; recent OpenSSH already offers hybrid KEX (see below) | Low/medium |
| Built-in CA (System > Trust) | OpenSSL | RSA/ECDSA signatures | Forgery once a CRQC exists; long-lived CA roots matter | Medium |
| os-acme-client certificates, Unbound DoT/DoH upstreams, HA XMLRPC sync | OpenSSL | TLS | HNDL; DoT/DoH depends on upstream resolver | Low/medium |
| Firmware and package signing | Vendor signing keys | Signatures | Forgery later; vendor-controlled | Vendor |

Key exchange (IPsec, OpenVPN, WireGuard) is the urgent part: anyone recording WAN traffic today can decrypt it once a cryptographically relevant quantum computer (CRQC) exists. Signatures (certificate auth, firmware) can only be forged after one exists.

## Vendor PQC status

- **OPNsense itself:** no OPNsense PQC statement or roadmap was reached in this pass. [UNVERIFIED]
- **IPsec (strongSwan):** strongSwan supports RFC 9370 additional key exchanges with ML-KEM. Proposals use `ke1_` to `ke7_` prefixes with the keywords `mlkem512`, `mlkem768` and `mlkem1024`, and ML-KEM comes from the `ml` plugin (strongSwan proposals doc). strongSwan 6.0 is the first release with ML-KEM [UNVERIFIED]. Whether your OPNsense release ships strongSwan 6.x, and whether the Connections GUI lists ML-KEM proposals, is [UNVERIFIED]. Check with `swanctl --version` and `swanctl --list-algs`.
- **OpenVPN:** the key exchange group comes from the linked OpenSSL. OpenSSL 3.5+ implements `X25519MLKEM768`. OpenSSL 3.0.x does not. Which OpenSSL your OPNsense release ships is [UNVERIFIED], so run `openssl version`. OpenVPN's `tls-groups` option sets the group list. Hybrid groups also need TLS 1.3 on both ends.
- **WireGuard:** no ML-KEM. The only PQ measure is the optional per-peer pre-shared key. See the `wireguard` skill.
- **Web GUI:** depends on lighttpd's OpenSSL. No GUI setting for TLS groups is documented. [UNVERIFIED]
- **SSH:** OpenSSH 9.0+ defaults to `sntrup761x25519-sha512`, OpenSSH 9.9 adds `mlkem768x25519-sha256`, and OpenSSH 10.0 makes it the default. Which OpenSSH the HardenedBSD base ships is [UNVERIFIED], so check `ssh -V`.
- **ML-DSA certificates:** the built-in CA (System > Trust) offers no PQ key types. [UNVERIFIED]

## Configuration

### IPsec hybrid ML-KEM (strongSwan 6.x with the `ml` plugin)

Equivalent swanctl proposal strings:

```
# IKE SA: classical group first, ML-KEM as additional key exchange 1
proposals = aes256gcm16-prfsha384-ecp384-ke1_mlkem768
# Child SA (PFS on rekey)
esp_proposals = aes256gcm16-ecp384-ke1_mlkem768
# Migration: make the ML-KEM round optional
proposals = aes256gcm16-prfsha384-ecp384-ke1_mlkem768-ke1_none
```

- Always keep the classical group (`ecp384`, `x25519`) so the exchange is hybrid. strongSwan's CNSA 2.0 guidance requires an initial classical key exchange. For CNSA 2.0 use `ecp384-ke1_mlkem1024`.
- If the Connections GUI does not list ML-KEM proposals, do not hand-edit the generated `swanctl.conf`. OPNsense regenerates it on apply. Use a supported include or custom-config mechanism if your release documents one [UNVERIFIED]. Otherwise terminate PQ tunnels on a device that supports them.
- Match the ADDKE rounds on both peers for the IKE and Child SA proposals. Peer-side syntax is in the `ipsec` skill.

### OpenVPN hybrid TLS (needs OpenSSL 3.5+ on both ends)

Add these lines under the instance's custom/advanced options:

```
tls-version-min 1.3
tls-groups X25519MLKEM768:X25519:secp384r1
```

- Never drop the classical fallback groups until every client's OpenVPN build links OpenSSL 3.5+. Otherwise those clients fail to connect.
- Keep `tls-crypt` or `tls-crypt-v2` enabled. It wraps the TLS handshake in a symmetric key, which is a quantum-resistant layer as long as the static key never travels over a classical-only channel.

### WireGuard

Set a unique pre-shared key on every peer (generate with `wg genpsk`). See the `wireguard` skill for rotation and the Rosenpass option.

## Verification

```sh
swanctl --version
swanctl --list-algs | grep -i mlkem          # ML-KEM methods available to charon
swanctl --list-sas                           # negotiated proposal per SA
openssl version; openssl list -kem-algorithms | grep -i mlkem
ssh -V; ssh -Q kex | grep -E 'mlkem|sntrup'
# From an OpenSSL 3.5+ client against the GUI or an OpenVPN TCP listener:
openssl s_client -connect fw.example:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i 'group'
```

- For IPsec, a packet capture of a PQ tunnel shows an IKE_INTERMEDIATE exchange (exchange type 43) between IKE_SA_INIT and IKE_AUTH. Without it, the tunnel is classical.
- For WireGuard, `wg show <if> preshared-keys` must show a key, not `(none)`, for every peer.

## Interim hardening (no PQ on this box or the peer)

- Use IKEv2 only, with AES-256-GCM, PRF-SHA384, DH group 20/21 and PFS on every Child SA. Shorten IKE and Child SA lifetimes.
- Use RFC 8784 PPK where both strongSwan peers support it (see the `ipsec` skill).
- Set WireGuard PSKs on every peer and OpenVPN `tls-crypt-v2` on every instance.
- Restrict the GUI, API and SSH to a management interface or VPN. Set the GUI to TLS 1.3 where offered.
- Shorten internal CA and leaf lifetimes, and keep CA hierarchies easy to re-issue so a later swap to ML-DSA is a renewal, not a rebuild.
- Inventory every tunnel: peer platform, firmware, PQ capability and data lifetime. Prioritise long-lived secrets.

## Gaps and roadmap

- OPNsense release-to-strongSwan/OpenSSL version mapping, and GUI exposure of ML-KEM proposals: [UNVERIFIED].
- The ML-KEM transform IDs (35/36/37) come from draft-ietf-ipsecme-ikev2-mlkem, which is not yet an RFC (see the `ipsec` skill).
- No PQ certificate support in the built-in CA. [UNVERIFIED]

## Sources

- https://docs.strongswan.org/docs/latest/config/proposals.html (fetched 2026-12-04: `keX_` syntax, `mlkem*` keywords, `ml` plugin, `keX_none`, classical initial KE for CNSA 2.0)
- https://docs.opnsense.org/development/ (OPNsense docs root; not fetched)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem (fetched 2026-12-04 by a sibling agent for the `ipsec` skill)
- https://www.rfc-editor.org/rfc/rfc9370 , https://www.rfc-editor.org/rfc/rfc8784 (IETF)
- Standards primer (FIPS 203/204/205, NIST IR 8547, CNSA 2.0): see the `pki` and `overview` skills in the security plugin.
