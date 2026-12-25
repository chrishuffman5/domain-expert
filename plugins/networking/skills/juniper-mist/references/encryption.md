# Juniper Mist Encryption and Post-Quantum Status

> Baseline from Juniper documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: the Mist cloud changes continuously, so re-check the current cloud service description.

## Storage encryption

- SaaS, hosted on AWS and GCP (ISO 27001 data centers); device data may move to AWS for AI troubleshooting.
- Juniper states data in the cloud is stored with AES-256 and the database is block-encrypted; user and device data is anonymized and encrypted.
- Key management: "robust key management processes" only; no customer-managed key (BYOK/HYOK) option is documented.
- The org holds every PSK, RADIUS secret and API token for its sites: protect the org with SSO, MFA, least-privilege roles and scoped, rotated tokens.

## Transport encryption

- **AP to cloud:** HTTPS/TLS 1.2+ with AES-128; mutual authentication by device certificate plus a per-AP shared key set at manufacturing. An older Mist page (2018) says APs use TLS 1.2 only.
- **Switches and gateways (Junos) to cloud:** SSH to the Mist cloud, so SSH key exchange decides HNDL exposure (see `juniper-junos`).
- **Portal and API:** HTTPS/TLS 1.2+ encrypted with AES-256; management console certificate uses a 2048-bit RSA key; 4096-bit key for certificate signature.
- **AP to Mist Edge:** Mist Tunnel (`udp` or `ip` encapsulation) with optional IPsec; enable IPsec on untrusted paths. **RADIUS:** use the RadSec (RADIUS over TLS) proxy across the WAN.
- **Wi-Fi:** WPA3-Enterprise/EAP-TLS with PMF; WPA3-SAE and PSK are classical.

## Post-quantum status

- No PQC statement in the Mist cloud service description or the Mist TLS page (fetched 2026-12-05). No ML-KEM/ML-DSA roadmap found for cloud, APs, Mist Edge or Access Assurance [UNVERIFIED].
- PQ changes can arrive only through cloud and firmware updates; Junos devices inherit Junos SSH KEX status.
- Exposure inventory and EAP sizing: `pqc-security.md` in this folder.

## Actions

1. Test the cloud and API endpoints from an OpenSSL 3.5+ client (`openssl s_client -groups X25519MLKEM768`) and record the negotiated group.
2. Enable IPsec for Mist Edge tunnels on untrusted paths, and RadSec instead of UDP RADIUS across the WAN.
3. Enforce SSO with MFA on the org; scope and rotate API tokens.
4. Prefer WPA3-Enterprise EAP-TLS with PMF; never call SAE or multi-PSK quantum-safe.
5. Ask Juniper/HPE for a Mist PQC roadmap and any BYOK option at renewal.

## Verification gaps

- TLS 1.3 support, cipher suites and negotiated groups for the portal/API not stated.
- Key-exchange algorithms for AP-to-Mist Edge IPsec not stated [UNVERIFIED].
- Customer-managed keys not documented.

## Sources

- https://support.juniper.net/support/pdf/guidelines/mist-ai-cloud-service-description.pdf (fetched 2026-12-05)
- https://www.mist.com/documentation/tls-protocol-mist-use/ (fetched 2026-12-05; page dated 2018)
- https://www.juniper.net/documentation/us/en/software/mist/mist-access/topics/concept/mist-nac-architecture.html (located via search 2026-12-05, not fetched)
