# OpenShift Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version (pages read are OpenShift Container Platform 4.20 and Service Mesh 3.3).

## Storage encryption

- **etcd encryption is off by default**: "By default, etcd data is not encrypted in OpenShift Container Platform."
- Types: **AES-CBC** (PKCS#7 padding, 32-byte key) and **AES-GCM** (random nonce, 32-byte key). Set `spec.encryption.type` on the `APIServer` cluster resource; prefer `aesgcm`.
- Encrypted resources: Secrets, ConfigMaps, Routes, OAuth access tokens and OAuth authorize tokens. Only values are encrypted, not etcd keys.
- Keys are platform-managed and **rotated every 7 days**, keeping up to 10 historical keys. An external KMS is not stated on the 4.20 page read.
- Backups: with encryption enabled, `static_kuberesources_<datetimestamp>.tar.gz` contains the etcd encryption keys. Store it separately from the snapshot and encrypt both.
- Node disks: RHCOS disk encryption (TPM/Tang) is configured at install [UNVERIFIED in this pass]; see the RHEL skills in the `os` plugin for LUKS details.

## Transport encryption

- All control-plane links (API server, kubelet, etcd, controllers) use TLS with platform-managed certificates; Go `crypto/tls`.
- TLS versions and ciphers are set by `tlsSecurityProfile` (Old/Intermediate/Modern/Custom) on the APIServer, IngressController and kubelet config. Modern means TLS 1.3 only.
- Router (HAProxy) terminates ingress TLS with RHEL OpenSSL [UNVERIFIED in this pass]; RHCOS crypto policies and FIPS mode follow RHEL (see the `os` plugin's RHEL skills).
- Service Mesh (OSSM): Istio mTLS, `PERMISSIVE` by default upstream; see the `istio` skill.

## Post-quantum status

- OpenShift 4.20 control plane (Go 1.24) negotiates hybrid `X25519MLKEM768`; etcd links were not yet PQC-enabled at 4.20.
- OpenShift 5.0 enables `X25519MLKEM768` by default in the predefined TLS profiles (not in FIPS mode).
- OSSM 3.3 adds opt-in `X25519MLKEM768` (`COMPLIANCE_POLICY=pqc`, `ecdhCurves`). PQC is not available on FIPS-mode clusters for Service Mesh. No ML-DSA certificates.
- Details: `pqc-security.md`.

## Actions

1. Enable etcd encryption with `aesgcm`, and encrypt and separate etcd backups from the key-bearing `static_kuberesources` archive.
2. Set `tlsSecurityProfile: Modern` (TLS 1.3) on the API server and IngressControllers where clients allow; TLS 1.3 is required for hybrid groups.
3. Enable OSSM PQC on non-FIPS clusters after testing external client support.
4. Decide per cluster whether FIPS mode or PQC wins; they do not coexist for Service Mesh today.

## Verification gaps

- KMS/external key management for etcd encryption and FIPS handling of etcd encryption were not stated on the 4.20 etcd encryption page (2026-12-05).
- Control-plane PQC behavior in FIPS mode is not stated for 4.20 (5.0 ignores the group in FIPS mode).

## Sources

- https://docs.redhat.com/en/documentation/openshift_container_platform/5.0/html/release_notes/ocp-5-0-release-notes (vendor docs source read 2026-12-25)
- https://docs.redhat.com/en/documentation/openshift_container_platform/4.20/html/etcd/etcd-encrypt (fetched 2026-12-05)
- https://docs.redhat.com/en/documentation/openshift_container_platform/4.20/html/installation_overview/installing-fips (located via search 2026-12-05, not fetched)
- https://www.redhat.com/en/blog/deeper-look-post-quantum-cryptography-support-red-hat-openshift-420-control-plane (fetched 2026-12-04)
- https://docs.redhat.com/en/documentation/red_hat_openshift_service_mesh/3.3/html/installing/ossm-pqc-install (fetched 2026-12-04)
