# Chef Infra: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Chef Infra has its own authentication scheme: every chef-client and knife request to Chef Infra Server is **signed with the client's private key** (`client.pem`, an RSA key) and verified against the public key the server stores [UNVERIFIED key type options per release]. The transport is HTTPS: chef-client and knife are Ruby using the OpenSSL in Chef's embedded runtime (`/opt/chef/embedded`), and Chef Infra Server terminates TLS in its bundled nginx front end before Erchef (Erlang). PQC key exchange therefore needs **both** the client's embedded OpenSSL and the server's nginx OpenSSL to support hybrid ML-KEM. No Chef (Progress) PQC statement or roadmap was found as of 2026-12-05.

## Quantum exposure inventory

| Channel | Crypto | Quantum risk | Priority |
|---|---|---|---|
| chef-client / knife -> Chef Infra Server (HTTPS 443): node objects, run lists, cookbooks, data bags | TLS (ECDHE) | Harvest-now-decrypt-later (HNDL) of cookbooks, attributes, data bag contents | **Urgent**: key exchange |
| Request signing (`client.pem`, user keys, validator key) | RSA signatures | Impersonation of nodes/users once a CRQC exists; keys are long-lived | Medium |
| chef-vault items | Item encrypted with a shared key; a per-node copy of that key is encrypted with each authorized node's public key (asymmetric) and stored in a keys data bag item on the server (Chef Vault docs; RSA padding details [UNVERIFIED]) | **HNDL**: anyone who copies the data bag items (backups, captured API traffic) can decrypt later | **Urgent**: stored ciphertext |
| Encrypted data bags (shared secret file) | AES-256-CBC with a shared secret; v1+ random IV per value, v2+ encrypt-then-MAC, v3 can refuse older formats (Chef data bags docs) | Not materially weakened at 256 bits; secret distribution is the risk | Low |
| knife bootstrap / knife ssh, Test Kitchen, InSpec `-t ssh://` | Ruby SSH library (net-ssh) [UNVERIFIED KEX support] | HNDL of bootstrap secrets (validator key, first run) | Urgent |
| Chef Server internal links (Erchef <-> PostgreSQL, OpenSearch, bookshelf) | Local or TLS [UNVERIFIED] | HNDL if split across hosts | Medium |
| Habitat (Builder downloads, supervisor gossip/ring keys, package signing) | TLS; signing keys; symmetric ring key | Forgery later for package signatures | Medium |

## Vendor PQC status (inherited)

- **OpenSSL**: OpenSSL 3.5 adds ML-KEM and offers `X25519MLKEM768` as a default key share; any nginx or Ruby built against OpenSSL 3.5+ gets it without configuration. Source: OpenSSL 3.5 notes.
- **Chef's embedded OpenSSL**: Chef Infra Client 19.4.46 ships OpenSSL 3.5.8 and 19.4.46.1 ships 3.5.10 (client release notes). The version in 18.x and earlier 19.x builds, and behind Chef Infra Server's nginx, is [UNVERIFIED]. FIPS mode (supported again since 19.2.12) uses the FIPS provider and may not include ML-KEM [UNVERIFIED].
- **OS updates do not help the embedded stack**: upgrading the distro OpenSSL (Debian 13, Ubuntu 26.04, RHEL 10.1+) changes system tools, not Chef's bundled runtime (`/opt/chef/embedded` on 18.x, `/hab/pkgs` on 19.x) or the server's embedded nginx.
- **Signatures**: no ML-DSA client keys or request-signing algorithm in Chef [UNVERIFIED].

## Configuration

**1. Front Chef Infra Server with a PQ-capable TLS terminator** if its embedded nginx is older than OpenSSL 3.5: a cloud load balancer with a PQ TLS policy (see the `cloud-platforms` plugin's `aws`, `gcp` and `azure` skills) or an OpenSSL 3.5+ nginx/HAProxy, re-encrypting to the Chef Server on a private network. Chef request signing is header-based, so it survives TLS termination.

**2. Allow TLS 1.3 on the server.** `chef-server.rb` exposes `nginx['ssl_protocols']` and `nginx['ssl_ciphers']`; include `TLSv1.3` and run `chef-server-ctl reconfigure`. Hybrid groups exist only in TLS 1.3. A named-group setting for the embedded nginx [UNVERIFIED].

**3. Upgrade clients** to Chef Infra Client 19.4.46 or later (OpenSSL 3.5); older clients without OpenSSL 3.5 offer classical groups only.

**4. Replace chef-vault for high-value secrets** with runtime retrieval from a secret manager over hybrid TLS (see the `security` plugin's `vault` and `aws-secrets` skills for their PQ TLS status). Rotate secrets that were ever stored in chef-vault, and treat old server backups as exposed.

**5. Bootstrap without the validator key** (validatorless bootstrap via `knife bootstrap` with your user key) so no long-lived shared signing key travels to nodes.

## Verification

```bash
/opt/chef/embedded/bin/openssl version                                   # 18.x client (3.5+ needed; on 19.x check the package under /hab/pkgs)
/opt/chef/embedded/bin/ruby -ropenssl -e 'puts OpenSSL::OPENSSL_LIBRARY_VERSION'
chef-server-ctl version

# What the server (or the front LB) offers, using an OpenSSL 3.5+ client
openssl s_client -connect chef.example.com:443 -servername chef.example.com \
  -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
# Expect: Negotiated TLS1.3 group: X25519MLKEM768 ; failure means no ML-KEM on that endpoint

# Key inventory
openssl rsa -in /etc/chef/client.pem -noout -text | head -1               # node key size
knife vault list 2>/dev/null                                              # chef-vault data bags to migrate
```

## Interim hardening

- Keep cookbooks and attributes free of secrets; anything in the HTTPS stream is HNDL-exposed until both stacks support hybrid KEX.
- Isolate Chef Server on a management network and require TLS 1.3 at the front door.
- Rotate client and user keys on a schedule (`knife client key`, `knife user key` commands) and remove the validator key from nodes after first run.
- Inventory chef-vault items and encrypted data bag secrets; plan their migration first.

## Gaps and roadmap

- Embedded OpenSSL versions in Chef Infra Client 18 / Chef Infra Server [UNVERIFIED]; 19.4.46+ is on 3.5.
- No PQ request-signing keys [UNVERIFIED roadmap].
- net-ssh PQ KEX support for knife/Test Kitchen [UNVERIFIED].

## Sources

- Chef Infra Client release notes: https://docs.chef.io/release_notes/client/ (read 2026-12-25)
- OpenSSL 3.5 release notes: https://openssl-library.org/news/openssl-3.5-notes (located via search 2026-12-04 by an earlier agent, not fetched)
- Chef Infra, About Data Bags (encrypted data bag versions, AES-256-CBC): https://docs.chef.io/client/19/policy/data_bags/ (fetched 2026-12-05)
- Chef Vault: https://docs.chef.io/workstation/25/tools/chef_vault/ (fetched 2026-12-05)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard)
- NIST IR 8547 (transition timeline): https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (fetched 2026-12-04 by an earlier agent)
