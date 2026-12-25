---
name: azure-appgw
description: "Expert coverage of Azure Application Gateway V2 and WAF v2: autoscaling, zone-redundant deployment, URL-based routing, SSL offload, WAF managed rule sets, bot protection, custom rules, Key Vault certificate integration, V1 to V2 migration, and Bicep/Terraform IaC. Use for \"Azure Application Gateway\", \"App Gateway\", \"Azure WAF\", \"WAF v2\", \"Azure load balancer L7\", \"App Gateway V2\", \"V1 EOL\", \"DRS 2.1\", \"Azure SSL offload\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `load-balancing` skill."
license: MIT
---

# Azure Application Gateway V2

This skill covers Azure Application Gateway V2 and WAF v2.

## Current Product State (as of December 2026)

- **SKUs**: Standard_v2 and WAF_v2; Basic is in preview. V1 retired on 28 April 2026 and is unsupported.
- **Deployment tiers**: Standard, Network Isolated (no public IP required), Accelerated (preview; no WAF or Private Link yet).
- **WAF rule sets**: DRS 2.2 is the latest (February 2026); DRS 2.1 and CRS 3.2 are supported. CRS 3.1/3.0 support ends 26 February 2027. Bot Manager 1.1 and HTTP DDoS Ruleset 1.0 are current.
- **TLS**: 1.2 minimum for clients and backends since 31 August 2025.
- **Preview features**: HTTP/3, JWT validation, user authentication.
- **Kubernetes**: consider Application Gateway for Containers as well as AGIC.

Areas of expertise include:

- V2 architecture: Autoscaling, zone-redundant deployment, static VIP, Key Vault integration
- Routing: URL path-based routing, multi-site hosting, URL rewrite, HTTP-to-HTTPS redirect
- SSL/TLS: SSL offload, end-to-end TLS, mTLS, TLS 1.3, Key Vault certificate rotation
- WAF v2: DRS 2.1/2.2 managed rule sets, custom rules, per-site policies, bot protection, exclusion lists
- Listeners: Basic, multi-site (SNI-based), wildcard hostname
- Backend pools: VM, VMSS, App Service, AKS, IP-based backends
- Rewrite rules: Header rewrite, URL path/query rewrite, server variable access
- Health probes: Custom probes, default probes, probe matching conditions
- V1 retirement: migration of remaining V1 gateways (retired April 28, 2026), cloning scripts
- IaC: ARM templates, Bicep, Terraform (azurerm_application_gateway), Azure CLI

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for V2 internals, sizing, AZ deployment
   - **Routing** -- Listener + rule + URL path map configuration
   - **WAF** -- Rule set selection, custom rules, exclusions, per-site policies, bot protection
   - **SSL/TLS** -- Certificate management, Key Vault integration, cipher policy, mTLS
   - **Migration** -- V1 to V2 migration, AzureAppGWClone script
   - **Troubleshooting** -- Health probe failures, WAF false positives, routing issues
   - **IaC** -- Bicep, Terraform, ARM template configuration

2. **Confirm V2** -- All new deployments should use V2. If V1 is mentioned, prioritize migration guidance (V1 retired April 28, 2026).

3. **Load context** -- Read `references/architecture.md` for deep V2 and WAF knowledge.

4. **Analyze** -- Apply Azure-specific reasoning. Consider subnet sizing (/24 recommended for V2), WAF CU-based pricing, and Azure networking constraints.

5. **Recommend** -- Provide actionable guidance with Azure CLI, Bicep, or Terraform templates.

6. **Verify** -- Suggest validation (health probe status, WAF logs, Application Gateway metrics in Azure Monitor).

## V2 Architecture

### Key V2 Capabilities

| Capability | V1 | V2 |
|---|---|---|
| **Autoscaling** | Manual instance count | Automatic (minimum 0-100, maximum up to 125 instances) |
| **Zone redundancy** | No | Yes (spans multiple AZs) |
| **Static VIP** | VIP could change on restart | Stable frontend IP |
| **Key Vault** | Manual cert upload | Automatic cert rotation from Key Vault |
| **HTTP/2** | Yes | Yes |
| **Performance** | Fixed capacity | Scale to handle traffic spikes |
| **Header rewrite** | No | Yes (request and response) |
| **Custom error pages** | No | Yes (4xx/5xx) |

### Subnet Requirements

- V2 requires a **dedicated subnet**; size it **/24** (highly recommended, not strictly required) so it can scale to 125 instances and absorb upgrades
- No other resources can be deployed in the App Gateway subnet
- Network Security Group (NSG) must allow inbound 65200-65535 from the GatewayManager service tag and must not deny AzureLoadBalancer (not required for private deployments)

## Routing

### Listeners

| Type | Description | Use Case |
|---|---|---|
| **Basic** | Single hostname (or any); catches all requests to frontend IP:port | Single-site deployments |
| **Multi-site** | Specific hostname; SNI-based routing | Multiple sites on same App Gateway |
| **Wildcard** | Wildcard hostname (`*.example.com`) | Wildcard certificate hosting |

### Rules

| Type | Description |
|---|---|
| **Basic rule** | Listener -> backend pool (no URL-based routing) |
| **Path-based rule** | Listener -> URL path map -> multiple backend pools |

### Path-Based Routing

```
Listener: https://app.example.com:443
  |
  +-- /images/* -> images-backend-pool
  +-- /video/*  -> video-backend-pool
  +-- /api/*    -> api-backend-pool
  +-- default   -> web-backend-pool
```

### URL Rewrite

Rewrite rules modify request/response before forwarding:

- **URL path rewrite** -- Change `/old-api/v1/*` to `/api/v1/*`
- **Query string rewrite** -- Add, modify, or remove query parameters
- **Header rewrite** -- Add/remove/modify request and response headers
- **Server variables** -- Access `var_host`, `var_uri_path`, `var_request_uri`, `var_request_query` in rewrite expressions

### Redirect

| Type | Description |
|---|---|
| **Permanent (301)** | HTTP to HTTPS redirect |
| **Temporary (302)** | Maintenance redirect |
| **External** | Redirect to external URL |
| **Path-based** | Redirect specific paths |

## SSL/TLS

### SSL Offload

```
Client ---[HTTPS/TLS 1.3]--> App Gateway ---[HTTP]--> Backend Pool
                                   |
                          SSL terminated here
                          WAF inspection possible
```

### End-to-End TLS

```
Client ---[HTTPS]--> App Gateway ---[HTTPS]--> Backend Pool
                          |
                  Decrypt, inspect (WAF), re-encrypt
```

- Backend authentication: Validate backend server certificate
- Allow self-signed backend certs by uploading root CA
- Or use trusted CA certificates (no upload needed for public CAs)

### Key Vault Integration

- TLS certificates stored in Azure Key Vault
- App Gateway automatically fetches certificate on creation
- **Automatic rotation**: App Gateway polls Key Vault every 4 hours; reference the secret ID without a version so new versions are picked up
- Use a user-assigned managed identity with the `Key Vault Secrets User` role (RBAC) or secret `Get` (access policy)
- Only software-protected certificates with exportable private keys work; HSM-protected certificates are not supported

### TLS Policy

| Policy | Min TLS | Cipher Suites |
|---|---|---|
| **AppGwSslPolicy20220101** | TLS 1.2 | Modern ciphers only |
| **AppGwSslPolicy20220101S** | TLS 1.2 | Strict (no CBC) |
| **CustomV2** | Configurable | Select individual ciphers |

### Mutual TLS (mTLS)

- Client certificate validation at the App Gateway
- Upload trusted client CA certificate
- Forward client cert details to the backend with rewrite rules that use the `client_certificate_*` server variables
- Use cases: Zero Trust, B2B API authentication

## WAF v2

### Managed Rule Sets

| Rule Set | Base | Status |
|---|---|---|
| **DRS 2.2** | OWASP CRS 3.3.4 + Microsoft rules | Latest, recommended |
| **DRS 2.1** | OWASP CRS 3.3.2 + Microsoft rules | Supported |
| **CRS 3.2** | OWASP CRS 3.2 | Supported; ends one year after the first DRS newer than 2.2 |
| **CRS 3.1 / 3.0** | Older OWASP | No new policies since June 1, 2026; support ends February 26, 2027 |
| **CRS 2.2.9** | Older OWASP | Unsupported since March 15, 2025 |

### WAF Policy Model

- **WAF Policy** -- Standalone Azure resource; contains rule sets and custom rules
- **Per-site policy** -- Different WAF policies for different hostnames on same App Gateway
- **Per-listener association** -- Attach policy to specific listener for granular control
- **Global association** -- Attach policy to entire App Gateway

### WAF Modes

| Mode | Behavior |
|---|---|
| **Detection** | Log violations but do not block (learning mode) |
| **Prevention** | Block requests matching rules (enforcement mode) |

**Best practice**: Start in Detection mode, analyze logs, create exclusions for false positives, then switch to Prevention mode.

### Custom Rules

Custom rules evaluate **before** managed rule sets:

```json
{
  "name": "BlockBadIPs",
  "priority": 1,
  "ruleType": "MatchRule",
  "matchConditions": [
    {
      "matchVariables": [{ "variableName": "RemoteAddr" }],
      "operator": "IPMatch",
      "matchValues": ["203.0.113.0/24", "198.51.100.0/24"]
    }
  ],
  "action": "Block"
}
```

### Match Variables

| Variable | Description |
|---|---|
| `RemoteAddr` | Client IP address |
| `RequestMethod` | HTTP method |
| `RequestUri` | Full request URI |
| `RequestHeaders` | Specific header (e.g., `User-Agent`) |
| `RequestBody` | POST body content |
| `RequestCookies` | Cookie values |
| `QueryString` | URL query string |
| `PostArgs` | POST form parameters |

Match on client country with the `GeoMatch` operator on `RemoteAddr`.

### Bot Protection

- **Bot Manager Rule Set** (1.0, 1.1) -- Microsoft-maintained bot classification
- **Bad bots**: malicious IPs or falsified identities -> blocked by default
- **Good bots**: verified search engine crawlers and other trusted agents -> allowed by default
- **Unknown bots**: logged by default
- Actions can be set to Allow, Block or Log

### Exclusion Lists

Prevent false positives by excluding specific request attributes from WAF inspection:

- **Scope**: Per rule group or per individual rule ID
- **Variables**: Request header, cookie, or request argument (keys, names or values)
- **Match type**: Equals, starts with, ends with, contains, equals any
- Exclusions can also be global

```json
{
  "matchVariable": "RequestHeaderNames",
  "selectorMatchOperator": "Equals",
  "selector": "X-Custom-Token",
  "exclusionManagedRuleSets": [
    {
      "ruleSetType": "Microsoft_DefaultRuleSet",
      "ruleSetVersion": "2.1",
      "ruleGroups": [
        {
          "ruleGroupName": "REQUEST-942-APPLICATION-ATTACK-SQLI",
          "rules": [{ "ruleId": "942100" }]
        }
      ]
    }
  ]
}
```

## Health Probes

### Default Probes

If no custom probe is configured, App Gateway sends default probes:

- **Protocol**: Same as backend HTTP setting
- **Path**: `/`
- **Interval**: 30 seconds
- **Timeout**: 30 seconds
- **Unhealthy threshold**: 3

### Custom Probes

```json
{
  "name": "api-health-probe",
  "protocol": "Https",
  "host": "api.example.com",
  "path": "/healthz",
  "interval": 15,
  "timeout": 10,
  "unhealthyThreshold": 3,
  "match": {
    "statusCodes": ["200-299"],
    "body": "\"status\":\"healthy\""
  }
}
```

### Probe Best Practices

- Always configure custom probes (default probe uses `/` which may be slow or require auth)
- Match body content for deeper health validation
- Set interval to 15-30 seconds (balance between detection speed and backend load)
- Use the same hostname in probe as in backend HTTP setting

## Backend Pools

| Target Type | Description |
|---|---|
| **VM/VMSS** | Azure Virtual Machines or Scale Sets |
| **App Service** | Azure Web Apps (use FQDN, not IP) |
| **AKS** | Azure Kubernetes Service pods (via AGIC) |
| **IP address** | On-premises servers via VPN/ExpressRoute |
| **FQDN** | DNS-resolvable hostname |

### Application Gateway Ingress Controller (AGIC)

- Kubernetes Ingress Controller that programs Azure App Gateway
- Watches Ingress resources; translates to App Gateway configuration
- Supports: path-based routing, SSL termination, WAF, health probes
- Deployed as AKS add-on or Helm chart

## V1 Retirement

**Application Gateway V1 retired on April 28, 2026.** Remaining V1 resources have no SLA, and Microsoft blocks the data path and deletes them. Migrate immediately.

### Migration Steps

1. **Assess V1 configuration** -- Document listeners, rules, backend pools, WAF config, SSL certs
2. **Plan a new V2 subnet** -- /24 recommended; it cannot be the V1 subnet
3. **Run the enhanced cloning script** `AzureAppGWClone.ps1` (PowerShell Gallery)
4. **Test V2** -- Routing, WAF behavior, SSL, health probes
5. **Move traffic** -- Update DNS/Traffic Manager to the V2 VIP
6. **Decommission V1**

### Key Migration Differences

| Aspect | V1 | V2 |
|---|---|---|
| **Subnet** | Smaller subnets common | /24 recommended |
| **Pricing** | Fixed size tiers | CU-based (consumption) |
| **WAF** | Embedded WAF config | Standalone WAF Policy resource |
| **VIP** | Could change | Static VIP |
| **Autoscale** | Manual | Automatic |

### Cloning Script

```powershell
./AzureAppGWClone.ps1 `
  -resourceId <V1 application gateway resource ID> `
  -subnetAddressRange <new V2 subnet CIDR>
```

- The script clones configuration only; move client traffic separately
- It relaxes backend TLS validation on HTTPS backends by default: upload trusted root certificates and re-enable validation afterwards
- Cloned WAF policies may use CRS 3.0: upgrade to DRS 2.2
- The legacy script `AzureAppGWMigration.ps1` needs certificates as input and cannot build private-only gateways

## Common Pitfalls

1. **Subnet too small** -- A subnet smaller than /24 can limit autoscaling and maintenance upgrades.

2. **NSG blocking management traffic** -- V2 requires inbound access on ports 65200-65535 from GatewayManager service tag. Missing this rule causes App Gateway health degradation.

3. **WAF in Detection mode permanently** -- Detection mode provides monitoring but zero protection. After tuning exclusions, switch to Prevention mode.

4. **Default health probe on complex apps** -- Default probe hits `/` which may redirect, require auth, or timeout. Always configure custom health probes.

5. **Key Vault access denied** -- App Gateway managed identity needs `Get` on secrets (access policy) or the `Key Vault Secrets User` role. Missing permissions cause certificate fetch failures.

6. **Still running V1** -- V1 retired on April 28, 2026 and is unsupported. Migrate now.

7. **Per-site WAF policy not applied** -- WAF policies must be explicitly associated with listeners or the App Gateway. An unassociated policy has no effect.

8. **Backend using self-signed certs without root CA upload** -- End-to-end TLS with self-signed backend certs requires uploading the root CA certificate to App Gateway. Without it, backend health probes fail.

## Official Vendor Sources
Cite and fetch only these domains for Azure Application Gateway; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `azure.github.io`
- Key pages: https://learn.microsoft.com/azure/application-gateway/application-gateway-ssl-policy-overview, https://learn.microsoft.com/en-us/azure/frontdoor/tls-key-exchange-policy, https://learn.microsoft.com/azure/frontdoor/tls-policy

## Post-Quantum Cryptography (PQC)

As of 2026-12, Application Gateway documents no PQC support or roadmap: its SSL policies (`AppGwSslPolicy20220101S`, CustomV2) offer classical ECDHE only and customers cannot select key exchange groups. Azure Front Door Standard/Premium offers hybrid `X25519MLKEM768` / `SecP256r1MLKEM768` (and `SecP384r1MLKEM1024` via Custom) on the client leg by default.

- **Put Azure Front Door in front** when internet traffic needs PQ key exchange now, and lock App Gateway to Front Door (`X-Azure-FDID` check or Private Link) so clients cannot bypass it.
- **Always use `AppGwSslPolicy20220101S` or CustomV2 with TLS 1.3** meanwhile -- it is the prerequisite for any hybrid group later.
- **Never let a listener (or Front Door) certificate chain to an ECDSA P-256 CA key after March 15, 2027** -- reported Chrome plan to stop trusting such CA keys [UNVERIFIED: no Microsoft source; non-vendor lead logged for vetting]; check Key Vault/managed certificate chains and reissue if affected.
- **Never assume the backend leg is PQ** -- App Gateway-to-backend (and Front Door-to-origin) TLS is classical; keep backends private (VNet, private endpoints).

Read `references/pqc-security.md` for the exposure inventory, Front Door key exchange policy groups, verification and interim hardening. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge:

- `references/architecture.md` -- V2 internals, WAF rule set details, SSL architecture, routing mechanics, V1 migration details. Read for "how does X work" questions.
- `references/encryption.md` -- Certificate/secret storage, listener and backend TLS defaults, PQ status, actions and sources.
