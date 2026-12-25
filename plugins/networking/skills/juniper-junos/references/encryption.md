# Juniper Junos Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running release and platform (Feature Explorer).

## Storage encryption

- Junos is a network OS: data at rest is the configuration (with secrets such as PSKs, RADIUS/TACACS+ secrets, SNMPv3 keys), local logs, key-manager PPK profiles, and certificates/private keys in the PKI store.
- Local user passwords are stored hashed (`authentication encrypted-password`). The configuration models include `system master-password` and `system encrypt-configuration-files`; use them where the platform and policy call for protection of config secrets at rest.
- Software images: Juniper ships PQC-signed Junos OS and Junos OS Evolved images stated to comply with CNSA 2.0 (algorithm not named).
- Crypto libraries named by Juniper: OpenSSL 3.5 (PQC algorithm support) and Leancrypto (kernel).

## Transport encryption

- **Management:** SSH (CLI, NETCONF over SSH, SCP/SFTP) with configurable `system services ssh key-exchange`; J-Web and gNMI/gRPC over TLS. Disable telnet/FTP/HTTP management.
- **SSH KEX:** Juniper documents a hybrid Streamlined NTRU Prime 761 + X25519 key exchange; the keyword is `sntrup761x25519-sha512` (in the 25.4R1 and 26.2R1 configuration models, not in 24.4R2 or 25.2R1). Platform support: check Feature Explorer.
- **IPsec (SRX/vSRX; MX/EX PPK support not confirmed):** IKEv2 with RFC 8784 PPKs on Junos 22.4R1+ (SRX1500 and higher, vSRX3.0), static or ETSI GS QKD 014 key manager over HTTPS with mutual TLS.
- **MACsec:** symmetric (GCM-AES-XPN-256 with static CAK); dynamic CAK inherits EAP-TLS key exchange.
- **SNMPv3** USM and routing-protocol auth (TCP-AO, MD5, keychains) are symmetric.
- **Controllers:** Mist cloud and Apstra connections are outbound TLS/SSH; see the `juniper-mist` skill.

## Post-quantum status

- Shipping: RFC 8784 PPK/QKD quantum-safe IPsec on SRX; hybrid sntrup761x25519 SSH KEX; PQC-signed images.
- Not documented: ML-KEM in IKEv2 (RFC 9370 additional key exchange), ML-KEM SSH KEX, hybrid TLS groups for J-Web/gNMI [UNVERIFIED].
- Details, config and verification: `pqc-security.md` in this folder.

## Actions

1. Enable IKEv2 PPK (`ppk-profile`) on long-lived SRX tunnels and confirm "Quantum Secured: Yes" in `show security ipsec security-associations detail`.
2. Check the SSH offer (`ssh -vv`) and keep the hybrid sntrup761x25519 KEX first where the release lists it; never pin a classical-only list.
3. Restrict J-Web/gNMI to the management network or front it with a PQ-capable path until Junos documents hybrid TLS groups.
4. Use MACsec GCM-AES-XPN-256 with 256-bit CAKs on DCI/core links.
5. Check Feature Explorer for the exact release and platform before planning PQC rollouts.

## Verification gaps

- Release/platform matrix for the SSH hybrid KEX and PQC-signed images not stated on the PQC page.
- Behavior of master-password and `$9$` secret handling not covered by the pages read.
- No Juniper statement on ML-KEM for IKEv2, SSH or TLS.

## Sources

- https://www.juniper.net/documentation/us/en/software/junos/pki/topics/concept/get-started-with-pqc.html (fetched 2026-12-05)
- https://www.juniper.net/documentation/us/en/software/junos/vpn-ipsec/topics/topic-map/quantum-safe-ipsec-vpn.html (fetched 2026-12-04)
- https://apps.juniper.net/feature-explorer/feature/7502 (located via search 2026-12-05, not fetched)
- https://www.juniper.net/documentation/us/en/software/junos/release-notes/22.4/junos-release-notes-22.4r1/topics/new-features/feature-descriptions/vpns-13.html (located via search 2026-12-05, not fetched)
- https://github.com/Juniper/yang (configuration models, releases 24.2-26.2)
- https://www.rfc-editor.org/rfc/rfc8784 (IETF, PPK)
