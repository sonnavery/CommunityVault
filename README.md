# CommunityVault

CommunityVault is a decentralized finance (DeFi) lending protocol built on the Stacks blockchain that enables community-driven governance and collective risk management. Users can deposit STX tokens to earn yield, borrow against their collateral, and participate in protocol governance decisions.

## Features

### Core Lending Protocol
- **Deposit STX**: Users can deposit STX tokens to earn yield and gain voting power
- **Collateralized Borrowing**: Create loans by depositing STX as collateral (minimum 150% collateralization ratio)
- **Flexible Repayment**: Repay loans partially or in full to reclaim collateral
- **Automated Liquidation Threshold**: Loans become liquidatable at 120% collateralization ratio

### Community Governance
- **Voting Power**: Depositors receive voting power proportional to their deposits
- **Proposal System**: Community members can create governance proposals
- **Democratic Decision Making**: Vote on protocol parameters and risk management decisions
- **Transparent Execution**: Approved proposals are executed on-chain

### Risk Management
- **Over-collateralization**: Minimum 150% collateral ratio ensures protocol security
- **Liquidation Protection**: Clear liquidation thresholds protect lenders
- **Interest Rate Model**: Base 5% interest rate with community governance control
- **Protocol Fees**: Configurable protocol fee (default 0.5%) managed by governance

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Minimum Collateral Ratio**: 150%
- **Liquidation Threshold**: 120%
- **Base Interest Rate**: 5% (500 basis points)
- **Voting Period**: 1440 blocks (~24 hours)
- **Default Protocol Fee**: 0.5% (50 basis points)

## Installation

### Prerequisites
- [Clarinet CLI](https://github.com/hirosystems/clarinet) installed
- Node.js and npm for running tests

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CommunityVault
```

2. Navigate to the contract directory:
```bash
cd CommunityVault_contract
```

3. Install test dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Depositing STX

```clarity
;; Deposit 1000 STX to earn yield and gain voting power
(contract-call? .CommunityVault deposit u1000000000)
```

### Creating a Loan

```clarity
;; Create loan with 1500 STX collateral to borrow 1000 STX
(contract-call? .CommunityVault create-loan u1500000000 u1000000000)
```

### Repaying a Loan

```clarity
;; Repay 500 STX on loan ID 1
(contract-call? .CommunityVault repay-loan u1 u500000000)
```

### Creating a Governance Proposal

```clarity
;; Propose to change protocol fee to 0.75%
(contract-call? .CommunityVault create-proposal 
    "Adjust Protocol Fee"
    "Increase protocol fee to 0.75% to support development"
    "protocol-fee"
    u75)
```

### Voting on Proposals

```clarity
;; Vote in favor of proposal ID 1
(contract-call? .CommunityVault vote-on-proposal u1 true)
```

## Contract Functions

### Public Functions

#### `deposit (amount uint)`
Deposits STX tokens to earn yield and gain voting power.
- **Parameters**: `amount` - Amount of STX to deposit (in microSTX)
- **Returns**: `(response bool uint)`

#### `withdraw (amount uint)`
Withdraws deposited STX tokens (if not used as collateral).
- **Parameters**: `amount` - Amount of STX to withdraw (in microSTX)
- **Returns**: `(response bool uint)`

#### `create-loan (collateral-amount uint) (borrow-amount uint)`
Creates a new loan by depositing collateral.
- **Parameters**: 
  - `collateral-amount` - Amount of STX collateral (in microSTX)
  - `borrow-amount` - Amount of STX to borrow (in microSTX)
- **Returns**: `(response uint uint)` - Loan ID on success

#### `repay-loan (loan-id uint) (amount uint)`
Repays a loan partially or fully.
- **Parameters**: 
  - `loan-id` - ID of the loan to repay
  - `amount` - Amount to repay (in microSTX)
- **Returns**: `(response bool uint)`

#### `create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (parameter (string-ascii 50)) (new-value uint)`
Creates a governance proposal.
- **Parameters**: 
  - `title` - Proposal title
  - `description` - Detailed description
  - `parameter` - Parameter to change
  - `new-value` - Proposed new value
- **Returns**: `(response uint uint)` - Proposal ID on success

#### `vote-on-proposal (proposal-id uint) (support bool)`
Votes on a governance proposal.
- **Parameters**: 
  - `proposal-id` - ID of the proposal
  - `support` - True for support, false for opposition
- **Returns**: `(response bool uint)`

#### `execute-proposal (proposal-id uint)`
Executes a passed governance proposal.
- **Parameters**: `proposal-id` - ID of the proposal to execute
- **Returns**: `(response bool uint)`

### Read-Only Functions

#### `get-user-deposit (user principal)`
Returns the deposit amount for a user.

#### `get-user-voting-power (user principal)`
Returns the voting power for a user.

#### `get-loan (loan-id uint)`
Returns loan details for a given loan ID.

#### `get-proposal (proposal-id uint)`
Returns proposal details for a given proposal ID.

#### `get-protocol-stats ()`
Returns protocol statistics including total deposits, borrowed amounts, and utilization rate.

#### `get-loan-health (loan-id uint)`
Calculates the health ratio (collateralization ratio) for a loan.

#### `is-loan-liquidatable (loan-id uint)`
Checks if a loan is eligible for liquidation.

## Deployment Guide

### Testnet Deployment

1. Update the testnet configuration in `settings/Testnet.toml`:
```toml
[network]
name = "testnet"
node_rpc_address = "https://stacks-node-api.testnet.stacks.co"
```

2. Deploy the contract:
```bash
clarinet deployments apply --devnet
```

### Mainnet Deployment

1. Update the mainnet configuration in `settings/Mainnet.toml`
2. Ensure proper testing on testnet first
3. Deploy using:
```bash
clarinet deployments apply --mainnet
```

## Security Notes

### Smart Contract Security
- **Over-collateralization**: All loans require 150% minimum collateralization to protect lenders
- **Liquidation Mechanism**: Built-in liquidation threshold at 120% prevents bad debt
- **Access Control**: Functions include proper authorization checks
- **Input Validation**: All user inputs are validated for security

### Governance Security
- **Voting Power Requirements**: Only depositors can create proposals and vote
- **Time Locks**: Voting periods provide time for community review
- **Transparent Execution**: All governance actions are executed on-chain

### Risk Considerations
- **Smart Contract Risk**: Code should be audited before mainnet deployment
- **Liquidation Risk**: Borrowers must monitor collateral ratios to avoid liquidation
- **Governance Risk**: Protocol parameters can be changed through community governance
- **Market Risk**: STX price volatility affects collateral values

### Best Practices
1. Always test on testnet before mainnet deployment
2. Monitor loan health ratios regularly
3. Participate in governance to influence protocol direction
4. Keep collateral ratios well above minimum requirements
5. Understand liquidation mechanics before borrowing

## Development

### Running Tests
```bash
npm test
```

### Test Coverage
```bash
npm run test:report
```

### Watch Mode (for development)
```bash
npm run test:watch
```

### Project Structure
```
CommunityVault_contract/
├── contracts/
│   └── CommunityVault.clar       # Main contract
├── tests/
│   └── CommunityVault.test.ts    # Test suite
├── settings/
│   ├── Devnet.toml              # Development settings
│   ├── Testnet.toml             # Testnet settings
│   └── Mainnet.toml             # Mainnet settings
├── Clarinet.toml                # Project configuration
└── package.json                 # Dependencies and scripts
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the ISC License.

## Disclaimer

This is experimental DeFi software. Use at your own risk. The protocol has not been audited and may contain bugs or vulnerabilities. Never invest more than you can afford to lose.