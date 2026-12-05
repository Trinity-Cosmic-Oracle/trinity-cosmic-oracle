# Trinity Cosmic Oracle — kit de inicio en Solidity

[English](../README.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · **Español** · [Português](README.pt-BR.md)

Aleatoriedad verificable en cadena para contratos inteligentes en **Base** y **Arbitrum One**.
Precio fijo de **2,50 USD por sorteo**, en USDC o ETH. Sin token LINK, sin suscripción, sin callback.

Cada sorteo queda ligado a una ronda pública futura de drand quicknet, así que nadie —ni siquiera el operador del oráculo— puede conocer ni elegir el resultado de antemano. Cualquier pedido se puede verificar en [trinityoracle.dev](https://trinityoracle.dev).

| | |
|---|---|
| Contrato del servicio (igual en ambas cadenas) | `0xf6D7335C95239DD697518e575cb0caFD5560099c` |
| Cadenas | Base (8453), Arbitrum One (42161) |
| Precio | 2,50 USD fijo, en Circle USDC o ETH cotizado, más gas de red |
| Llega el resultado | normalmente 2–3 minutos después del pago |
| Final tras | una ventana de impugnación de 5 minutos |
| Reembolso | los 2,50 USD completos si no hay entrega en 17 minutos |

**Ideal para:** sorteos programados, listas blancas y revelaciones de NFT, cabezas de serie de torneos, selección aleatoria de jurados, DAO o revisores.
**No apto para:** dados instantáneos o juegos en el mismo bloque que necesitan resultado en segundos.

## Inicio rápido (Foundry)

```bash
git clone --recurse-submodules https://github.com/Trinity-Cosmic-Oracle/trinity-cosmic-oracle
cd trinity-cosmic-oracle
forge test
```

## Contratos de ejemplo

- `src/ScheduledRaffle.sol` — sorteo programado / lista blanca con N ganadores distintos
- `src/RandomJury.sol` — jurado DAO, revisores de subvenciones
- `src/TournamentSeeding.sol` — orden aleatorio del cuadro del torneo
- `src/NftReveal.sol` — revelación diferida y justa de NFT
- `src/TrinityConsumer.sol` — contrato base: solicitud, `drawStatus()`, reembolsos

Flujo: congela primero a los participantes y luego paga y solicita. Unos 8 minutos después, cuando `drawStatus()` devuelve **Ready**, lee el resultado. Si devuelve **Failed**, llama a `claimDrawRefund(requestId)` para recuperar la tarifa y vuelve a solicitar.

## Migrar desde Chainlink VRF v2

Chainlink VRF v2 dejó de funcionar el 30 de noviembre de 2026. Trinity no es compatible a nivel de ABI con VRF: no hay callback; se solicita y luego se lee. Consulta la [guía de migración](https://trinityoracle.dev/oracle/vrf-migration.txt) (en inglés).

## License

MIT
