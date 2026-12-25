---
name: kentik
description: "Expert coverage of Kentik network observability platform: large-scale flow analytics, BGP monitoring, DDoS detection and mitigation, Kentik NMS, Kentik Map, AI Advisor natural language investigation, and API automation. Use for \"Kentik\", \"flow analytics\", \"NetFlow analyzer\", \"Kentik NMS\", \"Kentik Map\", \"DDoS detection\", \"BGP monitoring\", \"Kentik API\", \"network observability\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `network-monitoring` skill."
license: MIT
---

# Kentik

This skill covers the Kentik network observability platform.

**Current state (as of December 2026):** SaaS. Main product areas are Traffic (Data Explorer), NMS, Synthetics, Alerting/DDoS, Cloud, and the AI Advisor assistant; collection runs through the Universal Agent and Kentik agents. APIs are at generation v6; Kentik lists v5 as deprecated/discontinued since January 2025. Monthly release notes are on kb.kentik.com ([September 2026](https://kb.kentik.com/docs/september-2026.md)).

Areas of expertise include:

- Large-scale flow analytics (NetFlow v5/v9, IPFIX, sFlow, VPC Flow Logs, eBPF)
- Flow enrichment with BGP AS path, GeoIP, RPKI, custom tags
- DDoS detection via ML-based baseline profiling and anomaly detection
- Automated DDoS mitigation triggers (A10, Radware, RTBH, Flowspec)
- BGP route monitoring, hijack detection, and route leak alerting
- Kentik NMS (SNMP device monitoring integrated with flow data)
- Kentik Map (automated topology from flow + BGP + SNMP)
- AI Advisor (natural-language investigation and runbooks)
- Synthetic monitoring (built-in active probing)
- v6 gRPC/REST APIs, webhooks, Terraform providers

## How to Approach Tasks

1. **Classify** the request:
   - **Traffic analysis** -- Flow query design, top talkers, application visibility, capacity planning
   - **DDoS** -- Detection tuning, mitigation integration, alert configuration
   - **BGP** -- Route monitoring, hijack detection, path analysis
   - **Infrastructure** -- Kentik NMS SNMP polling, Kentik Map topology
   - **Automation** -- v6 APIs, webhooks, Terraform

2. **Identify data sources** -- Which flow protocols are available (NetFlow, sFlow, IPFIX, VPC Flow Logs)? Are BGP feeds configured? Is SNMP polling enabled?

3. **Analyze** -- Apply Kentik-specific reasoning. Kentik's strength is correlating flow, BGP, and device data at massive scale with sub-second ad-hoc queries.

4. **Recommend** -- Provide specific query strategies, dashboard designs, alert policies, or API calls.

## Core Architecture

### Flow Analytics Engine
- **Ingestion**: NetFlow v5/v9, IPFIX, sFlow, VPC Flow Logs (AWS, GCP, Azure), eBPF agent
- **Scale**: Designed for billions of flow records per day; proprietary time-series datastore
- **Query speed**: Sub-second ad-hoc queries across months of full-granularity data
- **Retention**: Full-granularity flow data retained for months (not sampled/rolled up)

### Flow Enrichment
Every flow record is automatically enriched with:
- **BGP AS path**: Source and destination AS, transit providers
- **Geographic data**: GeoIP (MaxMind) for location context
- **RPKI validation**: Route origin validation status
- **IANA port registry**: Application identification by port
- **Custom tags**: Device role, site, customer, business unit (user-defined)
- **Device metadata**: Hostname, vendor, model (from SNMP)

### Data Model
Flows are stored with all enrichment dimensions, enabling ad-hoc multi-dimensional queries:
```
Flow Record = {
  src_ip, dst_ip, src_port, dst_port, protocol,
  bytes, packets, duration,
  src_as, dst_as, as_path,
  src_geo, dst_geo,
  device, interface, direction,
  custom_tags...
}
```

## DDoS Detection and Defense

### Baseline Profiling
- ML-based traffic profiling per customer, network, application, interface
- Learns normal patterns: volume, packet rate, protocol distribution, geographic distribution
- Builds per-dimension baselines (hourly, daily, weekly)

### Anomaly Detection
- Real-time comparison of current traffic against learned baselines
- Alert triggers when traffic exceeds normal by configured multiplier
- Multi-dimensional detection: volume, packet rate, protocol ratio, source diversity

### Attack Classification
- **Volumetric**: Bandwidth exhaustion (UDP flood, DNS amplification, NTP reflection)
- **Protocol**: State exhaustion (SYN flood, ACK flood, fragmentation)
- **Application**: Application-layer exhaustion (HTTP flood, DNS query flood)

### Automated Mitigation
- **RTBH (Remote Triggered Black Hole)**: Announce /32 route to null via BGP community
- **Flowspec**: BGP Flowspec rules for granular traffic filtering
- **Adaptive Flowspec**: Flowspec rules adapted to the observed attack
- **Third-party platforms**: for example A10, Radware and Cloudflare ([mitigation overview](https://kb.kentik.com/v4/Ga10.htm))
- **Custom webhook**: Trigger any external system via HTTP POST

### Mitigation Workflow
```
1. Kentik detects anomaly exceeding baseline threshold
2. Alert fires with attack classification details
3. Automated mitigation trigger activates (RTBH, Flowspec, or scrubber API)
4. Mitigation in effect; Kentik continues monitoring
5. Attack subsides; auto-withdrawal or manual deactivation
6. Post-incident report generated
```

## BGP Monitoring

### Route Collection
- Receives full BGP table feeds from customer routers
- Integrates with public route collectors (RIPE RIS, RouteViews)
- Stores BGP RIB snapshots and update streams

### Detections
- **Route change alerts**: Prefix announcement/withdrawal, AS path changes
- **Prefix hijack**: Unexpected origin AS for your prefixes
- **Route leak**: Unexpected transit AS in path (customer announces provider routes)
- **RPKI ROA validation**: Alerts on RPKI-invalid route origins
- **Subprefix hijack**: More-specific prefix announced by unauthorized AS

### BGP + Flow Correlation
- Correlate BGP route changes with traffic shifts observed in flow data
- Answer: "When the route changed, did traffic follow? Did latency increase?"
- Identify traffic engineering opportunities based on AS path analysis

## Kentik NMS

SNMP-based device monitoring integrated with flow analytics:

- **SNMP polling**: Device CPU, memory, interface utilization, error counters
- **Auto-discovery**: Discover devices and interfaces via SNMP walk
- **Correlation**: Overlay device metrics on flow analytics dashboards
- **IP address search**: Find IP assignments across devices
- **Traps, syslog and configuration backup**: Traps and syslog appear in Device Details; config backup covers a growing set of platforms
- **Retention**: NMS data is kept 390 days by default
- **Kentik Map**: Automated network topology from SNMP + flow + BGP data

### Kentik Map
- Automated topology visualization combining multiple data sources
- Geographic and logical views
- Interface-level traffic overlay from flow data
- Device health overlay from SNMP polling
- Interactive: click device for drill-down to flow analytics

## AI Advisor

- Conversational assistant for investigating network data in natural language, with chat history and shareable answer links
- Runbooks capture repeatable investigations, with role-based access control
- Available programmatically through the v6 AI Advisor API (`/ai_advisor/v202511/chat`)
- Treat its answers as leads: confirm root cause in Data Explorer before acting

### Saved Queries and Dashboards
- Save complex queries as reusable views
- Custom dashboards with drag-and-drop query widgets
- Alerting thresholds on any saved query
- Scheduled reports (PDF, email)

## Synthetic Monitoring

- Active testing from Kentik-managed global agents and customer-deployed private agents
- API test types: IP, hostname, network grid, network mesh, agent-to-agent (with throughput), URL (HTTP/API), page load, DNS server, DNS grid and flow-based autonomous tests
- BGP monitoring has its own API
- Correlate synthetic results with flow analytics: latency, jitter, packet loss, availability

## API

### Versions
- **v6** -- Current generation: gRPC with REST/JSON equivalents. Schemas and OpenAPI files are at https://github.com/kentik/api-schema-public
- **v5** -- Legacy REST API (`https://api.kentik.com/api/v5/`, EU `https://api.kentik.eu/api/v5/`), listed as deprecated/discontinued since January 2025. Do not build new integrations on it
- **v6 base URL** -- `https://grpc.api.kentik.com` (EU: `https://grpc.api.kentik.eu`)
- **Authentication** -- `X-CH-Auth-Email` and `X-CH-Auth-API-Token` headers
- **Rate limits** -- Separate limits for query and non-query calls; over the hard limit returns HTTP 429 ([API overview](https://kb.kentik.com/docs/apis-overview.md))

Each v6 service carries its own version in the path (`v<YYYYMM>`, optionally `alpha`/`beta`). Never use alpha APIs in production.

### Example v6 REST Paths
```
GET  /device/v202504beta2/device          # List devices
GET  /synthetics/v202309/tests            # Synthetic tests
GET  /bgp_monitoring/v202210/monitors     # BGP monitors
GET  /flow_tag/v202404alpha1/tag          # Flow tags
GET  /label/v202210/labels                # Labels
POST /ai_advisor/v202511/chat             # AI Advisor
```

### Flow Queries
The public v6 schema repository has no flow query service. Existing ad-hoc queries use the legacy v5 `POST /query/topXdata`; confirm the supported path with Kentik before building on it, and consider Kentik Firehose for full data extraction.

### Infrastructure as Code and SDKs
- Terraform providers published by Kentik include `kentik/kentik-cloudexport` (cloud exports) and `kentik/kentik-synthetics` (synthetic tests and agents). Check their release dates before adopting them
- The `kentik-api` package on PyPI (1.0.7, released 2023) predates the current APIs

## Common Pitfalls

1. **Flow sampling rate too aggressive** -- High sampling (1:10000) loses visibility into small flows. Balance sampling rate against device CPU. Start with 1:1000 for core routers.

2. **Missing BGP feed** -- Flow data without BGP context lacks AS path enrichment. Configure BGP peering from core routers to Kentik for full enrichment.

3. **Custom tags not applied** -- Tags must be explicitly configured for enrichment. Without tags, queries lack business context (customer, site, application).

4. **DDoS thresholds too tight** -- Initial baseline period needs 2+ weeks of data. Tight thresholds during learning cause false positives.

5. **Manual-only triage** -- Query-by-query iteration is slow. Start with AI Advisor to find the dominant dimension, then verify in Data Explorer.

6. **VPC Flow Log gaps** -- Cloud flow logs may have sampling, delay, or missing fields depending on provider. Verify completeness before relying for billing or security.

7. **Ignoring RPKI validation** -- RPKI alerts are increasingly important. Configure RPKI ROA validation to detect routing security issues early.

## Official Vendor Sources
Cite and fetch only these domains for Kentik; anything else needs owner vetting.
- Vendor: Kentik
- Domains: `kb.kentik.com`, `www.kentik.com`, `trust.kentik.com`, `github.com/kentik`
- Key pages: https://kb.kentik.com/docs/security-overview, https://kb.kentik.com/v1/docs/credentials-vault, https://kb.kentik.com/v1/docs/kentik-proxy-agent

## Post-Quantum Cryptography (PQC)

As of 2026-12, no PQC statement was found in Kentik documentation. Kentik is SaaS, so PQC for the portal and `api.kentik.com` is decided by Kentik's TLS front end. Agents (Universal Agent, kproxy, synthetics agents) use their own TLS stacks. NetFlow/IPFIX/sFlow export from devices is unencrypted UDP, and SNMPv3 polling uses symmetric crypto only.

- **Check the endpoints yourself:** `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect api.kentik.com:443` (OpenSSL 3.5+) shows whether hybrid ML-KEM is negotiated.
- **Keep flow export on private paths** or send it through a local kproxy, so only the kproxy-to-Kentik TLS link crosses the internet. Keep agents updated so they pick up newer TLS stacks.
- Treat API tokens as secrets whose exposure is the TLS session. Rotate them, and use a PQ-capable client stack (Go 1.24+ with the go.mod `go` line at 1.24 or later, or OpenSSL 3.5+).

Kentik synthetic tests could be used to watch TLS on your own endpoints, but no PQ group reporting is documented [UNVERIFIED].

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.
