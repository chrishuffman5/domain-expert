# Wazuh Agent Deployment (4.14)

For 5.0, agents enroll with an enrollment token on port 1517; see `versions/5.0.md`. Keep the agent at the same version as the manager or older.

### Linux Agent Installation

```bash
# RHEL/CentOS/Amazon Linux: import the GPG key and add the repository
rpm --import https://packages.wazuh.com/key/GPG-KEY-WAZUH
cat > /etc/yum.repos.d/wazuh.repo << 'EOF'
[wazuh]
gpgcheck=1
gpgkey=https://packages.wazuh.com/key/GPG-KEY-WAZUH
enabled=1
name=EL-$releasever - Wazuh
baseurl=https://packages.wazuh.com/4.x/yum/
protect=1
EOF

WAZUH_MANAGER="<manager_ip>" dnf install wazuh-agent

# Debian/Ubuntu (signed-by keyring; apt-key is deprecated)
apt-get update && apt-get install gnupg apt-transport-https curl
curl -s https://packages.wazuh.com/key/GPG-KEY-WAZUH | gpg --no-default-keyring --keyring gnupg-ring:/usr/share/keyrings/wazuh.gpg --import && chmod 644 /usr/share/keyrings/wazuh.gpg
echo "deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main" | tee /etc/apt/sources.list.d/wazuh.list
apt-get update
WAZUH_MANAGER="<manager_ip>" apt-get install wazuh-agent

# Start
systemctl daemon-reload
systemctl enable --now wazuh-agent
```

Disable the Wazuh repository after installation so a routine system upgrade does not move agents past the manager version.

### Windows Agent Installation

```powershell
# Download the MSI from packages.wazuh.com
msiexec.exe /i wazuh-agent-4.14.x-1.msi /q `
  WAZUH_MANAGER="wazuh-manager.corp.com" `
  WAZUH_AGENT_NAME="WORKSTATION001" `
  WAZUH_AGENT_GROUP="windows-workstations"

# Start and verify
Start-Service WazuhSvc
Get-Service WazuhSvc | Select Status
Get-Content "C:\Program Files (x86)\ossec-agent\ossec.log" -Tail 50
```

### macOS Agent Installation

```bash
# Download the intel64 or arm64 pkg from packages.wazuh.com
echo "WAZUH_MANAGER='<manager_ip>'" > /tmp/wazuh_envs
sudo installer -pkg wazuh-agent-4.14.x-1.arm64.pkg -target /

# Start the agent
sudo launchctl bootstrap system /Library/LaunchDaemons/com.wazuh.agent.plist
```

Source: https://documentation.wazuh.com/4.14/installation-guide/wazuh-agent/index.html
