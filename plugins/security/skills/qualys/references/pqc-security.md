# Qualys: Post-Quantum Cryptography Discovery

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Qualys is a SaaS scanner, so its own PQC posture is inherited from Qualys platform endpoints. Its PQC value lies in **discovering** which of your endpoints negotiate post-quantum key exchange. This file covers that discovery capability. For standards (FIPS 203/204/205, NIST IR 8547, CA/B Forum), see the `pki` and `overview` skills.

## What Certificate View reports

Source: Qualys CertView "View PQC Support Details" (page marked Draft, last updated November 2026).

- **Prerequisite:** include **QID 38994** in the option profile. It reports whether the server supports a PQC key-exchange algorithm.
- **Scan sources that evaluate PQC:** VM, Certificate View, WAS, EASM, VM_AUTH. Manually imported certificates and agent-based data show **Not Applicable**.
- **PQC Support status values:**
  - **Supported:** at least one PQC-capable key-exchange algorithm was detected.
  - **Not Supported:** the source can detect PQC, but none was found.
  - **Partial Support:** only some instances of the certificate use PQC key exchange.
  - **Not Applicable:** the status cannot be evaluated.
- **KEM column:** expand the plus icon to list all KEM algorithms detected for an asset or certificate. The vendor page does not name specific algorithms. Expect the hybrid TLS group names your servers offer, such as X25519MLKEM768 [UNVERIFIED: exact strings Qualys displays].
- **Cipher suite detail:** Key Exchange Algorithms, PQC Support (true/false), Cipher Suite Name, Category, Strength, Forward Secrecy.

### UI paths

- Certificates > Monitored: PQC status per certificate. Expand to see assets, with "View All" above five.
- Assets > Assets: PQC status per asset, with expandable certificates.
- Host instances: Monitored > Quick Actions > View Details > Hosts.
- Cipher suites: Certificates or Assets > expand > Grade icon > grade summary > expand "Cipher Suite".
- Dashboard: add the **"Post-Quantum Cryptography (PQC) Asset Readiness"** widget. It splits internal or external assets into Quantum-Safe Ready, Not Quantum-Safe, TLS 1.3 Enabled (No PQC), TLS 1.3 Enabled, and Legacy TLS Detected.

## Quantum exposure this helps you find

- **Key exchange (urgent, harvest-now-decrypt-later):** TLS endpoints without hybrid ML-KEM. This is what QID 38994 and the PQC Support column measure.
- **Signatures (less urgent):** RSA/ECDSA certificate keys and signature algorithms are visible in the normal CertView inventory. Public TLS certificates cannot be PQC yet, so use this data for planning and for private PKI, not as a failing finding.
- **Not covered by CertView PQC status:** SSH key exchange, IPsec/IKE, code signing, and application-level crypto. Use other QIDs, PC policies or a CBOM tool for these [UNVERIFIED: no Qualys PQC coverage for SSH found].

## Inventory workflow

1. Clone the option profile used for external and internal certificate scans and add QID 38994.
2. Run VM or CertView scanner scans (not agent-only) against TLS services, and EASM for the internet-facing perimeter.
3. Add the PQC Asset Readiness widget and split it into external and internal views. Prioritize external "Not Quantum-Safe" and "Legacy TLS Detected".
4. Investigate **Partial Support** first. It usually means mixed TLS stacks behind one name (e.g. some pool members on OpenSSL < 3.5, or a CDN edge with PQC and an origin without it).
5. Remediate at the terminator: OpenSSL 3.5+ (X25519MLKEM768 in the default keyshare), Go 1.24+ with go.mod `go` >= 1.24, AWS ELB `ELBSecurityPolicy-TLS13-*-PQ-2025-09` policies, Azure Front Door (hybrid by default), or Windows SChannel with hybrid groups explicitly enabled (off by default).
6. Rescan and track Supported counts over time as the migration KPI.

## Verification outside Qualys

Confirm a "Supported" or "Not Supported" result directly:

```bash
# OpenSSL 3.5+ client: succeeds only if the server accepts the hybrid group
openssl s_client -connect host.example.com:443 -groups X25519MLKEM768 -brief </dev/null
# Look for "Negotiated TLS1.3 group: X25519MLKEM768"
```

## Interim guidance

- Push TLS 1.3 everywhere. The widget treats "TLS 1.3 Enabled (No PQC)" as one step from ready, because hybrid ML-KEM groups exist only in TLS 1.3.
- Retire legacy TLS (1.0/1.1) with existing VMDR QIDs first; those hosts cannot get PQC without a stack upgrade.
- Shorten certificate lifetimes and automate renewal so that a later signature-algorithm swap is routine.

## Gaps

- No Qualys documentation was found on ML-DSA/SLH-DSA certificate detection as a PQC status [UNVERIFIED].
- The PQC Support page is still marked Draft, so field names may change.
- Qualys platform endpoints' own PQC TLS support was not confirmed [UNVERIFIED].

## Sources

- https://docs.qualys.com/en/certview/latest/assets_certificates/pqc_details.htm (fetched 2026-12-04)
- https://docs.qualys.com/en/certview/latest/get_started/certview_qids.htm (located via search 2026-12-04, not fetched)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (wave 1 verified; ELB PQ policies)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (SChannel hybrid groups off by default; replaces the retired tls-supported-groups page)
