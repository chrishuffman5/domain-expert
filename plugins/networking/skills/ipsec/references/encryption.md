# IPsec/IKEv2 Encryption and Post-Quantum Status

> Baseline from standards and strongSwan documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against each peer's running version. Platform specifics (IOS XE, ASA/FTD, PAN-OS, FortiOS, Check Point, Junos SRX) live in those vendors' skills.

## Storage encryption

- IPsec is a transport protocol and stores no user data. What sits at rest on each peer is the secrets: IKE PSKs, RFC 8784 PPKs, private keys for certificate auth, CA certificates, and swanctl/vendor config files.
- strongSwan: credentials are loaded by `swanctl` from its config tree; protect files with OS permissions. At-rest encryption of these files is the host's job (disk/volume encryption).
- Hardware/firewall peers: secret storage is vendor-specific; see the vendor skill.
- Treat PSKs and PPKs as long-lived symmetric secrets: random, at least 256 bits for PPKs, unique per peer pair, rotated.

## Transport encryption

- **IKEv2 SA:** key exchange in IKE_SA_INIT (DH/ECDH groups 19/20/21/31), up to seven RFC 9370 additional key exchanges in IKE_INTERMEDIATE (RFC 9242), PRF HMAC-SHA2, AEAD AES-GCM.
- **ESP (Child SA):** AES-256-GCM-16 (or ChaCha20-Poly1305), PFS on every Child SA; additional key exchanges also apply to CREATE_CHILD_SA.
- **Insecure defaults to avoid:** IKEv1, DH groups 1/2/5/22-24, SHA-1/MD5, 3DES. strongSwan's IKEv2 default proposal includes every supported, non-deprecated algorithm, but still keeps `3des`, `sha1` and `prfsha1` for legacy interoperability: always write explicit proposals.
- strongSwan since 6.0.2 includes all supported key exchange methods (plus `none`) in default ESP proposals, so PFS is optional unless you pin it.
- NAT-T (UDP 4500) and IKE fragmentation (RFC 7383) are needed once ML-KEM payloads are added.

## Post-quantum status

- Standards: RFC 8784 PPK, RFC 9242 IKE_INTERMEDIATE, RFC 9370 multiple key exchanges; ML-KEM transform IDs 35/36/37 from draft-ietf-ipsecme-ikev2-mlkem (not yet an RFC).
- strongSwan 6.0+ ships the `ml` plugin (ML-KEM); Botan, wolfSSL and OpenSSL (since 6.0.2) backends also provide it. Syntax: `x25519-ke1_mlkem768`.
- Shipping elsewhere: IOS XE 26.1+, PAN-OS 11.2+, FortiOS 7.6.1+ (see vendor skills). Full matrix: `pqc-security.md` in this folder.

## Actions

1. Write explicit IKE and ESP proposals; drop strongSwan's legacy defaults (`3des`, `sha1`, `prfsha1`) and pin PFS.
2. Add a hybrid round (`ke1_mlkem768`, or `mlkem1024` for CNSA 2.0) on both peers, in the same order, for IKE and Child SAs; keep the classical group in IKE_SA_INIT.
3. Enable IKE fragmentation everywhere before adding ML-KEM.
4. Where a peer lacks RFC 9370, use RFC 8784 PPKs and plan the migration.
5. Move PSK-only tunnels to certificates or PPKs, and protect key files on each peer.

## Verification gaps

- strongSwan PPK keyword spelling (`ppk_id`, `ppk_required`) not checked on a fetched page (swanctl.conf reference located via search only).
- First strongSwan release with RFC 9370 is inferred from the 6.0 `ml` plugin; the 6.0.0 release announcement was located but not fetched.

## Sources

- https://docs.strongswan.org/docs/latest/config/proposals.html (fetched 2026-12-05)
- https://docs.strongswan.org/docs/6.0/news/whatsNew.html (fetched 2026-12-05)
- https://docs.strongswan.org/docs/latest/swanctl/swanctlConf.html (located via search 2026-12-05, not fetched)
- https://strongswan.org/blog/2024/12/03/strongswan-6.0.0-released.html (located via search 2026-12-05, not fetched)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem (fetched 2026-12-04)
- https://www.rfc-editor.org/rfc/rfc8784 , https://www.rfc-editor.org/rfc/rfc9242 , https://www.rfc-editor.org/rfc/rfc9370
