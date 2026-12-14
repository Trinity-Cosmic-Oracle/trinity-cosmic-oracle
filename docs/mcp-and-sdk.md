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

Available read-only MCP tools:
- `get_service_info` — live contract address, supported chains, pricing, and timing parameters
- `get_order_status` — check on-chain status, `challengeUntil`, and `resultHash` for any `requestId`
- `get_integration_snippet` — pull ready-to-use Solidity or TypeScript starter snippets

## Machine-Readable Endpoints & Agent Metadata

- `https://trinityoracle.dev/llms.txt` — LLM-readable overview and integration reference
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
