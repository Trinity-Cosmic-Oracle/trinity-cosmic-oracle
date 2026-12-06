// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {MockTrinityOracle} from "./mocks/MockTrinityOracle.sol";
import {TrinityRNG} from "../src/adapters/kleros/TrinityRNG.sol";
import {IRNG} from "../src/adapters/kleros/IRNG.sol";

/// Plays the Kleros SortitionModule: request in the generating phase, then poll until non-zero.
contract SortitionModuleStandIn {
    IRNG public rng;
    uint256 public randomNumber;

    function setRng(IRNG rng_) external { rng = rng_; }
    function startGenerating() external { rng.requestRandomness(); }
    function tryStartDrawing() external returns (bool) {
        randomNumber = rng.receiveRandomness();
        return randomNumber != 0;
    }
}

contract TrinityRNGTest is Test {
    MockTrinityOracle oracle;
    TrinityRNG rng;
    SortitionModuleStandIn sortition;
    address governor = address(0xC0FFEE);
    bytes32 constant RESULT = keccak256("drand quicknet round");

    function setUp() public {
        vm.warp(1_800_000_000);
        oracle = new MockTrinityOracle();
        sortition = new SortitionModuleStandIn();
        rng = new TrinityRNG(address(oracle), governor, address(sortition));
        sortition.setRng(rng);
        vm.deal(address(rng), 1 ether);
    }

    function _finalize(bytes32 id) internal {
        vm.warp(block.timestamp + 3 minutes);
        oracle.deliver(id, RESULT);
        vm.warp(block.timestamp + oracle.challengeWindow() + 1);
    }

    function test_fullFlow_zeroUntilFinal_thenStableNumber() public {
        sortition.startGenerating();
        bytes32 id = rng.lastRequestId();
        assertTrue(id != bytes32(0));
        assertFalse(sortition.tryStartDrawing());

        vm.warp(block.timestamp + 3 minutes);
        oracle.deliver(id, RESULT);
        assertFalse(sortition.tryStartDrawing(), "not final during challenge window");

        vm.warp(block.timestamp + oracle.challengeWindow() + 1);
        assertTrue(sortition.tryStartDrawing());
        assertEq(sortition.randomNumber(), uint256(RESULT));
        assertTrue(sortition.tryStartDrawing());
        assertEq(sortition.randomNumber(), uint256(RESULT), "same number on repeat calls");
    }

    function test_paysFeePlusMargin_marginBecomesCredit() public {
        uint256 fee = oracle.quoteEthFee();
        uint256 before = address(rng).balance;
        sortition.startGenerating();
        assertEq(before - address(rng).balance, fee + (fee * 200) / 10_000);
        assertEq(oracle.ethCredit(address(rng)), (fee * 200) / 10_000);
    }

    function test_overdue_refundsAndRetriesAutomatically() public {
        sortition.startGenerating();
        bytes32 first = rng.lastRequestId();
        vm.warp(block.timestamp + 18 minutes);
        uint256 before = address(rng).balance;
        assertFalse(sortition.tryStartDrawing());
        bytes32 second = rng.lastRequestId();
        assertTrue(second != first, "new draw paid");
        // Refund of the first fee came back; second draw paid fee + margin.
        uint256 fee = oracle.quoteEthFee();
        assertEq(address(rng).balance, before + fee - (fee + (fee * 200) / 10_000));
        _finalize(second);
        assertTrue(sortition.tryStartDrawing());
    }

    function test_rejectedResult_refundsAndRetries() public {
        sortition.startGenerating();
        bytes32 first = rng.lastRequestId();
        vm.warp(block.timestamp + 3 minutes);
        oracle.deliver(first, RESULT);
        oracle.reject(first);
        assertFalse(sortition.tryStartDrawing());
        bytes32 second = rng.lastRequestId();
        assertTrue(second != first);
        _finalize(second);
        assertTrue(sortition.tryStartDrawing());
        assertEq(sortition.randomNumber(), uint256(RESULT));
    }

    function test_noRequest_returnsZero() public {
        assertFalse(sortition.tryStartDrawing());
    }

    function test_onlyConsumer() public {
        vm.expectRevert(IRNG.ConsumerOnly.selector);
        rng.requestRandomness();
        vm.expectRevert(IRNG.ConsumerOnly.selector);
        rng.receiveRandomness();
    }

    function test_onlyOwnerSettings() public {
        vm.expectRevert(IRNG.OwnerOnly.selector);
        rng.changeConsumer(address(this));
        vm.expectRevert(IRNG.OwnerOnly.selector);
        rng.changeMarginBps(100);
        vm.startPrank(governor);
        rng.changeConsumer(address(this));
        rng.changeMarginBps(500);
        vm.expectRevert(bytes("margin too high"));
        rng.changeMarginBps(2001);
        rng.changeOwner(address(1));
        vm.stopPrank();
        assertEq(rng.consumer(), address(this));
        assertEq(rng.owner(), address(1));
    }

    function test_unfunded_reverts() public {
        TrinityRNG empty = new TrinityRNG(address(oracle), governor, address(this));
        vm.expectRevert(bytes("fund TrinityRNG with ETH"));
        empty.requestRandomness();
    }

    function test_ownerWithdrawsBalanceAndCredit() public {
        sortition.startGenerating();
        uint256 credit = oracle.ethCredit(address(rng));
        uint256 expected = address(rng).balance + credit;
        vm.prank(governor);
        rng.withdrawFunds(credit);
        assertEq(governor.balance, expected);
        assertEq(address(rng).balance, 0);
        vm.expectRevert(bytes("owner only"));
        rng.withdrawFunds(0);
    }
}
