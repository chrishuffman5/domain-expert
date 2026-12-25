# PRTG Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Covers PRTG Network Monitor (on-premises); PRTG Hosted Monitor is vendor-operated.

## Storage encryption

- The pages read do not describe how the PRTG core server encrypts its configuration file, stored sensor credentials or historic data at rest. Treat the core server's data directory and configuration backups as sensitive: they hold device credentials (SNMP communities, SNMPv3 keys, WMI/SSH accounts).
- Protect the core server with OS full-disk encryption (BitLocker; see the `os` plugin Windows skills) and restrict access to the data path and backups.
- PRTG Hosted Monitor at-rest encryption and customer-managed key options: not on the pages read.

## Transport encryption

- **Web interface / API**: choose "Secure HTTPS server (port 443, recommended, mandatory for internet access)" or "Unsecure HTTP server (default port 80, not recommended)". Paessler warns that without connection security attackers "could potentially spy on credentials". The default certificate is not trusted by browsers; install your own certificate.
- **PRTG application server to core server**: "uses TLS 1.2 and TLS 1.3", authenticated with an access key.
- **Remote probes to core** (TCP 23560; multi-platform probes use 23563 over QUIC or TCP): TLS details are not on the portions read. Restrict "Allow IP Addresses"; the value `any` (default when a classic remote probe is installed from the device tree) admits any probe that has the access key.
- **Audit log to syslog**: UDP, TCP or TLS; Paessler recommends TLS.
- **Monitoring traffic**: SNMPv3 authPriv (AES) encrypts polling; SNMPv1/v2c and many sensor protocols are cleartext.
- TLS library and cipher/group configuration: not documented on the pages read; the core runs on Windows, but whether it uses SChannel is unconfirmed.

## Post-quantum status

- No Paessler PQC statement found. The TLS library is undocumented, so assume classical key exchange on the web interface, API and probe links. SNMPv3 is symmetric.
- Mitigate with a PQ-capable reverse proxy in front of the web interface and VPN/private WAN for remote probes (see SKILL.md PQC section).

## Actions

1. Switch the web server to HTTPS on 443 with a CA-issued certificate; never expose the HTTP option beyond a LAN.
2. Replace `any` in Allow IP Addresses with the specific remote probe IPs, and rotate access keys.
3. Carry remote probe traffic over VPN or private WAN.
4. Send the audit log to syslog over TLS.
5. Use SNMPv3 authPriv with AES for every device that supports it.
6. Encrypt the core server's disk and its configuration backups.

## Verification gaps

- At-rest encryption of PRTG configuration, credentials and data: not stated on the pages read (2026-12-05).
- Remote probe connection TLS versions and ciphers: not in the portion of the Core & Probes page read.
- Web server TLS version/cipher options: not in the portion of the User Interface page read.
- kb.paessler.com is a question-and-answer knowledge base; not cited.

## Sources

- https://www.paessler.com/manuals/prtg/list_of_default_ports (fetched 2026-12-25)
- https://www.paessler.com/manuals/prtg/system_website_settings (fetched 2026-12-05)
- https://www.paessler.com/manuals/prtg/probes_settings (fetched 2026-12-05)
- https://www.paessler.com/manuals/prtg/remote_probes_and_multiple_probes (located via search 2026-12-05, not fetched)
