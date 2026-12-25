# Sublime Security Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Sublime Cloud (managed; regions US, UK, EU, Canada, Australia): "datastores housing sensitive customer data are encrypted at rest" (Trust Center controls). Algorithm, key hierarchy and customer-managed keys are not stated; privileged access to encryption keys is limited to authorized users.
- Sublime holds message content and metadata pulled from Microsoft 365/Google Workspace plus OAuth tokens granting mailbox access; treat its datastore as a mail archive.
- Self-hosted (Docker deployment now retired): at-rest encryption is whatever you configure on the hosting volumes, database and object storage; the self-hosted docs were not read in this pass [UNVERIFIED].

## Transport encryption

- Cloud: "secure data transmission protocols" encrypt confidential data over public networks (Trust Center); TLS versions are not stated. Remote admin access to production uses an approved encrypted connection with MFA.
- Mailbox APIs: Sublime calls Microsoft Graph / Gmail API over HTTPS; those endpoints' TLS (and PQ posture) is Microsoft's/Google's.
- Outbound: webhooks and private rule-feed fetches go over HTTPS to URLs you configure; use HTTPS endpoints only and authenticate feeds (see Private rule feed authentication).
- Self-hosted: TLS is terminated by the ingress/load balancer you deploy (custom domains supported); not documented here in detail [UNVERIFIED].

## Post-quantum status

- No Sublime PQC statement found (Trust Center and docs searched 2026-12-05).
- PQ for cloud mailbox traffic is decided by Microsoft/Google APIs; for self-hosted, by your ingress. See SKILL.md PQC section and `email-security`.

## Actions

1. Scope the Sublime OAuth app to the minimum mailbox permissions and monitor its token use; this is the main secret.
2. Self-hosted: encrypt database/object-storage volumes with KMS keys and terminate TLS 1.3 on a PQ-capable proxy.
3. Point webhooks and rule feeds only at HTTPS endpoints with verified certificates.
4. Ask Sublime for at-rest algorithm, key management and BYOK details for cloud tenants.

## Verification gaps

- Cloud at-rest algorithm, TLS versions, customer-managed keys, and self-hosted encryption guidance: not stated in pages read as of 2026-12-05.

## Sources

- Sublime Security Trust Center, controls: https://trust.sublime.security/controls (fetched 2026-12-05)
- Sublime Docs, Docker Install / Sublime Cloud: https://docs.sublime.security/docs/quickstart-docker (fetched 2026-12-05)
- Sublime Docs, Installation Options: https://docs.sublime.security/docs/installation-options (located via search 2026-12-05, not fetched)
- Sublime Docs, Custom Domains: https://docs.sublime.security/docs/custom-domains (located via search 2026-12-05, not fetched)
- Sublime Docs, Private rule feed authentication: https://docs.sublime.security/docs/private-feed-authentication (located via search 2026-12-05, not fetched)
- Sublime Security Customer Data Processing Addendum: https://legal.sublime.security/sublime-legal-terms/sublime-security-customer-data-processing-addendum-abb4f4f0 (located via search 2026-12-05, not fetched)
