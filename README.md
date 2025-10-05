# Whitelisted NFT Collection (ERC1155)

An ERC1155 multi-token NFT collection built with Solidity and Foundry, featuring Merkle tree-based whitelisting, on-chain SVG metadata, and supply controls per token type.

## Features

- **ERC1155 Multi-Token Standard**: Single contract managing multiple token types
- **5 Unique Token Types**: Each with distinct SVG artwork and individual supply
- **Merkle Whitelist**: Gas-efficient whitelist verification system
- **Supply Controls**: 20 tokens maximum per type, 100 total collection supply
- **Per-Address Limits**: Maximum 5 tokens per whitelisted address (across all types)
- **On-Chain Metadata**: Base64 encoded JSON with embedded SVG images
- **Batch Minting**: Mint multiple token types in a single transaction
- **Owner Controls**: Update Merkle root for whitelist management

## Quick Start

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- [Git](https://git-scm.com/book/en/v2/Getting-Started-Installing-Git)

### Installation

```bash
git clone <your-repo-url>
cd whitelisted-nft-1155
forge install
```

### Environment Setup

Create a `.env` file:
```bash
PRIVATE_KEY=your_private_key
SEPOLIA_RPC_URL=your_sepolia_rpc_url
ETHERSCAN_API_KEY=your_etherscan_api_key
```

## Usage

### Deploy Contract

The deployment script automatically generates the Merkle tree and proofs:

```bash
# Deploy to local anvil
forge script script/Deploy.s.sol --rpc-url http://localhost:8545 --broadcast

# Deploy to Sepolia testnet
forge script script/Deploy.s.sol --rpc-url $SEPOLIA_RPC_URL --broadcast --verify
```

The deployment script will output:
- Contract address
- Merkle root
- Individual proofs for each whitelisted address

### Mint Single Token

```bash
cast send <CONTRACT_ADDRESS> \
  "mint(bytes32[],uint256,uint256)" \
  "[0xPROOF1,0xPROOF2]" \
  <TOKEN_ID> \
  <AMOUNT> \
  --rpc-url $SEPOLIA_RPC_URL \
  --private-key $PRIVATE_KEY
```

### Mint Batch

```bash
cast send <CONTRACT_ADDRESS> \
  "mintBatch(bytes32[],uint256[],uint256[])" \
  "[0xPROOF1,0xPROOF2]" \
  "[0,1,2]" \
  "[2,2,1]" \
  --rpc-url $SEPOLIA_RPC_URL \
  --private-key $PRIVATE_KEY
```

### Check Balances

```bash
# Check balance for specific token type
cast call <CONTRACT_ADDRESS> "balanceOf(address,uint256)(uint256)" <ADDRESS> <TOKEN_ID> --rpc-url $SEPOLIA_RPC_URL

# Check total minted by address
cast call <CONTRACT_ADDRESS> "addressMintCount(address)(uint256)" <ADDRESS> --rpc-url $SEPOLIA_RPC_URL

# Check remaining allowance
cast call <CONTRACT_ADDRESS> "remainingMintAllowance(address)(uint256)" <ADDRESS> --rpc-url $SEPOLIA_RPC_URL
```

### Check Supply

```bash
# Check total minted for token type
cast call <CONTRACT_ADDRESS> "totalMinted(uint256)(uint256)" <TOKEN_ID> --rpc-url $SEPOLIA_RPC_URL

# Check remaining supply for token type
cast call <CONTRACT_ADDRESS> "remainingSupply(uint256)(uint256)" <TOKEN_ID> --rpc-url $SEPOLIA_RPC_URL
```

## Contract Architecture

### Core Contract

- **WhitelistedNFT1155.sol**: Main ERC1155 contract with whitelist and supply management

### Inheritance Structure

```
WhitelistedNFT1155
├── ERC1155 (OpenZeppelin)
└── Ownable (OpenZeppelin)
```

### Key Functions

#### Minting Functions

- `mint(bytes32[] proof, uint256 tokenId, uint256 amount)`: Mint single token type with Merkle proof
- `mintBatch(bytes32[] proof, uint256[] tokenIds, uint256[] amounts)`: Mint multiple token types at once

#### View Functions

- `balanceOf(address account, uint256 id)`: Get balance of specific token type
- `addressMintCount(address)`: Total tokens minted by address (all types)
- `remainingMintAllowance(address)`: Remaining mint allowance for address
- `totalMinted(uint256)`: Total minted for specific token type
- `remainingSupply(uint256)`: Remaining supply for token type
- `hasMinted(address)`: Check if address has minted any tokens
- `uri(uint256)`: Get base64 encoded metadata for token type

#### Owner Functions

- `setMerkleRoot(bytes32)`: Update Merkle root for whitelist

### Deployment Scripts

- **Deploy.s.sol**: Generates Merkle tree, proofs, and deploys contract
- **Interact.s.sol**: Collection of interaction scripts for minting and checking status

### Interaction Scripts

The `Interact.s.sol` file contains multiple scripts:

- **MintSingle**: Mint a single token type
- **MintBatch**: Mint multiple token types at once
- **CheckBalances**: View all token balances for an address
- **CheckSupply**: View supply statistics for all token types
- **UpdateMerkleRoot**: Update the whitelist Merkle root
- **GetTokenURI**: Retrieve metadata URI for a token
- **VerifyProof**: Verify if a Merkle proof is valid

## Testing

Run the complete test suite:

```bash
# Run all tests
forge test

# Run with verbose output
forge test -vvv

# Run specific test
forge test --match-test testWhitelistedUserCanMint

# Generate coverage report
forge coverage
```

### Test Coverage

- **Whitelist Verification**: Valid proofs allow minting, invalid proofs revert
- **Single Minting**: Mint single token types with amount validation
- **Batch Minting**: Mint multiple types in one transaction
- **Supply Limits**: Cannot exceed 20 tokens per type
- **Per-Address Limits**: Cannot exceed 5 total tokens per address
- **Token Types**: Can mint different types independently
- **Invalid Inputs**: Zero amounts, invalid token IDs revert
- **Metadata**: Token URIs return valid base64 encoded JSON
- **Owner Controls**: Only owner can update Merkle root
- **Multiple Users**: Multiple users can mint from same type

## Collection Details

### Token Configuration

- **Total Token Types**: 5 (IDs 0-4)
- **Supply Per Type**: 20 tokens maximum
- **Total Collection Supply**: 100 tokens (5 types × 20 each)
- **Max Per Address**: 5 tokens (across all types combined)

### Token Types

- **Token 0**: Car One
- **Token 1**: Car Two
- **Token 2**: Car Three
- **Token 3**: Car Four
- **Token 4**: Car Five

Each token has unique on-chain SVG artwork embedded in base64 format.

## Security Features

- **Merkle Proof Verification**: Only whitelisted addresses can mint
- **Supply Enforcement**: Hard cap of 20 tokens per type
- **Per-Address Limits**: Maximum 5 tokens per address prevents hoarding
- **Custom Errors**: Gas-efficient error handling with descriptive messages
- **Zero Amount Protection**: Prevents minting zero tokens
- **Token ID Validation**: Only valid token IDs (0-4) accepted
- **Owner Controls**: Critical functions restricted to contract owner

## Merkle Tree Implementation

### Whitelist Structure

The contract uses a binary Merkle tree for gas-efficient whitelist verification:

1. **Leaf Generation**: `keccak256(abi.encodePacked(address))`
2. **Tree Construction**: Binary tree with sorted leaves for consistent ordering
3. **Proof Size**: 2 hashes required for 4-leaf tree
4. **Verification**: OpenZeppelin's MerkleProof library

### Default Whitelisted Addresses

1. `0xEeaD1C9a07cbDcB51d6C658672A9BCc3c742a47D`
2. `0x2C8a6AD355c6635A29eeb59AD2a4DFf58333DeED`
3. `0x660c67397FD36EfB9116f90F555558B4da685790`
4. `0x92188D4D8814886Ff08E1199d125E1995F432f1e`

### Updating Whitelist

To add new addresses:

1. Update whitelist array in `Deploy.s.sol`
2. Redeploy or call `setMerkleRoot()` with new root
3. Generate and distribute new proofs to eligible addresses

## Metadata System

### On-Chain Storage

All metadata is stored on-chain as base64 encoded JSON:

```json
{
  "name": "Car One",
  "description": "A collectible car minted by whitelisted addresses. Supply: X/20",
  "image": "data:image/svg+xml;base64,...",
  "properties": {
    "token_id": 0,
    "minted": 5,
    "max_supply": 20
  }
}
```

### SVG Images

Each token type has a unique base64 encoded SVG image embedded directly in the metadata. The images are animated car graphics stored on-chain.

## Gas Optimization

- Custom errors instead of require strings
- Efficient Merkle proof verification
- Batch minting for multiple token types
- Minimal on-chain storage with base64 encoding
- OpenZeppelin's optimized ERC1155 implementation

## Events

- `TokenMinted(address indexed minter, uint256 indexed tokenId, uint256 amount, uint256 timestamp)`: Emitted on single mint
- `BatchMinted(address indexed minter, uint256[] tokenIds, uint256[] amounts, uint256 totalAmount, uint256 timestamp)`: Emitted on batch mint
- `MerkleRootUpdated(bytes32 indexed oldRoot, bytes32 indexed newRoot, address indexed updatedBy)`: Emitted when whitelist updated

## Custom Errors

- `InvalidTokenId(uint256 tokenId)`: Token ID out of range (0-4)
- `InvalidAmount()`: Attempted to mint zero tokens
- `ExceedsMaxMintPerAddress(uint256 requested, uint256 remaining)`: Exceeds per-address limit
- `ExceedsMaxSupplyForType(uint256 tokenId, uint256 requested, uint256 remaining)`: Exceeds type supply limit
- `InvalidMerkleProof()`: Merkle proof verification failed
- `ArrayLengthMismatch()`: Batch mint array lengths don't match
- `EmptyArray()`: Empty array provided to batch mint

## Use Cases

- **Limited Edition Collections**: Multiple variants with controlled supply
- **Tiered Memberships**: Different token types for different membership levels
- **Gaming Assets**: Multiple item types with individual rarities
- **Collectible Sets**: Complete the set by collecting all token types
- **Whitelist Sales**: Fair distribution to verified community members

## Marketplace Compatibility

The on-chain metadata is compatible with major NFT marketplaces:

- **OpenSea**: Full ERC1155 support with dynamic metadata
- **Rarible**: Standard ERC1155 compatibility
- **LooksRare**: ERC1155 multi-token support
- **Foundation**: Compatible with standard implementations

Note: Marketplaces may cache metadata. Some platforms require manual refresh.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Resources

- [Foundry Documentation](https://book.getfoundry.sh/)
- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts/)
- [ERC1155 Multi-Token Standard](https://eips.ethereum.org/EIPS/eip-1155)
- [Merkle Trees Explained](https://en.wikipedia.org/wiki/Merkle_tree)
- [Base64 Encoding](https://en.wikipedia.org/wiki/Base64)
- [Solidity Documentation](https://docs.soliditylang.org/)