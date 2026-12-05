# CyberArk PAM and Conjur: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation (docs.cyberark.com was not reachable from this environment on 2026-12-05; CyberArk-specific markers remain). Claims marked [UNVERIFIED] were not confirmed in a vendor source.

No PQC product support or roadmap was found in CyberArk documentation for PAM Self-Hosted, Privilege Cloud, PSM, CPM, Conjur, or Secrets Hub as of 2026-12-04. CyberArk publishes general PQC guidance (blog posts on post-quantum identity security and "building resilience while padlocks still work"), but no product algorithms, versions, or settings. The CyberArk pages could not be retrieved in this pass. Machine-identity and certificate PQC (the former Venafi portfolio) is covered by the `venafi` skill.

This file maps where CyberArk components use public-key crypto, what they inherit, and how to harden them until CyberArk publishes PQC support.

## Quantum exposure inventory

| Component / link | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| PVWA (IIS) to browsers and REST clients | TLS via Windows SChannel | Harvest-now-decrypt-later (HNDL) on credentials retrieved via UI/REST | Urgent |
| Components (PVWA, CPM, PSM, CP/AAM, PTA) to Digital Vault, port 1858 | CyberArk Vault protocol; CyberArk documents a "Configure TLS protocol for the Vault" procedure (located via search 2026-12-05, not fetched), but the negotiated key exchange is not stated in pages read [UNVERIFIED] | HNDL on every password retrieval and rotation if the key exchange is classical | Urgent |
| Digital Vault storage | AES-256 per object (Safe key + Server key + Master key chain) | Not quantum-vulnerable at 256 bits | None |
| Primary Vault to DR Vault replication | CyberArk Vault protocol [UNVERIFIED key exchange] | HNDL on the full encrypted Vault data stream (objects stay AES-256 inside) | Medium |
| Vault Server/Master keys, often in an HSM or on the Master CD | Symmetric, plus HSM vendor crypto | Low for the AES keys; check the HSM's own PQC status | Low |
| PSM (RDP gateway) and PSM for SSH / PSMP | RDP TLS (SChannel/CredSSP); SSH KEX and host keys on the PSMP host | HNDL on recorded admin sessions; host-key forgery later | Urgent (KEX) / Medium (host keys) |
| CPM to targets (WinRM/RPC, SSH, ODBC/DB TLS, REST) | Target-dependent TLS/SSH | HNDL on new passwords set during rotation | High |
| Credential Provider / Central Credential Provider (CCP) REST | TLS (IIS for CCP), client certs | HNDL | High |
| Conjur API (Leader/Followers) | TLS (Conjur appliance: NGINX + OpenSSL in a FIPS Ruby image) | HNDL on secret fetches | Urgent |
| Conjur Leader to Follower replication | PostgreSQL replication over TLS [UNVERIFIED transport details] | HNDL on the replicated database (secrets are AES-256-GCM inside) | Medium |
| Conjur access tokens | Signed with Slosilo RSA-2048 keys (Conjur OSS source) | Forgery later; tokens are short-lived (minutes), so risk applies mainly to long-lived trust | Medium |
| Conjur secret storage | Slosilo symmetric AES-256-GCM (v2.0+) under the data key | Not quantum-vulnerable | None |
| Secrets Hub to AWS Secrets Manager / Azure Key Vault / GCP | Cloud API TLS | HNDL; partly decided by the cloud endpoint (see `aws-secrets`, `azure-key-vault`) | High |
| Identity / SSO (SAML, OIDC), PKI auth, RADIUS | IdP signatures, client certs | Forgery later | Medium |

## Vendor and inherited PQC status

- **CyberArk:** no product PQC statement (ML-KEM, ML-DSA, hybrid TLS, PQ SSH) found in documentation.
- **Windows components (PVWA, CCP, PSM, CPM on Windows Server):** TLS comes from SChannel. Microsoft Learn (fetched 2026-12-05) lists SChannel hybrid groups `x25519_mlkem768`, `secp256r1_mlkem768` and `secp384r1_mlkem1024` (TLS 1.3 only), disabled by default and enabled through the ECC Curve Order policy or the TLS cmdlets. Minimum builds: Windows Server 2025 build 29550 (described as Windows Insider Preview), Windows 11 24H2/25H2 26100.8514. Current production Windows Server builds therefore offer classical groups only unless you are on those builds and enable the groups.
- **PSMP (Linux):** SSH key exchange comes from the host's OpenSSH, so a PQ KEX (`mlkem768x25519-sha256`, `sntrup761x25519-sha512`) depends on the PSMP host OS and the OpenSSH version CyberArk supports for PSMP [UNVERIFIED: CyberArk PSMP OpenSSH support matrix not checked].
- **Conjur:** the server image builds on `cyberark/ubuntu-ruby-fips`. NGINX TLS groups follow that image's OpenSSL. PQ hybrid TLS needs OpenSSL 3.5+ in the image and a FIPS provider that permits ML-KEM [UNVERIFIED for current Conjur Enterprise appliance builds]. Conjur access-token signing uses RSA-2048 (Slosilo); no ML-DSA option.
- **Privilege Cloud / Conjur Cloud / Secrets Hub (SaaS):** endpoint TLS is operated by CyberArk; no PQ TLS statement found [UNVERIFIED].

## Configuration

There is no CyberArk-side PQC setting to turn on. What you control:

- **Front web tiers with a PQ-capable reverse proxy.** For PVWA, CCP, and Conjur Followers exposed beyond a trusted segment, terminate client TLS on a load balancer or proxy that offers `X25519MLKEM768` (OpenSSL 3.5+ NGINX/HAProxy/Envoy, or a cloud LB PQ policy). Re-encrypt to the component. This protects the internet- or WAN-facing hop, which is the main HNDL exposure.
- **PSMP host SSH.** On the PSMP host, make sure the OpenSSH build offers a PQ KEX, and do not remove it with a `KexAlgorithms` line. Check against CyberArk's PSMP supported-OS list before upgrading OpenSSH:

```bash
ssh -Q kex | grep -E 'mlkem768x25519-sha256|sntrup761x25519-sha512'
sshd -T | grep -i kexalgorithms
```

- **Conjur clients.** Use client runtimes that offer hybrid TLS (Go 1.24+, OpenSSL 3.5+, JDK with hybrid TLS) so they negotiate PQ automatically once a PQ-capable front end is in place.
- **Keep the 1858 Vault protocol on segmented networks.** Restrict it to component subnets with firewall rules. Its key exchange is not documented as PQ.

## Verification

```bash
# PVWA / CCP / Conjur front end (OpenSSL 3.5+)
openssl s_client -connect pvwa.example.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 \
  | grep -E 'Negotiated TLS1.3 group|Server Temp Key'
openssl s_client -connect conjur.example.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 \
  | grep 'Negotiated TLS1.3 group'

# PSMP: which KEX did a session negotiate?
ssh -v -p 22 user@psm.example.com 2>&1 | grep 'kex: algorithm'
```

## Interim hardening

- Always require TLS 1.3 on PVWA, CCP, and Conjur where clients allow it. Hybrid groups exist only in TLS 1.3.
- Always rotate privileged credentials frequently with CPM (one-time-password mode for high-value accounts). A password captured over a classical link is worthless once rotated.
- Always segment port 1858 and component-to-Vault traffic onto dedicated networks. An attacker has to capture traffic before they can harvest it.
- Keep Conjur secret values short-lived (dynamic or rotated secrets) and Conjur access tokens at their default short TTL.
- Inventory long-lived signing trust: SAML signing certificates, Conjur Slosilo keys, PKI-authentication CAs. Shorten lifetimes so a later move to ML-DSA is a rotation.
- For Secrets Hub targets, rely on the cloud provider's PQ TLS where available (AWS endpoints accept hybrid ML-KEM). See the `aws-secrets` skill.

## Gaps and roadmap

- No published CyberArk PQC roadmap for the Vault protocol, PSM/PSMP, Conjur, Privilege Cloud, or Secrets Hub [UNVERIFIED: vendor blog pages not retrievable in this pass].
- Vault protocol (1858) key-exchange algorithm is not publicly documented.
- Conjur token signing is RSA-only per the open-source Slosilo implementation.
- Windows SChannel hybrid TLS availability by Windows Server version decides PVWA/CCP/PSM status (see the Learn page below: off by default, Server 2025 build 29550+).

## Sources

- https://github.com/cyberark/slosilo/blob/master/lib/slosilo/key.rb (RSA-2048 keys; fetched 2026-12-04)
- https://github.com/cyberark/slosilo/blob/master/README.md (AES-256-GCM symmetric scheme in v2.0; fetched 2026-12-04)
- https://github.com/cyberark/conjur/blob/master/Dockerfile (ubuntu-ruby-fips base image; fetched 2026-12-04)
- https://github.com/cyberark/conjur/blob/master/CHANGELOG.md (FIPS mode history; latest 1.27.1, 2026-07-08; fetched 2026-12-04)
- https://www.cyberark.com/resources/least-privilege/post-quantum-identity-security-moving-from-risk-to-readiness (vendor general guidance; not retrievable, robots.txt unreachable)
- https://www.cyberark.com/resources/zero-trust/post-quantum-cryptography-pqc-how-to-build-resilience-while-padlocks-still-work (vendor general guidance; not fetched)
- https://www.microsoft.com/en-us/security/blog/2025/08/20/quantum-safe-security-progress-towards-next-generation-cryptography/ (Windows TLS / SymCrypt; fetched 2026-12-04)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (SChannel ML-KEM groups, defaults, minimum builds; fetched 2026-12-05)
- https://docs.cyberark.com/pam-self-hosted/latest/en/content/pas%20inst/tls-configure-vault.htm (Configure TLS protocol for the Vault; located via search 2026-12-05, not fetched)
- https://csrc.nist.gov/pubs/fips/203/final, https://csrc.nist.gov/pubs/ir/8547/ipd (standards and transition timeline)
