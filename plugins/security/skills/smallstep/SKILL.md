---
name: smallstep
description: "Expert agent for smallstep step-ca and step CLI. Covers lightweight internal PKI, OIDC-based certificate issuance, short-lived certificates, SSH certificates (user and host), Kubernetes integration, ACME support, and zero-trust patterns. WHEN: \"smallstep\", \"step-ca\", \"step CLI\", \"step certificate\", \"SSH certificate authority\", \"OIDC certificate\", \"short-lived cert\", \"step-ca ACME\", \"step-ca Kubernetes\"."
license: MIT
---

# smallstep step-ca

This skill covers smallstep's step-ca (open-source CA) and step CLI. It has deep knowledge of internal PKI, OIDC-based issuance, short-lived certificates, SSH certificate authority patterns, and Kubernetes integration.

## Current Releases (as of December 2026)

- **step-ca** (`smallstep/certificates`) 0.31.0 and **step CLI** (`smallstep/cli`) 0.31.1, both released 2026-12-15.
- New CAs from `step ca init` now use ECDSA **P-384** root, intermediate and SSH keys (was P-256); choose with `--kty`/`--crv`. `step certificate create` and `step ssh certificate` still default EC keys to P-256.
- ML-DSA-44/65/87 keys are supported; step-ca needs a build with Go 1.27 or newer for this, and JWK/JWT token flows in step-ca do not accept ML-DSA yet (ACME account keys do).
- step-ca needs Go 1.26+ to build from source.

## How to Approach Tasks

1. **Classify the request**:
   - **Setup** — step-ca initialization, first-time configuration
   - **X.509 certificates** — TLS server, client (mTLS), leaf cert patterns
   - **SSH certificates** — User certificates, host certificates, certificate authority setup
   - **OIDC integration** — OIDC provisioner, identity-based issuance
   - **Kubernetes** — Helm deployment, cert-manager integration
   - **ACME** — step-ca as ACME server for internal services
   - **Provisioner configuration** — JWK, OIDC, ACME, K8sSA, AWS, GCP, Azure

2. **Identify use case**: Internal TLS/mTLS, SSH certificate authority, workload identity, or developer certificate automation.

## Why smallstep?

smallstep excels at:
- **Zero-trust internal PKI**: Short-lived certificates (1h-24h) for services
- **SSH certificate authority**: Replace static SSH keys with short-lived certificates
- **OIDC-based issuance**: Use your existing SSO (Okta, Google, Azure AD) to issue certificates
- **Developer experience**: Simple CLI (`step ca certificate`) vs. complex openssl commands
- **Lightweight**: Single binary, runs anywhere, minimal dependencies

---

## Installation

```bash
# Install step CLI
# macOS
brew install step

# Debian/Ubuntu and RHEL/Fedora: add the repository from https://smallstep.com/docs/step-cli/installation/
# then install the `step-cli` (and `step-ca`) packages

# Windows (scoop)
scoop bucket add smallstep https://github.com/smallstep/scoop-bucket.git
scoop install smallstep/step
scoop install smallstep/step-ca

# step-ca on macOS is installed together with step by `brew install step`
```

---

## Initializing a CA

```bash
# Initialize a new CA (interactive)
step ca init

# Initialize non-interactively
step ca init \
    --name "Example Internal CA" \
    --dns ca.internal.example.com \
    --address :8443 \
    --provisioner admin@example.com \
    --password-file /path/to/password.txt

# This creates ~/.step/config/ca.json and generates:
#   Root CA: ~/.step/certs/root_ca.crt
#   Intermediate CA: ~/.step/certs/intermediate_ca.crt
#   Root CA key: ~/.step/secrets/root_ca_key (encrypted)
#   Intermediate CA key: ~/.step/secrets/intermediate_ca_key (encrypted)
```

`step ca init` from step CLI 0.31.1 creates P-384 keys. CAs initialized with earlier releases are usually P-256: check with `step certificate inspect ~/.step/certs/root_ca.crt`. If browsers trust the CA, Chrome intends to stop trusting ECDSA P-256 CA keys from 2027-03-15 (whether private roots are in scope is [UNVERIFIED]); plan a new P-384 hierarchy. Add `--ssh` to `step ca init` to create the SSH CA.

### Start the CA

```bash
# Start step-ca (uses ~/.step/config/ca.json)
step-ca ~/.step/config/ca.json

# Or with password file
step-ca --password-file password.txt ~/.step/config/ca.json

# As a systemd service
cat > /etc/systemd/system/step-ca.service << 'EOF'
[Unit]
Description=step-ca service
After=network.target

[Service]
User=step
ExecStart=/usr/local/bin/step-ca /etc/step-ca/config/ca.json \
    --password-file /etc/step-ca/password.txt
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
```

---

## Provisioners

Provisioners define how clients authenticate to get certificates.

### JWK Provisioner (Default)

Simple key-based provisioner using JOSE/JWK. Good for testing and service-to-service.

```bash
# Issue a certificate using JWK provisioner
step ca certificate myservice.internal.example.com myservice.crt myservice.key \
    --ca-url https://ca.internal.example.com:8443 \
    --root ~/.step/certs/root_ca.crt \
    --provisioner admin@example.com
# Prompts for provisioner password

# Short-lived certificate (1 hour)
step ca certificate myservice.internal.example.com myservice.crt myservice.key \
    --not-after 1h \
    --provisioner admin@example.com
```

### ACME Provisioner

Enables ACME clients (certbot, cert-manager, acme.sh) to use step-ca:

```bash
# Add ACME provisioner
step ca provisioner add acme --type ACME

# ACME directory URL
# https://ca.internal.example.com:8443/acme/acme/directory

# certbot with step-ca: trust the private root via REQUESTS_CA_BUNDLE
step ca root root.crt  # Download root certificate
sudo REQUESTS_CA_BUNDLE=$PWD/root.crt certbot certonly \
    --server https://ca.internal.example.com:8443/acme/acme/directory \
    --standalone \
    -d myservice.internal.example.com \
    --email admin@example.com \
    --agree-tos

# Install the step root CA in the system trust store for other clients
sudo step certificate install root.crt
```

### OIDC Provisioner

Use your OIDC provider (Okta, Google, Azure AD) to issue certificates:

```bash
# Add OIDC provisioner (Google example)
step ca provisioner add google-workspace \
    --type OIDC \
    --client-id <google-oauth-client-id> \
    --client-secret <client-secret> \
    --configuration-endpoint https://accounts.google.com/.well-known/openid-configuration \
    --domain example.com  # Restrict to your Google Workspace domain

# Issue certificate via OIDC (user opens browser for Google login)
step ca certificate user@example.com user.crt user.key \
    --provisioner google-workspace \
    --san user@example.com
```

**How it works**: User authenticates with Google, gets an OIDC token, step CLI exchanges token for a certificate. Certificate subject and SANs derived from OIDC claims.

### Kubernetes Service Account Provisioner

For pods to get certificates without static credentials. It performs little to no validation of the CSR (any valid token can request any SANs), so use it only in trusted setups:

```bash
# Add K8sSA provisioner
step ca provisioner add k8s-sa \
    --type K8sSA \
    --pem-keys k8s-ca.crt  # K8s API server CA cert

# Pod authentication: uses projected service account token
step ca certificate myapp myapp.crt myapp.key \
    --provisioner k8s-sa \
    --k8ssa-token-path /var/run/secrets/kubernetes.io/serviceaccount/token
```

### Cloud Instance Provisioners

For cloud VM instances using platform identity:

```bash
# AWS EC2 instance identity document
step ca provisioner add aws-dev \
    --type AWS \
    --aws-account 123456789

# GCP instance
step ca provisioner add gcp-prod \
    --type GCP \
    --gcp-project my-project

# Azure VM
step ca provisioner add azure-prod \
    --type Azure \
    --azure-tenant <tenant-id> \
    --azure-resource-group my-rg
```

---

## SSH Certificate Authority

step-ca can act as an SSH CA, issuing SSH certificates for users and hosts.

### SSH User Certificates

SSH user certificates authenticate users to hosts without distributing public keys:

```bash
# Initialize SSH CA (add to existing step-ca config)
step ca provisioner add ssh-users \
    --type OIDC \
    --ssh \
    --client-id <okta-client-id> \
    --configuration-endpoint https://dev-xxx.okta.com/.well-known/openid-configuration

# User requests SSH certificate (after Okta login)
step ssh certificate user@example.com id_ecdsa \
    --provisioner ssh-users
# Creates: id_ecdsa, id_ecdsa.pub, id_ecdsa-cert.pub (and adds the key to ssh-agent)

# Default user certificate lifetime is 16h (maximum 24h)
```

**User CA trust**: on each host, put the user CA public key in `TrustedUserCAKeys`:
```bash
step ssh config --roots > /etc/ssh/ssh_user_key.pub
# sshd_config: TrustedUserCAKeys /etc/ssh/ssh_user_key.pub
```

### SSH Host Certificates

Hosts present certificates signed by step-ca instead of relying on trust-on-first-use host keys:

```bash
# On the server: sign the existing host public key, authenticating with cloud instance identity
step ssh certificate $(hostname) /etc/ssh/ssh_host_ecdsa_key.pub \
    --host --sign \
    --provisioner aws-dev \
    --principal $(hostname) \
    --principal $(hostname).internal.example.com

# sshd_config: point to host certificate
HostCertificate /etc/ssh/ssh_host_ecdsa_key-cert.pub
```

Default and maximum host certificate lifetime is 30 days.

**Host trust**: Clients trust the step-ca SSH host CA instead of individual host keys:
```bash
# Print the host CA public key, then add it to known_hosts
step ssh config --host --roots
# ~/.ssh/known_hosts:
# @cert-authority *.internal.example.com <step-ca-ssh-host-public-key>
```

### SSH Certificate Rotation

Automate host certificate renewal with a systemd timer:

```bash
# /usr/local/bin/renew-ssh-cert.sh
#!/bin/bash
step ssh certificate $(hostname) /etc/ssh/ssh_host_ecdsa_key.pub \
    --host --sign \
    --provisioner aws-dev \
    --principal $(hostname) \
    --force
systemctl reload sshd
```

```ini
# /etc/systemd/system/renew-ssh-cert.timer
[Timer]
OnActiveSec=8h
OnUnitActiveSec=8h

[Install]
WantedBy=timers.target
```

---

## Kubernetes Deployment

```bash
# Install step-ca via Helm
helm repo add smallstep https://smallstep.github.io/helm-charts
helm install step-certificates smallstep/step-certificates \
    --namespace step-ca \
    --create-namespace

# Or cert-manager integration:
# step-ca as ClusterIssuer backend via step-issuer (uses a JWK provisioner)
helm install step-issuer smallstep/step-issuer \
    --namespace step-ca
```

```yaml
# StepClusterIssuer (cert-manager integration)
apiVersion: certmanager.step.sm/v1beta1
kind: StepClusterIssuer
metadata:
  name: step-cluster-issuer
spec:
  url: https://step-ca.step-ca.svc.cluster.local
  caBundle: <base64-root-ca-cert>
  provisioner:
    name: admin                 # a JWK provisioner
    kid: <provisioner-key-id>
    passwordRef:
      name: step-ca-provisioner-password
      namespace: step-ca
      key: password

---
# Certificate using step-ca
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: myservice-tls
spec:
  secretName: myservice-tls
  issuerRef:
    group: certmanager.step.sm
    kind: StepClusterIssuer
    name: step-cluster-issuer
  dnsNames:
    - myservice.production.svc.cluster.local
  duration: 24h
  renewBefore: 4h
```

---

## Configuration — ca.json

```json
{
  "root": "/etc/step-ca/certs/root_ca.crt",
  "federatedRoots": [],
  "crt": "/etc/step-ca/certs/intermediate_ca.crt",
  "key": "/etc/step-ca/secrets/intermediate_ca_key",
  "address": ":8443",
  "dnsNames": ["ca.internal.example.com"],
  "logger": {"format": "json"},
  "db": {
    "type": "badger",
    "dataSource": "/etc/step-ca/db"
  },
  "tls": {
    "minVersion": 1.2,
    "maxVersion": 1.3
  },
  "authority": {
    "claims": {
      "minTLSCertDuration": "5m",
      "maxTLSCertDuration": "24h",
      "defaultTLSCertDuration": "24h",
      "disableRenewal": false,
      "minHostSSHCertDuration": "5m",
      "maxHostSSHCertDuration": "720h",
      "defaultHostSSHCertDuration": "720h",
      "minUserSSHCertDuration": "5m",
      "maxUserSSHCertDuration": "24h",
      "defaultUserSSHCertDuration": "16h"
    },
    "provisioners": [...],
    "template": {
      "country": "US",
      "organization": "Example Corp"
    }
  }
}
```

`authority.template` only sets default subject (ASN.1 DN) values. To control SANs, key usage or extended key usage, attach an X.509 template to a provisioner (`options.x509.templateFile`).

---

## Certificate Renewal

```bash
# Renew a certificate (mTLS with the current certificate; expired ones are refused by default)
step ca renew myservice.crt myservice.key \
    --ca-url https://ca.internal.example.com:8443 \
    --root root.crt

# Overwrite the files without prompting
step ca renew --force myservice.crt myservice.key

# Daemon mode: auto-renew continuously
step ca renew --daemon myservice.crt myservice.key \
    --exec "systemctl reload myservice"
# Renews before 2/3 of the lifetime has elapsed, executes --exec command after successful renewal
```

The `--daemon` mode is ideal for long-running services that need certificate rotation without restarts.

---

## Practical Patterns

### Short-Lived mTLS for Services

```bash
# Service A requests cert on startup
step ca certificate service-a service-a.crt service-a.key \
    --not-after 1h \
    --san service-a.internal.example.com \
    --provisioner k8s-sa \
    --k8ssa-token-path /var/run/secrets/kubernetes.io/serviceaccount/token

# Service B trusts service-a's certificate because it's signed by the same CA
# Both services' TLS library verifies the cert chain to the internal root CA

# Renewal daemon keeps cert fresh
step ca renew --daemon service-a.crt service-a.key
```

### Replace SSH Keys with Certificates Org-Wide

1. Initialize step-ca with OIDC + SSH provisioner
2. Add the step-ca SSH host CA public key to clients' `known_hosts` (`@cert-authority`)
3. Add step-ca SSH user CA public key to all hosts' `TrustedUserCAKeys`
4. Provision host certificates on all servers
5. Users authenticate with `step ssh login` (browser-based OIDC)
6. Step CLI places signed certificate in SSH agent
7. Access works — no static keys distributed

## Official Vendor Sources
Cite and fetch only these domains for smallstep (step-ca, step CLI); anything else needs owner vetting.
- Vendor: Smallstep
- Domains: `smallstep.com`, `dl.smallstep.com`, `smallstep.github.io`, `github.com/smallstep`
- Key pages: https://smallstep.com/docs/step-ca/configuration/, https://smallstep.com/docs/step-cli/reference/certificate/create/, https://smallstep.com/blog/post-quantum-cryptography-at-smallstep/, https://github.com/smallstep/certificates/releases, https://github.com/smallstep/cli/releases

## Post-Quantum Cryptography (PQC)

As of December 2026, step-ca 0.31.0 and step CLI 0.31.1 build with Go 1.26+, where hybrid X25519MLKEM768 TLS key exchange is on by default (releases from 0.28.x built with older Go needed `GODEBUG=tlsmlkem=1`). ML-DSA keys are now supported (step-ca built with Go 1.27+); hybrid certificates and PQ SSH certificates are not.

- Always enable and verify X25519MLKEM768 on the CA endpoint; enrollment traffic carries tokens and is harvest-now-decrypt-later exposed.
- Always keep short leaf lifetimes and offline roots; pilot ML-DSA hierarchies only after confirming every relying party can verify them.
- Never assume PQ protection from the CA alone; both client and server must offer ML-KEM or the handshake falls back silently.
- Always check whether your root/intermediate keys are ECDSA P-256 if browsers trust them: Chrome intends to stop trusting P-256 CA keys from 2027-03-15 (Google: https://blog.google/security/keeping-https-connections-safe-in-chrome/, fetched 2026-12-05); scope for private roots is [UNVERIFIED]. New hierarchies from step CLI 0.31.1 are P-384 already.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for version details, ML-KEM and ML-DSA configuration, verification, and the hybrid-CA roadmap.
