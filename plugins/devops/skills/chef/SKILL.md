---
name: chef
description: "Covers Chef Infra (19.x and 18.x): cookbooks, recipes, resources, attributes, Chef Server, Chef Workstation, InSpec, Habitat, Test Kitchen, and knife CLI. WHEN: \"Chef\", \"cookbook\", \"recipe\", \"knife\", \"Chef Infra\", \"Chef Server\", \"InSpec\", \"Habitat\", \"Test Kitchen\", \"Berkshelf\", \"chef-client\", \"Policyfile\"."
license: MIT
---

# Chef Infra Expert

This skill covers Chef Infra 19.x and 18.x, a configuration management platform that uses Ruby DSL to define infrastructure as code. Chef uses a client-server architecture where chef-client (agent) runs on managed nodes and converges them to the desired state defined in cookbooks.

## Versions and Status

| Product | Supported | Latest | Other lines |
|---|---|---|---|
| Chef Infra Client | 19.x (LTS, GA) | 19.4.46.1 (10 December 2026) | 18.x deprecated, EOL 31 August 2027; 17 and older EOL |
| Chef InSpec | 7.x | 7.3.4 (13 October 2026) | 5.x/6.x deprecated, EOL 31 August 2027 |
| Chef Workstation | 26.x | 26.2.0 (19 November 2026) | 25.x deprecated, EOL 31 August 2027 |
| Chef Habitat | 2.x | | <2.x deprecated, EOL 31 August 2027 |
| Chef 360 Platform | GA (the replacement for Server, Automate, Supermarket) | docs list 1.7 | |
| Chef Infra Server | 14.x EOL; 15.x EOL 30 November 2026 per versions page | 15.10.136 (21 December 2026) | Plan the move; confirm 15.x support terms with Progress |

- Always use 19.x for new work. Chef 19 is Habitat-based: no Omnibus builds, so never assume `/opt/chef` paths on 19 nodes.
- Never start new work on Berkshelf (no longer under active development); use Policyfiles. Workstation 26 tests with Test Kitchen Enterprise.
- Binaries from the Progress download portal or Chef Habitat channels need a license key to download; the public Ruby gem needs one to run. Free licences are for personal, non-commercial, non-production use; Trial is 30 days; production needs Commercial. Source code is Apache 2.0.

Read `references/versions/19.md` before installing or upgrading to 19, and `references/versions/18.md` for nodes still on 18.

## Core Architecture

```
┌──────────────────┐     ┌──────────────────┐
│  Chef Workstation │────▶│   Chef Server    │
│  (knife, chef)   │     │  (cookbook store, │
└──────────────────┘     │   node data,     │
                          │   search index)  │
                          └────────┬─────────┘
                                   │ (HTTPS pull)
                    ┌──────────────┼──────────────┐
                    │              │              │
               ┌────▼────┐  ┌─────▼────┐  ┌─────▼────┐
               │  Node A  │  │  Node B  │  │  Node C  │
               │ (chef-   │  │ (chef-   │  │ (chef-   │
               │  client) │  │  client) │  │  client) │
               └──────────┘  └──────────┘  └──────────┘
```

### Key Concepts

| Concept | Description |
|---|---|
| **Cookbook** | Unit of distribution — contains recipes, attributes, templates, files |
| **Recipe** | Ruby DSL file defining resources to converge |
| **Resource** | Declarative unit (package, file, service, user) |
| **Attribute** | Configuration values with precedence levels |
| **Role** | Named run list + attributes applied to nodes |
| **Environment** | Cookbook version constraints per environment |
| **Data Bag** | Global JSON data (users, credentials, config) |
| **Policyfile** | Modern alternative to roles/environments — pinned, versioned |
| **Run List** | Ordered list of recipes/roles to apply to a node |

### Recipe Example

```ruby
# cookbooks/webserver/recipes/default.rb

# Install nginx
package 'nginx' do
  action :install
end

# Deploy configuration
template '/etc/nginx/nginx.conf' do
  source 'nginx.conf.erb'
  owner 'root'
  group 'root'
  mode '0644'
  variables(
    worker_processes: node['webserver']['workers'],
    server_name: node['webserver']['hostname']
  )
  notifies :reload, 'service[nginx]'
end

# Ensure service running
service 'nginx' do
  action [:enable, :start]
end

# Create application directory
directory '/var/www/app' do
  owner 'www-data'
  group 'www-data'
  mode '0755'
  recursive true
end
```

### Attribute Precedence (Simplified)

From lowest to highest:
1. Cookbook `default` attributes
2. Environment `default` attributes
3. Role `default` attributes
4. Node `normal` attributes (persisted)
5. Cookbook `override` attributes
6. Role `override` attributes
7. Environment `override` attributes (role and environment swap order compared with `default`)
8. Automatic (Ohai) attributes — **always wins**

### Policyfile (Modern Workflow)

```ruby
# Policyfile.rb
name 'web-server'
default_source :supermarket

cookbook 'nginx', '~> 12.0'
cookbook 'myapp', path: './cookbooks/myapp'

run_list 'recipe[nginx]', 'recipe[myapp::deploy]'

# Per-environment attributes
default['myapp']['environment'] = 'production'
```

```bash
# Workflow
chef install Policyfile.rb     # Resolve dependencies
chef push production Policyfile.rb  # Push to Chef Server for 'production' policy group
```

### InSpec (Compliance Testing)

```ruby
# profiles/ssh-hardening/controls/ssh.rb
control 'sshd-01' do
  impact 1.0
  title 'SSH root login should be disabled'
  describe sshd_config do
    its('PermitRootLogin') { should eq 'no' }
  end
end

control 'sshd-02' do
  impact 0.7
  title 'SSH password authentication should be disabled'
  describe sshd_config do
    its('PasswordAuthentication') { should eq 'no' }
  end
end
```

```bash
# Run InSpec locally
inspec exec profiles/ssh-hardening

# Run against remote target
inspec exec profiles/ssh-hardening -t ssh://user@host

# Cloud resources: InSpec 7 profiles must depend on the matching resource pack
inspec exec profiles/aws-cis -t aws://
```

### CLI Reference

```bash
# Knife (server management)
knife cookbook upload myapp
knife node list
knife node show web1.example.com
knife role create webserver
knife data bag create credentials

# Chef Workstation
chef generate cookbook my-cookbook
chef generate recipe my-cookbook my-recipe
chef install Policyfile.rb
chef push production

# Test Kitchen
kitchen create        # Create test instance
kitchen converge      # Run Chef on instance
kitchen verify        # Run InSpec tests
kitchen destroy       # Cleanup
kitchen test          # Full lifecycle
```

## Official Vendor Sources
Cite and fetch only these domains for Chef; anything else needs owner vetting.
- Vendor: Progress Chef
- Domains: `docs.chef.io`
- Embedded runtime: `openssl-library.org` (Chef's embedded OpenSSL)
- Key pages: https://docs.chef.io/client/19/policy/data_bags/, https://docs.chef.io/workstation/25/tools/chef_vault/, https://docs.chef.io/automate/security_best_practices/

## Post-Quantum Cryptography (PQC)

As of 2026-12, Chef Infra has no PQC setting. Hybrid `X25519MLKEM768` needs OpenSSL 3.5+ on both ends: Chef Infra Client 19.4.46+ ships it (3.5.10 in 19.4.46.1); the OpenSSL behind Chef Infra Server's embedded nginx is not confirmed, and 18.x clients are not confirmed. Request signing (`client.pem`, RSA) is classical, and chef-vault encrypts item keys to clients' RSA public keys, a harvest-now-decrypt-later exposure.

- Always front Chef Infra Server with a PQ-capable TLS terminator (OpenSSL 3.5+ proxy or a cloud LB PQ policy) and include TLSv1.3 in `nginx['ssl_protocols']`.
- Never rely on chef-vault for long-lived high-value secrets; fetch them at runtime from a secret manager over hybrid TLS and rotate what was stored.
- Keep secrets out of cookbooks and attributes; use validatorless bootstrap and rotate client and user keys.
- Check `/opt/chef/embedded/bin/openssl version` on 18.x (19.x keeps its runtime under `/hab/pkgs`); system OpenSSL upgrades do not change Chef's bundled stack.

Read `references/pqc-security.md` for the exposure inventory, configuration, and verification commands. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` — Chef Server internals, Ohai, resource execution, Policyfile workflow, Habitat
- `references/versions/19.md` — Chef Infra Client 19 LTS: packaging, licensing, breaking changes, upgrade
- `references/versions/18.md` — Chef Infra Client 18: status, latest release, end-of-life date
- `references/pqc-security.md` — Post-quantum exposure inventory, inherited PQC status, configuration, verification, interim hardening
- `references/encryption.md` — Encrypted data bags, chef-vault, server TLS, request signing, PQ status, actions, sources
