# Jenkins LTS Upgrade Notes

Latest LTS 2.580.3 (25 November 2026); weekly 2.596. A new LTS baseline appears about every 12 weeks and only the current one gets point releases, so plan to move with it. Read every section between your version and the target.

## Java requirements

| Jenkins | Java for controller, agents, CLI | Notes |
|---|---|---|
| LTS 2.555.1+ (weekly: Java 17 ends after 2.544) | 21 or 25 | Java 21 planned end of support September 2027; Java 25 September 2029 |
| LTS 2.541.x | 17, 21, or 25 | 2.541.3 is the last Java 17 LTS |

Build JDKs are independent: builds may still use Java 8/11/17, but the agent process needs 21 or 25.

**CVE-2026-114938 ("Java4Shell")**: heap overflow in the OpenJDK Base64 intrinsic, x86-64 with AVX-512 VBMI only. Fixed in 17.0.21.1, 21.0.13.1, 25.0.5.1. Upgrade Java (or the image) and restart; until then add `-XX:-UseBASE64Intrinsics` to the controller JVM options.

## Changes per LTS line

| LTS | Released | Act on this |
|---|---|---|
| 2.580 | 30 Sep 2026 | bouncycastle-api, command-launcher, jdk-tool, jaxb, trilead-api, sshd, javax-activation-api, javax-mail-api, instance-identity no longer bundled in the WAR; offline instances must add them by hand. Upgrades directly from 1.577 or earlier must pre-install junit, mailer, matrix-auth, matrix-project, antisamy-markup-formatter |
| 2.568 | 8 Jul 2026 | Windows Server 2019 controller images dropped; 2.568.3 drops 2019 agent images (use 2022 or 2025) |
| 2.555 | 15 Apr 2026 | Java 21 or 25 required everywhere. Client IP removed from the CSRF crumb: delete `crumbIssuer` from JCasC or startup is cancelled. 2.555.2 changes the Windows MSI signing certificate |
| 2.541 | 21 Jan 2026 | CSP enforcement available, off by default. One RPM repository (`pkg.jenkins.io/rpm-stable/`) for Red Hat and openSUSE. New GPG key for DEB/RPM packages |
| 2.528 | 15 Oct 2025 | Debian images move to Debian 13. Upgrade Timestamper **before** core. `myViewsTabBar` JCasC entry deprecated |
| 2.516 | 23 Jul 2025 | Header redesign (update Customizable Header). New passwords in Jenkins' own user database limited to 72 bytes. `SameSite=Lax` cookies. Update Active Directory and Entra ID plugins first |
| 2.504 | 30 Apr 2025 | YUI removed from core; jCIFS and j-Interop removed (install agents and Windows services without DCOM) |
| 2.492 | 5 Feb 2025 | Agent protocol list no longer configurable: delete `agentProtocols` from JCasC |

JCasC stops startup on removed or deprecated keys. To warn instead while migrating:

```yaml
configuration-as-code:
  deprecated: warn
```

## Upgrade steps

1. Upgrade Java on agents and controller first (check with the Versions Node Monitors plugin).
2. Update all plugins, then back up `JENKINS_HOME` (keep `secrets/master.key` separately).
3. Test the target LTS in staging with the JCasC file.
4. Upgrade core, then update plugins again.

## Other status

- Blue Ocean: deprecated since July 2026, no further security or functional updates. Use Pipeline Graph View or Pipeline: Stage View.

## Sources

- https://www.jenkins.io/doc/upgrade-guide/
- https://www.jenkins.io/changelog-stable/
- https://www.jenkins.io/doc/book/platform-information/support-policy-java/
- https://www.jenkins.io/doc/book/blueocean/
- https://www.jenkins.io/blog/2026/11/18/mitigating-java4shell/
