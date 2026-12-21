# Trinity Cosmic Oracle — Solidity 入门套件

[English](../README.md) · **简体中文** · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · [Português](README.pt-BR.md)

**适用于 Base 和 Arbitrum One 智能合约的宇宙融合、可验证链上随机数** — 将来自 **7 条实时 NOAA 卫星数据源**的实时空间天气遥测数据（每 60 秒哈希并写入仅追加的 SHA-256 默克尔树）与未来的 **drand quicknet** 脉冲绑定。

提供三种固定 **2.50 美元**档位（可使用 Circle USDC 或按 TWAP 报价的 ETH 支付 — **无需 LINK 代币，无需订阅**）：

* **1 次定时抽取（固定 2.50 美元）** — 拉取模式（无回调），2–3 分钟交付 + 5 分钟最终确认窗口，17 分钟全额退款，可选宇宙加盐（`TRINITY_COSMIC_SALT_V1`）。
* **1 次种子锚定（固定 2.50 美元）** — 面向链下可证明公平的赌场/抽奖服务端种子锚定，使用 HMAC-SHA256 派生。
* **50 次快速通道抽取（2.50 美元打包 / 单次 0.05 美元）** — 基于 drand quicknet 的链上 EIP-2537 BLS12-381 验证，实测中位交付时间约 4.5 秒，推送回调（`<= 150,000` gas），3 分钟自动退款。

每次抽取都锁定在未来的公开 [drand quicknet](https://drand.love) 轮次上，因此任何人（包括预言机运营方）都无法提前知道或选择结果。任何人都可以在 [trinityoracle.dev](https://trinityoracle.dev/) 上独立核验任意订单或实时空间天气见证。

| | |
|---|---|
| 定时版 v2 与种子锚定合约（两条链地址相同） | `0xf6D7335C95239DD697518e575cb0caFD5560099c` |
| 快速通道 v1 合约（两条链地址相同） | `0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3` |
| 链 | Base (8453)、Arbitrum One (42161) |
| 价格 | 固定 2.50 美元（1 次定时抽取、1 次种子锚定，或 50 次快速通道抽取 / 单次 0.05 美元），Circle USDC 或按报价 ETH，另加网络 gas |
| 定时版 v2 时效与退款 | 2–3 分钟交付 + 5 分钟质疑窗口；17 分钟内未交付可通过 `claimRefund` 全额退款 |
| 快速通道 v1 时效与退款 | 实测中位约 4.5 秒回调（`<= 150,000` gas）；3 分钟未交付可通过 `claimFastRefund` 自动退款 |
| 开源验证 | BaseScan、Arbiscan、Sourcify |

**适合：** 定时抽奖、NFT 白名单与揭示、锦标赛种子排位、DAO / 陪审团 / 评审随机选择、链下赌场种子锚定，以及快速链上骰子/游戏（中位约 4.5 秒回调）。
**不适合：** 需要超过 150,000 gas 的回调，或要求 2 秒以内同区块结果的即时游戏。

## 快速开始（Foundry）

```bash
git clone --recurse-submodules https://github.com/Trinity-Cosmic-Oracle/trinity-cosmic-oracle
cd trinity-cosmic-oracle
forge test
```

## 示例合约

- `src/ITrinityOracleV2.sol` — 定时版 v2 合约接口
- `src/ITrinityFastLaneV1.sol` — 快速通道 v1 合约接口（`ITrinityFastLaneV1` + `ITrinityFastCallback`）
- `src/TrinityConsumer.sol` — 定时版 v2 基础合约：请求、`drawStatus()`、退款、`_pickDistinct()`
- `src/FastDice.sol` — 快速通道 v1 回调示例（50 次 2.50 美元打包、`requestFast`、`trinityFulfill`、3 分钟退款）
- `src/ScheduledRaffle.sol` — 定时抽奖 / 白名单，抽出 N 个不重复的中奖者
- `src/RandomJury.sol` — DAO 陪审团、资助评审随机选择
- `src/TournamentSeeding.sol` — 随机锦标赛对阵顺序
- `src/NftReveal.sol` — 公平的 NFT 延迟揭示

流程（定时版 v2）：先冻结参与者，再付款请求；约 8 分钟后 `drawStatus()` 返回 **Ready** 时读取结果。返回 **Failed** 时，调用 `claimDrawRefund(requestId)` 取回费用后可重新请求。

## 从 Chainlink VRF v2 迁移

Chainlink VRF v2 已于 2026 年 11 月 30 日停止服务。参见[迁移指南](https://trinityoracle.dev/oracle/vrf-migration.txt)（英文）。

## License

MIT
