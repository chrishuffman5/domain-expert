# NetScaler ADC Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running build.

## Storage encryption

- Stored secrets: a key encryption key (KEK) encrypts most stored passwords in the configuration (for example LDAP service-account passwords and locally stored AAA user data). Local system-user passwords are not KEK-encrypted.
- Builds 13.0-76.31 and later create a random system main key by default during upgrade. Rotate with `update kek -level <basic | extended>` (NSIP only); `extended` also rewrites config files such as `ns.conf` and blocks config changes while it runs.
- Never delete the key fragment files: loss causes decryption failures, configuration loss, HA/cluster sync failures or logon failures.
- Private keys: on MPX FIPS appliances keys live in the HSM (`create fipsKey ...`, `add ssl certKey ... -fipsKey ...`); `set ssl fips -initHSM Level-2 ...` erases the FIPS card. SDX: terminate on a FIPS MPX or an external Thales HSM. FIPS 140-3 Level 2 validation is stated for 13.1 hardware appliances (virtual appliances in process).
- Replace the factory 512-bit key pair and default SSH keys with RSA 2048+.

## Transport encryption

- Data plane: TLS on SSL/HTTP, CS and Gateway vServers (front end) and SSL services (back end). Enable only TLS 1.2 and 1.3: `set ssl profile <frontend profile> -ssl3 DISABLED -tls1 DISABLED -tls11 DISABLED -tls12 ENABLED -tls13 ENABLED`. Set TLS 1.3 on the profile, not per vServer; bind `ns_default_ssl_profile_secure_frontend` (SECURE alias = ECDHE-GCM suites).
- Default protocol set of the default profile is not stated. With the enhanced default profile, the internal frontend service profile disables SSLv3, TLS 1.0, 1.1 and 1.3.
- Management: `set ns ip <NSIP> -gui SECUREONLY` (HTTPS only); SSH with your own key pair. Replace default TLS certificates.
- HA, cluster and GSLB MEP: `set rpcnode <ip> -secure on` (or `yes`), and change the RPC node password. L3 cluster node traffic crosses an unencrypted GRE tunnel: add IPsec or `disable ns mode L3`.
- Other: `set ssl parameter -denySSLReneg ALL`, `-sendCloseNotify y`, encrypted persistence cookies, nFactor `set aaa parameter -loginEncryption ENABLED`, SFTP/HTTPS for upgrades.

## Post-quantum status

- Hybrid X25519 + ML-KEM-768 on the front end (client to vServer, TLS 1.3): Private Tech Preview April 2025, generally available August 2025 (NetScaler blog); documented for 14.1 and 13.1.
- Curve identifier: `X25519_MLKEM768` (NetScaler Ansible collection). Back-end PQC, ML-DSA certificates and minimum builds: not stated [UNVERIFIED]. The vendor page body is client-rendered. Read `pqc-security.md` for configuration, verification and interim hardening.

## Actions

1. Bind the secure front-end profile with TLS 1.2/1.3 only, then add the hybrid PQ curve ahead of `X_25519`/`P_256`.
2. Set the GUI to `SECUREONLY` and enable secure RPC on every HA, cluster and GSLB node.
3. Rotate the KEK (`update kek`) on a schedule and back up the key fragment files.
4. Keep high-value keys in the FIPS HSM; replace factory 512-bit and default SSH keys.
5. Keep the back-end leg on trusted segments until back-end PQC is documented.

## Verification gaps

- Default TLS protocols of the default profile, KEK algorithm, back-end PQC and minimum PQC builds are not stated in the documents read (2026-12-05).

## Sources

- https://docs.netscaler.com/en-us/netscaler-adc-secure-deployment/netscaler-secure-deployment-guide.pdf (fetched 2026-12-05)
- https://www.netscaler.com/blog/application-and-api-security/leading-the-quantum-ready-transition-how-netscaler-helps-prevent-a-silent-data-breach-decades-in-the-making/ (fetched 2026-12-05)
- https://docs.netscaler.com/en-us/citrix-adc/current-release/ssl/hybrid-pqc.html (fetched 2026-12-05; body client-rendered, title and metadata only)
- https://docs.netscaler.com/en-us/citrix-adc/current-release/ssl/ssl-profiles/ssl-enabling-the-default-profile.html (located via search 2026-12-05, not fetched)
