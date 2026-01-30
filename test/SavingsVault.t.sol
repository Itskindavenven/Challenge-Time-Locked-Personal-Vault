// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/SavingsVault.sol";

contract SavingsVaultTest is Test {
    SavingsVault public vault;
    address public owner;
    address public user;
    uint256 public constant INITIAL_LOCK_DURATION = 1000;

    event Deposit(address indexed sender, uint256 amount);
    event Withdrawal(uint256 amount, uint256 timestamp);
    event LockExtended(uint256 newUnlockTime);

    receive() external payable {}

    function setUp() public {
        owner = address(this);
        user = address(0xBEEF);

        // Deploy with lock time 1000 seconds in the future
        vault = new SavingsVault(block.timestamp + INITIAL_LOCK_DURATION);
    }

    function test_Initialization() public {
        assertEq(vault.owner(), owner);
        assertEq(vault.unlockTime(), block.timestamp + INITIAL_LOCK_DURATION);
    }

    function test_Deposit(uint96 amount) public {
        vm.assume(amount > 0);

        vm.expectEmit(true, false, false, true);
        emit Deposit(address(this), amount);

        vault.deposit{value: amount}();
        assertEq(address(vault).balance, amount);
    }

    function test_Receive() public {
        uint256 amount = 1 ether;
        (bool success, ) = address(vault).call{value: amount}("");
        assertTrue(success);
        assertEq(address(vault).balance, amount);
    }

    function test_Withdraw_Early() public {
        // Fund the vault
        vault.deposit{value: 1 ether}();

        // Expect revert due to time lock
        vm.expectRevert(
            abi.encodeWithSelector(
                SavingsVault.FundsLocked.selector,
                vault.unlockTime()
            )
        );
        vault.withdraw();
    }

    function test_Withdraw_NotOwner() public {
        vault.deposit{value: 1 ether}();

        // Warp to future to pass time check
        vm.warp(block.timestamp + INITIAL_LOCK_DURATION + 1);

        // Prank as non-owner
        vm.prank(user);

        // Expect revert (Oz Ownable)
        // Note: Generic expectRevert catches both string and custom errors if we don't specify strict selector,
        // but to be precise we just check it reverts.
        vm.expectRevert();
        vault.withdraw();
    }

    function test_Withdraw_Success() public {
        uint256 depositAmount = 1 ether;
        vault.deposit{value: depositAmount}();

        // Warp to valid time
        vm.warp(block.timestamp + INITIAL_LOCK_DURATION + 1);

        uint256 preBalance = address(this).balance;

        vm.expectEmit(false, false, false, true);
        emit Withdrawal(depositAmount, block.timestamp);

        vault.withdraw();

        // Verify vault empty and owner received funds
        assertEq(address(vault).balance, 0);
        assertEq(address(this).balance, preBalance + depositAmount);
    }

    function test_ExtendLock() public {
        uint256 newTime = block.timestamp + INITIAL_LOCK_DURATION + 500;

        vm.expectEmit(false, false, false, true);
        emit LockExtended(newTime);

        vault.extendLock(newTime);
        assertEq(vault.unlockTime(), newTime);
    }

    function test_ExtendLock_Invalid_Reduce() public {
        uint256 currentLock = vault.unlockTime();
        // Try to reduce time
        uint256 newTime = currentLock - 1;

        vm.expectRevert(
            abi.encodeWithSelector(SavingsVault.InvalidTime.selector, newTime)
        );
        vault.extendLock(newTime);
    }

    function test_ExtendLock_NotOwner() public {
        uint256 newTime = block.timestamp + INITIAL_LOCK_DURATION + 500;

        vm.prank(user);
        vm.expectRevert();
        vault.extendLock(newTime);
    }
}
