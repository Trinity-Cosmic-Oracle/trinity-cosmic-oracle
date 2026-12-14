# Quickstart: Base (8453) and Arbitrum One (42161)

Trinity Cosmic Oracle provides verifiable on-chain randomness on **Base** (chain ID `8453`) and **Arbitrum One** (chain ID `42161`) at a flat **$2.50 per draw** in Circle USDC or native ETH.

Each draw locks to a future public [drand quicknet](https://drand.love) round so neither the payer nor the operator can predict or influence the outcome. Any order can be independently verified at `https://trinityoracle.dev`.

## Deployment Parameters

| Parameter | Value |
|---|---|
| Service contract (Base & Arbitrum One) | `0xf6D7335C95239DD697518e575cb0caFD5560099c` |
| Chains | Base (`8453`), Arbitrum One (`42161`) |
| Fixed `requestHash` (source terms) | `0x3d823e84110f9acee2dc0c0108d24732c8817cff92d838b32ac7e61bcd02f083` |
| Circle USDC (Base) | `0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913` |
| Circle USDC (Arbitrum One) | `0xaf88d065e77c8cC2239327C5EDb3A432268e5831` |
| Price per draw | `$2.50` (`2_500_000` USDC base units, or `quoteEthFee()` in ETH) |
| Delivery & finality | ~2–3 min delivery + 5 min challenge window (~8 min total) |
| Refund deadline | `block.timestamp + 1020` (17 minutes; max 3 hours) |

## Install

### Foundry

```bash
forge install Trinity-Cosmic-Oracle/trinity-cosmic-oracle
```

Add the remapping to `remappings.txt` or `foundry.toml`:

```text
trinity/=lib/trinity-cosmic-oracle/src/
```

### Hardhat / npm

```bash
npm install @trinity-cosmic-oracle/sdk ethers
```

Import from `@trinity-cosmic-oracle/sdk/contracts/TrinityConsumer.sol`.

## Minimal Pull-Model Solidity Consumer (ETH Payment)

Inherit `TrinityConsumer`, freeze your draw inputs before requesting, send `quoteDrawFee()` plus a ~2% buffer for ETH price movement, and read `drawStatus(requestId)` in a later transaction once `challengeUntil` has passed.

```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {TrinityConsumer} from "trinity/TrinityConsumer.sol";

contract SimpleRaffle is TrinityConsumer {
    address public immutable owner;
    address[] public entrants;
    bytes32 public requestId;
    address public winner;

    constructor() TrinityConsumer(0xf6D7335C95239DD697518e575cb0caFD5560099c) {
        owner = msg.sender;
    }

    function enter() external {
        require(requestId == bytes32(0), "entries closed");
        entrants.push(msg.sender);
    }

    /// @notice Freeze entrants and pay for one draw in ETH.
    ///         Send quoteDrawFee() + 2% buffer; any excess becomes withdrawable credit.
    function startDraw() external payable {
        require(msg.sender == owner && entrants.length > 0, "not ready");
        (DrawStatus s,) = drawStatus(requestId);
        require(s == DrawStatus.None || s == DrawStatus.Failed, "draw active");
        requestId = _requestRandomness(msg.value);
    }

    /// @notice Finalize once drawStatus returns Ready (~8 minutes after payment).
    function finalize() external {
        require(winner == address(0), "already finalized");
        (DrawStatus s, bytes32 result) = drawStatus(requestId);
        require(s == DrawStatus.Ready, "not final yet");
        winner = entrants[uint256(result) % entrants.length];
    }

    function _fundsOwner() internal view override returns (address) {
        return owner;
    }
}
```

## Paying with Circle USDC or Prepaid Credit

### Single Draw with USDC (`requestWithUsdc`)

Approve the service contract for `2_500_000` (2.5 USDC, 6 decimals), then call `requestWithUsdc`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {ITrinityOracleV2} from "trinity/ITrinityOracleV2.sol";

interface IERC20 {
    function approve(address spender, uint256 amount) external returns (bool);
}

contract UsdcRequester {
    ITrinityOracleV2 public constant ORACLE =
        ITrinityOracleV2(0xf6D7335C95239DD697518e575cb0caFD5560099c);
    bytes32 public constant TERMS_HASH =
        0x3d823e84110f9acee2dc0c0108d24732c8817cff92d838b32ac7e61bcd02f083;

    function requestWithUsdc(bytes32 nonce) external returns (bytes32 requestId) {
        IERC20(ORACLE.usdc()).approve(address(ORACLE), 2_500_000);
        requestId = ORACLE.requestWithUsdc(
            nonce,
            TERMS_HASH,
            uint64(block.timestamp) + 17 minutes
        );
    }
}
```

You can also use `requestWithUsdcPermit(nonce, requestHash, deadline, permitDeadline, v, r, s)` for a single-transaction EIP-2612 permit flow.

### Multiple Draws from Prepaid Credit

For recurring draws, deposit USDC once with `oracle.depositUsdc(amount)` (or ETH with `oracle.depositEth{value: amount}()`) and call `_requestRandomnessFromCredit(ASSET_USDC)` or `_requestRandomnessFromCredit(ASSET_ETH)`:

```solidity
// Inside a contract inheriting TrinityConsumer:
function requestFromUsdcCredit() external returns (bytes32) {
    return _requestRandomnessFromCredit(ASSET_USDC); // 0 = ETH, 1 = USDC
}
```

## Expanding One 32-Byte Result into Multiple Picks

`TrinityConsumer` includes two built-in helpers:

- `_word(bytes32 result, uint256 index)` — derives independent `uint256` values via `keccak256(abi.encode(result, index))`.
- `_pickDistinct(bytes32 result, uint256 n, uint256 k)` — returns `k` distinct indices in `0..n-1` using partial Fisher-Yates (useful for multi-winner raffles, juror pools, and tournament brackets).

```solidity
// Pick 3 distinct winners from 50 entrants:
uint256[] memory winners = _pickDistinct(result, 50, 3);
```

## Recovering Refunds and Overpayment Credit

If `drawStatus(requestId)` returns `DrawStatus.Failed` (overdue past 17 minutes or rejected during the challenge window), call `claimDrawRefund(requestId)` to return the fee to your contract, then call `withdrawFunds(oracleCreditAmount)` as `_fundsOwner()`.

## Deploying the Bundled Starters

```bash
EXAMPLE=raffle CLOSES_IN=86400 WINNERS=3 \
  forge script script/DeployExample.s.sol --rpc-url base --account <your-keystore> --broadcast
```

Supported `EXAMPLE` values: `raffle`, `jury`, `seeding`, `reveal`. Use `--rpc-url arbitrum` for Arbitrum One.
