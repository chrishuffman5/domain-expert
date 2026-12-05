# Azure DNS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the current service.

## Storage encryption

- Azure DNS stores zone data (public and private zones, Private Resolver forwarding rulesets) and, for signed public zones, DNSSEC signing keys. All are Azure-managed; there is no customer key material to store or rotate.
- **DNSSEC keys**: Azure generates and holds the KSK and ZSK. Signing algorithm is ECDSAP256SHA256 (algorithm 13) only. The ZSK rolls automatically; KSK replacement is by Microsoft support request and requires a DS update at the parent.
- Where the signing keys live (HSM or not), how zone data is encrypted at rest, and any customer-managed key option are not stated on the DNSSEC page (see Verification gaps).
- DNSSEC applies to public zones only; private zones are unsigned.

## Transport encryption

- **DNS queries**: plain DNS over UDP/TCP 53 for public name servers, private zones (via 168.63.129.16) and Private Resolver endpoints. The DNSSEC page does not mention DoT or DoH; this skill treats Azure DNS as having no encrypted-DNS endpoint.
- **Integrity, not confidentiality**: DNSSEC signs public-zone answers with NSEC compact denial of existence (RFC 9824), which prevents zone walking. The Azure-provided default resolver does not validate DNSSEC.
- **Management plane**: zone and record changes go over HTTPS to Azure Resource Manager (portal, `az`, PowerShell, Terraform). TLS version and group policy for ARM were not fetched this pass.
- Encrypt resolver traffic that crosses untrusted networks with a VPN, ExpressRoute with MACsec, or your own DoT/DoH resolver tier (see the `azure-vnet`, `vpn` and `ipsec` skills).

## Post-quantum status

- No PQC statement for Azure DNS. DNSSEC is ECDSA P-256 only, with no algorithm choice, so a future PQ algorithm would arrive as an Azure-run algorithm rollover.
- DNSSEC is authentication only: no harvest-now-decrypt-later exposure. The HNDL exposure is the HTTPS management plane, whose PQ key-exchange status is undocumented [UNVERIFIED].
- Azure Front Door, not Azure DNS, is where Azure offers hybrid ML-KEM to clients (see the `azure-appgw` skill).

## Actions

1. Enable DNSSEC on public zones and publish the DS at the registrar; monitor the chain with `dig +dnssec ... DNSKEY` (not `nslookup`).
2. Plan a KSK replacement runbook (support request plus DS change) so a future algorithm or key change is routine.
3. Keep resolver traffic between on-premises and Private Resolver inside VPN/ExpressRoute; never expose Private Resolver inbound endpoints to the internet.
4. Run zone automation from hosts with a current TLS stack (OpenSSL 3.5+ or Windows with SChannel hybrid groups enabled) and RBAC-scoped identities.

## Verification gaps

- At-rest encryption of zone data and the storage of DNSSEC private keys (HSM, CMK): not stated in the DNSSEC page as of 2026-12-05.
- DoT/DoH: not mentioned on the DNSSEC page; no Azure DNS page asserting either way was fetched.
- ARM TLS policy and PQ groups: not fetched this pass.
- Whether a PQC DNSSEC algorithm is standardized: no vendor or approved standards source fetched [UNVERIFIED].

## Sources

- https://learn.microsoft.com/azure/dns/dnssec (fetched 2026-12-05; last updated 2025-01-27)
- https://learn.microsoft.com/en-us/azure/dns/dnssec-how-to (located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/azure/frontdoor/tls-key-exchange-policy (fetched 2026-12-05)
