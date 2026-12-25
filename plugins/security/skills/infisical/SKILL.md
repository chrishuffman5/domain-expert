---
name: infisical
description: "Expert agent for Infisical open-source secrets manager. Covers self-hosted and cloud deployments, dynamic secrets, internal PKI, secret rotation, RBAC, Kubernetes operator, Terraform provider, and CLI. WHEN: \"Infisical\", \"Infisical self-hosted\", \"Infisical operator\", \"Infisical dynamic secrets\", \"Infisical PKI\", \"Infisical CLI\", \"infisical run\", \"Infisical secret rotation\"."
license: MIT
---

# Infisical

This skill covers Infisical, the open-source secrets management platform. It has deep knowledge of Infisical's architecture, self-hosted deployment, dynamic secrets, PKI capabilities, Kubernetes integration, and developer tooling.

## Current Releases (as of December 2026)

Platform v0.167.31 (images tagged `infisical/infisical:vX.Y.Z`), CLI 0.46.4, Kubernetes operator chart 0.11.22, Terraform provider 0.20.37. The self-hosted backend needs PostgreSQL and Redis. The `v1beta1` operator CRDs are current; `v1alpha1` (including `InfisicalSecret`) is deprecated.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Self-hosted deployment** — Docker Compose, Kubernetes Helm, requirements
   - **Secret management** — Projects, environments, folders, secrets CRUD
   - **Dynamic secrets** — Database credentials, cloud credentials configuration
   - **Secret rotation** — Rotation strategies and configuration
   - **PKI** — Internal CA setup and certificate issuance
   - **Kubernetes** — Operator and CSI driver patterns
   - **CI/CD** — GitHub Actions, GitLab, CircleCI integration
   - **Access control** — RBAC, machine identities, service tokens

2. **Identify deployment model** — Infisical Cloud vs. self-hosted.

3. **Identify feature tier** — Code outside `ee/` directories is MIT. A self-hosted instance without a license includes users, projects, secret versioning, most secret syncs, built-in roles, PAM, Agent Vault, and certificate management with one CA. Dynamic secrets, secret rotation, point-in-time recovery, custom roles, approval workflows, SAML/OIDC SSO, LDAP, SCIM, audit logs, gateways, external KMS/HSM, and KMIP require a license.

## Core Concepts

### Organization Hierarchy

```
Organization
└── Project (e.g., "backend-api", "infra")
    └── Environment (development, staging, production, custom)
        └── Folder (optional, for organization)
            └── Secret (KEY=VALUE, encrypted)
```

### Encryption Model

- Current projects use Infisical KMS encryption: secrets are encrypted at rest server-side with AES-256-GCM under project keys managed by Infisical's KMS (root `ENCRYPTION_KEY` or an external KMS/HSM when self-hosted)
- Legacy projects created before the KMS migration still use the original end-to-end scheme, where project keys are wrapped with users' X25519 public keys (classical, not post-quantum); Infisical is migrating these to KMS encryption
- Self-hosted: you control the root encryption key and the TLS termination in front of Infisical

## CLI

```bash
# Install
npm install -g @infisical/cli
# Or via brew
brew install infisical/get-cli/infisical

# Login (cloud)
infisical login

# Initialize project (creates .infisical.json)
infisical init

# Run command with secrets injected
infisical run -- node server.js
infisical run -- python app.py

# Run with specific environment
infisical run --env staging -- node server.js

# Export secrets
# (`infisical export` is the older name and still works)
infisical secrets-manager secrets export --format dotenv > .env
infisical secrets-manager secrets export --format json > secrets.json
infisical secrets-manager secrets export --format yaml > secrets.yaml

# Get a specific secret
infisical secrets get DB_PASSWORD

# Set a secret
infisical secrets set DB_PASSWORD=newpassword

# Delete a secret
infisical secrets delete DB_PASSWORD
```

## Machine Identities

Machine identities replace service tokens for application authentication. They use Universal Auth (client credentials) or platform-specific auth (AWS IAM, GCP, Kubernetes).

Create the identity, its Universal Auth client ID and client secret, and its project role in the dashboard or through the API.

```bash
# Authenticate (application side)
curl -X POST https://app.infisical.com/api/v1/auth/universal-auth/login \
    -H "Content-Type: application/json" \
    -d '{"clientId":"...","clientSecret":"..."}'
# Returns: accessToken (short-lived JWT)

# Or with the CLI
export INFISICAL_TOKEN=$(infisical login --method=universal-auth \
    --client-id=<client-id> --client-secret=<client-secret> --silent --plain)

# Use the access token to read secrets
curl -H "Authorization: Bearer <accessToken>" \
    "https://app.infisical.com/api/v4/secrets?projectId=<project-id>&environment=production"
```

### Kubernetes Native Auth

Attach Kubernetes Auth to the identity (dashboard or API) and restrict it to the allowed namespaces and service account names. Pods then authenticate with a service account token, with no static credential.

## Dynamic Secrets

Infisical supports on-demand credential generation with TTLs. Available for:
- PostgreSQL, MySQL, Microsoft SQL Server, Oracle DB
- AWS IAM, GCP, Azure
- Cassandra, MongoDB, Redis

```bash
# Configure dynamic secret for PostgreSQL
# Via dashboard: Project → Dynamic Secrets → New → PostgreSQL

# Or via API
curl -X POST https://app.infisical.com/api/v1/dynamic-secrets \
    -H "Authorization: Bearer <token>" \
    -H "Content-Type: application/json" \
    -d '{
        "projectSlug": "backend-api",
        "environmentSlug": "production",
        "name": "postgres-dynamic",
        "provider": {
          "type": "sql-database",
          "inputs": {
            "client": "postgres",
            "host": "db.example.com",
            "port": 5432,
            "database": "mydb",
            "username": "vault_admin",
            "password": "vault_pass",
            "creationStatement": "CREATE ROLE \"{{username}}\" WITH LOGIN PASSWORD '\''{{password}}'\'' VALID UNTIL '\''{{expiration}}'\''; GRANT SELECT ON ALL TABLES IN SCHEMA public TO \"{{username}}\";",
            "revocationStatement": "REVOKE ALL ON ALL TABLES IN SCHEMA public FROM \"{{username}}\"; DROP ROLE IF EXISTS \"{{username}}\";"
          }
        },
        "defaultTTL": "1h",
        "maxTTL": "24h"
    }'

# Lease a dynamic secret (generate credentials)
curl -X POST https://app.infisical.com/api/v1/dynamic-secrets/leases \
    -H "Authorization: Bearer <token>" \
    -d '{"dynamicSecretName":"postgres-dynamic","projectSlug":"backend-api","environmentSlug":"production","ttl":"2h"}'
# Returns: username, password, leaseId

# Revoke early
curl -X DELETE https://app.infisical.com/api/v1/dynamic-secrets/leases/<leaseId> \
    -H "Authorization: Bearer <token>"
```

## Secret Rotation

Built-in rotation covers database credentials (PostgreSQL, MySQL, MSSQL, Oracle, MongoDB, Redis, ClickHouse), cloud keys (AWS IAM, Azure client secret, GCP service account), SaaS API keys, LDAP passwords, and local Unix/Windows accounts. Self-hosted instances need a license.

Configure it under the project's Secret Rotation settings. Most providers use dual-phase rotation: the previous credential set stays valid until the next rotation, so consumers have time to pick up the new one. Providers limited to single-phase rotation invalidate the old credential immediately; rotate those manually in a maintenance window.

## Kubernetes Operator

```bash
# Install via Helm
helm repo add infisical-helm-charts https://dl.cloudsmith.io/public/infisical/helm-charts/helm/charts/
helm install infisical-secrets-operator infisical-helm-charts/secrets-operator \
    --namespace infisical \
    --create-namespace
```

```yaml
apiVersion: secrets.infisical.com/v1beta1
kind: InfisicalConnection
metadata:
  name: infisical-connection
  namespace: production
spec:
  address: https://app.infisical.com
---
apiVersion: secrets.infisical.com/v1beta1
kind: InfisicalAuth
metadata:
  name: infisical-auth
  namespace: production
spec:
  infisicalConnectionRef:
    name: infisical-connection
    namespace: production
  method: universal
  universal:
    clientIdRef:
      name: universal-auth-credentials
      namespace: production
      key: clientId
    clientSecretRef:
      name: universal-auth-credentials
      namespace: production
      key: clientSecret
---
apiVersion: secrets.infisical.com/v1beta1
kind: InfisicalStaticSecret
metadata:
  name: myapp-secrets
  namespace: production
spec:
  infisicalAuthRef:
    name: infisical-auth
    namespace: production
  syncOptions:
    refreshInterval: 60s
  sources:
    - projectId: <project-id>
      environmentSlug: production
      secretPath: /
  targets:
    - name: myapp-k8s-secret
      namespace: production
      kind: Secret
      creationPolicy: Orphan  # or Owner (deletes the Secret with the resource)
```

### Auto-Restart on Secret Change

Annotate a Deployment, StatefulSet, or DaemonSet that consumes the managed Secret:

```yaml
metadata:
  annotations:
    secrets.infisical.com/auto-reload: "true"
```

## Internal PKI

Infisical includes a built-in Certificate Authority for internal services:

```bash
# Create the CA and a certificate profile in Certificate Manager (dashboard or API)

# Issue a certificate against a profile
curl -X POST https://app.infisical.com/api/v1/cert-manager/certificates \
    -H "Authorization: Bearer <token>" \
    -H "Content-Type: application/json" \
    -d '{
        "profileId": "<certificate-profile-id>",
        "attributes": {
          "commonName": "api.internal.example.com",
          "ttl": "30d",
          "keyAlgorithm": "RSA_2048",
          "altNames": [{ "type": "DNS", "value": "api.internal.example.com" }]
        }
      }'
# Returns: certificate, certificateChain, privateKey, serialNumber
```

Certificate profiles and policies constrain what can be issued, similar to Vault PKI roles.

## Terraform Provider

```hcl
terraform {
  required_providers {
    infisical = {
      source  = "infisical/infisical"
      version = "~> 0.20"
    }
  }
}

provider "infisical" {
  host = "https://app.infisical.com"  # or self-hosted URL
  auth = {
    universal = {
      client_id     = var.infisical_client_id
      client_secret = var.infisical_client_secret
    }
  }
}

# Ephemeral read: not saved in plan or state
ephemeral "infisical_secret" "db_password" {
  name         = "DB_PASSWORD"
  env_slug     = "prod"
  workspace_id = "<project-id>"
  folder_path  = "/"
}

resource "aws_db_instance" "main" {
  # ...
  password_wo         = ephemeral.infisical_secret.db_password.value
  password_wo_version = 1
}
```

The `infisical_secrets` data source also works, but its values are stored in Terraform state in plain text.

## Self-Hosted Deployment

### Docker Compose

Use the vendor's `docker-compose.prod.yml` and `.env.example` from the repository (backend, PostgreSQL, Redis). Pin the image tag instead of `latest`. Required variables:

```bash
ENCRYPTION_KEY=$(openssl rand -base64 32)   # 256-bit format needs v0.167.18+; never change it in place on an existing install
AUTH_SECRET=$(openssl rand -base64 32)
DB_CONNECTION_URI=postgresql://<user>:<password>@<host>:5432/infisical
REDIS_URL=redis://<host>:6379
SITE_URL=https://infisical.example.com
```

### Kubernetes Helm

```bash
helm repo add infisical-helm-charts https://dl.cloudsmith.io/public/infisical/helm-charts/helm/charts/

kubectl create secret generic infisical-secrets --namespace infisical \
    --from-literal=AUTH_SECRET="$(openssl rand -base64 32)" \
    --from-literal=ENCRYPTION_KEY="$(openssl rand -base64 32)" \
    --from-literal=SITE_URL="https://infisical.example.com"

helm upgrade --install infisical infisical-helm-charts/infisical-standalone \
    --namespace infisical \
    --values values.yaml
```

The chart runs in-cluster PostgreSQL and Redis by default, for testing only. In production add `DB_CONNECTION_URI` and `REDIS_URL` to the secret and set `postgresql.enabled: false` and `redis.enabled: false`. Store `ENCRYPTION_KEY` outside the cluster.

## RBAC

Infisical uses role-based access control at both organization and project levels:

**Organization roles** (built-in):
- Admin, Member, No Access

**Project roles** (built-in):
- Admin, Member, Viewer, No Access, plus custom roles with granular permissions (paid plan or license)

**Custom role permissions** (project level):
```
Permissions:
  secrets: read, write, delete
  secret-folders: read, write, delete
  secret-imports: read, write, delete
  integrations: read, write, delete
  environments: read, write, delete
  members: read, write
  settings: read, write
  identity-memberships: read, write
  service-tokens: read, write
```

## SDK Integration (Node.js example)

```typescript
import { InfisicalSDK } from "@infisical/sdk";  // 5.x, Node.js 20+

const client = new InfisicalSDK();  // pass { siteUrl } for EU or self-hosted

await client.auth().universalAuth.login({
  clientId: process.env.INFISICAL_CLIENT_ID!,
  clientSecret: process.env.INFISICAL_CLIENT_SECRET!,
});

// Get a single secret
const dbPassword = await client.secrets().getSecret({
  secretName: "DB_PASSWORD",
  projectId: "project-id",
  environment: "production",
});

// Get all secrets
const allSecrets = await client.secrets().listSecrets({
  projectId: "project-id",
  environment: "production",
});
```

## Official Vendor Sources
Cite and fetch only these domains for Infisical; anything else needs owner vetting.
- Vendor: Infisical
- Domains: `infisical.com`, `github.com/Infisical`
- Key pages: https://infisical.com/docs/internals/security , https://infisical.com/docs/internals/post-quantum , https://infisical.com/docs/self-hosting/guides/production-hardening , https://infisical.com/docs/documentation/platform/pki/reference/pqc-algorithms

## Post-Quantum Cryptography (PQC)

As of 2026-12, Infisical encrypts data at rest with AES-256-GCM (quantum-resistant). Infisical Cloud (US/EU) and dedicated instances offer hybrid `X25519MLKEM768` TLS, and so does the Infisical CLI. Certificate Manager CAs/certificates and KMS sign/verify keys support ML-DSA-44/65/87 on the Enterprise plan. Legacy E2E projects (X25519-wrapped project keys) are not post-quantum.

- Always configure the load balancer or ingress in front of self-hosted Infisical to offer `X25519MLKEM768` (ALB policy `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`, or NGINX on OpenSSL 3.5+). Infisical itself does not terminate PQ TLS there.
- Always use a full 256-bit `ENCRYPTION_KEY` on self-hosted instances. Infisical warns that a key generated with `openssl rand -hex 16` has only 128 bits of entropy; follow its "rotating the encryption key" guide.
- Migrate legacy E2E projects to KMS encryption. Their X25519 key wrapping is harvest-now-decrypt-later exposed.
- Issue ML-DSA CAs as a parallel hierarchy, and only for relying parties that can verify ML-DSA (for example OpenSSL 3.5+). ML-DSA certificates cannot carry `keyEncipherment`/`keyAgreement`.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources, and `references/pqc-security.md` for the exposure inventory, ingress configuration, ML-DSA CA/KMS usage, verification commands, and gaps.
