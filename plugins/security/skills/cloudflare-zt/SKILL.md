---
name: cloudflare-zt
description: "Expert agent for Cloudflare Zero Trust (Cloudflare One). Covers Access (ZTNA), Gateway (SWG/DNS), Browser Isolation, CASB, DLP, Email Security (formerly Area 1), Cloudflare WAN (formerly Magic WAN), the Cloudflare One Client (formerly WARP), and Cloudflare's anycast network. WHEN: \"Cloudflare Zero Trust\", \"Cloudflare Access\", \"Cloudflare Gateway\", \"Cloudflare ZTNA\", \"Cloudflare CASB\", \"Cloudflare Browser Isolation\", \"Cloudflare Workers\", \"Cloudflare Email Security\", \"Area 1\"."
license: MIT
---

# Cloudflare Zero Trust

This skill covers Cloudflare One, Cloudflare's SASE platform (Zero Trust): Access (ZTNA), Gateway (SWG + DNS + network filtering), Browser Isolation, CASB, DLP, Email Security and Cloudflare WAN.

**Product state (as of December 2026):**
- SaaS; no server version to pick. Cloudflare One Client (formerly WARP) stable desktop releases are 2026.9.x (Windows 2026.9.4083.0, macOS/Linux 2026.9.3927.0); long-term support releases also exist. `cloudflared` is 2026.12.2.
- Renames (February 2026): Magic WAN is now Cloudflare WAN, Magic WAN Connector is Cloudflare One Appliance, Magic Firewall is Cloudflare Network Firewall, Magic Network Monitoring is Network Flow.
- Zero Trust and the main Cloudflare dashboard share one navigation (October 2026).
- Terraform provider v5 (5.30.0) uses `cloudflare_zero_trust_*` resource names.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Access (ZTNA)** — Application access policies, Cloudflare Tunnel, Access Applications, identity providers
   - **Gateway (SWG/DNS/Firewall)** — Web filtering, DNS-layer security, network firewall policies
   - **Browser Isolation** — RBI configuration, clientless access, isolation policies
   - **CASB** — API-based SaaS scanning, DLP, posture checks
   - **Email Security** — Cloud email security, phishing prevention
   - **Cloudflare WAN** — Network on-ramp (IPsec, GRE, interconnect, Cloudflare One Appliance)
   - **Cloudflare One Client** — Device agent, tunnel configuration, posture integration

2. **Identify the tier** — Plans are Zero Trust Free, Pay-as-you-go and Enterprise. Feature availability varies significantly.

3. **Apply Cloudflare networking context** — Cloudflare's anycast network and Workers platform are unique strengths. Consider how Workers can extend security logic.

4. **Recommend** — Provide guidance with Zero Trust dashboard navigation paths and Cloudflare API references.

## Cloudflare Zero Trust Architecture

### Network Foundation

**Anycast network:** Cloudflare operates in hundreds of cities. Unlike hub-and-spoke PoP models, Cloudflare's anycast routing means every city advertises the same IP addresses. User traffic routes to the physically closest Cloudflare data center automatically via BGP.

**Benefit for Zero Trust:** Any user anywhere in the world connects to their nearest Cloudflare data center with minimal latency. ZTNA, SWG, and all security functions run at every PoP.

**Cloudflare's network stack:**
```
Cloudflare Zero Trust (SSE)
├── Cloudflare Access (ZTNA)
├── Cloudflare Gateway (SWG + DNS + Network Firewall)
├── Remote Browser Isolation (RBI)
├── CASB (API-based)
├── DLP
└── Email Security

Cloudflare Network Services (WAN)
├── Cloudflare WAN (IPsec / GRE on-ramps)
├── Cloudflare Network Firewall
├── Magic Transit (DDoS protection + routing)
└── Cloudflare Tunnel (cloudflared, secure outbound connector)
```

## Cloudflare Access (ZTNA)

### Application Types

Cloudflare Access supports multiple application types, all enforcing identity-based access:

**Self-hosted applications:**
Applications running in a private data center or cloud — accessed via Cloudflare Tunnel.
```
Internal App → cloudflared connector → Cloudflare network → Identity check → User
```

**SaaS applications:**
SAML or OIDC integration where Cloudflare acts as an identity proxy in front of SaaS apps.
```
User → Cloudflare Access → IdP auth → SAML assertion to SaaS app
```

**SSH / RDP / arbitrary TCP:**
Browser-rendered (SSH, VNC, RDP) or Cloudflare One Client access; Access for Infrastructure covers SSH targets with command logging.

### Cloudflare Tunnel (cloudflared)

`cloudflared` is the open-source connector daemon that creates an outbound-only tunnel from your infrastructure to Cloudflare.

**Installation:**
```bash
# Install on Linux (Debian/Ubuntu)
curl -L --output cloudflared.deb https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb
sudo dpkg -i cloudflared.deb

# Authenticate with your Cloudflare account
cloudflared tunnel login

# Create a named tunnel
cloudflared tunnel create my-app-tunnel

# Configure the tunnel (config.yml)
cat > ~/.cloudflared/config.yml << EOF
tunnel: <tunnel-id>
credentials-file: /home/user/.cloudflared/<tunnel-id>.json

ingress:
  - hostname: app.example.com
    service: http://localhost:8080
  - hostname: ssh.example.com
    service: ssh://localhost:22
  - service: http_status:404
EOF

# Run the tunnel
cloudflared tunnel run my-app-tunnel

# Or install as a system service
sudo cloudflared service install
```

**Multiple services in one tunnel:**
The ingress rules in config.yml let one `cloudflared` instance expose multiple services, each on different hostnames.

**Tunnel HA:** Run 2+ `cloudflared` instances in the same tunnel — Cloudflare load-balances across all healthy replicas automatically.

### Access Policies

Policies define who can access which applications.

**Policy structure:**
```
Application: Internal HR System
Access Policy:
  Rule: Allow HR Team
  Decision: Allow
  Include: User Group = "HR" (from IdP group membership)
  Require: Device posture check passes
  Require: Rule group "Approved countries" (list countries in the group; Require entries are ANDed)
  
  Rule: Block Everyone Else
  Decision: Block
  Include: Everyone
```

**Policy actions:**
- **Allow:** Permit access if all conditions met
- **Block:** Deny with block page
- **Bypass:** Skip authentication (for specific IP ranges, health check paths)
- **Service Auth:** Allow machine-to-machine service tokens

**Supported identity providers:** Microsoft Entra ID, Okta, Google and Google Workspace, GitHub, LinkedIn, OneLogin, PingOne, PingFederate, generic SAML 2.0 and OIDC, One-time PIN (email OTP for users without a corporate IdP), and others.

### Browser-Rendered SSH, VNC and RDP

Access renders SSH, VNC and RDP sessions in the browser with no client software.

**Configuration:** publish the server through Cloudflare Tunnel as a self-hosted public application, then under **Zero Trust > Access controls > Applications** turn on **Allow access through browser-based RDP, SSH, or VNC sessions**.

**Limits:** public hostnames only (no private IPs or hostnames); the SSH username must match the user's email prefix; the session is not ended when the Access session expires.

**Audit logging:** for SSH command logs use Access for Infrastructure and export with Logpush.

### Device Posture Integration

**Client-based posture checks** (Cloudflare One Client): OS version, disk encryption, firewall, antivirus, domain joined, file check, application (process) check, client certificate, device serial number lists, Carbon Black, SentinelOne, Tanium, and Require Gateway / Require WARP.

**Service-to-service integrations:** CrowdStrike, Microsoft (Intune), SentinelOne, Tanium, Uptycs, Kolide, Workspace ONE, and a custom service provider API.

## Cloudflare Gateway (SWG + DNS + Network Firewall)

### DNS Filtering

DNS filtering is the lightest-weight layer — blocks malicious domains at DNS resolution.

**DNS filtering policy:**
1. User's device uses the organization's Gateway resolver (Cloudflare One Client or a DNS location endpoint)
2. DNS query arrives at Cloudflare
3. Domain checked against categories and custom block/allow lists
4. Safe: Return DNS answer
5. Blocked: return `0.0.0.0` / `::`, or the block page if enabled

**Configuration:**
- Block categories: Malware, Phishing, Botnet C2, Adult, etc.
- Custom block list: Add specific domains to block
- Allow list: Override category blocks for specific trusted domains
- DNS over HTTPS (DoH): Configure endpoint for specific application enforcement
- DNS over TLS (DoT): Port 853 for strict DoT

**Client DNS routing:**
The Cloudflare One Client sends DNS queries to Gateway in its default mode. This ensures DNS filtering applies even when the user is on untrusted networks.

### HTTP Filtering (SWG)

Full HTTP inspection including SSL decryption.

**Policy types:**
- **URL category blocking:** Block by Cloudflare URL category (similar to other vendors)
- **Application control:** Control specific SaaS applications and activities
- **File type filtering:** Block specific file type downloads
- **Antivirus:** Scan downloads for malware
- **DLP:** Inspect uploads for sensitive data

**TLS decryption setup:**
1. Generate a Cloudflare certificate or upload your own root CA
2. Deploy it to managed devices (MDM, or the client's certificate installation)
3. Turn on TLS decryption in Gateway

**Bypass rules for TLS decryption:**
Create Do Not Inspect policies for financial, medical, and certificate-pinning destinations.

### Network Firewall Policies

Network policies control TCP/UDP traffic from connected devices and networks.

**Rule structure:**
```
Action: Block
Traffic: Protocol = TCP
Destination: IP = 192.0.2.0/24
Description: Block access to legacy server (decommissioned)

Action: Allow
Traffic: Protocol = TCP, Port = 22
Source: User Group = "SysAdmin"
Destination: IP = 10.0.0.0/8
Description: Allow SSH from sysadmins to internal servers
```

**Use case:** Replace VPN split tunneling rules with Cloudflare Gateway network policies for granular control over which users can access which IP ranges and ports.

## Browser Isolation (RBI)

### How Cloudflare RBI Works

**Network Vector Rendering (NVR):**
Cloudflare runs the browser remotely and sends lightweight draw instructions to the user's browser rather than a video stream of the page. No page code runs on the user's device. Browser Isolation is an add-on. Check the documented known limitations before isolating complex web apps.

**Isolation policies:**
```
Policy: Isolate High-Risk URLs
URL Category: Newly Registered Domains
URL Category: Questionable
Action: Isolate

Policy: Isolate Personal Email
URL: mail.google.com (personal Gmail, not Google Workspace)
Action: Isolate

Policy: Allow Corporate SaaS
URL: *.company.com, mail.google.com/a/company.com
Action: Allow (no isolation)
```

**Clientless isolation:**
Without the client, users open a prefixed URL (authentication and permissions are managed under Browser isolation settings):
```
https://<your-team-name>.cloudflareaccess.com/browser/https://target-site.com
```

This allows BYOD/contractor access without installing software.

**Controls in isolated session:**
- Disable clipboard copy/paste
- Disable printing
- Disable file downloads
- Read-only mode (no form submission)
- Keyboard input blocking
- Watermarking (overlay username on rendered content)

### Access + Browser Isolation (Clientless ZTNA)

Combine Access and Browser Isolation for agentless ZTNA:
1. Configure a self-hosted application in Access
2. Require isolation in the application's Access policy (`isolation_required`)
3. Users authenticate via browser (no client)
4. Access to the internal application is rendered in Cloudflare's isolated browser
5. No application traffic reaches user's device; no application client needed

## CASB (API-Based)

### Supported Integrations

Cloudflare CASB connects to SaaS and cloud APIs, including Microsoft 365, Google Workspace, GitHub, Bitbucket, Salesforce, ServiceNow, Slack, Jira, Confluence, Box, Dropbox, Zoom, AWS S3, Google Cloud Storage, OpenAI and Anthropic. Findings appear under **Cloud & SaaS findings**.

### Findings Types

**Security posture findings:**
- M365: MFA not enforced, legacy authentication enabled, overly permissive OAuth apps
- Google: Drive sharing set to "Anyone on the internet," weak password policy

**Data exposure findings:**
- Files shared publicly that shouldn't be
- Sensitive content in publicly accessible repositories
- Credentials or secrets committed to GitHub

**Access configuration findings:**
- Inactive user accounts still active
- Overly permissive service accounts
- Unmonitored admin accounts

### DLP

DLP profiles apply both to CASB findings and inline in Gateway.

**Inline DLP (Gateway):**
DLP policies applied to HTTP traffic flowing through Gateway (uploads to cloud storage, SaaS apps).

```
DLP Profile: Credit Card Numbers
  Detection: Regex (Luhn-validated)
  
DLP Policy: Block CC Upload
  Traffic: HTTP POST/PUT
  DLP Profile: Credit Card Numbers
  Action: Block
```

**Predefined DLP profiles:** Social Security Numbers, credit cards, passport numbers, health data patterns, source code patterns.

**Custom DLP profiles:** Define custom regex patterns for organization-specific sensitive data.

## Email Security (formerly Area 1)

Cloudflare Email Security analyzes inbound mail for phishing, malware, business email compromise, vendor email fraud and spam. The legacy Area 1 documentation is kept separately for older tenants.

### Deployment modes
- **Post-delivery, API:** Microsoft Graph or Google Workspace integration; threats are removed after delivery.
- **Post-delivery, BCC / journaling:** a copy of mail is analyzed; no MX change.
- **Pre-delivery, MX/inline:** MX records point to Cloudflare; all providers support it.

Choose MX/inline when mail must be stopped before the inbox; choose API or BCC/journaling to avoid changing mail flow.

## Cloudflare One Client (formerly WARP)

### Client Modes

- **Traffic and DNS mode (default):** all traffic and DNS through Gateway; full policy and posture support.
- **DNS only mode:** DNS policies only.
- **Traffic only mode:** network and HTTP filtering; DNS stays with the OS.
- **Local proxy mode** and **Posture only mode** for narrower cases.

The default tunnel protocol is MASQUE; WireGuard remains selectable.

### Deployment, Enrollment, and Posture Checks

Deploy with MDM (Intune, Jamf and others) using the `organization` parameter set to the team name. See `references/warp-deployment.md`.

## Cloudflare Workers for Security

Cloudflare Workers is a serverless platform running JavaScript (or WASM) at every Cloudflare edge location. It can be used to extend security logic.

**Use cases in Zero Trust context:**

**Custom access logic** (Worker in front of a self-hosted application; validate the `Cf-Access-Jwt-Assertion` token before trusting identity headers):
```javascript
export default {
  async fetch(request, env) {
    const email = request.headers.get('Cf-Access-Authenticated-User-Email') ?? '';
    const hour = new Date().getUTCHours();

    if (email.endsWith('@contractor.example.com') && (hour < 8 || hour >= 18)) {
      return new Response('Access not permitted outside business hours', { status: 403 });
    }
    return fetch(request); // Forward to origin
  }
}
```

**Custom DLP logic:**
A Gateway HTTP policy with the Forward action (beta) sends permitted traffic to a Worker that can modify requests or responses. It does not override Block policies or replace Gateway inspection; WebSocket traffic bypasses the Worker.

**Security headers injection:**
Workers can add security headers (CSP, HSTS, X-Frame-Options) to all responses from protected applications.

## Administration

### Dashboard

Zero Trust pages are reached from the Cloudflare dashboard or `one.dash.cloudflare.com`.

**Key sections:**
- **Access controls:** applications and policies
- **Traffic controls:** DNS, HTTP and network policies, resolvers and proxies
- **Reusable components:** lists, posture checks, custom pages
- **Cloud & SaaS findings:** CASB results
- **Insights:** analytics and logs
- **Team & Resources > Devices:** client profiles and enrollment
- **Networks:** connectors (Tunnel, Mesh) and routes

### API and Terraform

Cloudflare One is API-driven, with `cloudflare_zero_trust_*` resources in the Terraform provider. See `references/api-terraform.md`.

### Plans

The Zero Trust Free plan covers Access and Gateway for small teams (check the current seat limit on the pricing page) and allows up to 2 CASB integrations. Browser Isolation is an add-on. Some features are paid only, for example Access mTLS (Pay-as-you-go and Enterprise).

## Official Vendor Sources
Cite and fetch only these domains for Cloudflare Zero Trust (Cloudflare One); anything else needs owner vetting.
- Vendor: Cloudflare
- Domains: `developers.cloudflare.com`, `blog.cloudflare.com`, `github.com/cloudflare`, `pq.cloudflareresearch.com`
- Key pages: https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-and-zero-trust/, https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-cloudflare-products/, https://developers.cloudflare.com/cloudflare-one/data-loss-prevention/dlp-policies/logging-options/

## Post-Quantum Cryptography (PQC)

As of 2026-12, every Cloudflare hostname offers hybrid `X25519MLKEM768` on TLS 1.3 to clients that support it, and Cloudflare prefers PQ key agreement to origins that support it (automatic). So Access-protected web apps are PQ on the browser leg by default. The Cloudflare One Client (MASQUE), Cloudflare Tunnel (`cloudflared`, PQ by default) and Cloudflare WAN IPsec (IKEv2 + ML-KEM-768/1024) are PQ; Gateway's origin leg is PQ when the origin supports it. PQ signatures are not yet available.

- Always keep device profiles on MASQUE (the default) and the client at or above desktop 2025.5.893.0; PQ is documented only for MASQUE, so treat WireGuard-mode devices as classical.
- Always upgrade origins and `cloudflared` hosts to a PQ-capable TLS stack (OpenSSL 3.5+, Go 1.24+, rustls); the origin is usually the missing half.
- Never use GRE on-ramps across untrusted networks; use IPsec.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources; read `references/pqc-security.md` for the per-component exposure inventory, verification commands (`openssl s_client`, `/cdn-cgi/trace`) and gaps.

## Reference Files

Load these for deep knowledge on specific topics:

- `references/encryption.md` — Storage (logs, DLP payload encryption) and transport encryption per channel, PQ status, actions, sources.
- `references/pqc-security.md` — Per-component PQ exposure inventory, verification commands, gaps.
- `references/warp-deployment.md` — Cloudflare One Client MDM enrollment (Intune, Jamf), split tunneling guidance, and the complete device posture check list.
- `references/api-terraform.md` — Cloudflare Zero Trust API authentication and key endpoints, plus a full Terraform example for Access application and policy.
