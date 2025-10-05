// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC1155} from "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import {Base64} from "@openzeppelin/contracts/utils/Base64.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";

/**
 * @title WhitelistedNFT1155
 * @dev ERC1155 collection with merkle tree whitelisting
 * 
 * Token Types: 5 different token IDs (0-4)
 * Supply per Type: 20 tokens each
 * Max per Address: 5 tokens (across all types combined)
 * 
 * Key Concepts:
 * 1. ERC1155: Multi-token standard - one contract, multiple token types
 * 2. Each token type has its own image and supply
 * 3. Merkle proof required to mint
 */

contract WhitelistedNFT1155 is ERC1155, Ownable {
    using Strings for uint256;

    // CUSTOM ERRORS
    error InvalidTokenId(uint256 tokenId);
    error InvalidAmount();
    error ExceedsMaxMintPerAddress(uint256 requested, uint256 remaining);
    error ExceedsMaxSupplyForType(uint256 tokenId, uint256 requested, uint256 remaining);
    error InvalidMerkleProof();
    error ArrayLengthMismatch();
    error EmptyArray();

     // EVENTS
    event MerkleRootUpdated(bytes32 indexed oldRoot, bytes32 indexed newRoot, address indexed updatedBy);
    event TokenMinted(address indexed minter, uint256 indexed tokenId, uint256 amount, uint256 timestamp);
    event BatchMinted(address indexed minter, uint256[] tokenIds, uint256[] amounts, uint256 totalAmount, uint256 timestamp);


    // The merkle root - "fingerprint" of all whitelisted addresses
    bytes32 public merkleRoot;
    
    // Constants
    uint256 public constant NUM_TOKEN_TYPES = 5;
    uint256 public constant MAX_SUPPLY_PER_TYPE = 20;
    uint256 public constant MAX_MINT_PER_ADDRESS = 5;
    
    // Track minting
    mapping(uint256 => uint256) public totalMinted; // tokenId => total minted
    mapping(address => uint256) public addressMintCount; // address => total minted
    
    // Base64 encoded image data for each token type
    mapping(uint256 => string) private imageData;
    
    // Token names for metadata
    mapping(uint256 => string) private tokenNames;

    event MerkleRootUpdated(bytes32 newRoot);
    event TokensMinted(address indexed minter, uint256 tokenId, uint256 amount);

    constructor(bytes32 _merkleRoot) ERC1155("") Ownable(msg.sender) {
        merkleRoot = _merkleRoot;
        
        // Empty string - we don't need a base URI

        // Store 5 base64 encoded images (SVG placeholders - replace with your images)
        imageData[0] = "data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSI1MDAiIGhlaWdodD0iMjAwIj48cmVjdCB3aWR0aD0iMTAwJSIgaGVpZ2h0PSIxMDAlIiBmaWxsPSJza3libHVlIi8+PHJlY3QgeT0iMTUwIiB3aWR0aD0iNTAwIiBoZWlnaHQ9IjUwIiBmaWxsPSJncmF5Ii8+PHJlY3QgeT0iMTgwIiB3aWR0aD0iNTAwIiBoZWlnaHQ9IjIwIiBmaWxsPSJ5ZWxsb3ciLz48IS0tIENhciAtLT48cmVjdCB4PSI4MCIgeT0iMTIwIiB3aWR0aD0iMTAwIiBoZWlnaHQ9IjUwIiBmaWxsPSJyZWQiIHJ4PSIxMCIvPjxjaXJjbGUgY3g9IjEwMCIgY3k9IjE3MCIgcj0iMTUiIGZpbGw9ImJsYWNrIi8+PGNpcmNsZSBjeD0iMTYwIiBjeT0iMTcwIiByPSIxNSIgZmlsbD0iYmxhY2siLz48L3N2Zz4=";
        imageData[1] = "data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSI1MDAiIGhlaWdodD0iMjAwIj48cmVjdCB3aWR0aD0iMTAwJSIgaGVpZ2h0PSIxMDAlIiBmaWxsPSJza3libHVlIi8+PHJlY3QgeT0iMTUwIiB3aWR0aD0iNTAwIiBoZWlnaHQ9IjUwIiBmaWxsPSJncmF5Ii8+PHJlY3QgeT0iMTgwIiB3aWR0aD0iNTAwIiBoZWlnaHQ9IjIwIiBmaWxsPSJ5ZWxsb3ciLz48IS0tIENhciAtLT48cmVjdCB4PSIxNDAiIHk9IjEyMCIgd2lkdGg9IjEwMCIgaGVpZ2h0PSI1MCIgZmlsbD0icmVkIiByeD0iMTAiLz48Y2lyY2xlIGN4PSIxNjAiIGN5PSIxNzAiIHI9IjE1IiBmaWxsPSJibGFjayIvPjxjaXJjbGUgY3g9IjIyMCIgY3k9IjE3MCIgcj0iMTUiIGZpbGw9ImJsYWNrIi8+PC9zdmc+";
        imageData[2] = "data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSI1MDAiIGhlaWdodD0iMjAwIj48cmVjdCB3aWR0aD0iMTAwJSIgaGVpZ2h0PSIxMDAlIiBmaWxsPSJza3libHVlIi8+PHJlY3QgeT0iMTUwIiB3aWR0aD0iNTAwIiBoZWlnaHQ9IjUwIiBmaWxsPSJncmF5Ii8+PHJlY3QgeT0iMTgwIiB3aWR0aD0iNTAwIiBoZWlnaHQ9IjIwIiBmaWxsPSJ5ZWxsb3ciLz48IS0tIENhciAtLT48cmVjdCB4PSIyMDAiIHk9IjEyMCIgd2lkdGg9IjEwMCIgaGVpZ2h0PSI1MCIgZmlsbD0icmVkIiByeD0iMTAiLz48Y2lyY2xlIGN4PSIyMjAiIGN5PSIxNzAiIHI9IjE1IiBmaWxsPSJibGFjayIvPjxjaXJjbGUgY3g9IjI4MCIgY3k9IjE3MCIgcj0iMTUiIGZpbGw9ImJsYWNrIi8+PC9zdmc+Cg==";
        imageData[3] = "data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSI1MDAiIGhlaWdodD0iMjAwIj48cmVjdCB3aWR0aD0iMTAwJSIgaGVpZ2h0PSIxMDAlIiBmaWxsPSJza3libHVlIi8+PHJlY3QgeT0iMTUwIiB3aWR0aD0iNTAwIiBoZWlnaHQ9IjUwIiBmaWxsPSJncmF5Ii8+PHJlY3QgeT0iMTgwIiB3aWR0aD0iNTAwIiBoZWlnaHQ9IjIwIiBmaWxsPSJ5ZWxsb3ciLz48IS0tIENhciAtLT48cmVjdCB4PSIyNjAiIHk9IjEyMCIgd2lkdGg9IjEwMCIgaGVpZ2h0PSI1MCIgZmlsbD0icmVkIiByeD0iMTAiLz48Y2lyY2xlIGN4PSIyODAiIGN5PSIxNzAiIHI9IjE1IiBmaWxsPSJibGFjayIvPjxjaXJjbGUgY3g9IjM0MCIgY3k9IjE3MCIgcj0iMTUiIGZpbGw9ImJsYWNrIi8+PC9zdmc+";
        imageData[4] = "data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSI1MDAiIGhlaWdodD0iMjAwIj48cmVjdCB3aWR0aD0iMTAwJSIgaGVpZ2h0PSIxMDAlIiBmaWxsPSJza3libHVlIi8+PHJlY3QgeT0iMTUwIiB3aWR0aD0iNTAwIiBoZWlnaHQ9IjUwIiBmaWxsPSJncmF5Ii8+PHJlY3QgeT0iMTgwIiB3aWR0aD0iNTAwIiBoZWlnaHQ9IjIwIiBmaWxsPSJ5ZWxsb3ciLz48IS0tIENhciAtLT48cmVjdCB4PSIzMjAiIHk9IjEyMCIgd2lkdGg9IjEwMCIgaGVpZ2h0PSI1MCIgZmlsbD0icmVkIiByeD0iMTAiLz48Y2lyY2xlIGN4PSIzNDAiIGN5PSIxNzAiIHI9IjE1IiBmaWxsPSJibGFjayIvPjxjaXJjbGUgY3g9IjQwMCIgY3k9IjE3MCIgcj0iMTUiIGZpbGw9ImJsYWNrIi8+PC9zdmc+";
        
        // Token names
        tokenNames[0] = "CAR ONE";
        tokenNames[1] = "CAR TWO";
        tokenNames[2] = "CAR THREE";
        tokenNames[3] = "CAR FOUR";
        tokenNames[4] = "CAR FIVE";
    }

    /**
     * @dev Mint function with merkle proof verification
     * @param proof Array of hashes proving the caller is whitelisted
     * @param tokenId Which token type to mint (0-4)
     * @param amount How many to mint (1-5, but limited by remaining allowance)
     * 
     * Rules:
     * - Must be whitelisted (valid merkle proof)
     * - Can't exceed 5 total tokens per address
     * - Can't exceed 20 tokens per type
     */
    function mint(bytes32[] calldata proof, uint256 tokenId, uint256 amount) external {
        if (tokenId >= NUM_TOKEN_TYPES) revert InvalidTokenId(tokenId);
        if (amount == 0) revert InvalidAmount();
        
        uint256 remaining = MAX_MINT_PER_ADDRESS - addressMintCount[msg.sender];
        if (amount > remaining) revert ExceedsMaxMintPerAddress(amount, remaining);
        
        uint256 remainingSupply = MAX_SUPPLY_PER_TYPE - totalMinted[tokenId];
        if (amount > remainingSupply) revert ExceedsMaxSupplyForType(tokenId, amount, remainingSupply);
        
        // Verify merkle proof
        bytes32 leaf = keccak256(abi.encodePacked(msg.sender));
        if (!MerkleProof.verify(proof, merkleRoot, leaf)) revert InvalidMerkleProof();
        
        // Update counts
        addressMintCount[msg.sender] += amount;
        totalMinted[tokenId] += amount;
        
        // Mint the tokens
        _mint(msg.sender, tokenId, amount, "");
        
        emit TokenMinted(msg.sender, tokenId, amount, block.timestamp);
    }

    /**
     * @dev Batch mint multiple token types at once
     * @param proof Merkle proof
     * @param tokenIds Array of token IDs to mint
     * @param amounts Array of amounts for each token ID
     */
    function mintBatch(
        bytes32[] calldata proof,
        uint256[] calldata tokenIds,
        uint256[] calldata amounts
    ) external {
        if (tokenIds.length != amounts.length) revert ArrayLengthMismatch();
        if (tokenIds.length == 0) revert EmptyArray();
        
        // Verify merkle proof
        bytes32 leaf = keccak256(abi.encodePacked(msg.sender));
        if (!MerkleProof.verify(proof, merkleRoot, leaf)) revert InvalidMerkleProof();
        
        // Calculate total amount and check limits
        uint256 totalAmount = 0;
        for (uint256 i = 0; i < amounts.length; i++) {
            if (tokenIds[i] >= NUM_TOKEN_TYPES) revert InvalidTokenId(tokenIds[i]);
            if (amounts[i] == 0) revert InvalidAmount();
            
            uint256 remainingSupply = MAX_SUPPLY_PER_TYPE - totalMinted[tokenIds[i]];
            if (amounts[i] > remainingSupply) {
                revert ExceedsMaxSupplyForType(tokenIds[i], amounts[i], remainingSupply);
            }
            totalAmount += amounts[i];
        }
        
        uint256 remaining = MAX_MINT_PER_ADDRESS - addressMintCount[msg.sender];
        if (totalAmount > remaining) revert ExceedsMaxMintPerAddress(totalAmount, remaining);
        
        // Update counts
        addressMintCount[msg.sender] += totalAmount;
        for (uint256 i = 0; i < tokenIds.length; i++) {
            totalMinted[tokenIds[i]] += amounts[i];
        }
        
        // Mint all tokens
        _mintBatch(msg.sender, tokenIds, amounts, "");
        
        emit BatchMinted(msg.sender, tokenIds, amounts, totalAmount, block.timestamp);
    }

    /**
     * @dev Update the merkle root (only owner)
     */
    function setMerkleRoot(bytes32 _merkleRoot) external onlyOwner {
        bytes32 oldRoot = merkleRoot;
        merkleRoot = _merkleRoot;
        emit MerkleRootUpdated(oldRoot, _merkleRoot, msg.sender);
    }

    /**
     * @dev Returns the token URI with base64 encoded metadata
     * This is called by marketplaces to display the NFT
     */
    function uri(uint256 tokenId) public view override returns (string memory) {
        if (tokenId >= NUM_TOKEN_TYPES) revert InvalidTokenId(tokenId);
        
        string memory json = Base64.encode(
            bytes(
                string(
                    abi.encodePacked(
                        '{"name": "',
                        tokenNames[tokenId],
                        '", "description": "A collectible gem minted by whitelisted addresses. Supply: ',
                        totalMinted[tokenId].toString(),
                        '/',
                        MAX_SUPPLY_PER_TYPE.toString(),
                        '", "image": "',
                        imageData[tokenId],
                        '", "properties": {"token_id": ',
                        tokenId.toString(),
                        ', "minted": ',
                        totalMinted[tokenId].toString(),
                        ', "max_supply": ',
                        MAX_SUPPLY_PER_TYPE.toString(),
                        '}}'
                    )
                )
            )
        );
        
        return string(abi.encodePacked("data:application/json;base64,", json));
    }

    /**
     * @dev Get remaining mint allowance for an address
     */
    function remainingMintAllowance(address account) external view returns (uint256) {
        return MAX_MINT_PER_ADDRESS - addressMintCount[account];
    }

    /**
     * @dev Get remaining supply for a token type
     */
    function remainingSupply(uint256 tokenId) external view returns (uint256) {
        if (tokenId >= NUM_TOKEN_TYPES) revert InvalidTokenId(tokenId);
        return MAX_SUPPLY_PER_TYPE - totalMinted[tokenId];
    }

    /**
     * @dev Check if an address has already minted (any amount)
     */
    function hasMinted(address account) external view returns (bool) {
        return addressMintCount[account] > 0;
    }
}