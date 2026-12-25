# WireGuard Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| WireGuard component | Crypto | Quantum risk | Priority |
|---|---|---|---|
| Handshake (Noise_IKpsk2): static-static, static-ephemeral, ephemeral-ephemeral X25519 | Curve25519 ECDH | Harvest-now-decrypt-later (HNDL): a CRQC recovers session keys from a recorded handshake **unless a secret PSK was mixed in** | **Urgent** |
| Static public keys | Curve25519 | Public keys are often not secret (configs, coordination servers); a CRQC derives the private key and can impersonate the peer | High (live attack once CRQC exists) |
| Optional PresharedKey (`psk` in the `psk2` Noise modifier) | 256-bit symmetric, mixed into the handshake KDF | Not exposed to Shor; this is WireGuard's built-in PQ hedge | Use it |
| Transport data | ChaCha20-Poly1305, BLAKE2s | Symmetric; Grover only, 256-bit keys are adequate | None |
| Cookie / DoS (mac1/mac2) | BLAKE2s, XChaCha20-Poly1305 | Symmetric | None |
| Control planes (Tailscale, Headscale, Netmaker, NetBird, Firezone) | TLS to coordination server, node-key distribution | HNDL on the control channel; key distribution integrity | Inherited from the platform |

WireGuard has no algorithm negotiation: the construction is fixed as `Noise_IKpsk2_25519_ChaChaPoly_BLAKE2s`, and wireguard.com mentions no ML-KEM or Kyber; it describes the optional pre-shared key as mixed into the public-key crypto "for, say, post-quantum resistance" (an all-zero 32-byte value when unused). There is no way to add ML-KEM to the protocol itself. PQ protection comes only from a secret PSK, either static or rotated by a PQ key-exchange daemon.

## Status

| Option | What it gives | Status |
|---|---|---|
| Static PSK (`wg genpsk`, `PresharedKey =`) | Handshake secrecy survives a CRQC as long as the PSK stays secret and was distributed out of band | Built into every WireGuard implementation (kernel, wireguard-go, Windows, BoringTun) |
| Rosenpass | PQ authenticated key exchange in a separate daemon; writes a fresh symmetric key into WireGuard's PSK slot every two minutes; "hybrid security" (no less secure than WireGuard alone) | Separate community project, not part of WireGuard [UNVERIFIED: project claims; its repository is logged for owner vetting] |
| Rosenpass algorithms | Classic McEliece (static) + Kyber (ephemeral) per the Rosenpass whitepaper | [UNVERIFIED] not confirmed in a fetched source; check whether the current release has moved from Kyber to ML-KEM |
| NetBird | Integrates Rosenpass as an opt-in quantum-resistance mode | [UNVERIFIED: NetBird docs page logged for owner vetting; flags not checked] |
| Commercial WireGuard VPNs (Mullvad, NordVPN NordLynx, others) | Provider-specific PQ key exchange that feeds the WireGuard PSK | [UNVERIFIED] provider claims, not reviewed here |
| Tailscale | No PQ handshake or PSK option documented | [UNVERIFIED] |
| FIPS | WireGuard primitives (Curve25519, ChaCha20, BLAKE2s) are not a FIPS 140-3 validated suite | Use IPsec with ML-KEM where FIPS/CNSA 2.0 compliance is required |

## Configuration

### Static PSK (all deployments)

```bash
wg genpsk > psk-a-b.key            # one PSK per peer pair, never shared across pairs
chmod 600 psk-a-b.key
```

```ini
[Peer]
PublicKey = <peer public key>
PresharedKey = <contents of psk-a-b.key>
AllowedIPs = 10.0.0.2/32
```

Or at runtime: `wg set wg0 peer <pubkey> preshared-key ./psk-a-b.key`.

Rules:
- Always distribute PSKs over a channel that is not itself classical-only (in person, an existing PQ tunnel, a secrets manager reached over hybrid-ML-KEM TLS). Sending a PSK over a classical TLS/SSH session re-exposes it to HNDL.
- Always use a unique PSK per peer pair and rotate it on a schedule (static PSKs never rotate on their own).
- Never treat a PSK as authentication; it only adds a secret to key derivation. Peer identity still rests on Curve25519 static keys.

### Rosenpass (rotating PQ PSK)

- `rp` frontend runs alongside WireGuard and manages both interfaces; it allocates two UDP ports (Rosenpass on N, WireGuard on N+1).
- Each peer exchanges Rosenpass public keys (large, McEliece-sized) in addition to WireGuard public keys; key generation and peer setup are documented under `rp help` / `rosenpass help`.
- `rp` runs as root and holds both private keys; for production, run Rosenpass in stand-alone mode isolated in a container/jail/VM and let it write the PSK into WireGuard.
- Allow the extra UDP port through firewalls; failures leave WireGuard running on its last PSK, so alert on stale PSK rotation.

## Verification

- `wg show wg0 preshared-keys` -- lists the PSK per peer (`(none)` means no PQ hedge on that peer). Treat the output as secret.
- `wg show wg0 latest-handshakes` -- an active tunnel re-handshakes about every 2 minutes; with Rosenpass, the PSK value should change about every two minutes (compare hashes, never log the key).
- `wg showconf wg0 | grep -c PresharedKey` against the peer count to find peers without PSKs.
- Rosenpass daemon logs / `journalctl -u rosenpass*` for key-exchange success and timeouts.

## Interim hardening

- Add a PSK to every peer now; it is free and closes the HNDL gap for the handshake.
- Treat static public keys as sensitive in high-threat environments (do not publish them unnecessarily).
- For orchestration platforms, secure the control plane with hybrid ML-KEM TLS (OpenSSL 3.5+, Go 1.24+ default `X25519MLKEM768`) since it distributes keys.
- Where compliance needs standardized PQC (FIPS 203, CNSA 2.0), use IPsec with RFC 9370 ML-KEM instead of WireGuard.

## Gaps and roadmap

- No upstream WireGuard protocol change for PQC; the WireGuard design relies on the PSK slot.
- Rosenpass security proof still in progress; algorithm choice in current release [UNVERIFIED].

## Sources

- https://www.wireguard.com/protocol/ (WireGuard protocol and PSK mode; fetched 2026-12-05)
- https://www.wireguard.com/papers/wireguard.pdf (WireGuard whitepaper, PSK post-quantum rationale; not re-fetched)
- https://csrc.nist.gov/pubs/fips/203/final (NIST FIPS 203)
