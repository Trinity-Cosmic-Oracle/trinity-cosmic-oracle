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

## Complete FastDice Callback Consumer (Solidity 0.8.24)

Full starter from `src/FastDice.sol` covering ETH and USDC 50-draw pack funding, prepaid and single-draw ETH rolls, EIP-2537 BLS12-381 push callbacks, 3-minute refund recovery, and ETH refund-credit withdrawal:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ITrinityFastLaneV1, ITrinityFastCallback} from "./ITrinityFastLaneV1.sol";

interface IERC20Minimal {
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

contract FastDice is ITrinityFastCallback {
    ITrinityFastLaneV1 public immutable fastLane;
    address public immutable owner;
    uint32 public constant CALLBACK_GAS = 100_000; // Hard cap on TrinityFastLaneV1 is 150_000

    mapping(uint256 => address) public playerOf;
    mapping(uint256 => uint8) public rollOf; // 1..6 once fulfilled
    mapping(uint256 => bool) public settled;

    event DiceRequested(uint256 indexed requestId, address indexed player);
    event DiceRolled(uint256 indexed requestId, address indexed player, uint8 roll);

    constructor(address fastLane_) {
        require(fastLane_ != address(0), "zero fastLane");
        fastLane = ITrinityFastLaneV1(fastLane_);
        owner = msg.sender;
    }

    /// @notice Prepay 50-draw packs ($2.50 each) in ETH. Send quoteEthPack(packCount) + ~2% buffer;
    /// excess ETH becomes withdrawable refund credit on fastLane.
    function fundPacksWithEth(uint256 packCount) external payable {
        fastLane.buyPackWithEth{value: msg.value}(packCount);
    }

    /// @notice Prepay 50-draw packs ($2.50 each) in Circle USDC (2_500_000 base units per pack).
    function fundPacksWithUsdc(uint256 packCount) external {
        uint256 cost = packCount * 2_500_000;
        IERC20Minimal usdc = IERC20Minimal(fastLane.usdc());
        require(usdc.transferFrom(msg.sender, address(this), cost), "usdc transfer failed");
        require(usdc.approve(address(fastLane), cost), "usdc approve failed");
        fastLane.buyPackWithUsdc(packCount);
    }

    /// @notice Request one fast draw using 1 prepaid credit.
    function rollDice() external returns (uint256 requestId) {
        requestId = fastLane.requestFast(CALLBACK_GAS);
        playerOf[requestId] = msg.sender;
        emit DiceRequested(requestId, msg.sender);
    }

    /// @notice Pay for one single fast draw ($0.05) directly in ETH (+2% buffer).
    function rollDiceWithEth() external payable returns (uint256 requestId) {
        requestId = fastLane.requestFastWithEth{value: msg.value}(CALLBACK_GAS);
        playerOf[requestId] = msg.sender;
        emit DiceRequested(requestId, msg.sender);
    }

    /// @notice Called automatically by TrinityFastLaneV1 once the locked drand quicknet round
    /// is verified on-chain via EIP-2537 BLS12-381.
    function trinityFulfill(uint256 requestId, bytes32 randomWord) external override {
        require(msg.sender == address(fastLane), "only fast lane");
        require(!settled[requestId], "already settled");
        settled[requestId] = true;
        uint8 roll = uint8((uint256(randomWord) % 6) + 1);
        rollOf[requestId] = roll;
        emit DiceRolled(requestId, playerOf[requestId], roll);
    }

    /// @notice Claim automatic 3-minute refund (+1 credit for prepaid draws, or ETH/USDC refund credit).
    function refundStuckRoll(uint256 requestId) external {
        fastLane.claimFastRefund(requestId);
    }

    /// @notice Withdraw any ETH overpayment or refund credit back to owner.
    function withdrawEthCredit(uint256 amount) external {
        require(msg.sender == owner, "only owner");
        fastLane.withdrawRefundCredit(1, amount);
        (bool ok,) = owner.call{value: address(this).balance}("");
        require(ok, "eth transfer failed");
    }

    receive() external payable {}
}
```

### USDC Pack Funding (`fundPacksWithUsdc`)

Prepay 50-draw packs ($2.50 = `2_500_000` Circle USDC base units per pack; `0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913` on Base, `0xaf88d065e77c8cC2239327C5EDb3A432268e5831` on Arbitrum One). The caller approves the consumer contract for `packCount * 2_500_000` USDC, and the consumer forwards approval to `TrinityFastLaneV1.buyPackWithUsdc(packCount)`:

```solidity
function fundPacksWithUsdc(uint256 packCount) external {
    uint256 cost = packCount * 2_500_000;
    IERC20Minimal usdc = IERC20Minimal(fastLane.usdc());
    require(usdc.transferFrom(msg.sender, address(this), cost), "usdc transfer failed");
    require(usdc.approve(address(fastLane), cost), "usdc approve failed");
    fastLane.buyPackWithUsdc(packCount);
}
```

### Gasless-Approval USDC Pack Purchase (`buyPackWithUsdcPermit`)

Skip the separate ERC-20 `approve` transaction by signing an **EIP-2612 Permit** off-chain for Circle native USDC (`value = packCount * 2_500_000`).

`TrinityFastLaneV1.buyPackWithUsdcPermit(packCount, permitDeadline, v, r, s)` calls `usdc.permit(msg.sender, address(fastLane), cost, permitDeadline, v, r, s)` inside a `try/catch` (protecting against permit front-running) and adds `packCount * 50` credits to `drawCredits[msg.sender]`:

```solidity
// Direct EOA or ERC-1271 smart account calling TrinityFastLaneV1 in one transaction
// EIP-2612 Permit fields: owner = msg.sender, spender = address(fastLane), value = packCount * 2_500_000
interface IERC20PermitMinimal {
    function permit(
        address owner,
        address spender,
        uint256 value,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external;
    function approve(address spender, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

// 1) Direct call when msg.sender is the permit signer (credits drawCredits[msg.sender]):
// fastLane.buyPackWithUsdcPermit(packCount, permitDeadline, v, r, s);

// 2) Consumer contract funding its own drawCredits[address(this)] in one user transaction
//    (user signs EIP-2612 Permit with owner = user, spender = address(consumer), value = packCount * 2_500_000):
function fundPacksWithUsdcPermit(
    uint256 packCount,
    uint256 permitDeadline,
    uint8 v,
    bytes32 r,
    bytes32 s
) external {
    uint256 cost = packCount * 2_500_000;
    IERC20PermitMinimal usdc = IERC20PermitMinimal(fastLane.usdc());
    try usdc.permit(msg.sender, address(this), cost, permitDeadline, v, r, s) {} catch {}
    require(usdc.transferFrom(msg.sender, address(this), cost), "usdc transfer failed");
    require(usdc.approve(address(fastLane), cost), "usdc approve failed");
    fastLane.buyPackWithUsdc(packCount);
}
```

### Single-Draw ETH and USDC Requests (`requestFastWithEth`, `requestFastWithUsdc`)

To pay per draw ($0.05) without prepaying a 50-draw pack:

- **ETH single draw**: query `fastLane.quoteEthSingleDraw()` and send that amount plus a ~2% buffer to `requestFastWithEth(CALLBACK_GAS)` (any excess ETH becomes withdrawable refund credit on `fastLane`).
- **USDC single draw**: pull `50_000` (`fastLane.DRAW_USD_MICROS()`, $0.05 Circle USDC), approve `address(fastLane)`, and call `requestFastWithUsdc(CALLBACK_GAS)`.

```solidity
function rollDiceWithEth() external payable returns (uint256 requestId) {
    requestId = fastLane.requestFastWithEth{value: msg.value}(CALLBACK_GAS);
    playerOf[requestId] = msg.sender;
    emit DiceRequested(requestId, msg.sender);
}

/// @notice Pay for one single fast draw ($0.05 = 50_000 USDC base units) directly in Circle USDC.
function rollDiceWithUsdc() external returns (uint256 requestId) {
    uint256 cost = fastLane.DRAW_USD_MICROS(); // 50_000 ($0.05)
    IERC20Minimal usdc = IERC20Minimal(fastLane.usdc());
    require(usdc.transferFrom(msg.sender, address(this), cost), "usdc transfer failed");
    require(usdc.approve(address(fastLane), cost), "usdc approve failed");
    requestId = fastLane.requestFastWithUsdc(CALLBACK_GAS);
    playerOf[requestId] = msg.sender;
    emit DiceRequested(requestId, msg.sender);
}
```

### 3-Minute Refund Recovery & ETH/USDC Credit Withdrawal (`refundStuckRoll`, `withdrawRefundCredit`)

If a draw is not fulfilled within **3 minutes** (`180s`, `block.timestamp >= refundAfter`), anyone can call `refundStuckRoll(requestId)` -> `fastLane.claimFastRefund(requestId)`. Prepaid draws immediately restore `+1` draw credit to the consumer; single-draw ETH or USDC requests credit `ethRefundCredit[consumer]` or `usdcRefundCredit[consumer]`.

Withdraw accumulated refund or overpayment credits via `fastLane.withdrawRefundCredit(asset, amount)` where asset `1` = ETH (`receive() external payable {}` required on the consumer) and asset `2` = USDC:

```solidity
function refundStuckRoll(uint256 requestId) external {
    fastLane.claimFastRefund(requestId);
}

/// @notice Withdraw ETH overpayment or refund credit (asset = 1) back to owner.
function withdrawEthCredit(uint256 amount) external {
    require(msg.sender == owner, "only owner");
    fastLane.withdrawRefundCredit(1, amount);
    (bool ok,) = owner.call{value: address(this).balance}("");
    require(ok, "eth transfer failed");
}

/// @notice Withdraw USDC refund credit (asset = 2) back to owner.
/// Check available balance with fastLane.usdcRefundCredit(address(this)).
function withdrawUsdcCredit(uint256 amount) external {
    require(msg.sender == owner, "only owner");
    fastLane.withdrawRefundCredit(2, amount);
    IERC20PermitMinimal usdc = IERC20PermitMinimal(fastLane.usdc());
    require(usdc.transfer(owner, amount), "usdc transfer failed");
}

receive() external payable {}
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

### Prepaid 50-Draw Pack (ETH) & Draw Request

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

### Gasless-Approval 50-Draw USDC Pack (`buyFastLanePackWithUsdcPermit`)

Sign an EIP-2612 USDC permit off-chain and buy one or more 50-draw packs ($2.50 = `2_500_000` USDC per pack) in a single transaction with no prior `approve` transaction:

```typescript
import {
  buyFastLanePackWithUsdcPermit,
  requestFast,
} from "@trinity-cosmic-oracle/sdk";

// Signs EIP-2612 Permit for Circle USDC and calls TrinityFastLaneV1.buyPackWithUsdcPermit(...)
const pack = await buyFastLanePackWithUsdcPermit({
  signer,
  packCount: 1, // 50 draws ($2.50 USDC)
});
console.log("Purchased draws:", pack.drawsAdded, "tx:", pack.txHash);

// Consume 1 prepaid draw credit
const { requestId } = await requestFast({ signer, callbackGasLimit: 0 });
```

### Single-Draw $0.05 USDC Request (`requestFastWithUsdc`)

Pay $0.05 (`50_000` Circle USDC base units) for one draw without buying a 50-draw pack. The SDK checks USDC allowance, approves `50_000` if needed, and calls `TrinityFastLaneV1.requestFastWithUsdc`:

```typescript
import {
  requestFastWithUsdc,
  getFastLaneOrder,
} from "@trinity-cosmic-oracle/sdk";

const { requestId, targetRound, refundAfter } = await requestFastWithUsdc({
  signer,
  callbackGasLimit: 0, // 0 for EOA pull-only; up to 150_000 for callback contracts
});

const order = await getFastLaneOrder({ chain: "base", requestId });
console.log(order.status, order.randomWord, { targetRound, refundAfter });
```

### Claiming 3-Minute Refunds & Withdrawing USDC Refund Credit (`withdrawFastRefundCredit`)

If a single-draw USDC request is not fulfilled within 3 minutes (`180s`), claim the refund to credit `usdcRefundCredit[signer]`, then withdraw with asset `2` (`FAST_LANE_ASSETS.USDC`):

```typescript
import {
  FAST_LANE_ASSETS,
  connectFastLane,
  claimFastRefund,
  withdrawFastRefundCredit,
} from "@trinity-cosmic-oracle/sdk";

// 1) After block.timestamp >= refundAfter (3 minutes), credit usdcRefundCredit[consumer]
await claimFastRefund({ signer, requestId });

// 2) Read available USDC refund credit and withdraw it (asset 1 = ETH, 2 = USDC)
const { fastLane } = await connectFastLane({ signer });
const usdcCredit: bigint = await fastLane.usdcRefundCredit(await signer.getAddress());
if (usdcCredit > 0n) {
  await withdrawFastRefundCredit({
    signer,
    asset: FAST_LANE_ASSETS.USDC, // 2
    amount: usdcCredit,
  });
}
```

## Independent Verification Formula

Every `randomWord` delivered by `TrinityFastLaneV1` is deterministically derived from the verified `drand quicknet` signature (`roundSeed = sha256(signature) == pulse.randomness`):

```solidity
bytes32 randomWord = keccak256(
    abi.encode(block.chainid, address(FAST_LANE), requestId, consumer, targetRound, roundSeed)
);
```

Anyone can re-verify any fulfilled Fast Lane draw from public RPCs and `drand quicknet` relays using `npx @trinity-cosmic-oracle/sdk verify-fast <base|arbitrum> <requestId|requestTx>`.
