// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title SavingsVault
 * @author User
 * @notice A time-locked vault for saving ETH.
 * @dev Inherits from OpenZeppelin's Ownable for access control.
 */
contract SavingsVault is Ownable {
    // =============================================================
    //                           STATE VARIABLES
    // =============================================================

    /// @notice The timestamp after which funds can be withdrawn.
    uint256 public unlockTime;

    // =============================================================
    //                               EVENTS
    // =============================================================

    event Deposit(address indexed sender, uint256 amount);
    event Withdrawal(uint256 amount, uint256 timestamp);
    event LockExtended(uint256 newUnlockTime);

    // =============================================================
    //                               ERRORS
    // =============================================================

    error FundsLocked(uint256 currentUnlockTime);
    error InvalidTime(uint256 providedTime);
    error NoFundsToWithdraw();
    error TransferFailed();

    // =============================================================
    //                             FUNCTIONS
    // =============================================================

    /**
     * @notice Initialize the vault with an owner and unlock time.
     * @param _unlockTime The timestamp when funds become accessible.
     */
    constructor(uint256 _unlockTime) Ownable(msg.sender) {
        unlockTime = _unlockTime;
    }

    /**
     * @notice Deposit ETH into the vault.
     */
    function deposit() external payable {
        emit Deposit(msg.sender, msg.value);
    }

    /**
     * @notice Extend the lock time.
     * @param newTime The new unlock timestamp. Must be greater than current unlockTime.
     */
    function extendLock(uint256 newTime) external onlyOwner {

        emit LockExtended(newTime);
    }

    /**
     * @notice Withdraw all funds after the lock time has passed.
     */
    function withdraw() external onlyOwner {
        // Check: Time restriction
        if (block.timestamp < unlockTime) {
            revert FundsLocked(unlockTime);
        }

        uint256 balance = address(this).balance;
        // Check: Balance availability
        if (balance == 0) {
            revert NoFundsToWithdraw();
        }
    }

    /**
     * @notice Allow receiving ETH directly.
     */
    receive() external payable {
        emit Deposit(msg.sender, msg.value);
    }
