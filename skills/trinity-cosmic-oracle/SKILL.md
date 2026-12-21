---
name: trinity-cosmic-oracle
description: Cosmic-fused, verifiable on-chain randomness for smart contracts on Base and Arbitrum One — binding 7 live NOAA satellite feeds (hashed every 60s into an append-only SHA-256 Merkle tree) to future drand quicknet pulses in three $2.50 flat tiers: 1 Scheduled Draw (optional TRINITY_COSMIC_SALT_V1), 1 Seed Anchor, and 50 Fast-Lane Draws ($0.05/draw, ~4.5 s median EIP-2537 BLS12-381 push callback). No LINK token, no subscription.
---

# Trinity Cosmic Oracle

Each draw is locked to a future public drand quicknet round, so no one (including the operator) can know or choose it in advance. Orders are independently checkable at https://trinityoracle.dev.

## Facts

- Scheduled v2 & Seed Anchor contract (Base 8453 & Arbitrum One 42161): `0xf6D7335C95239DD697518e575cb0caFD5560099c`
- Fast Lane v1 contract (Base 8453 & Arbitrum One 42161): `0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3`
- Three $2.50 tiers (Circle USDC or quoted ETH, plus gas; no LINK, no subscription):
  - **1 Scheduled Draw ($2.50 flat):** pull model (no callback), 2-3 min delivery + 5-min finality window (`challengeUntil`), 17-min full refund (`claimRefund`).
  - **1 Seed Anchor ($2.50 flat):** off-chain provably fair casino/raffle seed anchoring on Scheduled v2.
  - **50 Fast-Lane Draws ($2.50 pack / $0.05 single):** on-chain EIP-2537 BLS12-381 verification over drand quicknet, ~4.5 s measured median delivery, push callback `trinityFulfill(uint256,bytes32)` capped at 150,000 gas (or pull via `requests(uint256)`), automatic 3-min refund (`claimFastRefund`).
- Scheduled v2 fixed source terms `requestHash`: `0x3d823e84110f9acee2dc0c0108d24732c8817cff92d838b32ac7e61bcd02f083`. Use `nonce` as a unique per-order salt.
- Optional Pre-Committed Cosmic Salting (Scheduled v2, zero contract redeploy): `nonce = keccak256(abi.encode("TRINITY_COSMIC_SALT_V1", beaconPacketHash, userSalt))` via `cosmicSaltNonce()` (`@trinity-cosmic-oracle/sdk` >= 1.3.0). `drand` quicknet provides 100% of unpredictability; NOAA telemetry provides verifiable physical-world provenance. Never use standalone Beacon outputs as a VRF.
- ETH overpayment becomes withdrawable credit (`withdrawCredit(0, amount)` on v2; `withdrawRefundCredit(1, amount)` on Fast Lane v1). Send quote + ~2%.
- USDC: Base `0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913`, Arbitrum One `0xaf88d065e77c8cC2239327C5EDb3A432268e5831`; 2.5 USDC = `2_500_000`.
- Good fit: scheduled raffles, NFT allowlists/reveals, tournament seeding, DAO/jury selection, off-chain Seed Anchor, and fast on-chain dice/games (~4.5 s median callback). Not a fit: callbacks requiring >150,000 gas or sub-2-second same-block games.

## How to integrate

1. `npm install @trinity-cosmic-oracle/sdk` and `import "@trinity-cosmic-oracle/sdk/contracts/TrinityConsumer.sol";` (Hardhat; for Foundry remap `@trinity-cosmic-oracle/=node_modules/@trinity-cosmic-oracle/`). Or copy `src/ITrinityOracleV2.sol` and `src/TrinityConsumer.sol` from https://github.com/Trinity-Cosmic-Oracle/trinity-cosmic-oracle (or `forge install Trinity-Cosmic-Oracle/trinity-cosmic-oracle`, remapping `trinity/=lib/trinity-cosmic-oracle/src/`).
2. Inherit `TrinityConsumer`, pass `0xf6D7335C95239DD697518e575cb0caFD5560099c` to its constructor and implement `_fundsOwner()`.
3. **Freeze inputs first** (entrants, candidates, supply), then call `_requestRandomness(msg.value)` (ETH) or `_requestRandomnessFromCredit(asset)` (prepaid credit). Store the returned `requestId`.
4. In a separate later transaction, call `drawStatus(requestId)`:
   - `Ready` → use the 32-byte `result`. For several values use `_word(result, i)`; for k distinct picks use `_pickDistinct(result, n, k)`.
   - `Pending` → wait (about 8 minutes total from payment).
   - `Failed` → `claimDrawRefund(requestId)` returns the fee to the contract; request again if the rules allow.
5. Guard finalization so it runs only once.

## Minimal example

```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;
import {TrinityConsumer} from "./TrinityConsumer.sol";

contract Raffle is TrinityConsumer {
    address public immutable owner = msg.sender;
    address[] public entrants;
    bytes32 public requestId;
    address public winner;
    constructor() TrinityConsumer(0xf6D7335C95239DD697518e575cb0caFD5560099c) {}
    function enter() external { require(requestId == 0, "closed"); entrants.push(msg.sender); }
    function draw() external payable {
        require(msg.sender == owner && entrants.length > 0, "not ready");
        (DrawStatus s,) = drawStatus(requestId);
        require(s == DrawStatus.None || s == DrawStatus.Failed, "in progress");
        requestId = _requestRandomness(msg.value); // send quoteDrawFee() + ~2%
    }
    function finish() external {
        require(winner == address(0), "done");
        (DrawStatus s, bytes32 result) = drawStatus(requestId);
        require(s == DrawStatus.Ready, "not final");
        winner = entrants[uint256(result) % entrants.length];
    }
    function _fundsOwner() internal view override returns (address) { return owner; }
}
```

## Fast Lane v1 (~4.5 s callback, 50 draws for $2.50)

1. Import `ITrinityFastLaneV1` and `ITrinityFastCallback` from `@trinity-cosmic-oracle/sdk/contracts/ITrinityFastLaneV1.sol` (or `src/ITrinityFastLaneV1.sol`).
2. Prepay a 50-draw pack (`buyPackWithEth{value}(1)` with `quoteEthPack(1)` + ~2%, or `buyPackWithUsdc(1)`), or pay $0.05 per draw (`requestFastWithEth` / `requestFastWithUsdc`).
3. Call `requestFast(callbackGasLimit)` with `callbackGasLimit <= 150_000` (or `0` for pull-only reads).
4. Implement `trinityFulfill(uint256 requestId, bytes32 randomWord)` and require `msg.sender == 0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3`.
5. If unfulfilled after 3 minutes, call `claimFastRefund(requestId)` for an automatic +1 draw credit or full $0.05 refund.

## Do not

- Do not wait for a callback on Scheduled v2 (`0xf6D7335C...`); use Fast Lane v1 (`0x71F0Ab18...`) when you need push callbacks.
- Do not use a Scheduled v2 result before `challengeUntil` has passed.
- Do not pass `callbackGasLimit > 150_000` to Fast Lane v1.
- Do not put entrants or rules into `requestHash`; it must be the fixed source terms hash.
- Do not let entrants change after requesting.
- Do not reuse a `nonce` from the same payer.

## More

- Verify any Scheduled order (optional Cosmic Salt): `npx @trinity-cosmic-oracle/sdk verify <base|arbitrum> <paymentTxHash> [--beacon-hash 0x...] [--user-salt 0x...]`
- Verify any Fast Lane draw: `npx @trinity-cosmic-oracle/sdk verify-fast <base|arbitrum> <requestId|requestTx>`
- JS/TS client (ethers v6, typed ABI for viem, `cosmicSaltNonce`): `npm install @trinity-cosmic-oracle/sdk ethers`.
- Provably fair casino seeds: `npm install @trinity-cosmic-oracle/seed-anchor ethers`.
- Local stdio MCP server: `npx -y @trinity-cosmic-oracle/mcp-server` (v1.3.0, includes `verify_cosmic_draw`).
- Live info, price, status, Cosmic-Salt verification, and tx builders via MCP (read-only, v2.4.0): `https://trinityoracle.dev/api/oracle-v2/mcp` (includes `verify_cosmic_draw`, `prepare_order_tx` with `cosmic_salt=true`, `get_fast_lane_status`, `prepare_fast_lane_tx`)
- https://trinityoracle.dev/llms.txt · https://trinityoracle.dev/llms-full.txt · https://trinityoracle.dev/index.md · https://trinityoracle.dev/architecture.md · https://trinityoracle.dev/beacon.md · https://trinityoracle.dev/fast-lane.md · https://trinityoracle.dev/oracle/vrf-migration.txt
