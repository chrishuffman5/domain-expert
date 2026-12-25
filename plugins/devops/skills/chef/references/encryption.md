# Chef Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Chef Infra Server data is not encrypted by Chef**: node objects, attributes, cookbooks, roles and plain data bags are stored readable (PostgreSQL, bookshelf/S3 cookbook storage, OpenSearch index). Use disk/volume encryption and encrypted backups; keep secrets out of attributes and cookbooks.
- **Encrypted data bag items**: AES-256-CBC (via Ruby's OpenSSL) with a shared secret file. Format history: v0 (YAML/Base64), v1 (Chef 11.0+, JSON, random IV per value), v2 (11.6+, encrypt-then-MAC, option to disable v0/v1), v3 (13.0+, option to disable v0-v2). Generate the secret with `openssl rand -base64 512 | tr -d '\r\n' > encrypted_data_bag_secret`.
- The shared secret file (`/etc/chef/encrypted_data_bag_secret`) sits on every node that needs it: distribution and rotation are the real risk.
- **Chef Vault**: encrypts a data bag item with a shared key, then encrypts a per-node copy of that key with each authorized node's (and admin's) public key, stored in a keys data bag item on the server. `knife vault rotate keys` rotates the shared key. Chef Vault does not support GPG or Amazon KMS keying.
- **Node keys**: `client.pem` and user keys are private keys on disk; the server stores only public keys.

## Transport encryption

- chef-client and knife to Chef Infra Server: HTTPS (443), TLS from the OpenSSL embedded in `/opt/chef/embedded`; each request is additionally signed with the client's private key.
- Chef Infra Server terminates TLS in its bundled nginx; `chef-server.rb` `nginx['ssl_protocols']` / `nginx['ssl_ciphers']` control versions and ciphers (existing skill guidance, not re-fetched 2026-12-05).
- knife bootstrap / knife ssh, Test Kitchen and InSpec over SSH use the Ruby `net-ssh` library; WinRM for Windows nodes.
- Server internal links (Erchef to PostgreSQL, OpenSearch, bookshelf) are local on a standalone install; secure them with TLS if you split tiers.
- Always verify server certificates (`ssl_verify_mode :verify_peer`, `knife ssl check`); never ship self-signed certs without fetching and pinning them.

## Post-quantum status

- No Progress Chef PQC statement found as of 2026-12-05.
- Hybrid `X25519MLKEM768` needs OpenSSL 3.5+ on both ends. Chef Infra Client 19.4.46+ ships 3.5 (19.4.46.1: 3.5.10); the server's nginx is not confirmed. System OpenSSL upgrades do not change the bundled stacks.
- Request signing and chef-vault key wrapping use classical public-key crypto: chef-vault items are a harvest-now-decrypt-later exposure. Encrypted data bags (AES-256) are not a quantum priority.
- Details, configuration and verification commands: `pqc-security.md`.

## Actions

1. Move high-value secrets out of chef-vault to a secret manager fetched at runtime; rotate anything that was stored there.
2. Use encrypted data bag format v3 and disable older formats; rotate the shared secret and restrict its file permissions.
3. Include TLSv1.3 in `nginx['ssl_protocols']`, or front the server with an OpenSSL 3.5+ / cloud PQ TLS terminator.
4. Encrypt Chef Server disks and backups (PostgreSQL, bookshelf, OpenSearch).
5. Use validatorless bootstrap and rotate client and user keys.

## Verification gaps

- MAC algorithm for encrypted data bag v2+, the default write version per client release, and the chef-vault asymmetric algorithm/padding: not named in the docs read (2026-12-05).
- OpenSSL in Chef Infra Client 18 and in Chef Infra Server, and Chef Infra Server at-rest options: not checked.

## Sources

- https://docs.chef.io/release_notes/client/ (read 2026-12-25)
- https://docs.chef.io/client/19/policy/data_bags/ (fetched 2026-12-05)
- https://docs.chef.io/workstation/25/tools/chef_vault/ (fetched 2026-12-05)
- https://docs.chef.io/automate/security_best_practices/ (located via search 2026-12-05, not fetched)
