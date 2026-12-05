# Infoblox Encryption and Post-Quantum Status

> Baseline from Infoblox documentation located and partly fetched 2026-12-05. The docs.infoblox.com portal renders client-side, so most NIOS pages could not be read: treat items marked "not confirmed" as open. Documentation baseline, not a runtime audit: verify on the running NIOS release.

## Storage encryption

- **NIOS appliances:** hold the Grid database (DNS zones, DHCP leases, IPAM, admin accounts, TSIG keys), DNSSEC keys, certificates and backups. Appliance at-rest encryption of the database and backups is not confirmed from docs read [UNVERIFIED]; encrypt and access-control exported backups yourself.
- **HSM:** WAPI exposes HSM group objects for SafeNet, Thales, Thales Luna and Entrust nShield (`hsm:safenetgroup`, `hsm:thalesgroup`, `hsm:thaleslunagroup`, `hsm:entrustnshieldgroup`), so keys can live in an external HSM (which keys NIOS places there not read on this pass).
- **BloxOne / Universal DDI (SaaS at csp.infoblox.com):** at-rest statement and BYOK options not confirmed in this pass [UNVERIFIED].

## Transport encryption

- **GUI, WAPI, PAPI:** HTTPS; WAPI uses the same server certificate as the GUI and PAPI. Replace the default self-signed certificate with a CA-issued one so clients never need `curl -k`.
- **TLS protocol and cipher control:** NIOS documents an "SSL and TLS Protocols" setting and CLI commands `set ssl_tls_protocols` (NIOS 9.1.x) and `show ssl_tls_ciphers`. Supported/default versions (TLS 1.3 in particular) not read from the pages [UNVERIFIED].
- **Grid:** members replicate from the Grid Master over an encrypted proprietary protocol (Grid VPN); algorithms not stated on pages read.
- **DNS:** DNSSEC (authentication only), TSIG HMAC for transfers (symmetric); DoT/DoH where licensed.
- **Cloud:** NIOS and on-prem hosts connect to csp.infoblox.com over HTTPS.

## Post-quantum status

- No Infoblox PQC statement or roadmap found for NIOS, BloxOne or Universal DDI [UNVERIFIED: portal pages unreadable].
- PQ key exchange on GUI/WAPI depends on the appliance TLS stack; front it with a PQ-capable proxy or VPN until Infoblox documents support.
- DNSSEC has no standardized PQ algorithm; keep ECDSA P-256 or RSA.

## Actions

1. Restrict GUI/WAPI to TLS 1.2+ (TLS 1.3 where offered) with `set ssl_tls_protocols`, and check ciphers with `show ssl_tls_ciphers`.
2. Install a CA-issued GUI/WAPI certificate and remove `curl -k` from automation.
3. Where compliance requires HSM-held keys, configure a supported HSM group and confirm which keys NIOS stores there.
4. Encrypt and restrict exported Grid backups.
5. Ask Infoblox for its PQC/CNSA 2.0 roadmap and BloxOne key-management options at renewal.

## Verification gaps

- TLS versions and defaults, Grid VPN algorithms, appliance at-rest encryption and BloxOne BYOK: pages located but not readable on 2026-12-05.

## Sources

- https://docs.infoblox.com/download/attachments/15433773/Infoblox%20NIOS%20WAPI%209.x%20Reference%20Guide.pdf (fetched 2026-12-05)
- https://docs.infoblox.com/space/nios90/280266998/SSL+and+TLS+Protocols (fetched 2026-12-05; body not rendered)
- https://docs.infoblox.com/space/nios91x/2397471417/set+ssl_tls_protocols (fetched 2026-12-05; body not rendered)
- https://devdocs.infoblox.com/display/nios84/show+ssl_tls_ciphers (located via search 2026-12-05, not fetched)
- https://docs.infoblox.com/space/nios90/1327530037/Source+and+Destination+Ports+for+Services (located via search 2026-12-05, not fetched)
