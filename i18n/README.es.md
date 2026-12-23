# Trinity Cosmic Oracle — kit de inicio en Solidity

[English](../README.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · **Español** · [Português](README.pt-BR.md)

**Aleatoriedad on-chain verificable con fusión cósmica para contratos inteligentes en Base y Arbitrum One** — vincula telemetría de clima espacial en tiempo real de **7 fuentes satelitales en vivo de la NOAA** (hasheadas cada 60 s en un árbol de Merkle SHA-256 de solo anexado) con pulsos futuros de **drand quicknet**.

Disponible en tres niveles de **$2.50 fijos** (pagados en Circle USDC o ETH cotizado por TWAP — **sin token LINK, sin suscripción**):

* **1 Sorteo Programado ($2.50 fijo)** — modelo pull (sin callback), entrega en 2–3 min + ventana de finalidad de 5 min, reembolso completo a los 17 min, salado cósmico por defecto (`TRINITY_COSMIC_SALT_V1`).
* **1 Seed Anchor ($2.50 fijo)** — anclaje de semilla de servidor demostrablemente justo (provably fair) fuera de cadena para casinos y sorteos, con derivación HMAC-SHA256.
* **50 Sorteos Fast-Lane ($2.50 por paquete / $0.05 individual)** — verificación on-chain EIP-2537 BLS12-381 sobre drand quicknet, mediana medida de entrega de ~4.5 s, callback push (`<= 150,000` gas), reembolso automático a los 3 min.

Cada sorteo queda ligado a una ronda pública futura de [drand quicknet](https://drand.love), así que nadie —ni siquiera el operador del oráculo— puede conocer ni elegir el resultado de antemano. Cualquier persona puede verificar de forma independiente cualquier pedido o el testigo en vivo de clima espacial en [trinityoracle.dev](https://trinityoracle.dev/).

| | |
|---|---|
| Contrato Scheduled v2 y Seed Anchor (igual en ambas cadenas) | `0xf6D7335C95239DD697518e575cb0caFD5560099c` |
| Contrato Fast Lane v1 (igual en ambas cadenas) | `0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3` |
| Cadenas | Base (8453), Arbitrum One (42161) |
| Precio | $2.50 fijos (1 Sorteo Programado, 1 Seed Anchor o 50 Sorteos Fast-Lane a $0.05/sorteo) en Circle USDC o ETH cotizado, más gas |
| Scheduled v2 (tiempo y reembolso) | Entrega en 2–3 min + ventana de impugnación de 5 min; reembolso total a los 17 min vía `claimRefund` |
| Fast Lane v1 (tiempo y reembolso) | Mediana medida de callback de ~4.5 s (`<= 150,000` gas); reembolso automático a los 3 min vía `claimFastRefund` |
| Código verificado | BaseScan, Arbiscan, Sourcify |

**Ideal para:** sorteos programados, listas blancas y revelaciones de NFT, cabezas de serie de torneos, selección aleatoria de jurados/DAO/revisores, Seed Anchor para casinos fuera de cadena y juegos/dados rápidos on-chain (callback con mediana de ~4.5 s).
**No apto para:** callbacks que necesiten más de 150,000 gas, o juegos en el mismo bloque por debajo de 2 segundos.

## Inicio rápido (Foundry)

```bash
git clone --recurse-submodules https://github.com/Trinity-Cosmic-Oracle/trinity-cosmic-oracle
cd trinity-cosmic-oracle
forge test
```

## Contratos de ejemplo

- `src/ITrinityOracleV2.sol` — interfaz en vivo de Scheduled v2
- `src/ITrinityFastLaneV1.sol` — interfaz en vivo de Fast Lane v1 (`ITrinityFastLaneV1` + `ITrinityFastCallback`)
- `src/TrinityConsumer.sol` — contrato base Scheduled v2: solicitud, `drawStatus()`, reembolsos, `_pickDistinct()`
- `src/FastDice.sol` — ejemplo con callback Fast Lane v1 (paquete de 50 por $2.50, `requestFast`, `trinityFulfill`, reembolso a los 3 min)
- `src/ScheduledRaffle.sol` — sorteo programado / lista blanca con N ganadores distintos
- `src/RandomJury.sol` — jurado DAO, revisores de subvenciones
- `src/TournamentSeeding.sol` — orden aleatorio del cuadro del torneo
- `src/NftReveal.sol` — revelación diferida y justa de NFT

Flujo (Scheduled v2): congela primero a los participantes y luego paga y solicita. Unos 8 minutos después, cuando `drawStatus()` devuelve **Ready**, lee el resultado. Si devuelve **Failed**, llama a `claimDrawRefund(requestId)` para recuperar la tarifa y vuelve a solicitar.

## Migrar desde Chainlink VRF v2

Chainlink VRF v2 dejó de funcionar el 30 de noviembre de 2026. Consulta la [guía de migración](https://trinityoracle.dev/oracle/vrf-migration.txt) (en inglés).

## License

MIT
