// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {FastDice} from "../src/FastDice.sol";
import {ITrinityFastLaneV1} from "../src/ITrinityFastLaneV1.sol";
import {MockTrinityFastLane} from "./mocks/MockTrinityFastLane.sol";

contract FastLaneTest is Test {
    MockTrinityFastLane fl;
    FastDice dice;
    address player = address(0xBEEF);

    function setUp() public {
        vm.warp(1_765_800_000); // Dec 2026
        fl = new MockTrinityFastLane(address(0));
        dice = new FastDice(address(fl));
        vm.deal(address(this), 1 ether);
        vm.deal(player, 1 ether);
    }

    function test_packPurchaseAndFastCallback() public {
        uint256 packFee = fl.quoteEthPack(1);
        uint256 overpay = (packFee * 102) / 100;
        dice.fundPacksWithEth{value: overpay}(1);
        assertEq(fl.drawCredits(address(dice)), 50);
        assertEq(fl.ethRefundCredit(address(dice)), overpay - packFee);

        vm.prank(player);
        uint256 reqId = dice.rollDice();
        assertEq(fl.drawCredits(address(dice)), 49);
        assertEq(dice.playerOf(reqId), player);

        (, uint64 targetRound,,,,,,,) = fl.requests(reqId);
        uint256[] memory ids = new uint256[](1);
        ids[0] = reqId;
        fl.fulfillRound(targetRound, hex"deadbeef", ids);

        assertTrue(dice.settled(reqId));
        uint8 roll = dice.rollOf(reqId);
        assertTrue(roll >= 1 && roll <= 6, "roll in 1..6");

        // Owner can withdraw ETH overpayment credit
        uint256 beforeBal = address(this).balance;
        dice.withdrawEthCredit(overpay - packFee);
        assertEq(address(this).balance, beforeBal + (overpay - packFee));
    }

    function test_singleDrawWithEth() public {
        uint256 singleFee = fl.quoteEthSingleDraw();
        vm.prank(player);
        uint256 reqId = dice.rollDiceWithEth{value: singleFee}();
        (, uint64 targetRound,,,,,,,) = fl.requests(reqId);
        uint256[] memory ids = new uint256[](1);
        ids[0] = reqId;
        fl.fulfillRound(targetRound, hex"cafebabe", ids);
        assertTrue(dice.rollOf(reqId) >= 1 && dice.rollOf(reqId) <= 6);
    }

    function test_threeMinuteRefundRestoresCredit() public {
        dice.fundPacksWithEth{value: fl.quoteEthPack(1)}(1);
        vm.prank(player);
        uint256 reqId = dice.rollDice();
        assertEq(fl.drawCredits(address(dice)), 49);

        vm.expectRevert("refund locked");
        dice.refundStuckRoll(reqId);

        vm.warp(block.timestamp + 180);
        dice.refundStuckRoll(reqId);
        assertEq(fl.drawCredits(address(dice)), 50);

        (,,,,, ITrinityFastLaneV1.Status status,,,) = fl.requests(reqId);
        assertTrue(status == ITrinityFastLaneV1.Status.Refunded);
    }

    receive() external payable {}
}
