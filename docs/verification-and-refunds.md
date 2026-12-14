# Verification, Refunds, and Trust Boundaries

Every Trinity Cosmic Oracle draw can be verified independently without trusting the oracle operator or website.

## Contract State Machine (`ITrinityOracleV2`)

Calling `requests(bytes32 requestId)` returns:

```solidity
function requests(bytes32 requestId) external view returns (
    address payer,
    bytes32 requestHash,
    bytes32 paymentId,
    bytes32 resultHash,
    uint128 amount,
    uint64 observedAt,
    uint64 paidAt,
    uint64 deliveryDeadline,
    uint64 challengeUntil,
    Asset asset,   // 0 = Eth, 1 = Usdc
    State state    // 0..5
);
```

| `State` | Meaning | Action |
|---|---|---|
| `0` (`Unknown`) | Request ID does not exist | Check `requestId` from `Requested` event |
| `1` (`Escrowed`) | Paid and awaiting delivery | Wait; if `block.timestamp > deliveryDeadline`, call `claimRefund(requestId)` |
| `2` (`Delivered`) | Result posted on-chain | Wait until `block.timestamp > challengeUntil` before using `resultHash` |
| `3` (`Refunded`) | Rejected during challenge window or refunded | Call `claimRefund(requestId)` to recover the fee |
| `4` (`RevenuePaid`) | Challenge window cleared and settled | Final — safe to use `resultHash` |
| `5` (`RefundWithdrawn`) | Refund already claimed by payer | Terminal |

### Finality Rule

A result is final **only when**:

```solidity
bool isFinal = (
    (state == ITrinityOracleV2.State.Delivered || state == ITrinityOracleV2.State.RevenuePaid)
    && block.timestamp > challengeUntil
);
```

Do not consume `resultHash` while `block.timestamp <= challengeUntil` (5-minute challenge window after delivery).

## Independent CLI & Browser Verification

### Command-Line Verifier

Verify any delivered order directly against public chain RPCs and League of Entropy `drand quicknet` relays:

```bash
npx @trinity-cosmic-oracle/sdk verify base <paymentTxHash>
npx @trinity-cosmic-oracle/sdk verify arbitrum <paymentTxHash>
```

Exit code `0` confirms that the delivered `resultHash` matches the exact `drand quicknet` BLS signature for the order's locked future round.

### Browser Verifier

Paste any Base or Arbitrum One payment transaction hash at `https://trinityoracle.dev` to run the same public RPC + `drand quicknet` check in the browser.

## Refunds and Credit Withdrawals

- **Missed deadline:** If no result is delivered by `deliveryDeadline` (recommended: `paidAt + 1020` seconds = 17 minutes, maximum 3 hours), anyone can call `claimRefund(requestId)` to return the full `$2.50` fee to `payer`.
- **Overpayment credit:** When paying in native ETH with a ~2% buffer above `quoteEthFee()`, excess ETH is credited to `payer` on-chain rather than reverting. Withdraw credit anytime via:

```solidity
oracle.withdrawCredit(0, amount); // 0 = ETH, 1 = USDC
```

If a smart contract is the `payer` (as in `TrinityConsumer`), the contract must expose `claimRefund` and a withdrawal function (`withdrawFunds`) so refunds and overpayment credit are never locked inside the consumer contract.

## Trust & Cryptographic Boundaries

- **Randomness source:** Live orders use classical threshold BLS signatures from public `drand quicknet` (League of Entropy). Do not describe live orders as post-quantum or sub-second.
- **Timing:** Delivery typically completes in 2–3 minutes after payment, followed by a 5-minute challenge window (~8 minutes total to finality). Not suitable for instant or same-block games.
- **Verified contract source:** `0xf6D7335C95239DD697518e575cb0caFD5560099c` is verified on BaseScan, Arbiscan, and Sourcify.
