// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0 <0.9.0;

/// @title Random Number Generator interface
/// @notice Copied unchanged from Kleros v2 (kleros/kleros-v2, contracts/src/rng/IRNG.sol, MIT)
///         so this adapter compiles without the Kleros repository.
interface IRNG {
    /// @notice Request a random number.
    function requestRandomness() external;

    /// @notice Receive the random number.
    /// @return randomNumber Random number or 0 if not available
    function receiveRandomness() external returns (uint256 randomNumber);

    error OwnerOnly();
    error ConsumerOnly();
}
