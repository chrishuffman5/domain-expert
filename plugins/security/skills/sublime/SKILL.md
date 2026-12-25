---
name: sublime
description: "Expert agent for Sublime Security. Covers MQL (Message Query Language), YAML detection rules, programmable email security, open-source community detections, and API-based M365/Google Workspace integration. WHEN: \"Sublime Security\", \"Sublime\", \"MQL\", \"Message Query Language\", \"email detection rules\", \"programmable email security\", \"Sublime YAML rules\", \"open source email detection\"."
license: MIT
---

# Sublime Security

This skill covers Sublime Security, the programmable email security platform that uses MQL (Message Query Language) and YAML detection rules to detect email threats. Sublime's open-source detection library and community-driven approach make it uniquely transparent and customizable.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **MQL rule writing** — Create or debug MQL detection rules
   - **YAML rule configuration** — Rule structure, severity, tags, actions
   - **Deployment** — API integration, M365/Google setup, self-hosted vs. cloud
   - **Detection tuning** — False positive reduction, safe sender lists, rule logic
   - **Investigation** — Message analysis, triage workflow, rule hit analysis

2. **MQL syntax** — MQL (Message Query Language) is Sublime's detection-rule language. Use exact field names from the MQL reference (https://docs.sublimesecurity.com/docs/message-query-language) and from rules in `sublime-security/sublime-rules`, not generic YARA-style syntax.

3. **Recommend open-source rules** — start from `github.com/sublime-security/sublime-rules`.

**Current packaging (as of December 2026):** Sublime Cloud is the deployment to recommend. The Docker-based self-hosted deployment (`sublime-security/sublime-platform`) is retired and no longer maintained; do not use its install scripts for new deployments. Sublime is delivered as a service, so there is no customer-facing version number to state; track the release log at https://new.sublimesecurity.com.

## MQL (Message Query Language)

MQL is a boolean expression language evaluated over a structured message object.

### Commonly used fields

```
type.inbound / type.internal / type.outbound
sender.display_name
sender.email.email / .local_part
sender.email.domain.domain / .root_domain / .tld / .valid
recipients.to / .cc / .bcc          # lists; .email.email, .email.domain.domain
subject.subject / .base / .is_reply / .is_forward
body.current_thread.text            # newest reply only
body.html.raw / .inner_text / .display_text
body.plain.raw
body.links                          # .display_text, .href_url.url, .href_url.domain.root_domain, .href_url.path
body.previous_threads
attachments                         # .file_name, .file_extension, .file_type, .content_type, .size
headers.reply_to                    # list; .email.email, .email.domain.root_domain
headers.return_path.email
headers.auth_summary.spf.pass / .dmarc.pass
headers.hops, headers.message_id, headers.in_reply_to, headers.references
```

### Functions and operators

- Collections: `any(list, expr)`, `all(...)`, `filter(...)`, `map(...)`, `distinct(...)`, `length(list)`; `.` refers to the current item.
- Strings: `strings.contains`, `strings.icontains`, `strings.starts_with`, `strings.ends_with`, `strings.like` / `strings.ilike`, `strings.ilevenshtein`, `strings.replace_confusables`. The `i` prefix and `in~` mean case-insensitive.
- Regex: `regex.contains`, `regex.icontains`, `regex.match`, `regex.extract`.
- Null handling: `coalesce(value, false)`.
- Files: `file.explode(.)` (recursive scan of attachments), `file.message_screenshot()`, `beta.ocr(.)`.
- ML: `ml.nlu_classifier(text).intents` (`.name` such as `cred_theft`, `.confidence`), `ml.link_analysis(link).credphish.disposition`, `ml.logo_detect(...).brands`, `ml.attack_score()`.
- Enrichment: `network.whois(domain).days_old`, `profile.by_sender()` / `by_sender_email()` / `by_sender_domain()` with `.prevalence` (`"new"`, `"common"`, ...), `.solicited`, `.any_messages_benign`, `.any_messages_malicious_or_spam`, `.days_since.last_contact`.
- `beta.` functions can change; check the reference before relying on one.

### Lists

Rules reference lists with `$name`, for example `$org_domains`, `$org_slds`, `$org_display_names`, `$org_vips`, `$recipient_emails`, `$sender_emails`, `$free_email_providers`, `$free_file_hosts`, `$url_shorteners`, `$suspicious_tlds`, `$high_trust_sender_root_domains`, `$file_extensions_macros`, `$tranco_1m`.

### Examples

**Executive or employee display name with mismatched reply-to:**
```mql
type.inbound
and sender.display_name in~ $org_display_names
and sender.email.domain.root_domain not in $org_domains
and any(headers.reply_to, .email.email != sender.email.email)
```

**Credential-theft language from an unsolicited sender:**
```mql
type.inbound
and length(body.links) > 0
and any(ml.nlu_classifier(body.current_thread.text).intents,
        .name == "cred_theft" and .confidence == "high")
and not profile.by_sender().solicited
```

**Script or executable attachment:**
```mql
type.inbound
and any(attachments, .file_extension in~ ("exe", "vbs", "js", "wsf", "bat", "cmd", "ps1", "hta"))
```

**Lookalike sender domain:**
```mql
type.inbound
and any($org_domains, strings.ilevenshtein(sender.email.domain.domain, .) == 1)
```

**QR code leading to a URL:**
```mql
type.inbound
and any(attachments,
        any(file.explode(.), .scan.qr.type == "url" and .scan.qr.url.url is not null))
and not profile.by_sender().solicited
```

**Payment-change request from a new sender:**
```mql
type.inbound
and regex.icontains(body.current_thread.text, "(bank|routing|account number|wire transfer)")
and regex.icontains(body.current_thread.text, "(update|change|new)")
and profile.by_sender().prevalence == "new"
```

Test every rule against historical messages before enabling it; these examples are starting points, not tuned detections.

## YAML Rule Structure

```yaml
name: "BEC: Display name impersonation with reply-to mismatch"
description: "External sender uses a colleague's display name and redirects replies."
type: "rule"
severity: "medium"          # informational | low | medium | high | critical
source: |
  type.inbound
  and sender.display_name in~ $org_display_names
  and sender.email.domain.root_domain not in $org_domains
  and any(headers.reply_to, .email.email != sender.email.email)
attack_types:
  - "BEC/Fraud"
tactics_and_techniques:
  - "Impersonation: Employee"
  - "Social engineering"
detection_methods:
  - "Header analysis"
  - "Sender analysis"
references:
  - "<reference URL>"
id: "<uuid>"
```

The public repo also uses `tags`, `false_positives`, and other `type` values: `exclusion` (drop messages such as phishing simulations from analysis), `triage_rule` (automations with `default_actions`, for example `quarantine_message`) and `query` (insights).

## Deployment

- Sublime Cloud connects to Microsoft 365 or Google Workspace through mailbox APIs; no MX change is required for API deployment.
- Grant only the permissions listed on the consent screen and in the current setup guide; review them before approving.
- For options other than Sublime Cloud, confirm with https://docs.sublime.security/docs/installation-options and the vendor.

## Open-Source Detection Rules

`github.com/sublime-security/sublime-rules` holds the Sublime-maintained rules:

```
detection-rules/   discovery-rules/   dlp-rules/   automations/
exclusions/        insights/          yara/
```

The repo does not accept pull requests. Report false positives or misses to Sublime, and keep your own rules in your own repository added to Sublime as a custom rule feed (https://docs.sublime.security/docs/rule-feeds#custom-rule-feeds). Community feeds are listed under the `sublime-rules` GitHub topic.

## Triage and Investigation Workflow

1. Open the flagged or user-reported message and review which rules and insights matched.
2. Check sender profile data, link analysis, attachment scan results and authentication results.
3. Remediate (quarantine or remove) or mark benign; add an exclusion rather than weakening a rule when a known-good source triggers it.
4. Review rules with high false-positive rates and tune them.

## API and Integrations

Use the REST API reference (https://docs.sublime.security/reference/introduction and https://docs.sublime.security/reference/authentication) for endpoint paths, base URL and authentication; do not guess paths. Take webhook and SIEM export options from the current product docs.

## Official Vendor Sources
Cite and fetch only these domains for Sublime Security; anything else needs owner vetting.
- Vendor: Sublime Security
- Domains: `sublime.security`, `docs.sublime.security`, `docs.sublimesecurity.com`, `new.sublimesecurity.com`, `trust.sublime.security`, `legal.sublime.security`, `github.com/sublime-security`
- Key pages: https://trust.sublime.security/controls, https://docs.sublime.security/docs/installation-options

## Post-Quantum Cryptography (PQC)

As of 2026-12-05: no vendor PQC documentation found in vendor-site searches (2026-12-04 and 2026-12-05; Last verified 2026-12-05). Sublime Cloud is API-based, so PQC is decided by the Microsoft Graph / Gmail API endpoints it calls and by Sublime's own service endpoints.

- If you still run the retired self-hosted deployment, plan the move to Sublime Cloud; until then terminate TLS on a PQC-capable proxy (OpenSSL 3.5+) and verify with `openssl s_client -connect <host>:443 -groups X25519MLKEM768`.
- Always protect the OAuth app credentials and API keys Sublime uses; they grant mailbox access regardless of transport crypto.
- MQL DKIM verdicts reflect classical RSA/Ed25519 DKIM; there is no PQ DKIM standard, so no rule change is needed yet.
- See `email-security` for SMTP/S/MIME PQC standards and the `pki` and `overview` skills for algorithm detail.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.
