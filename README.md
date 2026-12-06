# Trinity Cosmic Oracle — Solidity starter kit

**English** · [简体中文](i18n/README.zh-CN.md) · [日本語](i18n/README.ja.md) · [한국어](i18n/README.ko.md) · [Español](i18n/README.es.md) · [Português](i18n/README.pt-BR.md)

Verifiable on-chain randomness for smart contracts on **Base** and **Arbitrum One**.
Flat **$2.50 per draw** in USDC or ETH. No LINK token, no subscription, no callback.

Each draw is locked to a future public [drand quicknet](https://drand.love) round, so nobody — including the oracle operator — can know or choose the result in advance. Anyone can re-check any order at [trinityoracle.dev](https://trinityoracle.dev).

| | |
|---|---|
| Service contract (same on both chains) | `0xf6D7335C95239DD697518e575cb0caFD5560099c` |
| Chains | Base (8453), Arbitrum One (42161) |
| Price | $2.50 flat, in Circle USDC or quoted ETH, plus network gas |
| Result arrives | usually 2–3 minutes after payment |
| Final after | a 5-minute challenge window |
| Refund | full $2.50 claimable if nothing is delivered within 17 minutes |
| Source terms hash | `0x3d823e84110f9acee2dc0c0108d24732c8817cff92d838b32ac7e61bcd02f083` |
| Verified source | BaseScan, Arbiscan, Sourcify |

**Good fit:** scheduled raffles, NFT allowlists and reveals, tournament seeding, DAO / jury / grant-reviewer selection.
**Not a fit:** instant dice or same-block games that need a result within seconds.

## What is in this repo

| File | What it does |
|---|---|
| [`src/ITrinityOracleV2.sol`](src/ITrinityOracleV2.sol) | The live contract's interface |
| [`src/TrinityConsumer.sol`](src/TrinityConsumer.sol) | Base contract: request, `drawStatus()`, refunds, `_pickDistinct()` |
| [`src/ScheduledRaffle.sol`](src/ScheduledRaffle.sol) | Starter 1 — raffle / allowlist with N distinct winners |
| [`src/RandomJury.sol`](src/RandomJury.sol) | Starter 2 — DAO jury, grant reviewers, committee rotation |
| [`src/TournamentSeeding.sol`](src/TournamentSeeding.sol) | Starter 3a — random bracket order |
| [`src/NftReveal.sol`](src/NftReveal.sol) | Starter 3b — fair delayed NFT metadata reveal |
| [`src/adapters/kleros/TrinityRNG.sol`](src/adapters/kleros/TrinityRNG.sol) | Kleros v2 `IRNG` adapter for juror drawing |
| [`test/`](test) | 23 local tests with a mock oracle + 2 tests against the live contract on a fork |
| [`skills/trinity-cosmic-oracle/SKILL.md`](skills/trinity-cosmic-oracle/SKILL.md) | Agent skill for Claude Code, Cursor, Codex and others |
| [`AGENTS.md`](AGENTS.md), [`.cursor/rules/`](.cursor/rules) | Instructions coding assistants read automatically |

## Quick start (Foundry)

```bash
git clone --recurse-submodules https://github.com/Trinity-Cosmic-Oracle/trinity-cosmic-oracle
cd trinity-cosmic-oracle
forge test                                   # 14 local tests
BASE_RPC_URL=https://base-rpc.publicnode.com forge test --match-contract LiveContract -vv   # reads the live contract
```

Use it in your own Foundry project:

```bash
forge install Trinity-Cosmic-Oracle/trinity-cosmic-oracle
# remapping: trinity/=lib/trinity-cosmic-oracle/src/
```

## The whole integration

```solidity
import {TrinityConsumer} from "trinity/TrinityConsumer.sol";

contract MyDraw is TrinityConsumer {
    address public immutable owner = msg.sender;
    bytes32 public requestId;
    constructor() TrinityConsumer(0xf6D7335C95239DD697518e575cb0caFD5560099c) {}

    // 1. Freeze your entrants/rules first, then pay and request.
    //    Send quoteDrawFee() plus ~2% for ETH price movement; the extra becomes your credit.
    function start() external payable { requestId = _requestRandomness(msg.value); }

    // 2. About 8 minutes later (2-3 min delivery + 5 min challenge window):
    function finish() external {
        (DrawStatus s, bytes32 result) = drawStatus(requestId);
        require(s == DrawStatus.Ready, "not final yet");
        uint256 winnerIndex = uint256(result) % 100;
        // ...
    }

    function _fundsOwner() internal view override returns (address) { return owner; }
}
```

`drawStatus()` returns **Ready** only after the challenge window. If it returns **Failed** (refunded or overdue), call `claimDrawRefund(requestId)` to bring the $2.50 back to your contract and request again if your rules allow.

## Deploy an example

```bash
EXAMPLE=raffle CLOSES_IN=86400 WINNERS=3 \
  forge script script/DeployExample.s.sol --rpc-url base --account <your-keystore> --broadcast
```
`EXAMPLE` is `raffle`, `jury`, `seeding` or `reveal`. Use `--rpc-url arbitrum` for Arbitrum One.

## Paying with USDC instead of ETH

Approve the service contract for 2.5 USDC (`2_500_000`), then call `requestWithUsdc`, or use `requestWithUsdcPermit` for one transaction. For many draws, `depositUsdc` once and use `_requestRandomnessFromCredit(1)`.
USDC: Base `0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913`, Arbitrum One `0xaf88d065e77c8cC2239327C5EDb3A432268e5831`.

## Kleros v2 (IRNG adapter)

[`TrinityRNG`](src/adapters/kleros/TrinityRNG.sol) implements Kleros v2's `IRNG` interface, so a Kleros court on Arbitrum One can draw jurors with Trinity randomness. It can stand in for `ChainlinkRNG` or be the primary source inside Kleros' `RNGWithFallback`.

- `requestRandomness()` pays one $2.50 draw in ETH from the adapter's balance. Fund it by sending ETH to it.
- `receiveRandomness()` returns `0` until the result is final (about 8 minutes after payment, including the 5-minute challenge window), then the same number on every call.
- If a draw is overdue or rejected, the next `receiveRandomness()` call reclaims the fee and pays a fresh draw automatically.
- Owner (governor) can change the consumer, change the 2% price margin and withdraw funds. Only the consumer can request and receive.

```solidity
TrinityRNG rng = new TrinityRNG(0xf6D7335C95239DD697518e575cb0caFD5560099c, governor, sortitionModule);
```

## Moving from Chainlink VRF v2

Chainlink VRF v2 shut down on November 30, 2026. Trinity is **not** ABI-compatible with VRF: there is no coordinator callback. You request, then read. See the line-by-line [migration guide](https://trinityoracle.dev/oracle/vrf-migration.txt).

## For AI agents

- MCP server (read-only, Streamable HTTP): `https://trinityoracle.dev/api/oracle-v2/mcp` — listed in the official MCP Registry as `dev.trinityoracle/oracle`
- [llms.txt](https://trinityoracle.dev/llms.txt) · [OpenAPI](https://trinityoracle.dev/openapi.json) · [Agent card](https://trinityoracle.dev/.well-known/agent-card.json)
- Agent skill: `npx skills add Trinity-Cosmic-Oracle/trinity-cosmic-oracle`
- Agent Plugins 1.0 package: [`plugin.json`](plugin.json) + [`mcp.json`](mcp.json) at the repo root (skill + MCP server in one install)
- ERC-8004 agent: Base #1233974, Arbitrum One #1713

## Scaffold-ETH 2

```bash
npx create-eth@latest -e Trinity-Cosmic-Oracle/se2-extension
```
A raffle page with a local mock oracle, ready to point at the live contract.

## License

MIT
