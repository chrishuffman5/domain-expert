# Platform SSO Architecture Reference

Checked 2026-12-25. Latest macOS: 27.3.1. Schema facts come from Apple's `device-management` repository (release branch, commit 4247d80).

## Components

| Component | Role |
|---|---|
| IdP app with SSO app extension | Implements the Platform SSO protocol for that IdP |
| Extensible SSO configuration | `com.apple.extensiblesso` profile, or the declaration on macOS 27+ |
| Device management service | Delivers configuration and app |
| `AppSSOAgent`, `AppSSODaemon` | macOS processes that manage PSSO configuration and state |

Configuration essentials: `ExtensionIdentifier`, `TeamIdentifier` (required on macOS), `Type` = `Redirect`, `URLs` (IdP URL prefixes), and the `PlatformSSO` dictionary. `Type` = `Credential` (with `Realm` and `Hosts`) is for extensions such as Kerberos SSO, not Platform SSO.

## Registration

1. Configuration and IdP app arrive.
2. **Device registration:** macOS creates device signing and encryption keys; the IdP registers the public keys. `RegistrationToken` allows silent registration. Device attestation can be included (UDID and serial number only with `AllowDeviceIdentifiersInAttestation`, 15.4+).
3. **User registration:** the user signs in to the IdP; with `UserSecureEnclaveKey` a user key is registered.
4. The IdP issues tokens. A full login is required again after `LoginFrequency` (default 64,800 seconds, minimum 3,600).

`UseSharedDeviceKeys` shares the device keys across all users. It is required for on-demand accounts, authorization with IdP accounts, OpenID, guest mode and Setup Assistant registration.

## Kerberos

The IdP can return Kerberos TGTs in the Platform SSO token response. Entra returns a cloud TGT and an on-premises TGT; the Kerberos SSO extension uses them when `usePlatformSSOTGT` is true. `app-sso platform -s` lists imported tickets.

## Setup Assistant Registration (macOS 26+)

Order of events with Automated Device Enrollment:

1. The Mac reports `MDM_CAN_REQUEST_PSSO_CONFIG` in its machine info.
2. The management service answers 403 with error code `com.apple.psso.required`, containing `ProfileURL`, a `Package` (`ManifestURL` of the IdP app) and `AuthURL`.
3. The Mac installs the profile and app, authenticates the user through `AuthURL`, then continues enrollment.

Required: `EnableRegistrationDuringSetup` = true and `UseSharedDeviceKeys` = true. `EnableCreateFirstUserDuringSetup` (default true) creates the first account from Platform SSO; `NewUserAuthenticationMethods` sets its method. The management service and the IdP must both support the flow. Entra does not support smart card authentication inside Setup Assistant.

## Shared Macs

- **On-demand accounts (14+):** `EnableCreateUserAtLogin` with shared device keys; map claims with `TokenToUserMapping`. `NewUserAuthorizationMode`: `Standard`, `Admin`, `Groups`, `Temporary`.
- **Authorization with IdP accounts:** `EnableAuthorization`, `AdministratorGroups`, `AdditionalGroups`, `AuthorizationGroups`.
- **Authenticated Guest Mode (26+):** temporary accounts without user registration. `TemporarySessionQuickLogin` speeds up high-turnover use by erasing only selected locations between sessions (full erase every eight hours). FileVault support needs macOS 27.

## Tap to Login (macOS 26+)

The user authenticates with an access key, a pass stored in Apple Wallet.

| Key in `PlatformSSO` | Purpose |
|---|---|
| `NewUserAuthenticationMethods` contains `AccessKey` | Enables access key sign-in for new accounts |
| `AccessKeyReaderGroupIdentifier` | Must match the configured access key (required) |
| `AccessKeyTerminalIdentityUUID` | Identity payload (PKCS12, ACME, SCEP) used as the terminal identity (required) |
| `AccessKeyReaderIssuerCertificateUUID` (26.2+) | Elliptic curve issuer certificate of the terminal identity (required) |
| `AllowAccessKeyExpressMode` | Use the key without authenticating first |

Confirm NFC reader hardware and IdP support with the vendors before planning a rollout.

## OpenID (macOS 27+)

Set `AuthenticationMethod` = `OpenID` with shared device keys and `WebLoginURLAllowList` (allowed hosts for the login web view; required). `AllowWebLoginPasswordSync` syncs the password typed during web login to the local account. The IdP extension must support the method.

## Declarative Configuration (macOS 27+)

`com.apple.configuration.extensible-sso` replaces the flat `PlatformSSO` keys with groups. It identifies the extension by `ExtensionComposedIdentifier`, formatted `bundle-id (TEAMID)`.

| Profile key | Declaration location in `PlatformSSO` |
|---|---|
| `AccountDisplayName`, `SynchronizeProfilePicture` | `Account.DisplayName`, `Account.SynchronizeProfilePicture` |
| `EnableCreateUserAtLogin`, `EnableCreateFirstUserDuringSetup`, `EnableRegistrationDuringSetup`, new-user keys | `UserCreation.*` (`EnableAtLogin`, `EnableFirstUserDuringSetup`, ...) |
| `EnableAuthorization`, group keys | `Authorization.*` (`EnableIdentityProviderAccounts`, ...) |
| `AccessKey*` | `AccessKey.*`; certificates are asset references |
| `FileVaultPolicy`, `LoginPolicy`, `UnlockPolicy`, grace periods | `Policies.FileVault`, `Policies.Login`, `Policies.Unlock`, ... |
| `WebLoginURLAllowList`, `AllowWebLoginPasswordSync` | `WebAuthentication.URLAllowList`, `WebAuthentication.AllowPasswordSync` |

## Sources

- https://github.com/apple/device-management (`mdm/profiles/com.apple.extensiblesso.yaml`, `declarative/declarations/configurations/extensible-sso.yaml`, `mdm/errors/psso.required.yaml`, `other/machineinfo.yaml`)
- https://support.apple.com/guide/deployment/platform-sso-for-mac-dep7bbb05313/web
- https://learn.microsoft.com/en-us/entra/identity/devices/macos-platform-sso-architecture
- https://learn.microsoft.com/en-us/entra/identity/devices/macos-psso
