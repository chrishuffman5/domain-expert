# VMware vSphere (ESXi / vCenter): Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

> Research note: Broadcom/VMware documentation could not be fetched or searched in this pass (shared research budget exhausted). No Broadcom PQC statement for vSphere was located; every vendor-specific claim below is therefore marked [UNVERIFIED]. Re-check the vSphere Security guide and VCF release notes before relying on it.

## Quantum exposure inventory

| Surface | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| vSphere Client / API / PowerCLI to vCenter (443) | TLS key exchange | Harvest-now-decrypt-later (HNDL) of admin sessions and credentials | High |
| vCenter to ESXi (vpxa/hostd, 443/902) | TLS | HNDL; also carries per-migration vMotion keys [UNVERIFIED] | High |
| Encrypted vMotion (default Opportunistic for unencrypted VMs; always on for encrypted VMs) | AES-GCM on the data path; one-time key delivered over the vCenter-to-host TLS channel [UNVERIFIED] | Symmetric data path is fine; exposure is the control-channel TLS | High for cross-site vMotion |
| Unencrypted vMotion / vSAN traffic / NFS | None (plaintext) unless vSAN data-in-transit encryption is on | Readable today, quantum or not | Urgent: encrypt or isolate first |
| Standard Key Provider to KMS (KMIP over TLS) | TLS (mutual) | HNDL of KEK exchange | Urgent |
| VM Encryption / vSAN encryption (DEKs, XTS-AES-256) | Symmetric | Not quantum-vulnerable | None |
| Native Key Provider (key in vCenter, backup file) | Password/symmetric protection [UNVERIFIED] | Low | Low |
| VMCA / custom certificates, ESXi host certs, SSO (STS) token signing | RSA signatures | Forgery later; long-lived VMCA root | Medium |
| ESXi SSH, DCUI-adjacent SSH to vCenter appliance | SSH KEX | HNDL | Medium (disable when not in use) |
| vSphere Replication, VCF/SDDC Manager, NSX, Aria | TLS | HNDL | High for WAN replication |
| VIB/firmware/image signing, Secure Boot | RSA signatures | Forgery later; long-lived roots | Plan |

## Vendor PQC status

- **TLS profiles**: vSphere 8.0 Update 3 introduced TLS profiles (`COMPATIBLE` default, `MANUAL` for custom ciphers; vCenter profiles API-only) and ESXi 9.0 adds `NIST_2024_TLS_13_ONLY` (Broadcom TechDocs and KB 440138, fetched 2026-12-05). The `NIST_2024` name on 8.0 U3 was not confirmed on the pages read [UNVERIFIED]. No profile documented as offering ML-KEM groups [UNVERIFIED].
- **vSphere 9 / VCF 9**: no PQC (ML-KEM key exchange, ML-DSA certificates) statement found [UNVERIFIED]. The skill's `versions/9.md` notes ACME certificate support and automated certificate rotation, which make a later certificate-algorithm change cheaper.
- **Underlying TLS library**: ESXi and vCenter ship VMware-built OpenSSL; whether any release ships OpenSSL 3.5+ with hybrid groups enabled is [UNVERIFIED]. Nothing is inherited from the guest OS.
- **KMIP / key providers**: no PQ KMIP TLS documented [UNVERIFIED]; the KMS vendor's TLS stack also matters.
- **FIPS**: vSphere has FIPS 140-validated modules for classical algorithms; no PQC algorithm validation published [UNVERIFIED].

## Configuration

There is no PQC switch to turn on [UNVERIFIED]. Do what is available now:

```bash
# ESXi 8.0 U3+: view / set the TLS profile (reboot required) [UNVERIFIED syntax; check esxcli system tls help]
esxcli system tls server get
esxcli system tls server set --profile=NIST_2024

# Confirm what each management endpoint negotiates
openssl s_client -connect esxi01.example.com:443 -tls1_3 </dev/null 2>&1 | grep -E 'Protocol|Negotiated TLS1.3 group|Server Temp Key'
```

```powershell
# vCenter: encryption posture for vMotion and VMs (PowerCLI)
Get-VM | Select Name, @{n='vMotionEncryption';e={$_.ExtensionData.Config.MigrateEncryption}}, @{n='Encrypted';e={$_.ExtensionData.Config.KeyId -ne $null}}
# Set required encrypted vMotion on a VM
$spec = New-Object VMware.Vim.VirtualMachineConfigSpec; $spec.MigrateEncryption = 'required'
(Get-VM app01).ExtensionData.ReconfigVM($spec)
Get-KeyProvider   # PowerCLI 13+ [UNVERIFIED cmdlet name]; lists Standard/Trusted/Native key providers
```

- Set encrypted vMotion to `required` for sensitive VMs (default `opportunistic`), and enable vSAN data-in-transit encryption: both make the bulk data symmetric-encrypted so only the TLS control channel remains HNDL-exposed.
- For the Standard Key Provider, choose a KMS whose KMIP endpoint supports hybrid ML-KEM TLS 1.3 when it becomes available (check the KMS vendor; e.g. the `vault` skill), and keep the KMS on an isolated management network.

## Verification

```bash
# TLS 1.3 and group per endpoint (OpenSSL 3.5+ client); expect a classical group today
for h in vcenter.example.com esxi01.example.com; do
  echo "== $h"; openssl s_client -connect $h:443 -tls1_3 -groups X25519MLKEM768:X25519:P-256 </dev/null 2>&1 \
    | grep -E 'Protocol|Negotiated TLS1.3 group|Server Temp Key'; done

# KMIP endpoint (port 5696) from a management host
openssl s_client -connect kms.example.com:5696 -tls1_3 -groups X25519MLKEM768:X25519 </dev/null 2>&1 | grep -iE 'group|Temp Key'
```

If `X25519MLKEM768` is ever negotiated, record the build that introduced it; until then, treat the management plane as classical.

## Interim hardening

- Always isolate management, vMotion, vSAN and KMIP traffic on dedicated non-routed VLANs; it narrows who can record traffic for later decryption.
- Always require encrypted vMotion for sensitive VMs and enable vSAN data-in-transit encryption; never run cross-site vMotion or replication in plaintext.
- Apply the strictest TLS profile your clients support (`NIST_2024` on 8.0 U3+), disable TLS 1.0/1.1, and prefer TLS 1.3.
- Carry cross-site vMotion, vSphere Replication and VCF links over a PQC-capable IPsec/VPN (see the `ipsec` skill) until vSphere offers hybrid key exchange.
- Keep ESXi SSH and the vCenter appliance shell disabled; enable only for break-glass.
- Shorten certificate lifetimes (ACME on vSphere 9) and inventory the VMCA root and SSO signing certificates for later ML-DSA migration.
- Put the vSphere Client behind a PQC-capable reverse proxy only if your support policy permits it [UNVERIFIED support status]; never proxy ESXi-to-vCenter traffic.

## Gaps and roadmap

- No Broadcom PQC roadmap for vSphere/VCF located [UNVERIFIED].
- ML-KEM groups in ESXi/vCenter TLS profiles, PQ KMIP, PQ SSO token signing, ML-DSA VMCA: all [UNVERIFIED / not announced].
- Guests are independent: a VM's own TLS/SSH posture follows its OS (see the `os` plugin skills).

## Sources

- Broadcom pages fetched 2026-12-05 (VM Encryption, encrypted vMotion, Managing vSphere TLS, KB 440138) are listed in `encryption.md`. None mentions ML-KEM, key-exchange groups or PQC.
- https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final (NIST standards; not re-fetched)
- https://csrc.nist.gov/pubs/ir/8547/ipd (NIST IR 8547 transition timeline; not re-fetched)
