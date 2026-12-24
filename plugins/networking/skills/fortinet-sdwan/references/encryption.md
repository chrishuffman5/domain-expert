# Fortinet SD-WAN Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: overlay (IPsec) encryption, management/orchestration links, PQ overlays. SD-WAN runs on FortiOS, so device-level storage and TLS details live in the `fortios` skill's `references/encryption.md`.

## Storage encryption

- SD-WAN adds no data store of its own. Each FortiGate keeps its configuration (overlay PSKs, certificates), SLA/health-check state and logs; FortiManager keeps the SD-WAN templates and device databases, FortiAnalyzer the logs.
- Device secret storage (reversible `ENC` secrets, `private-data-encryption`, encrypted backups) is covered in the `fortios` skill and is [UNVERIFIED] there for this pass.
- Overlay PSKs pushed from FortiManager templates also sit in the FortiManager database: protect its backups like the devices' own.

## Transport encryption

- Overlays are FortiOS IPsec tunnels (hub-and-spoke, ADVPN/ADVPN 2.0 shortcuts). Baseline: IKEv2, AES-256-GCM, PRF-SHA384, DH 20/21, PFS on phase 2, certificate auth from a re-issuable enterprise CA rather than fleet-wide PSKs.
- Underlay health checks and BGP-on-loopback ride inside the overlay and inherit its protection; probes sent over the raw underlay are cleartext.
- FortiManager (FGFM), FortiAnalyzer (OFTP) and Security Fabric links use TLS with device certificates: keep them on a management VRF or inside IPsec.
- FortiSASE PoP tunnels are IPsec to Fortinet's cloud; the PoP side's crypto is vendor-controlled.

## Post-quantum status

- Overlays can use hybrid ML-KEM through IKEv2 `addke1`..`addke7` (ML-KEM-512/768/1024) with `childless-ike enable`, per Fortinet's 7.6.5 guide; 7.2 and 7.4 have no ML-KEM option.
- ML-DSA / SLH-DSA certificate authentication needs FortiOS 8.0.
- ADVPN shortcut inheritance of `addke*`, FortiManager template support and FortiSASE PoP support are not documented. Details: `references/pqc-security.md`.

## Actions

1. Migrate IKEv1 overlays to IKEv2 and re-test ADVPN and BGP-on-loopback.
2. Upgrade hubs then spokes to 7.6.5+ and add a parallel PQ overlay (`addke1 ml-kem-768`, `childless-ike enable`) as the preferred SD-WAN member.
3. Retire classical overlays once every spoke is on the PQ member, so no branch silently falls back.
4. Move overlays from shared PSKs to certificate auth with short-lived certificates.
5. Keep FortiManager/FortiAnalyzer links on a management VRF or inside IPsec.

## Verification gaps

- No SD-WAN-specific encryption statements (ADVPN 2.0 shortcut crypto inheritance, FortiManager overlay template fields for `addke*`, FortiSASE PoP PQ) found in vendor docs on 2026-12-05.

## Sources

- https://docs.fortinet.com/document/fortigate/7.6.5/administration-guide/229631 (PQC for IPsec key exchange; fetched 2026-12-05)
- https://docs.fortinet.com/document/fortigate/8.0.0/new-features/316673 (IKEv2 ML-DSA/SLH-DSA; fetched 2026-12-04)
