// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {ITrinityOracleV2} from "../src/ITrinityOracleV2.sol";
import {ITrinityFastLaneV1} from "../src/ITrinityFastLaneV1.sol";
import {TrinityRNG} from "../src/adapters/kleros/TrinityRNG.sol";

/// Reads the live contracts on a fork. Runs only when BASE_RPC_URL is set, e.g.
///   BASE_RPC_URL=https://mainnet.base.org forge test --match-contract LiveContract -vv
contract LiveContractTest is Test {
    ITrinityOracleV2 constant ORACLE = ITrinityOracleV2(0xf6D7335C95239DD697518e575cb0caFD5560099c);
    ITrinityFastLaneV1 constant FAST_LANE = ITrinityFastLaneV1(0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3);
    /// A real delivered order on Base (paid December 4, 2026).
    bytes32 constant DELIVERED_ORDER = 0xeeef9e19bc489b590e611c2cc24b584acd908921da0b4c41e044459044a604fb;

    function test_liveOrderDecodes() public {
        string memory rpc = vm.envOr("BASE_RPC_URL", string(""));
        if (bytes(rpc).length == 0) { vm.skip(true); return; }
        vm.createSelectFork(rpc);
        assertEq(ORACLE.usdFeeMicros(), 2_500_000, "flat $2.50");
        assertGt(ORACLE.quoteEthFee(), 0);
        (,,, bytes32 result,,,,, uint64 challengeUntil,, ITrinityOracleV2.State state) = ORACLE.requests(DELIVERED_ORDER);
        assertTrue(state == ITrinityOracleV2.State.Delivered || state == ITrinityOracleV2.State.RevenuePaid);
        assertTrue(result != bytes32(0));
        assertLt(challengeUntil, block.timestamp);
    }

    /// Kleros adapter pays a real draw on the fork; the live contract records it as escrowed with fixed terms.
    function test_klerosAdapterPaysLiveContract() public {
        string memory rpc = vm.envOr("BASE_RPC_URL", string(""));
        if (bytes(rpc).length == 0) { vm.skip(true); return; }
        vm.createSelectFork(rpc);
        TrinityRNG rng = new TrinityRNG(address(ORACLE), address(this), address(this));
        vm.deal(address(rng), 0.01 ether);
        rng.requestRandomness();
        (address payer, bytes32 terms,,,,,,,,, ITrinityOracleV2.State state) = ORACLE.requests(rng.lastRequestId());
        assertEq(payer, address(rng));
        assertEq(terms, rng.SOURCE_TERMS_HASH());
        assertTrue(state == ITrinityOracleV2.State.Escrowed);
        assertEq(rng.receiveRandomness(), 0, "not final yet");
    }

    function test_liveFastLaneDecodes() public {
        string memory rpc = vm.envOr("BASE_RPC_URL", string(""));
        if (bytes(rpc).length == 0) { vm.skip(true); return; }
        vm.createSelectFork(rpc);
        assertEq(FAST_LANE.PACK_DRAWS(), 50, "50 draws per pack");
        assertEq(FAST_LANE.PACK_USD_MICROS(), 2_500_000, "$2.50 per 50-draw pack");
        assertEq(FAST_LANE.DRAW_USD_MICROS(), 50_000, "$0.05 per single draw");
        assertEq(FAST_LANE.MAX_CALLBACK_GAS_LIMIT(), 150_000, "150k callback gas cap");
        assertEq(FAST_LANE.REFUND_DELAY(), 180, "3-minute refund delay");
        assertTrue(FAST_LANE.acceptingRequests(), "accepting requests");
        assertGt(FAST_LANE.quoteEthPack(1), 0);
        assertGt(FAST_LANE.quoteEthSingleDraw(), 0);
    }
}
