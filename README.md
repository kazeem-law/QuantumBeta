# QuantumBeta

Quantum computing sector exposure through synthetic asset primitives

## Overview

QuantumBeta is a decentralized synthetic asset protocol built on the Stacks blockchain that enables users to gain exposure to the quantum computing sector through collateralized synthetic assets. The protocol implements dynamic pricing mechanisms, risk management systems, and automated liquidation to maintain system solvency.

## Features

- **Synthetic Asset Minting**: Create quantum-beta tokens backed by STX collateral
- **Over-Collateralization**: 150% collateralization ratio ensures system stability
- **Dynamic Pricing**: Oracle-based price feed system for quantum sector valuation
- **Liquidation Mechanism**: Automated liquidation of undercollateralized positions at 120% threshold
- **Collateral Management**: Deposit and withdraw STX collateral with safety checks
- **Protocol Fees**: Configurable fee structure (default 0.5%) on synthetic minting
- **Oracle Authorization**: Multi-oracle support for decentralized price updates
- **Position Tracking**: Comprehensive user position and balance management

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0

### Key Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Collateral Ratio | 150% (15000 basis points) | Minimum collateral required to mint synthetics |
| Liquidation Threshold | 120% (12000 basis points) | Ratio below which positions can be liquidated |
| Protocol Fee Rate | 0.5% (50 basis points) | Fee charged on synthetic minting |
| Price Update Interval | 144 blocks (~24 hours) | Maximum staleness for price data |
| Liquidator Reward | 10% | Percentage of collateral awarded to liquidator |

### Token Information

- **Token Name**: quantum-beta
- **Token Type**: Fungible Token (SIP-010 compatible)
- **Decimals**: Inherits from STX precision
- **Price Format**: 8 decimals (micro-STX)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Stacks wallet for mainnet/testnet deployment
- Node.js and npm (for testing utilities)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/QuantumBeta.git
cd QuantumBeta
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Other platforms - see https://github.com/hirosystems/clarinet
```

3. Verify installation:
```bash
clarinet --version
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialize the Protocol

The contract owner must initialize the protocol with an initial quantum sector price:

```clarity
;; Initialize with price of 100 STX (in micro-STX)
(contract-call? .QuantumBeta initialize u100000000)
```

### Add Oracle Authorization

Authorize price oracle addresses:

```clarity
;; Add oracle
(contract-call? .QuantumBeta add-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Deposit Collateral

Users must first deposit STX as collateral:

```clarity
;; Deposit 1000 STX (in micro-STX)
(contract-call? .QuantumBeta deposit-collateral u1000000000)
```

### Mint Synthetic Assets

Mint quantum-beta tokens against deposited collateral:

```clarity
;; Mint 100 quantum-beta tokens
;; Requires 150 STX worth of collateral at current price
(contract-call? .QuantumBeta mint-synthetic u100000000)
```

### Burn Synthetic Assets

Reduce position by burning synthetic tokens:

```clarity
;; Burn 50 quantum-beta tokens
(contract-call? .QuantumBeta burn-synthetic u50000000)
```

### Withdraw Collateral

Withdraw excess collateral (maintaining minimum ratio):

```clarity
;; Withdraw 100 STX
(contract-call? .QuantumBeta withdraw-collateral u100000000)
```

### Update Price (Oracle Only)

Authorized oracles update the quantum sector price:

```clarity
;; Update price to 120 STX
(contract-call? .QuantumBeta update-price u120000000)
```

### Liquidate Undercollateralized Position

Anyone can liquidate positions below the 120% threshold:

```clarity
;; Liquidate user's position
(contract-call? .QuantumBeta liquidate-position 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**`initialize`**
```clarity
(define-public (initialize (initial-price uint)))
```
Initializes the contract with starting price. Can only be called once by contract owner.

**`add-oracle`**
```clarity
(define-public (add-oracle (oracle principal)))
```
Authorizes an oracle address to update prices. Owner only.

**`remove-oracle`**
```clarity
(define-public (remove-oracle (oracle principal)))
```
Removes oracle authorization. Owner only.

**`update-fee-rate`**
```clarity
(define-public (update-fee-rate (new-rate uint)))
```
Updates protocol fee rate (max 10%). Owner only.

#### Oracle Functions

**`update-price`**
```clarity
(define-public (update-price (new-price uint)))
```
Updates quantum sector price. Authorized oracles only.

#### User Functions

**`deposit-collateral`**
```clarity
(define-public (deposit-collateral (amount uint)))
```
Deposits STX as collateral into the protocol.

**`withdraw-collateral`**
```clarity
(define-public (withdraw-collateral (amount uint)))
```
Withdraws STX collateral while maintaining minimum collateralization ratio.

**`mint-synthetic`**
```clarity
(define-public (mint-synthetic (amount uint)))
```
Mints synthetic quantum-beta tokens against deposited collateral. Charges protocol fee.

**`burn-synthetic`**
```clarity
(define-public (burn-synthetic (amount uint)))
```
Burns synthetic tokens to reduce user's minted position.

**`liquidate-position`**
```clarity
(define-public (liquidate-position (user principal)))
```
Liquidates undercollateralized position, rewarding liquidator with 10% of collateral.

### Read-Only Functions

**`get-quantum-price`**
```clarity
(define-read-only (get-quantum-price))
```
Returns current quantum sector price.

**`get-price-last-updated`**
```clarity
(define-read-only (get-price-last-updated))
```
Returns block height of last price update.

**`is-price-stale`**
```clarity
(define-read-only (is-price-stale))
```
Checks if price data is older than update interval.

**`get-user-position`**
```clarity
(define-read-only (get-user-position (user principal)))
```
Returns user's position details (collateral, synthetic-minted, last-interaction-block).

**`get-collateral-balance`**
```clarity
(define-read-only (get-collateral-balance (user principal)))
```
Returns user's deposited collateral amount.

**`get-collateralization-ratio`**
```clarity
(define-read-only (get-collateralization-ratio (user principal)))
```
Calculates user's current collateralization ratio.

**`is-liquidatable`**
```clarity
(define-read-only (is-liquidatable (user principal)))
```
Checks if user's position is below liquidation threshold.

**`get-protocol-stats`**
```clarity
(define-read-only (get-protocol-stats))
```
Returns protocol-wide statistics (total collateral, total minted, price, fee rate).

**`is-authorized-oracle`**
```clarity
(define-read-only (is-authorized-oracle (oracle principal)))
```
Checks if address is an authorized oracle.

**`get-synthetic-balance`**
```clarity
(define-read-only (get-synthetic-balance (user principal)))
```
Returns user's quantum-beta token balance.

**`get-required-collateral`**
```clarity
(define-read-only (get-required-collateral (synthetic-amount uint)))
```
Calculates required collateral for a given synthetic amount.

**`get-protocol-fees`**
```clarity
(define-read-only (get-protocol-fees (user principal)))
```
Returns total protocol fees collected from user.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner |
| u101 | err-insufficient-collateral | Insufficient collateral for operation |
| u102 | err-position-not-found | User position does not exist |
| u103 | err-invalid-amount | Amount must be greater than zero |
| u104 | err-price-too-old | Price data is stale |
| u105 | err-oracle-not-authorized | Sender is not authorized oracle |
| u106 | err-insufficient-balance | Insufficient balance for operation |
| u107 | err-liquidation-threshold-not-met | Position is not liquidatable |
| u108 | err-position-already-exists | Position already exists for user |
| u109 | - | Contract already initialized |

## Deployment Guide

### Testnet Deployment

1. Configure your Clarinet.toml:
```toml
[project]
name = "QuantumBeta"
requirements = []

[contracts.QuantumBeta]
path = "QuantumBeta_contract/contracts/QuantumBeta.clar"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Initialize the contract:
```bash
# Use Stacks CLI or Hiro Wallet to call initialize function
```

### Mainnet Deployment

1. Test thoroughly on testnet
2. Audit the contract code
3. Generate mainnet deployment:
```bash
clarinet deployments generate --mainnet
```

4. Review deployment plan
5. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

6. Initialize with appropriate starting price
7. Add trusted oracle addresses
8. Monitor contract activity

## Security Notes

### Architecture Security

- **Over-Collateralization**: 150% ratio provides buffer against price volatility
- **Liquidation Mechanism**: Automated liquidation at 120% prevents system insolvency
- **Oracle Authorization**: Only whitelisted addresses can update prices
- **Immutable Owner**: Contract owner is set at deployment and cannot be changed
- **Balance Checks**: All operations validate sufficient balances before execution

### Operational Considerations

1. **Oracle Reliability**: Price accuracy depends on oracle integrity. Use multiple trusted oracles.
2. **Price Staleness**: Monitor price update frequency. Stale prices may enable exploitation.
3. **Liquidation Timing**: Rapid price movements may cause cascading liquidations.
4. **Fee Management**: Protocol fees should be monitored and adjusted based on market conditions.
5. **Collateral Withdrawal**: Users must maintain minimum ratio when withdrawing.

### Known Limitations

- No built-in price averaging or TWAP (Time-Weighted Average Price)
- Single oracle can update price (consider multi-oracle consensus)
- No pause mechanism for emergency situations
- Liquidation rewards are fixed at 10%
- No insurance fund for extreme market conditions

### Audit Recommendations

Before mainnet deployment, consider:

- Formal verification of collateral ratio calculations
- Economic modeling of liquidation scenarios
- Oracle manipulation attack vectors
- Front-running protection analysis
- Gas optimization review
- Emergency response procedures

### Best Practices for Users

1. **Monitor Collateralization**: Regularly check your ratio to avoid liquidation
2. **Price Awareness**: Understand quantum sector price volatility
3. **Gradual Withdrawals**: Don't withdraw collateral close to minimum ratio
4. **Fee Consideration**: Account for protocol fees when minting
5. **Position Management**: Maintain buffer above liquidation threshold

## Development

### Project Structure

```
QuantumBeta/
├── QuantumBeta_contract/
│   └── contracts/
│       └── QuantumBeta.clar
├── tests/
│   └── (test files)
├── deployments/
│   └── (deployment configs)
└── README.md
```

### Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

### Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is released under the MIT License. See LICENSE file for details.

## Disclaimer

This software is provided "as is" without warranty of any kind. Use at your own risk. Synthetic assets involve significant financial risk. Users should understand the mechanics of collateralized debt positions before participating. This is experimental software and has not been audited. Do not use in production without proper security review.

## Contact and Support

- GitHub Issues: Report bugs and request features
- Documentation: See contract comments for detailed function documentation
- Community: Join Stacks community channels for support

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Inspired by synthetic asset protocols in the DeFi ecosystem.
