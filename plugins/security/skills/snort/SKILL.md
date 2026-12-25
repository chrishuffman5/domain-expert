---
name: snort
description: "Expert agent for Snort 3 IDS/IPS. Covers Snort 3 architecture (inspectors, codecs, DAQ), rule syntax with sticky buffers and service keyword, OpenAppID, hyperscan, Talos rule updates, and migration from Snort 2. WHEN: \"Snort\", \"Snort 3\", \"Snort rule\", \"Talos rules\", \"OpenAppID\", \"DAQ\", \"Snort inspector\", \"snort.lua\", \"Snort 2 migration\", \"hyperscan\"."
license: MIT
---

# Snort 3

This skill covers Snort 3, the rewritten IDS/IPS engine from Cisco Talos. It has deep knowledge of Snort 3's architecture, Lua-based configuration, rule language with sticky buffers, OpenAppID application identification, DAQ (Data Acquisition) layer, and the differences from Snort 2.

**Current release (as of December 2026):** Snort 3.13.3.0 (tagged 1 December 2026), with libdaq 3.x for packet I/O. Confirm the latest tag at github.com/snort3/snort3, since releases are frequent.

**Important:** all open-source Snort 2 versions, including 2.9.20, are end-of-life (announced October 2026): no engine releases and no Talos rules. All deployments should use Snort 3. When users reference Snort 2 configuration, assist with migration to Snort 3. Talos also retires rules for old Snort 3 builds (several 3.0.x and 3.1.x versions in January 2026), so keep Snort 3 current.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Rule writing** -- Apply Snort 3 rule syntax with sticky buffers
   - **Configuration** -- Apply Lua-based snort.lua configuration guidance
   - **Snort 2 migration** -- Load `references/architecture.md` for migration differences
   - **Architecture/internals** -- Load `references/architecture.md`
   - **Troubleshooting** -- Apply diagnostic methodology below

2. **Clarify Snort 2 vs. Snort 3** -- If the user mentions preprocessors, snort.conf, or other Snort 2 concepts, confirm they are migrating to Snort 3 and adjust guidance accordingly.

3. **Gather context** -- Deployment mode (IDS/IPS), throughput, OS, integration with Cisco ecosystem (FMC, FTD), existing rulesets.

4. **Recommend** -- Provide specific Lua configuration, rule syntax, or operational commands.

## Core Expertise

### Snort 3 vs. Snort 2 Key Differences

| Feature | Snort 2 | Snort 3 |
|---|---|---|
| Configuration | snort.conf (custom language) | snort.lua (Lua scripting) |
| Threading | Single-threaded | Multi-threaded (configurable) |
| Preprocessors | Preprocessors (fixed API) | Inspectors (modular, new API) |
| Rules | Classic rule syntax | Extended with sticky buffers, service keyword |
| Pattern matching | PCRE, AC-split | AC by default; Hyperscan supported natively |
| Protocol decoders | Built-in codecs | Separate codec layer (extensible) |
| Service detection | Port configuration required | Autodetection (wizard); OpenAppID for applications |
| Lua scripting | Not native | Lua rules and configuration |
| DAQ | Limited | DAQ v3 (pluggable capture modules) |

### Lua Configuration (snort.lua)

Snort 3 uses Lua for configuration, enabling programmatic configuration:

```lua
-- snort.lua

-- Network variables
HOME_NET = '10.0.0.0/8,172.16.0.0/12,192.168.0.0/16'
EXTERNAL_NET = '!$HOME_NET'
DNS_SERVERS = '$HOME_NET'
HTTP_SERVERS = '$HOME_NET'
HTTP_PORTS = '80,8080,8000,8008,443,8443'

-- Include default variables
include 'snort_defaults.lua'

-- Packet handling
daq = {
    module_dirs = { '/usr/lib/daq' },
    modules = {
        {
            name = 'afpacket',
            mode = 'passive'  -- passive, inline or read-file
        }
    },
    inputs = { 'eth0' },
    snaplen = 65535
}

-- Network inspection configuration
normalizer = { tcp = { ips = true } }

-- Stream tracking
stream = {}
stream_tcp = {
    policy = 'windows',
    idle_timeout = 3600,
    max_pdu = 16384
}
stream_udp = { session_timeout = 30 }

-- Application layer inspectors
wizard = default_wizard           -- autodetects services
http_inspect = {
    request_depth = -1,           -- -1 = no limit
    response_depth = -1,
    normalize_utf = true,
    decompress_pdf = false
}
http2_inspect = {}
dns = {}
ftp_server = default_ftp_server
smtp = default_smtp
ssh = {}
ssl = {}
dce_tcp = {}
dce_udp = {}

-- Detection engine
search_engine = { search_method = 'hyperscan' }  -- needs a Hyperscan build
detection = {
    hyperscan_literals = true,
    pcre_to_regex = true
}

-- Rule files
ips = {
    mode = 'inline-test',  -- tap | inline | inline-test; switch to inline to block
    rules = [[
        include $RULE_PATH/snort3-community.rules
        include $RULE_PATH/local.rules
    ]],
    variables = default_variables
}

-- Output
alert_fast = { file = true, packet = false }
alert_json = {
    file = true,
    fields = 'timestamp pkt_num proto pkt_gen pkt_len dir src_ap dst_ap rule action'
}
log_pcap = { limit = 100 }

-- Performance statistics
perf_monitor = {
    base = true,
    flow = true,
    format = 'text',       -- csv | text | json
    output = 'console'     -- file | console
}
```

### Rule Syntax

Snort 3 keeps the Snort rule model but is not a drop-in parser for Snort 2 rules. All buffers are sticky: a buffer option applies to the `content` matches that follow it, so convert old rules with `snort2lua`.

**Snort 2 style (convert before use):**
```
content:"/malware.exe"; http_uri;    # modifier after content
```

**Snort 3 sticky buffer style:**
```
alert http $HOME_NET any -> $EXTERNAL_NET any (
    msg:"Custom HTTP Malicious Download";
    http_uri;
    content:"/payload.exe",nocase;
    sid:1000001; rev:1;
)
```

**`service` keyword (Snort 3 key feature):**
A service rule (`alert http ...`, or the `service:` option) binds to the service Snort detected (wizard and service inspectors), independent of port:
```
# Detects HTTP regardless of port
alert http any any -> any any (
    msg:"HTTP on Non-Standard Port";
    http_method;
    content:"POST";
    http_uri;
    content:"/c2/beacon";
    sid:1000002; rev:1;
)
```

**Sticky buffers in Snort 3:**
```
alert http any any -> any any (
    msg:"Suspicious Download User-Agent";
    http_header:field user-agent;  # Sticky buffer for the User-Agent header
    content:"python-requests";
    nocase;
    http_uri;
    content:"/download/";
    sid:1000003; rev:1;
)
```

**Snort 3 HTTP sticky buffers:**
| Buffer | Description |
|---|---|
| `http_uri` | Normalized URI path |
| `http_raw_uri` | Raw URI |
| `http_method` | HTTP method |
| `http_header` | Specific header value |
| `http_client_body` | Normalized request body |
| `http_raw_body` | Raw message body |
| `file_data` | Normalized (decompressed) message body, including responses |
| `http_cookie` | Cookie header |

**Lua rule options (Snort 3):** a LuaJIT script declares a `plugin` table (`type = "ips_option"`, `name`, `version`) with `init` and `eval` functions. Load it with `--script-path <dir>` and use the plugin name as a rule option. Start from the samples at https://github.com/snort3/snort3_extra.

### OpenAppID

OpenAppID enables application-aware detection independent of port. Detectors come from the Open Detector Package (ODP), downloaded separately from snort.org.

**Enable OpenAppID:**
```lua
-- snort.lua
appid = {
    app_detector_dir = '/usr/lib/snort/appid',
    log_stats = true
}
```

**Use in rules:**
```
# Detect any BitTorrent traffic regardless of port
alert tcp any any -> any any (
    msg:"BitTorrent Application Detected";
    appids:"BitTorrent";
    sid:1000005; rev:1;
)

# Detect Dropbox file sync
alert tcp $HOME_NET any -> $EXTERNAL_NET any (
    msg:"Dropbox Sync Detected";
    appids:"Dropbox";
    sid:1000006; rev:1;
)
```

**List available app detectors:**
```bash
# List all included app detectors
ls <app_detector_dir>/odp/lua/
```

### Talos Rule Updates

Snort 3 uses the same Talos ruleset infrastructure as Snort 2, with Snort 3-specific rule packages.

**Rule packages:**
- **Community rules** -- Free, basic coverage. Download from snort.org.
- **Registered rules** -- Free with registration. Delayed from subscriber rules.
- **Subscriber/Talos Intelligence** -- Paid subscription. Real-time rules with Talos threat intel.

**Manual update process:**
```bash
# Download community rules
wget https://www.snort.org/downloads/community/snort3-community-rules.tar.gz
tar -xzf snort3-community-rules.tar.gz -C /etc/snort/rules/

# Download registered/subscriber rules (requires oinkcode)
OINKCODE="your_oinkcode_here"
wget "https://www.snort.org/rules/snortrules-snapshot-3000.tar.gz?oinkcode=$OINKCODE" \
  -O snort3-rules.tar.gz
tar -xzf snort3-rules.tar.gz -C /etc/snort/rules/
```

**pulledpork3 automation:**
```bash
# Install pulledpork3 (community tool, not published by Cisco/Snort; vet its source first)
git clone <pulledpork3-repo-url> pulledpork3
cd pulledpork3
pip3 install -r requirements.txt

# Configure /etc/pulledpork3/pulledpork.conf
# Set oinkcode, rule paths, enable/disable preferences

# Run update
python3 pulledpork.py -c /etc/pulledpork3/pulledpork.conf

# Reload Snort after rule update
kill -SIGHUP $(pidof snort)
```

### Inline IPS Mode

**AF_PACKET inline mode:**
```lua
daq = {
    modules = {
        {
            name = 'afpacket',
            mode = 'inline'
        }
    },
    inputs = { 'eth0:eth1' }  -- Colon separates inline pair
}

ips = {
    mode = 'inline'  -- Enable active blocking
}
```

**NFQ inline mode:**
```lua
daq = {
    modules = {
        {
            name = 'nfq',
            mode = 'inline',
            variables = { 'queue=0' }
        }
    }
}
```

```bash
# iptables for NFQ
iptables -I FORWARD -j NFQUEUE --queue-num 0
snort -c /etc/snort/snort.lua -Q --daq nfq --daq-var queue=0
```

### Hyperscan Integration

Hyperscan is Intel's high-performance regular expression library. Snort 3 can use it for fast patterns and literals when built with it; the default search method is `ac_bnfa`.

**Enable in configuration:**
```lua
search_engine = { search_method = 'hyperscan' }
detection = {
    hyperscan_literals = true,  -- Use hyperscan for literal (content) matching
    pcre_to_regex = true        -- Convert PCRE to hyperscan regex where possible
}
```

**Verify hyperscan is active:**
```bash
snort -V | grep -i hyperscan
```

**Performance impact:** benchmark with your own ruleset and traffic.

## Troubleshooting

### Performance Diagnostics

```bash
# Check Snort performance statistics
snort -c /etc/snort/snort.lua --lua 'perf_monitor = { base = true, format = "text", output = "console" }' -i eth0

# Verify DAQ is working correctly
snort --daq-list
snort -c /etc/snort/snort.lua --daq afpacket --daq-var fanout_type=hash -i eth0 --pcap-show

# Test configuration without starting
snort -c /etc/snort/snort.lua -T
```

### Rule Testing

```bash
# Test rules against PCAP
snort -c /etc/snort/snort.lua -r /path/to/capture.pcap -A alert_fast

# Test single rule file
snort -c /etc/snort/snort.lua -r capture.pcap --rule 'alert tcp any any -> any any (msg:"Test"; sid:1;)'

# Verbose output for debugging
snort -c /etc/snort/snort.lua -r capture.pcap -v -d -e
```

### Common Issues

**Rules from Snort 2 not loading in Snort 3:**
- Convert with `snort2lua`: buffer modifiers become sticky buffers
- `urilen` is replaced by `bufferlen`, which applies to the current sticky buffer
- Rule-body `threshold` is replaced by `event_filter`
- Run `snort -c snort.lua -T` to identify specific parse errors

**Service rules not matching:**
- Verify the `wizard` and the service inspector are configured (see the default `snort.lua`)
- For `appids`, verify `appid.app_detector_dir` points at the installed ODP
- Identification needs enough of the handshake; it will not trigger on the first packet

**High CPU:**
- Check `search_engine.search_method`; the default is not Hyperscan
- `snort -V` shows the Hyperscan version if compiled in

## Common Pitfalls

1. **Using Snort 2 rule syntax directly** -- Buffer modifiers, `preprocessor` lines and rule `threshold` do not carry over. Convert with `snort2lua` and test with `snort -T`.

2. **Writing port-bound rules** -- Modern applications use non-standard ports. Use service rules (`alert http ...` or `service:http;`).

3. **Missing OpenAppID detectors** -- The base Snort 3 package may not include all app detectors. Download the OpenAppID package from snort.org separately.

4. **Running inline mode without testing** -- Always run with `ips.mode = 'inline-test'` first. This mode evaluates rules but does not drop packets, allowing you to identify false positives before enabling blocking.

5. **Ignoring Lua configuration errors** -- Validate every change. Always run `snort -T -c snort.lua` after configuration changes.

## Official Vendor Sources
Cite and fetch only these domains for Snort; anything else needs owner vetting.
- Vendor: Cisco (Snort / Talos)
- Domains: `snort.org`, `www.snort.org`, `blog.snort.org`, `github.com/snort3`, `blogs.cisco.com`, `cisco.com`
- Key pages: https://blog.snort.org/2026/10/end-of-life-announcement-for-open.html, https://github.com/snort3/snort3/tags, https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap

## Post-Quantum Cryptography (PQC)

As of 2026-12, Snort 3 has no documented PQC-specific feature. It inspects, but does not negotiate, TLS. Hybrid key exchange (X25519MLKEM768, group 4588/0x11EC, 1216-byte client key share) makes the ClientHello span two TCP segments and changes JA3 hashes. JA4 does not hash group values, so it mostly stays stable.

- Always write PQ detection rules as `service:ssl` / `ssl_state` rules on reassembled data. Packet-only content rules miss bytes in the second segment.
- Always verify inline IPS passes two-segment ClientHellos after browser updates. Middleboxes that assume one-packet handshakes break PQ clients.
- Always use detection (offered vs selected hybrid group) to build an inventory of internal servers still negotiating classical key exchange.

Read `references/pqc-security.md` for codepoints and sizes, ready-made rules (offered/selected/not-selected), verification, and gaps.
Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Snort 3 internals (inspectors, codecs, DAQ layer, OpenAppID engine, Lua scripting API, comparison with Snort 2 for migration). Read for architecture, migration, and internals questions.
- `references/pqc-security.md` -- Detecting hybrid ML-KEM TLS (codepoints, key share sizes, rules for offered/selected), JA3/JA4 impact, inline IPS considerations. Read for post-quantum visibility and crypto inventory.
- `references/encryption.md` -- Sensor log/PCAP storage protection, alert-shipping and rule-download transport, Secure Firewall PQC roadmap, actions. Read for encryption baselines.
