// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import {WhitelistedNFT1155} from "../src/WhitelistedNFT1155.sol";

/**
 * @title Interact.s.sol
 * @dev Collection of Foundry scripts to interact with WhitelistedNFT1155 contract
 * Each script has a proper `run()` entry point compatible with forge commands
 */

/*//////////////////////////////////////////////////////////////
                        MINT SINGLE
//////////////////////////////////////////////////////////////*/
contract MintSingle is Script {
    function run(
        address contractAddress,
        address user,
        bytes32[] memory proof,
        uint256 tokenId,
        uint256 amount
    ) public {
        vm.startBroadcast(user);
        WhitelistedNFT1155 nft = WhitelistedNFT1155(contractAddress);

        console.log("\n--- Minting Single Token ---");
        console.log("Minter: %s", user);
        console.log("Token ID: %s", tokenId);
        console.log("Amount: %s", amount);

        uint256 beforeBal = nft.balanceOf(user, tokenId);
        nft.mint(proof, tokenId, amount);
        uint256 afterBal = nft.balanceOf(user, tokenId);

        console.log("Before: %s | After: %s", beforeBal, afterBal);
        console.log("Mint successful!\n");
        vm.stopBroadcast();
    }
}

/*//////////////////////////////////////////////////////////////
                        MINT BATCH
//////////////////////////////////////////////////////////////*/
contract MintBatch is Script {
    function run(
        address contractAddress,
        address user,
        bytes32[] memory proof,
        uint256[] memory tokenIds,
        uint256[] memory amounts
    ) public {
        vm.startBroadcast(user);
        WhitelistedNFT1155 nft = WhitelistedNFT1155(contractAddress);

        console.log("\n--- Batch Minting ---");
        console.log("Minter: %s", user);

        nft.mintBatch(proof, tokenIds, amounts);
        console.log("Batch mint successful!\n");
        vm.stopBroadcast();
    }
}

/*//////////////////////////////////////////////////////////////
                        CHECK BALANCES
//////////////////////////////////////////////////////////////*/
contract CheckBalances is Script {
    function run(address contractAddress, address user) public view {
        WhitelistedNFT1155 nft = WhitelistedNFT1155(contractAddress);

        console.log("\n--- Checking Balances ---");
        for (uint256 i = 0; i < 5; i++) {
            uint256 bal = nft.balanceOf(user, i);
            console.log("Token %s: %s", i, bal);
        }

        console.log("Total Minted: %s / 5", nft.addressMintCount(user));
        console.log("Has Minted: %s", nft.hasMinted(user) ? "YES" : "NO");
    }
}

/*//////////////////////////////////////////////////////////////
                        CHECK SUPPLY
//////////////////////////////////////////////////////////////*/
contract CheckSupply is Script {
    function run(address contractAddress) public view {
        WhitelistedNFT1155 nft = WhitelistedNFT1155(contractAddress);

        console.log("\n--- Token Supply ---");
        uint256 total = 0;
        for (uint256 i = 0; i < 5; i++) {
            uint256 minted = nft.totalMinted(i);
            uint256 remaining = nft.remainingSupply(i);
            total += minted;
            console.log("Token %s | Minted: %s / 20 | Remaining: %s", i, minted, remaining);
        }
        console.log("Total Minted: %s / 100", total);
    }
}

/*//////////////////////////////////////////////////////////////
                        UPDATE MERKLE ROOT
//////////////////////////////////////////////////////////////*/
contract UpdateMerkleRoot is Script {
    function run(address contractAddress, bytes32 newRoot) public {
        vm.startBroadcast();
        WhitelistedNFT1155 nft = WhitelistedNFT1155(contractAddress);

        bytes32 oldRoot = nft.merkleRoot();
        console.log("Old Root: %s", vm.toString(oldRoot));
        nft.setMerkleRoot(newRoot);
        console.log("New Root: %s", vm.toString(newRoot));
        console.log("Merkle root updated!\n");
        vm.stopBroadcast();
    }
}

/*//////////////////////////////////////////////////////////////
                        GET TOKEN URI
//////////////////////////////////////////////////////////////*/
contract GetTokenURI is Script {
    function run(address contractAddress, uint256 tokenId) public view {
        WhitelistedNFT1155 nft = WhitelistedNFT1155(contractAddress);
        console.log("\n--- Token URI ---");
        console.log(nft.uri(tokenId));
    }
}

/*//////////////////////////////////////////////////////////////
                        VERIFY PROOF
//////////////////////////////////////////////////////////////*/
contract VerifyProof is Script {
    function run(
        address contractAddress,
        address user,
        bytes32[] memory proof
    ) public view {
        WhitelistedNFT1155 nft = WhitelistedNFT1155(contractAddress);

        bytes32 leaf = keccak256(abi.encodePacked(user));
        bool isValid = MerkleProof.verify(proof, nft.merkleRoot(), leaf);

        console.log("\n--- Verify Merkle Proof ---");
        console.log("Contract: %s", contractAddress);
        console.log("User: %s", user);
        console.log("Merkle Root: %s", vm.toString(nft.merkleRoot()));
        console.log("Is Valid: %s", isValid ? "YES" : "NO");
    }
}