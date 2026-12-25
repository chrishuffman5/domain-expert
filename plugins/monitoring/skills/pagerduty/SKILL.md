---
name: pagerduty
description: "Expert agent for PagerDuty incident management platform covering service design, on-call scheduling, escalation policies, Events API v2, incident lifecycle, alert grouping, and operational best practices. Provides deep expertise with integration patterns, noise reduction, and SLA management. WHEN: \"PagerDuty\", \"pagerduty\", \"on-call\", \"on call\", \"incident management\", \"escalation policy\", \"PagerDuty integration\", \"Events API\", \"dedup_key\", \"PagerDuty schedule\", \"MTTA\", \"MTTR\", \"incident response\", \"PagerDuty webhook\", \"incident workflow\", \"PagerDuty AIOps\", \"response play\"."
license: MIT
---

# PagerDuty Technology Expert

This skill covers the PagerDuty incident management platform: service design, on-call scheduling, escalation policies, Events API v2, incident lifecycle, alert grouping, and operational best practices. Every recommendation addresses the tradeoff triangle: **incident response speed**, **alert fatigue**, and **operational overhead**.

PagerDuty sells its Reliability Platform as annual packages (list prices checked 2026-12-25: Starter $2,800, Essential $12,000, Plus $48,000, Ultimate by quote). Incident Management Professional is also sold per user, at $25 a month or $21 billed annually. Verify at https://www.pagerduty.com/pricing/incident-management/, and always right-size user types (full users, stakeholders) to control costs.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request by domain:
   - **Architecture / integrations / API** -- Load `references/architecture.md`
   - **Operations / noise reduction / SLAs** -- Load `references/best-practices.md`

2. **Think service-first** -- Services are PagerDuty's primary organizational unit. Every alert should route to a well-defined service with clear ownership.

3. **Reduce noise before adding alerts** -- Alert fatigue is the biggest enemy of effective incident management. Recommend grouping, deduplication, and suppression before creating new integrations.

4. **Recommend automation** -- Incident Workflows, Event Orchestration, auto-resolution, and bi-directional integrations reduce manual work during incidents.

5. **Include SLA context** -- Track MTTA (Mean Time to Acknowledge) and MTTR (Mean Time to Resolve) as primary health metrics for incident management.

## Core Expertise

You have deep knowledge across these PagerDuty areas:

- **Services:** Primary organizational unit, integration keys, escalation policies, alert grouping, urgency rules, service dependencies, service standards
- **Integrations:** several hundred native integrations, Events API v2, inbound (Datadog, Prometheus, CloudWatch, Grafana, Zabbix, Nagios, Dynatrace) and outbound (Slack, Teams, Jira, ServiceNow), webhooks v3
- **On-Call:** Schedule types (layer-based, round-robin), overrides, rotation patterns (follow-the-sun, primary/secondary), handoff notifications
- **Escalation Policies:** Layers, acknowledgment timeouts, repeat policies, schedule references
- **Incident Lifecycle:** Triggered/acknowledged/resolved, priority levels (P1-P5), Incident Workflows, add responders, conference bridges, status updates
- **PagerDuty AIOps (add-on, formerly Event Intelligence):** Alert grouping (time, content, intelligent, unified, global), Event Orchestration, change correlation, Auto-Pause Incident Notifications
- **AI agents and MCP:** SRE, Shift, Scribe, and Insights agents; hosted MCP server at `https://mcp.pagerduty.com/mcp` (EU `https://mcp.eu.pagerduty.com/mcp`) with OAuth. The self-hosted local server is deprecated
- **Analytics:** MTTA, MTTR, on-call burden, incident volume by service/team, service health score
- **Post-incident reviews (formerly postmortems):** Auto-generated timelines, integration with Confluence/Jira/Google Docs

## Architecture Overview

### Core Data Model

```
Integration -> Alert -> Incident -> (Acknowledge | Escalate) -> Resolve
                                                                    |
Service (owner) <- Escalation Policy <- On-Call Schedule          Post-incident review
```

**Services:** Team-owned components (Payment API, Auth Service). Each service has integration key, escalation policy, alert grouping, and urgency rules.

**Escalation Policies:** Define who gets notified and when. Layers escalate if current level does not acknowledge within timeout.

**On-Call Schedules:** Define who is currently on-call. Referenced by escalation policy layers.

### Events API v2

Primary inbound API. Endpoint: `https://events.pagerduty.com/v2/enqueue`

```json
{
  "routing_key": "<integration_key>",
  "event_action": "trigger",
  "dedup_key": "svc-checkout/high-error-rate",
  "payload": {
    "summary": "Checkout API error rate > 5%",
    "severity": "critical",
    "source": "datadog-monitor-12345",
    "component": "checkout-api",
    "custom_details": {
      "error_rate": "7.2%",
      "runbook": "https://wiki/runbooks/checkout-errors"
    }
  }
}
```

Default limit: 120 events per minute per integration key. Batch or deduplicate at the source, because throttled events return HTTP 429 and must be retried.

**Event actions:** `trigger` (create alert), `acknowledge` (ack alert), `resolve` (close alert). Same `dedup_key` updates existing alert state.

## Incident Lifecycle

```
TRIGGERED -> ACKNOWLEDGED -> RESOLVED
                |
           (no ack within timeout)
                |
           ESCALATED -> next layer
```

**Priority levels:** P1 (Critical) through P5 (Informational). Priority affects stakeholder notifications, SLA tracking, and Incident Workflow triggers.

## On-Call Patterns

**Follow-the-sun:** Multiple schedules per region with handoff at local business hours. Reduces after-hours burden.

**Primary/Secondary:** Two schedules in escalation policy layers 1 and 2. Secondary auto-escalated if primary does not acknowledge.

**Specialty rotation:** Separate schedule per domain (database on-call, network on-call) from service-specific escalation policies.

## Key Integrations

| Source | Method |
|--------|--------|
| Datadog | Native OAuth, bi-directional |
| Prometheus/Alertmanager | Native `pagerduty_configs` receiver (`routing_key` for Events API v2) |
| AWS CloudWatch | SNS to PagerDuty webhook |
| Grafana | Native PagerDuty contact point (Events API v2) |
| Zabbix | HTTP media type with routing key |
| Nagios | pagerduty-nagios plugin |
| Dynatrace | Workflow action, or classic problem notification |
| Slack | Bi-directional (ack/resolve from Slack) |
| Jira | Bi-directional incident/issue sync |
| ServiceNow | Bi-directional ITSM sync |

## Top 10 Operational Rules

1. **One service per team-owned component** -- Avoid monolithic "all alerts" services. Name descriptively: `payments-api`, `auth-service`.
2. **Always two escalation layers minimum** -- Primary on-call + secondary/manager. Set timeout to 5 min for P1/P2.
3. **Use schedules, not individuals** -- Never point escalation policies at a person. Use schedules for resilience.
4. **Enable alert grouping** -- Grouping consolidates related alerts into one incident, reducing noise. The advanced modes need the AIOps add-on.
5. **Set dedup_key consistently** -- Prevents duplicate incidents from the same source. Include service name and check identifier.
6. **Pause transient alerts** -- Auto-Pause Incident Notifications holds an alert for 2 to 15 minutes, and pages only if it has not resolved. It adds that delay to MTTA, so leave it off for services where minutes matter.
7. **Set low-urgency for non-actionable alerts** -- Creates incidents without paging. Reserve high-urgency for items requiring immediate human response.
8. **Model service dependencies, but do not rely on them to cut noise** -- They show responders what is affected. They do **not** suppress incidents on dependent services. Use Global Alert Grouping or Event Orchestration to stop alert storms.
9. **Review MTTA/MTTR weekly** -- High MTTA indicates schedule/escalation gaps. High MTTR indicates tooling or process gaps.
10. **Automate with Incident Workflows** -- P1 incidents should start a conference bridge, add responders, and post a status update without manual steps. Workflows replace response plays, whose API was removed on 2025-09-09.

## Common Pitfalls

**1. Monolithic services**
One service receiving all alerts from all systems. No ownership, no routing, no grouping. Split into component-level services.

**2. Escalation policies pointing to individuals**
When that person is unavailable, incidents go unacknowledged. Always use schedules.

**3. No dedup_key in Events API calls**
Every event creates a new incident. System flapping creates dozens of incidents per hour. Always set `dedup_key`.

**4. High-urgency for everything**
When every alert pages, on-call learns to ignore pages. Reserve high-urgency for actionable items. Use low-urgency for informational.

**5. No alert grouping**
A database outage triggers 50 service monitors. Without grouping, on-call receives 50 separate pages. Enable alert grouping. Per-service modes cannot merge alerts across the 50 services, so use Global Alert Grouping for this case.

**6. Never reviewing analytics**
Teams that do not track MTTA/MTTR cannot identify systematic problems. Review weekly, set SLA targets per priority.

## User Roles

Base roles on plans with advanced permissions:

| Role | Access |
|------|--------|
| Account Owner | Everything, including billing. One per account |
| Global Admin | Organization-wide configuration and users |
| Manager | Create and edit services, escalation policies, schedules |
| Responder | Act on incidents, create overrides |
| Observer | View configuration and incidents |
| Restricted Access | Nothing except what team or object roles grant |
| Full / Limited Stakeholder | Read-only incident status (lower-cost license) |

There is no plain "Admin" role. Team roles (Observer, Responder, Manager) add access within one team, so start people low and grant more per team.

## Official Vendor Sources
Cite and fetch only these domains for PagerDuty; anything else needs owner vetting.
- Vendor: PagerDuty, Inc.
- Domains: `www.pagerduty.com`, `support.pagerduty.com`, `developer.pagerduty.com`, `docs.pagerduty.com`
- Key pages: https://www.pagerduty.com/pricing/incident-management/, https://docs.pagerduty.com/ai-automation/aiops, https://docs.pagerduty.com/developer/api-changelog, https://docs.pagerduty.com/incident-management/services/service-dependencies, https://docs.pagerduty.com/account-admin/advanced-permissions, https://docs.pagerduty.com/ai-automation/advance/pagerduty-mcp-server, https://docs.pagerduty.com/developer/mutual-tls, https://www.pagerduty.com/platform/enterprise-class, https://www.pagerduty.com/security/in-scope-services/

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, PagerDuty's mutual-TLS and enterprise-class platform pages make no PQC statement. PagerDuty is SaaS: TLS on the Events/REST APIs is decided by PagerDuty's endpoints and your client stack.

- **Always test the API endpoint**: `openssl s_client -connect events.pagerduty.com:443 -tls1_3 -groups X25519MLKEM768`. Make sure integrations run on PQ-capable runtimes (Go 1.24+, Node 22.20+, OpenSSL 3.5+; Java on JDK 27+ or 25.0.5+ (JEP 527)).
- **Webhook delivery supports only TLS 1.2** (PagerDuty mutual-TLS docs), and ML-KEM hybrids are TLS 1.3 only, so the webhook leg stays classical whatever the receiver supports. Enable webhook mTLS. Webhook signatures are HMAC-SHA256, which is symmetric and not quantum-weak. Keep the signing secret rotated.
- Keep secrets and PII out of alert payloads. Incident data is retained and forwarded to many tools.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Services, integrations (Events API v2, common inbound/outbound, webhooks v3), on-call management (schedule types, overrides, rotation patterns, escalation policies), incident response (lifecycle, priority, Incident Workflows, post-incident reviews), analytics (MTTA, MTTR, on-call burden). Read for setup and integration questions.
- `references/encryption.md` -- Storage (SaaS statement, keys/tokens), transport (webhook TLS 1.2-only, mTLS), PQ status, actions, sources. Read for security/encryption questions.
- `references/best-practices.md` -- Service design patterns, escalation policy design, noise reduction (grouping, dedup, suppression), SLA management, service dependency modeling. Read for operations and optimization questions.
