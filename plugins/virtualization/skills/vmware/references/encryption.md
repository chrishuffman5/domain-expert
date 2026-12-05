# VMware vSphere Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running ESXi/vCenter build. Pages read are vSphere 8.0; check the 9.0 equivalents before relying on them for VCF 9.

## Storage encryption

- **VM Encryption is off by default** and is applied per VM through a storage policy. It needs a key provider and the Cryptographic Operations privileges (the No Cryptography Administrator role excludes them).
- **Algorithm**: the DEK encrypts VMDKs with XTS-AES-256 (512-bit key); the KEK wraps the DEK with AES-256.
- **Key hierarchy by provider**:
  - *Standard key provider*: vCenter fetches KEKs from an external KMS and stores only the KEK ID. ESXi never writes the KEK to disk and holds it in memory for HA/vMotion/DRS. ESXi hosts cannot reach the KMS directly.
  - *Trusted key provider* (vSphere Trust Authority): KEK is released only to attested hosts.
  - *vSphere Native Key Provider*: vCenter generates a primary key and pushes it to cluster hosts; no external KMS. Back up the NKP before use (backup procedure is on the NKP overview page, not fetched).
- **What is encrypted**: VMDK data, NVRAM, VSWP, VMSN, and a key bundle in the VMX. **Not encrypted**: log files, most of the VMX/VMSD, most of the VMDK descriptor. ESXi core dumps are encrypted once a host is in encryption mode; vCenter core dumps are not.
- **vTPM**: adding a vTPM encrypts the VM home files (and swap) but not the disks; encrypt disks explicitly.
- **vSAN encryption** (data-at-rest and data-in-transit) is a separate cluster setting; it was not re-fetched in this pass (see gaps).

## Transport encryption

- **Management plane** (vSphere Client, API, PowerCLI, vCenter-to-ESXi): TLS 1.2 and 1.3. From vSphere 8.0 Update 3, ESXi and vCenter use **TLS profiles**; `COMPATIBLE` is the default. Change cipher lists only after switching to `MANUAL`. ESXi profiles are set via vSphere Client, esxcli or API; vCenter profiles only via the API.
- ESXi 9.0 adds `NIST_2024_TLS_13_ONLY`. The `NIST_2024` profile name for 8.0 U3 was not confirmed on the pages read [UNVERIFIED].
- **vMotion**: encrypted vMotion default is **Opportunistic** for unencrypted VMs (encrypts only if both hosts support it); set **Required** to block plaintext. Encrypted VMs always migrate encrypted and cannot be set lower. Same-host datastore moves of unencrypted disks are not encrypted.
- **Cross-vCenter**: encrypted VMs need the same key provider name on both sides (standard: vCenter 7.0+, ESXi 6.7+, same key servers; NKP: matching KDK).
- **KMIP**: vCenter-to-KMS traffic is KMIP over TLS with certificate trust on both sides [UNVERIFIED on pages read]; TLS versions and groups not stated.
- No key-exchange groups or curves are documented on the TLS profile pages read.

## Post-quantum status

- No Broadcom ML-KEM/ML-DSA statement for ESXi, vCenter, KMIP or VCF was located [UNVERIFIED]; treat the management plane and KMIP as classical TLS.
- Data at rest (XTS-AES-256) and encrypted vMotion data paths are symmetric and not Shor-exposed; the control channels that deliver keys are the exposure.
- Details, exposure inventory and probes: `pqc-security.md`.

## Actions

1. Set encrypted vMotion to **Required** for sensitive VMs; Opportunistic silently falls back to plaintext.
2. Use a standard key provider (external KMIP KMS) or back up the Native Key Provider before encrypting any VM.
3. On ESXi 8.0 U3+ / 9.0, move from `COMPATIBLE` to the strictest profile your clients support (`NIST_2024_TLS_13_ONLY` on 9.0).
4. Isolate management, vMotion, vSAN and KMIP networks; tunnel cross-site traffic through a PQC-capable IPsec VPN (see the `ipsec` skill).
5. Probe 443 and KMIP 5696 with `openssl s_client -groups X25519MLKEM768:X25519` after each upgrade and record the negotiated group.

## Verification gaps

- vSAN encryption (algorithms, data-in-transit default), encrypted vMotion cipher and key delivery, KMIP TLS versions: not re-fetched or not stated on pages read as of 2026-12-05.
- Exact `esxcli system tls server` syntax and reboot requirement: not stated on the pages read.

## Sources

- https://techdocs.broadcom.com/us/en/vmware-cis/vsphere/vsphere/8-0/vsphere-security/virtual-machine-encryption/how-vmcrypt-protects-your-environment.html (fetched 2026-12-05)
- https://techdocs.broadcom.com/us/en/vmware-cis/vsphere/vsphere/8-0/vsphere-security/virtual-machine-encryption/encrypted-vsphere-vmotion.html (fetched 2026-12-05)
- https://techdocs.broadcom.com/us/en/vmware-cis/vsphere/vsphere/8-0/vsphere-security/managing-tls-protocol-configuration-with-the-tls-reconfiguration-utility/managing-vsphere-tls.html (fetched 2026-12-05)
- https://knowledge.broadcom.com/external/article/440138/determine-active-tls-ciphers-in-esxi-80.html (fetched 2026-12-05)
- https://techdocs.broadcom.com/us/en/vmware-cis/vsphere/vsphere/8-0/vsphere-security/configuring-and-managing-vsphere-native-key-provider/vsphere-native-key-provider-overview.html (located via search 2026-12-05, not fetched)
- https://techdocs.broadcom.com/us/en/vmware-cis/vsphere/vsphere/9-0/vsphere-security/managing-tls-protocol-configuration-with-the-tls-reconfiguration-utility.html (located via search 2026-12-05, not fetched)
