# Cisco Catalyst 9800 Wireless Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running IOS XE release. PQC detail: `pqc-security.md`.

## Storage encryption

- **Config secrets** (RADIUS shared secrets, PSKs, local passwords): IOS XE type-6 AES obfuscation is enabled with `key config-key password-encrypt <private-key>` plus `password encryption aes`. Cisco's best-practices guide says to configure the same key on a new WLC before importing a backup, or imported secrets break. Default state is not stated in the pages read.
- **FIPS mode** (`fips authorization-key <32 hex>`, reboot): type-6 encrypted passwords are not allowed, and 802.1X fails if the RADIUS shared secret is type-6 encrypted. Plan secret storage before you turn FIPS on.
- **Certificates and keys**: third-party certificate private keys are not copied with the configuration file; re-import them on a replacement WLC. The 9800-CL has no manufacturer certificate and needs a self-signed certificate for CAPWAP: `wireless config vwlc-ssc key-size 2048 signature-algo sha256 password 0 <password>`.
- **SNMPv3** users are not in the config file; recreate with `auth sha` + `priv aes 128`.
- Disk/flash encryption of the controller filesystem is not stated in the pages read.

## Transport encryption

- **CAPWAP control** (UDP 5246): DTLS, 1.2 the latest supported version. **CAPWAP data** (UDP 5247) is cleartext unless you enable `link-encryption` in the AP join profile (GUI: AP Join > CAPWAP > Advanced > Enable Data Encryption; APs reboot). Some APs lose throughput with it on; APs without support get control-plane DTLS only.
- DTLS version and ciphers: `ap dtls-version` and `ap dtls-cipher` (reload required). Match the cipher to the wireless management trustpoint key type (RSA vs EC), or the handshake fails, typically after switching CC/FIPS modes.
- **WebUI/RESTCONF/NETCONF**: HTTPS; disable plain HTTP for WebUI (separable from WebAuth redirect since 17.3). Ciphers: `ip http secure-ciphersuite`, client side `ip http client secure-ciphersuite`; check `show ip http server secure status`. TLS 1.3 appears in 17.18.2 NDcPP signature-algorithm text and client output; server default version is not stated.
- **SSH**: in FIPS mode SHA1 and legacy ciphers are refused.
- **RADIUS**: use RadSec (FIPS requires an RSA key >= 2048 bits) or DTLS RADIUS; classic RADIUS relies on shared secrets. Syslog over TLS: `logging tls-profile`. NTP: `ntp authentication-key ... hmac-sha2-256`.
- **Over the air**: WPA3-Enterprise (EAP-TLS) or WPA3-SAE; the EAP TLS tunnel is negotiated between the RADIUS server and supplicant, not the WLC.

## Post-quantum status

- IOS XE 26.2.1 moves the web server to TLS 1.3, enabling PQC algorithms such as ML-KEM. No PQC feature found in 17.x; the 17.18 FIPS/CC chapter does not mention PQC.
- Cisco's Quantum-Safe roadmap (updated Nov 4, 2026) lists wireless IOS XE IPsec/MACsec/SSH/TLS by December 2026 and over-the-air PQC via "security profiles 16 and 18" in early January 2027; release and commands are [UNVERIFIED].
- WPA3-SAE is not quantum-safe; EAP-TLS PQ depends on ISE/ClearPass and supplicants. Windows SChannel ML-KEM groups are off by default (see the os plugin's `windows-client` skill). Details: `pqc-security.md`.

## Actions

1. Enable `link-encryption` (data DTLS) on any AP join profile whose CAPWAP crosses untrusted transport, or carry it in IPsec.
2. Set `key config-key password-encrypt` + `password encryption aes` (non-FIPS) and keep the key in your vault for restores.
3. Disable HTTP WebUI, restrict `ip http secure-ciphersuite` to AEAD suites, and use RadSec/DTLS RADIUS with Message-Authenticator.
4. Use WPA3-Enterprise EAP-TLS; long random passphrases on SAE SSIDs.
5. Track the IOS XE 26.x wireless release notes for the roadmap PQC items and pilot them in a lab.

## Verification gaps

- Not stated in pages read: default state of type-6 encryption, HTTPS server TLS version default, flash encryption, data DTLS default per AP model, any PQ group configuration.

## Sources

- https://www.cisco.com/c/en/us/td/docs/wireless/controller/9800/26-2/release-notes/rn-26-2-x-9800.html
- https://www.cisco.com/c/en/us/td/docs/wireless/controller/9800/17-18/config-guide/b_wl_17_18_cg/m-fips.html (fetched 2026-12-05)
- https://www.cisco.com/c/en/us/products/collateral/wireless/catalyst-9800-series-wireless-controllers/guide-c07-743627.html (fetched 2026-12-05)
- https://www.cisco.com/c/en/us/td/docs/wireless/controller/9800/17-14/config-guide/b_wl_17_14_cg/m_data_dtls.pdf (fetched 2026-12-05)
- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (fetched 2026-12-04, via `pqc-security.md`)
