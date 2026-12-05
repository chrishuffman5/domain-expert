# Cisco Meraki Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running firmware and your Dashboard region.

## Storage encryption

- Meraki is cloud-managed. The cloud stores management data only (user records, configuration, analytics, customer-uploaded assets); user traffic does not flow through or get stored in the Meraki cloud.
- Nightly backups are "fully encrypted using AES-256" and access-restricted; backups go to third-party cloud storage kept in the same region.
- Passwords and other sensitive values are hashed on the servers. The encryption algorithm for primary (live) storage is not named.
- Data residency: you choose the hosting region (Americas, Europe, Asia, China, Canada, India) at account creation; each region runs a paired data-center set.
- No customer-managed key (BYOK/HYOK) option is documented.
- On-device state: the cloud holds every VPN PSK and RADIUS secret it pushes to devices, so Dashboard account security is the at-rest control you own.

## Transport encryption

- Device to cloud (classic): proprietary lightweight tunnel with AES-256 carrying HTTPS and protocol buffers (TCP 7734 / UDP 7351).
- Device to cloud (Nextunnel, newer firmware): mutual TLS 1.2 over TCP 443 with AES-256, CiscoSSL, FIPS 140-2 approved algorithms. A device that cannot reach TCP 443 falls back to the older method. FIPS-certified firmware: MR 28.1-28.7.x and 29.1-29.4.x, MX 16.4+, MS 15.1+, MG 3.1+/4.1+.
- AutoVPN is FIPS compliant only in the US Government region.
- Dashboard UI and API (`api.meraki.com`): "secure TLS encryption for all application traffic"; TLS version not stated.
- Data plane: AutoVPN (cloud-orchestrated IPsec), non-Meraki site-to-site VPN (IKEv1/IKEv2, DH group and cipher chosen in Dashboard), client VPN, MR WPA2/WPA3/802.1X. See `pqc-security.md` for the inventory.

## Post-quantum status

- No Meraki PQC documentation for AutoVPN, non-Meraki VPN, client VPN or the device tunnel; the device-to-cloud pages name no key-exchange group.
- Cisco's Quantum-Safe roadmap lists hybrid TLS for the Meraki Dashboard edge (Secure OS, NGINX, Envoy); timeline [UNVERIFIED].
- PQ arrives only through Cisco firmware and cloud changes. Read `pqc-security.md` for exposure, verification and interim hardening.

## Actions

1. Protect Dashboard accounts with SSO and MFA, and scope and rotate API keys: the cloud holds all VPN and RADIUS secrets.
2. Allow outbound TCP 443 to the documented Meraki ranges so devices move to the mutual-TLS Nextunnel path.
3. On non-Meraki VPN peers use IKEv2, AES-256, the strongest offered DH group and long per-peer PSKs.
4. Terminate flows that need PQ today on a PQ-capable peer (see the `ipsec` skill); never call AutoVPN quantum-safe.
5. Federal deployments: AutoVPN is FIPS compliant only in the US Government region.

## Verification gaps

- Primary-storage encryption algorithm, BYOK, Dashboard TLS versions and device-tunnel key exchange are not stated in the pages read (2026-12-05).

## Sources

- https://documentation.meraki.com/Platform_Management/Dashboard_Administration/Design_and_Configure/Architectures_and_Best_Practices/Cisco_Meraki_Best_Practice_Design/Meraki_Cloud_Architecture (fetched 2026-12-05)
- https://documentation.meraki.com/Platform_Management/Product_Information/Compatibility_and_Firmware/Firmware_Upgrades/Meraki_Device-to-Cloud_Connectivity_-_FIPS (fetched 2026-12-05)
- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (fetched 2026-12-04, see `pqc-security.md`)
