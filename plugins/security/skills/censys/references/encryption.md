# Censys Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your Censys plan and tenant.

## Storage encryption

- Censys is SaaS. Data held for you: Platform/ASM workspaces (seeds, assets, risk findings, saved queries), API keys, and exports. The scan dataset itself is public internet data.
- Trust Center statement: "datastores housing sensitive customer data are encrypted at rest", and privileged access to encryption keys is restricted. Algorithm, key hierarchy and KMS are not published.
- No customer-managed key (BYOK/HYOK) option is documented.
- Your side: anything you export (CSV/JSON, BigQuery/S3 data deliveries) inherits the destination's encryption. Treat ASM exports as an attack-surface map and store them encrypted.

## Transport encryption

- The Platform API (`https://api.platform.censys.io`) and ASM API (`https://app.censys.io/api`) are HTTPS endpoints. Trust Center: "secure data transmission protocols" over public networks; production remote access only over "an approved encrypted connection".
- TLS versions, cipher suites and key-exchange groups for Censys endpoints are not published. Test them yourself (see Actions).
- Client side: the `censys-platform` Python SDK uses the host Python TLS library; `cencli` is a Go binary with Go TLS. Hybrid ML-KEM needs client support (for Python, OpenSSL 3.5+) and support on the Censys endpoint.

## Post-quantum status

- Censys detects PQ key exchange on scanned hosts: a TLS service is labelled `PQC` when it supports X25519MLKEM768, SecP256r1MLKEM768, SecP384r1MLKEM1024 or MLKEM1024. Query: `host.services.labels.value = "PQC"` (Censys Platform; Censys blog, 2026-12-03).
- Censys measured 20.1% of 133.9M TLS services offering at least one PQ group (2026-12-03 study).
- Certificate data covers public key and signature algorithms, so it inventories the RSA/ECDSA side of migration. Public WebPKI ML-DSA certificates are not allowed yet (see the `pki` skill).
- No statement found on PQ key exchange for Censys's own web/API endpoints.

## Actions

1. Run `host.services.labels.value = "PQC"` scoped to your ASM seeds/netblocks, and list your TLS services that lack the label; those are your classical-only internet-facing endpoints.
2. Inventory certificate key algorithms and sizes for your assets from Censys certificate data, and feed them into the CBOM/PKI plan.
3. Confirm the label against your own hosts: `openssl s_client -connect host:443 -groups X25519MLKEM768 -brief` (OpenSSL 3.5+).
4. Store ASM exports and API keys in an encrypted secret store; rotate API keys on staff change.
5. Probe the Censys API endpoint from your automation hosts to see which TLS version and group they negotiate.

## Verification gaps

- At-rest algorithm, KMS and BYOK: not stated on trust.censys.com/controls as of 2026-12-05.
- Endpoint TLS versions and PQ support: not stated in Censys documentation as of 2026-12-05.
- The `PQC` label is documented in a Censys blog post; it was not confirmed on the docs.censys.com data-definition pages (Platform Host Dataset located via search 2026-12-05, not fetched).

## Sources

- https://trust.censys.com/controls (fetched 2026-12-05)
- https://censys.com/blog/how-ready-is-the-internet-for-the-post-quantum-transition/ (fetched 2026-12-05)
- https://docs.censys.com/docs/platform-host-dataset (located via search 2026-12-05, not fetched)
- https://docs.censys.com/docs/platform-certificate-dataset (located via search 2026-12-05, not fetched)
