# Google Cloud Platform: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

> Research note: this file reuses Google Cloud facts verified on 2026-12-04 by other skills in this marketplace (`gke`, `gcp-iam`, `istio`, `helm`), which read Google's roadmap post "PQC in plaintext". Re-checked 2026-12-05 against the Cloud KMS algorithms page, the default-encryption page and the encryption-in-transit page; remaining [UNVERIFIED] markers had no vendor source. Service depth: `gke` (containers plugin), `gcp-iam` (security plugin).

## Quantum exposure inventory

| Surface | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| Clients/SDKs/gcloud to `*.googleapis.com` (KMS, Secret Manager, Storage, IAM/STS, BigQuery, ...) | TLS key exchange | Harvest-now-decrypt-later (HNDL) | Urgent (server side PQ; client must offer it) |
| Internet clients to external Application/proxy load balancers, Cloud CDN | TLS key exchange | HNDL | Urgent |
| Load balancer to backends, Private Service Connect producers | TLS key exchange | HNDL | High |
| Cloud VPN / HA VPN (IKEv2), Interconnect MACsec | IKE / MKA | HNDL: HA VPN is classical-only; Interconnect MACsec PQ not stated [UNVERIFIED] | High |
| SSH to Compute Engine (`gcloud compute ssh`, OS Login, IAP TCP forwarding) | SSH KEX inside IAP TLS tunnel | HNDL | High (guest OpenSSH decides SSH KEX) |
| Cloud KMS asymmetric decrypt keys (RSA-OAEP), CMEK wrapping | RSA / symmetric | RSA: HNDL; symmetric AES-256: none | High for RSA |
| Service-account keys, Google-issued ID tokens, Certificate Authority Service, Binary Authorization attestations | RSA/ECDSA signatures | Forgery later; long-lived roots matter | Medium |
| Google internal service-to-service (ALTS) | Google-managed | ALTS uses ML-KEM key exchange (Google-controlled) | None for customers |

## Vendor PQC status

- **API endpoints**: Google states `*.googleapis.com` endpoints offer hybrid ML-KEM key exchange. This includes `iam`, `sts`, and `iamcredentials.googleapis.com`. [Google Cloud roadmap blog]
- **Load balancing**: Application and proxy Network Load Balancers offer `X25519MLKEM768` (TLS 1.3) **by default since October 2026**. The SSL policy field `post-quantum-key-exchange` set to `DEFERRED` turns it off only until October 2027, after which it is always on. [Cloud Load Balancing post-quantum TLS docs]
- **Cloud KMS**: quantum-safe keys are GA for ML-KEM (key encapsulation), ML-DSA and SLH-DSA (signatures). [Google Cloud roadmap blog] Algorithms (gcloud name / REST): `pq-sign-ml-dsa-44|65|87` (`PQ_SIGN_ML_DSA_*`, plus `-external-mu` variants), `pq-sign-slh-dsa-sha2-128s`, `pq-sign-hash-slh-dsa-sha2-128s-sha256` under purpose `asymmetric-signing`; `kem-xwing` (X-Wing = ML-KEM-768 + X25519, marked Recommended), `ml-kem-768`, `ml-kem-1024` under purpose `key-encapsulation`. All are listed for the **SOFTWARE protection level only** (no HSM, single-tenant HSM or EKM). [Cloud KMS algorithms page]
- **Roadmap**: Google's roadmap lists further products for 2026/2027, including "GKE service mesh" PQC. [Google Cloud roadmap blog] HA VPN is classical-only and ALTS uses ML-KEM [encryption-in-transit doc]; Cloud HSM has no PQ algorithms (KMS algorithms page lists them for SOFTWARE only); Certificate Authority Service ML-DSA CAs [UNVERIFIED].
- **GKE**: no GKE-specific endpoint statement, but GKE 1.33+ runs Kubernetes built with Go 1.24+, which defaults to `X25519MLKEM768`. [Kubernetes blog; see `gke` skill]
- **Signatures in identity**: Google has announced no ML-DSA signing for service-account keys or Google-issued OIDC/ID tokens [UNVERIFIED: absence only].

## Configuration

```bash
# 1. Cloud KMS: discover the PQ algorithm identifiers your gcloud version knows, then create keys
gcloud kms keys create --help | grep -iE 'ml-dsa|slh-dsa|ml-kem|xwing'   # confirm your gcloud knows them
gcloud kms keys create release-signing --keyring=kr --location=global \
  --purpose=asymmetric-signing --default-algorithm=pq-sign-ml-dsa-65 --protection-level=software
gcloud kms keys create pq-kem --keyring=kr --location=global \
  --purpose=key-encapsulation --default-algorithm=kem-xwing --protection-level=software

# 2. Load balancers: hybrid ML-KEM is on by default since October 2026. Verify no SSL policy attached
#    to an HTTPS/SSL proxy sets post-quantum-key-exchange to DEFERRED (honored only until October 2027).
#    Separately, retire TLS 1.0/1.1 with a RESTRICTED SSL policy; hybrid ML-KEM is only negotiated on TLS 1.3.
gcloud compute ssl-policies list
gcloud compute ssl-policies describe POLICY_NAME   # inspect the post-quantum key exchange setting
gcloud compute ssl-policies create pq-modern --profile=RESTRICTED --min-tls-version=1.2
gcloud compute target-https-proxies update my-proxy --ssl-policy=pq-modern
```

Inherited client stacks: gcloud/Cloud SDK Python on OpenSSL 3.5+ hosts, Go 1.24+ client libraries and Terraform google provider (go.mod `go` line >= 1.24), Node 22.20+/24.9+, Java once JEP 527 ships (Candidate, no target release as of 2026-12), .NET 10. Never pin client curve/group lists without `X25519MLKEM768`. Use symmetric Cloud KMS keys for CMEK.

## Verification

```bash
# googleapis.com endpoints (expect X25519MLKEM768 from an OpenSSL 3.5+ client)
openssl s_client -connect cloudkms.googleapis.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group

# Your external load balancer (expect X25519MLKEM768 unless its SSL policy defers PQ)
openssl s_client -connect www.example.com:443 -servername www.example.com -tls1_3 -groups X25519MLKEM768:X25519 </dev/null 2>&1 | grep -i group

# Cloud KMS keys whose purpose is asymmetric decryption (HNDL candidates)
gcloud kms keys list --keyring=kr --location=global \
  --format='table(name, purpose, versionTemplate.algorithm)' | grep -i ASYMMETRIC_DECRYPT

# Long-lived user-managed service-account keys (signature exposure; prefer Workload Identity Federation)
gcloud iam service-accounts keys list --iam-account=sa@proj.iam.gserviceaccount.com --managed-by=user
```

## Interim hardening

- Always verify external Application/proxy load balancers are not deferring PQ: it is on by default since October 2026, and an SSL policy with `post-quantum-key-exchange: DEFERRED` turns it off until October 2027. Use `DEFERRED` only as a short-lived compatibility workaround.
- Keep Cloud KMS CMEK keys symmetric (AES-256); migrate RSA-OAEP `ASYMMETRIC_DECRYPT` usage for long-lived data to symmetric envelope encryption or Cloud KMS ML-KEM.
- Use Private Service Connect/Private Google Access for API traffic and keep backend legs private.
- Replace user-managed service-account keys with Workload Identity Federation and short-lived tokens.
- Build Compute Engine images on distributions whose OpenSSH defaults to `mlkem768x25519-sha256` (Debian 13, Ubuntu 26.04, RHEL 10.1+) and use IAP tunnels instead of public SSH.
- Inventory Certificate Authority Service roots and Binary Authorization attestors for later ML-DSA migration; keep certificate lifetimes short.

## Gaps and roadmap

- Load balancer client-leg PQ is on by default (deferrable until October 2027); backend leg and Cloud CDN origin PQ not documented [UNVERIFIED].
- Cloud VPN/HA VPN: classical only (no ML-KEM IKEv2). Cloud HSM/EKM: no PQ algorithms. Certificate Authority Service ML-DSA [UNVERIFIED].
- GKE service mesh PQC is on the 2026/2027 roadmap, not shipped.
- No PQC TLS certificates from public CAs (CA/Browser Forum has not allowed them).

## Sources

- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04, wave-1 research)
- https://docs.cloud.google.com/kms/docs/algorithms (fetched 2026-12-05)
- https://docs.cloud.google.com/docs/security/encryption-in-transit (verified 2026-12-05, earlier round; ALTS ML-KEM, HA VPN classical)
- https://docs.cloud.google.com/load-balancing/docs/post-quantum-tls (fetched 2026-12-05; LB PQ default-on since October 2026, `DEFERRED` until October 2027)
- https://www.kubernetes.dev/blog/2025/07/18/pqc-in-k8s/ (fetched 2026-12-04, wave-1 research; Go 1.24 default `X25519MLKEM768`)
- https://go.dev/doc/godebug (fetched 2026-12-04, wave-1 research; `tlsmlkem` GODEBUG)
- https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final , https://csrc.nist.gov/pubs/fips/205/final (NIST standards; not re-fetched)
