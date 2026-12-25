# Vault Agent Full Configuration Example

Sidecar/daemon that handles auth, token renewal, and secret templating. Eliminates Vault auth logic from applications.

```hcl
# vault-agent-config.hcl
vault {
  address = "https://vault.example.com"
}

auto_auth {
  method "kubernetes" {
    mount_path = "auth/kubernetes"
    config = {
      role = "my-app"
    }
  }

  sink "file" {
    config = {
      path = "/vault/secrets/.vault-token"
    }
  }
}

template {
  source      = "/vault/templates/config.tpl"
  destination = "/vault/secrets/config.txt"
  command     = "sh -c 'kill -HUP $(cat /app/app.pid)'"  # reload app on change
}
```

Built-in API proxy support in Vault Agent is deprecated (removal was scheduled for CY2026 Q2). Use Vault Proxy (`vault proxy` with `api_proxy` and `listener` stanzas) when applications need a local API endpoint.

Template syntax (uses Go templates with Vault functions):

```
{{ with secret "secret/data/myapp/config" }}
DB_PASSWORD={{ .Data.data.db_password }}
API_KEY={{ .Data.data.api_key }}
{{ end }}
```
