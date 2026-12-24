# Pre-Committed Cosmic Salting (`TRINITY_COSMIC_SALT_V1`)

Pre-Committed Cosmic Salting unifies Trinity Cosmic Oracle's live 7-satellite NOAA Cosmic Entropy Beacon with the live `TrinityOracleV2` (`drand` quicknet) mainnet contract (`0xf6D7335C95239DD697518e575cb0caFD5560099c` on Base 8453 and Arbitrum One 42161) **with zero smart-contract redeployment**.

## Honest Cryptographic Boundary

- **100% of unpredictability and unbiasability comes from League of Entropy `drand` quicknet.** Every Scheduled v2 order locks to the first `drand` quicknet round published at least 60 seconds after payment (`round = ceil((paidAt + 60 - 1692803367) / 3) + 1`). Nobody — including the operator — can know that future BLS12-381 signature in advance.
- **Pre-committed NOAA Cosmic Beacon telemetry provides verifiable physical-world provenance, not secrecy.** Because the Beacon snapshot (`beaconPacketHash`) is folded into `nonce` *before* payment and hashed into `paymentId` -> `requestId` -> `canonical(manifest)` -> `resultHash`, live solar-wind / Kp / Bz space weather directly shapes the final output while remaining 100% publicly auditable.
- **Standard non-salted Scheduled v2 draws, Fast Lane v1 (`0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3`), and the frozen Seed Anchor casino protocol (`nonce = sha256(utf8(serverSeed))`) remain completely unchanged.**
- **Standalone Beacon outputs (`/api/beacon/current`) are never a VRF** and must never be used directly for adversarial on-chain randomness, raffles, NFT reveals, or casino outcomes.

## Exact Formula

```text
nonce     = keccak256(abi.encode("TRINITY_COSMIC_SALT_V1", bytes32(beaconPacketHash), bytes32(userSalt)))
paymentId = keccak256(abi.encode(keccak256("TRINITY_ORACLE_V2"), chainId, contract, payer, nonce, requestHash))
requestId = keccak256(abi.encode(paymentId, deliveryDeadline))
```

Where:
- `contract` = `0xf6D7335C95239DD697518e575cb0caFD5560099c` (Base `8453` or Arbitrum One `42161`)
- `requestHash` = `0x3d823e84110f9acee2dc0c0108d24732c8817cff92d838b32ac7e61bcd02f083` (fixed Scheduled v2 source terms hash)
- `beaconPacketHash` = 32-byte `packet_hash` from a live verified NOAA Cosmic Beacon packet (`https://trinityoracle.dev/api/beacon/current`)
- `userSalt` = 32-byte caller-supplied salt

### What these two names mean

- **`TRINITY_COSMIC_SALT_V1`** is the domain-separation string passed as the first `abi.encode` argument. It is an ASCII constant, not a hash: it namespaces this pre-commitment scheme so the same `(beaconPacketHash, userSalt)` pair cannot be replayed or confused with any other Trinity nonce derivation. Every consumer must pass the identical literal, and it is what the Solidity example stores as `COSMIC_SALT_DOMAIN`.
- **`cosmicSaltNonce(...)`** is the SDK helper (`@trinity-cosmic-oracle/sdk` >= 1.3.0) that performs the whole first line of the formula and returns the 32-byte `nonce`. It is the JavaScript/TypeScript counterpart of the Solidity `computeCosmicSaltNonce(beaconPacketHash, userSalt)` function shown below; both produce the same value, so an off-chain client and an on-chain contract agree on the nonce without duplicating the hashing.

Both inputs must be fixed **before** payment, because `nonce` is hashed into `paymentId` and cannot change afterwards:

| Input | Where it comes from | Requirement |
|---|---|---|
| `beaconPacketHash` | 32-byte `packet_hash` of a live verified NOAA Cosmic Beacon packet (`https://trinityoracle.dev/api/beacon/current`), prefixed with `0x` if absent | Vary it per order so each draw is bound to a distinct pre-committed space-weather snapshot |
| `userSalt` | 32 bytes chosen by the caller, e.g. `randomBytes(32)` in Node.js or `block.prevrandao` / a stored secret on-chain | Use a fresh 32-byte value per order and release it with the order so verifiers can rebuild `nonce` |

The computed `nonce` is the `bytes32` passed as the first argument of the contract's `request`, `requestWithUsdc`, or `requestWithUsdcPermit`, and of the SDK's `requestWithUsdc` / `requestWithEth`. The salt and Beacon hash are never sent to the contract as separate parameters.

```typescript
import { cosmicSaltNonce } from "@trinity-cosmic-oracle/sdk";

const nonce = cosmicSaltNonce(beaconPacketHash, userSalt); // bytes32, pass this to request*()
```

## Solidity 0.8.24 Consumer Example

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ITrinityOracleV2} from "../src/ITrinityOracleV2.sol";

contract CosmicSaltedRaffle {
    ITrinityOracleV2 public constant ORACLE =
        ITrinityOracleV2(0xf6D7335C95239DD697518e575cb0caFD5560099c);
    bytes32 public constant SOURCE_TERMS_HASH =
        0x3d823e84110f9acee2dc0c0108d24732c8817cff92d838b32ac7e61bcd02f083;
    string public constant COSMIC_SALT_DOMAIN = "TRINITY_COSMIC_SALT_V1";

    bytes32 public lastRequestId;
    bytes32 public lastBeaconPacketHash;
    bytes32 public lastUserSalt;

    event CosmicDrawRequested(
        bytes32 indexed requestId,
        bytes32 indexed beaconPacketHash,
        bytes32 userSalt,
        bytes32 nonce
    );

    /// @notice Compute the pre-committed Cosmic Salt nonce.
    function computeCosmicSaltNonce(
        bytes32 beaconPacketHash,
        bytes32 userSalt
    ) public pure returns (bytes32) {
        return keccak256(abi.encode(COSMIC_SALT_DOMAIN, beaconPacketHash, userSalt));
    }

    /// @notice Place a $2.50 Scheduled v2 draw in ETH pre-committed to a NOAA Beacon snapshot.
    /// @dev Send quoteEthFee() + ~2% buffer; excess ETH becomes withdrawable credit on ORACLE.
    function requestCosmicDrawWithEth(
        bytes32 beaconPacketHash,
        bytes32 userSalt
    ) external payable returns (bytes32 requestId) {
        bytes32 nonce = computeCosmicSaltNonce(beaconPacketHash, userSalt);
        uint64 deadline = uint64(block.timestamp + 17 minutes);
        requestId = ORACLE.request{value: msg.value}(nonce, SOURCE_TERMS_HASH, deadline);
        lastRequestId = requestId;
        lastBeaconPacketHash = beaconPacketHash;
        lastUserSalt = userSalt;
        emit CosmicDrawRequested(requestId, beaconPacketHash, userSalt, nonce);
    }

    /// @notice Read the final result after the 5-minute challenge window (challengeUntil).
    function readFinalResult(bytes32 requestId) external view returns (bytes32 resultHash) {
        (
            ,
            ,
            ,
            bytes32 result,
            ,
            ,
            ,
            ,
            uint64 challengeUntil,
            ,
            ITrinityOracleV2.State state
        ) = ORACLE.requests(requestId);
        require(
            state == ITrinityOracleV2.State.Delivered || state == ITrinityOracleV2.State.RevenuePaid,
            "not delivered"
        );
        require(block.timestamp > challengeUntil, "challenge window open");
        return result;
    }
}
```

## TypeScript SDK Example (`@trinity-cosmic-oracle/sdk` >= 1.3.0)

```typescript
import { randomBytes } from "node:crypto";
import { JsonRpcProvider, Wallet } from "ethers";
import {
  cosmicSaltNonce,
  paymentIdFor,
  requestWithUsdc,
  verifyOrder,
} from "@trinity-cosmic-oracle/sdk";

async function placeAndVerifyCosmicDraw(): Promise<void> {
  const provider = new JsonRpcProvider("https://base-rpc.publicnode.com");
  const signer = new Wallet(process.env.PRIVATE_KEY ?? "", provider);

  // 1. Fetch the latest verified 7-satellite NOAA Cosmic Beacon packet_hash
  const res = await fetch("https://trinityoracle.dev/api/beacon/current");
  const packet = (await res.json()) as { packet_hash: string };
  const beaconPacketHash = packet.packet_hash.startsWith("0x")
    ? packet.packet_hash
    : `0x${packet.packet_hash}`;
  const userSalt = `0x${randomBytes(32).toString("hex")}`;

  // 2. Pre-commit nonce = keccak256(abi.encode("TRINITY_COSMIC_SALT_V1", beaconPacketHash, userSalt))
  const nonce = cosmicSaltNonce(beaconPacketHash, userSalt);
  const expectedPaymentId = paymentIdFor({
    chainId: 8453,
    payer: await signer.getAddress(),
    nonce,
  });

  // 3. Place the $2.50 Scheduled v2 draw in Circle USDC (or requestWithEth)
  const placed = await requestWithUsdc({ signer, nonce });
  console.log({ requestId: placed.requestId, paymentTx: placed.paymentTx, expectedPaymentId });

  // 4. Independently verify paymentId + drand quicknet BLS signature + on-chain resultHash
  const check = await verifyOrder({
    chain: "base",
    paymentTx: placed.paymentTx,
    beaconPacketHash,
    userSalt,
  });
  console.log(check.verdict, check.cosmicSalt?.matched, check.result);
}

void placeAndVerifyCosmicDraw;
```

## CLI & MCP Verification

- **SDK CLI:**
  ```bash
  npx @trinity-cosmic-oracle/sdk verify base 0x<paymentTxHash> \
    --beacon-hash 0x<beaconPacketHash> \
    --user-salt 0x<userSalt>
  ```
- **Standalone script (`verify-order.mjs`):**
  ```bash
  node verify-order.mjs base 0x<paymentTxHash> \
    --beacon-hash 0x<beaconPacketHash> \
    --user-salt 0x<userSalt>
  ```
- **MCP Tool (`verify_cosmic_draw`):** Available on both the hosted remote MCP server (`https://trinityoracle.dev/api/oracle-v2/mcp`, v2.4.0) and local stdio server (`npx -y @trinity-cosmic-oracle/mcp-server`, v1.3.0). Supports both live `payment_tx` verification and pure offline `payer` + `expected_payment_id` verification.
- **Plain Markdown & AI-Crawler Specs:** [llms-full.txt](https://trinityoracle.dev/llms-full.txt) · [index.md](https://trinityoracle.dev/index.md) · [architecture.md](https://trinityoracle.dev/architecture.md) · [beacon.md](https://trinityoracle.dev/beacon.md) · [fast-lane.md](https://trinityoracle.dev/fast-lane.md)
