// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title CLAWDMarketplace
 * @notice List items for sale priced in CLAWD. 5% burned per purchase.
 */
contract CLAWDMarketplace is ReentrancyGuard {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    uint256 public nextItemId;
    uint256 public totalBurned;
    uint256 public totalSales;

    struct Item {
        address seller;
        string title;
        uint256 price;
        uint256 stock;
        bool active;
    }

    mapping(uint256 => Item) public items;

    event Listed(uint256 indexed id, address indexed seller, string title, uint256 price, uint256 stock);
    event Purchased(uint256 indexed id, address indexed buyer, uint256 burned);

    constructor(address _clawd) {
        clawd = IERC20(_clawd);
    }

    function list(string calldata title, uint256 price, uint256 stock) external returns (uint256) {
        require(price >= 100 * 1e18, "Min 100 CLAWD");
        require(stock > 0 && stock <= 10000, "1-10000");
        require(bytes(title).length > 0 && bytes(title).length <= 140, "Title 1-140");

        uint256 id = nextItemId++;
        items[id] = Item(msg.sender, title, price, stock, true);
        emit Listed(id, msg.sender, title, price, stock);
        return id;
    }

    function buy(uint256 id) external nonReentrant {
        Item storage item = items[id];
        require(item.active && item.stock > 0, "Unavailable");
        require(msg.sender != item.seller, "No self-buy");

        uint256 burnAmt = item.price * 5 / 100;
        uint256 sellerAmt = item.price - burnAmt;

        clawd.safeTransferFrom(msg.sender, DEAD, burnAmt);
        clawd.safeTransferFrom(msg.sender, item.seller, sellerAmt);

        totalBurned += burnAmt;
        item.stock--;
        totalSales++;

        emit Purchased(id, msg.sender, burnAmt);
    }

    function delist(uint256 id) external {
        require(msg.sender == items[id].seller, "Not seller");
        items[id].active = false;
    }
}
