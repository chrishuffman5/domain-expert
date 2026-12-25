# Cloudflare One Client Deployment, Enrollment, and Posture Checks

The Cloudflare One Client was formerly called WARP; installer and parameter names still use `WARP`.

### Deployment and Enrollment

Set the `organization` parameter to your team name (not the full `cloudflareaccess.com` domain).

**Windows (MSI, for Intune or similar):**
```
msiexec /i "Cloudflare_WARP_<VERSION>.msi" /qn ORGANIZATION="your-team-name" SUPPORT_URL="https://support.example.com"
```

**macOS (MDM managed preferences, for Jamf or similar):**
```xml
<key>organization</key>
<string>your-team-name</string>
<key>auto_connect</key>
<integer>1</integer>
```

`auto_connect` is the number of minutes after which a client switched off by the user reconnects. `switch_locked` prevents users from switching it off. Current macOS releases require macOS 15 or later.

**Split tunneling:**
Configure traffic that bypasses the tunnel:
- Private ranges that must stay on the local network or another VPN
- Microsoft 365 Optimize endpoints
- Applications that break when proxied

### Posture Checks

Configure under **Reusable components > Posture checks**:
```
- OS version
- Disk encryption
- Firewall
- Antivirus
- Domain joined
- Application (process) check
- File check
- Client certificate
- Device serial number list
- Carbon Black, SentinelOne, Tanium
- Require Gateway / Require WARP
Service-to-service: CrowdStrike, Microsoft (Intune), SentinelOne, Tanium,
  Uptycs, Kolide, Workspace ONE, custom provider
```
