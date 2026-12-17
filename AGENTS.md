# AGENTS.md

Guidance for coding agents (Claude Code, Cursor, Copilot, Codex and others) working in this repository or adding Trinity Cosmic Oracle randomness to another project.

## Build and test

```bash
git submodule update --init --recursive   # forge-std
forge build
forge test                                 # local tests with test/mocks/MockTrinityOracle.sol
BASE_RPC_URL=https://base-rpc.publicnode.com forge test --match-contract LiveContract -vv   # reads the live contract
```
Solidity 0.8.24, Foundry. All tests must pass before a change is complete.

## Layout

- `src/ITrinityOracleV2.sol` — Scheduled v2 live contract interface. Do not change signatures.
- `src/ITrinityFastLaneV1.sol` — Fast Lane v1 live contract interface (`ITrinityFastLaneV1` + `ITrinityFastCallback`). Do not change signatures.
- `src/TrinityConsumer.sol` — Scheduled v2 base contract every scheduled example inherits.
- `src/FastDice.sol` — Fast Lane v1 callback starter (50-draw $2.50 pack, `requestFast`, `trinityFulfill`, 3-min refund).
- `src/ScheduledRaffle.sol`, `src/RandomJury.sol`, `src/TournamentSeeding.sol`, `src/NftReveal.sol` — scheduled starters.
- `test/mocks/MockTrinityOracle.sol`, `test/mocks/MockTrinityFastLane.sol` — local test stand-ins.
- `docs/fast-lane.md` — Fast Lane v1 integration and verification guide.
- `docs/cosmic-salting.md` — Pre-Committed Cosmic Salting (`TRINITY_COSMIC_SALT_V1`) Solidity + TypeScript guide and honest cryptographic boundary.
- `skills/trinity-cosmic-oracle/SKILL.md` — full integration guide for agents.

## Facts that must stay correct

- Scheduled v2 & Seed Anchor contract (same address on Base 8453 and Arbitrum One 42161): `0xf6D7335C95239DD697518e575cb0caFD5560099c`
- Fast Lane v1 contract (same address on Base 8453 and Arbitrum One 42161): `0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3`
- Three $2.50 tiers (paid in Circle USDC or TWAP-quoted ETH, plus gas; no LINK, no subscription):
  1. 1 Scheduled Draw ($2.50 flat): pull model (no callback), 2-3 min delivery + 5-min finality window (`challengeUntil`), 17-min full refund via `claimRefund(requestId)`.
  2. 1 Seed Anchor ($2.50 flat): off-chain casino/raffle seed anchoring on Scheduled v2.
  3. 50 Fast-Lane Draws ($2.50 pack / $0.05 single): on-chain EIP-2537 BLS12-381 verification over drand quicknet, ~4.5 s measured median delivery, push callback `trinityFulfill(uint256,bytes32)` capped at 150,000 gas (or pull via `requests(uint256)`), automatic 3-min refund via `claimFastRefund(uint256)`.
- Scheduled v2 fixed source terms `requestHash`: `0x3d823e84110f9acee2dc0c0108d24732c8817cff92d838b32ac7e61bcd02f083` (any other value is refunded by the operator). Use `nonce` as a unique per-order salt.
- Pre-Committed Cosmic Salting (optional on Scheduled v2, zero contract redeploy): `nonce = keccak256(abi.encode("TRINITY_COSMIC_SALT_V1", beaconPacketHash, userSalt))` pre-committed at payment time (`>= 60 s` before the future `drand` round exists). League of Entropy `drand` quicknet supplies 100% of unpredictability; pre-committed NOAA telemetry supplies verifiable physical-world provenance. Standalone Beacon outputs are never a VRF.
- Plain Markdown specs for AI crawlers: `https://trinityoracle.dev/llms-full.txt`, `/index.md`, `/architecture.md`, `/beacon.md`, `/fast-lane.md`.
- Scheduled v2 deadline: payment time + 17 minutes (1020 s). Maximum 3 hours.
- ETH overpayment becomes withdrawable credit (`withdrawCredit(0, amount)` on v2; `withdrawRefundCredit(1, amount)` on Fast Lane v1). Send quote + ~2%.
- USDC: Base `0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913`, Arbitrum One `0xaf88d065e77c8cC2239327C5EDb3A432268e5831`; 2.5 USDC = `2_500_000`.
- Good fit: scheduled raffles, NFT allowlists/reveals, tournament seeding, DAO/jury selection, off-chain Seed Anchor, and fast on-chain dice/games (~4.5 s median callback). Not a fit: callbacks requiring >150,000 gas, or sub-2-second same-block games.

## Rules for code you write

- Freeze all inputs before requesting randomness.
- Use `drawStatus()`; act only on `Ready`.
- Always give the consumer a refund path (`claimDrawRefund`) and an owner withdrawal (`withdrawFunds`).
- One-time finalization guard on every draw.
- Keep the fixed `SOURCE_TERMS_HASH`; never derive it from application data.
- Do not describe the service as faster, cheaper or post-quantum compared with other oracles; state the facts above.
