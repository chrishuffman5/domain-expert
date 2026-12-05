# OData Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- OData is a protocol; it stores nothing itself. Data at rest is the backing store behind the service (SQL Server, SAP, Dataverse, etc.): encryption is that product's setting (see the database plugin skills).
- What the OData layer can hold: cached `$metadata` documents, server-side paging continuation tokens in `@odata.nextLink` (`$skiptoken`), `$batch` request bodies in logs, and OAuth/JWT signing keys of the auth stack. Never log `$batch` bodies or full query strings with `$filter` on personal data; keep signing keys in KMS/HSM.
- Client feeds (Power BI, Excel) cache refreshed data and stored credentials in the client product; their at-rest controls are Microsoft's product settings, not OData's.

## Transport encryption

- The OASIS OData 4.01 Protocol spec (Part 1) has a Security Considerations section (12, with 12.1 Authentication); its text was not retrieved this round. TLS is inherited from HTTP.
- ASP.NET Core OData: HTTPS via Kestrel/IIS. Microsoft Learn "Enforce HTTPS": `UseHttpsRedirection` (default 307), `UseHsts` (`max-age` defaults to 30 days; start at one day on first rollout, raise to a year). TLS versions and key exchange come from the OS stack (SChannel on Windows, OpenSSL on Linux); not stated on that page.
- SAP Gateway and cloud gateways terminate TLS per their own vendor settings.
- `$batch` multiplexes many operations over one connection: one interception exposes all of them.

## Post-quantum status

- No PQC aspect in OData. Hybrid ML-KEM depends on the terminator: Windows SChannel hybrid groups are off by default (os plugin `windows-server` / `windows-client` skills); Linux .NET follows OpenSSL (hybrid by default on 3.5+).
- ML-DSA for JOSE is RFC 9964 (Proposed Standard, May 2026); Entra ID / OAuth library support for OData tokens [UNVERIFIED].

## Actions

1. Enforce HTTPS + HSTS on every OData endpoint, including `$metadata` and `$batch`.
2. Terminate on a TLS 1.3 stack with hybrid groups (enable SChannel groups on Windows Server or front with a PQ-capable gateway).
3. Strip `$batch` bodies and PII-bearing query strings from logs; keep tokens short-lived.
4. Encrypt the backing store per its own skill.

## Verification gaps

- OData 4.01 Section 12 wording not retrieved (page truncated). Kestrel TLS defaults not stated on the page read.

## Sources

- https://docs.oasis-open.org/odata/odata/v4.01/odata-v4.01-part1-protocol.html (fetched 2026-12-05, Section 12 not reached)
- https://learn.microsoft.com/en-us/aspnet/core/security/enforcing-ssl (fetched 2026-12-05; updated 2026-12-04)
- https://www.rfc-editor.org/info/rfc9964/ (fetched 2026-12-05)
