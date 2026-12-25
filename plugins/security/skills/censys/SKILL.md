---
name: censys
description: "Expert agent for the Censys Platform and Censys ASM. Covers internet-wide scanning, certificate transparency, ASM risk management, exposure discovery, CenQL queries, and the Censys Platform API for threat hunting and security research. WHEN: \"Censys\", \"Censys ASM\", \"Censys Search\", \"internet scanning\", \"certificate transparency\", \"Censys API\", \"internet-wide scan\"."
license: MIT
---

# Censys

This skill covers Censys -- the Censys Platform (internet-wide data for search, threat hunting and research) and Censys ASM (Attack Surface Management), including the CenQL query language and the APIs.

## Current Products (as of December 2026)

- **Censys Platform** replaces Censys Search (`search.censys.io`, "Legacy Search"). Use CenQL, the Platform API (`https://api.platform.censys.io`) and a personal access token.
- **Legacy Search and its v1/v2 APIs are deprecated.** Do not write new work against them. Check the deprecation notice for dates and your plan's access: https://docs.censys.com/docs/platform-api-transition-guide , https://censys.com/blog/legacy-search-deprecation/
- **Tooling:** `censys-platform` Python SDK (0.17.0, https://github.com/censys/censys-sdk-python) and the `cencli` command line tool, which installs a `censys` command (https://github.com/censys/cencli).
- **Old `censys` Python package** (2.3.0): deprecated. Its repository README states the ASM APIs stay supported, while its documentation marks the library as a whole deprecated (https://github.com/censys/censys-python).

## How to Approach Tasks

1. **Classify** the request:
   - **Censys ASM** -- Enterprise EASM product: asset discovery, risk management, exposure monitoring
   - **Censys Platform** -- Internet scan data: host, certificate and web property search, threat hunting
   - **API usage** -- Programmatic access for custom integrations, threat hunting automation
   - **Certificate analysis** -- TLS certificate research, subdomain discovery, cert transparency
   - **Legacy migration** -- Convert Legacy Search queries and scripts to CenQL and the Platform API

2. **Distinguish ASM vs. Platform:** ASM monitors your organization's attack surface; the Platform queries the whole internet. They use different APIs and credentials.

## Censys Internet Scanning Infrastructure

### How Censys Scans the Internet

Censys independently scans the entire internet (IPv4 space + IPv6 sampling) using:

**ZMap and ZGrab (open source scanners):**
- **ZMap:** High-speed network scanner (can scan entire IPv4 space in ~45 minutes)
- **ZGrab:** Application layer banner grabbing (identifies service versions)

**What Censys indexes:**
- All IPv4 addresses (4.3 billion)
- Open ports and services on each IP
- Service banners and protocol responses
- TLS/SSL certificates (from HTTPS, SMTPS, IMAPS, etc.)
- HTTP/HTTPS response data (headers, page content, title)
- DNS data
- Software versions and technology fingerprints

**Scan frequency:** Most common ports re-scanned daily; full port scans on longer cycles.

**Certificate Transparency Logs:**
- Censys monitors CT logs (all publicly trusted TLS certificates)
- Enables subdomain discovery via certificate SANs
- Tracks certificate issuance, expiry, and revocation
- Provides historical certificate data

## Censys Platform Search

Datasets: **hosts** (`host.*` fields), **certificates** (`cert.*`) and **web properties** (`web.*`). Queries use the Censys Query Language (CenQL): https://docs.censys.com/docs/censys-query-language

Legacy field names (`services.*`, `parsed.*`, `location.*`) do not carry over. Never port a legacy query by hand-renaming fields; run it through the converter (`POST /v3/global/search/convert`, or `sdk.global_data.convert_legacy_search_queries`) and review the result.

**Query patterns:**
```
host.services.port: 443
host.services.protocol=SSH
host.services: (protocol=SSH and not port: 22)     # both conditions on the same service
host.location.country="Germany"
host.ip: "198.51.100.0/24"
cert.names="example.com"
host.services.cert.parsed.subject.organization="ACME Corp"
host.services.software.product="log4j"
```

Before relying on any other field, check it in the data definitions (https://docs.censys.com/docs/platform-host-dataset , https://docs.censys.com/docs/platform-certificate-dataset).

**CLI:**
```bash
censys auth login                      # browser login; or set CENSYS_API_TOKEN in CI
censys view 8.8.8.8
censys search "host.services.port: 443" --fields host.ip,host.location.country
censys search "host.services.protocol=SSH" --count
censys aggregate "host.services.protocol=SSH" "host.services.port"
```

### Security Research Use Cases

1. **Recon of your own infrastructure:** search certificate organization or names, then compare with your IP inventory.
2. **Shadow IT:** `host.services.cert.parsed.subject.organization="ACME Corp" and not host.ip: "198.51.100.0/24"`
3. **Exposure after a CVE announcement:** query `host.services.software.product`, then confirm versions per host; banner and version data can lag or be spoofed.
4. **Monitoring new exposure:** use Censys ASM, or Platform collections, rather than polling ad hoc searches.

## Censys ASM (Enterprise)

### What Censys ASM Provides

Censys ASM is the commercial EASM product built on Censys's internet scanning infrastructure.

**Core capabilities:**
- **Automated asset discovery:** Uses Censys scan data + certificate transparency to discover your external assets
- **Continuous monitoring:** Daily refresh; alerts on new assets and exposure changes
- **Risk scoring:** Each asset and finding scored by severity
- **Exposure inventory:** All internet-facing assets in a managed inventory
- **Integration:** API and third-party integrations (check the current integration list)

### ASM Onboarding

1. Sign up for Censys ASM (paid enterprise product)
2. Provide seeds:
   - Domains (company.com, subsidiaries)
   - IP ranges (owned CIDR blocks)
   - ASNs (BGP autonomous system numbers)
3. Censys queries its internet database against seeds
4. Review attributed assets before acting on findings

### ASM Asset States

Attribution review is the core task: confirm that assets belong to you and remove those that do not. Check the ASM UI for the state names in your workspace.

### Risk Scoring in Censys ASM

Findings scored by:
- **Severity:** Critical, High, Medium, Low, Info
- **Exposure type:** Open management port, outdated software, expired certificate, public cloud misconfiguration
- **CVSS + exploit data:** CVE severity combined with known exploitation
- **Asset importance:** Internet-facing production vs. development

**Finding categories:**
- Open risk ports (RDP, SSH, telnet, database ports)
- Certificate issues (expired, expiring, self-signed, weak cipher)
- Known vulnerabilities (CVEs on detected software versions)
- Software EoL (End-of-Life software versions)
- Misconfigured cloud storage (public S3, Blob)

## Censys Platform API

**Authentication:** personal access token sent as a bearer token; organization ID for organization-scoped use. Calls without an organization ID use the free account where applicable. Credits apply.

**Python SDK:** `pip install censys-platform`

```python
from censys_platform import SDK

with SDK(personal_access_token="<TOKEN>", organization_id="<ORG_ID>") as sdk:
    res = sdk.global_data.search(search_query_input_body={
        "query": "host.services.protocol=SSH",
        "fields": ["host.ip"],
        "page_size": 100,
    })
    print(res)

    print(sdk.global_data.get_host(host_id="8.8.8.8"))

    print(sdk.global_data.aggregate(search_aggregate_input_body={
        "query": "host.services.port: 3389",
        "field": "host.location.country",
        "number_of_buckets": 10,
    }))
```

The SDK also covers certificates, web properties, host history, collections, live rescans and CensEye pivot jobs.

### ASM API

The ASM API is separate from the Platform API: base URL `https://app.censys.io/api`, header `Censys-Api-Key`.

```python
from censys.asm import AsmClient

asm = AsmClient("<ASM_API_KEY>")

for host in asm.hosts.get_assets():
    print(host)

print(asm.risks.get_risk_instances())
```

Main paths: `/v1/seeds`, `/v1/assets/{type}`, `/v2/risk-instances`, `/inventory/v1`.

## Censys for Threat Hunting

**Finding attacker infrastructure:**
```
# Certificate subject common name seen on default Cobalt Strike certificates
host.services.cert.parsed.subject.common_name="Major Cobalt Strike" and host.services.port=443

# Metasploit default certificate issuer
host.services.cert.parsed.issuer.common_name="MetasploitSelfSignedCA"
```

- Treat default-certificate matches as leads, not attribution; operators change defaults.
- Pivot from a confirmed indicator with CensEye jobs, certificate host history and host event timelines.

**Brand protection / phishing detection:** search certificate names and subject fields for your brand, then exclude issuers and hosts you own.

## Official Vendor Sources
Cite and fetch only these domains for Censys; anything else needs owner vetting.
- Vendor: Censys, Inc.
- Domains: `censys.com`, `docs.censys.com`, `trust.censys.com`, `search.censys.io`, `platform.censys.io`, `app.censys.io`
- Key pages: https://trust.censys.com/controls, https://docs.censys.com/docs/platform-host-dataset, https://docs.censys.com/docs/platform-certificate-dataset, https://docs.censys.com/docs/platform-api-transition-guide
- Official GitHub org: `github.com/censys`

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, Censys Platform labels a TLS service `PQC` when it supports X25519MLKEM768, SecP256r1MLKEM768, SecP384r1MLKEM1024 or MLKEM1024; query `host.services.labels.value = "PQC"` (Censys blog, 2026-12-03). Censys certificate data covers public key and signature algorithms.

- Always use Censys certificate data to inventory the key algorithms (RSA vs ECDSA, key sizes) and issuers of your internet-facing certificates; this is the signature side of the PQC migration plan.
- Always use the `PQC` service label for ML-KEM inventory; never guess other field names (e.g. a negotiated-group field) without checking the current data definitions.
- Always verify key exchange directly against your own hosts: `openssl s_client -connect host:443 -groups X25519MLKEM768` (OpenSSL 3.5+).
- Never expect PQC (ML-DSA) certificates on public hosts yet; the CA/Browser Forum does not allow them (see the `pki` skill).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.
