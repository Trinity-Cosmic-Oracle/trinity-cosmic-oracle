# Trinity Cosmic Oracle — Solidity 入门套件

[English](../README.md) · **简体中文** · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · [Português](README.pt-BR.md)

适用于 **Base** 和 **Arbitrum One** 智能合约的可验证链上随机数。
每次抽取固定 **2.50 美元**，可用 USDC 或 ETH 支付。无需 LINK 代币，无需订阅，无回调。

每次抽取都锁定在未来的公开 drand quicknet 轮次上，因此任何人（包括预言机运营方）都无法提前知道或选择结果。任何订单都可以在 [trinityoracle.dev](https://trinityoracle.dev) 上独立核验。

| | |
|---|---|
| 服务合约（两条链地址相同） | `0xf6D7335C95239DD697518e575cb0caFD5560099c` |
| 链 | Base (8453)、Arbitrum One (42161) |
| 价格 | 固定 2.50 美元（Circle USDC 或按报价的 ETH），另加网络 gas |
| 结果到达 | 通常在付款后 2–3 分钟 |
| 最终确认 | 5 分钟质疑窗口之后 |
| 退款 | 17 分钟内未交付，可全额取回 2.50 美元 |

**适合：** 定时抽奖、NFT 白名单与揭示、锦标赛种子排位、DAO / 陪审团 / 评审随机选择。
**不适合：** 需要数秒内出结果的即时骰子或同区块游戏。

## 快速开始（Foundry）

```bash
git clone --recurse-submodules https://github.com/Trinity-Cosmic-Oracle/trinity-cosmic-oracle
cd trinity-cosmic-oracle
forge test
```

## 示例合约

- `src/ScheduledRaffle.sol` — 定时抽奖 / 白名单，抽出 N 个不重复的中奖者
- `src/RandomJury.sol` — DAO 陪审团、资助评审随机选择
- `src/TournamentSeeding.sol` — 随机锦标赛对阵顺序
- `src/NftReveal.sol` — 公平的 NFT 延迟揭示
- `src/TrinityConsumer.sol` — 基础合约：请求、`drawStatus()`、退款

流程：先冻结参与者，再付款请求；约 8 分钟后 `drawStatus()` 返回 **Ready** 时读取结果。返回 **Failed** 时，调用 `claimDrawRefund(requestId)` 取回费用后可重新请求。

## 从 Chainlink VRF v2 迁移

Chainlink VRF v2 已于 2026 年 11 月 30 日停止服务。Trinity 与 VRF 的 ABI 不兼容：没有回调，先请求、后读取。参见[迁移指南](https://trinityoracle.dev/oracle/vrf-migration.txt)（英文）。

## License

MIT
