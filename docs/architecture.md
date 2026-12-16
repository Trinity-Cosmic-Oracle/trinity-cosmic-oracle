# System Architecture & Cryptographic Boundaries

Live interactive view: [https://trinityoracle.dev/architecture](https://trinityoracle.dev/architecture)

## Two-System Split (Zero Entropy Mixing)

| Property | System A · Paid Mainnet Randomness | System B · Public Cosmic Beacon |
| --- | --- | --- |
| **Contracts / Endpoints** | `TrinityOracleV2` (`0xf6D7335C...`) & `TrinityFastLaneV1` (`0x71F0Ab18...`) on Base (8453) & Arbitrum One (42161) | `https://trinityoracle.dev/api/beacon/current` & `/beacon` |
| **Entropy Source** | Future League of Entropy `drand` quicknet round (threshold BLS12-381) | OS CSPRNG (`os.urandom`) + 7 public NOAA SWPC feeds |
| **Cryptographic Proof** | Fast Lane: on-chain EIP-2537 BLS12-381 · Scheduled: public manifest + 5-min challenge window | Ed25519 signature (`ed25519:35990a67d1f6e2a1`), SHA-256 hash chain, 7-leaf Merkle tree |
| **Adversarial Use** | Yes — raffles, games, NFT reveals, DAO juries, Seed Anchor | **No** — public provenance & audit demos only (`usage_boundary` enforced) |

## 4-Layer Verification Stack

1. **Ingestion Attestation:** NOAA SWPC feeds are hashed (`response_sha256`) and freshness-gated (-60 s to 900 s, max 600 s cross-metric skew) before entering derivation.
2. **Deterministic Derivation:** `cosmic-quantization/v1` uses exact integer BigInt math (`Q = 2^32 - 1`, 8 rounds × 5 metrics) with bit-for-bit parity across Python, browser Web Crypto, and `@trinity-cosmic-oracle/sdk`.
3. **Cryptographic Seal:** Ed25519 packet signatures for Beacon; EIP-2537 BLS12-381 on-chain verification for Fast Lane v1.
4. **Independent Witness:** Hourly public Beacon head checkpoints commit to branch-protected [Trinity-Cosmic-Oracle/beacon-witness](https://github.com/Trinity-Cosmic-Oracle/beacon-witness) with zero key material.

## Classical vs. Post-Quantum Honest Boundaries

- **drand quicknet (BLS12-381)** and **Beacon Ed25519** are **classical** asymmetric signature schemes (not quantum-resistant against Shor's algorithm).
- **SHA-256 & Keccak-256** provide ~128-bit symmetric security against Grover search.
- **ML-DSA-87 (FIPS 204):** Neither live mainnet contracts nor live Cosmic Beacon packets currently use or claim post-quantum ML-DSA-87 signatures.

## Engineered Safety Caps

- **Fast Lane Callback Gas Cap:** ≤ 150,000 gas (isolated revert does not block fulfillment).
- **Relayer Gas Ceiling:** Pauses above `0.10 gwei` on Base/Arbitrum.
- **Claimable Refunds:** 3 minutes on Fast Lane (`claimFastRefund`), 17 minutes on Scheduled v2 (`claimRefund`).
- **NOAA Gate:** 900 s freshness window, 600 s max observation skew; fails closed (`PAUSED`) without synthetic replacement.
