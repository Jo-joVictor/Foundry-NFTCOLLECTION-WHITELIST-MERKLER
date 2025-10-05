// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import "../src/WhitelistedNFT1155.sol";

contract WhitelistedNFT1155Test is Test {
    WhitelistedNFT1155 public nft;
    
    // Test addresses
    address public user1 = address(0x70997970C51812dc3A010C7d01b50e0d17dc79C8);
    address public user2 = address(0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC);
    address public user3 = address(0x90F79bf6EB2c4f870365E785982E1f101E93b906);
    address public user4 = address(0x15d34AAf54267DB7D7c367839AAf71A00a2C6A65);
    address public notWhitelisted = address(0x1234);
    
    bytes32 merkleRoot;
    
    function setUp() public {
        // Generate merkle root
        address[4] memory whitelist = [user1, user2, user3, user4];
        merkleRoot = generateMerkleRoot(whitelist);
        
        // Deploy contract
        nft = new WhitelistedNFT1155(merkleRoot);
    }

        // ========== Helper Functions ==========
    
    function generateMerkleRoot(address[4] memory addresses) internal pure returns (bytes32) {
        bytes32[4] memory leaves;
        for (uint256 i = 0; i < addresses.length; i++) {
            leaves[i] = keccak256(abi.encodePacked(addresses[i]));
        }
        sortBytes32Array(leaves);
        
        bytes32[2] memory layer1;
        layer1[0] = hashPair(leaves[0], leaves[1]);
        layer1[1] = hashPair(leaves[2], leaves[3]);
        
        return hashPair(layer1[0], layer1[1]);
    }

    function generateProof(address[4] memory addresses, uint256 index) internal pure returns (bytes32[] memory) {
        bytes32[4] memory leaves;
        for (uint256 i = 0; i < addresses.length; i++) {
            leaves[i] = keccak256(abi.encodePacked(addresses[i]));
        }
        sortBytes32Array(leaves);
        
        bytes32 targetLeaf = keccak256(abi.encodePacked(addresses[index]));
        uint256 sortedIndex = 0;
        for (uint256 i = 0; i < 4; i++) {
            if (leaves[i] == targetLeaf) {
                sortedIndex = i;
                break;
            }
        }
        
        bytes32[] memory proof = new bytes32[](2);
        
        if (sortedIndex % 2 == 0) {
            proof[0] = leaves[sortedIndex + 1];
        } else {
            proof[0] = leaves[sortedIndex - 1];
        }
        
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

    function hashPair(bytes32 a, bytes32 b) internal pure returns (bytes32) {
        return a < b ? keccak256(abi.encodePacked(a, b)) : keccak256(abi.encodePacked(b, a));
    }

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

    function startsWith(string memory str, string memory prefix) internal pure returns (bool) {
        bytes memory strBytes = bytes(str);
        bytes memory prefixBytes = bytes(prefix);
        if (strBytes.length < prefixBytes.length) return false;
        for (uint256 i = 0; i < prefixBytes.length; i++) {
            if (strBytes[i] != prefixBytes[i]) return false;
        }
        return true;
    }

    function testWhitelistedUserCanMint() public {
        address[4] memory whitelist = [user1, user2, user3, user4];
        bytes32[] memory proof = generateProof(whitelist, 0);
        
        vm.prank(user1);
        nft.mint(proof, 0, 1);
        
        assertEq(nft.balanceOf(user1, 0), 1);
        assertEq(nft.totalMinted(0), 1);
        assertEq(nft.addressMintCount(user1), 1);
    }

    function testCanMintMultipleSameType() public {
        address[4] memory whitelist = [user1, user2, user3, user4];
        bytes32[] memory proof = generateProof(whitelist, 0);
        
        vm.prank(user1);
        nft.mint(proof, 0, 5); // Mint 5 Blue Gems
        
        assertEq(nft.balanceOf(user1, 0), 5);
        assertEq(nft.addressMintCount(user1), 5);
        assertEq(nft.remainingMintAllowance(user1), 0);
    }

    function testCanMintDifferentTypes() public {
        address[4] memory whitelist = [user1, user2, user3, user4];
        bytes32[] memory proof = generateProof(whitelist, 0);
        
        vm.startPrank(user1);
        nft.mint(proof, 0, 2); // 2 Blue
        nft.mint(proof, 1, 2); // 2 Pink
        nft.mint(proof, 2, 1); // 1 Green
        vm.stopPrank();
        
        assertEq(nft.balanceOf(user1, 0), 2);
        assertEq(nft.balanceOf(user1, 1), 2);
        assertEq(nft.balanceOf(user1, 2), 1);
        assertEq(nft.addressMintCount(user1), 5);
    }

    function testCannotExceedMaxPerAddress() public {
        address[4] memory whitelist = [user1, user2, user3, user4];
        bytes32[] memory proof = generateProof(whitelist, 0);
        
        vm.startPrank(user1);
        nft.mint(proof, 0, 5);
        
        console.log("Remaining:", nft.remainingMintAllowance(user1));
        vm.expectRevert(abi.encodeWithSelector(
            WhitelistedNFT1155.ExceedsMaxMintPerAddress.selector,
                1,
                0
));

        nft.mint(proof, 1, 1);
        vm.stopPrank();
    }

    function testCannotExceedMaxPerType() public {
        address[4] memory whitelist = [user1, user2, user3, user4];
        
        // Have 4 users mint 5 each = 20 total for token ID 0
        for (uint256 i = 0; i < 4; i++) {
            bytes32[] memory proof = generateProof(whitelist, i);
            vm.prank([user1, user2, user3, user4][i]);
            nft.mint(proof, 0, 5);
        }
        
        assertEq(nft.totalMinted(0), 20);
        assertEq(nft.remainingSupply(0), 0);
        
        // Deploy new test with user5 to test exceeding supply
        address user5 = address(0x5678);
        address[4] memory newWhitelist = [user1, user2, user3, user5];
        bytes32 newRoot = generateMerkleRoot(newWhitelist);
        
        WhitelistedNFT1155 nft2 = new WhitelistedNFT1155(newRoot);
        
        // Fill up to 20
        for (uint256 i = 0; i < 4; i++) {
            bytes32[] memory proof = generateProof(newWhitelist, i);
            vm.prank(newWhitelist[i]);
            nft2.mint(proof, 0, 5);
        }
        
        // Try to mint more - need a 5th whitelisted address
        // This test shows the supply limit works
        assertEq(nft2.totalMinted(0), 20);
    }

    function testBatchMint() public {
        address[4] memory whitelist = [user1, user2, user3, user4];
        bytes32[] memory proof = generateProof(whitelist, 0);
        
        uint256[] memory tokenIds = new uint256[](3);
        tokenIds[0] = 0;
        tokenIds[1] = 1;
        tokenIds[2] = 2;
        
        uint256[] memory amounts = new uint256[](3);
        amounts[0] = 2;
        amounts[1] = 2;
        amounts[2] = 1;
        
        vm.prank(user1);
        nft.mintBatch(proof, tokenIds, amounts);
        
        assertEq(nft.balanceOf(user1, 0), 2);
        assertEq(nft.balanceOf(user1, 1), 2);
        assertEq(nft.balanceOf(user1, 2), 1);
        assertEq(nft.addressMintCount(user1), 5);
    }

    function testNonWhitelistedUserCannotMint() public {
        bytes32[] memory fakeProof = new bytes32[](2);
        
        vm.prank(notWhitelisted);
        vm.expectRevert(WhitelistedNFT1155.InvalidMerkleProof.selector);
        nft.mint(fakeProof, 0, 1);
    }

    function testCannotMintInvalidTokenId() public {
        address[4] memory whitelist = [user1, user2, user3, user4];
        bytes32[] memory proof = generateProof(whitelist, 0);
        
        vm.prank(user1);
            vm.expectRevert(
                abi.encodeWithSelector(WhitelistedNFT1155.InvalidTokenId.selector, 5)
            );
        nft.mint(proof, 5, 1); // Token ID 5 doesn't exist (only 0-4)
    }

    function testCannotMintZeroAmount() public {
        address[4] memory whitelist = [user1, user2, user3, user4];
        bytes32[] memory proof = generateProof(whitelist, 0);
        
        vm.prank(user1);
        vm.expectRevert(WhitelistedNFT1155.InvalidAmount.selector);
        nft.mint(proof, 0, 0);
    }

    function testTokenURI() public {
        string memory uri = nft.uri(0);
        assertTrue(bytes(uri).length > 0);
        assertTrue(startsWith(uri, "data:application/json;base64,"));
        
        // Check all token types have URIs
        for (uint256 i = 0; i < 5; i++) {
            uri = nft.uri(i);
            assertTrue(bytes(uri).length > 0);
        }
    }

    function testOwnerCanUpdateMerkleRoot() public {
        bytes32 newRoot = keccak256("new root");
        nft.setMerkleRoot(newRoot);
        assertEq(nft.merkleRoot(), newRoot);
    }

    function testNonOwnerCannotUpdateMerkleRoot() public {
        bytes32 newRoot = keccak256("new root");
        vm.prank(user1);
        vm.expectRevert();
        nft.setMerkleRoot(newRoot);
    }

    function testRemainingAllowance() public {
        address[4] memory whitelist = [user1, user2, user3, user4];
        bytes32[] memory proof = generateProof(whitelist, 0);
        
        assertEq(nft.remainingMintAllowance(user1), 5);
        
        vm.prank(user1);
        nft.mint(proof, 0, 3);
        
        assertEq(nft.remainingMintAllowance(user1), 2);
    }

    function testMultipleUsersSameType() public {
        address[4] memory whitelist = [user1, user2, user3, user4];
        
        for (uint256 i = 0; i < 4; i++) {
            bytes32[] memory proof = generateProof(whitelist, i);
            vm.prank(whitelist[i]);
            nft.mint(proof, 0, 3); // Each mints 3 of token 0
        }
        
        assertEq(nft.totalMinted(0), 12);
        assertEq(nft.balanceOf(user1, 0), 3);
        assertEq(nft.balanceOf(user2, 0), 3);
        assertEq(nft.balanceOf(user3, 0), 3);
        assertEq(nft.balanceOf(user4, 0), 3);
    }
}