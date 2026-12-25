---
name: akamai-waf
description: "Expert agent for Akamai App & API Protector (WAAP). Covers adaptive security engine, WAF policies, DDoS protection, bot management, API security, reputation scoring, Kona Site Defender, and Akamai Security Center. WHEN: \"Akamai WAF\", \"App and API Protector\", \"Akamai WAAP\", \"Kona Site Defender\", \"Akamai bot manager\", \"Akamai adaptive security\", \"Akamai reputation\", \"Akamai API Security\", \"Akamai Security Center\"."
license: MIT
---

# Akamai App & API Protector

This skill covers Akamai App & API Protector (successor to Kona Site Defender), Akamai's Web Application and API Protection (WAAP) platform. It covers WAF policies, the Adaptive Security Engine, DDoS protection, Bot Manager, API Security, and Akamai's edge network security capabilities.

**Product state (as of December 2026):** App & API Protector is the current WAAP product; it is SaaS, so there is no version to pick. A Hybrid deployment option runs protections on a self-hosted reverse proxy VM (generally available February 2026), with its own feature set and release notes. Current configuration features include Behavioral DDoS protection profiles, rapid rules, WAF AI rules, malware protection, URL protection policies and penalty box. The Akamai Terraform provider is 12.1.0.

## How to Approach Tasks

1. **Identify the product generation:**
   - **App & API Protector** -- Current product, unified WAAP
   - **Kona Site Defender** -- Predecessor; confirm the customer's contract before assuming features
   - **Web Application Protector** -- Older entry tier; its Terraform hostname resources are deprecated in favor of the `akamai_appsec_aap_*` ones
2. **Identify the concern:**
   - **WAF rules** -- Attack groups, rule tuning, false positive management
   - **Bot management** -- Bot Manager Premier, bot categories, challenges
   - **DDoS** -- Adaptive Security Engine, rate controls, geo blocking
   - **API security** -- API definition enforcement, JWT validation
   - **Adaptive tuning** -- Automated false positive reduction

## Akamai Platform Architecture

App & API Protector runs on Akamai's globally distributed edge — all customer traffic passes through Akamai's edge nodes before reaching origin:

```
Internet → Akamai Edge Network → Origin Server
                 ↓
    ┌────────────────────────────┐
    │   App & API Protector      │
    │   ├── DDoS Protection      │
    │   ├── WAF (KRS Rules)      │
    │   ├── Bot Manager          │
    │   ├── API Security         │
    │   └── Adaptive Security    │
    └────────────────────────────┘
```

**Configuration delivery:** security configurations are versioned and activated to the staging or production network, separately from Property Manager property activations.

---

## WAF Configuration

### Security Policy Structure

```
Security Configuration (top-level)
├── Security Policy 1 (for production)
│   ├── Attack Group rules
│   ├── Custom rules
│   ├── Rate Controls
│   ├── Reputation Controls
│   └── Bot Manager settings
├── Security Policy 2 (for staging)
│   └── ...
└── Match Targets (which hostname/path uses which policy)
```

**Match targets:** Associate security policies with specific hostname/path combinations:
- `www.example.com` → Production policy
- `staging.example.com` → Staging policy (looser rules)
- `api.example.com/v1` → API-specific policy

### Attack Groups (KRS - Kona Rule Set)

Akamai groups rules into attack groups by vulnerability category:

| Attack Group | Category |
|---|---|
| SQL Injection | SQL injection attacks |
| Cross-Site Scripting | XSS attacks |
| Remote File Inclusion | RFI/LFI attacks |
| Local File Inclusion | Path traversal |
| Command Injection | OS command injection |
| Remote Code Execution | RCE attacks |
| Outbound DLP | Sensitive data in responses |
| XML/SOAP | XML-specific attacks |
| Protocol Attacks | HTTP protocol attacks |
| Credential Abuse | Credential stuffing |
| Web Shells | Web shell uploads |
| Shellshock | Shellshock exploitation |

### WAF Modes

Each security policy has one upgrade mode:

| Mode | Meaning |
|---|---|
| `ASE_AUTO` | Adaptive Security Engine; rules updated automatically |
| `ASE_MANUAL` | Adaptive Security Engine; you apply rule updates |
| `AAG` | Automated Attack Groups |
| `KRS` | Kona Rule Sets, managed rule by rule |

Use evaluation mode to test new rule versions before applying them.

### Rule and Group Actions

Per rule or attack group: `alert` (log, allow), `deny`, a custom deny, or `none` (off).

**Deployment approach:**
1. Set attack groups to alert
2. Activate to staging, then production
3. Review attack events
4. Add conditions and exceptions for false positives
5. Move group by group to deny

---

---

## Adaptive Security Engine (ASE)

The Adaptive Security Engine continuously analyzes traffic to reduce false positives automatically.

### How to Use It

The Adaptive Security Engine adapts protections to the application's traffic and produces tuning recommendations to reduce false positives.

- In `ASE_AUTO`, rule updates apply automatically; still review events after updates.
- In `ASE_MANUAL`, review and apply updates yourself; use this where change control is required.
- Review each tuning recommendation against the events behind it before accepting; accepting all at once can open gaps.

### Behavioral DDoS and Rapid Rules

- **Behavioral DDoS Engine:** protection profiles in the security configuration, with an action per security policy.
- **Rapid rules:** rules for emerging threats with a default action per policy, per-rule overrides and, for some, an expiry date.
- **Penalty box:** penalizes clients that triggered a deny for a period.

---

## Reputation Controls

Akamai maintains a real-time IP reputation database built from global traffic analysis across all Akamai customers.

### Reputation Categories

| Context | Targets |
|---|---|
| `WEBATCK` | Web attackers |
| `DOSATCK` | DoS attackers |
| `SCANTL` | Scanning tools |
| `WEBSCRP` | Web scrapers |

A reputation profile has a context and a score threshold; each security policy assigns an action (alert, deny, none) to the profile.

**Tuning:** a higher threshold matches fewer clients and gives fewer false positives. Start in alert. Use IP/Geo firewall and network lists for explicit allow and block decisions.

---

## Bot Management

### Bot Manager Premier

Akamai's enterprise bot management solution:

**Bot categories:**
- **Known bots:** Pre-categorized (search engines, monitoring, security scanners, business services)
- **Unknown bots:** Unclassified automated traffic

**Actions per bot category:**
- Allow
- Slow down (tarpit — artificial delay response)
- Redirect to URL
- Deny
- Challenge (present browser verification)

### Bot Detection Techniques

**Behavioral fingerprinting:**
- Mouse movement patterns
- Typing cadence
- Scroll behavior
- Click patterns

**Device fingerprinting:**
- Browser properties (Canvas, WebGL, fonts, plugins)
- Hardware characteristics
- Network characteristics

**Cognitive challenges:**
- JavaScript challenges (invisible to users, stops simple bots)
- Device fingerprint challenges
- Interactive challenges

### Bot Scoring

Requests are assigned a bot score:
- 0 = Definitely human
- 100 = Definitely bot

Configure actions based on score ranges:
```
Bot score 80-100 → Deny
Bot score 50-79  → Challenge
Bot score 0-49   → Allow (likely human)
```

---

## Rate Controls

### Rate Policies

**Request-rate threshold** per client, applied through rate policies (define thresholds, match criteria and an action per security policy):
```
Path: /api/v1/login
Method: POST
Action: Deny
```

**Slow POST protection:** detects request bodies sent extremely slowly to exhaust connections.

For endpoint-specific protection under load, also evaluate URL protection policies.

---

## API Protection

"Akamai API Security" is also a separate Akamai product; confirm which one the customer owns.

### API Definition Enforcement

Import OpenAPI (Swagger) specifications to enforce API contracts at the edge:

1. Upload OpenAPI spec to Akamai → API Definitions
2. Associate with hostname and base path
3. Configure enforcement actions:
   - **Path enforcement:** Block requests to undefined API paths
   - **Method enforcement:** Block disallowed HTTP methods per endpoint
   - **Parameter enforcement:** Validate required parameters present

### JWT Validation

Confirm availability and option names in the current docs before relying on this outline:
```
API Security → JWT Validation
  → JWKS URL: https://auth.example.com/.well-known/jwks.json
  → Required claims: exp, iss
  → Actions:
      Missing token: Deny
      Invalid signature: Deny
      Expired token: Deny
      Missing claim: Alert
```

### Sensitive Data Detection (Outbound)

Detect and mask sensitive data in responses before delivery to clients:
- Credit card numbers (Luhn algorithm check)
- Social Security Numbers (US format)
- Custom regex patterns (e.g., internal account numbers)

Action: Mask data, alert SecOps team.

---

## Security Center

Akamai Security Center (in Control Center) provides the security operations dashboard:

### Security Events

Real-time and historical view of security events:
- Filter by: attack group, action (alert/deny), hostname, source country
- Event details: full request, matched rule, client IP, user agent
- Event correlation: link related events from same attacker campaign

### Attack Analytics

Automated analysis of attack campaigns:
- Groups related events into "attacks" based on source patterns
- Provides executive-level summaries
- Identifies coordinated attack campaigns vs. individual probes

### Threat Intelligence Integration

Akamai integrates with:
- **Akamai Hunt:** Threat hunting service using Akamai's global traffic visibility
- **Enterprise Threat Protector:** DNS-layer security
- **Guardicore (Akamai acquisition):** Microsegmentation and east-west traffic security

---

## Configuration and Activation

```
Security configuration (versioned)
  ├── Selected hostnames
  ├── Match targets  → security policy
  └── Activation     → STAGING or PRODUCTION
```

Activate to staging first, test, then activate the same version to production. For infrastructure as code use the `akamai_appsec_*` and `akamai_botman_*` Terraform resources (`akamai_appsec_activations` for activation). The property must still deliver the hostname through Akamai.

---

## Common Issues

**High false positive rate after initial deployment:**
- Use Alert mode universally first — do not start with Deny
- Review the ASE tuning recommendations
- Focus on highest-volume false positive attack groups first
- Check Match Targets — ensure security policy applies to correct hostnames/paths

**API returning false positives for JSON bodies:**
- Verify attack group sensitivity — JSON often contains patterns that trigger XSS/SQLi rules
- Use Adaptive Security Engine to learn what your API's normal request patterns look like
- Consider a separate security policy and match target for API endpoints with targeted exceptions

**Reputation blocks affecting partner IPs:**
- Add partner IP ranges to allowlist (network list) with "Allow" action before reputation evaluation
- Use a network list referenced by the security policy's IP/Geo firewall

**Bot Manager blocking legitimate automation:**
- Identify bot category in Security Center events
- For known legitimate bots (monitoring, internal automation): add to allowed list by user agent or IP
- For API clients: configure specific user-agent pattern to bypass bot challenge

## Official Vendor Sources
Cite and fetch only these domains for Akamai; anything else needs owner vetting.
- Vendor: Akamai Technologies
- Domains: `techdocs.akamai.com`, `akamai.com`, `github.com/akamai`
- Key pages: https://techdocs.akamai.com/cloud-security/changelog , https://github.com/akamai/terraform-provider-akamai/blob/master/CHANGELOG.md , https://techdocs.akamai.com/property-mgr/docs/pqc-client-to-edge , https://techdocs.akamai.com/property-mgr/docs/pqc-origin , https://techdocs.akamai.com/cps/docs/view-edit-network-deploy-settings , https://techdocs.akamai.com/property-mgr/docs/akamai-managed-tls-profile

## Post-Quantum Cryptography (PQC)

As of 2026-12, the WAF (App & API Protector, Kona Site Defender) does not decide key exchange: Akamai's edge TLS does, per property. Client-to-edge hybrid `X25519MLKEM768` on TLS 1.3 is GA and on by default (Property Manager behavior "Post Quantum Cryptography (PQC) Client to Edge", PAPI `pqcClientToEdge`, Terraform `pqc_client_to_edge { enabled = true }`). Edge-to-origin is GA since June 2026 but off by default (behavior "Post Quantum Cryptography (PQC) to Origin"); Akamai-to-Akamai mid-tier is PQ by default. ML-DSA certificates are roadmap only. Sources (fetched 2026-12-05): https://techdocs.akamai.com/property-mgr/docs/pqc-client-to-edge , https://techdocs.akamai.com/property-mgr/docs/pqc-origin , https://techdocs.akamai.com/terraform/v11.0/docs/pqc-client-to-edge , https://www.akamai.com/blog/security/2026/aug/future-proofing-internet-akamai-achieves-end-to-end-pqc

- Always enable TLS 1.3 in the certificate's deployment settings; PQC client-to-edge needs it. Property Manager docs say the default covers Enhanced TLS and Standard TLS hostnames, while the Terraform docs say Enhanced TLS only, so test Standard TLS hostnames yourself: `openssl s_client -connect www.example.com:443 -tls1_3 -groups X25519MLKEM768` must print `Negotiated TLS1.3 group: X25519MLKEM768`.
- Always enable PQC to Origin explicitly (Origin Type "Your Origin", SNI TLS Extension on for TLS 1.3) and run origins on a PQ-capable stack (OpenSSL 3.5+, Go 1.24+, rustls). Non-PQ origins fall back to X25519 at the cost of one HelloRetryRequest round trip; existing persistent connections keep their old setting.
- Never enable PQC client-to-edge on only some hostnames that share a certificate; clients can reuse a classical connection and bypass PQC.
- Never assume an Akamai-fronted site is PQ end to end; record the origin leg separately in your crypto inventory. Standards detail lives in the `pki` and `overview` skills.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.
