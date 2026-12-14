# Seed Anchor: Off-Chain Provably Fair Casinos and Raffles

Seed Anchor binds an off-chain server seed (for Crash, Dice, Roulette, Slide, or house raffles) to an on-chain Trinity Cosmic Oracle draw on Base or Arbitrum One. Because the server seed commitment is recorded on-chain as the order `nonce` before the future drand quicknet round exists, the operator cannot cherry-pick or regenerate a favorable seed after seeing the public randomness.

Live specification, player verifier, and schedule checker: `https://trinityoracle.dev/seed-anchor`.

## The 4-Step Protocol

1. **Commit:** Compute `commitment = sha256(utf8(serverSeed))` and publish it to players before the anchor order.
2. **Anchor:** Place one `$2.50` order on `0xf6D7335C95239DD697518e575cb0caFD5560099c` with:
   - `nonce = commitment` (`bytes32`)
   - `requestHash = 0x3d823e84110f9acee2dc0c0108d24732c8817cff92d838b32ac7e61bcd02f083`
   - `deadline = now + 1020` (17 minutes)
3. **Wait for Finality:** Read `requests(requestId).resultHash` once `state` is `Delivered` or `RevenuePaid` and `block.timestamp > challengeUntil` (~8 minutes after payment).
4. **Derive Game Seed:** Compute:
   ```text
   gameSeed = HMAC-SHA256(key = serverSeed, message = lowercase 0x resultHash)
   ```
   Use `gameSeed` everywhere your game engine previously used the raw server seed.

The contract records `paymentId = keccak256(abi.encode(keccak256("TRINITY_ORACLE_V2"), chainId, contract, payer, nonce, requestHash))`, allowing any player to verify a revealed `serverSeed` against the public on-chain order.

## Node.js Integration (`@trinity-cosmic-oracle/seed-anchor` + `ethers` v6)

### Install

```bash
npm install @trinity-cosmic-oracle/seed-anchor ethers
```

### Commit, Place Anchor, and Derive Game Seed

```typescript
import crypto from "node:crypto";
import { ethers } from "ethers";

const ORACLE_ADDRESS = "0xf6D7335C95239DD697518e575cb0caFD5560099c";
const SOURCE_TERMS_HASH =
  "0x3d823e84110f9acee2dc0c0108d24732c8817cff92d838b32ac7e61bcd02f083";

const ABI = [
  "function quoteEthFee() view returns (uint256)",
  "function request(bytes32 nonce, bytes32 requestHash, uint64 deadline) payable returns (bytes32)",
  "function requests(bytes32 requestId) view returns (address payer, bytes32 requestHash, bytes32 paymentId, bytes32 resultHash, uint128 amount, uint64 observedAt, uint64 paidAt, uint64 deliveryDeadline, uint64 challengeUntil, uint8 asset, uint8 state)",
  "event Requested(bytes32 indexed requestId, address indexed payer, bytes32 indexed paymentId, bytes32 requestHash, uint64 paidAt, uint64 deliveryDeadline, uint8 asset, uint256 amount)"
];

// 1. Generate and commit to the server seed
const serverSeed = crypto.randomBytes(32).toString("hex");
const commitment = "0x" + crypto.createHash("sha256").update(serverSeed, "utf8").digest("hex");

// 2. Place a $2.50 anchor order on Base
const provider = new ethers.JsonRpcProvider("https://base-rpc.publicnode.com");
const wallet = new ethers.Wallet(process.env.ANCHOR_KEY!, provider);
const oracle = new ethers.Contract(ORACLE_ADDRESS, ABI, wallet);

const fee = await oracle.quoteEthFee();
const feeWithBuffer = (fee * 102n) / 100n;
const deadline = Math.floor(Date.now() / 1000) + 1020; // 17 minutes

const tx = await oracle.request(commitment, SOURCE_TERMS_HASH, deadline, {
  value: feeWithBuffer,
});
const receipt = await tx.wait();
const parsed = receipt!.logs
  .map((log) => { try { return oracle.interface.parseLog(log); } catch { return null; } })
  .find((e) => e?.name === "Requested");
const requestId: string = parsed!.args.requestId;

// 3. After ~8 minutes (block.timestamp > challengeUntil), read resultHash:
const req = await oracle.requests(requestId);
const resultHash = (req.resultHash as string).toLowerCase();

// 4. Derive the effective game seed
const gameSeed = crypto
  .createHmac("sha256", Buffer.from(serverSeed, "utf8"))
  .update(resultHash, "utf8")
  .digest("hex");

console.log({ requestId, commitment, resultHash, gameSeed });
```

## Python Integration (`web3.py`)

```python
import hashlib
import hmac
import os
import secrets
import time
from web3 import Web3

ORACLE_ADDRESS = Web3.to_checksum_address("0xf6D7335C95239DD697518e575cb0caFD5560099c")
SOURCE_TERMS_HASH = bytes.fromhex(
    "3d823e84110f9acee2dc0c0108d24732c8817cff92d838b32ac7e61bcd02f083"
)

ABI = [
    {"name": "quoteEthFee", "type": "function", "stateMutability": "view", "inputs": [], "outputs": [{"type": "uint256"}]},
    {
        "name": "request",
        "type": "function",
        "stateMutability": "payable",
        "inputs": [
            {"name": "nonce", "type": "bytes32"},
            {"name": "requestHash", "type": "bytes32"},
            {"name": "deadline", "type": "uint64"},
        ],
        "outputs": [{"type": "bytes32"}],
    },
]

w3 = Web3(Web3.HTTPProvider("https://base-rpc.publicnode.com"))
acct = w3.eth.account.from_key(os.environ["ANCHOR_KEY"])
oracle = w3.eth.contract(address=ORACLE_ADDRESS, abi=ABI)

# 1. Commit to the server seed
server_seed = secrets.token_hex(32)
commitment = hashlib.sha256(server_seed.encode("utf-8")).digest()

# 2. Place anchor order with 2% ETH buffer and 17-minute deadline
eth_fee = oracle.functions.quoteEthFee().call()
deadline = int(time.time()) + 1020
tx = oracle.functions.request(commitment, SOURCE_TERMS_HASH, deadline).build_transaction({
    "from": acct.address,
    "value": (eth_fee * 102) // 100,
    "nonce": w3.eth.get_transaction_count(acct.address),
})
signed = acct.sign_transaction(tx)
tx_hash = w3.eth.send_raw_transaction(signed.raw_transaction)
print("Anchor tx:", tx_hash.hex())

# 3. After finality (~8 min), derive game seed from lowercase 0x resultHash:
def derive_game_seed(revealed_server_seed: str, result_hash_hex: str) -> str:
    return hmac.new(
        revealed_server_seed.encode("utf-8"),
        result_hash_hex.lower().encode("utf-8"),
        hashlib.sha256,
    ).hexdigest()
```

## Public Schedule & Player Verification

Publish a fixed anchor cadence (for example, hourly for Crash or daily for raffles) and reveal every retired `serverSeed`. Because every order from your anchor wallet is public on Base or Arbitrum One, players can verify both the seed derivation and that no anchor rounds were skipped using `https://trinityoracle.dev/seed-anchor`.
