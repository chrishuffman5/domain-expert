# NetBox Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- NetBox does not encrypt its data at rest. All state lives in PostgreSQL (15 or later required) and Redis; at-rest encryption is the database volume's or the managed service's job (see the `database:postgresql` and `database:redis` skills).
- `SECRET_KEY` (50+ characters) creates hashes for passwords and cookies. Changing it invalidates sessions but not stored data; every node in a multi-node deployment must share it. The docs state it is not used for encrypted storage of secret data.
- v2 API tokens are stored hashed with `API_TOKEN_PEPPERS` (each pepper 50+ characters, IDs starting at 1; add a new ID to rotate). Without a pepper, v2 tokens are unavailable. "Treat pepper values as extremely sensitive."
- `configuration.py` holds the database password, Redis password, `SECRET_KEY` and peppers in plain text: restrict its file permissions or inject the values from a secrets manager.
- NetBox Cloud (NetBox Labs SaaS) at-rest statement: not reached on 2026-12-05.

## Transport encryption

- Web UI and REST/GraphQL API: NetBox does not terminate TLS; the reverse proxy in front of gunicorn (nginx or Apache) does, so TLS versions and groups are the proxy's (see the `nginx` skill).
- PostgreSQL: `DATABASES` accepts "all PostgreSQL database options supported by the underlying Django framework"; the docs show no TLS example. Set `sslmode` through Django's `OPTIONS` [UNVERIFIED in NetBox docs].
- Redis (`tasks` and `caching`): `SSL: True` enables TLS; `INSECURE_SKIP_TLS_VERIFY: True` disables certificate verification ("not recommended"); `KWARGS` passes client certificates, minimum TLS version or ciphers to redis-py / django-redis. Redis "must be treated as trusted infrastructure, on par with the PostgreSQL database".
- `ALLOWED_HOSTS` restricts the hostnames clients may use (Host-header protection) and also sets `CSRF_TRUSTED_ORIGINS`.
- Clients (pynetbox, Ansible `nb_inventory`, Terraform provider) negotiate TLS with their own Python/OpenSSL or Go stack.

## Post-quantum status

- No NetBox PQC setting or statement. Hybrid `X25519MLKEM768` comes from the reverse proxy's TLS library (nginx/Apache on OpenSSL 3.5+); see the PQC section in `SKILL.md` and the `nginx` skill.

## Actions

1. Terminate HTTPS on a proxy built with OpenSSL 3.5+ and an explicit hybrid-first group list.
2. Enable Redis `SSL` with verification on, and TLS to PostgreSQL, whenever either leaves the host.
3. Define `API_TOKEN_PEPPERS`, move to v2 tokens, and rotate tokens and peppers.
4. Keep `SECRET_KEY`, peppers and database credentials out of version control and identical across nodes.
5. Encrypt the PostgreSQL volume and backups (they hold the whole network inventory).

## Verification gaps

- PostgreSQL TLS options, HTTPS hardening and NetBox Cloud encryption are not stated on the page read (2026-12-05).

## Sources

- https://netboxlabs.com/docs/netbox/configuration/required-parameters/ (fetched 2026-12-05)
- https://netboxlabs.com/docs/netbox/installation/3-netbox/ (located via search 2026-12-05, not fetched)
