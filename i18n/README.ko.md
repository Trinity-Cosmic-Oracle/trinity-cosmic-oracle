# Trinity Cosmic Oracle — Solidity 스타터 키트

[English](../README.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · **한국어** · [Español](README.es.md) · [Português](README.pt-BR.md)

**Base 및 Arbitrum One 스마트 컨트랙트를 위한 우주 융합·검증 가능한 온체인 난수** — **7개의 실시간 NOAA 위성 피드**에서 수집한 우주 기상 텔레메트리(60초마다 추가 전용 SHA-256 머클 트리로 해싱)를 미래의 **drand quicknet** 펄스에 결합합니다.

고정 **$2.50** 세 가지 티어로 제공됩니다(Circle USDC 또는 TWAP 견적 ETH 결제 — **LINK 토큰 불필요, 구독 불필요**):

* **예약 추첨 1회 (고정 $2.50)** — 풀(pull) 모델(콜백 없음), 2–3분 전달 + 5분 확정 기간, 17분 전액 환불, 선택적 코즈믹 솔팅(`TRINITY_COSMIC_SALT_V1`).
* **시드 앵커 1회 (고정 $2.50)** — HMAC-SHA256 파생을 사용하는 오프체인 공정 카지노/래플 서버 시드 앵커링.
* **패스트 레인 추첨 50회 ($2.50 팩 / 단건 $0.05)** — drand quicknet 기반 온체인 EIP-2537 BLS12-381 검증, 실측 중앙값 약 4.5초 전달, 푸시 콜백(`<= 150,000` gas), 3분 자동 환불.

각 추첨은 미래의 공개 [drand quicknet](https://drand.love) 라운드에 고정되므로, 오라클 운영자를 포함해 누구도 결과를 미리 알거나 고를 수 없습니다. 누구나 [trinityoracle.dev](https://trinityoracle.dev/)에서 모든 주문과 실시간 우주 기상 위트니스를 독립적으로 검증할 수 있습니다.

| | |
|---|---|
| 예약 v2 및 시드 앵커 컨트랙트 (두 체인 동일 주소) | `0xf6D7335C95239DD697518e575cb0caFD5560099c` |
| 패스트 레인 v1 컨트랙트 (두 체인 동일 주소) | `0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3` |
| 체인 | Base (8453), Arbitrum One (42161) |
| 가격 | 고정 $2.50 (예약 추첨 1회, 시드 앵커 1회, 또는 패스트 레인 50회·$0.05/회), Circle USDC 또는 견적 ETH + 네트워크 가스비 |
| 예약 v2 시간 및 환불 | 2–3분 전달 + 5분 이의 제기 기간; 17분 미전달 시 `claimRefund`로 전액 환불 |
| 패스트 레인 v1 시간 및 환불 | 실측 중앙값 약 4.5초 콜백(`<= 150,000` gas); 3분 미전달 시 `claimFastRefund`로 자동 환불 |
| 소스 검증 | BaseScan, Arbiscan, Sourcify |

**적합:** 정기 추첨, NFT 화이트리스트와 리빌, 토너먼트 시드 배정, DAO·배심원·심사위원 무작위 선정, 오프체인 카지노 시드 앵커, 빠른 온체인 주사위/게임(중앙값 약 4.5초 콜백).
**부적합:** 150,000 gas를 초과하는 콜백이나 2초 미만의 동일 블록 게임.

## 빠른 시작 (Foundry)

```bash
git clone --recurse-submodules https://github.com/Trinity-Cosmic-Oracle/trinity-cosmic-oracle
cd trinity-cosmic-oracle
forge test
```

## 예제 컨트랙트

- `src/ITrinityOracleV2.sol` — 예약 v2 라이브 컨트랙트 인터페이스
- `src/ITrinityFastLaneV1.sol` — 패스트 레인 v1 라이브 컨트랙트 인터페이스(`ITrinityFastLaneV1` + `ITrinityFastCallback`)
- `src/TrinityConsumer.sol` — 예약 v2 기본 컨트랙트: 요청, `drawStatus()`, 환불, `_pickDistinct()`
- `src/FastDice.sol` — 패스트 레인 v1 콜백 스타터(50회 $2.50 팩, `requestFast`, `trinityFulfill`, 3분 환불)
- `src/ScheduledRaffle.sol` — 정기 추첨 / 화이트리스트, 중복 없는 당첨자 N명
- `src/RandomJury.sol` — DAO 배심원, 지원금 심사위원 선정
- `src/TournamentSeeding.sol` — 무작위 대진표 순서
- `src/NftReveal.sol` — 공정한 NFT 지연 리빌

흐름(예약 v2): 참가자를 먼저 확정한 뒤 결제·요청합니다. 약 8분 뒤 `drawStatus()`가 **Ready**를 반환하면 결과를 읽습니다. **Failed**이면 `claimDrawRefund(requestId)`로 비용을 돌려받고 다시 요청할 수 있습니다.

## Chainlink VRF v2에서 옮겨오기

Chainlink VRF v2는 2026년 11월 30일에 종료되었습니다. [마이그레이션 가이드](https://trinityoracle.dev/oracle/vrf-migration.txt)(영문)를 참고하세요.

## License

MIT
