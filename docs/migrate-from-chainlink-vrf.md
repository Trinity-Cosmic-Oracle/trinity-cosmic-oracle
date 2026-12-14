# Migrating from Chainlink VRF v2 / v2.5 to Trinity Cosmic Oracle

Trinity Cosmic Oracle is **not** ABI-compatible with Chainlink VRF because it uses a **pull model** instead of a coordinator callback. You request randomness in one transaction and read the finalized result from `drawStatus(requestId)` or `requests(requestId)` in a later transaction.

Full reference guide: `https://trinityoracle.dev/oracle/vrf-migration.txt`.

## Key Architectural Differences

| Concept | Chainlink VRF v2 / v2.5 | Trinity Cosmic Oracle |
|---|---|---|
| Delivery model | Push callback (`fulfillRandomWords`) | Pull read (`drawStatus(requestId)` / `requests(requestId)`) |
| Callback gas | Must estimate and fund `callbackGasLimit` | None — no callback transaction |
| Billing | Funded subscription + LINK or native ETH | Flat `$2.50` per draw in Circle USDC, native ETH, or prepaid credit |
| Multiple words | `numWords` parameter | Expand one `bytes32` result via `_word(result, i)` or `_pickDistinct(result, n, k)` |
| Finality | Single-block callback | ~2–3 min delivery + 5 min challenge window (`block.timestamp > challengeUntil`) |
| Timeout recovery | Stuck pending request if gas/sub fails | `claimRefund(requestId)` returns the full `$2.50` after 17 minutes |

## Before and After Solidity Example

### Before (Chainlink VRF v2 / v2.5 Callback Pattern)

```solidity
// Old Chainlink VRF pattern (subscription + callback)
contract OldRaffle is VRFConsumerBaseV2 {
    uint64 subId;
    bytes32 keyHash;
    uint32 callbackGasLimit = 100_000;
    address[] public entrants;
    address public winner;

    function draw() external {
        COORDINATOR.requestRandomWords(keyHash, subId, 3, callbackGasLimit, 1);
    }

    function fulfillRandomWords(uint256, uint256[] memory randomWords) internal override {
        winner = entrants[randomWords[0] % entrants.length];
    }
}
```

### After (Trinity Cosmic Oracle Pull Pattern)

```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {TrinityConsumer} from "trinity/TrinityConsumer.sol";

contract MigratedRaffle is TrinityConsumer {
    address public immutable owner;
    address[] public entrants;
    bytes32 public requestId;
    address public winner;

    constructor() TrinityConsumer(0xf6D7335C95239DD697518e575cb0caFD5560099c) {
        owner = msg.sender;
    }

    function enter() external {
        require(requestId == bytes32(0), "closed");
        entrants.push(msg.sender);
    }

    /// @notice Step 1: Request randomness (send quoteDrawFee() + ~2% ETH buffer).
    function draw() external payable {
        require(msg.sender == owner && entrants.length > 0, "not ready");
        (DrawStatus s,) = drawStatus(requestId);
        require(s == DrawStatus.None || s == DrawStatus.Failed, "active");
        requestId = _requestRandomness(msg.value);
    }

    /// @notice Step 2: Pull the finalized result (~8 minutes after payment).
    function finalize() external {
        require(winner == address(0), "done");
        (DrawStatus s, bytes32 result) = drawStatus(requestId);
        require(s == DrawStatus.Ready, "not final yet");
        winner = entrants[uint256(result) % entrants.length];
    }

    function _fundsOwner() internal view override returns (address) {
        return owner;
    }
}
```

## Replacing `numWords` with `_word` and `_pickDistinct`

Instead of requesting multiple words from a coordinator, derive unlimited independent outputs from the single 32-byte `result`:

```solidity
// Independent uint256 words (replaces randomWords[0], randomWords[1], ...):
uint256 word0 = _word(result, 0);
uint256 word1 = _word(result, 1);

// Pick k distinct winners without replacement from n entrants:
uint256[] memory indices = _pickDistinct(result, entrants.length, 5);
```

## Handling Overdue or Rejected Draws

With a pull model, your contract should allow retrying if a draw fails past the 17-minute deadline:

```solidity
function retryDraw() external payable {
    (DrawStatus s,) = drawStatus(requestId);
    require(s == DrawStatus.Failed, "not failed");
    claimDrawRefund(requestId); // returns $2.50 fee to this contract
    requestId = _requestRandomness(msg.value);
}
```

## Kleros v2 `IRNG` Adapter (`TrinityRNG`)

For Kleros v2 courts on Arbitrum One, `src/adapters/kleros/TrinityRNG.sol` implements `IRNG` directly as a drop-in replacement for `ChainlinkRNG`:

```solidity
import {TrinityRNG} from "trinity/adapters/kleros/TrinityRNG.sol";

TrinityRNG rng = new TrinityRNG(
    0xf6D7335C95239DD697518e575cb0caFD5560099c,
    governor,
    sortitionModule
);
```

- Fund `rng` with ETH; `requestRandomness()` pays one `$2.50` draw from the adapter balance.
- `receiveRandomness()` returns `0` until `challengeUntil` passes, then returns the final `uint256` on every call.
- If a draw expires or is rejected, the next `receiveRandomness()` call reclaims the fee and pays for a fresh draw automatically.
