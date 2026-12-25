# Infoblox Architecture Reference

## NIOS (Network Identity Operating System)

NIOS is Infoblox's on-premises DDI operating system. Newest release line as of December 2026: **NIOS 9.1** (WAPI 2.14); 9.0.6 (WAPI 2.13.6) remains in wide use. Runs on dedicated Infoblox hardware appliances, virtual appliances (VMware, KVM, Hyper-V, AWS, Azure, GCP), or cloud-based deployments.

---

## Grid Architecture Deep Dive

### Grid Master (GM)

The Grid Master is the single authoritative management node for the entire Infoblox Grid:

- Holds the **master copy** of all configuration data; distributes to all Grid Members
- Hosts the **Grid Manager GUI** (web-based management console)
- Hosts the **WAPI** (REST API) endpoint for automation
- All configuration changes must be made on the GM (or via WAPI on GM)
- Maintains the authoritative database for all DNS zones, DHCP scopes, IPAM records, and Grid configuration

### Grid Master Candidate (GMC)

- **Standby** for the Grid Master
- Receives database replication from GM
- **Manual promotion**: an operator runs `set promote_master` on the candidate (https://docs.infoblox.com/space/nios91x/2397407075)
- Keep the failed GM offline until you have checked its state, so two masters never run at once
- **Recommendation**: Always deploy at least one GMC in production; place it in a different physical location than the GM

### Grid Members

Grid Members are distributed service nodes deployed at branch offices, data centers, and cloud environments:

- Run DNS, DHCP, and/or IPAM services locally
- Receive configuration from GM via encrypted Grid replication protocol
- Service DNS and DHCP queries locally with low latency
- Upload lease data, DNS query logs, and health metrics to GM
- Can be assigned specific roles: DNS only, DHCP only, or combined
- **Physical appliances**: choose the model from current Infoblox datasheets
- **Virtual**: vNIOS on VMware, KVM, Hyper-V, AWS, Azure, GCP

### Reporting Members

- Dedicated Grid Member nodes for analytics, reporting, and log aggregation
- Offload reporting workload from service Members and GM
- Generate compliance reports, DNS activity reports, DHCP utilization trends
- Collect and index DNS query logs for forensic analysis
- Can run Infoblox reporting engine for custom dashboards

### Grid Replication Protocol

| Aspect | Detail |
|---|---|
| **Transport** | Proprietary protocol over TCP; encrypted |
| **Replication type** | Database-level (not DNS zone transfer) |
| **Incremental** | Delta replication for configuration changes |
| **Full sync** | On Member join or after extended disconnection |
| **Direction** | GM -> Members (configuration); Members -> GM (lease data, logs) |
| **Consistency** | All Members receive identical configuration within replication interval |

### Grid Deployment Topologies

**Single-site Grid:**
```
[GM] -- [GMC]
  |
  +-- [Member: DNS+DHCP]
  +-- [Member: DNS+DHCP]
```

**Multi-site Grid:**
```
HQ Site                    Branch Site A              Branch Site B
[GM] -- [GMC]              [Member: DNS+DHCP]         [Member: DNS+DHCP]
  |                              |                          |
  +-- [Member: DNS+DHCP]   Connected via WAN          Connected via WAN
  +-- [Reporting Member]
```

**Large Enterprise Grid:**
```
Primary DC                 Secondary DC               100+ Branch Sites
[GM]                       [GMC]                      [Member] x 100+
  |                          |
  +-- [Member] x 10         +-- [Member] x 10
  +-- [Reporting] x 2       +-- [Reporting] x 1
```

---

## WAPI (Web API) Deep Dive

### Authentication

| Method | Description |
|---|---|
| **HTTP Basic Auth** | Username:password per request; simplest but sends credentials each time |
| **Session cookie** | Authenticate once with Basic Auth and reuse the returned `ibapauth` cookie |
| **Certificate auth** | Client certificate for service accounts; requires NIOS cert configuration |

### URL Structure

```
https://<grid-master>/wapi/v<version>/<object_type>[/<object_ref>][?<parameters>]
```

- **version**: e.g. 2.13.6 (NIOS 9.0.6), 2.14 (NIOS 9.1.0)
- **object_type**: `network`, `record:host`, `zone_auth`, `lease`, etc.
- **object_ref**: Base64-encoded reference string (returned by WAPI on creation)

### Search Parameters

| Parameter | Description | Example |
|---|---|---|
| `field=value` | Exact match | `name=server01.corp.example.com` |
| `field~=regex` | Regex match | `name~=server.*corp` |
| `*EA=value` | Extensible attribute search | `*Site=NYC-HQ` |
| `network_container=cidr` | Networks within a container | `network_container=10.0.0.0/16` |

Supported modifiers differ per object field; check the WAPI reference guide.

### Pagination

```bash
# First page
curl -u admin:"$WAPI_PASSWORD" "https://gm/wapi/v2.13.6/record:host?_max_results=100&_paging=1&_return_as_object=1"
# Response includes: "next_page_id": "abc123..."

# Subsequent pages
curl -u admin:"$WAPI_PASSWORD" "https://gm/wapi/v2.13.6/record:host?_page_id=abc123..."
```

### Advanced Operations

**Function calls (next available IP):**
```bash
# Next available IP from a network
POST /wapi/v2.13.6/network/ZG5z...?_function=next_available_ip
{"num": 5, "exclude": ["10.1.1.1", "10.1.1.2"]}
```

**CSV import:**
```bash
# Initialize upload, upload the CSV, then start the import
POST /wapi/v2.13.6/fileop?_function=uploadinit
# Upload CSV file
POST /wapi/v2.13.6/fileop?_function=csv_import
```

**Multi-object operations:**
```bash
# Request with _return_fields to get specific attributes
GET /wapi/v2.13.6/network?_return_fields=network,comment,extattrs&network=10.1.0.0/16
```

---

## Universal DDI Architecture

### SaaS DDI

Infoblox Universal DDI Management (formerly BloxOne DDI) is managed from the Infoblox Portal:

```
Infoblox Portal (SaaS management, csp.infoblox.com)
  -> Universal DDI (DNS, DHCP, IPAM configuration and API)
  -> Threat Defense policy
       |
       v
NIOS-X servers (virtual or physical)  or  NIOS-X as a Service
  -> serve DNS/DHCP near clients
NIOS Grid (optional)
  -> connected to the Portal; reachable through WAPI passthrough
```

Source: https://www.infoblox.com/products/universal-ddi/

### API

| Aspect | Detail |
|---|---|
| **Base URL** | `https://csp.infoblox.com/api/ddi/v1/` |
| **Auth** | API key (header: `Authorization: Token <key>`) |
| **Format** | JSON |
| **SDKs** | `universal-ddi-go-client` (successor to `bloxone-go-client`) |
| **Rate limits** | Per tenant; consult Infoblox documentation |

---

## Infoblox Threat Defense

### DNS Security Flow

```
Client DNS query
  -> NIOS-X / Threat Defense resolver
  -> RPZ and policy evaluation (threat feeds)
       |
       +-- Match: Block (NXDOMAIN) / Redirect (sinkhole) / Log
       +-- No match: Resolve normally
  -> DGA and tunneling analytics
  -> Response to client
```

### Threat Feed Categories

| Feed | Description |
|---|---|
| **Malware** | Known malware distribution domains |
| **Ransomware C2** | Command-and-control domains |
| **Phishing** | Credential harvesting and social engineering domains |
| **DGA** | Algorithmically generated domains |
| **Data exfiltration** | Domains used for DNS tunneling |
| **Suspicious** | Newly observed or low-reputation domains |

Feed names and availability depend on the subscription tier.

---

## NetMRI Architecture

### Components

| Component | Role |
|---|---|
| **NetMRI Appliance** | Discovery, configuration backup, compliance engine |
| **Collectors** | Distributed probes for SNMP discovery and config collection |
| **Script Engine** | Perl/Python/CCS script execution against device fleet |
| **Policy Engine** | Rule-based compliance checking against device configurations |

### Capabilities

- **Device discovery** -- SNMP v2c/v3 polling; discovers routers, switches, firewalls, load balancers
- **Configuration backup** -- Scheduled config capture via SSH/SNMP; stores in version-controlled repository
- **Configuration diff** -- Compare current config against baseline; identify unauthorized changes
- **Compliance rules** -- Define policy rules (e.g., "NTP server must be 10.1.1.1"); evaluate against all devices
- **Automated remediation** -- Execute scripts to fix non-compliant configurations
- **Change approval** -- Workflow for configuration change authorization

---

## Performance and Scaling

- Take QPS, lease rate and Grid size limits from the datasheet and release notes for your model and NIOS version
- Use CSV import for 1,000+ objects instead of individual WAPI calls
- Keep concurrent WAPI sessions against the GM low and implement exponential backoff

---

## Troubleshooting Quick Reference

### Grid Health

Check member and service status in Grid Manager, or through WAPI:

```bash
curl -u admin:"$WAPI_PASSWORD" "https://gm.example.com/wapi/v2.13.6/member?_return_fields=host_name,service_status"
```

On an appliance console, `show status` reports the node's Grid role; use the CLI help and the NIOS CLI Guide for service-specific `show` commands rather than guessing names.

### DNS and DHCP

```bash
# Test resolution against a member
dig @<member-ip> server01.corp.example.com

# Search a lease by MAC
curl -u admin:"$WAPI_PASSWORD" "https://gm.example.com/wapi/v2.13.6/lease?hardware=aa:bb:cc:dd:ee:ff"
```

Use syslog on the member (Grid Manager) for DNS, RPZ and DHCP failover messages.

### WAPI

```bash
# Schema, including the WAPI versions the Grid supports
curl -u admin:"$WAPI_PASSWORD" "https://gm.example.com/wapi/v2.13.6/?_schema"
```
