# MintForge 

**Forge Your NFT Collection on Stacks**

MintForge is a comprehensive NFT collection launch platform built on the Stacks blockchain, enabling creators to deploy NFT collections with built-in royalty mechanisms and marketplace functionality.

## Features

- **Easy Collection Creation**: Deploy NFT collections with customizable parameters
- **Built-in Royalties**: Automatic royalty payments to creators on secondary sales
- **Integrated Marketplace**: List and trade NFTs within the platform
- **Creator-Friendly**: Simple interface for minting and managing collections
- **Bitcoin Security**: Leverages Stacks' connection to Bitcoin for security

## Smart Contract Overview

The MintForge smart contract provides:

- **Collection Management**: Create and manage NFT collections
- **Minting**: Mint individual NFTs within collections
- **Transfers**: Transfer NFT ownership between users
- **Marketplace**: List, buy, and cancel NFT listings
- **Royalties**: Automatic royalty distribution on sales (up to 10%)
- **Platform Fee**: 2.5% platform fee on marketplace transactions

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for testing

### Installation

1. Clone the repository:
```bash
git clone https://github.com/sharon177/MintForge.git
cd mintforge
```

2. Initialize Clarinet project (if not already done):
```bash
clarinet integrate
```

3. Check the contract:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

### Project Structure

```
mintforge/
├── contracts/
│   └── mintforge.clar          # Main NFT contract
├── tests/
│   └── mintforge_test.ts       # Contract tests
├── settings/
│   └── Devnet.toml            # Devnet configuration
├── Clarinet.toml              # Clarinet configuration
└── README.md
```

## Usage

### Creating a Collection

```clarity
(contract-call? .mintforge create-collection
  "My Cool NFTs"              ;; name
  "COOL"                      ;; symbol
  "ipfs://base-uri/"         ;; base-uri
  u1000                       ;; max-supply
  u500                        ;; royalty-percent (5%)
  u100000000                  ;; mint-price in microSTX
)
```

### Minting an NFT

```clarity
(contract-call? .mintforge mint-nft
  u1                          ;; collection-id
  "ipfs://token-uri/1.json"  ;; token-uri
)
```

### Listing an NFT

```clarity
(contract-call? .mintforge list-nft
  u1                          ;; collection-id
  u1                          ;; token-id
  u50000000                   ;; price in microSTX
)
```

### Buying an NFT

```clarity
(contract-call? .mintforge buy-nft
  u1                          ;; collection-id
  u1                          ;; token-id
)
```

## Key Functions

### Read-Only Functions

- `get-collection`: Retrieve collection details
- `get-nft`: Get NFT information
- `get-listing`: Check listing details
- `get-user-collections`: View collections created by a user
- `get-platform-fee`: Check current platform fee
- `get-collection-count`: Get total number of collections

### Public Functions

- `create-collection`: Deploy a new NFT collection
- `mint-nft`: Mint a new NFT in a collection
- `transfer-nft`: Transfer NFT ownership
- `list-nft`: List an NFT for sale
- `buy-nft`: Purchase a listed NFT
- `cancel-listing`: Remove an NFT listing
- `update-platform-fee`: Admin function to adjust platform fee

## Royalty Mechanism

MintForge automatically handles royalty distribution:

1. When an NFT is sold, the contract calculates:
   - Royalty amount (paid to original creator)
   - Platform fee (2.5% to platform)
   - Seller amount (remainder to seller)

2. All payments are executed atomically in a single transaction

3. Maximum royalty is capped at 10% to protect buyers

## Development Roadmap

- [ ] Add batch minting functionality
- [ ] Implement collection whitelisting
- [ ] Add auction mechanism
- [ ] Create collection verification system
- [ ] Build frontend interface
- [ ] Add IPFS integration helpers
- [ ] Implement collection analytics