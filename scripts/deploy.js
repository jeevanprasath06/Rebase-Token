// scripts/deploy.js
require("dotenv").config();
const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying with:", deployer.address);

  const RebaseToken = await ethers.getContractFactory("RebaseToken");
  // params: name, symbol, decimals, initialSupply (fragments), owner
  const initialSupply = ethers.parseUnits("1000000", 18); // 1,000,000 tokens
  const token = await RebaseToken.deploy("Elastic Spark", "eSOT", 18, initialSupply, deployer.address);
  await token.waitForDeployment();
  console.log("RebaseToken deployed at:", token.target);
}

main()
  .then(() => process.exit(0))
  .catch((e) => { console.error(e); process.exit(1); });