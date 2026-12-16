# Fast Lane v1: ~4.5-Second On-Chain Randomness ($0.05/Draw)

`TrinityFastLaneV1` is Trinity Cosmic Oracle's fast-callback randomness contract on **Base (8453)** and **Arbitrum One (42161)**. It verifies League of Entropy `drand quicknet` signatures directly on-chain using **EIP-2537 BLS12-381** precompiles and delivers a push callback (`trinityFulfill(uint256,bytes32)`) in **~4.5 seconds median** (3.3–9.6 s measured testnet range).

## Deployment Parameters

| Parameter | Value |
|---|---|
| Fast Lane contract (Base & Arbitrum One) | `0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3` |
| Chains | Base (`8453`), Arbitrum One (`42161`) |
| Prepaid pack price | **$2.50 for 50 draws** (`$0.05/draw`) in Circle USDC (`2_500_000`) or TWAP-quoted ETH |
| Single draw price | **$0.05** in USDC (`50_000`) or `quoteEthSingleDraw()` ETH |
| Locked round | First `drand quicknet` round `>= block.timestamp + 6s` |
| Delivery | Push callback `trinityFulfill(uint256 requestId, bytes32 randomWord)` (max `150_000` gas), or pull via `requests(uint256)` |
| Automatic refund | After **3 minutes** (`180s`), anyone can call `claimFastRefund(requestId)` (+1 draw credit or full $0.05 refund credit) |
| Verified source | BaseScan, Arbiscan, Sourcify |

## Minimal Callback Consumer (Solidity 0.8.24)

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ITrinityFastLaneV1, ITrinityFastCallback} from "trinity/ITrinityFastLaneV1.sol";

contract FastDice is ITrinityFastCallback {
    ITrinityFastLaneV1 public constant FAST_LANE =
        ITrinityFastLaneV1(0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3);

    mapping(uint256 => uint8) public rollOf;

    // 1. Prepay 50 draws for $2.50 ($0.05/draw) in ETH (+2% buffer) or USDC.
    function fundPack() external payable {
        FAST_LANE.buyPackWithEth{value: msg.value}(1);
    }

    // 2. Request one fast draw (callback gas capped at 150,000; pass 0 for pull-only).
    function roll() external returns (uint256 requestId) {
        return FAST_LANE.requestFast(100_000);
    }

    // 3. Called automatically after on-chain EIP-2537 BLS12-381 verification.
    function trinityFulfill(uint256 requestId, bytes32 randomWord) external override {
        require(msg.sender == address(FAST_LANE), "only fast lane");
        rollOf[requestId] = uint8((uint256(randomWord) % 6) + 1);
    }
}
```

## Choosing Between Scheduled v2 and Fast Lane v1

| | Scheduled v2 (`0xf6D7335C...`) | Fast Lane v1 (`0x71F0Ab18...`) |
|---|---|---|
| Price | $2.50 / draw | $2.50 / 50 draws ($0.05 / draw) |
| Model | Pull-only (no callback) | Push callback (`<= 150,000` gas) or pull |
| Typical delivery | 2–3 min + 5-min finality window | ~4.5 s median (on-chain EIP-2537 BLS12-381) |
| Refund window | 17 minutes (`claimRefund`) | 3 minutes (`claimFastRefund`) |
| Best for | Raffles, NFT reveals, DAO juries, Seed Anchor | On-chain dice, card deals, fast games |

## JavaScript / TypeScript SDK (`@trinity-cosmic-oracle/sdk`)

```typescript
import {
  buyFastLanePackWithEth,
  requestFast,
  getFastLaneOrder,
  verifyFastLaneOrder,
} from "@trinity-cosmic-oracle/sdk";

// Buy 50 draws ($2.50 in ETH + 2% buffer)
await buyFastLanePackWithEth({ signer, packCount: 1 });

// Request 1 draw (0 callback gas for EOA pull, or up to 150_000 for contracts)
const { requestId } = await requestFast({ signer, callbackGasLimit: 0 });

// Read status and independently verify randomWord against drand quicknet
const order = await getFastLaneOrder({ chain: "base", requestId });
const check = await verifyFastLaneOrder({ chain: "base", requestId });
console.log(order.status, check.verdict, order.randomWord);
```

## Independent Verification Formula

Every `randomWord` delivered by `TrinityFastLaneV1` is deterministically derived from the verified `drand quicknet` signature (`roundSeed = sha256(signature) == pulse.randomness`):

```solidity
bytes32 randomWord = keccak256(
    abi.encode(block.chainid, address(FAST_LANE), requestId, consumer, targetRound, roundSeed)
);
```

Anyone can re-verify any fulfilled Fast Lane draw from public RPCs and `drand quicknet` relays using `npx @trinity-cosmic-oracle/sdk verify-fast <base|arbitrum> <requestId|requestTx>`.
