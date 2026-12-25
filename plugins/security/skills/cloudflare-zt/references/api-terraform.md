# Cloudflare Zero Trust API and Terraform Reference

### API

Cloudflare Zero Trust is fully API-driven.

**Authentication:**
```bash
# API token (recommended)
curl -H "Authorization: Bearer {API_TOKEN}" \
     "https://api.cloudflare.com/client/v4/accounts/{account_id}/access/apps"
```

**Key API endpoints:**
```
GET    /accounts/{id}/access/apps              # List Access applications
POST   /accounts/{id}/access/apps              # Create Access application
GET    /accounts/{id}/access/policies          # List reusable policies
POST   /accounts/{id}/gateway/rules            # Create Gateway rule
GET    /accounts/{id}/gateway/lists            # Custom lists
GET    /accounts/{id}/access/logs/access_requests  # Query access logs
```

### Terraform Provider (v5)

Current release 5.30.0. v5 renamed the v4 `cloudflare_access_*` resources to `cloudflare_zero_trust_access_*` and uses list/object attributes instead of nested blocks. Access policies are account-level reusable objects that applications reference.

```hcl
resource "cloudflare_zero_trust_access_policy" "allow_hr_team" {
  account_id = var.cloudflare_account_id
  name       = "Allow HR Team"
  decision   = "allow"

  include = [{
    group = {
      id = cloudflare_zero_trust_access_group.hr_team.id
    }
  }]

  require = [{
    device_posture = {
      integration_uid = cloudflare_zero_trust_device_posture_rule.disk_encryption.id
    }
  }]
}

resource "cloudflare_zero_trust_access_application" "hr" {
  account_id                = var.cloudflare_account_id
  name                      = "Internal HR Application"
  type                      = "self_hosted"
  domain                    = "hr.example.com"
  session_duration          = "8h"
  allowed_idps              = [cloudflare_zero_trust_access_identity_provider.okta.id]
  auto_redirect_to_identity = true

  policies = [{
    id         = cloudflare_zero_trust_access_policy.allow_hr_team.id
    precedence = 1
  }]
}
```
