# Semgrep Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit. Semgrep CLI scans locally; the AppSec Platform (semgrep.dev) is SaaS.

## Storage encryption

- **Semgrep CLI / Community Edition:** runs locally and stores nothing at the vendor; rule files and output (`--json`, `--sarif`) are on your disk, unencrypted unless your filesystem is.
- **CI scans:** "your source code stays in the environment"; only scan metadata (project name, CI environment, scan metadata) and findings go to Semgrep.
- **AppSec Platform (SaaS):** customer data on AWS (US region); Amazon RDS databases encrypted with AES-256. Findings are retained indefinitely until you ask support to delete them.
- **Features needing code access** (Managed Scans, Multimodal) send code to Semgrep; their privacy docs were not read [UNVERIFIED].
- Customer-managed keys (BYOK): not stated [UNVERIFIED].

## Transport encryption

- "TLS 1.2 or higher is used for all data-in-transit" to and from Semgrep services.
- **CLI network calls:** version check (disable with `--disable-version-check`), registry rule download when `--config` names a registry ruleset (`p/ci`), metrics per the metrics policy, and an HTTP `POST` of results when `--output` is a URL. Use an `https://` URL for `--output`.
- **Webhooks and integrations** (Jira, Slack, Wiz) call endpoints over HTTPS; TLS is set on the receiving side.
- The CLI's TLS stack is its runtime's; not documented in the FAQ.

## Post-quantum status

- No Semgrep PQC statement and no quantum-vulnerable ruleset found as of 2026-12-05; registry crypto rules target weak crypto (MD5, SHA-1, DES), not RSA/ECC.
- Semgrep's PQC role is inventory: custom rules finding RSA/ECDSA/DH call sites (see SKILL.md PQC section).
- Endpoint PQC for semgrep.dev is Semgrep's to ship; the FAQ names TLS 1.2+ only.

## Actions

1. Keep scans in CI or local when code must not leave your environment; disable code-access features for sensitive repos.
2. Set `--metrics=off` and `--disable-version-check` on air-gapped or regulated runners.
3. Never send `--output` to an `http://` URL; findings include file paths and code context.
4. Ask Semgrep to delete retained findings for decommissioned projects.
5. Run the PQC inventory ruleset as INFO-only and feed results to a CBOM.

## Verification gaps

- TLS 1.3, BYOK, encryption of non-RDS stores (object storage, logs) and AI-feature data handling: not stated in the FAQ as of 2026-12-05.

## Sources

- https://docs.semgrep.dev/faq/overview (fetched 2026-12-05; semgrep.dev/docs redirects here)
- https://docs.semgrep.dev/metrics (located via search 2026-12-05, not fetched)
- https://trust.semgrep.dev/ (located via search 2026-12-05, not fetched)
