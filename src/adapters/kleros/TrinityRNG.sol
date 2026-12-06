// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {IRNG} from "./IRNG.sol";
import {TrinityConsumer} from "../../TrinityConsumer.sol";

/// @title TrinityRNG
/// @notice Kleros v2 IRNG adapter for Trinity Cosmic Oracle (Base 8453, Arbitrum One 42161).
///         Drop-in alternative to ChainlinkRNG for the SortitionModule, and usable as the primary
///         source inside Kleros' RNGWithFallback.
/// @dev    IRNG is already a pull model, like Trinity:
///           - requestRandomness() pays one $2.50 draw in ETH from this contract's balance.
///           - receiveRandomness() returns 0 until the result is final (after the 5-minute
///             challenge window), then the same number on every call.
///           - If a draw fails (overdue or rejected), receiveRandomness() reclaims the fee and
///             pays a fresh draw automatically, still returning 0 for that call.
///         Fund it by sending ETH to this contract. Each draw costs quoteDrawFee() plus a small
///         margin (default 2%); the unused margin becomes credit the owner can withdraw.
contract TrinityRNG is IRNG, TrinityConsumer {
    address public owner;
    address public consumer;
    /// Margin added to the live ETH quote, in basis points (200 = 2%). Max 20%.
    uint256 public marginBps = 200;
    /// The draw whose result receiveRandomness() reports.
    bytes32 public lastRequestId;

    event RequestSent(bytes32 indexed requestId);
    event RequestRetried(bytes32 indexed failedRequestId, bytes32 indexed newRequestId);

    modifier onlyByOwner() {
        if (msg.sender != owner) revert OwnerOnly();
        _;
    }

    modifier onlyByConsumer() {
        if (msg.sender != consumer) revert ConsumerOnly();
        _;
    }

    /// @param oracle_   Trinity Cosmic Oracle (0xf6D7335C95239DD697518e575cb0caFD5560099c on Base and Arbitrum One).
    /// @param owner_    Governor allowed to change settings and withdraw funds.
    /// @param consumer_ The SortitionModule (or RNGWithFallback) allowed to request and receive.
    constructor(address oracle_, address owner_, address consumer_) TrinityConsumer(oracle_) {
        owner = owner_;
        consumer = consumer_;
    }

    function changeOwner(address owner_) external onlyByOwner {
        owner = owner_;
    }

    function changeConsumer(address consumer_) external onlyByOwner {
        consumer = consumer_;
    }

    function changeMarginBps(uint256 marginBps_) external onlyByOwner {
        require(marginBps_ <= 2000, "margin too high");
        marginBps = marginBps_;
    }

    /// @inheritdoc IRNG
    function requestRandomness() external override onlyByConsumer {
        bytes32 id = _payDraw();
        lastRequestId = id;
        emit RequestSent(id);
    }

    /// @inheritdoc IRNG
    function receiveRandomness() external override onlyByConsumer returns (uint256 randomNumber) {
        bytes32 id = lastRequestId;
        if (id == bytes32(0)) return 0;
        (DrawStatus status, bytes32 result) = drawStatus(id);
        if (status == DrawStatus.Ready) {
            // 0 means "not available" in IRNG; a 32-byte result of exactly 0 is mapped to 1.
            return result == bytes32(0) ? 1 : uint256(result);
        }
        if (status == DrawStatus.Failed) {
            // Reclaim the fee (no-op if already reclaimed), then pay a fresh draw.
            try oracle.claimRefund(id) {} catch {}
            bytes32 next = _payDraw();
            lastRequestId = next;
            emit RequestRetried(id, next);
        }
        return 0;
    }

    /// @notice ETH needed for the next draw at the current quote, including the margin.
    function drawCostWithMargin() public view returns (uint256) {
        uint256 fee = quoteDrawFee();
        return fee + (fee * marginBps) / 10_000;
    }

    function _payDraw() private returns (bytes32) {
        uint256 value = drawCostWithMargin();
        require(address(this).balance >= value, "fund TrinityRNG with ETH");
        return _requestRandomness(value);
    }

    function _fundsOwner() internal view override returns (address) {
        return owner;
    }
}
