//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import { DeployCLAWDMarketplace } from "./DeployCLAWDMarketplace.s.sol";
contract DeployScript is ScaffoldETHDeploy {
  function run() external { DeployCLAWDMarketplace d = new DeployCLAWDMarketplace(); d.run(); }
}
