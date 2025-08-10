// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ERC20Burnable} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import {ERC20Permit} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import "@openzeppelin/contracts/access/Ownable2Step.sol";
/**
 * @title FbToken
 * @dev A simple ERC20 token contract with minting and burning capabilities.
 * @author Mario Gomez 2025/08/08
 * @notice This contract implements a basic ERC20 token with additional functionality for minting, burning tokens and fee system.
 */

contract FbToken is ERC20, ERC20Burnable, ERC20Permit, Ownable2Step{
    uint256 public MaxTransfer = 401; // Max transfer amount per transaction
    uint256 public FixedFee = 2; // For transfers lower to 100
    uint256 public TrasferFee = 10; // Fee amount
    address public AdressFee ; // Who receive the fee
    mapping(address => bool) public AllowedCharity;
    mapping(address => address) public userCharity;

    /**
     * @dev Event emitted when the maximum transfer amount is set.
     * @param maxTransfer The new maximum transfer amount.
     */
    event SetMaxtransfer(uint256 maxTransfer);

    /**
     * @dev Event emitted when the transfer fee is set.
     * @param fee The new transfer fee.
     */
    event SetFee(uint256 fee);

    /**
     * @dev Event emitted when the fixed fee is set.
     * @param fixedFee The new fixed fee.
     */
    event SetFixedFee(uint256 fixedFee);

    /**
     * @dev Event emitted when the status of a charity address is set.
     * @param charityAddress The address of the charity.
     * @param status The new status of the charity address.
     */
    event CharityStatusSet(address charityAddress, bool status);

    /**
     * @dev Event emitted when a user sets their charity address.
     * @param user The address of the user.
     * @param charityAddress The address of the charity.
     */
    event UserCharitySet(address user, address charityAddress);

    /**
     * @dev Event emitted when the fee address is set.
     * @param feeAddress The new fee address.
     */
    event AddressFeeSet(address feeAddress);

    /**
     * @dev Event emitted when a transfer with fee is executed.
     * @param from The address sending the tokens.
     * @param to The address receiving the tokens.
     * @param value The amount of tokens transferred.
     * @param fee The fee amount.
     * @param costFee The cost fee amount.
     * @param chartFee The charity fee amount.
     */
    event TransferWithFee(
        address indexed from,
        address indexed to,
        uint256 value,
        uint256 fee,
        uint256 costFee,
        uint256 chartFee
    );

    /**
     * @dev Event emitted when a transfer without fee is executed.
     * @param from The address sending the tokens.
     * @param to The address receiving the tokens.
     * @param value The amount of tokens transferred.
     */
    event TransferWithoutFee(
        address indexed from,
        address indexed to,
        uint256 value
    );
    /**
     * @dev Constructor that initializes the token with a name, symbol, and sets the fee address.
     * @param addressFee The address that will receive the fees.
     * Mint value 
     */
      /**
     * @dev Constructor that initializes the token with a name, symbol, and sets the fee address.
     * @param addressFee The address that will receive the fees.
     */
    constructor(address addressFee)
        ERC20("FreeBlingToken", "FBT")
        ERC20Permit("FreeBlingToken")
        Ownable(msg.sender)
    {
        require(addressFee != address(0), "Invalid address: zero address");
        AdressFee = addressFee;
        _mint(msg.sender, 1e15);
    }

    /**
     * @dev Function to set the maximum transfer amount.
     * @notice Only the owner can set the maximum transfer amount.
     * @param maxTransfer The new maximum transfer amount.
     */
    function setMaxtransfer(uint256 maxTransfer) public onlyOwner {
        require(MaxTransfer != maxTransfer, "Max transfer is same value");
        MaxTransfer = maxTransfer;

        emit SetMaxtransfer(maxTransfer);
    }

    /**
     * @dev Function to set the transfer fee percentage.
     * @notice Only the owner can set the transfer fee.
     * @param fee The new transfer fee percentage.
     */
    function setFee(uint256 fee) public onlyOwner {
        require(TrasferFee != fee, "TransferFee is same value");
        require(fee < 100, "Fee can't be >= 100");
        TrasferFee = fee;

        emit SetFee(fee);
    }

    /**
     * @dev Function to set the fixed fee, for transfers lower than 100.
     * @notice Only the owner can set the fixed fee.
     * @param fixedFee The new fixed fee.
     */
    function setFixedFee(uint256 fixedFee) public onlyOwner {
        require(FixedFee != fixedFee, "FixedFee is same value");
        FixedFee = fixedFee;

        emit SetFixedFee(fixedFee);
    }

    /**
     * @dev Function to enable or disable a charity address.
     * @notice Only the owner can enable or disable a charity address.
     * @param addressCharity The address of the charity.
     * @param status The new status of the charity address.
     */
    function setStatusCharity(address addressCharity, bool status) public onlyOwner {
        require(addressCharity != address(0), "Invalid address: zero address");
        require(AllowedCharity[addressCharity] != status, "AllowedCharity is same value");

        AllowedCharity[addressCharity] = status;
        emit CharityStatusSet(addressCharity, status);
    }

    /**
     * @dev Function to set the user's charity address.
     * @param addressCharity The address of the charity.
     */
    function setUserCharity(address addressCharity) public {
        require(addressCharity != address(0), "Invalid address: zero address");
        require(
            AllowedCharity[addressCharity],
            "Address charity is not enabled"
        );
        require(userCharity[msg.sender] != addressCharity, "addressCharity is same value");
        userCharity[msg.sender] = addressCharity;
        emit UserCharitySet(msg.sender, addressCharity);
    }

    /**
     * @dev Function to set the address that will receive the fees.
     * @notice Only the owner can set the fee address.
     * @param addressFee The new fee address.
     */
    function setAddressFee(address addressFee) public onlyOwner {
        require(addressFee != address(0), "Invalid address: zero address");
        AdressFee = addressFee;
        emit AddressFeeSet(addressFee);
    }

    /**
     * @dev Function to transfer tokens.
     * @notice If the sender is the owner, no fee is applied.
     * @param to The address to receive the tokens.
     * @param value The amount of tokens to transfer.
     * @return A boolean indicating whether the transfer was successful.
     */
    function transfer(address to, uint256 value) public override returns (bool) {
        require(to != address(0), "Invalid address: zero address");
        if (msg.sender == owner()) {
            // Owner not pay fee
            super.transfer(to, value);
            emit TransferWithoutFee(msg.sender, to, value);
        } else if (TrasferFee != 0) {
            require(value < MaxTransfer, "Max transfer Exceeded");
            require(
                AllowedCharity[userCharity[msg.sender]],
                "Charity not available"
            );
            require(value > FixedFee, "Value must be greater than fee");
            // Transfer with fees
            uint256 chartFee = value > 99 ? ((TrasferFee * value) / 200) : FixedFee;
            uint256 finalAmount = value - (chartFee + chartFee);
            // cost fee round up, chart fee round down
            uint256 costFee = value - (chartFee + finalAmount);

            super.transfer(AdressFee, costFee);
            super.transfer(userCharity[msg.sender], chartFee);
            super.transfer(to, finalAmount);

            emit TransferWithFee(
                msg.sender,
                to,
                value,
                finalAmount,
                costFee,
                chartFee
            );
        } else {
            // Fee is not active
            super.transfer(to, value);
            emit TransferWithoutFee(msg.sender, to, value);
        }

        return true;
    }

    /**
     * @dev Function to transfer tokens on behalf of another address.
     * @notice If the sender is the owner, no fee is applied.
     * @param from The address to send tokens from.
     * @param to The address to receive the tokens.
     * @param value The amount of tokens to transfer.
     * @return A boolean indicating whether the transfer was successful.
     */
    function transferFrom(
        address from,
        address to,
        uint256 value
    ) public override returns (bool) {
        require(to != address(0), "Invalid address: zero address");
        if (msg.sender == owner()) {
            // Owner not pay fee
            super.transferFrom(from, to, value);

            emit TransferWithoutFee(from, to, value);
        } else if (TrasferFee != 0) {
            require(value < MaxTransfer, "Max transfer Exceeded");
            require(
                AllowedCharity[userCharity[msg.sender]],
                "Charity not available"
            );
            require(value > FixedFee, "Value must be greater than fee");
            uint256 chartFee = value > 99 ? ((TrasferFee * value) / 200) : FixedFee;
            uint256 finalAmount = value - (chartFee + chartFee);
            // cost fee round up, chart fee round down
            uint256 costFee = value - (chartFee + finalAmount);

            super.transferFrom(from, AdressFee, costFee);
            super.transferFrom(from, userCharity[msg.sender], chartFee);
            super.transferFrom(from, to, finalAmount);
            emit TransferWithFee(
                from,
                to,
                value,
                finalAmount,
                costFee,
                chartFee
            );
        } else {
            // Fee is not active
            super.transferFrom(from, to, value);
            emit TransferWithoutFee(from, to, value);
        }

        return true;
    }
}