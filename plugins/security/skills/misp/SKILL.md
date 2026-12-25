---
name: misp
description: "Expert agent for MISP (Malware Information Sharing Platform). Covers events, attributes, objects, galaxies, taxonomies, correlation engine, sharing groups, feeds, PyMISP, STIX/TAXII export, warninglists, and misp-modules enrichment. WHEN: \"MISP\", \"Malware Information Sharing Platform\", \"MISP event\", \"MISP feed\", \"PyMISP\", \"MISP galaxy\", \"MISP taxonomy\", \"MISP object\", \"sharing group\", \"misp-modules\"."
license: MIT
---

# MISP

This skill covers MISP (Malware Information Sharing Platform). It has deep expertise in MISP's data model, configuration, automation via PyMISP, and deployment for both internal intelligence management and community sharing.

## Current Versions (as of December 2026)

- **MISP 3.0.2** (tagged 24 December 2026) is current; 3.0.0 was tagged 10 December 2026 and `3.0` is the default branch used by the installers. The 2.5 branch still gets releases (2.5.57, 23 December 2026). Source: https://github.com/MISP/MISP/tags
- **PyMISP 3.0.0** matches MISP 3.0 and requires Python 3.11+. Source: https://github.com/MISP/PyMISP
- **3.0 requirements:** PHP 8.3+, MariaDB 10.11+ (used by the installers), MySQL 8.4+ or PostgreSQL 16+, Redis, and Supervisor-managed background workers. Source: https://circl.lu/doc/misp/requirements/
- **Upgrading 2.5 to 3.0 is an offline database migration**, not a plain `git pull`. Always read `docs/UPGRADE.md` first, back up, check free disk (about 3.5x the `attributes` table), run `Console/cake Admin runUpgrade` as the web server user, restart PHP, then let recorrelation finish. Source: https://github.com/MISP/MISP/blob/3.0/docs/UPGRADE.md
- **3.0 adds** Pivot Explorer, Value Intelligence, MispQL read-only queries and event templates.

## How to Approach Tasks

1. **Classify the request type:**
   - **Data model** -- Events, attributes, objects, galaxies, taxonomies
   - **Sharing / federation** -- Sharing groups, synchronization, feeds
   - **Automation** -- PyMISP, REST API, automation scripts
   - **Integration** -- SIEM/SOAR integration, STIX/TAXII export
   - **Administration** -- Server setup, user management, performance tuning

2. **Identify deployment context:**
   - **Single instance** (internal TIP only)
   - **Federated** (sync with other MISP instances -- ISAC, trusted partners)
   - **Feed consumer** (importing external OSINT and commercial feeds)

3. **Load context** -- Read `references/architecture.md` for data model and infrastructure details.

## Platform Overview

MISP is an open-source threat intelligence platform licensed under AGPL. Originally developed by CIRCL (Computer Incident Response Center Luxembourg) and now maintained by a global community.

**Key strengths:**
- Community-driven: Large ecosystem of feeds, galaxies, and modules maintained by the security community
- Flexible sharing: Granular control over who sees what
- Open standards: STIX import/export (via misp-stix) and pushing STIX 2.1 to TAXII 2.1 servers
- Extensibility: Python ecosystem via PyMISP and misp-modules

## MISP Data Model

### Events

Events are the top-level container in MISP. An event represents a piece of intelligence -- an incident, malware analysis, threat report, or IOC collection.

**Event fields:**
- `info`: Short description (title)
- `date`: Date of the event/intelligence
- `threat_level_id`: 1-High, 2-Medium, 3-Low, 4-Undefined
- `analysis`: 0-Initial, 1-Ongoing, 2-Completed
- `distribution`: Who can see this event (see sharing below)
- `sharing_group_id`: If distribution=4 (Sharing Group), which group

**Best practice:** One event per incident/campaign/malware sample. Don't combine unrelated intelligence in one event.

### Attributes

Attributes are atomic indicators or observables attached to an event.

**Attribute types (common):**

| Category | Type | Example |
|---|---|---|
| Network activity | ip-src | Source IP of attack |
| Network activity | ip-dst | C2 destination IP |
| Network activity | domain | Malicious domain |
| Network activity | url | Full malicious URL |
| Network activity | hostname | Resolved hostname |
| Payload delivery | md5 | File hash (MD5) |
| Payload delivery | sha256 | File hash (SHA-256) |
| Payload delivery | filename | Malware filename |
| Payload delivery | email-src | Phishing sender |
| Payload delivery | email-subject | Phishing subject line |
| External analysis | link | Link to external report |
| Antivirus detection | text | AV detection name |
| Persistence mechanism | regkey | Registry key for persistence |
| Financial fraud | btc | Bitcoin address |

**Attribute flags:**
- `to_ids`: Boolean -- should this attribute be exported to IDS/blocking systems? Set false for informational attributes (not IOCs).
- `comment`: Free-text analyst annotation
- `tags`: Apply taxonomy tags or galaxy clusters (see below)

### Objects

Objects are structured groups of attributes representing a complex entity.

**Why objects?** A single file is better described by multiple related attributes: filename, MD5, SHA-256, file size, mimetype, file path. An MISP object groups these into a cohesive unit.

**Common MISP objects:**

| Object Template | Use Case | Key Attributes |
|---|---|---|
| `file` | Malware file | filename, md5, sha256, size, filetype |
| `email` | Phishing email | from, to, subject, body, attachment refs |
| `network-connection` | Network flow | src-ip, src-port, dst-ip, dst-port, protocol |
| `url` | Web resource | url, domain, ip, first-seen, last-seen |
| `domain-ip` | Domain + resolution | domain, ip (passive DNS record) |
| `person` | Threat actor individual | name, email, username |
| `vulnerability` | CVE details | id (CVE), cvss-score, description |
| `course-of-action` | Defensive recommendation | name, description, cost, efficacy |
| `yara` | YARA rule | yara (rule text), context |
| `pe` | Windows PE file | type, compilation-timestamp, sections, imports |

**Creating an object:**
`Events > [Event] > Add Object > [Object Template]`

Objects are linked to other objects and attributes via references (relationships).

### Galaxies

Galaxies are structured knowledge bases attached to events or attributes.

**Galaxy structure:**
- **Galaxy**: Knowledge domain (e.g., MITRE ATT&CK Enterprise, Threat Actors, Malware)
- **Cluster**: A specific entry within the galaxy (e.g., APT29, LockBit, T1566.001)
- **Elements**: Sub-properties of the cluster (synonyms, description, links)

**Key galaxy collections:**

| Galaxy | Content |
|---|---|
| MITRE ATT&CK Enterprise | All ATT&CK techniques (T-numbers) |
| MITRE ATT&CK Mobile | Mobile ATT&CK techniques |
| MITRE ATT&CK ICS | ICS/SCADA ATT&CK techniques |
| Threat Actor | Named threat actor groups (APT29, Lazarus, etc.) |
| Malware | Malware families (LockBit, Emotet, Cobalt Strike, etc.) |
| Ransomware | Ransomware groups and TTPs |
| Tool | Legitimate + offensive tools (Metasploit, Mimikatz, etc.) |
| Country | Nation-state associations |
| Sector | Industry verticals (targeting context) |

**Using galaxies in practice:**
- Tag an event with the Threat Actor galaxy cluster for APT29 → Event is linked to the full APT29 knowledge base
- Tag an attribute with ATT&CK technique T1566.001 → Spearphishing Attachment technique context added
- Galaxies are automatically included in STIX export as attack-pattern and threat-actor objects

### Taxonomies

Taxonomies are controlled vocabulary tagging systems. Applied as tags to events, attributes, or objects.

**Built-in taxonomies:**

| Taxonomy | Purpose | Example Tags |
|---|---|---|
| `tlp` | Traffic Light Protocol | tlp:red, tlp:amber, tlp:green, tlp:clear |
| `admiralty-scale` | Source reliability/info credibility | admiralty-scale:source-reliability="a", admiralty-scale:information-credibility="1" |
| `PAP` | Permissible Actions Protocol | PAP:RED, PAP:AMBER, PAP:GREEN, PAP:WHITE |
| `kill-chain` | Lockheed Martin Kill Chain | kill-chain:reconnaissance, kill-chain:command-and-control |
| `malware_classification` | Malware types | malware_classification:ransomware, malware_classification:rat |
| `workflow` | Internal workflow state | workflow:state="incomplete", workflow:state="complete" |
| `type` | Intel type | type:OSINT, type:SIGINT, type:HUMINT |
| `circl` | CIRCL internal | circl:incident-classification="vulnerability" |

**Enabling taxonomies:**
`Administration > Taxonomies > Enable [taxonomy]`
Most common: Enable TLP immediately on all fresh MISP deployments.

## Correlation Engine

MISP automatically correlates attributes across events.

### How Correlation Works

When a new attribute is added:
1. MISP checks if the same value exists in any other event
2. If yes: A correlation link is created between the two events
3. Correlation links are visible on event pages and in the correlation graph

**Correlation types:**
- Direct: Same exact value (same IP in two events)
- Advanced: CIDR containment (ip-src/ip-dst) and ssdeep fuzzy matching. Both need `MISP.enable_advanced_correlations`, which is off by default

### Using Correlations

**Correlation graph (visual):**
`Events > [Event] > Correlation Graph`
Shows all events connected to this event via shared indicators; pivot across campaigns.

**Correlation via API:**
```python
# Get all events correlated with a specific attribute value
results = misp.search(controller="attributes", value="198.51.100.42",
                      type_attribute="ip-dst", include_correlations=True)
```

### Performance Tuning

Correlation is computationally expensive at scale. Tuning options:
- **Warninglists**: Suppress correlation for benign values (see Warninglists section)
- **Correlation limit** (`MISP.correlation_limit`): stop correlating values that already exceed this many correlations
- **Correlation exclusions** and the per-event / per-attribute disable-correlation flag for known noisy values. Types such as `comment`, `port`, `integer` never correlate

## Sharing and Distribution

### Distribution Levels

Every event and attribute has a distribution setting:

| Level | Who can see | Use case |
|---|---|---|
| 0 - Your Organisation Only | Local org only | Draft intelligence; sensitive unvetted data |
| 1 - This Community Only | All users on this MISP instance | Internal community sharing |
| 2 - Connected Communities | This instance + synced instances (1 hop) | Trusted partner network |
| 3 - All Communities | All MISP instances reachable (unlimited hops) | Public/community intelligence |
| 4 - Sharing Group | Only members of specified sharing group | Controlled sharing with named orgs |

**Recommendation:** Default to level 0 for new events; promote to higher distribution after review.

### Sharing Groups

Sharing groups define a specific list of MISP instances or organizations that can access intelligence.

**Creating a sharing group:**
`Sharing Groups > Add Sharing Group`
- Name and description
- Add organizations (by MISP UUID or manual search)
- Add MISP instances (synchronization endpoints)
- Roaming mode: passes the event to any connected instance whose sync connection belongs to an organisation in the group. Prefer listing instances explicitly

**Use case:** Multi-sector ISAC participation
- Create sharing group "FS-ISAC Financial Sector"
- Add all member MISP instances
- Events tagged with this group shared only with financial sector ISAC members
- No accidental sharing to unrelated communities

### Instance Synchronization

MISP can synchronize events between instances (federated model).

**Sync modes:**
- **Push**: Local instance pushes events to remote (must have write access on remote)
- **Pull**: Local instance pulls events from remote (must have read access on remote)
- **Full mirror**: Push + pull (bidirectional sync)

**Sync filters:**
- Tag allow/block lists: sync only (or never) events carrying specific tags
- Organisation allow/block lists
- Pull only: extra URL parameters (`timestamp`, `publish_timestamp`)

**Configuration:**
`Administration > Servers > Add Server`
- Remote URL, API key
- Push/pull settings
- Sync filters

## Feeds

Feeds allow MISP to import intelligence from external sources automatically.

### Configuring Feeds

`Sync Actions > Feeds > Add Feed`

**Feed source formats** (there is no built-in TAXII or OTX feed type):
- **MISP feed**: MISP-format export (manifest plus per-event JSON)
- **CSV**: simple CSV parsed by column
- **Freetext**: any text list, indicators auto-extracted

**Free feeds shipped in the default feed metadata** (check each provider's terms before use):

| Feed Name | URL | Format |
|---|---|---|
| CIRCL OSINT Feed | https://www.circl.lu/doc/misp/feed-osint | MISP |
| Botvrij.eu | https://www.botvrij.eu/data/feed-osint | MISP |
| abuse.ch MalwareBazaar | enable from the built-in default feed list | MISP |
| abuse.ch URLhaus | enable from the built-in default feed list | MISP |
| abuse.ch ThreatFox | enable from the built-in default feed list | MISP |

**Feed caching:**
Enable feed caching so MISP checks values against feeds locally (fast lookups without external API calls).

`Sync Actions > Feeds > Cache all feeds`
Schedule daily recaching via cron (`cake Server cacheFeed <user_id> all`).

### Checking Attributes Against Feeds

With caching enabled, MISP shows which cached feeds contain an attribute's value.

## Warninglists

Warninglists suppress false positives by marking known-benign values as "known safe."

### Purpose

When importing feeds or correlating, you'll see IPs like `8.8.8.8` (Google DNS) or `192.168.1.1` (RFC1918). These should not be flagged as malicious.

Warninglists tell MISP: "This value is on a known-good list; don't flag it as suspicious."

### Built-in Warninglists

- Popular-domain lists (Tranco, Cisco Umbrella, Cloudflare). Do not rely on the old Alexa list; Alexa ranking is discontinued
- RFC 1918 private IP ranges
- RFC 5735 special-purpose IPv4 addresses
- Common public DNS resolvers (8.8.8.8, 1.1.1.1, etc.)
- Microsoft Office 365 IP ranges
- Major CDN IP ranges (Cloudflare, Akamai, Fastly)
- Government website domains

**Enabling warninglists:**
`Warning Lists > Enable All` (or selectively enable relevant ones)

### Effect

- Matching attributes are flagged so analysts can review them
- Exports and searches can drop them with `enforceWarninglist`
- A warninglist hit alone does not change `to_ids` or stop correlation. Always set `to_ids` yourself and use correlation exclusions for noisy values

## PyMISP (Python Library)

PyMISP is the official Python library for interacting with the MISP REST API.

### Installation

```bash
pip install pymisp
```

### Authentication

```python
from pymisp import PyMISP

misp = PyMISP(
    url="https://your-misp-instance.example.com",
    key="your-api-key",
    ssl=True
)
```

### Common Operations

Covers creating events and attributes, searching by value/tag/timestamp, exporting STIX bundles, and adding objects (e.g. `FileObject`) to events. See `references/pymisp-examples.md` for full code examples of each.

## REST API Reference

### Authentication

All requests require:
```
Authorization: {your_api_key}
Accept: application/json
Content-Type: application/json
```

Covers CRUD endpoints for events and attributes, advanced `restSearch` endpoints, sharing group/feed/warninglist endpoints, and the `restSearch` JSON body format. See `references/rest-api.md` for the full endpoint list and an example search body.

## STIX/TAXII Integration

### Exporting as STIX 2.1

**Single event:** download as STIX 2 from the event view.

**Via API:**
```
POST /events/restSearch
{"returnFormat": "stix2", "type": "ip-dst", "to_ids": 1, "last": "7d"}
```

**TAXII:** MISP is a TAXII 2.1 *client* that pushes STIX 2.1 to an external server (`Sync Actions` > TAXII Servers, site admin). It does not serve collections itself; run a server such as MISP/OpenTAXII if consumers must pull. Needs the Python packages `misp-stix` and `taxii2-client`. Event filters select whole events, so always push from dedicated events containing only approved data. Source: https://circl.lu/doc/misp/taxii/

### Importing STIX

**Manual:** import a STIX 1 or STIX 2 file from the event import menu.

**Via API** (the path version matters; without it MISP expects STIX 1 XML):
```
POST /events/upload_stix/2     # STIX 2.x JSON bundle
POST /events/upload_stix       # STIX 1.x XML
```

To pull from a TAXII 2.1 server, use the `taxii21` import module from misp-modules.

### MISP ↔ OpenCTI Integration

Use OpenCTI's MISP connectors to exchange data (see the OpenCTI documentation). Organizations often use MISP for sharing and OpenCTI for analysis and graph visualization.

## misp-modules (Enrichment)

misp-modules is a separate service providing enrichment, import, and export modules for MISP.

### Architecture

- Separate Python service (`misp-modules`, default 127.0.0.1:6666)
- MISP calls misp-modules via REST
- Each module: Takes an attribute value as input, returns enriched data

### Common Modules

**Enrichment modules:**
- `ipasn`: Resolve IP to ASN and organization
- `whois`: WHOIS lookup for domain/IP
- `virustotal`: VirusTotal lookup (API key required)
- `shodan_internetdb`: Shodan Internet DB lookup (no API key needed)
- `urlscan`: URLScan.io submission and result
- `hashlookup`: CIRCL Hashlookup for known file hashes (returns if hash is known good/malicious)
- `greynoise`: GreyNoise IP classification
- `cve_advanced`: CVE details from CIRCL's vulnerability API
- `yara_syntax_validator`: Validate YARA rules

**Import modules:**
- `email_import`: Parse email messages into attributes and objects
- `csvimport`: Flexible CSV import with field mapping
- `goamlimport`: GoAML financial intelligence format
- `taxii21`: Import from a TAXII 2.1 server

**Using enrichment:**
1. On any attribute: Click `Enrich Attribute`
2. Select module(s) to run
3. Results added as new attributes (with parent relationship)

### Installation

```bash
python3 -m venv .venv && . .venv/bin/activate
pip install "misp-modules[all]"   # or [minimal]; [all] needs extra system packages
misp-modules -l 127.0.0.1
```

Keep it bound to localhost unless the network path is protected. Configure in MISP: `Administration > Server Settings > Plugin` > Enrichment services URL and port. Source: https://misp.github.io/misp-modules/install/

## Official Vendor Sources
Cite and fetch only these domains for MISP; anything else needs owner vetting.
- Vendor: MISP Project (co-maintained by CIRCL)
- Domains: `misp-project.org`, `github.com/MISP`, `circl.lu`
- Key pages: https://www.misp-project.org/, https://github.com/MISP/MISP/wiki/Frequently-Asked-Questions, https://www.circl.lu/doc/misp/feed-osint/, https://circl.lu/doc/misp/ (MISP 3.0 book), https://github.com/MISP/MISP/blob/3.0/docs/UPGRADE.md

## Post-Quantum Cryptography (PQC)

As of 2026-12-04, MISP's own documentation does not cover PQC [UNVERIFIED: no MISP PQC statement found]. A self-hosted MISP inherits key exchange from its web server (Apache/nginx with the system OpenSSL) for the UI, REST API and instance sync, and from PHP/cURL's TLS library for outbound sync and feed pulls. Its GnuPG/S/MIME email signing and encryption remain classical.

- Always run MISP on an OS with OpenSSL 3.5+ (e.g. Debian 13, RHEL 10.1+) so that both inbound HTTPS and outbound sync can negotiate X25519MLKEM768; both peers in a sync link must support it.
- Always restrict the web server to TLS 1.3 for sync and API endpoints, and verify with `openssl s_client -connect misp.example:443 -groups X25519MLKEM768`.
- Treat sync links to ISACs and partners as harvest-now-decrypt-later targets; shared intelligence often stays sensitive for years.
- Never rely on GPG-encrypted alert email for long-term confidentiality; keep sensitive events inside TLS-protected sync and restrict distribution levels.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- MISP server architecture, database model, correlation engine internals, feed caching mechanism, synchronization protocol, user role model, REST API structure, STIX export pipeline, misp-modules service architecture, and performance tuning guidance.
- `references/pymisp-examples.md` -- Full PyMISP code examples: creating events/attributes, searching, STIX export, and adding objects.
- `references/rest-api.md` -- Full MISP REST API endpoint list and an example `restSearch` JSON body.
- `references/encryption.md` -- Storage and transport encryption, post-quantum status, actions, and vendor sources.
