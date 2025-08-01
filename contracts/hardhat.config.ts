import "@nomicfoundation/hardhat-toolbox";
import "dotenv/config";

import type { HardhatUserConfig } from "hardhat/config";

const privateKey = process.env.DEPLOYER_PRIVATE_KEY ?? "";

const config: HardhatUserConfig = {
  solidity: {
    version: "0.8.24",
    settings: {
      optimizer: {
        enabled: true,
        runs: 200
      }
    }
  },
  paths: {
    sources: "./examples",
    tests: "./test",
    cache: "./cache",
    artifacts: "./artifacts"
  },
  networks: {
    hardhat: {
      chainId: 31337
    },
    goerli: {
      url: process.env.GOERLI_RPC_URL ?? "",
      accounts: privateKey ? [privateKey] : []
    },
    polygon: {
      url: process.env.POLYGON_RPC_URL ?? "",
      accounts: privateKey ? [privateKey] : []
    },
    bscTestnet: {
      url: process.env.BSC_RPC_URL ?? "",
      accounts: privateKey ? [privateKey] : []
    }
  }
};

export default config;
