# Trinity Cosmic Oracle — Solidity スターターキット

[English](../README.md) · [简体中文](README.zh-CN.md) · **日本語** · [한국어](README.ko.md) · [Español](README.es.md) · [Português](README.pt-BR.md)

**Base** と **Arbitrum One** のスマートコントラクト向け、検証可能なオンチェーン乱数です。
1 回の抽選は一律 **2.50 ドル**（USDC または ETH）。LINK トークン不要、サブスクリプション不要、コールバックなし。

各抽選は将来の公開 drand quicknet ラウンドに固定されるため、オラクル運営者を含め誰も結果を事前に知ることも選ぶこともできません。どの注文も [trinityoracle.dev](https://trinityoracle.dev) で独立して検証できます。

| | |
|---|---|
| サービスコントラクト（両チェーン共通） | `0xf6D7335C95239DD697518e575cb0caFD5560099c` |
| チェーン | Base (8453)、Arbitrum One (42161) |
| 価格 | 一律 2.50 ドル（Circle USDC または見積もり ETH）＋ ガス代 |
| 結果の到着 | 通常、支払いから 2〜3 分 |
| 確定 | 5 分間のチャレンジ期間の後 |
| 返金 | 17 分以内に届かなければ 2.50 ドル全額を請求可能 |

**向いている用途：** 定時抽選、NFT アローリストとリビール、トーナメントのシード決め、DAO・陪審・審査員のランダム選出。
**向いていない用途：** 数秒以内に結果が必要な即時ダイスや同一ブロック内のゲーム。

## クイックスタート（Foundry）

```bash
git clone --recurse-submodules https://github.com/Trinity-Cosmic-Oracle/trinity-cosmic-oracle
cd trinity-cosmic-oracle
forge test
```

## サンプルコントラクト

- `src/ScheduledRaffle.sol` — 定時抽選・アローリスト（重複なしの当選者 N 名）
- `src/RandomJury.sol` — DAO 陪審・助成金審査員の選出
- `src/TournamentSeeding.sol` — トーナメント表のランダム順
- `src/NftReveal.sol` — 公平な NFT 遅延リビール
- `src/TrinityConsumer.sol` — 基底コントラクト：リクエスト、`drawStatus()`、返金

流れ：参加者を確定してから支払い・リクエスト。約 8 分後に `drawStatus()` が **Ready** を返したら結果を読み取ります。**Failed** の場合は `claimDrawRefund(requestId)` で費用を取り戻し、再リクエストできます。

## Chainlink VRF v2 からの移行

Chainlink VRF v2 は 2026 年 11 月 30 日に終了しました。Trinity は VRF と ABI 互換ではありません（コールバックなし、リクエストしてから読み取り）。[移行ガイド](https://trinityoracle.dev/oracle/vrf-migration.txt)（英語）をご覧ください。

## License

MIT
