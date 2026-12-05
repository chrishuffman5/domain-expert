# Wiz: PQC Readiness

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Wiz is a posture tool. It does not negotiate TLS for your workloads; it finds where quantum-vulnerable cryptography is used and ranks it. What is actually negotiated is decided by the cloud load balancer, CDN, gateway, or the workload's TLS library.

## Quantum exposure inventory (what Wiz looks at)

Per the Wiz for PQC Readiness announcement (2026-05-18), the inventory covers:

| Inventory source | Examples | Risk class |
|---|---|---|
| Cloud-managed service configuration | AWS KMS, load balancers, API gateways | HNDL (listener key exchange); signature (KMS signing keys) |
| Protocols in transit | TLS and SSH on public endpoints | HNDL: most urgent when internet-exposed |
| Certificates and SSH keys | Algorithm and key length | Signature/authentication; weak RSA is urgent today |
| Crypto libraries and primitives | Libraries in container images and third-party apps ("Shadow Cryptography") | HNDL if they terminate TLS without ML-KEM |
| Code | IaC templates and host configuration | Prevents new classical-only deployments |

Only AWS KMS is named explicitly; the post says "multi-cloud" without naming Azure or GCP coverage for PQC checks. Per-cloud coverage is [UNVERIFIED].

## Vendor PQC status

- **Wiz for PQC Readiness:** GA for all Wiz customers; included in Wiz Cloud and in Wiz for Gov (FedRAMP High). Inventory accuracy improves with Wiz Code, Wiz Runtime Sensor, and Wiz DSPM.
- **PQC Readiness Framework**, three phases:
  1. "Legacy Resiliency (Urgent)": weak RSA keys, 3DES, RC4, insecure TLS/SSH configurations (also SHA-1, TLS 1.1).
  2. "HNDL Risk (Immediate)": checks for PQC key encapsulation (ML-KEM) on exposed key exchange.
  3. "Identity and Signature Resiliency (Long-Term)": RSA/ECC in certificates and PKI.
- **UI surfaces:** PQC Lens (overview, can enforce guardrails in CI/CD), PQC Stages Widget, PQC Readiness Assessment, Cryptographic Readiness board, Cryptographic Readiness Champion Center.
- **Data model:** PQC support fields at the technology and hosted technology level, so technologies in the inventory carry a PQC-support attribute.
- **CBOM:** a cryptographic bill of materials can be generated from the inventory for reporting.
- **Toxic combinations:** PQC findings are correlated in the Security Graph with exposure, reachability, and data impact.
- **PQC Tester:** a public tool that checks whether a domain negotiates PQC key exchange.

## Configuration: running a PQC program in Wiz

1. Open the Cryptographic Readiness board and PQC Lens; record the baseline per phase as the program KPI.
2. Turn on the sensors that feed the inventory: Wiz Code (IaC/repos) for shift-left, the Runtime Sensor on hosts/clusters that terminate TLS, DSPM to tag which endpoints front sensitive data.
3. Triage phase 1 (legacy) to zero first; these are exploitable classically today.
4. For phase 2 (HNDL), filter to internet-exposed resources with sensitive data reachable (Security Graph). Typical fixes:
   - AWS ALB/NLB: move listeners to an `ELBSecurityPolicy-TLS13-*-PQ-2025-09` policy.
   - Azure Front Door Standard/Premium: hybrid ML-KEM is the default on the client leg; App Gateway has no documented PQ option, so front it or accept the gap.
   - GCP load balancers: PQ TLS is on by default since October 2026; flag SSL policies with `post-quantum-key-exchange: DEFERRED`.
   - Workloads: upgrade to OpenSSL 3.5+, Go 1.24+ (with `go` >= 1.24 in go.mod), or rustls with aws-lc-rs (Java waits on JEP 527, a Candidate with no target release as of 2026-12); OpenSSH 10.0+ for SSH (`mlkem768x25519-sha256`).
5. Enforce through PQC Lens guardrails in CI/CD so new IaC cannot ship classical-only listener policies.
6. Where the built-in checks miss a case (for example a specific CloudFront or API gateway policy), write a custom Cloud Configuration Rule or graph query on the resource's TLS policy field. Wiz has not published PQC-specific rule IDs or query examples; field names depend on the resource type [UNVERIFIED].
7. Export the CBOM on a schedule as audit evidence; reconcile it against HSM/PKI inventory (`pki` skill), which Wiz does not see.

## Verification

- Re-scan and confirm the issue closes in the PQC Readiness Assessment; do not rely on the IaC change alone.
- Prove negotiation independently:
  ```bash
  openssl s_client -connect app.example.com:443 -groups X25519MLKEM768 -tls1_3 </dev/null 2>&1 \
    | grep -E 'Negotiated TLS1.3 group|Server Temp Key'
  ssh -Q kex | grep mlkem   # client support; then ssh -vv host 2>&1 | grep 'kex: algorithm'
  ```
- Spot-check public domains with the Wiz PQC Tester.

## Interim hardening (where PQC is not yet possible)

- Remove legacy crypto first (phase 1): RSA < 2048, 3DES/RC4, TLS < 1.2, SHA-1 signatures.
- Move listeners to TLS 1.3-only or TLS 1.3-preferred policies so the PQ switch is one parameter.
- Shorten certificate and key lifetimes and automate renewal.
- Put a PQ-capable proxy/CDN in front of classical-only services that handle long-lived sensitive data.

## Gaps and roadmap

- No published list of PQC rule IDs, per-cloud coverage, or CBOM format (CycloneDX or other) [UNVERIFIED].
- Agentless scanning only sees libraries on disk; whether a library is actually used for TLS needs the Runtime Sensor or manual confirmation.
- HSM internals, SaaS endpoints, and on-prem PKI are outside the inventory.

## Sources

- https://wiz.io/blog/wiz-for-pqc-readiness (fetched 2026-12-04)
- https://wiz.io/academy/cloud-security/post-quantum-cryptography (located via search 2026-12-04, not fetched; educational, not product documentation)
- https://docs.aws.amazon.com/securityhub/latest/userguide/elb-controls.html (fetched 2026-12-04; PQ ELB policy names)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (verified by wave-1 research, 2026-12-04)
- https://docs.cloud.google.com/load-balancing/docs/post-quantum-tls (fetched 2026-12-05; GCP LB PQ default-on since October 2026)
