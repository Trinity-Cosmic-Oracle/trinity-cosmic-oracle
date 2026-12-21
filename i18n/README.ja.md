# Trinity Cosmic Oracle — Solidity スターターキット

[English](../README.md) · [简体中文](README.zh-CN.md) · **日本語** · [한국어](README.ko.md) · [Español](README.es.md) · [Português](README.pt-BR.md)

**Base および Arbitrum One のスマートコントラクト向け、宇宙融合型・検証可能なオンチェーン乱数** — **7 つのライブ NOAA 衛星フィード**からのリアルタイム宇宙天気テレメトリ（60 秒ごとに追記専用 SHA-256 マークルツリーへハッシュ記録）を、将来の **drand quicknet** パルスに結合します。

一律 **$2.50** の 3 つのティアで提供（Circle USDC または TWAP 見積もり ETH で支払い — **LINK トークン不要、サブスクリプション不要**）：

* **スケジュール抽選 1 回（一律 $2.50）** — プル型（コールバックなし）、2〜3 分で配信 ＋ 5 分間の確定ウィンドウ、17 分で全額返金、オプションのコズミックソルティング（`TRINITY_COSMIC_SALT_V1`）。
* **シードアンカー 1 回（一律 $2.50）** — HMAC-SHA256 導出を用いた、オフチェーンの証明可能な公正カジノ／抽選向けサーバーシード固定。
* **ファストレーン抽選 50 回（$2.50 パック / 1 回 $0.05）** — drand quicknet 上のオンチェーン EIP-2537 BLS12-381 検証、実測中央値 約 4.5 秒配信、プッシュコールバック（`<= 150,000` gas）、3 分で自動返金。

各抽選は将来の公開 [drand quicknet](https://drand.love) ラウンドに固定されるため、オラクル運営者を含め誰も結果を事前に知ることも選ぶこともできません。誰でも [trinityoracle.dev](https://trinityoracle.dev/) で任意の注文やライブ宇宙天気ウィットネスを独立検証できます。

| | |
|---|---|
| スケジュール v2 & シードアンカー コントラクト（両チェーン共通） | `0xf6D7335C95239DD697518e575cb0caFD5560099c` |
| ファストレーン v1 コントラクト（両チェーン共通） | `0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3` |
| チェーン | Base (8453)、Arbitrum One (42161) |
| 価格 | 一律 $2.50（スケジュール抽選 1 回、シードアンカー 1 回、またはファストレーン抽選 50 回・$0.05/回）Circle USDC または見積もり ETH ＋ ガス代 |
| スケジュール v2 の時間と返金 | 2〜3 分で配信 ＋ 5 分間のチャレンジ期間；17 分以内に未配信なら `claimRefund` で全額返金 |
| ファストレーン v1 の時間と返金 | 実測中央値 約 4.5 秒コールバック（`<= 150,000` gas）；3 分で `claimFastRefund` による自動返金 |
| ソース検証済み | BaseScan、Arbiscan、Sourcify |

**向いている用途：** 定時抽選、NFT アローリストとリビール、トーナメントのシード決め、DAO・陪審・審査員のランダム選出、オフチェーンカジノのシードアンカー、高速なオンチェーンダイス／ゲーム（中央値 約 4.5 秒コールバック）。
**向いていない用途：** 150,000 gas を超えるコールバックが必要な処理、または 2 秒未満の同一ブロック内ゲーム。

## クイックスタート（Foundry）

```bash
git clone --recurse-submodules https://github.com/Trinity-Cosmic-Oracle/trinity-cosmic-oracle
cd trinity-cosmic-oracle
forge test
```

## サンプルコントラクト

- `src/ITrinityOracleV2.sol` — スケジュール v2 ライブコントラクトインターフェース
- `src/ITrinityFastLaneV1.sol` — ファストレーン v1 ライブコントラクトインターフェース（`ITrinityFastLaneV1` + `ITrinityFastCallback`）
- `src/TrinityConsumer.sol` — スケジュール v2 基底コントラクト：リクエスト、`drawStatus()`、返金、`_pickDistinct()`
- `src/FastDice.sol` — ファストレーン v1 コールバックサンプル（50 回 $2.50 パック、`requestFast`、`trinityFulfill`、3 分返金）
- `src/ScheduledRaffle.sol` — 定時抽選・アローリスト（重複なしの当選者 N 名）
- `src/RandomJury.sol` — DAO 陪審・助成金審査員の選出
- `src/TournamentSeeding.sol` — トーナメント表のランダム順
- `src/NftReveal.sol` — 公平な NFT 遅延リビール

流れ（スケジュール v2）：参加者を確定してから支払い・リクエスト。約 8 分後に `drawStatus()` が **Ready** を返したら結果を読み取ります。**Failed** の場合は `claimDrawRefund(requestId)` で費用を取り戻し、再リクエストできます。

## Chainlink VRF v2 からの移行

Chainlink VRF v2 は 2026 年 11 月 30 日に終了しました。[移行ガイド](https://trinityoracle.dev/oracle/vrf-migration.txt)（英語）をご覧ください。

## License

MIT
