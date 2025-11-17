# SatsBoost 

**Automated Yield Aggregator for the Stacks Ecosystem**

SatsBoost automatically optimizes your STX holdings across multiple DeFi protocols to maximize yield while minimizing risk. Built with Clarity smart contracts on Stacks, leveraging Bitcoin's security.

## Features

- **Automated Yield Optimization**: Automatically allocates funds to the highest-yielding protocols
- **Share-Based System**: Receive shares representing your stake in the aggregated pool
- **Multi-Protocol Support**: Integrates with multiple DeFi protocols on Stacks
- **Risk Management**: Protocols are scored by risk level for informed allocation
- **Low Fees**: 0.5% management fee (configurable)
- **Transparent**: All operations on-chain and verifiable

##  Architecture

SatsBoost uses a vault-based architecture where:

1. Users deposit STX and receive shares
2. Shares represent proportional ownership of the total pool
3. Contract owner (future DAO) allocates funds to whitelisted protocols
4. Rebalancing occurs to optimize yields
5. Users can withdraw at any time based on their share value

##  Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js v16+ (for testing)
- Stacks wallet for deployment

##  Getting Started

### Installation

```bash
# Clone the repository
git clone https://github.com/goodluck83/SatsBoost.git
cd satsboost

# Install Clarinet (if not already installed)
# macOS
brew install clarinet

# Or download from: https://github.com/hirosystems/clarinet/releases
```

### Project Structure

```
satsboost/
├── contracts/
│   └── satsboost.clar          # Main yield aggregator contract
├── tests/
│   └── satsboost_test.ts       # Contract tests
├── settings/
│   └── Devnet.toml             # Network configuration
├── Clarinet.toml               # Project configuration
└── README.md
```

##  Contract Functions

### User Functions

#### `deposit`
Deposit STX into the yield aggregator
```clarity
(contract-call? .satsboost deposit u1000000) ;; Deposit 1 STX (in microSTX)
```

#### `withdraw`
Withdraw STX by burning shares
```clarity
(contract-call? .satsboost withdraw u500) ;; Withdraw by burning 500 shares
```

### Read-Only Functions

#### `get-user-balance`
Get user's deposited balance
```clarity
(contract-call? .satsboost get-user-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### `get-total-value-locked`
Get total value locked in the protocol
```clarity
(contract-call? .satsboost get-total-value-locked)
```

#### `calculate-share-value`
Calculate STX value of shares
```clarity
(contract-call? .satsboost calculate-share-value u1000)
```

### Admin Functions (Owner Only)

#### `add-protocol`
Add a new yield protocol to the registry
```clarity
(contract-call? .satsboost add-protocol "ALEX" u1200 u5)
;; name: "ALEX", apy: 12% (in basis points), risk-score: 5/10
```

#### `allocate-to-protocol`
Allocate funds to a specific protocol
```clarity
(contract-call? .satsboost allocate-to-protocol u1 u5000000)
```

#### `update-protocol-apy`
Update protocol APY
```clarity
(contract-call? .satsboost update-protocol-apy u1 u1500)
```

##  Security Considerations

- Contract owner has significant privileges (intended for future DAO governance)
- Protocol whitelisting prevents unauthorized protocol access
- Share-based accounting prevents deposit/withdrawal exploits
- Management fees capped at 5%
- All protocol allocations are on-chain and transparent

##  Roadmap

- [ ] v1.0: Core deposit/withdrawal functionality
- [ ] v1.1: Multi-protocol integration (ALEX, Arkadiko, Velar)
- [ ] v1.2: Automated rebalancing based on APY
- [ ] v2.0: DAO governance for protocol management
- [ ] v2.1: Advanced strategies (risk-adjusted allocation)
- [ ] v3.0: Cross-chain yield aggregation