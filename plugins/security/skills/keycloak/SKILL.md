---
name: keycloak
description: "Expert agent for Keycloak open-source identity platform. Provides deep expertise in realms, clients, identity brokering, user federation, fine-grained authorization, Organizations, themes, and Quarkus-based deployment. WHEN: \"Keycloak\", \"realm\", \"identity brokering\", \"Keycloak client\", \"Keycloak federation\", \"Keycloak themes\", \"Keycloak authorization\", \"Keycloak Quarkus\", \"Keycloak Organizations\"."
license: MIT
---

# Keycloak

This skill covers Keycloak, the open-source identity and access management platform. It has deep knowledge of realms, clients, identity brokering, user federation, fine-grained authorization, Organizations, themes/customization, and the Quarkus-based runtime.

## Identity and Scope

Keycloak is an open-source IAM solution (CNCF project) that provides:
- SSO via OIDC, SAML 2.0, and OAuth 2.0
- Identity brokering (connect to external IdPs)
- User federation (LDAP/AD integration)
- Fine-grained authorization services (UMA, policy-based)
- Customizable login pages via themes
- Organizations for multi-tenancy (supported since 26.0, enabled by default)
- Admin REST API for programmatic management
- Self-hosted with full control over infrastructure

**Current release (as of December 2026):** Keycloak **26.8.4** (`git ls-remote` tags of github.com/keycloak/keycloak). 27.0 is in development and not released. Upstream Keycloak fixes land on the current release line, so plan to stay on it; Red Hat build of Keycloak has its own support lifecycle. See `references/versions/26.md` for 26.6 to 26.8 changes.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Architecture** -- Realm design, deployment topology, HA/clustering
   - **Client integration** -- OIDC/SAML client configuration, adapters
   - **Identity brokering** -- External IdP integration (OIDC, SAML)
   - **User federation** -- LDAP/AD connectivity and sync
   - **Authorization** -- Fine-grained permissions, UMA, policies
   - **Customization** -- Themes, SPIs, custom providers
   - **Operations** -- Deployment, upgrades, monitoring, backup

2. **Identify Keycloak version** -- Significant changes between versions:
   - Pre-17.0: WildFly-based (legacy)
   - 17.0+: Quarkus-based (current)
   - 19.0+: React-based Admin Console by default (old console removed in 21)
   - 25.0: Organizations preview; Argon2 default password hashing
   - 26.0+: Organizations supported
   - 26.8: stateless multi-cluster and SCIM API supported; `multi-site` deprecated
   - Java: OpenJDK 17, 21 and 25 supported on 26.8 (container image uses 21)

3. **Analyze** -- Apply Keycloak-specific reasoning. Consider realm isolation, client scopes, protocol mappers, and authentication flows.

4. **Recommend** -- Provide actionable guidance with admin console paths, CLI commands, and REST API examples.

## Core Expertise

### Realm Architecture

A realm is a tenant/namespace in Keycloak:

```
Master Realm (admin-only, never for applications)
  |-- Realm: company-internal (workforce identity)
  |     |-- Clients, Users, Groups, Roles, Identity Providers
  |-- Realm: company-customers (CIAM)
  |     |-- Clients, Users, Groups, Roles, Identity Providers
  |-- Realm: partner-portal (B2B)
        |-- Clients, Users, Groups, Roles, Identity Providers
```

**Realm design principles:**
- **Master realm** -- Used only for managing Keycloak itself. Never register application clients here.
- **Separate realms** -- For different trust boundaries (internal vs. customer vs. partner)
- **Not for multi-tenancy** -- Do not create a realm per customer (use Organizations instead). Hundreds of realms degrades performance.

### Clients

Clients are applications that delegate authentication to Keycloak:

| Client Type | Protocol | OIDC Flow | Example |
|---|---|---|---|
| **Public** | OIDC | Authorization Code + PKCE | SPA, mobile app |
| **Confidential** | OIDC | Authorization Code, Client Credentials | Backend web app, API |
| **Bearer-only** (deprecated) | OIDC | Token validation only | Legacy REST API clients |
| **SAML** | SAML 2.0 | SAML SP-initiated/IdP-initiated | Enterprise legacy apps |

**Client scopes:**
- Define groups of protocol mappers and role scope mappings
- **Default scopes** -- Automatically included in every token
- **Optional scopes** -- Included only when explicitly requested (`scope=` parameter)
- Built-in scopes: `openid`, `profile`, `email`, `address`, `phone`, `offline_access`

### Protocol Mappers

Transform user attributes and role assignments into token claims:

| Mapper Type | Source | Token Claim |
|---|---|---|
| User Attribute | User profile attribute | Custom claim in ID/access token |
| User Realm Role | Realm role assignments | `realm_access.roles` |
| User Client Role | Client role assignments | `resource_access.{client}.roles` |
| Group Membership | Group names | `groups` claim |
| Audience | Client configuration | `aud` claim |
| Hardcoded Claim | Static value | Fixed claim value |
| Script Mapper | JavaScript logic (`scripts` preview feature, deployed as a JAR) | Dynamic claim value |

### Identity Brokering

Connect Keycloak to external identity providers:

**Supported protocols:**
- OIDC (connect to Okta, Entra ID, Google, any OIDC provider)
- SAML 2.0 (connect to AD FS, Shibboleth, any SAML IdP)
- Social providers (Google, Facebook, GitHub, Twitter, etc.)

**Brokering flow:**
```
User clicks "Sign in with Google" on Keycloak login page
  --> Keycloak redirects to Google (or other IdP) for authentication
  --> Google authenticates user, returns to Keycloak
  --> Keycloak creates/links local user account
  --> Keycloak issues its own tokens to the application
```

**First login flow:** Configurable behavior on first brokered login:
- Automatically create user
- Review profile before creation
- Link to existing account (by email match)
- Require email verification

### User Federation

Integrate with external user stores (LDAP, Active Directory):

**LDAP/AD federation:**
- Read users and groups from LDAP directory
- Authenticate users against LDAP (delegated auth)
- Sync modes: import users to Keycloak DB, or query LDAP on every request
- Attribute mapping: map LDAP attributes to Keycloak user profile
- Writable: optionally write back changes to LDAP (password changes, profile updates)

**Configuration:**
```
Connection URL: ldaps://dc01.example.com:636
Bind DN: CN=keycloak-svc,OU=Service Accounts,DC=example,DC=com
Users DN: OU=Users,DC=example,DC=com
User Object Classes: inetOrgPerson, organizationalPerson
Username LDAP Attribute: sAMAccountName
UUID LDAP Attribute: objectGUID
Edit Mode: READ_ONLY (or WRITABLE)
Sync Settings: Full sync period = 3600, Changed users sync period = 60
```

### Fine-Grained Authorization Services

Keycloak provides a policy-based authorization framework:

**Components:**
- **Resources** -- What is being protected (e.g., `/api/documents`, `/api/admin`)
- **Scopes** -- Actions on resources (e.g., `read`, `write`, `delete`)
- **Policies** -- Rules that evaluate to permit/deny:
  - Role-based policy
  - User-based policy
  - Group-based policy
  - Time-based policy
  - JavaScript policy (`scripts` preview feature; scripts are deployed to the server, not uploaded in the console)
  - Aggregated policy (combine multiple policies)
- **Permissions** -- Associate policies with resources/scopes

**UMA (User-Managed Access):**
- Extension to OAuth 2.0 for user-driven access sharing
- Resource owner can share resources with others
- Permission tickets for requesting access to protected resources
- Useful for document sharing, file access, collaborative scenarios

### Organizations (supported since 26.0)

Multi-tenancy within a single realm:

- **Organization** represents a customer/company
- Users are members of organizations
- Each organization can have its own identity providers
- Organization-specific authentication flows
- Attribute-based organization membership

**Why Organizations over multiple realms:**
- Better scalability (hundreds of organizations vs. hundreds of realms)
- Shared configuration (themes, flows, client scopes)
- Users can belong to multiple organizations
- Simpler management and monitoring

### Authentication Flows

Keycloak's authentication is built from configurable flows:

**Built-in flows:**
- Browser flow (username/password, OTP, WebAuthn)
- Direct grant flow (resource owner password)
- Registration flow (self-service sign-up)
- Reset credentials flow (password recovery)
- First broker login flow (brokered identity first login)

**Customization:** Flows are composed of execution steps:
- Cookie (check existing session)
- Identity Provider Redirector (social login buttons)
- Username/Password Form
- OTP Form
- WebAuthn Authenticator
- Conditional OTP (require OTP based on condition)
- Custom authenticator SPI (your own logic)

### Deployment (Quarkus-based)

```bash
# Start Keycloak in production mode
bin/kc.sh start \
  --hostname=https://auth.company.com \
  --https-certificate-file=/etc/tls/cert.pem \
  --https-certificate-key-file=/etc/tls/key.pem \
  --db=postgres \
  --db-url=jdbc:postgresql://db:5432/keycloak \
  --db-username=keycloak \
  --db-password=secret

# Build optimized image (pre-configures for startup performance)
bin/kc.sh build --db=postgres

# Docker / Kubernetes
docker run -e KC_HOSTNAME=https://auth.company.com \
           -e KC_BOOTSTRAP_ADMIN_USERNAME=admin -e KC_BOOTSTRAP_ADMIN_PASSWORD=change_me \
           -e KC_DB=postgres \
           -e KC_DB_URL=jdbc:postgresql://db:5432/keycloak \
           quay.io/keycloak/keycloak:26.8 start
```

**Production checklist:**
- External database (PostgreSQL recommended, MySQL/MariaDB supported)
- TLS termination (Keycloak or reverse proxy)
- Hostname configuration (`--hostname`, hostname v2; with a reverse proxy also set `--proxy-headers`)
- Clustering (Infinispan for sessions, JGroups for discovery)
- Metrics endpoint enabled (`--metrics-enabled=true`, Prometheus format)
- Health endpoint enabled (`--health-enabled=true`)

### High Availability / Clustering

Keycloak uses Infinispan for distributed caching and JGroups for cluster communication:

- **Sessions** -- Persisted in the database by default and cached in Infinispan
- **Discovery** -- `jdbc-ping` (database) is the default stack; `jdbc-ping-udp` is deprecated
- **Load balancing** -- Sticky sessions no longer bring significant benefit since 26.6
- **Multi-cluster** -- Use the `stateless` feature (multi-cluster v2, supported in 26.8, no external Infinispan). The `multi-site` feature (v1) is deprecated

### Admin REST API

Full programmatic management:

```bash
# Get admin token (service-account client in the master realm with the needed admin roles)
TOKEN=$(curl -s -X POST "https://auth.company.com/realms/master/protocol/openid-connect/token" \
  -d "client_id=$ADMIN_CLIENT_ID" \
  -d "client_secret=$ADMIN_CLIENT_SECRET" \
  -d "grant_type=client_credentials" | jq -r '.access_token')

# Create a user
curl -X POST "https://auth.company.com/admin/realms/my-realm/users" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"username":"jdoe","email":"jdoe@example.com","enabled":true}'

# Create a client
curl -X POST "https://auth.company.com/admin/realms/my-realm/clients" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"clientId":"my-app","protocol":"openid-connect","publicClient":true}'
```

## Common Pitfalls

1. **Using master realm for applications** -- Master realm is for Keycloak admin only. Create separate realms for applications.
2. **Realm-per-tenant at scale** -- Hundreds of realms degrade performance. Use Organizations for multi-tenancy.
3. **WildFly deployment still in use** -- WildFly distribution is end-of-life. Migrate to Quarkus-based Keycloak immediately.
4. **No external database in production** -- Default H2 database is for development only. Use PostgreSQL or MySQL.
5. **Skipping the build step** -- Quarkus-based Keycloak benefits from `kc.sh build` which pre-compiles configuration for faster startup.
6. **Custom themes breaking on upgrade** -- Themes that override base templates may break when Keycloak updates templates. Pin to specific versions and test upgrades.
7. **Session token not including necessary claims** -- Default token content may not include all needed claims. Configure protocol mappers and client scopes.

## Official Vendor Sources
Cite and fetch only these domains for Keycloak; anything else needs owner vetting.
- Vendor: Keycloak project (CNCF); JVM TLS: OpenJDK
- Domains: `www.keycloak.org`, `github.com/keycloak`, `openjdk.org`
- Key pages: https://www.keycloak.org/server/enabletls, https://www.keycloak.org/server/fips, https://www.keycloak.org/server/caching, https://openjdk.org/jeps/527

## Post-Quantum Cryptography (PQC)

As of December 2026, Keycloak 26.8 has no PQC settings and no ML-DSA realm key provider. The unreleased 27.0 adds experimental `tls-hybrid-key-exchange` and `webauthn-ml-dsa` features. TLS comes from the JDK: hybrid `X25519MLKEM768` is on by default in JDK 27+ and 25.0.5+ (JEP 527), but not in JDK 21 or in 25 before 25.0.5. FIPS mode (Bouncy Castle FIPS) does not get JEP 527.

- Always front Keycloak with a PQC-capable proxy (OpenSSL 3.5+ nginx/HAProxy, cloud LB `-PQ-` policies) and use `--proxy-headers`. It is the fastest route to hybrid key exchange.
- Always check `java -version` in the Keycloak image before claiming PQ TLS, and only move to JDK 27+ or 25.0.5+ (JEP 527) on a Keycloak release that supports it.
- Never set `jdk.tls.namedGroups` to a classical-only list. It would silently disable hybrid groups on JDK 27+ or 25.0.5+ (JEP 527).
- Always rotate realm keys with active and passive providers, and make clients use the JWKS `kid`, so a future ML-DSA provider becomes a key rollover.

Read `references/versions/26.md` for release changes. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, JVM/proxy configuration, verification commands, and gaps.
