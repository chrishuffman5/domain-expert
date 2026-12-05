# FortiOS (FortiGate) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: how FortiGate protects stored secrets, admin/VPN/inspection TLS, IPsec ciphers, hybrid ML-KEM in IKEv2 and deep inspection.

## Storage encryption

- A FortiGate stores configuration (with VPN PSKs, admin and RADIUS/LDAP secrets, private keys of local certificates), logs on local disk where present, and backups you export.
- Configuration secrets are stored in reversible encrypted form (`ENC ...` in the config). By default FortiOS uses a built-in key; the `private-data-encryption` option under `config system global` lets you set your own key. [UNVERIFIED: not fetched this pass; confirm in the admin guide for your release]
- Configuration backups can be password-encrypted at export; always encrypt backups that leave the device, because they contain every secret. [UNVERIFIED: option names not re-read]
- Local certificate private keys live in the device key store; HSM/TPM backing is model-dependent and not covered in pages read.

## Transport encryption

- IPsec (site-to-site, ADVPN, dial-up): IKEv2 with AES-256-GCM, PRF-SHA384, DH 20/21 and PFS on phase 2 is the hardened baseline; IKEv1 has no PQ path.
- Agentless VPN (formerly SSL VPN web mode), SSL VPN tunnel mode, ZTNA access proxy: TLS with a FortiGate server certificate; replace the factory self-signed certificate.
- HTTPS/SSH administration: restrict to trusted hosts and a management interface; limit admin TLS versions (e.g. `set admin-https-ssl-versions tlsv1-3`, from the existing pqc-security notes).
- SSL/SSH deep inspection terminates both legs and re-signs server certificates with the inspection CA, so the FortiGate is the TLS endpoint for both client and server sides.
- Fabric links (FortiManager FGFM, FortiAnalyzer OFTP, Security Fabric) use TLS with device certificates: keep them on a management network or inside IPsec.

## Post-quantum status

- IPsec: IKEv2 additional key exchanges `addke1`..`addke7` (RFC 9370 model) with ML-KEM-512/768/1024; Fortinet's 7.6.5 guide documents it and requires `childless-ike enable`. First release 7.6.1 is [UNVERIFIED].
- 7.6.5: hybrid PQC TLS in flow-mode SSL deep inspection (needs the updated IPS engine) and PQC for agentless VPN.
- 8.0: ML-DSA / SLH-DSA certificate authentication for IKEv2.
- RFC 8784 PPK and QKD key retrieval exist; first releases unconfirmed. Details: `references/pqc-security.md`.

## Actions

1. Move every tunnel to IKEv2 and upgrade to 7.6.5+ (mature patch), then add `addke1 ml-kem-768` with `childless-ike enable` on both ends.
2. Upgrade firmware and IPS engine together before relying on flow-mode deep inspection of PQ clients.
3. Set your own `private-data-encryption` key and encrypt every exported backup.
4. Lock admin access to trusted hosts on a management interface, TLS 1.3 only.
5. Replace factory certificates on agentless VPN, ZTNA and admin GUI with enterprise-CA certificates that you can re-issue.

## Verification gaps

- Storage encryption (private-data-encryption, backup encryption) was not re-read in vendor docs on 2026-12-05; fetch budget spent on PQ pages.
- The first FortiOS release with `addke*` is not stated on the 7.6.5 page (its canonical URL now points to 8.0.3).
- Proxy-mode deep inspection PQ status and FortiClient-side PQC are not stated.

## Sources

- https://docs.fortinet.com/document/fortigate/7.6.5/administration-guide/229631 (PQC for IPsec key exchange; fetched 2026-12-05)
- https://docs.fortinet.com/document/fortigate/7.6.0/new-features/90507 (hybrid PQC in flow-mode deep inspection; fetched 2026-12-04)
- https://docs.fortinet.com/document/fortigate/7.6.5/administration-guide/43632 (PQC for agentless VPN; title fetched 2026-12-04)
- https://docs.fortinet.com/document/fortigate/8.0.0/new-features/316673 (IKEv2 ML-DSA/SLH-DSA; fetched 2026-12-04)
