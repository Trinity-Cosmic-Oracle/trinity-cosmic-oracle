# JavaScript/TypeScript SDK, MCP Server, and AI Agent Discovery

Trinity Cosmic Oracle publishes official npm packages, a read-only MCP server, and machine-readable endpoints for developers and AI coding agents.

## npm Packages

| Package | Install / Run | Purpose |
|---|---|---|
| `@trinity-cosmic-oracle/sdk` | `npm install @trinity-cosmic-oracle/sdk ethers` | Contract addresses, typed ABI (ethers v6 & viem), Solidity `TrinityConsumer.sol`, and CLI verifier |
| `@trinity-cosmic-oracle/seed-anchor` | `npm install @trinity-cosmic-oracle/seed-anchor ethers` | Off-chain provably fair casino/raffle seed anchoring and verification |
| `@trinity-cosmic-oracle/mcp-server` | `npx -y @trinity-cosmic-oracle/mcp-server` | Local stdio MCP server for Claude, Cursor, Windsurf, and Cline |

### Verify an Order from the CLI

```bash
npx @trinity-cosmic-oracle/sdk verify base 0x4773c6a82d297e23122fc530944e7a36b5bd764d929226d2863cc5212d44fd59
```

### Read Live Service Info and Quote Fee (ethers v6)

```typescript
import { ethers } from "ethers";

const ORACLE_ADDRESS = "0xf6D7335C95239DD697518e575cb0caFD5560099c";
const ABI = [
  "function quoteEthFee() view returns (uint256)",
  "function usdFeeMicros() view returns (uint256)",
  "function usdc() view returns (address)"
];

const provider = new ethers.JsonRpcProvider("https://base-rpc.publicnode.com");
const oracle = new ethers.Contract(ORACLE_ADDRESS, ABI, provider);

const [ethFeeWei, usdMicros, usdcAddress] = await Promise.all([
  oracle.quoteEthFee(),
  oracle.usdFeeMicros(),
  oracle.usdc(),
]);

console.log({
  ethFeeEth: ethers.formatEther(ethFeeWei),
  usdPrice: Number(usdMicros) / 1e6, // 2.5
  usdcAddress,
});
```

## MCP Server (Read-Only)

Trinity Cosmic Oracle is listed in the official MCP Registry as `dev.trinityoracle/oracle`.

### Remote Streamable HTTP Endpoint

```text
https://trinityoracle.dev/api/oracle-v2/mcp
```

### Local stdio MCP Configuration (`mcp.json`)

```json
{
  "mcpServers": {
    "trinity-cosmic-oracle": {
      "command": "npx",
      "args": ["-y", "@trinity-cosmic-oracle/mcp-server"]
    }
  }
}
```

Available read-only MCP tools (14 hosted on `https://trinityoracle.dev/api/oracle-v2/mcp` v2.4.0; 12 local stdio via `@trinity-cosmic-oracle/mcp-server` v1.3.0):
- `get_service_info` — live contract addresses (Scheduled v2 & Fast Lane v1), supported chains, all three $2.50 tiers, Cosmic Salting spec, and live ETH quotes
- `get_order_status` — check on-chain status, `challengeUntil`, and `resultHash` for any Scheduled v2 `requestId` or `payment_tx`
- `get_fast_lane_status` — check on-chain status, locked drand round, delivered `randomWord`, and 3-min refund eligibility for any Fast Lane v1 draw
- `verify_order` — independently verify a Scheduled v2 order against public RPCs and drand quicknet (optional Cosmic-Salt `paymentId` check)
- `verify_cosmic_draw` — verify a Pre-Committed Cosmic-Salted Scheduled v2 draw (`TRINITY_COSMIC_SALT_V1`) on-chain via `payment_tx` or offline via `payer` + `expected_payment_id`
- `get_integration_snippet` — pull compiler-checked Solidity & SDK snippets (`eth_pull`, `usdc`, `vrf_migration`, `kleros`, `fast_lane`, or `cosmic_salt`)
- `prepare_order_tx` / `prepare_refund_tx` — non-custodial Scheduled v2 transaction builders (supports `cosmic_salt=true` / `beacon_packet_hash`)
- `prepare_fast_lane_tx` — non-custodial Fast Lane v1 transaction builder (`buy_pack_eth`, `buy_pack_usdc`, `request_fast`, `request_fast_eth`, `claim_refund`)
- `verify_seed_anchor` / `get_seed_anchor_snippet` / `get_wallet_orders` — Seed Anchor verification and wallet history
- `get_cosmic_beacon_latest` / `get_beacon_health` — live 60-second NOAA Cosmic Entropy Beacon provenance and health (public provenance only, never a VRF)

## Machine-Readable Endpoints & Agent Metadata

- `https://trinityoracle.dev/llms.txt` — LLM-readable overview and index
- `https://trinityoracle.dev/llms-full.txt` — complete technical specification in one plain-text fetch
- `https://trinityoracle.dev/index.md` · `/architecture.md` · `/beacon.md` · `/fast-lane.md` — plain Markdown mirrors for AI crawlers
- `https://trinityoracle.dev/openapi.json` — OpenAPI specification
- `https://trinityoracle.dev/.well-known/agent-card.json` — A2A agent card
- `https://trinityoracle.dev/oracle/vrf-migration.txt` — Chainlink VRF v2 migration guide
- Agent skill install: `npx skills add Trinity-Cosmic-Oracle/trinity-cosmic-oracle`
- ERC-8004 agent IDs: Base `#1233974`, Arbitrum One `#1713`

## Scaffold-ETH 2 Extension

Spin up a full-stack raffle demo with a local mock oracle ready to switch to the live contract:

```bash
npx create-eth@latest -e Trinity-Cosmic-Oracle/se2-extension
```
