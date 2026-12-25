# F5 Advanced WAF / F5 WAF for NGINX Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04/05. Documentation baseline, not a runtime audit: verify against the running TMOS / NGINX build. Advanced WAF runs on BIG-IP and inherits its TLS and key storage; deep detail is in the `f5-bigip` and `nginx` skills (networking plugin).

## Storage encryption

- **BIG-IP Secure Vault**: a per-device **unit key** (AES-256) encrypts the **master key** (AES-128), which is stored in the BIG-IP file system and shared by every member of a DSC device group. `mcpd` uses the master key to encrypt passwords and passphrases in configuration objects when loading configuration.
- SSL private keys for virtual servers live on the device (or in FIPS/netHSM/cloud HSM options; see `f5-bigip`). Which objects beyond passwords/passphrases the master key protects (private keys, UCS archives) is not stated on the page read.
- **WAF data**: security policies, attack-signature sets and request logs are configuration and local log data on the BIG-IP; no separate at-rest encryption for ASM request logs is documented in the pages read. Mask sensitive parameters in policies (Data Guard / sensitive parameters) so logs never hold the secrets.
- **F5 WAF for NGINX** (formerly NGINX App Protect): policy bundles and logs are plain files on the host; rely on host volume encryption and file permissions.

## Transport encryption

- **Client leg (virtual server)**: Client SSL profile, BIG-IP's own TMM TLS stack. TLS 1.3 must be enabled on the profile (remove `no-tlsv1.3`) for PQC groups. Cipher control through cipher rules and groups.
- **Server leg (pool)**: Server SSL profile; without one, WAF-inspected traffic goes to the pool in clear text.
- **Management plane** (TMUI/iControl REST, SSH), HA config sync and remote logging: separate channels; restrict to a management VLAN (see `f5-bigip`).
- **F5 WAF for NGINX**: TLS from the OpenSSL nginx is linked against (`ssl_protocols`, `ssl_ecdh_curve`, `proxy_ssl_*`); see the `nginx` skill.

## Post-quantum status

- BIG-IP: hybrid `X25519MLKEM768` on Client SSL from TMOS 17.5.1 (TLS 1.3 only); 21.1 adds `SecP256r1ML-KEM-768` / `SecP384r1ML-KEM-1024` on client and server side plus SSL Forward Proxy. No ML-DSA certificates.
- F5 WAF for NGINX: hybrid ML-KEM only when nginx is built against OpenSSL 3.5+.
- The WAF policy itself has no crypto setting. Full detail: `f5-bigip` `references/pqc-security.md` and `nginx` `references/pqc-security.md`.

## Actions

1. Put a Server SSL profile on every WAF virtual server whose pool crosses an untrusted network; WAF inspection must not mean clear-text backends.
2. Upgrade to 17.5.1+ (client PQ) or 21.1+ (both legs) and attach a cipher group with `dh-groups X25519MLKEM768:DEFAULT` to the Client SSL profile.
3. Mask passwords, card numbers and tokens as sensitive parameters so request logs and remote log streams do not carry them.
4. Keep the master key identical across the device group (the docs say all members share it) and include it in your backup/restore runbook.
5. F5 WAF for NGINX: confirm `nginx -V` shows OpenSSL 3.5+ before setting `ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1;`.

## Verification gaps

- At-rest encryption of ASM request logs, and whether the master key protects SSL private keys and UCS contents, not stated on the pages read (2026-12-05).
- Default TLS versions of the stock `clientssl` profile per TMOS release were not re-read.

## Sources

- https://techdocs.f5.com/en-us/bigip-15-1-0/big-ip-secure-vault-administration/what-is-secure-vault/about-unit-master-keys.html (fetched 2026-12-05)
- https://techdocs.f5.com/en-us/bigip-17-5-1/big-ip-system-ssl-administration/integrating-pqc-on-the-client-side.html (fetched 2026-12-04)
- https://www.f5.com/company/blog/f5-big-ip-v21-1-is-now-generally-available-bringing-pqc-and-ai-security-enhancements (fetched 2026-12-04)
