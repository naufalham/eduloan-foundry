// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Test, console} from "forge-std/Test.sol";
import {EduLoan} from "../src/EduLoan.sol";

contract EduLoanTest is Test {
    EduLoan public eduLoan;

    // Test accounts
    address public admin;
    address public alice;  // Student 1
    address public bob;    // Student 2

    // Test constants
    uint256 public constant LOAN_AMOUNT = 1 ether;
    string public constant LOAN_PURPOSE = "SPP Semester 5";

    function setUp() public {
        // Setup accounts
        admin = address(this);  // Test contract is admin
        alice = makeAddr("alice");
        bob = makeAddr("bob");

        // Deploy EduLoan
        eduLoan = new EduLoan();

        // Give ETH to test accounts
        vm.deal(alice, 100 ether);
        vm.deal(bob, 100 ether);
        vm.deal(admin, 100 ether);
    }

    // Helper: Receive ETH
    receive() external payable {}

    function test_ConstructorSetsAdmin() public view {
        assertEq(eduLoan.admin(), admin);
    }

    function test_DepositFunds() public {
        uint256 depositAmount = 10 ether;

        // Admin deposits
        eduLoan.depositFunds{value: depositAmount}();

        // Check balance
        assertEq(eduLoan.getContractBalance(), depositAmount);
    }

    function test_DepositFundsEmitsEvent() public {
        uint256 depositAmount = 10 ether;

        // Expect event
        vm.expectEmit(true, false, false, true);
        emit EduLoan.FundsDeposited(admin, depositAmount);

        eduLoan.depositFunds{value: depositAmount}();
    }

    function test_RevertWhen_DepositZero() public {
        vm.expectRevert("Deposit harus lebih dari 0!");
        eduLoan.depositFunds{value: 0}();
    }

    function test_RevertWhen_NonAdminDeposits() public {
        vm.prank(alice);
        vm.expectRevert("Hanya admin!");
        eduLoan.depositFunds{value: 1 ether}();
    }

    function test_WithdrawFunds() public {
        // Setup: deposit first
        eduLoan.depositFunds{value: 10 ether}();

        uint256 balanceBefore = address(admin).balance;

        // Withdraw
        eduLoan.withdrawFunds(5 ether);

        // Check
        assertEq(eduLoan.getContractBalance(), 5 ether);
        assertEq(address(admin).balance, balanceBefore + 5 ether);
    }

    function test_RevertWhen_WithdrawInsufficientBalance() public {
        eduLoan.depositFunds{value: 1 ether}();

        vm.expectRevert("Saldo tidak cukup!");
        eduLoan.withdrawFunds(10 ether);
    }

    function test_ApplyLoan() public {
        // Alice applies for loan
        vm.prank(alice);
        eduLoan.applyLoan(LOAN_AMOUNT, LOAN_PURPOSE);

        // Check loan created
        assertEq(eduLoan.getTotalLoans(), 1);

        // Check loan details
        EduLoan.Loan memory loan = eduLoan.getLoanDetails(1);
        assertEq(loan.borrower, alice);
        assertEq(loan.principalAmount, LOAN_AMOUNT);
        assertEq(loan.purpose, LOAN_PURPOSE);
        assertEq(uint256(loan.status), uint256(EduLoan.LoanStatus.Pending));

        // Check interest calculation (5%)
        uint256 expectedInterest = (LOAN_AMOUNT * 500) / 10000;
        uint256 expectedTotal = LOAN_AMOUNT + expectedInterest;
        assertEq(loan.totalAmount, expectedTotal);
    }

    function test_ApplyLoanEmitsEvent() public {
        vm.expectEmit(true, true, false, true);
        emit EduLoan.LoanApplied(1, alice, LOAN_AMOUNT, LOAN_PURPOSE);

        vm.prank(alice);
        eduLoan.applyLoan(LOAN_AMOUNT, LOAN_PURPOSE);
    }

    function test_ApplyLoanAddsToBorrowerLoans() public {
        vm.startPrank(alice);
        eduLoan.applyLoan(1 ether, "SPP");
        eduLoan.applyLoan(2 ether, "Buku");
        vm.stopPrank();

        uint256[] memory aliceLoans = vm.prank(alice) ? eduLoan.getMyLoans() : new uint256[](0);

        // Alternative way to check
        vm.prank(alice);
        uint256[] memory loans = eduLoan.getMyLoans();
        assertEq(loans.length, 2);
        assertEq(loans[0], 1);
        assertEq(loans[1], 2);
    }
}