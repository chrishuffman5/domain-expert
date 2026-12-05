# Snort 3 Encryption and Post-Quantum Status

> Baseline from vendor sources checked 2026-12-05 (no Snort 3 manual page on encryption was fetched this pass; Snort-specific statements below come from this skill's config knowledge and are marked where unconfirmed). Documentation baseline, not a runtime audit. Snort inspects other systems' crypto; its own crypto surface is small.

## Storage encryption

- Snort writes alerts (`alert_fast`, `alert_json`, unified2), packet logs (`log_pcap`) and perf stats as plain files on the sensor. No built-in log or PCAP encryption option is documented [UNVERIFIED]. These files hold payload bytes, credentials in cleartext protocols and internal topology.
- Rules, `snort.lua`, and the oinkcode (in scripts or PulledPork3 config) are also plain files.
- Protect with host controls: full-disk/volume encryption (LUKS, BitLocker), tight permissions on the log and rule directories, encrypted archives (AES-256) for PCAP retention, and short retention for `log_pcap`.
- Cisco Secure Firewall (FTD) embeds Snort 3; at-rest handling there is FTD/FMC's and belongs to the firewall's documentation.

## Transport encryption

- Snort 3 has no network management API of its own; data leaves the sensor through files picked up by shippers or syslog. Encryption of that leg is the shipper's (TLS syslog, Filebeat/Fluent Bit over TLS 1.2+, eStreamer on FMC).
- Rule downloads: HTTPS from `www.snort.org`; the oinkcode rides in the query string, so it lands in proxy and shell history. Prefer a config file over the command line and rotate it if exposed.
- Inspected traffic: the `ssl` inspector parses handshakes but does not decrypt TLS 1.3. Decryption requires an upstream TLS-terminating device (e.g. Secure Firewall TLS decryption policy).

## Post-quantum status

- Open-source Snort 3: no documented PQC-specific feature; hybrid ML-KEM ClientHellos span two TCP segments and change JA3. Detection rules, codepoints and inline-IPS cautions are in `pqc-security.md`.
- Cisco Secure Firewall roadmap (Cisco blog, 2026-04-13): TLS decryption with PQC algorithms targeted for FTD 10.5; PQC metadata logging (visibility into PQC-negotiated sessions) planned for FTD 11.0; IKEv2 ML-KEM in FTD 10.5 / ASA 9.25 (GA targeted late 2026). The blog does not mention Snort 3 itself.

## Actions

1. Encrypt sensor volumes and restrict alert/PCAP/rule directories; cap `log_pcap` retention.
2. Ship alerts only over TLS 1.2+ (TLS 1.3 preferred) from a PQ-capable shipper; never plain UDP syslog across untrusted segments.
3. Keep the oinkcode out of command lines and logs; fetch rules over HTTPS only.
4. Deploy the PQ offered/selected rules from `pqc-security.md` for inventory, and verify inline mode passes two-segment ClientHellos.
5. On Secure Firewall, plan FTD 10.5 (PQC TLS decryption) and 11.0 (PQC metadata logging) upgrades per Cisco's roadmap.

## Verification gaps

- No Snort 3 manual statement on log encryption, or on native logging of negotiated key-exchange groups, as of 2026-12-05.

## Sources

- https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap (fetched 2026-12-05)
- Standards and wire details: `pqc-security.md` sources.
