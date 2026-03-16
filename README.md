## Overview

RefugeDAO is a decentralized autonomous organization (DAO) built on Stacks blockchain that provides verified support funding for refugees. The platform enables transparent, accountable distribution of assistance funds to verified refugees through a community-governed system.

## Features

### Core Functionality
- **Refugee Registration & Verification**: Secure registration system with multi-tier verification status
- **Assistance Proposals**: Refugees can submit funding proposals with detailed documentation
- **Community Voting**: DAO members vote on assistance proposals using weighted governance tokens
- **Direct Fund Distribution**: Approved funds are distributed directly to verified refugees
- **Transparency & Accountability**: All transactions and votes are recorded on-chain
- **Emergency Fast-Track**: Critical assistance requests can be fast-tracked through emergency protocols

### Key Components
1. **Verification System**: Three-tier verification (Unverified, Pending, Verified) managed by authorized verifiers
2. **Proposal Management**: Create, vote on, and execute assistance proposals
3. **Governance Token**: DAO members hold tokens that grant voting rights
4. **Treasury Management**: Secure fund management with multi-signature-like approval process
5. **Donation System**: Accept donations from supporters to fund refugee assistance

## Technical Details

### Smart Contract: `refugedao-core.clar`

**Data Structures**:
- Refugee profiles with verification status
- Assistance proposals with voting mechanisms
- DAO member registry with governance tokens
- Treasury balance tracking
- Verifier authorization system

**Key Functions**:
- `register-refugee`: Register as a refugee seeking assistance
- `submit-proposal`: Submit funding request proposal
- `vote-on-proposal`: Cast vote on active proposals
- `execute-proposal`: Execute approved proposals and distribute funds
- `donate-to-treasury`: Contribute funds to the DAO treasury
- `update-verification-status`: Verifiers can update refugee verification status

**Security Features**:
- Role-based access control (admin, verifiers, members)
- Voting thresholds to prevent manipulation
- Time-locked proposal execution
- Verification requirements for fund recipients

## Project Structure

```
refugedao/
├── contracts/
│   └── refugedao-core.clar
├── tests/
│   └── refugedao-core.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Installation & Setup

1. **Prerequisites**:
   - Clarinet CLI installed
   - Node.js and npm (for testing)

2. **Clone and Setup**:
   ```bash
   cd refugedao
   clarinet check
   ```

3. **Run Tests**:
   ```bash
   npm test
   ```

## Usage

### For Refugees
1. Register on the platform using `register-refugee`
2. Wait for verification from authorized verifiers
3. Once verified, submit assistance proposals with `submit-proposal`
4. If proposal is approved, receive funds automatically

### For DAO Members
1. Acquire governance tokens
2. Review active proposals
3. Vote on proposals using `vote-on-proposal`
4. Proposals that meet quorum and approval thresholds are automatically executable

### For Donors
1. Contribute to treasury using `donate-to-treasury`
2. Track how funds are distributed through on-chain records

### For Administrators
1. Authorize verifiers using `add-verifier`
2. Monitor treasury and proposal activities
3. Manage emergency situations

## Governance Parameters

- **Quorum**: 30% of total governance tokens must participate
- **Approval Threshold**: 60% of votes must be in favor
- **Voting Period**: 1000 blocks (~7 days)
- **Verification Requirement**: Only verified refugees can receive funds
- **Emergency Fast-Track**: Available for critical situations

## Security Considerations

- All verification status changes are logged
- Only authorized verifiers can update refugee verification
- Proposals require community consensus before execution
- Treasury withdrawals only through approved proposals
- Contract owner can manage critical functions

## Contributing

RefugeDAO is built to serve refugees globally. Contributions to improve the platform are welcome.

## License

MIT License

## Contact & Support

For questions, verification issues, or technical support, please open an issue in the repository.

---

**Built with Clarity on Stacks Blockchain**
