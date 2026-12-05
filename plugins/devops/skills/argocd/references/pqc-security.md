# Argo CD: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Argo CD components (argocd-server, repo-server, application-controller, applicationset-controller, the `argocd` CLI) are Go programs. Their TLS uses Go `crypto/tls`, so PQC key exchange is decided by the **Go toolchain and the `go` line of Argo CD's `go.mod`**, plus every peer it talks to (Kubernetes API servers, Git hosts, Helm/OCI registries, Redis, the OIDC provider). No Argo CD project PQC statement or roadmap was found as of 2026-12-05; the TLS docs do list hybrid groups as accepted `--tlscurvepreferences` values.

## Quantum exposure inventory

| Channel | Crypto | Quantum risk | Priority |
|---|---|---|---|
| `argocd` CLI / UI -> argocd-server (HTTPS + gRPC) | Go TLS | Harvest-now-decrypt-later (HNDL) of session tokens, app manifests, repo credentials entered in the UI | Urgent: key exchange |
| application-controller -> managed clusters' kube-apiserver | Go TLS via client-go, cluster bearer tokens / client certs | HNDL of rendered manifests including Secrets you deploy | Urgent |
| repo-server -> Git over HTTPS | Go TLS or the `git` binary in the image [UNVERIFIED which path per operation] | HNDL of private config repos | Urgent |
| repo-server -> Git over SSH (`argocd repo add --ssh-private-key-path`) | SSH client in the repo-server image [UNVERIFIED: OpenSSH `git` vs Go SSH library] | HNDL; PQ only if that client and the Git host both support a hybrid KEX | Urgent |
| repo-server -> Helm repos / OCI registries | Go TLS | HNDL of private charts | Urgent |
| Components -> Redis | Plaintext by default (Argo CD security docs); TLS optional | HNDL of cached manifests | High |
| SSO (Dex / OIDC) tokens, Argo CD JWTs | Classical JWT signatures (RS256/ES256 class) [UNVERIFIED exact alg] | Token forgery later; short-lived | Medium |
| GPG commit verification (AppProject `signatureKeys`) | OpenPGP signatures | Forgery later; long-lived keys | Medium |
| Repo / cluster credentials stored as Kubernetes Secrets | At rest in etcd (Kubernetes encryption config) | Depends on cluster at-rest encryption; see the `kubernetes` skill | Check |

## Vendor PQC status (inherited)

- **Go**: Go 1.24+ `crypto/tls` offers hybrid `X25519MLKEM768` by default when `Config.CurvePreferences` is nil, and only when the main module's `go.mod` `go` line is >= 1.24 (GODEBUG `tlsmlkem`). Go 1.26 adds `SecP256r1MLKEM768` / `SecP384r1MLKEM1024`. Sources: Go GODEBUG docs, Go 1.24 release notes.
- **Argo CD**: argocd-server and argocd-repo-server expose `--tlscurvepreferences` (default empty, so Go's default list applies); accepted values include `X25519MLKEM768`, `SecP256r1MLKEM768` and `SecP384r1MLKEM1024`. Source: Argo CD TLS configuration docs. The Go version per release is [UNVERIFIED]; `argocd version` prints the `GoVersion` of client and server, treat go1.24+ as the minimum.
- **Kubernetes peers**: Kubernetes 1.33 is built with Go 1.24, so v1.33+ API servers offer `X25519MLKEM768` by default; mixed Go generations (Go 1.23 draft Kyber vs Go 1.24 ML-KEM) silently fall back to classical X25519. See the `containers` plugin's `kubernetes` skill for sources.
- **Git hosts and SSH**: OpenSSH 10.0 defaults to `mlkem768x25519-sha256`; a repo-server image with an older SSH client, or a Git host that does not offer it, stays classical. Source: OpenSSH release notes. GitHub/GitLab SSH endpoint PQ status [UNVERIFIED].
- **Signatures**: no ML-DSA certificates, JWT algorithms, or PQ OpenPGP in Argo CD [UNVERIFIED]. ML-DSA for JOSE/COSE is standardized as RFC 9964, but library adoption is unconfirmed.

## Configuration

- Run an Argo CD release built with Go 1.24+ on every component, and keep the CLI on the same generation. Check before relying on it:
  ```bash
  argocd version            # Client and Server GoVersion: go1.24 or later
  ```
- Hybrid groups exist only in TLS 1.3. argocd-server and argocd-repo-server take `--tlsminversion` (default 1.2), `--tlsmaxversion` (default 1.3), `--tlsciphers` and `--tlscurvepreferences`; never set `--tlsmaxversion 1.2`. Leave `--tlscurvepreferences` empty (Go default) or list `X25519MLKEM768` first, since a non-empty list replaces Go's default. Cipher-suite lists affect TLS 1.2 only. Dex takes `tlsMinVersion`/`tlsCurvePreferences` under `dex.config` `web:` in `argocd-cm`. Source: Argo CD TLS configuration docs.
- If an Ingress, Gateway, or cloud load balancer terminates TLS for argocd-server, that hop decides PQC for UI/CLI users. Configure it for hybrid ML-KEM (a cloud load balancer PQ policy, see the `cloud-platforms` plugin skills, or a proxy on OpenSSL 3.5+), or use passthrough so argocd-server negotiates directly.
- Enable TLS to Redis rather than running it in plaintext inside the namespace.
- Prefer HTTPS Git (Go TLS, hybrid by default on Go 1.24+) or an SSH client known to support `mlkem768x25519-sha256`. Pin Git host keys in `argocd-ssh-known-hosts-cm`.
- Generate new repo deploy keys as Ed25519, not RSA (`ssh-keygen -t ed25519`), and rotate them; they cannot be PQ today.
- Keep managed clusters on Kubernetes v1.33+ so the controller-to-cluster leg is hybrid.

## Verification

```bash
argocd version                                   # GoVersion for client and server
kubectl -n argocd exec deploy/argocd-repo-server -- ssh -V 2>&1   # SSH client in the image, if present
kubectl -n argocd exec deploy/argocd-repo-server -- git --version

# argocd-server endpoint (OpenSSL 3.5+ client)
openssl s_client -connect argocd.example.com:443 -servername argocd.example.com \
  -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
# Expect: Negotiated TLS1.3 group: X25519MLKEM768

# What the Git host offers over SSH (run from a host with OpenSSH 10+)
ssh -vv -T git@github.com 2>&1 | grep -i 'kex: algorithm'
```

For outbound legs (controller to clusters, repo-server to registries), capture a ClientHello from the pod and check for supported group `0x11ec` (X25519MLKEM768) in Wireshark.

## Interim hardening

- Use sealed/external secret patterns (External Secrets, SOPS via a plugin, Vault) so manifests on the wire carry references, not secret values. For SOPS, prefer PQ age recipients or symmetric cloud KMS; see the `sops` skill in the security plugin for versions and sources.
- Use short-lived SSO tokens and disable or rotate long-lived local account API tokens.
- Keep Argo CD, kubectl, and managed clusters on the same Go generation to avoid silent classical fallback.
- Inventory every endpoint Argo CD talks to and which library terminates TLS there.

## Gaps and roadmap

- No Argo CD PQC roadmap found [UNVERIFIED].
- SSH Git transport implementation and its KEX list per release [UNVERIFIED].
- GPG commit verification and SSO token signing remain classical.

## Sources

- Go GODEBUG history (`tlsmlkem`, `tlssecpmlkem`, go.mod `go` line rule): https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)
- Go 1.24 release notes: https://go.dev/doc/go1.24 (fetched 2026-12-04 by an earlier agent)
- Argo CD TLS configuration: https://argo-cd.readthedocs.io/en/stable/operator-manual/tls/ (fetched 2026-12-05)
- Argo CD security overview (Redis plaintext by default, credential storage): https://argo-cd.readthedocs.io/en/stable/operator-manual/security/ (fetched 2026-12-05)
- OpenSSH release notes: https://www.openssh.com/releasenotes.html (fetched 2026-12-04 by an earlier agent)
- IETF RFC 9964, ML-DSA for JOSE and COSE: https://datatracker.ietf.org/doc/rfc9964/ (fetched 2026-12-04 by an earlier agent)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard)
