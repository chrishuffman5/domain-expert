---
name: pulumi
description: "Covers Pulumi IaC platform: infrastructure as code using general-purpose languages (TypeScript, Python, Go, C#, Java), Pulumi Cloud, stack management, state backends, and component resources. WHEN: \"Pulumi\", \"pulumi up\", \"pulumi stack\", \"Pulumi Cloud\", \"Pulumi ESC\", \"infrastructure in TypeScript\", \"infrastructure in Python\", \"ComponentResource\", \"pulumi.Output\"."
license: MIT
---

# Pulumi Technology Expert

This skill covers Pulumi 3.x (latest CLI/SDK 3.283.0, 23 December 2026). Pulumi is an infrastructure as code platform that uses general-purpose programming languages (TypeScript/JavaScript, Python, Go, .NET, Java), plus YAML and HCL.

For foundational IaC concepts (state, drift, idempotency), refer to the parent IaC agent.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **Architecture** -- Load `references/architecture.md`
   - **Best practices** -- Load `references/best-practices.md`
   - **Language-specific** -- Identify which SDK language (TypeScript, Python, Go, C#, Java) and tailor examples accordingly

2. **Identify language** -- Ask which language the user is working in if not obvious. Pulumi code looks fundamentally different across languages.

3. **Load context** -- Read the relevant reference file.

4. **Recommend** -- Provide code examples in the user's language with explanations.

## Core Architecture

### How Pulumi Works

```
┌──────────────────┐     ┌──────────────────┐
│  Pulumi Program  │     │  Pulumi Engine    │
│  (TypeScript,    │────▶│                  │
│   Python, Go,    │     │  - Resource graph │
│   C#, Java)      │     │  - Diff engine   │
└──────────────────┘     │  - Step generator │
                          └──────┬───────────┘
                                 │
                    ┌────────────┼────────────┐
                    │            │            │
             ┌──────▼──────┐ ┌──▼──────┐ ┌───▼─────┐
             │  Provider   │ │Provider │ │Provider │
             │  AWS        │ │ Azure   │ │ K8s     │
             └──────┬──────┘ └────┬────┘ └────┬────┘
                    │            │           │
               Cloud APIs    Cloud APIs   K8s API
```

1. **Program execution** -- Pulumi runs your code (TypeScript, Python, etc.) to declare desired resources
2. **Resource registration** -- Each `new Resource(...)` call registers a resource with the Pulumi engine
3. **Diff** -- Engine compares declared resources against the current state
4. **Deploy** -- Engine calls provider CRUD operations to reconcile

### Language SDKs

| Language | Package | Requirement |
|---|---|---|
| TypeScript/JavaScript | `@pulumi/pulumi` | Node.js 22+ (`runtime: nodejs`); Bun is also a runtime (`runtime: bun`, 3.227.0+; no dynamic providers or function serialization) |
| Python | `pulumi` | Python 3.10+ |
| Go | `github.com/pulumi/pulumi/sdk/v3` | The SDK `go.mod` requires Go 1.26.6 (at 3.283.0) |
| .NET (C#, F#, VB) | `Pulumi` | A supported .NET release (tested on 8, 9, 10) |
| Java | `com.pulumi:pulumi` | Java 11+ |
| YAML | Built in | N/A |
| HCL | Language plugin (`runtime: hcl`) | Pulumi CLI 3.256.0+ |

### Provider Versions

Provider packages version independently of the CLI. Pin the major and read its migration guide before crossing one.

| Package | Latest (December 2026) | Current major released |
|---|---|---|
| `@pulumi/aws` | 7.58.0 | 7.0.0, July 2025 |
| `@pulumi/azure-native` | 3.32.2 | 3.0.0, April 2025 |
| `@pulumi/gcp` | 10.6.0 | 10.0.0, October 2026 |
| `@pulumi/kubernetes` | 4.35.2 | 4.0.0, July 2023 |

### Stacks

A stack is an instance of a Pulumi program with its own configuration and state:

```bash
# Create stacks per environment
pulumi stack init dev
pulumi stack init staging
pulumi stack init production

# Switch stacks
pulumi stack select production

# Stack-specific configuration
pulumi config set aws:region us-east-1
pulumi config set --secret dbPassword SuperSecret123
```

## Key Concepts

### Resources

```typescript
// TypeScript example
import * as aws from "@pulumi/aws";

// Create a resource
const bucket = new aws.s3.Bucket("my-bucket", {
    tags: { Environment: "production" },
});

// Export outputs
export const bucketName = bucket.id;
export const bucketArn = bucket.arn;
```

```python
# Python example
import pulumi
import pulumi_aws as aws

bucket = aws.s3.Bucket("my-bucket",
    tags={"Environment": "production"},
)

pulumi.export("bucket_name", bucket.id)
pulumi.export("bucket_arn", bucket.arn)
```

### Outputs and Inputs

Pulumi uses `Output<T>` to represent values that are resolved asynchronously (after resource creation):

```typescript
// Outputs are resolved after the resource is created
const bucket = new aws.s3.Bucket("my-bucket");

// Use .apply() to transform outputs
const bucketUrl = bucket.id.apply(id => `https://${id}.s3.amazonaws.com`);

// Use pulumi.interpolate for string interpolation with outputs
const greeting = pulumi.interpolate`Bucket: ${bucket.id}`;

// Pass outputs straight into inputs; do not create resources inside apply()
// (they can be missing from `pulumi preview`)
const index = new aws.s3.BucketObject("index", {
    bucket: bucket.id,
    key: "index.html",
    content: "<h1>Hello</h1>",
});
```

### Component Resources

Reusable abstractions that group multiple resources:

```typescript
class VpcComponent extends pulumi.ComponentResource {
    public readonly vpcId: pulumi.Output<string>;
    public readonly subnetIds: pulumi.Output<string>[];

    constructor(name: string, args: VpcArgs, opts?: pulumi.ComponentResourceOptions) {
        super("custom:networking:Vpc", name, {}, opts);

        const vpc = new aws.ec2.Vpc(`${name}-vpc`, {
            cidrBlock: args.cidrBlock,
        }, { parent: this });

        this.vpcId = vpc.id;
        // ... create subnets, route tables, etc.

        this.registerOutputs({
            vpcId: this.vpcId,
        });
    }
}

// Use the component
const network = new VpcComponent("prod", {
    cidrBlock: "10.0.0.0/16",
});
```

### Configuration and Secrets

```typescript
const config = new pulumi.Config();

// Plain config
const region = new pulumi.Config("aws").require("region");  // other namespaces need their own Config
const instanceCount = config.requireNumber("instanceCount");

// Secret config (encrypted in state)
const dbPassword = config.requireSecret("dbPassword");
```

```bash
# Set configuration
pulumi config set instanceCount 3
pulumi config set --secret dbPassword MySecret123

# Configuration stored in Pulumi.<stack>.yaml
```

## State Management

### Backends

| Backend | Command | Use Case |
|---|---|---|
| **Pulumi Cloud** | Default | Managed state, secrets, RBAC, CI/CD integration |
| **S3** | `pulumi login s3://bucket` | Self-hosted, AWS |
| **Azure Blob** | `pulumi login azblob://container` | Self-hosted, Azure |
| **GCS** | `pulumi login gs://bucket` | Self-hosted, GCP |
| **PostgreSQL** | `pulumi login postgres://user:pass@host:port/db` | Self-hosted database |
| **Local** | `pulumi login --local` | Development only |

Self-managed (DIY) backends default to the `passphrase` secrets provider.

### State Operations

```bash
# Export state
pulumi stack export > state.json

# Import state (after manual editing)
pulumi stack import < state.json

# Refresh (detect drift)
pulumi refresh

# Delete a resource from state without destroying
pulumi state delete <urn>

# Unprotect a resource (remove deletion protection)
pulumi state unprotect <urn>
```

## CLI Reference

```bash
# Core workflow
pulumi new aws-typescript     # Create new project from template
pulumi up                     # Preview and deploy
pulumi preview                # Preview only (no changes)
pulumi destroy                # Destroy all resources
pulumi refresh                # Detect drift

# Stack management
pulumi stack ls                # List stacks
pulumi stack select <name>     # Switch stacks
pulumi stack output            # Show stack outputs
pulumi stack rm <name>         # Delete stack

# Configuration
pulumi config set <key> <value>
pulumi config set --secret <key> <value>
pulumi config get <key>

# Import existing resources
pulumi import aws:s3/bucket:Bucket my-bucket my-existing-bucket-name
```

## Official Vendor Sources
Cite and fetch only these domains for Pulumi; anything else needs owner vetting.
- Vendor: Pulumi
- Domains: `www.pulumi.com`, `github.com/pulumi`
- Key pages: https://www.pulumi.com/docs/iac/concepts/secrets/, https://www.pulumi.com/docs/iac/cli/commands/pulumi_stack_change-secrets-provider/

## Post-Quantum Cryptography (PQC)

As of 2026-12, Pulumi has no PQC setting. The engine and providers are Go binaries (hybrid `X25519MLKEM768` by default with Go 1.24+ and a `go.mod` `go` line >= 1.24), while your program's language runtime decides PQC for any calls it makes itself (Node 22.20+/24.9+ bundle OpenSSL 3.5; Python needs OpenSSL 3.5+; Java on JDK 27+ or 25.0.5+ (JEP 527); .NET 10). Secrets in state are encrypted per stack by the secrets provider (service-managed, passphrase, or a cloud KMS); state crossing the network is a harvest-now-decrypt-later target.

- Always use a cloud KMS secrets provider (`awskms://`, `gcpkms://`) or the Pulumi Cloud default for production stacks; AWS KMS and Google Cloud KMS endpoints accept hybrid ML-KEM TLS. Azure Key Vault has no PQC key types.
- Keep language runtimes current per the list above; a Go program needs `go 1.24`+ in its own `go.mod`.
- Opt in to PQ TLS policies (for example ALB/NLB `ELBSecurityPolicy-TLS13-*-PQ-2025-09`) in the resources you declare; defaults are classical.
- Never generate long-lived private keys in program code that lands in state; prefer KMS-held keys.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` — Engine internals, provider system, resource lifecycle, Output/Input model, deployment engine, Pulumi Cloud architecture
- `references/best-practices.md` — Project organization, component design, testing, CI/CD integration, secret management, multi-stack patterns
- `references/diagnostics.md` — Common errors (Output resolution, provider auth, state conflicts), debugging techniques, migration from Terraform
- `references/encryption.md` — Storage and transport encryption baseline, post-quantum status, actions, vendor sources
