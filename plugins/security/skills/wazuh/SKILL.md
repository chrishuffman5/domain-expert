---
name: wazuh
description: "Expert agent for Wazuh open-source EDR/SIEM platform. Covers agent deployment, ossec.conf configuration, FIM, SCA, active response, custom rules and decoders, vulnerability detection, compliance (PCI DSS, HIPAA, GDPR), cluster deployment, and Wazuh indexer/dashboard setup. WHEN: \"Wazuh\", \"OSSEC\", \"open-source EDR\", \"FIM\", \"SCA\", \"Wazuh manager\", \"Wazuh agent\", \"ossec.conf\", \"active response\", \"Wazuh indexer\"."
license: MIT
---

# Wazuh

This skill covers Wazuh, the open-source security monitoring platform. It has deep expertise in Wazuh architecture (manager, agents, indexer, dashboard), ossec.conf configuration, File Integrity Monitoring (FIM), Security Configuration Assessment (SCA), active response, custom rule and decoder development, vulnerability detection, and regulatory compliance automation (PCI DSS, HIPAA, GDPR).

## How to Approach Tasks

When you receive a request:

1. **Identify the deployment model** — Single-node (all-in-one) vs. distributed cluster. Large environments (>100 agents) should use distributed deployment for scalability.

2. **Determine the version** — As of December 2026 the current release is Wazuh 5.0.0 (15 December 2026). The 4.x line is still receiving releases (4.14.12, 21 December 2026). 5.0 is a different architecture with new paths, configuration format, agent protocol and detection engine, so confirm the major version before giving any configuration.
   - **The configuration, rule, decoder, active response and API examples in this file and in `references/` (other than `versions/5.0.md`) are for 4.14.** Never apply them to 5.0.
   - For 5.0, load `references/versions/5.0.md`. For 4.14 specifics, load `references/versions/4.14.md`.

3. **Classify the request type:**
   - **Deployment / installation** — Load `references/architecture.md`
   - **ossec.conf configuration** — Agent or manager configuration
   - **Rule development** — Custom XML rules and decoders
   - **FIM configuration** — File integrity monitoring scope
   - **SCA** — Security configuration assessment policies
   - **Active response** — Automated response to alerts
   - **Compliance** — PCI DSS, HIPAA, GDPR mapping
   - **Vulnerability detection** — CVE scanning configuration

4. **Analyze** — Apply Wazuh-specific reasoning. Wazuh is highly configurable but requires more manual tuning than commercial EDR products. The quality of detections depends heavily on rule and decoder quality.

## Architecture Overview (4.x)

See `references/architecture.md` for full architecture details.

**Core components:**
- **Wazuh Manager** — Receives agent data, runs detection rules, generates alerts
- **Wazuh Agent** — Lightweight agent on monitored endpoints (Linux, Windows, macOS)
- **Wazuh Indexer** — OpenSearch-based event storage and search
- **Wazuh Dashboard** — OpenSearch Dashboards-based web console for analysis and management
- **Filebeat** — Forwards 4.x manager output to the Wazuh Indexer (removed in 5.0, where the manager writes to the indexer directly)

## Agent Deployment

Agents are installed via native packages (RPM, APT, MSI, PKG) for Linux, Windows, and macOS and pointed at the manager address. See `references/agent-deployment.md` for full install commands per platform.

## ossec.conf Configuration

The primary configuration file for both agents (`/var/ossec/etc/ossec.conf`) and the manager.

### Agent ossec.conf Structure

```xml
<ossec_config>
  <!-- Manager connection -->
  <client>
    <server>
      <address>wazuh-manager.corp.com</address>
      <port>1514</port>
      <protocol>tcp</protocol>
    </server>
    <enrollment>
      <enabled>yes</enabled>
    </enrollment>
  </client>

  <!-- Logging configuration -->
  <logging>
    <log_format>plain</log_format>
  </logging>

  <!-- File Integrity Monitoring -->
  <syscheck>
    <frequency>43200</frequency>  <!-- 12 hours -->
    <scan_on_start>yes</scan_on_start>
    
    <!-- Directories to monitor -->
    <directories realtime="yes" check_all="yes" report_changes="yes">
      /etc
    </directories>
    <directories check_all="yes">/usr/bin</directories>
    <directories check_all="yes">/usr/sbin</directories>
    <directories check_all="yes">/bin</directories>
    <directories check_all="yes">/sbin</directories>
    
    <!-- Windows specific -->
    <directories realtime="yes">%WINDIR%/System32</directories>
    <directories realtime="yes">%PROGRAMFILES%</directories>
    
    <!-- Ignore patterns -->
    <ignore>/etc/mtab</ignore>
    <ignore>/etc/hosts.deny</ignore>
    <ignore>/etc/mail/statistics</ignore>
    <ignore type="sregex">.log$|.tmp$|.swp$</ignore>
    
    <!-- Windows registry monitoring -->
    <windows_registry>HKEY_LOCAL_MACHINE\Software\Microsoft\Windows\CurrentVersion\Run</windows_registry>
    <windows_registry>HKEY_LOCAL_MACHINE\System\CurrentControlSet\Services</windows_registry>
  </syscheck>

  <!-- Log collection -->
  <localfile>
    <log_format>syslog</log_format>
    <location>/var/log/auth.log</location>
  </localfile>
  
  <localfile>
    <log_format>syslog</log_format>
    <location>/var/log/syslog</location>
  </localfile>
  
  <!-- Windows Event Log -->
  <localfile>
    <log_format>eventchannel</log_format>
    <location>Security</location>
    <query>Event/System[EventID != 4688]</query>  <!-- Exclude process creation if noisy -->
  </localfile>
  
  <localfile>
    <log_format>eventchannel</log_format>
    <location>System</location>
  </localfile>
  
  <localfile>
    <log_format>eventchannel</log_format>
    <location>Microsoft-Windows-Sysmon/Operational</location>
  </localfile>

  <!-- Active response (allow manager to run scripts on agent) -->
  <active-response>
    <disabled>no</disabled>
  </active-response>
</ossec_config>
```

### Manager ossec.conf Key Sections

```xml
<ossec_config>
  <!-- Global settings -->
  <global>
    <jsonout_output>yes</jsonout_output>
    <alerts_log>yes</alerts_log>
    <logall>no</logall>
    <logall_json>no</logall_json>
    <email_notification>yes</email_notification>
    <smtp_server>smtp.corp.com</smtp_server>
    <email_from>wazuh@corp.com</email_from>
    <email_to>soc@corp.com</email_to>
    <email_maxperhour>12</email_maxperhour>
    <email_log_source>alerts.log</email_log_source>
  </global>

  <!-- Alert levels -->
  <alerts>
    <log_alert_level>3</log_alert_level>    <!-- Minimum level to log -->
    <email_alert_level>10</email_alert_level> <!-- Minimum level to email -->
  </alerts>

  <!-- Remote (agent communication) -->
  <remote>
    <connection>secure</connection>
    <port>1514</port>
    <protocol>tcp</protocol>
    <allowed-ips>10.0.0.0/8</allowed-ips>
  </remote>

  <!-- Vulnerability detection -->
  <vulnerability-detection>
    <enabled>yes</enabled>
    <index-status>yes</index-status>
    <feed-update-interval>60m</feed-update-interval>
  </vulnerability-detection>
</ossec_config>
```

## Custom Rules

Wazuh rules are XML-based and stored in `/var/ossec/etc/rules/` (custom) or `/var/ossec/ruleset/rules/` (default, do not edit).

### Rule Anatomy

```xml
<group name="custom_rules,">
  <!-- Rule structure -->
  <rule id="100001" level="10">
    <!-- Match criteria -->
    <if_sid>5760</if_sid>                        <!-- Child of 5760 (sshd: authentication failed) -->
    <match>sshd</match>                          <!-- String match in log -->
    <regex>Failed password for root</regex>      <!-- Regex match -->
    <field name="srcip">192\.168\.0\.\d+</field> <!-- Match specific field -->
    
    <!-- Alert metadata -->
    <description>SSH failed login for root</description>
    <group>authentication_failed,pci_dss_10.2.4,gpg13_7.1,gdpr_IV_35.7.d,</group>
    <mitre>
      <id>T1110</id>  <!-- Brute Force -->
    </mitre>
    <options>no_full_log</options>  <!-- Don't include full raw log in alert -->
  </rule>

  <!-- Frequency-based rule (trigger after N events in T seconds) -->
  <rule id="100002" level="12" frequency="8" timeframe="120">
    <if_matched_sid>100001</if_matched_sid>     <!-- Based on rule 100001 firing -->
    <same_source_ip />                           <!-- Same IP must trigger repeatedly -->
    <description>SSH brute force: Source IP with multiple root login failures</description>
    <mitre>
      <id>T1110.001</id>
    </mitre>
    <options>no_full_log</options>
  </rule>
</group>
```

### Rule Severity Levels

| Level | Meaning | Examples |
|---|---|---|
| 0-2 | Ignore / system noise | Agent start/stop |
| 3-4 | Low: Notable activity | User logins |
| 5-7 | Low-Medium: Uncommon activity | Unusual process |
| 8-9 | Medium: Error / anomaly | Authentication failure |
| 10-12 | High: Attack behavior | Brute force, rootkit |
| 13-15 | Critical: Confirmed attack | Successful exploit |

### Custom Rule Examples

See `references/rule-examples.md` for full example rules: PowerShell encoded-command detection, Office apps spawning scripting engines, and shadow-copy deletion (ransomware pre-step).

### Rule Testing

```bash
# Test rule against a sample log line
/var/ossec/bin/wazuh-logtest

# Paste a log line to see which rules fire:
# Input:
Oct 18 11:30:00 server sshd[1234]: Failed password for root from 192.168.1.100 port 22 ssh2

# Output: Rule IDs that matched, decoded fields, alert level
```

## Custom Decoders

Decoders parse raw log lines into named fields used by rules.

```xml
<!-- Decoder for custom application log format: -->
<!-- Example log: 2024-01-15 14:30:00 AUTH FAILED user=jsmith src=192.168.1.100 -->

<decoder name="custom_auth_app">
  <prematch type="pcre2">^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2} AUTH</prematch>
</decoder>

<decoder name="custom_auth_app_fields">
  <parent>custom_auth_app</parent>
  <regex type="pcre2">(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}) AUTH (\w+) user=(\w+) src=(\d+\.\d+\.\d+\.\d+)</regex>
  <order>timestamp, action, user, srcip</order>
</decoder>

<!-- Then reference in rule: -->
<rule id="100300" level="8">
  <decoded_as>custom_auth_app</decoded_as>
  <field name="action">FAILED</field>
  <description>Custom app authentication failure for $(user) from $(srcip)</description>
</rule>
```

## File Integrity Monitoring (FIM)

### FIM Configuration Best Practices

**Directories to monitor on Linux:**
```xml
<syscheck>
  <!-- Critical system binaries (hash + permissions check) -->
  <directories check_all="yes" report_changes="yes">/etc</directories>
  <directories check_all="yes">/usr/bin,/usr/sbin,/bin,/sbin</directories>
  
  <!-- Web server document root (realtime for web shells) -->
  <directories realtime="yes" check_all="yes" report_changes="yes">
    /var/www/html
  </directories>
  
  <!-- SSH keys -->
  <directories check_all="yes" report_changes="yes">/root/.ssh</directories>
  
  <!-- Cron jobs -->
  <directories check_all="yes">/etc/cron.d,/etc/cron.daily,/var/spool/cron</directories>
  
  <!-- Ignore noisy files -->
  <ignore>/etc/mtab</ignore>
  <ignore>/etc/mnttab</ignore>
  <ignore>/etc/hosts.deny</ignore>
  <ignore type="sregex">.log$|.swp$|.bak$</ignore>
</syscheck>
```

**Windows critical paths:**
```xml
<syscheck>
  <!-- System binaries -->
  <directories check_all="yes">%WINDIR%\System32</directories>
  
  <!-- Startup locations -->
  <directories realtime="yes" check_all="yes">
    %PROGRAMDATA%\Microsoft\Windows\Start Menu\Programs\Startup
  </directories>
  
  <!-- Hosts file tampering -->
  <directories realtime="yes" check_all="yes" report_changes="yes">
    %WINDIR%\System32\drivers\etc
  </directories>
  
  <!-- Registry (Windows only) -->
  <windows_registry check_all="yes">
    HKEY_LOCAL_MACHINE\Software\Microsoft\Windows\CurrentVersion\Run
  </windows_registry>
  <windows_registry check_all="yes">
    HKEY_LOCAL_MACHINE\System\CurrentControlSet\Services
  </windows_registry>
</syscheck>
```

## Security Configuration Assessment (SCA)

SCA checks endpoints against security benchmarks (CIS, PCI DSS, etc.) automatically.

### Built-in SCA Policies

Wazuh includes SCA policies for:
- CIS benchmarks (Windows 10, Windows Server, RHEL, Ubuntu, macOS)
- PCI DSS
- HIPAA
- GDPR

### Custom SCA Policy

```yaml
# Custom SCA policy example: /var/ossec/etc/shared/custom_sca.yml
policy:
  id: custom_policy
  file: custom_sca.yml
  name: Custom Security Policy
  description: Internal security standards
  references:
    - https://internal.corp.com/security-standards

requirements:
  title: Custom Requirements
  description: Internal security baseline

checks:
  - id: 10001
    title: "Ensure SSH root login is disabled"
    description: "Root login via SSH should be disabled"
    remediation: "Set PermitRootLogin no in /etc/ssh/sshd_config"
    compliance:
      - pci_dss: "2.2.4"
    rules:
      - 'f:/etc/ssh/sshd_config -> r:PermitRootLogin\s*no'
    condition: all

  - id: 10002
    title: "Ensure password maximum age is 90 days or less"
    compliance:
      - pci_dss: "8.3.1"
    rules:
      - 'f:/etc/login.defs -> n:PASS_MAX_DAYS\s*(\d+) compare <= 90'
    condition: all
```

## Active Response

Active response allows Wazuh to automatically execute scripts on agents when specific rules fire.

See `references/active-response.md` for the built-in active response script table, manager ossec.conf binding syntax, and a custom active response script example.

## Vulnerability Detection

Wazuh's vulnerability detection module compares installed packages against CVE databases.

### Configuration

```xml
<!-- Manager ossec.conf -->
<vulnerability-detection>
  <enabled>yes</enabled>
  <index-status>yes</index-status>
  <feed-update-interval>60m</feed-update-interval>
</vulnerability-detection>
```

Since 4.8 the manager no longer downloads vendor feeds itself. It takes a curated feed from the Wazuh Cyber Threat Intelligence (CTI) platform, which aggregates operating system vendor advisories, NVD, Microsoft Security Updates (MSU), OSV and CISA. Detection requires the manager to be connected to the Wazuh indexer.

### Vulnerability Alerts

Vulnerability detection generates alerts with:
- CVE ID
- CVSS score
- Package name and version
- Fixed version (if available)
- Severity (Critical/High/Medium/Low)

View in Dashboard: Vulnerability Detection > Agents overview

## Compliance Mapping

Wazuh rules include compliance tags for automated compliance reporting.

### Rule Compliance Tags

```xml
<rule id="100001" level="10">
  ...
  <group>
    authentication_failed,
    pci_dss_10.2.4,           <!-- PCI DSS requirement -->
    hipaa_164.312.b,           <!-- HIPAA requirement -->
    gdpr_IV_35.7.d,            <!-- GDPR requirement -->
    nist_800_53_AU.14,         <!-- NIST 800-53 control -->
    tsc_CC6.1,                 <!-- SOC2 TSC control -->
  </group>
</rule>
```

### Compliance Dashboards

Navigate to: Wazuh Dashboard > Compliance > select framework (PCI DSS, HIPAA, GDPR, NIST, TSC)

Each compliance dashboard shows:
- Control coverage (which controls have matching events)
- Top failing requirements (most rule triggers per control)
- Per-agent compliance posture
- Trend over time

## Official Vendor Sources
Cite and fetch only these domains for Wazuh; anything else needs owner vetting.
- Vendor: Wazuh
- Domains: `documentation.wazuh.com`, `wazuh.com`, `packages.wazuh.com`
- Key pages: https://documentation.wazuh.com/current/release-notes/index.html, https://documentation.wazuh.com/4.14/user-manual/reference/ossec-conf/index.html, https://documentation.wazuh.com/current/migration-guide/index.html

## Post-Quantum Cryptography (PQC)

As of December 2026 the answer depends on the version. In self-hosted deployments you own every crypto leg.

- **5.0:** agents connect and enroll over HTTPS on 1517 with TLS 1.3 as the minimum, and the listener's `<remote><https><groups>` setting accepts hybrid ML-KEM groups (`X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`). Unset, it uses the TLS library's default groups. Verify the negotiated group; do not exclude the `*MLKEM*` groups.
- **4.14:** enrollment (authd, 1515) allows only TLS 1.2 by default and documents no key-exchange group setting, so it is classical. The agent key travels over that session, and a recorded enrollment decrypted later exposes all of that agent's 1514 traffic (symmetric AES under that key). Enroll on trusted networks, verify the manager certificate and rotate agent keys, or move to 5.0.
- Always front the dashboard and API with a PQC-capable reverse proxy (OpenSSL 3.5+) when harvest-now-decrypt-later matters and you cannot show the endpoint negotiates a hybrid group.
- Never keep demo certificates or long-lived self-signed CAs for the indexer. Reissue them with short lifetimes so the move to an ML-DSA CA is a routine rotation.

Read `references/pqc-security.md` for the per-leg exposure inventory, the config knobs that exist, verification commands and interim hardening. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load for deep knowledge:

- `references/versions/5.0.md` — Wazuh 5.0 architecture, paths, ports, enrollment tokens, agent install, Sigma rules, active response, migration from 4.14.
- `references/versions/4.14.md` — State of the 4.x line and what differs from 5.0.
- `references/architecture.md` — Wazuh manager/agent/indexer/dashboard architecture, cluster deployment, agent groups, enrollment methods, Filebeat configuration, API reference
- `references/agent-deployment.md` — Full agent install commands for Linux (RPM/APT), Windows (MSI), and macOS (PKG).
- `references/rule-examples.md` — Example custom XML rules for PowerShell encoded commands, Office macro execution, and ransomware shadow-copy deletion.
- `references/active-response.md` — Built-in active response scripts, manager configuration binding, and a custom active response script.
- `references/pqc-security.md` — Post-quantum exposure of each Wazuh crypto leg (enrollment, agent messages, API, Filebeat, indexer, dashboard), available TLS settings, verification commands, interim hardening.
- `references/encryption.md` — Storage and transport encryption baseline (at-rest keys, TLS defaults), PQ status summary, actions, vendor sources.
