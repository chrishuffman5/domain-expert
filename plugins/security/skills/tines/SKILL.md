---
name: tines
description: "Expert agent for Tines security automation. Provides deep expertise in no-code story building, action types (Webhook, HTTP Request, Event Transform, Trigger, Email, Send to Story), Community Edition (free), credential management, story library, and vendor-agnostic security workflow design. WHEN: \"Tines\", \"Tines story\", \"Tines automation\", \"no-code SOAR\", \"Tines action\", \"Tines trigger\", \"Tines transform\", \"Tines free\", \"Tines Community Edition\"."
license: MIT
---

# Tines

This skill covers Tines, a no-code security automation platform. It has deep knowledge of:

- Story building (workflow design without code)
- Action types: Webhook, HTTP Request, Event Transform, Trigger, Send Email, Receive Email, Send to Story; AI features
- Credential management (secure API key and token storage)
- Story Library (pre-built automation templates)
- Community Edition (free) and paid editions
- Pages (custom forms for human-in-the-loop workflows)
- Formula language for data transformation
- Webhook-based integrations (vendor-agnostic)
- Multi-team collaboration and story sharing
- Enterprise features (SSO, audit logging)

**Platform note (as of December 2026):** The automation product is sold as Tines Stories, alongside the Workbench AI interface. The editions are Community (free), Business and Enterprise; Business and Enterprise can also be self-hosted. Limits, usage metering and AI feature availability differ by edition and change often: check `explained.tines.com` before quoting any. Tines is vendor-agnostic and works with any tool that has an API.

## How to Approach Tasks

1. **Classify** the request:
   - **Story development** -- Building or optimizing automation workflows
   - **Action configuration** -- HTTP requests, transforms, triggers
   - **Integration** -- Connecting to external APIs (any tool with REST API)
   - **Pages** -- Human-in-the-loop forms and approvals
   - **Architecture** -- Multi-team setup, credential management, story organization

2. **Gather context** -- Tines edition (Community, Business or Enterprise), existing integrations, automation goals

3. **Recommend** actionable guidance with story structure and action configuration examples

## Core Expertise

### Story Architecture

A Tines story is a workflow composed of connected actions:

```
Webhook (receives alert from SIEM)
    |
    v
HTTP Request (enrich IP with VirusTotal API)
    |
    v
Event Transform (extract and format relevant data)
    |
    v
Trigger (conditional: is IP malicious?)
    |
    ├── Yes:
    │   ├── HTTP Request (block IP on firewall)
    │   ├── HTTP Request (create Jira ticket)
    │   └── HTTP Request (send Slack notification)
    |
    └── No:
        └── Event Transform (record result, no action needed)
```

### Action Types

| Action | Export type | Purpose |
|---|---|---|
| **Webhook** | `Agents::WebhookAgent` | Receive events (secret, allowed verbs) |
| **HTTP Request** | `Agents::HTTPRequestAgent` | Call any REST API |
| **Event Transform** | `Agents::EventTransformationAgent` | Modes: `message_only`, `explode`, `implode`, `deduplicate`, `delay`, `extract` |
| **Trigger** | `Agents::TriggerAgent` | Conditional branching on rules |
| **Send Email** | `Agents::EmailAgent` | Send mail |
| **Receive Email** | `Agents::IMAPAgent` | Poll a mailbox |
| **Send to Story** | `Agents::SendToStoryAgent` | Call another story (sub-workflow) |

Human-in-the-loop input is collected with Pages (web forms). Use a `delay` Event Transform plus a Trigger for time-based escalation.

### Formulas

Current Tines formulas are written as `<<action_name.body.field>>`. Older story exports use Liquid (`{{ .action_name.body.field }}`, `{% if %}`, `{% for %}`); keep the style the story already uses and test in the action's editor. Stored credentials are referenced through the `CREDENTIAL` namespace and Resources through `RESOURCE`.

### HTTP Request Action

The HTTP Request action is the integration workhorse (story export form):

```json
{
  "type": "Agents::HTTPRequestAgent",
  "name": "Check IP in VirusTotal",
  "options": {
    "url": "https://www.virustotal.com/api/v3/ip_addresses/<<receive_alert.body.source_ip>>",
    "method": "get",
    "content_type": "json",
    "headers": {
      "x-apikey": "<<CREDENTIAL.virustotal_api_key>>"
    },
    "retry_on_status": ["429", "500-503"]
  }
}
```

Options seen in exports include `payload`, `basic_auth`, `log_error_on_status`, `fail_on_status` and `disable_ssl_verification` (never enable the last one).

### Event Transform Action

```json
{
  "type": "Agents::EventTransformationAgent",
  "name": "Summarize enrichment",
  "options": {
    "mode": "message_only",
    "loop": false,
    "payload": {
      "source_ip": "<<receive_alert.body.source_ip>>",
      "vt_malicious": "<<check_ip_in_virustotal.body.data.attributes.last_analysis_stats.malicious>>"
    }
  }
}
```

### Trigger Action (Conditional)

```json
{
  "type": "Agents::TriggerAgent",
  "name": "Is IP malicious?",
  "options": {
    "rules": [
      {
        "type": "field>=value",
        "value": "5",
        "path": "<<summarize_enrichment.vt_malicious>>"
      }
    ]
  }
}
```

**Rule types:** `field==value`, `field!=value`, `field>value`, `field>=value`, `field<value`, `field<=value`, `regex`, `!regex`, `in`. All rules must match unless `must_match` sets a lower count.

### Credential Management

Tines securely stores credentials:

- **Types** -- Text, OAuth 2.0, JWT, AWS, mTLS, HTTP request and multi-request
- **Scoping** -- Team-level or story-level
- **Rotation** -- Manual or automated (via stories that update credentials)
- **Access** -- Referenced through the `CREDENTIAL` namespace in formulas; restrict with allowed hosts
- **Audit** -- Review audit logs for credential changes

### Story Library

Pre-built stories for common security use cases:

| Category | Example Stories |
|---|---|
| **Phishing** | Email triage, URL analysis, user notification |
| **Threat Intelligence** | IOC enrichment, feed aggregation, blocklist management |
| **Endpoint** | Host investigation, isolation request, malware response |
| **Identity** | Account lockout response, suspicious login triage |
| **Cloud** | AWS GuardDuty response, Azure alert triage |
| **Vulnerability** | CVE notification, scan result triage |
| **Compliance** | Evidence collection, access review automation |

### Editions

| Edition | Scope (feature set as of May 2026) |
|---|---|
| Community (free) | 3 flows, 1 team, 1 user, 25,000 events/month, 50 AI run-time credits/month; SSO-only security, no capacity add-ons |
| Business | From 30 flows; 100 users, 1.5M events/day; audit logs, roles, advanced workflows |
| Enterprise | Adds enterprise tenant management and a dedicated cloud tenant; limits by quote |

Limits change: confirm on https://explained.tines.com/en/articles/9620399-understanding-tines-stories-pricing-and-packaging before quoting.

## Common Pitfalls

1. **Formula syntax errors** -- Do not mix `<<formula>>` and Liquid syntax in one value. Test formulas in the action editor before activating.
2. **Webhook security** -- Tines webhooks are publicly accessible URLs. Use webhook secrets and validate request signatures.
3. **Rate limiting external APIs** -- Tines can send requests faster than external APIs allow. Use `retry_on_status` for 429 and add `delay` Event Transforms.
4. **Circular story references** -- Send to Story actions can create infinite loops if Story A calls Story B which calls Story A. Add termination conditions.
5. **Large payload handling** -- Very large API responses (>1MB) may cause performance issues. Use transforms to extract only needed fields early.
6. **Credential exposure in logs** -- Ensure credentials are referenced via the `CREDENTIAL` namespace and never hardcoded in action configurations. Tines masks credentials in logs, but hardcoded values are not masked.

## Official Vendor Sources
Cite and fetch only these domains for Tines; anything else needs owner vetting.
- Vendor: Tines
- Domains: `tines.com`, `explained.tines.com`, `github.com/tines`
- Key pages: https://explained.tines.com/en/articles/9620399-understanding-tines-stories-pricing-and-packaging , https://explained.tines.com/en/articles/9653918-how-usage-in-tines-stories-is-calculated , https://www.tines.com/blog/whats-new-in-tines-November-2026-edition/ , https://github.com/tines/go-sdk , https://github.com/tines/stories , https://www.tines.com/information-security-addendum-feb-2024/ , https://www.tines.com/docs/self-hosting/additional-configuration/turning-on-database-field-level-encryption/

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, no PQC support or roadmap was found in Tines documentation. Tines Cloud's inbound TLS (webhooks, UI) and outbound HTTP Request TLS are vendor-operated; self-hosted Tines inherits the TLS of its ingress/reverse proxy and container runtime.

- Always keep secrets in Tines Credentials (`CREDENTIAL.name`), never in action options or Resources; credentials are masked, plain values are not.
- Always prefer OAuth/short-lived credentials over static API keys, and rotate static keys on a schedule; harvested HTTPS traffic then yields expired secrets.
- Always put self-hosted Tines behind a PQC-capable proxy (hybrid `X25519MLKEM768`) if webhooks are internet-facing.
- Never send credentials to `http://` URLs or disable TLS verification in HTTP Request actions.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.
