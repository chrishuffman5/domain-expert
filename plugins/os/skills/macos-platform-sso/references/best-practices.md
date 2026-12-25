# Platform SSO Best Practices Reference

Checked 2026-12-25 against Apple's schema and the Entra and Okta documentation.

## Profile Example

Password method with policies (macOS 15+), Entra identifiers:

```xml
<key>ExtensionIdentifier</key>
<string>com.microsoft.CompanyPortalMac.ssoextension</string>
<key>TeamIdentifier</key>
<string>UBF8T346G9</string>
<key>Type</key>
<string>Redirect</string>
<key>ScreenLockedBehavior</key>
<string>DoNotHandle</string>
<key>URLs</key>
<array>
  <string>https://login.microsoftonline.com</string>
  <string>https://login.microsoft.com</string>
  <string>https://sts.windows.net</string>
</array>
<key>PlatformSSO</key>
<dict>
  <key>AuthenticationMethod</key>
  <string>Password</string>
  <key>UseSharedDeviceKeys</key>
  <true/>
  <key>LoginPolicy</key>
  <array>
    <string>RequireAuthentication</string>
    <string>AllowOfflineGracePeriod</string>
    <string>AllowAuthenticationGracePeriod</string>
  </array>
  <key>OfflineGracePeriod</key>
  <integer>86400</integer>
  <key>AuthenticationGracePeriod</key>
  <integer>86400</integer>
  <key>NonPlatformSSOAccounts</key>
  <array>
    <string>breakglassadmin</string>
  </array>
</dict>
```

Grace values are examples. Size `OfflineGracePeriod` to the longest offline period users must survive. Add `FileVaultPolicy` and `UnlockPolicy` the same way. Sovereign-cloud tenants need the extra Entra URLs in Microsoft's integration guide.

## Policy Rules

- Require macOS 15+. `FileVaultPolicy` applies to Apple silicon.
- `OfflineGracePeriod` is required with `AllowOfflineGracePeriod`; `AuthenticationGracePeriod` with `AllowAuthenticationGracePeriod`.
- `AttemptAuthentication`, `RequireAuthentication`: `Password` method only.
- `AllowOfflineGracePeriod` also works with `OpenID`.
- `AllowTouchIDOrWatchForUnlock`: unlock only, with `RequireAuthentication`.
- FileVault unlock needs the IdP reachable without VPN, network relay or 802.1X for web authentication, guest mode and login policies.
- Keep a personal recovery key escrowed. In recoveryOS, `security platformsso bypass-login-policy` lifts login policies for 12 hours or until a successful IdP sign-in.

## Rollout

1. Deploy the IdP app, then the configuration, to a pilot group.
2. Start with `AttemptAuthentication`, then move to `RequireAuthentication`.
3. Check registration with `app-sso platform -s`.
4. For new Macs on macOS 26+, consider Setup Assistant registration (`architecture.md`).

## Microsoft Entra ID

- Company Portal 5.2404.0 or later, installed before users are targeted. macOS 14+ recommended (13 is supported).
- Users need permission to register and join devices.
- Enable shared device keys from the start to avoid re-registration later.
- Set `ScreenLockedBehavior` to `DoNotHandle`.
- Methods: password, Secure Enclave key (Platform Credential), smart card.
- `enable_se_key_biometric_policy` = true in `ExtensionData` requires Touch ID for the Secure Enclave key (macOS 14.6+, Company Portal 2504+). Enabling it later forces re-registration.
- `custom_tgt_setting` (Company Portal 2508+): 0 both TGTs, 1 on-premises, 2 cloud, 3 none.
- Exclude the Entra sign-in and device registration URLs from TLS inspection.
- Shared Macs: enroll without user affinity; Conditional Access is not supported on macOS devices shared by multiple users.
- Intune supports Setup Assistant registration with `EnableRegistrationDuringSetup`.

## Okta

- macOS 15 or later for Okta's Platform SSO (Desktop Password Sync) setup.
- Extension `com.okta.mobile.auth-service-extension`, team `B7F62B65BN`, `Type` = `Redirect`.
- URLs are your org's `/device-access/api/v1/nonce`, `/oauth2/v1/token` and `/v1/auth/device-sign` endpoints; add the associated domain `authsrv:<org>.okta.com`.
- Okta Verify also needs managed app configuration (`OktaVerify.OrgUrl`, `OktaVerify.PasswordSyncClientID`, ...). Follow the guide for your MDM.
- Setup Assistant registration ("Simplified Setup") needs macOS 26+ and Okta Verify 9.52+; the SSO profile sets `PlatformSSO.ProtocolVersion` 2.0.

## Federation and Managed Apple Accounts

Federating Apple Business or Apple School Manager with the IdP, and directory sync, are separate from Platform SSO and not required for it. Use the `macos-mdm-deployment` skill.

## Sources

- https://github.com/apple/device-management (`mdm/profiles/com.apple.extensiblesso.yaml`)
- https://support.apple.com/guide/deployment/platform-sso-for-mac-dep7bbb05313/web
- https://learn.microsoft.com/en-us/entra/identity/devices/macos-psso
- https://learn.microsoft.com/en-us/entra/identity/devices/macos-psso-integration-guide
- https://learn.microsoft.com/en-us/entra/identity/devices/troubleshoot-macos-platform-single-sign-on-extension
- https://help.okta.com/oie/en-us/content/topics/oda/macos-pw-sync/configure-macos-psso-generic.htm
- https://help.okta.com/oie/en-us/content/topics/oda/macos-pw-sync/configure-macos-psso-jamf.htm
