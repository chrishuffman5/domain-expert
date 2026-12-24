# WireGuard Encryption and Post-Quantum Status

> Baseline from wireguard.com fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the implementation in use (kernel module, wireguard-go, Windows client). Detailed PQC inventory: `pqc-security.md`.

## Storage encryption

- WireGuard stores no traffic. Its only state at rest is configuration: the interface `PrivateKey`, peer public keys and optional `PresharedKey` values, usually in `/etc/wireguard/<if>.conf` (wg-quick) or the platform's network manager.
- These files are plaintext; protection is file permissions (root-only, mode 600) plus disk encryption. Management platforms (Tailscale, NetBird, Netmaker, Firezone) hold keys in their own stores; see their docs.

## Transport encryption

- One fixed suite, no negotiation: `Noise_IKpsk2_25519_ChaChaPoly_BLAKE2s`. Curve25519 ECDH, ChaCha20-Poly1305 (RFC 7539 AEAD) for data, BLAKE2s (RFC 7693) for hashing, HKDF (RFC 5869) for key derivation.
- Session keys rotate via a new handshake "every few minutes" (timer constants `REKEY_AFTER_TIME`, `REJECT_AFTER_TIME`, `REKEY_AFTER_MESSAGES`); ephemeral and session keys are zeroed after `REJECT_AFTER_TIME * 3` without new keys.
- Optional 32-byte pre-shared key mixed into the handshake; when unused it is all zeros.
- No TLS anywhere in the data plane. Control planes of orchestration platforms use TLS and inherit their own stacks.
- Not a FIPS 140-3 validated suite; use IPsec where FIPS/CNSA 2.0 is mandated.

## Post-quantum status

- wireguard.com mentions no ML-KEM or Kyber. Its only PQ measure is the optional PSK, described as an extra symmetric layer "for, say, post-quantum resistance".
- Without a secret PSK, a recorded handshake (X25519) is harvest-now-decrypt-later exposed; static public keys could be inverted by a future CRQC.
- PSK rotation by an external PQ key exchange (e.g. the community project Rosenpass) is outside WireGuard; see `pqc-security.md` (claims there are [UNVERIFIED]).

## Actions

1. Set a unique `PresharedKey` (`wg genpsk`) on every peer pair; verify with `wg show <if> preshared-keys` (no `(none)` entries).
2. Distribute and rotate PSKs out of band or over a PQ-protected channel, never over classical-only TLS/SSH.
3. Keep config files root-only (mode 600) on encrypted disks; never commit private keys or PSKs.
4. Secure orchestration control planes with hybrid ML-KEM TLS where the platform supports it; use IPsec with ML-KEM (RFC 9370) where standardized PQC is required.

## Verification gaps

- wireguard.com gives no numeric values for the rekey timers on the protocol page; the whitepaper was not re-fetched.
- No statement on encrypting key material at rest beyond the config file.

## Sources

- https://www.wireguard.com/protocol/ (fetched 2026-12-05)
- https://www.wireguard.com/papers/wireguard.pdf (whitepaper; not re-fetched)
