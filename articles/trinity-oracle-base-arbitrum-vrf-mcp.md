---
title: "LINK不要・サブスク不要でBase/Arbitrumの検証可能乱数を実装する（$0.05高速コールバック＆MCP対応）"
emoji: "🎲"
type: "tech"
topics: ["solidity", "web3", "mcp", "base", "ethereum"]
published: true
---

Base Mainnet や Arbitrum One でオンチェーン乱数（抽選・NFTリビール・ダイスゲーム・トーナメント編成など）を実装したことがある方なら、従来の VRF 導入に伴う次の運用コストに心当たりがあるはずです。

- サブスクリプション口座の作成・残高監視・チャージ運用
- LINK トークンの調達・ブリッジ（または変動するネイティブトークン手数料）
- コンシューマーコントラクトの事前登録（allowlist 管理）
- ガス代高騰時の `fulfillRandomWords()` リバート対策と `callbackGasLimit` 調整

これまで「数秒で返る高速ゲームにはプッシュ型 VRF」「遅くてもよい抽選にはプル型 `drand`」という二択が一般的でしたが、**Trinity Cosmic Oracle** はこの両方を **LINK 不要・サブスクリプション不要・USDC/ETH 固定価格** でカバーします。

- **Fast Lane v1**: オンチェーン EIP-2537 BLS12-381 検証による高速コールバック（**エンドツーエンド約 9〜13 秒 / 1回 $0.05**）
- **Scheduled Oracle v2**: コールバックガス事故ゼロのプル型抽選（**1回 $2.50 固定**）
- **Seed Anchor**: オフチェーンの Provably Fair カジノ・ゲーム向けシード固定（**1ローテーション $2.50 固定**）

ウォレット接続なしで実際の将来の `drand` ラウンドを使ったブラウザ内 BLS12-381 検証デモも公開しています。
https://trinityoracle.dev/fast-lane

---

## Chainlink VRF v2.5 との比較

| 機能・仕様 | Chainlink VRF v2.5 | Trinity Cosmic Oracle（Fast Lane v1 + Scheduled v2） |
| --- | --- | --- |
| **高速ゲームの応答速度** | 数秒（チェーン依存） | **約 9〜13 秒（真の E2E）**（6秒以上先の未来ラウンドにロック。Arbitrum One メインネット実測 13.1 秒 / テストネット 50回中央値 約 4.5 秒） |
| **高速ゲームの料金** | 変動ガス代 + LINK/ネイティブ上乗せ | **1回 $0.05**（50回パック $2.50、または単発 $0.05） |
| **定期抽選・プル型取得** | 同様にサブスク＆コールバック管理が必要 | **1回 $2.50 固定**（コールバックなし＝ガス不足リバートなし） |
| **支払い・初期設定** | LINK、Subscription ID、Consumer 登録 | **設定ゼロ** — **ETH** / **USDC** / ガスレス承認 **EIP-2612 USDC Permit** で直接支払い |
| **暗号学的証明** | 独自 VRF 証明 | 公開 **League of Entropy (`drand` quicknet)** を **EIP-2537 BLS12-381** でオンチェーン検証 |
| **遅延時の返金保証** | サブスクリプション手動管理 | 期限超過時は誰でもオンチェーンで全額返金請求可能（Fast Lane: **3分** / Scheduled: **17分**） |

---

## メインネット稼働中のコントラクト（Base & Arbitrum One 同一アドレス）

両コントラクトとも **Base Mainnet (`8453`)** および **Arbitrum One (`42161`)** に同一アドレスでデプロイされ、BaseScan・Arbiscan・Sourcify にて Exact Match ソース検証済みです。

- **Fast Lane v1（オンチェーン BLS12-381 検証）**:
  `0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3`
- **Scheduled Oracle v2 & Seed Anchor**:
  `0xf6D7335C95239DD697518e575cb0caFD5560099c`

:::message
**セキュリティおよび監査の明示**
Fast Lane v1 のオンチェーン BLS12-381 検証には、zkSecurity 監査済みの `randa-mu/bls-solidity` ライブラリ（EIP-2537 プリコンパイル対応）を使用しています。ラッパーコントラクト自体はオープンソースかつ Exact Match ソース検証済みですが、ラッパー単独の第三者監査はまだ受けていません。
:::

---

## 3つの利用ティア（すべて $2.50 基準）

### 1. Fast Lane v1 — 高速オンチェーンゲーム向け（50回 $2.50 / 単発 $0.05）
ダイス、カード配布、ルートボックスなど数秒単位で結果が必要なオンチェーンゲーム向けです。

- **チャレンジ期間 0 秒**: `drand` quicknet の 48 バイト圧縮 BLS12-381 署名を EVM 内で直接検証するため、配信トランザクション確定と同時にファイナライズされます。
- **未来ラウンドロック**: リクエスト時刻から **6秒以上先**（6〜9秒先）の `drand` quicknet ラウンドにロックされるため、リレイヤーを含め誰も事前予測・操作できません。
- **同一ラウンドの検証キャッシュ**: 同じ 3 秒ラウンド内の複数リクエスト（最大 50 件）は BLS ペアリング検証を 1 回だけ実行しガスを共有します。
- **プッシュ / プル両対応**: `trinityFulfill(uint256, bytes32)` コールバック（上限 150,000 gas）に対応。仮にコンシューマー側のコールバックがリバートしても、検証済み `randomWord` はオンチェーンに保存されるため `requests(uint256)` から安全に取得可能です。
- **3分返金保証 & ガス上限保護**: L2 ガス代が 0.10 gwei を超えた場合、リレイヤーは自動一時停止します。呼び出し側は待機するか、誰でも実行可能な `fulfillRound()` で自己配信するか、3分経過後に `claimFastRefund(requestId)` で 100% 返金（クレジットは `withdrawRefundCredit()` で引き出し可能）を受けられます。

### 2. Scheduled Draw — コールバック不要の抽選・リビール向け（1回 $2.50 固定）
NFT リビール、アローリスト抽選、トーナメントシード決定、DAO 陪審員選出などに向いています。

- 支払い完了から **60秒以上先** の `drand` quicknet ラウンドにロックされ、約 2〜3 分で `resultHash` がオンチェーンに記録されます。
- 5 分間のファイナリティ期間（`challengeUntil`）経過後、自コントラクトから `requests(requestId)` をプル参照するため、コールバックのガス不足事故が構造上発生しません。
- 17 分以内に配信されない場合、誰でも `claimRefund(requestId)` で $2.50 全額を支払元へ返金できます。

### 3. Seed Anchor — オフチェーン Provably Fair カジノ向け（1回 $2.50 固定）
Crash、Dice、Roulette、Slide のように毎秒大量のスピンが発生するオフチェーンゲームで、「運営が有利な `serverSeed` を後出し・厳選していないか」を証明するパターンです。

1. 運営は `sha256(serverSeed)` をオンチェーン注文の `nonce` として事前コミットします。
2. 未来の `drand` ラウンドから確定した `resultHash` を用い、実際のゲームシードを以下の通り決定論的に導出します。

```text
gameSeed = HMAC-SHA256(key = revealedServerSeed, message = lowercase(resultHash))
```

プレイヤーはサーバーを一切信頼せず、オフライン CLI（`@trinity-cosmic-oracle/seed-anchor`）または公開チェッカー（https://trinityoracle.dev/seed-anchor ）から検証できます。

---

## Solidity 0.8.24 最小実装例

まず型付き SDK（ethers v6 / viem・wagmi ABI / Solidity インターフェース / 検証 CLI 同梱）をインストールします。

```bash
npm install @trinity-cosmic-oracle/sdk
```

### パターン A：Fast Lane v1 プッシュ型ダイス（約 20 行）

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@trinity-cosmic-oracle/sdk/contracts/ITrinityFastLaneV1.sol";

contract FastDice is ITrinityFastCallback {
    ITrinityFastLaneV1 constant FAST_LANE =
        ITrinityFastLaneV1(0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3);

    mapping(uint256 => uint8) public rolls;

    // 1. EIP-2612 Permit で 1 トランザクションで 50回パック ($2.50) を購入
    //    （ETH の場合は buyPackWithEth、通常 USDC は buyPackWithUsdc も利用可能）
    function fundPackWithPermit(uint256 deadline, uint8 v, bytes32 r, bytes32 s) external {
        FAST_LANE.buyPackWithUsdcPermit(1, deadline, v, r, s);
    }

    // 2. 高速ドローをリクエスト（1クレジット消費、コールバック上限 150,000 gas）
    function rollDie() external returns (uint256 requestId) {
        requestId = FAST_LANE.requestFast(100_000);
    }

    // 3. EIP-2537 BLS12-381 検証直後に即時ファイナライズ（チャレンジ期間 0 秒）
    function trinityFulfill(uint256 requestId, bytes32 randomWord) external override {
        require(msg.sender == address(FAST_LANE), "only Fast Lane");
        rolls[requestId] = uint8(uint256(randomWord) % 100) + 1;
    }
}
```

### パターン B：Scheduled v2 プル型抽選（コールバックなし）

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@trinity-cosmic-oracle/sdk/contracts/ITrinityOracleV2.sol";

contract ScheduledRaffle {
    ITrinityOracleV2 constant ORACLE =
        ITrinityOracleV2(0xf6D7335C95239DD697518e575cb0caFD5560099c);

    // 支払い時刻から 60秒以上先の drand quicknet ラウンドに固定する正規規約ハッシュ
    bytes32 constant TERMS =
        0x3d823e84110f9acee2dc0c0108d24732c8817cff92d838b32ac7e61bcd02f083;

    bytes32 public requestId;

    // 1. 参加者リスト確定後に $2.50 相当の ETH（+2% バッファ）でリクエスト
    //    ※ 超過分はコントラクト上で引き出し可能クレジットになります
    function startDraw() external payable {
        uint256 fee = ORACLE.quoteEthFee();
        require(msg.value >= (fee * 102) / 100, "send fee + 2% buffer");

        requestId = ORACLE.request{value: msg.value}(
            keccak256(abi.encode(address(this), block.number)),
            TERMS,
            uint64(block.timestamp + 17 minutes)
        );
    }

    // 2. 配信 + 5分ファイナリティ期間経過後にオンチェーン結果をプル取得
    function pickWinner(uint256 entrantCount) external view returns (uint256 winnerIndex) {
        (
            ,,,
            bytes32 resultHash,
            ,,,,
            uint64 challengeUntil,
            ,
            ITrinityOracleV2.State state
        ) = ORACLE.requests(requestId);

        require(
            state == ITrinityOracleV2.State.Delivered ||
            state == ITrinityOracleV2.State.RevenuePaid,
            "not delivered"
        );
        require(block.timestamp > challengeUntil, "finality period open");

        return uint256(resultHash) % entrantCount;
    }
}
```

※ USDC 払いの場合は `2_500_000`（2.5 USDC）を approve して `ORACLE.requestWithUsdc(nonce, TERMS, deadline)` を呼び出すだけで ETH 価格バッファ不要で実行できます。

---

## ローカル検証 & 実メインネット取引のワンコマンド検証

### 60秒で動く Scaffold-ETH 2 スターター（ローカル MockUsdc フォーセット付き）

ブラウザからの USDC パック購入〜Fast Dice 実行まで、ローカルチェーン (`31337`) 上でリアル資金を使わず試せる拡張パッケージを用意しています。

```bash
npx create-eth@latest -e Trinity-Cosmic-Oracle/se2-extension
```

### サーバーを一切信用しない独立 CLI 検証

当社の API やダッシュボードを信用する必要はありません。パブリック RPC と League of Entropy の公開 `drand` リレーから直接取得し、手元でビット単位で再計算できます。

```bash
# Arbitrum One 上で完了した Fast Lane v1 実取引を検証
npx @trinity-cosmic-oracle/sdk verify-fast arbitrum \
  0xb773443d2d552a4e1c4d540fbd4c170e48e078294ec45aa2575b1b4aaae9d40f

# Base Mainnet 上で完了した Scheduled v2 実取引を検証
npx @trinity-cosmic-oracle/sdk verify base \
  0x4773c6a82d297e23122fc530944e7a36b5bd764d929226d2863cc5212d44fd59
```

---

## AI エージェント向け連携（Remote MCP / Context7 / Glama）

Claude Code・Cursor・VS Code・Cline などの AI コーディングエージェントから、**API キー不要・読み取り専用（ノンカストディアル）** でコントラクト状態確認・注文検証・Solidity スニペット生成・未署名トランザクション構築を実行できるリモート MCP サーバーを公開しています。

### Streamable HTTP（推奨・インストール不要）

```json
{
  "mcpServers": {
    "trinity-cosmic-oracle": {
      "url": "https://trinityoracle.dev/api/oracle-v2/mcp"
    }
  }
}
```

### ローカル stdio 経由（npx）

```bash
npx -y @trinity-cosmic-oracle/mcp-server
```

- **Context7（AI 向け最新ドキュメントインデックス）**: https://context7.com/trinity-cosmic-oracle/trinity-cosmic-oracle
- **Glama AI（所有権確認済み・TDQS Grade A）**: https://glama.ai/mcp/connectors/dev.trinityoracle/oracle
- **llms.txt**: https://trinityoracle.dev/llms.txt

---

## 宇宙天気 Cosmic Beacon と事前コミット型 Cosmic Salting

Trinity Cosmic Oracle は、60秒間隔で 7 系統の NOAA 宇宙天気予測センター（SWPC）衛星・観測フィード（太陽風速度、地磁気 Kp 指数、陽子フラックス、電子フラックス、IMF Bz 等）を取得し、Ed25519 署名と 7 葉 SHA-256 マークル木で証明する **Cosmic Entropy Beacon** をライブ稼働させています。

Scheduled Oracle v2 では、コントラクトを再デプロイすることなく、支払い時点（未来の `drand` quicknet ラウンドが生成される 60 秒以上前）にこのマークル証明済み宇宙天気パケットハッシュを注文の `nonce` へ直接事前コミットする **Pre-Committed Cosmic Salting** に対応しています。

```solidity
nonce = keccak256(abi.encode("TRINITY_COSMIC_SALT_V1", beaconPacketHash, userSalt));
```

- ライブショーケース＆7段階ブラウザ検証ツール: https://trinityoracle.dev/beacon
- ライブパケット API: `https://trinityoracle.dev/api/beacon/current`
- アーキテクチャと技術的境界: https://trinityoracle.dev/architecture

:::message
**暗号学的な役割分担と正直な技術的境界**
1. **`drand` と宇宙天気テレメトリの役割分担**: 暗号学的な予測不可能性と操作不能性（アンバイアサビリティ）は 100% **League of Entropy (`drand` quicknet)** の未来ラウンドが担保します。公開データである 7 衛星 NOAA 宇宙天気テレメトリは「秘密エントロピー」ではなく、検証可能な物理世界のソルトおよび来歴（プロヴェナンス）として事前コミットされます（Fast Lane v1 はオンチェーン速度優先のため任意でコンシューマー側ソルト、Seed Anchor は固定の `sha256(utf8(serverSeed))` 規約を維持します）。
2. **古典暗号とポスト量子署名の境界**: `drand` quicknet の閾値 BLS12-381 署名、EVM の secp256k1 署名、Beacon の Ed25519 署名はすべて**古典暗号**です。オプションで提供している FIPS 204 準拠の **ML-DSA-87 出力証明レシート** は（支払い前に事前ピン留めした SHA3-256 公開鍵ハッシュと照合する場合に限り）出力ステートメントのポスト量子真正性を保証するものであり、`drand` 自体をポスト量子化するものではありません。
:::

---

## リンク一覧

- **公式サイト・ドキュメント・ブラウザ検証ツール**: https://trinityoracle.dev
- **Fast Lane v1 ライブデモ**: https://trinityoracle.dev/fast-lane
- **Seed Anchor 検証ツール**: https://trinityoracle.dev/seed-anchor
- **GitHub（Foundry スターター / FastDice 例）**: https://github.com/Trinity-Cosmic-Oracle/trinity-cosmic-oracle
- **Remote MCP エンドポイント**: `https://trinityoracle.dev/api/oracle-v2/mcp`

Base や Arbitrum One で LINK サブスクリプション運用に疲れた方、または MCP 経由で AI エージェントに安全なオンチェーン乱数連携を組み込みたい方は、ぜひブラウザデモや CLI 検証を試してみてください。
