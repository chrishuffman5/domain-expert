# NetScaler ADC Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

> Research note: the NetScaler documentation page for this feature is rendered client-side and its body could not be retrieved during verification. Feature existence, title and scope below come from the vendor page metadata; build numbers, curve names and CLI syntax are therefore marked [UNVERIFIED]. Read the vendor page before changing production. Re-fetched 2026-12-05: body still client-rendered.

## Quantum exposure inventory

| Use of public-key crypto | NetScaler object | Quantum risk | Urgency |
|---|---|---|---|
| Front-end TLS on SSL/HTTP vServers, Gateway (VPN) vServers, CS vServers | `ssl vserver`, SSL profile (front-end) | ECDHE key exchange: harvest-now-decrypt-later (HNDL) | **Urgent** |
| Back-end TLS (SSL bridging/re-encryption to services) | `ssl service`, `ssl serviceGroup`, back-end SSL profile | HNDL on the backend leg | **Urgent** across untrusted networks |
| NetScaler Gateway / Citrix VDA / ICA proxy (HDX) | Gateway vServer | HNDL of remote-access sessions | **Urgent** |
| GSLB MEP and site-to-site metric exchange, cluster/HA sync | RPC nodes, `gslb site` | HNDL of control traffic | Medium |
| Certificates, mTLS client auth, OCSP | `ssl certKey`, `ssl vserver -clientAuth` | RSA/ECDSA forgery later; private CA roots long-lived | Lower |
| Management (GUI/NITRO over HTTPS, SSH) | NSIP | HNDL of admin sessions and credentials | Medium |
| Key storage: MPX FIPS / HSM / Thales Luna, SDX | FIPS card, HSM | Long-lived keys; vendor-controlled PQ roadmap | Plan |
| AAA (SAML signing, OAuth/OIDC JWT) | `authentication samlAction`, `oauthAction` | Assertion/token forgery later | Low; follows IdP |

## Vendor PQC status

- NetScaler documents **"Support for Hybrid Post-Quantum Cryptography on the front end"** under *SSL offload and acceleration* for **NetScaler ADC 14.1 (current release)** and also publishes the topic in the **13.1** documentation set; the page was last modified 2026-11-23. [NetScaler docs, page metadata]
- Scope per the title: **front end only** (client to NetScaler). Back-end (NetScaler to server) PQ key exchange is not covered by that page. [UNVERIFIED that it is unsupported; no back-end PQC doc found]
- Algorithm: hybrid classical + ML-KEM key exchange in TLS 1.3 (the IETF hybrid group is `X25519MLKEM768`). The exact NetScaler curve identifier and minimum 14.1/13.1 builds: [UNVERIFIED].
- Platform coverage (MPX hardware SSL offload, VPX, CPX, SDX, BLX, MPX FIPS): [UNVERIFIED]; hardware SSL chips may process hybrid ML-KEM differently from software paths.
- NetScaler's blog: hybrid "X25519 + ML-KEM768" entered Private Tech Preview in April 2025 and became generally available in August 2025. [NetScaler blog, fetched 2026-12-05]
- Citrix (a sister business unit of NetScaler under Cloud Software Group, not its parent) published a December 2026 blog on preparing for the shortened PQC timeline. [Citrix blog]
- **PQC certificates (ML-DSA/SLH-DSA)**: no NetScaler support found. [UNVERIFIED]

## Configuration

NetScaler binds key-exchange curves to SSL vServers (or front-end SSL profiles) with `-eccCurveName`; classical names include `P_256`, `P_384`, `P_521`, `X_25519`. The hybrid PQ curve is enabled the same way, using the identifier listed in the vendor page for your build.

```
# Discover what this build supports (look for an ML-KEM / hybrid entry)
show ssl eccCurve            # [UNVERIFIED command availability per build]
show ssl vserver VS_APP      # lists bound ECC curves and protocols

# TLS 1.3 is required for hybrid PQ key exchange
set ssl vserver VS_APP -tls13 ENABLED

# Bind the hybrid curve first, keep classical curves as fallback
# <PQ_CURVE_NAME> = identifier from the vendor "Hybrid Post-Quantum Cryptography" page for your build
unbind ssl vserver VS_APP -eccCurveName ALL
bind ssl vserver VS_APP -eccCurveName <PQ_CURVE_NAME>
bind ssl vserver VS_APP -eccCurveName X_25519
bind ssl vserver VS_APP -eccCurveName P_256
bind ssl vserver VS_APP -eccCurveName P_384
```

- With **default/enhanced SSL profiles enabled**, curves and protocols are set on the SSL profile (`bind ssl profile <profile> -eccCurveName ...`) instead of the vServer. [UNVERIFIED for the PQ curve]
- Use a TLS 1.3 cipher group (e.g. one containing `TLS1.3-AES256-GCM-SHA384`) as in the main skill.

## Verification

```bash
# From a client with OpenSSL 3.5+
openssl s_client -groups X25519MLKEM768 -tls1_3 -connect vip.example.com:443 </dev/null 2>/dev/null | grep -i group
#  -> "Negotiated TLS1.3 group: X25519MLKEM768"
# Classical fallback still works
openssl s_client -groups X25519 -tls1_3 -connect vip.example.com:443 </dev/null 2>/dev/null | grep -i group
```

- On the appliance: `nstrace.sh` / `start nstrace -size 0 -filter "vsvrname == VS_APP"` and inspect the ClientHello/ServerHello key_share in Wireshark (group 0x11EC = X25519MLKEM768).
- Browsers: Chrome/Edge DevTools > Security shows `X25519MLKEM768` when hybrid is negotiated.

## Interim hardening

- Upgrade to the 14.1 build documented for hybrid PQC; 13.0 and earlier have no PQC documentation.
- Enable TLS 1.3 on all public vServers; disable SSLv3/TLS 1.0/1.1; prefer AES-256-GCM.
- Back-end leg: until back-end PQC is documented, keep re-encrypted traffic on trusted segments, or terminate the backend leg on a PQ-capable proxy next to the servers.
- Gateway / ICA: prioritise these vServers, as remote-access sessions carry long-lived sensitive data.
- Restrict NSIP/management exposure; it is not PQ-protected.
- Automate certificate renewal (NetScaler Console / ADM, ACME) for crypto agility.

## Gaps and roadmap

- Back-end (server-side) PQC: not documented. [UNVERIFIED]
- Exact curve name, minimum builds and platform matrix: confirm on the vendor page. [UNVERIFIED]
- No ML-DSA certificate or PQ IPsec roadmap found. [UNVERIFIED]

## Sources

- https://docs.netscaler.com/en-us/citrix-adc/current-release/ssl/hybrid-pqc.html (fetched 2026-12-05; body client-rendered, metadata only)
- https://www.netscaler.com/blog/application-and-api-security/leading-the-quantum-ready-transition-how-netscaler-helps-prevent-a-silent-data-breach-decades-in-the-making/ (fetched 2026-12-05)
- https://docs.netscaler.com/en-us/netscaler-adc-secure-deployment/netscaler-secure-deployment-guide.pdf (fetched 2026-12-05; no PQC content)
- https://docs.netscaler.com/us/en/citrix-adc/13-1/ssl/hybrid-pqc.html (located 2026-12-04 via search)
- https://www.citrix.com/blogs/2026-12/the-post-quantum-timeline-just-got-shorter-here-is-how-citrix-can-help-you-prepare-for-the-change (located 2026-12-04 via search)
- https://www.rfc-editor.org/rfc/rfc10024 (located 2026-12-04 via search) - IETF RFC 10024
