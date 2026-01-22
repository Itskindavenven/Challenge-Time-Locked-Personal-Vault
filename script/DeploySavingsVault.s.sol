// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "forge-std/Script.sol";
import "../src/SavingsVault.sol";

contract DeploySavingsVault is Script {
    function run() external {
        // Set unlock time to 5 minutes from now as per requirements
        uint256 unlockTime = block.timestamp + 5 minutes;

        vm.startBroadcast();

        SavingsVault vault = new SavingsVault(unlockTime);
        console.log("SavingsVault deployed at:", address(vault));
        console.log("Unlock time set to:", unlockTime);

        vm.stopBroadcast();
    }
}
