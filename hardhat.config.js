require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();

/** @type import('hardhat/config').HardhatUserConfig */
const PRIVATE_KEY = process.env.PRIVATE_KEY && process.env.PRIVATE_KEY.length === 64 ? [process.env.PRIVATE_KEY] : [];

module.exports = {
    solidity: "0.8.20",
    networks: {
        // sepolia: {
        //     url: process.env.SEPOLIA_RPC_URL || "",
        //     accounts: PRIVATE_KEY,
        // },
        // amoy: {
        //     url: process.env.AMOY_RPC_URL || "https://rpc-amoy.polygon.technology",
        //     accounts: PRIVATE_KEY,
        // },
        custom: {
            url: process.env.CUSTOM_RPC_URL || "",
            accounts: PRIVATE_KEY,
            chainId: process.env.CUSTOM_CHAIN_ID ? parseInt(process.env.CUSTOM_CHAIN_ID) : undefined,
        },
    },
};
