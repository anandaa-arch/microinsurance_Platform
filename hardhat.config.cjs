require("dotenv").config();
require("@nomiclabs/hardhat-waffle");

module.exports = {
  solidity: {
    compilers: [
      {
        version: "0.8.19",
        settings: { 
          optimizer: { enabled: true, runs: 200 } 
        }
      },
      {
        version: "0.8.24",
        settings: { 
          optimizer: { enabled: true, runs: 200 } 
        }
      }
    ]
  },
  networks: {
    hardhat: {},
    mumbai: {
      url: process.env.MUMBAI_RPC_URL || "https://rpc-mumbai.maticvigil.com",
      accounts: (process.env.PRIVATE_KEY && process.env.PRIVATE_KEY !== "your_private_key_here") 
        ? [process.env.PRIVATE_KEY] 
        : [],
      chainId: 80001
    }
  },
  etherscan: { 
    apiKey: process.env.POLYGONSCAN_API_KEY && process.env.POLYGONSCAN_API_KEY !== "your_polygonscan_api_key" 
      ? process.env.POLYGONSCAN_API_KEY 
      : "dummy_key" 
  },
  gasReporter: { enabled: true, currency: "USD" }
};
