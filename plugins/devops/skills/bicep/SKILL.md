---
name: bicep
description: "Covers Azure Bicep and ARM templates: Bicep DSL, modules, parameters, resource declarations, deployment scopes, template specs, and migration from ARM JSON. WHEN: \"Bicep\", \".bicep\", \"ARM template\", \"Azure Resource Manager\", \"az deployment\", \"Bicep module\", \"deployment stack\", \"template spec\", \"Azure IaC\"."
license: MIT
---

# Azure Bicep / ARM Expert

This skill covers Azure Bicep and ARM templates. Bicep is Azure's domain-specific language (DSL) for deploying Azure resources declaratively. It transpiles to ARM JSON templates. The Bicep CLI is versioned (0.x); latest 0.50.24. Check `az bicep version` and upgrade with `az bicep upgrade`.

For foundational IaC concepts (state, drift, idempotency), refer to the parent IaC agent.

## Recent Releases

| Minimum CLI | Feature |
|---|---|
| 0.41.2 | Snapshots (GA) for reviewing template changes |
| 0.42.1 | `bicep console` (standalone CLI only) |
| 0.44.1 | Extendable `.bicepparam` files (`extends`, `base`) |
| 0.45.6 | `@retryOn()` on resources |
| 0.48.1 | `@nullIfNotFound()`, `this.exists()`, `this.existingResource()`, `getRoleAssignmentName` |

Extensions use `extension <name>` (formerly `provider`). The built-in `microsoftGraph` extension is retired; use the dynamic-types Microsoft Graph extension (`extension microsoftGraphV1`). Never enable experimental features in production.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **Architecture** -- Load `references/architecture.md`
   - **Best practices** -- Load `references/best-practices.md`
   - **ARM to Bicep migration** -- Cover decompilation and refactoring

2. **Default to Bicep** -- Always recommend Bicep over raw ARM JSON for new projects. Bicep is simpler, type-safe, and transpiles to ARM.

3. **Recommend** -- Provide Bicep code examples with `az deployment` CLI commands.

## Core Concepts

### Bicep File Structure

```bicep
// main.bicep
targetScope = 'resourceGroup'  // or subscription, managementGroup, tenant

@description('Environment name')
@allowed(['dev', 'staging', 'production'])
param environment string

@description('Azure region')
param location string = resourceGroup().location

@secure()
param sqlAdminPassword string

// Variables
var prefix = '${environment}-myapp'

// Resources
resource storageAccount 'Microsoft.Storage/storageAccounts@2025-06-01' = {
  name: '${replace(prefix, '-', '')}stor'
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
  properties: {
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
  }
}

resource webApp 'Microsoft.Web/sites@2025-03-01' = {
  name: '${prefix}-web'
  location: location
  properties: {
    serverFarmId: appServicePlan.id
    httpsOnly: true
  }
}

resource appServicePlan 'Microsoft.Web/serverfarms@2025-03-01' = {
  name: '${prefix}-plan'
  location: location
  sku: {
    name: environment == 'production' ? 'P1v3' : 'B1'
  }
}

// Outputs
output storageAccountName string = storageAccount.name
output webAppUrl string = 'https://${webApp.properties.defaultHostName}'
```

### Resource Declaration

```bicep
// Symbolic name     Resource type                          API version
resource myVnet      'Microsoft.Network/virtualNetworks@2025-01-01' = {
  name: 'prod-vnet'
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: ['10.0.0.0/16']
    }
    subnets: [
      {
        name: 'web-subnet'
        properties: {
          addressPrefix: '10.0.1.0/24'
        }
      }
    ]
  }
}

// Child resource (nested)
resource subnet 'Microsoft.Network/virtualNetworks/subnets@2025-01-01' = {
  parent: myVnet
  name: 'db-subnet'
  properties: {
    addressPrefix: '10.0.2.0/24'
  }
}

// Existing resource (reference without creating)
resource existingVnet 'Microsoft.Network/virtualNetworks@2025-01-01' existing = {
  name: 'existing-vnet-name'
}
```

### Modules

```bicep
// modules/storage.bicep
param name string
param location string
param sku string = 'Standard_LRS'

resource storageAccount 'Microsoft.Storage/storageAccounts@2025-06-01' = {
  name: name
  location: location
  sku: { name: sku }
  kind: 'StorageV2'
}

output id string = storageAccount.id
output name string = storageAccount.name
```

```bicep
// main.bicep — consuming a module
module storage 'modules/storage.bicep' = {
  name: 'storageDeployment'
  params: {
    name: 'myappstorage'
    location: location
  }
}

// Use module output
output storageId string = storage.outputs.id
```

### Module Sources

```bicep
// Local file
module local 'modules/storage.bicep' = { ... }

// Bicep Registry (ACR)
module registry 'br:myregistry.azurecr.io/bicep/modules/storage:v1.0' = { ... }

// Template Spec
module templateSpec 'ts:subscriptionId/resourceGroup/templateSpecName:v1.0' = { ... }

// Public Module Registry
module publicModule 'br/public:avm/res/storage/storage-account:0.33.4' = { ... }
```

### Deployment Scopes

```bicep
// Resource group (default)
targetScope = 'resourceGroup'

// Subscription level (create resource groups, policies)
targetScope = 'subscription'

// Management group level (policies, role assignments)
targetScope = 'managementGroup'

// Tenant level (management groups)
targetScope = 'tenant'
```

### Loops and Conditions

```bicep
// Loop
param subnetNames array = ['web', 'api', 'db']

resource subnets 'Microsoft.Network/virtualNetworks/subnets@2025-01-01' = [for (name, i) in subnetNames: {
  parent: vnet
  name: name
  properties: {
    addressPrefix: '10.0.${i + 1}.0/24'
  }
}]

// Conditional
param deployRedis bool = false

resource redis 'Microsoft.Cache/redis@2024-03-01' = if (deployRedis) {
  name: '${prefix}-redis'
  location: location
  properties: {
    sku: {
      name: 'Basic'
      family: 'C'
      capacity: 1
    }
  }
}
```

### Deployment Stacks

Deployment stacks manage resource lifecycle across deployments (resource group, subscription or management group scope; Azure CLI 2.61.0+). Use them instead of complete mode and instead of Azure Blueprints (being retired):

```bash
# Create a deployment stack (prevents orphaned resources)
az stack group create \
  --name my-stack \
  --resource-group my-rg \
  --template-file main.bicep \
  --deny-settings-mode denyDelete \
  --action-on-unmanage deleteAll

# Preview stack changes: creates a what-if result resource (--stack-id names the stack)
az stack-whatif group create \
  --name my-stack-preview \
  --resource-group my-rg \
  --stack-id <deployment-stack-resource-id> \
  --template-file main.bicep \
  --deny-settings-mode denyDelete \
  --action-on-unmanage deleteAll \
  --retention-interval PT3H
```

## CLI Reference

```bash
# Deploy to resource group
az deployment group create \
  --resource-group my-rg \
  --template-file main.bicep \
  --parameters environment=production

# Deploy with a parameter file (its `using` statement names the template)
az deployment group create \
  --resource-group my-rg \
  --parameters main.bicepparam

# Deploy to subscription
az deployment sub create \
  --location eastus \
  --template-file main.bicep

# What-if (preview changes)
az deployment group what-if \
  --resource-group my-rg \
  --template-file main.bicep

# Validate template
az bicep build --file main.bicep
az deployment group validate --resource-group my-rg --template-file main.bicep

# Decompile ARM JSON to Bicep
az bicep decompile --file template.json

# Publish module to registry
az bicep publish --file module.bicep --target br:myregistry.azurecr.io/bicep/modules/storage:v1.0
```

## Official Vendor Sources
Cite and fetch only these domains for Bicep; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `azure.microsoft.com`
- Key pages: https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/scenarios-secrets, https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/linter-rule-secure-secrets-in-parameters, https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/key-vault-parameter

## Post-Quantum Cryptography (PQC)

As of 2026-12, Bicep has no PQC setting; PQC is decided by the Azure resources you declare and by the client you deploy from. Azure Front Door documents a TLS key exchange policy with hybrid ML-KEM on the client leg (default [UNVERIFIED]); Application Gateway documents none; Azure Key Vault has no PQC key types. Windows clients (Azure CLI/PowerShell on SChannel) need the 2026 hybrid TLS groups enabled; they are off by default.

- Always set `minimumTlsVersion: 'TLS1_2'` or higher as the floor (as in the storage example above) and prefer TLS 1.3 where the resource allows it; hybrid groups exist only in TLS 1.3.
- Front public endpoints with Azure Front Door when you need PQ key exchange for clients today.
- Never output secrets or put them in parameters without `@secure()`; deployment history and pipeline logs are long-lived.
- Keep Key Vault keys RSA-3072+/EC P-384 with rotation policies, and plan for the ML-DSA/ML-KEM migration when Key Vault adds key types.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` — Bicep compilation, ARM deployment engine, deployment scopes, template spec and registry architecture, deployment stacks
- `references/best-practices.md` — Module design, naming conventions, parameter validation, Bicep linting, CI/CD integration, AVM (Azure Verified Modules)
- `references/diagnostics.md` — Deployment failures, what-if analysis, resource errors, decompilation issues, API version compatibility
- `references/encryption.md` — Secrets in templates and deployment history, resource TLS floors, PQ status, actions, sources
