# Sample Hardhat Project

This project demonstrates a basic Hardhat use case. It comes with a sample contract, a test for that contract, and a Hardhat Ignition module that deploys that contract.

Try running some of the following tasks:

```shell
npx hardhat help
npx hardhat test
REPORT_GAS=true npx hardhat test
npx hardhat node
npx hardhat ignition deploy ./ignition/modules/Lock.js

contract address=0x9136a5723d0951c2e06b973Db232BE18a25Fd6C1

function rebase(uint256 epoch, uint256 newTotalSupply) external onlyOwner returns (uint256) 

in rebase()function the epoch attribute can be filled with random id(eg,1,2,3,4,5,20,any number) 
```
