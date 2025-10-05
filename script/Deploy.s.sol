// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {WhitelistedNFT1155} from "../src/WhitelistedNFT1155.sol";

/**
 * @title DeployWhitelistedNFT1155
 * @dev Deployment script that generates merkle tree and deploys ERC1155 contract
 * 
 * To run: forge script script/Deploy.s.sol --rpc-url <your_rpc> --broadcast
 */
contract DeployWhitelistedNFT1155 is Script {
    
    function run() external {
        // CONFIGURATION

        // Define your 4 whitelisted addresses here
        address[4] memory whitelist = [
            0xEeaD1C9a07cbDcB51d6C658672A9BCc3c742a47D, // Address 1
            0x2C8a6AD355c6635A29eeb59AD2a4DFf58333DeED, // Address 2
            0x660c67397FD36EfB9116f90F555558B4da685790, // Address 3
            0x92188D4D8814886Ff08E1199d125E1995F432f1e  // Address 4
        ];

        console.log("\n========================================");
        console.log("  DEPLOYING ERC1155 NFT COLLECTION");
        console.log("========================================\n");
        
        // ========== GENERATE MERKLE TREE ==========
        console.log("=== STEP 1: Generating Merkle Tree ===\n");
        bytes32 merkleRoot = generateMerkleRoot(whitelist);
        
        console.log("Merkle Root:");
        console.logBytes32(merkleRoot);
        console.log("");
        
        // ========== GENERATE PROOFS ==========
        console.log("=== STEP 2: Generating Proofs ===\n");
        console.log("IMPORTANT: Save these proofs! Users need them to mint.\n");
        
        for (uint256 i = 0; i < whitelist.length; i++) {
            bytes32[] memory proof = generateProof(whitelist, i);
            
            console.log("--- Whitelisted Address #%s ---", i + 1);
            console.log("Address: %s", whitelist[i]);
            console.log("Proof Array:");
            console.log("[");
            for (uint256 j = 0; j < proof.length; j++) {
                console.log("  %s%s", vm.toString(proof[j]), j < proof.length - 1 ? "," : "");
            }
            console.log("]\n");
        }

        // ========== DEPLOY CONTRACT ==========
        console.log("=== STEP 3: Deploying Contract ===\n");
        
        vm.startBroadcast();
        WhitelistedNFT1155 nft = new WhitelistedNFT1155(merkleRoot);
        vm.stopBroadcast();

        console.log("Contract deployed at: %s\n", address(nft));
        
        // ========== DEPLOYMENT SUMMARY ==========
        console.log("========================================");
        console.log("  DEPLOYMENT SUMMARY");
        console.log("========================================\n");
        
        console.log("Contract Address: %s", address(nft));
        console.log("Merkle Root: %s", vm.toString(merkleRoot));
        console.log("Whitelisted Addresses: %s", whitelist.length);
        console.log("");
        
        console.log("Collection Details:");
        console.log("  - Total Token Types: 5");
        console.log("  - Max Supply Per Type: 20 tokens");
        console.log("  - Max Mint Per Address: 5 tokens");
        console.log("  - Total Possible Tokens: 100");
        console.log("");
        
        console.log("Token Types:");
        console.log("  0 - Car One");
        console.log("  1 - Car Two");
        console.log("  2 - Car Three");
        console.log("  3 - Car Four");
        console.log("  4 - Car Five");
        console.log("");
        
        console.log("========================================");
        console.log("  NEXT STEPS");
        console.log("========================================\n");
        
        console.log("1. Verify contract (optional):");
        console.log("   forge verify-contract %s WhitelistedNFT1155 --watch\n", address(nft));
        
        console.log("2. Users mint with their proofs:");
        console.log("   cast send %s \\", address(nft));
        console.log("     \"mint(bytes32[],uint256,uint256)\" \\");
        console.log("     \"[PROOF_ARRAY]\" TOKEN_ID AMOUNT \\");
        console.log("     --private-key $PRIVATE_KEY\n");
        
        console.log("3. Check remaining supply:");
        console.log("   cast call %s \"remainingSupply(uint256)\" TOKEN_ID\n", address(nft));
        
        console.log("========================================\n");
    }

    // ========================================================================
    // MERKLE TREE GENERATION FUNCTIONS
    // ========================================================================

    function generateMerkleRoot(address[4] memory addresses) internal pure returns (bytes32) {
        // Create leaf nodes (bottom layer)
        bytes32[4] memory leaves;
        for (uint256 i = 0; i < addresses.length; i++) {
            leaves[i] = keccak256(abi.encodePacked(addresses[i]));
        }
        
        // Sort leaves (important for consistent ordering)
        sortBytes32Array(leaves);
        
        // Layer 1: Combine pairs
        bytes32[2] memory layer1;
        layer1[0] = hashPair(leaves[0], leaves[1]);
        layer1[1] = hashPair(leaves[2], leaves[3]);
        
        // Root: Combine layer 1
        bytes32 root = hashPair(layer1[0], layer1[1]);
        
        return root;
    }

    /**
     * @dev Generates merkle proof for an address at given index
     * The proof is the sibling hashes needed to reconstruct the path to root
     */
    function generateProof(address[4] memory addresses, uint256 index) internal pure returns (bytes32[] memory) {
        require(index < 4, "Index out of bounds");
        
        // Create leaf nodes
        bytes32[4] memory leaves;
        for (uint256 i = 0; i < addresses.length; i++) {
            leaves[i] = keccak256(abi.encodePacked(addresses[i]));
        }
        
        sortBytes32Array(leaves);
        
        // Find the sorted position of our target leaf
        bytes32 targetLeaf = keccak256(abi.encodePacked(addresses[index]));
        uint256 sortedIndex = 0;
        for (uint256 i = 0; i < 4; i++) {
            if (leaves[i] == targetLeaf) {
                sortedIndex = i;
                break;
            }
        }
        
        // Build proof (need 2 hashes for a 4-leaf tree)
        bytes32[] memory proof = new bytes32[](2);
        
        // First proof element: sibling in bottom layer
        if (sortedIndex % 2 == 0) {
            proof[0] = leaves[sortedIndex + 1];
        } else {
            proof[0] = leaves[sortedIndex - 1];
        }
        
        // Second proof element: sibling in middle layer
        bytes32[2] memory layer1;
        layer1[0] = hashPair(leaves[0], leaves[1]);
        layer1[1] = hashPair(leaves[2], leaves[3]);
        
        if (sortedIndex < 2) {
            proof[1] = layer1[1];
        } else {
            proof[1] = layer1[0];
        }
        
        return proof;
    }

    /**
     * @dev Combines two hashes in sorted order (to prevent ordering issues)
     */
    function hashPair(bytes32 a, bytes32 b) internal pure returns (bytes32) {
        return a < b ? keccak256(abi.encodePacked(a, b)) : keccak256(abi.encodePacked(b, a));
    }

    /**
     * @dev Simple bubble sort for bytes32 array
     */
    function sortBytes32Array(bytes32[4] memory arr) internal pure {
        for (uint256 i = 0; i < 4; i++) {
            for (uint256 j = i + 1; j < 4; j++) {
                if (arr[i] > arr[j]) {
                    bytes32 temp = arr[i];
                    arr[i] = arr[j];
                    arr[j] = temp;
                }
            }
        }
    }
}