# pfSense Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note (2026-12-05): the Netgate Phase 1 settings page and the pfSense CE 2.9.0 release notes were fetched. The 2.9.0 release notes give strongSwan 6.0.3, OpenSSL 3.5.7 and OpenSSH 10.3p1. The pfSense Plus version mapping and any Netgate PQC roadmap remain [UNVERIFIED].

## Quantum exposure inventory

| pfSense surface | Crypto engine | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|---|
| IPsec (site-to-site, mobile IKEv2) | strongSwan | (EC)DH key exchange; PSK, RSA/ECDSA cert, EAP auth | Harvest-now-decrypt-later (HNDL) | **Urgent** |
| OpenVPN (site-to-site, remote access, Client Export) | OpenVPN + OpenSSL | TLS ECDHE + Certificate Manager certificates | HNDL | **Urgent** |
| WireGuard package | Kernel WireGuard (X25519) | X25519, no negotiation | HNDL unless the peer pre-shared key is set | **Urgent** |
| WebGUI (HTTPS) | nginx + OpenSSL | TLS ECDHE, GUI certificate | HNDL on admin sessions and `config.xml` content | Medium |
| SSH | OpenSSH from the FreeBSD base | SSH KEX + host keys | HNDL; recent OpenSSH already offers hybrid KEX | Low/medium |
| Certificate Manager (internal CA) | OpenSSL | RSA/ECDSA signatures | Forgery once a CRQC exists; long-lived roots | Medium |
| CARP/pfsync, XMLRPC config sync | pfsync is unauthenticated cleartext; XMLRPC uses HTTPS | TLS for XMLRPC | pfsync belongs on a dedicated link; XMLRPC is HNDL | Low/medium |
| ACME package, pfBlockerNG feed downloads, Netgate update servers | OpenSSL | TLS | HNDL (low value) / signature trust | Low |

## Vendor PQC status

- **Netgate/pfSense:** the 26.10 release notes list "ML-KEM Post-Quantum Key Exchange Methods for IPsec" as added; 26.10 was listed as a future release as of 2026-12-25, and the notes do not say which parameter sets are offered. For 26.07.x and 2.9.x, the Phase 1 settings page and the CE 2.9.0 release notes (fetched 2026-12-05) do not mention ML-KEM; the 2.9.0 notes say only that the SSH changes include "post-quantum key exchange algorithms".
- **IPsec:** strongSwan supports RFC 9370 additional key exchanges with ML-KEM. The syntax is `ke1_`..`ke7_` plus `mlkem512`/`mlkem768`/`mlkem1024`, provided by the `ml` plugin (strongSwan proposals doc). pfSense CE 2.9.0 ships strongSwan 6.0.3 (release notes), but the Netgate Phase 1 settings page lists no ML-KEM or additional key-exchange option (fetched 2026-12-05), and whether the `ml` plugin is built in is [UNVERIFIED]; check `swanctl --list-algs`. The GUI offers only the listed DH groups, and pfSense regenerates `swanctl.conf` from `config.xml`, so manual edits are overwritten.
- **OpenVPN:** OpenSSL decides the key exchange group. ML-KEM hybrids need OpenSSL 3.5+. pfSense CE 2.9.0 ships OpenSSL 3.5.7 (release notes), whose default group list includes `X25519MLKEM768`; the OpenSSL version in each pfSense Plus release is [UNVERIFIED], so check `openssl version`. OpenVPN's `tls-groups` sets the group list.
- **WireGuard:** no ML-KEM. Use a per-peer pre-shared key (see the `wireguard` skill).
- **SSH:** the OpenSSH version decides the KEX. `sntrup761x25519-sha512` is the default from 9.0, `mlkem768x25519-sha256` arrived in 9.9 and became the default in 10.0. pfSense CE 2.9.0 ships OpenSSH 10.3p1 (release notes); the pfSense Plus mapping is [UNVERIFIED].
- **ML-DSA certificates in Certificate Manager:** not offered. [UNVERIFIED]

## Configuration

### IPsec

If your release's Phase 1 GUI does not list an ML-KEM additional key exchange, pfSense cannot negotiate PQ IPsec through supported configuration. In that case:

1. Use IKEv2 with AES-256-GCM, PRF SHA384 and DH group 20/21, and set PFS on Phase 2 (see Interim hardening).
2. For flows that must be PQ now, terminate the tunnel on a PQ-capable peer or appliance. Options include strongSwan 6.x with `aes256gcm16-prfsha384-ecp384-ke1_mlkem768`, FortiOS 7.6.1+, PAN-OS 11.2+ or IOS XE 26.1+ (see the `ipsec` skill). Route the traffic to that device.
3. Never hand-edit `/var/etc/ipsec/swanctl.conf`. It is regenerated on every apply and reboot.

### OpenVPN (OpenSSL 3.5+ on server and clients)

Add these lines in the server's Custom Options (Advanced Configuration):

```
tls-version-min 1.3
tls-groups X25519MLKEM768:X25519:secp384r1
```

- Keep classical fallback groups until every exported client links OpenSSL 3.5+.
- Enable TLS Key usage mode **Encryption and Authentication** (`tls-crypt`). The static key adds a symmetric layer that a recorded handshake alone cannot break. Distribute the key only over trusted channels.

### WireGuard

Fill in the peer **Pre-shared Key** with a unique `wg genpsk` value for every tunnel peer.

## Verification

```sh
# From the pfSense shell (option 8)
swanctl --version
swanctl --list-algs | grep -i mlkem      # empty = no ML-KEM in this build
swanctl --list-sas
openssl version; openssl list -kem-algorithms | grep -i mlkem
ssh -V; ssh -Q kex | grep -E 'mlkem|sntrup'
wg show all preshared-keys               # every peer must show a key
# From an OpenSSL 3.5+ client:
openssl s_client -connect fw.example:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
```

For IPsec, Status > IPsec and the IPsec log show the negotiated proposal. A PQ tunnel also shows an IKE_INTERMEDIATE exchange in a packet capture (Diagnostics > Packet Capture, UDP 500/4500).

## Interim hardening

- Use IKEv2 only, with AES-256-GCM, PRF-SHA384, DH group 20/21 and PFS on Phase 2. Shorten lifetimes. IKEv1 has no PQ path, so retire it.
- Use OpenVPN with TLS 1.3, AES-256-GCM data ciphers and `tls-crypt`/`tls-crypt-v2`.
- Set WireGuard PSKs everywhere.
- Restrict the WebGUI and SSH to a management interface or VPN. Never expose them on WAN.
- Keep CA and leaf lifetimes short and automate renewal (ACME package) so moving to ML-DSA later is a re-issue.
- Inventory tunnels by peer platform and data lifetime. Move the most sensitive long-lived flows to PQ-capable termination first.

## Gaps and roadmap

- ML-KEM for IPsec is announced in the 26.10 release notes. Parameter sets and GUI labels are not stated there [UNVERIFIED].
- CE 2.9.0 versions are verified (strongSwan 6.0.3, OpenSSL 3.5.7, OpenSSH 10.3p1). The pfSense Plus and older CE version mapping is [UNVERIFIED].
- The ML-KEM IKEv2 transform IDs come from draft-ietf-ipsecme-ikev2-mlkem, which is not yet an RFC.

## Sources

- https://docs.strongswan.org/docs/latest/config/proposals.html (fetched 2026-12-04)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem (fetched 2026-12-04 by a sibling agent)
- https://www.rfc-editor.org/rfc/rfc9370 , https://www.rfc-editor.org/rfc/rfc8784 (IETF)
- https://docs.netgate.com/pfsense/en/latest/vpn/ipsec/configure-p1.html (fetched 2026-12-05)
- https://docs.netgate.com/pfsense/en/latest/releases/2-9-0.html (fetched 2026-12-05)
- https://docs.netgate.com/pfsense/en/latest/releases/26-10.html (checked 2026-12-25)
- Standards primer: see the `pki` and `overview` skills in the security plugin.
