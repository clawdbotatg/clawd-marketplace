// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDMarketplace.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDMarketplaceTest is Test {
    CLAWDMarketplace public mp;
    MockCLAWD public clawd;
    address seller = address(0xBEEF);
    address buyer = address(0xA11CE);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant PRICE = 10000 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        mp = new CLAWDMarketplace(address(clawd));
        clawd.transfer(buyer, 1e24);
        vm.prank(buyer); clawd.approve(address(mp), type(uint256).max);
    }

    function test_List() public {
        vm.prank(seller); uint256 id = mp.list("Cool NFT Art", PRICE, 10);
        assertEq(id, 0);
    }

    function test_Buy() public {
        vm.prank(seller); mp.list("Item", PRICE, 10);
        uint256 deadBefore = clawd.balanceOf(DEAD);
        uint256 sellerBefore = clawd.balanceOf(seller);
        vm.prank(buyer); mp.buy(0);
        assertEq(clawd.balanceOf(DEAD), deadBefore + PRICE * 5 / 100);
        assertEq(clawd.balanceOf(seller), sellerBefore + PRICE * 95 / 100);
    }

    function test_SoldOut() public {
        vm.prank(seller); mp.list("Rare", PRICE, 1);
        vm.prank(buyer); mp.buy(0);
        vm.prank(buyer);
        vm.expectRevert(bytes("Unavailable"));
        mp.buy(0);
    }

    function test_NoSelfBuy() public {
        vm.prank(seller); mp.list("Item", PRICE, 10);
        clawd.transfer(seller, 1e24);
        vm.prank(seller); clawd.approve(address(mp), type(uint256).max);
        vm.prank(seller);
        vm.expectRevert(bytes("No self-buy"));
        mp.buy(0);
    }

    function test_Delist() public {
        vm.prank(seller); mp.list("Item", PRICE, 10);
        vm.prank(seller); mp.delist(0);
        vm.prank(buyer);
        vm.expectRevert(bytes("Unavailable"));
        mp.buy(0);
    }

    function test_Stats() public {
        vm.prank(seller); mp.list("Item", PRICE, 10);
        vm.prank(buyer); mp.buy(0);
        assertEq(mp.totalSales(), 1);
        assertEq(mp.totalBurned(), PRICE * 5 / 100);
    }
}
