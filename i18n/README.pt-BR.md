# Trinity Cosmic Oracle — kit inicial em Solidity

[English](../README.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · **Português**

Aleatoriedade verificável on-chain para contratos inteligentes na **Base** e na **Arbitrum One**.
Preço fixo de **US$ 2,50 por sorteio**, em USDC ou ETH. Sem token LINK, sem assinatura, sem callback.

Cada sorteio fica vinculado a uma rodada pública futura do drand quicknet, então ninguém — nem o operador do oráculo — pode saber ou escolher o resultado com antecedência. Qualquer pedido pode ser verificado em [trinityoracle.dev](https://trinityoracle.dev).

| | |
|---|---|
| Contrato do serviço (igual nas duas redes) | `0xf6D7335C95239DD697518e575cb0caFD5560099c` |
| Redes | Base (8453), Arbitrum One (42161) |
| Preço | US$ 2,50 fixo, em Circle USDC ou ETH cotado, mais gas da rede |
| Resultado chega | normalmente 2–3 minutos após o pagamento |
| Final após | uma janela de contestação de 5 minutos |
| Reembolso | os US$ 2,50 integrais se nada for entregue em 17 minutos |

**Ideal para:** sorteios agendados, allowlists e revelações de NFT, chaveamento de torneios, seleção aleatória de júri, DAO ou avaliadores.
**Não indicado para:** dados instantâneos ou jogos no mesmo bloco que precisam de resultado em segundos.

## Início rápido (Foundry)

```bash
git clone --recurse-submodules https://github.com/Trinity-Cosmic-Oracle/trinity-cosmic-oracle
cd trinity-cosmic-oracle
forge test
```

## Contratos de exemplo

- `src/ScheduledRaffle.sol` — sorteio agendado / allowlist com N vencedores distintos
- `src/RandomJury.sol` — júri de DAO, avaliadores de bolsas
- `src/TournamentSeeding.sol` — ordem aleatória do chaveamento
- `src/NftReveal.sol` — revelação tardia e justa de NFT
- `src/TrinityConsumer.sol` — contrato base: solicitação, `drawStatus()`, reembolsos

Fluxo: congele os participantes primeiro, depois pague e solicite. Cerca de 8 minutos depois, quando `drawStatus()` retornar **Ready**, leia o resultado. Se retornar **Failed**, chame `claimDrawRefund(requestId)` para recuperar a taxa e solicite de novo.

## Migrando do Chainlink VRF v2

O Chainlink VRF v2 foi desativado em 30 de novembro de 2026. A Trinity não é compatível em ABI com o VRF: não há callback; você solicita e depois lê. Veja o [guia de migração](https://trinityoracle.dev/oracle/vrf-migration.txt) (em inglês).

## License

MIT
