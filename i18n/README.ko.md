# Trinity Cosmic Oracle — Solidity 스타터 키트

[English](../README.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · **한국어** · [Español](README.es.md) · [Português](README.pt-BR.md)

**Base** 와 **Arbitrum One** 스마트 컨트랙트를 위한 검증 가능한 온체인 난수입니다.
추첨 1회당 고정 **2.50달러**, USDC 또는 ETH로 결제합니다. LINK 토큰, 구독, 콜백이 필요 없습니다.

각 추첨은 미래의 공개 drand quicknet 라운드에 고정되므로, 오라클 운영자를 포함해 누구도 결과를 미리 알거나 고를 수 없습니다. 모든 주문은 [trinityoracle.dev](https://trinityoracle.dev) 에서 독립적으로 검증할 수 있습니다.

| | |
|---|---|
| 서비스 컨트랙트 (두 체인 동일 주소) | `0xf6D7335C95239DD697518e575cb0caFD5560099c` |
| 체인 | Base (8453), Arbitrum One (42161) |
| 가격 | 고정 2.50달러 (Circle USDC 또는 견적 ETH) + 네트워크 가스비 |
| 결과 도착 | 보통 결제 후 2–3분 |
| 최종 확정 | 5분 이의 제기 기간 이후 |
| 환불 | 17분 안에 전달되지 않으면 2.50달러 전액 청구 가능 |

**적합:** 정기 추첨, NFT 화이트리스트와 리빌, 토너먼트 시드 배정, DAO·배심원·심사위원 무작위 선정.
**부적합:** 몇 초 안에 결과가 필요한 즉석 주사위나 같은 블록 게임.

## 빠른 시작 (Foundry)

```bash
git clone --recurse-submodules https://github.com/Trinity-Cosmic-Oracle/trinity-cosmic-oracle
cd trinity-cosmic-oracle
forge test
```

## 예제 컨트랙트

- `src/ScheduledRaffle.sol` — 정기 추첨 / 화이트리스트, 중복 없는 당첨자 N명
- `src/RandomJury.sol` — DAO 배심원, 지원금 심사위원 선정
- `src/TournamentSeeding.sol` — 무작위 대진표 순서
- `src/NftReveal.sol` — 공정한 NFT 지연 리빌
- `src/TrinityConsumer.sol` — 기본 컨트랙트: 요청, `drawStatus()`, 환불

흐름: 참가자를 먼저 확정한 뒤 결제·요청합니다. 약 8분 뒤 `drawStatus()` 가 **Ready** 를 반환하면 결과를 읽습니다. **Failed** 이면 `claimDrawRefund(requestId)` 로 비용을 돌려받고 다시 요청할 수 있습니다.

## Chainlink VRF v2 에서 옮겨오기

Chainlink VRF v2 는 2026년 11월 30일에 종료되었습니다. Trinity 는 VRF 와 ABI 호환이 아닙니다: 콜백 없이 요청한 뒤 읽습니다. [마이그레이션 가이드](https://trinityoracle.dev/oracle/vrf-migration.txt)(영문)를 참고하세요.

## License

MIT
