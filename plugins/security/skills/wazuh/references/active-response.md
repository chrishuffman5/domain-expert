# Wazuh Active Response Details (4.14)

Wazuh 5.0 configures active response from the dashboard and ships different scripts; see `versions/5.0.md`.

### Built-in Active Response Scripts

| Script | Platform | Function |
|---|---|---|
| `firewall-drop` | Linux/Unix | Add an IP to the iptables deny list |
| `firewalld-drop` | Linux | Add an IP to the firewalld drop list |
| `host-deny` | Linux/Unix | Add to /etc/hosts.deny |
| `disable-account` | Linux/Unix | Disable a user account |
| `route-null` | Linux/Unix, Windows (`route-null.exe`) | Null route an IP |
| `netsh.exe` | Windows | Block an IP with netsh |
| `restart-wazuh` | All | Restart the agent or manager |

### Configuring Active Response (Manager ossec.conf)

```xml
<!-- Define the active response command -->
<command>
  <name>firewall-drop</name>
  <executable>firewall-drop</executable>
  <timeout_allowed>yes</timeout_allowed>
</command>

<!-- Bind command to rule firing conditions -->
<active-response>
  <command>firewall-drop</command>
  <location>local</location>      <!-- local = agent, server = manager, defined-agent = specific agent -->
  <rules_id>100002</rules_id>     <!-- Fire on this rule ID -->
  <timeout>600</timeout>          <!-- Block for 600 seconds -->
</active-response>
```

### Custom Active Response Script

The script receives one JSON message on STDIN, not positional arguments. `command` is `add` or `delete`, and the alert is under `parameters.alert`. Stateful scripts must also implement the `check_keys` exchange; start from the sample in the vendor documentation.

```bash
#!/bin/bash
# /var/ossec/active-response/bin/custom_block.sh (stateless example; requires jq)

read -r INPUT_JSON
ACTION=$(echo "$INPUT_JSON" | jq -r .command)
IP=$(echo "$INPUT_JSON" | jq -r .parameters.alert.data.srcip)
RULE_ID=$(echo "$INPUT_JSON" | jq -r .parameters.alert.rule.id)

# Validate input before using it: alert fields can carry attacker-controlled text
[[ "$IP" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 1

if [ "$ACTION" = "add" ]; then
    iptables -I INPUT -s "$IP" -j DROP
    logger "Wazuh Active Response: blocked $IP for rule $RULE_ID"
fi
```

Source: https://documentation.wazuh.com/4.14/user-manual/capabilities/active-response/custom-active-response-scripts.html
