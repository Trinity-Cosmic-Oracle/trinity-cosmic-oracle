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

- `src/ITrinityOracleV2.sol` — interface of the live contract. Do not change signatures.
- `src/TrinityConsumer.sol` — base contract every example inherits.
- `src/ScheduledRaffle.sol`, `src/RandomJury.sol`, `src/TournamentSeeding.sol`, `src/NftReveal.sol` — starters.
- `test/mocks/MockTrinityOracle.sol` — local stand-in; `deliver()` and `reject()` play the operator and validator.
- `skills/trinity-cosmic-oracle/SKILL.md` — full integration guide for agents.

## Facts that must stay correct

- Service contract (same address on Base 8453 and Arbitrum One 42161): `0xf6D7335C95239DD697518e575cb0caFD5560099c`
- Price: flat $2.50 per draw in Circle USDC or quoted ETH (`quoteEthFee()`), plus gas. No LINK, no subscription.
- Fixed source terms `requestHash`: `0x3d823e84110f9acee2dc0c0108d24732c8817cff92d838b32ac7e61bcd02f083` (any other value is refunded by the operator). Use `nonce` as a unique per-order salt.
- Deadline: payment time + 17 minutes (1020 s). Maximum 3 hours.
- Result: usually 2-3 minutes after payment; provisional for a 5-minute challenge window (`challengeUntil`). Use it only when state is Delivered or RevenuePaid AND `block.timestamp > challengeUntil`.
- No callback. The consumer reads `requests(requestId)` later (pull model). Not ABI-compatible with Chainlink VRF.
- Refunds: if nothing is delivered by the deadline, or a validator rejects the result, the payer calls `claimRefund(requestId)`. The payer is the contract that called `request`, so the consumer contract must expose that call and a way to withdraw ETH.
- ETH overpayment becomes withdrawable credit (`withdrawCredit(0, amount)`), not revenue. Send `quoteEthFee()` plus about 2%.
- USDC: Base `0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913`, Arbitrum One `0xaf88d065e77c8cC2239327C5EDb3A432268e5831`; 2.5 USDC = `2_500_000`.
- Good fit: scheduled raffles, NFT allowlists and reveals, tournament seeding, DAO / jury / reviewer selection. Not a fit: instant dice or same-block games.

## Rules for code you write

- Freeze all inputs before requesting randomness.
- Use `drawStatus()`; act only on `Ready`.
- Always give the consumer a refund path (`claimDrawRefund`) and an owner withdrawal (`withdrawFunds`).
- One-time finalization guard on every draw.
- Keep the fixed `SOURCE_TERMS_HASH`; never derive it from application data.
- Do not describe the service as faster, cheaper or post-quantum compared with other oracles; state the facts above.
