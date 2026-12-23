# Trinity Cosmic Oracle — kit inicial em Solidity

[English](../README.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · **Português**

**Aleatoriedade on-chain verificável com fusão cósmica para contratos inteligentes na Base e na Arbitrum One** — vincula telemetria de clima espacial em tempo real de **7 fontes de satélite ao vivo da NOAA** (hasheadas a cada 60 s em uma árvore de Merkle SHA-256 somente de acréscimo) a pulsos futuros do **drand quicknet**.

Disponível em três modalidades de **US$ 2,50 fixos** (pagos em Circle USDC ou ETH cotado via TWAP — **sem token LINK, sem assinatura**):

* **1 Sorteio Agendado (US$ 2,50 fixos)** — modelo pull (sem callback), entrega em 2–3 min + janela de finalidade de 5 min, reembolso integral em 17 min, salting cósmico por padrão (`TRINITY_COSMIC_SALT_V1`).
* **1 Seed Anchor (US$ 2,50 fixos)** — ancoragem off-chain de server seed comprovadamente justa (provably fair) para cassinos/rifas com derivação HMAC-SHA256.
* **50 Sorteios Fast-Lane (pacote de US$ 2,50 / US$ 0,05 avulso)** — verificação on-chain EIP-2537 BLS12-381 sobre drand quicknet, mediana medida de entrega de ~4,5 s, callback push (`<= 150,000` gas), reembolso automático em 3 min.

Cada sorteio fica vinculado a uma rodada pública futura do [drand quicknet](https://drand.love), então ninguém — nem o operador do oráculo — pode saber ou escolher o resultado com antecedência. Qualquer pessoa pode verificar de forma independente qualquer pedido ou a testemunha ao vivo de clima espacial em [trinityoracle.dev](https://trinityoracle.dev/).

| | |
|---|---|
| Contrato Scheduled v2 e Seed Anchor (igual nas duas redes) | `0xf6D7335C95239DD697518e575cb0caFD5560099c` |
| Contrato Fast Lane v1 (igual nas duas redes) | `0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3` |
| Redes | Base (8453), Arbitrum One (42161) |
| Preço | US$ 2,50 fixos (1 Sorteio Agendado, 1 Seed Anchor ou 50 Sorteios Fast-Lane a US$ 0,05/sorteio) em Circle USDC ou ETH cotado, mais gas |
| Scheduled v2 (tempo e reembolso) | Entrega em 2–3 min + janela de contestação de 5 min; reembolso total em 17 min via `claimRefund` |
| Fast Lane v1 (tempo e reembolso) | Mediana medida de callback de ~4,5 s (`<= 150,000` gas); reembolso automático em 3 min via `claimFastRefund` |
| Código verificado | BaseScan, Arbiscan, Sourcify |

**Ideal para:** sorteios agendados, allowlists e revelações de NFT, chaveamento de torneios, seleção aleatória de júri/DAO/avaliadores, Seed Anchor para cassinos off-chain e dados/jogos rápidos on-chain (callback com mediana de ~4,5 s).
**Não indicado para:** callbacks que precisem de mais de 150,000 gas, ou jogos no mesmo bloco abaixo de 2 segundos.

## Início rápido (Foundry)

```bash
git clone --recurse-submodules https://github.com/Trinity-Cosmic-Oracle/trinity-cosmic-oracle
cd trinity-cosmic-oracle
forge test
```

## Contratos de exemplo

- `src/ITrinityOracleV2.sol` — interface ao vivo do Scheduled v2
- `src/ITrinityFastLaneV1.sol` — interface ao vivo do Fast Lane v1 (`ITrinityFastLaneV1` + `ITrinityFastCallback`)
- `src/TrinityConsumer.sol` — contrato base Scheduled v2: solicitação, `drawStatus()`, reembolsos, `_pickDistinct()`
- `src/FastDice.sol` — starter com callback Fast Lane v1 (pacote de 50 por US$ 2,50, `requestFast`, `trinityFulfill`, reembolso em 3 min)
- `src/ScheduledRaffle.sol` — sorteio agendado / allowlist com N vencedores distintos
- `src/RandomJury.sol` — júri de DAO, avaliadores de bolsas
- `src/TournamentSeeding.sol` — ordem aleatória do chaveamento
- `src/NftReveal.sol` — revelação tardia e justa de NFT

Fluxo (Scheduled v2): congele os participantes primeiro, depois pague e solicite. Cerca de 8 minutos depois, quando `drawStatus()` retornar **Ready**, leia o resultado. Se retornar **Failed**, chame `claimDrawRefund(requestId)` para recuperar a taxa e solicite de novo.

## Migrando do Chainlink VRF v2

O Chainlink VRF v2 foi desativado em 30 de novembro de 2026. Veja o [guia de migração](https://trinityoracle.dev/oracle/vrf-migration.txt) (em inglês).

## License

MIT
