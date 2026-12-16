# Cosmic Entropy Beacon (Public Space-Weather Provenance)

> **Strict Separation Boundary:** The Cosmic Entropy Beacon is a **free, public 60-second space-weather provenance ledger** (System B). It is **NOT a VRF** and is **never mixed** into paid `TrinityOracleV2` or `TrinityFastLaneV1` mainnet randomness draws (System A). For adversarial on-chain randomness, raffles, NFT reveals, or casino outcomes, always use [Fast Lane v1](fast-lane.md), [Scheduled v2](quickstart-base-arbitrum.md), or [Seed Anchor](seed-anchor-casinos.md).

## Overview

Every 60 seconds, the Beacon publishes a signed JSON packet (`cosmic-entropy-beacon/v1`) chained by SHA-256 (`previous_packet_hash`) and sealed with Ed25519 (`ed25519:35990a67d1f6e2a1`):

1. **OS CSPRNG bytes (`random_value`)**: 32 bytes from `os.urandom` (operator-trusted; not NIST-certified).
2. **7 live NOAA SWPC feeds (`cosmic_context`)**: solar wind speed, planetary Kp index, proton flux (≥10 MeV), electron flux (≥2 MeV), IMF Bz (GSM), solar X-ray flux, and GOES magnetometer. Each feed is hashed (`response_sha256`), freshness-checked (-60 s to 900 s), and individually attested. Stale or offline feeds fail closed without synthetic replacement.
3. **Deterministic quantization & 7-leaf Merkle tree (`cosmic-quantization/v1`)**: fixed-point BigInt integer arithmetic (`Q = 2^32 - 1`, 8 rounds × 5 metrics) produces `quantized_uint32`, 7 domain-separated SHA-256 leaves (`OBS1`, `PAR1`, `OUT1`), `merkle_root`, and `value_hex`.

## Preserved Lifetime Sequence & Mainnet Launch Chapter

- **Signed Lifetime Sequence:** Continuous, immutable, append-only Ed25519-signed packet sequence starting at `#1` (past `#79,300+`). Historical sequences are never reset or renumbered.
- **Mainnet Launch Chapter (Display Metadata):** Counts signed Beacon packets published since the **December 3, 2026 mainnet launch baseline at lifetime sequence `#59,478`**. This counter measures Beacon packets only (never purchases or revenue) and is display metadata outside the signed packet payload.

## Independent Verification (Zero-Trust)

- **Live Browser Inspector & 1-Bit Tamper Verifier:** [https://trinityoracle.dev/beacon](https://trinityoracle.dev/beacon)
- **CLI Verifier (`@trinity-cosmic-oracle/sdk` v1.2.0+):**
  ```bash
  npx @trinity-cosmic-oracle/sdk verify-beacon
  npx @trinity-cosmic-oracle/sdk verify-beacon 59478
  ```
- **Public Off-Server GitHub Witness (Zero Key Material):** [https://github.com/Trinity-Cosmic-Oracle/beacon-witness](https://github.com/Trinity-Cosmic-Oracle/beacon-witness) — branch-protected public mirror recording hourly head checkpoints and monthly JSONL logs.
- **Read-Only MCP Tools (`v2.3.0` Remote / `v1.2.0` Local):** `get_cosmic_beacon_latest` (includes machine-readable `usage_boundary` agent circuit breaker) and `get_beacon_health`.
