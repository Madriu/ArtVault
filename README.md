# ArtVault

ArtVault is a synthetic assets smart contract that creates synthetic exposure to traditional assets, specifically focusing on fine art and collectibles price exposure. Built on the Stacks blockchain using Clarity smart contract language, ArtVault enables users to mint synthetic tokens backed by STX collateral that track the price movements of real-world art and collectibles.

## Features

- **Synthetic Asset Creation**: Mint synthetic tokens (syn-art) that track the price of traditional art and collectibles
- **Collateralized Debt Positions (CDPs)**: Users deposit STX as collateral to mint synthetic assets
- **Oracle Price Feeds**: Authorized oracle operators can update asset prices to maintain accurate price tracking
- **Risk Management**: Built-in collateral ratio requirements (150%) and liquidation threshold (120%)
- **Emergency Controls**: Contract owner can implement emergency shutdown functionality
- **Multi-Asset Support**: Support for multiple art assets with individual price tracking
- **Debt Management**: Users can burn synthetic tokens to reduce debt and withdraw collateral

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 2, Epoch 2.5)
- **Token Type**: Fungible Token (syn-art)
- **Collateral Ratio**: 150% (15000 basis points)
- **Liquidation Ratio**: 120% (12000 basis points)
- **Basis Points**: 10000 (100%)

## Architecture

### Core Components

1. **Fungible Token**: `syn-art` - The synthetic asset token
2. **Asset Management**: Track multiple art assets with prices and metadata
3. **Position Management**: User collateral and debt tracking
4. **Oracle System**: Authorized price feed operators
5. **Collateral System**: STX-based collateralization

### Data Structures

- **Assets Map**: Stores asset information (price, last update, active status)
- **User Positions Map**: Tracks user collateral and debt amounts
- **Oracle Operators Map**: Manages authorized price feed operators

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks development tool
- Node.js and npm
- Stacks CLI (optional)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ArtVault
```

2. Navigate to the contract directory:
```bash
cd ArtVault_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Deploying the Contract

```bash
clarinet deployments generate --devnet
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Basic Operations

#### 1. Add a New Asset (Owner Only)
```clarity
(contract-call? .ArtVault add-asset "picasso-painting-001" u1000000)
```

#### 2. Set Oracle Operator (Owner Only)
```clarity
(contract-call? .ArtVault set-oracle-operator 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE true)
```

#### 3. Deposit Collateral
```clarity
(contract-call? .ArtVault deposit-collateral u1500000)
```

#### 4. Mint Synthetic Tokens
```clarity
(contract-call? .ArtVault mint-synthetic "picasso-painting-001" u100)
```

#### 5. Update Asset Price (Oracle Only)
```clarity
(contract-call? .ArtVault update-price "picasso-painting-001" u1100000)
```

#### 6. Burn Synthetic Tokens
```clarity
(contract-call? .ArtVault burn-synthetic u50)
```

#### 7. Withdraw Collateral
```clarity
(contract-call? .ArtVault withdraw-collateral u100000)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

| Function | Description | Access |
|----------|-------------|---------|
| `transfer-ownership` | Transfer contract ownership | Owner only |
| `add-asset` | Add new trackable asset | Owner only |
| `set-oracle-operator` | Authorize/deauthorize oracle operators | Owner only |
| `emergency-shutdown` | Activate emergency shutdown | Owner only |

#### Oracle Functions

| Function | Description | Access |
|----------|-------------|---------|
| `update-price` | Update asset price | Oracle operators/Owner |

#### User Functions

| Function | Description | Access |
|----------|-------------|---------|
| `deposit-collateral` | Deposit STX as collateral | Any user |
| `mint-synthetic` | Mint synthetic tokens against collateral | Any user |
| `burn-synthetic` | Burn synthetic tokens to reduce debt | Any user |
| `withdraw-collateral` | Withdraw STX collateral | Any user |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-asset` | Get asset information | Asset data or none |
| `get-user-position` | Get user's collateral and debt | Position data or none |
| `is-oracle-operator` | Check if user is oracle operator | Boolean |
| `get-balance` | Get user's synthetic token balance | uint |
| `get-total-supply` | Get total synthetic token supply | uint |
| `get-collateral-ratio` | Calculate user's collateral ratio | uint or none |
| `is-liquidatable` | Check if position can be liquidated | Boolean |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-OWNER-ONLY | Action restricted to contract owner |
| u101 | ERR-NOT-AUTHORIZED | User not authorized for action |
| u102 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u103 | ERR-INSUFFICIENT-COLLATERAL | Insufficient collateral for operation |
| u104 | ERR-ASSET-NOT-FOUND | Asset does not exist |
| u105 | ERR-PRICE-STALE | Asset price data is stale |
| u106 | ERR-LIQUIDATION-RATIO | Operation would breach liquidation ratio |
| u107 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |

## Deployment Guide

### Development Network (Devnet)

1. Configure Clarinet settings in `settings/Devnet.toml`
2. Generate deployment plan:
```bash
clarinet deployments generate --devnet
```
3. Apply deployment:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Testnet Deployment

1. Configure settings in `settings/Testnet.toml`
2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```
3. Deploy to testnet using Stacks CLI or deployment tools

### Mainnet Deployment

1. Configure production settings in `settings/Mainnet.toml`
2. Thoroughly test on testnet
3. Generate mainnet deployment plan
4. Deploy to mainnet with proper security precautions

## Security Notes

### Critical Security Features

1. **Collateral Requirements**: Minimum 150% collateralization ratio prevents undercollateralized positions
2. **Liquidation Protection**: 120% liquidation threshold protects the system from bad debt
3. **Owner Controls**: Critical functions restricted to contract owner
4. **Oracle Authorization**: Only authorized operators can update prices
5. **Emergency Shutdown**: Owner can halt operations in crisis situations

### Best Practices

- **Oracle Security**: Ensure oracle operators are trustworthy and use secure price feeds
- **Collateral Monitoring**: Users should monitor collateral ratios to avoid liquidation
- **Price Validation**: Implement price sanity checks and time-based validations
- **Key Management**: Secure private key storage for contract owner and oracles
- **Regular Audits**: Conduct security audits before mainnet deployment

### Known Limitations

1. **Price Oracle Dependency**: System relies on external price feeds for accuracy
2. **Centralized Oracle**: Current implementation uses authorized oracles (not decentralized)
3. **Emergency Powers**: Contract owner has significant control over system operations
4. **STX Collateral Only**: Limited to STX as collateral type
5. **No Liquidation Mechanism**: Contract tracks liquidatable positions but doesn't implement automatic liquidation

## Development

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for development
npm run test:watch
```

### Project Structure

```
ArtVault_contract/
├── contracts/
│   └── ArtVault.clar          # Main smart contract
├── tests/
│   └── ArtVault.test.ts       # Test suite
├── settings/
│   ├── Devnet.toml           # Development network config
│   ├── Testnet.toml          # Testnet configuration
│   └── Mainnet.toml          # Mainnet configuration
├── Clarinet.toml             # Clarinet project config
├── package.json              # Node.js dependencies
├── tsconfig.json             # TypeScript configuration
└── vitest.config.js          # Test configuration
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

ISC License

## Support

For questions, issues, or contributions, please refer to the project's issue tracker or contact the development team.