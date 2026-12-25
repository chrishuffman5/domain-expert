# OpenShift: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

OpenShift's control plane is Kubernetes built with Red Hat's Go toolchain, so PQC on API, kubelet, and controller connections comes from Go `crypto/tls`. The router (HAProxy), RHCOS host services (sshd), and OpenShift Service Mesh (Istio/Envoy) each have their own TLS stack and their own PQC status.

## Quantum exposure inventory

| Channel | Terminated by | Risk | Priority |
|---|---|---|---|
| `oc`/clients -> kube-apiserver / openshift-apiserver / oauth-server | Go `crypto/tls` | Harvest-now-decrypt-later (HNDL) of Secrets, tokens | Urgent: key exchange |
| apiserver <-> kubelet, scheduler, controller-manager | Go `crypto/tls` (mTLS) | HNDL | Urgent |
| apiserver <-> etcd, etcd peers | etcd (Go) | HNDL of the full cluster state | Urgent; lagging |
| Routes / IngressController (edge, reencrypt; passthrough goes to the pod) | HAProxy + RHEL OpenSSL | HNDL of app traffic | Urgent |
| Service Mesh gateways and in-mesh mTLS | Envoy (OSSM) | HNDL | Urgent |
| Platform CAs (service-ca, kube-apiserver signers, ingress default cert) | RSA/ECDSA signatures | Forgery later | Medium; plan CA rotation |
| Image signature verification (sigstore/GPG policy in `policy.json`), release image signatures | RSA/ECDSA/GPG signatures | Forgery of images later | Medium; long-lived keys matter |
| RHCOS SSH (`core` user) | OpenSSH | HNDL of admin sessions | Urgent if used |

## Vendor PQC status

- **OpenShift 4.20**: Red Hat states the control plane supports hybrid `X25519MLKEM768` TLS on the API server, kubelet, scheduler, and controller-manager, inherited from Go 1.24. It needs no per-component flag.
- **etcd in 4.20**: **not** PQC-enabled. Its stable branches were built with Go 1.23, and Red Hat promises support "in a future release" with no date.
- **Version mismatch**: Red Hat warns that an ML-KEM-capable client talking to an older API server silently falls back to classical TLS.
- **OpenShift 5.0**: `X25519MLKEM768` is enabled by default in the `Old`, `Intermediate` and `Modern` profiles across Go-based TLS servers, and ignored by components in FIPS mode. etcd is not named in the release note.
- **Signatures/certificates**: Red Hat describes PQC for signatures and certificates as "still in its early stages". No ML-DSA cluster certificates are offered.
- **OpenShift Service Mesh 3.3** (Istio 1.28, GA, OCP 4.18+): `X25519MLKEM768` for gateways and in-mesh traffic. It must be configured explicitly. See Configuration.
- **FIPS mode**: Red Hat documents that PQC algorithms "are not available on OpenShift clusters running in FIPS mode" for Service Mesh, because `X25519MLKEM768` has not been submitted for FIPS validation in the RHEL crypto libraries. For 5.0, components in FIPS mode ignore the group. Whether the 4.20 control plane negotiates ML-KEM in FIPS mode is not stated; assume it does not until verified [UNVERIFIED].
- **Router (HAProxy) and RHCOS sshd**: no OpenShift-specific PQC statement was found. They inherit RHEL OpenSSL/OpenSSH, so check the RHEL major version of the RHCOS release [UNVERIFIED].

## Configuration

**Control plane** (no curve setting; use TLS 1.3 so hybrid groups can be negotiated):

```yaml
# oc edit apiserver.config.openshift.io cluster
spec:
  tlsSecurityProfile:
    type: Modern        # TLS 1.3 only
```

Apply the same `tlsSecurityProfile` to `ingresscontroller/default` (namespace `openshift-ingress-operator`) and `kubeletconfig` where your clients allow it. On 4.x, `Custom` profiles do not select key-exchange groups; on 5.0 they have `spec.tlsSecurityProfile.custom.groups` (empty by default). Changing the API server profile rolls out the control plane, so do it in a maintenance window.

**OpenShift Service Mesh 3.x** (`Istio` resource, `istio-system`):

```yaml
apiVersion: sailoperator.io/v1
kind: Istio
metadata:
  name: default
spec:
  version: v1.28.10   # example from Red Hat docs
  values:
    pilot:
      env:
        COMPLIANCE_POLICY: "pqc"      # in-mesh mTLS, gateways, xDS
    ztunnel:                          # ambient mode only
      env:
        COMPLIANCE_POLICY: "pqc"
    meshConfig:
      tlsDefaults:
        ecdhCurves:
          - X25519MLKEM768            # gateway and egress TLS
```

Constraints from Red Hat: requires OCP 4.19+ and Service Mesh Operator 3.2.1+ for the documented procedure. It is mesh-wide only, so you cannot set it per workload. Gateways that need different TLS settings need separate control planes. It does not work on FIPS clusters.

## Verification

```bash
oc version                                   # check the Kubernetes version (1.33+ means a Go 1.24 toolchain)
oc get apiserver cluster -o jsonpath='{.spec.tlsSecurityProfile}'
API=$(oc whoami --show-server | sed 's#https://##')
openssl s_client -connect "$API" -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i 'group'
# Expect "Negotiated TLS1.3 group: X25519MLKEM768" (OpenSSL 3.5+ client)

# Router
openssl s_client -connect myapp.apps.<cluster>:443 -servername myapp.apps.<cluster> -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
# FIPS status
oc get cm cluster-config-v1 -n kube-system -o yaml | grep -i fips
```

For the mesh, check Envoy stats on a gateway pod: `oc exec <gw-pod> -- pilot-agent request GET stats | grep -i curves`.

## Interim hardening

- Use the `Modern` TLS profile wherever clients permit. Use `Intermediate` at minimum, never `Old`.
- Keep etcd endpoints off any shared network. Enable etcd encryption (`oc edit apiserver` with `spec.encryption.type: aesgcm` or `aescbc`) so captured etcd traffic and backups hold ciphertext.
- Use re-encrypt or passthrough Routes. Front internet ingress with a PQC-capable load balancer or CDN if the router cannot negotiate ML-KEM.
- Shorten custom certificate lifetimes, and automate rotation with cert-manager Operator for Red Hat OpenShift.
- Inventory sigstore/GPG keys in `policy.json` and ClusterImagePolicy, and plan their rotation.

## Gaps and roadmap

- etcd PQC is pending a Go upgrade in etcd stable branches ("future release").
- PQC is not available on FIPS-mode clusters for Service Mesh, or on 5.0 components in FIPS mode. The 4.20 control plane in FIPS mode is [UNVERIFIED].
- No ML-DSA cluster PKI. Red Hat calls signature PQC early stage.
- Router/HAProxy and RHCOS sshd PQC depend on the RHEL base [UNVERIFIED].

## Sources

- OpenShift 5.0 release notes, quantum-safe key encapsulation and TLS security profiles: https://docs.redhat.com/en/documentation/openshift_container_platform/5.0/html/release_notes/ocp-5-0-release-notes (vendor docs source read 2026-12-25)
- Red Hat blog, "A deeper look at post-quantum cryptography support in Red Hat OpenShift 4.20 control plane": https://www.redhat.com/en/blog/deeper-look-post-quantum-cryptography-support-red-hat-openshift-420-control-plane (fetched 2026-12-04)
- Red Hat OpenShift Service Mesh 3.3, Installing, Chapter 11 "Post-quantum cryptography": https://docs.redhat.com/en/documentation/red_hat_openshift_service_mesh/3.3/html/installing/ossm-pqc-install (fetched 2026-12-04)
- Red Hat blog, "OpenShift Service Mesh 3.3 adds post-quantum cryptography": https://www.redhat.com/de/blog/openshift-service-mesh-33-adds-post-quantum-cryptography (fetched 2026-12-04)
- Red Hat OSSM 3.3, Gateways, "Configuring quantum secure gateways": https://docs.redhat.com/en/documentation/red_hat_openshift_service_mesh/3.3/html/gateways/ossm-configuring-quantum-secure-gateways (listed; not fetched)
- Red Hat blog, "The road to quantum-safe cryptography in Red Hat OpenShift": https://www.redhat.com/ko/blog/road-to-quantum-safe-cryptography-red-hat-openshift (listed; not fetched)
- Kubernetes blog, "Post-Quantum Cryptography in Kubernetes": https://www.kubernetes.dev/blog/2025/07/18/pqc-in-k8s/ (fetched 2026-12-04)
