// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {ITrinityOracleV2} from "../src/ITrinityOracleV2.sol";
import {TrinityRNG} from "../src/adapters/kleros/TrinityRNG.sol";

/// Reads the live contract on a fork. Runs only when BASE_RPC_URL is set, e.g.
///   BASE_RPC_URL=https://base-rpc.publicnode.com forge test --match-contract LiveContract -vv
contract LiveContractTest is Test {
    ITrinityOracleV2 constant ORACLE = ITrinityOracleV2(0xf6D7335C95239DD697518e575cb0caFD5560099c);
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
}
