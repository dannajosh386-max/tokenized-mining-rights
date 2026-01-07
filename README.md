A blockchain-based system for managing mineral extraction rights and automated revenue distribution among stakeholders. This smart contract enables transparent ownership tracking, fractional rights management, and proportional profit sharing from mining operations.

## Overview

The Tokenized Mining Rights Registry provides a decentralized platform for recording and managing ownership stakes in mineral resources. Property owners can register mining sites, issue fractional ownership tokens, and automatically distribute revenue generated from extraction activities to all rights holders based on their ownership percentage.

## Core Features

### Property Registration
- Register mining sites with geographic coordinates and mineral type specifications
- Define total extractable resource estimates and operational parameters
- Set base royalty rates for extraction activities
- Transfer primary ownership with full administrative control

### Fractional Ownership
- Issue divisible ownership tokens representing stakes in mining rights
- Transfer partial ownership between participants
- Track individual holdings across multiple mining properties
- Calculate proportional revenue entitlements automatically

### Revenue Management
- Record extraction events with quantity and value metrics
- Distribute proceeds proportionally to all rights holders
- Maintain complete payment history for transparency
- Accumulate withdrawable balances for each stakeholder
- Support claim-based withdrawal system for earned revenue

### Operational Controls
- Activate and suspend mining operations
- Update resource depletion tracking
- Modify royalty rates as market conditions change
- Query property status and ownership structure
- Generate operational analytics and reports

## Technical Architecture

The contract maintains four primary data structures:
- **Properties Map**: Stores comprehensive mining site information including location, resources, ownership, and operational status
- **Rights Balances**: Tracks token holdings for each participant per property
- **Revenue Accounts**: Manages withdrawable balances earned from extraction activities
- **Extraction Log**: Records complete history of mining events and distributions

## Usage Scenarios

### For Property Owners
1. Register your mining site with geological data
2. Issue ownership tokens to investors or partners
3. Record extraction activities as they occur
4. Maintain operational oversight and control

### For Rights Holders
1. Acquire fractional ownership through token purchases
2. Receive automatic revenue distributions
3. Withdraw accumulated earnings at any time
4. Transfer ownership stakes to other parties

### For Operators
1. Submit extraction records to trigger distributions
2. Track remaining resources and depletion rates
3. Adjust operational parameters as needed
4. Monitor compliance and payment status

## Getting Started

```bash
# Verify contract syntax
clarinet check

# Run test suite
npm test

# Deploy to testnet
clarinet deploy --testnet
```

## Contract Constants

- `contract-owner`: Administrator with system-wide privileges
- `err-owner-only`: Authorization failure code (u100)
- `err-not-found`: Resource lookup failure (u101)
- `err-already-exists`: Duplicate entry prevention (u102)
- `err-insufficient-balance`: Transfer validation (u103)
- `err-inactive`: Operation prevented on suspended properties (u104)

## Security Considerations

- Only property owners can modify their site parameters
- Revenue distribution is atomic and guaranteed
- Ownership transfers require sufficient token balance
- All financial operations emit verifiable events
- Extraction records are immutable once recorded

## License

MIT
