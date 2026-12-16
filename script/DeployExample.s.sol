// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {ScheduledRaffle} from "../src/ScheduledRaffle.sol";
import {RandomJury} from "../src/RandomJury.sol";
import {TournamentSeeding} from "../src/TournamentSeeding.sol";
import {NftReveal} from "../src/NftReveal.sol";
import {FastDice} from "../src/FastDice.sol";

/// Deploy one example against the live oracle (Base or Arbitrum One).
///   EXAMPLE=raffle forge script script/DeployExample.s.sol --rpc-url base --account me --broadcast
/// EXAMPLE: raffle | jury | seeding | reveal | fast-dice
/// Optional: CLOSES_IN (seconds, raffle, default 3600), WINNERS (raffle, default 1), SUPPLY (reveal, default 10000)
contract DeployExample is Script {
    address constant TRINITY_ORACLE = 0xf6D7335C95239DD697518e575cb0caFD5560099c;
    address constant TRINITY_FAST_LANE = 0x71F0Ab18dc561a1c468fAaF4E27F712E7305A9D3;

    function run() external returns (address deployed) {
        require(block.chainid == 8453 || block.chainid == 42161, "Trinity is live on Base (8453) and Arbitrum One (42161)");
        string memory example = vm.envOr("EXAMPLE", string("raffle"));
        bytes32 k = keccak256(bytes(example));
        vm.startBroadcast();
        if (k == keccak256("raffle")) {
            deployed = address(new ScheduledRaffle(TRINITY_ORACLE,
                uint64(block.timestamp + vm.envOr("CLOSES_IN", uint256(3600))), vm.envOr("WINNERS", uint256(1))));
        } else if (k == keccak256("jury")) {
            deployed = address(new RandomJury(TRINITY_ORACLE));
        } else if (k == keccak256("seeding")) {
            deployed = address(new TournamentSeeding(TRINITY_ORACLE));
        } else if (k == keccak256("reveal")) {
            deployed = address(new NftReveal(TRINITY_ORACLE, vm.envOr("SUPPLY", uint256(10000))));
        } else if (k == keccak256("fast-dice")) {
            deployed = address(new FastDice(TRINITY_FAST_LANE));
        } else {
            revert("EXAMPLE must be raffle, jury, seeding, reveal or fast-dice");
        }
        vm.stopBroadcast();
        console.log("Deployed", example, "at", deployed);
    }
}
