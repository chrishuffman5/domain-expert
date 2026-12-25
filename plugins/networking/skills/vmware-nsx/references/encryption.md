# VMware NSX Encryption and Post-Quantum Status

> Baseline from Broadcom documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running NSX version. Detailed PQC inventory: `pqc-security.md`.

## Storage encryption

- NSX Manager holds the policy database, certificates, credentials for compute managers and backups. Encryption at rest of the Manager appliance disk and of backup files is not stated in the pages read; protect backup targets (SFTP) and the vSphere datastore holding the appliances (vSAN/VM encryption) as the at-rest control.
- Geneve overlay traffic is not stored, but note it is cleartext on the wire (see below).

## Transport encryption

- **Manager UI/API (TCP 443)**: `GET/PUT /api/v1/cluster/api-service` controls `protocol_versions` and `cipher_suites` for all cluster nodes (change restarts the API service). NSX 4.2 supports TLS 1.2 and 1.3 and no longer supports TLS 1.1, but upgraded systems can keep 1.1 enabled (4.2.5 release notes). Some CBC and non-ECDHE RSA suites remain enabled by default. No key-exchange group (curve) setting is documented.
- **Edge IPsec VPN / L2 VPN**: IKE profile options (NSX 4.0) are IKEv1, IKEv2 (default) or IKE-Flex; AES 128/256 CBC and AES-GCM 128/192/256 (GCM with IKEv2 only); SHA1, SHA2-256/384/512; DH groups 2, 5, 14, 15, 16, 19, 20, 21. **Insecure default**: the built-in `nsx-default-l3vpn-ike-profile` and `nsx-default-l2vpn-ike-profile` use AES-128-CBC, SHA2-256, DH group 14 and a 24 h SA lifetime.
- **Geneve overlay and Federation RTEP**: not encrypted by NSX; protect inter-site links with an encrypted underlay (IPsec or MACsec).
- **Manager cluster, Manager to transport node, Federation GM-LM**: TLS with NSX certificates; versions and groups for these internal channels are not stated in the pages read.

## Post-quantum status

- No PQC support or roadmap found in Broadcom documentation as of 2026-12-05. IKE profiles have no ML-KEM, RFC 9370 or RFC 8784 PPK option; the Manager API exposes no group list, so hybrid ML-KEM cannot be configured.
- Avi Load Balancer and VCF crypto roadmaps remain unverified. Details and verification: `pqc-security.md`.

## Actions

1. Replace the default IKE/IPsec profiles with custom ones: IKEv2 only, AES-256-GCM, DH group 20 or 21, PFS, short lifetimes; remove groups 2/5 and SHA1.
2. Tighten the Manager API service: disable TLS 1.1 (left on by upgrades) and non-ECDHE/CBC suites via `/api/v1/cluster/api-service`; keep TLS 1.3 enabled.
3. Never carry Geneve/RTEP or L2 VPN across untrusted links without an encrypted underlay; terminate tunnels that need PQ now on a PQ-capable gateway beside the Edge (see the `ipsec` skill).
4. Encrypt backup targets and the datastore holding NSX Manager appliances; restrict Manager access to a management network.

## Verification gaps

- Manager appliance disk and backup-file encryption, internal channel TLS settings, and Avi SSL profile groups are not stated in the pages read (2026-12-05).
- The IKE group list was read from the NSX 4.0 guide; confirm for 4.2 and 9.x.

## Sources

- https://techdocs.broadcom.com/us/en/vmware-cis/nsx/vmware-nsx/4-2/release-notes/vmware-nsx-425-release-notes.html (TLS statement)
- https://techdocs.broadcom.com/us/en/vmware-cis/nsx/vmware-nsx/4-0/administration-guide/virtual-private-network-vpn/adding-profiles/add-ike-profiles.html (fetched 2026-12-05)
- https://techdocs.broadcom.com/us/en/vmware-cis/nsx/vmware-nsx/4-2/administration-guide/operations-and-management/managing-the-nsx-manager-cluster/update-api-service-configuration-of-the-nsx-manager-cluster.html (fetched 2026-12-05)
- https://techdocs.broadcom.com/us/en/vmware-cis/nsx/vmware-nsx/9-0/administration-guide/virtual-private-network-vpn/adding-profiles/add-ipsec-profiles.html (located via search 2026-12-05, not fetched)
- https://knowledge.broadcom.com/external/article/324163 (TLS v1.1 disabled by default from NSX 4.1.1; title seen via search 2026-12-05, not fetched)
