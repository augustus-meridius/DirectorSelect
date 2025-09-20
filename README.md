# DirectorSelect

DirectorSelect is a secure platform for board governance and executive compensation approval built on the Stacks blockchain using Clarity smart contracts.

## Description

DirectorSelect provides a decentralized governance framework that enables board members to manage proposals, vote on corporate decisions, and approve executive compensation packages in a transparent and auditable manner. The platform ensures proper quorum requirements and maintains comprehensive voting records on-chain.

## Features

- **Board Member Management**: Add and remove board members with configurable voting power
- **Proposal System**: Create and manage three types of proposals:
  - Compensation proposals for executive pay approval
  - Governance proposals for organizational changes
  - Board change proposals for membership modifications
- **Secure Voting**: Weighted voting system with anti-double-voting protection
- **Quorum Management**: Configurable minimum quorum requirements for proposal validity
- **Automatic Finalization**: Proposals automatically expire or get finalized based on voting outcomes
- **Compensation Tracking**: Built-in tracking of approved compensation packages and payment status
- **Transparent Records**: All votes and decisions permanently recorded on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Epoch**: 2.5
- **Contract Version**: 1.0.0
- **Testing Framework**: Vitest with Clarinet SDK

## Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- Node.js (v16 or higher)
- npm or yarn package manager

## Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd DirectorSelect
```

2. Navigate to the contract directory:
```bash
cd DirectorSelect_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation by running tests:
```bash
npm test
```

## Usage Examples

### Adding Board Members

```clarity
;; Add a new board member with voting power of 1
(contract-call? .DirectorSelect add-board-member 'SP1ABC123... u1)
```

### Creating a Compensation Proposal

```clarity
;; Create an executive compensation proposal
(contract-call? .DirectorSelect create-proposal
    "CEO Compensation 2024"
    "Proposal to approve CEO compensation package for fiscal year 2024"
    u1  ;; PROPOSAL_TYPE_COMPENSATION
    (some u1000000)  ;; Amount in microSTX
    (some 'SP1EXEC123...))  ;; Executive principal
```

### Voting on Proposals

```clarity
;; Vote in favor of proposal #1
(contract-call? .DirectorSelect vote-on-proposal u1 true)

;; Vote against proposal #1
(contract-call? .DirectorSelect vote-on-proposal u1 false)
```

### Finalizing Proposals

```clarity
;; Finalize proposal when voting period ends or quorum is reached
(contract-call? .DirectorSelect finalize-proposal u1)
```

## Contract Functions Documentation

### Public Functions

#### Board Management
- `add-board-member(member: principal, voting-power: uint)` - Add a new board member (owner only)
- `remove-board-member(member: principal)` - Remove a board member (owner only)

#### Proposal Management
- `create-proposal(title, description, proposal-type, amount, recipient)` - Create a new proposal
- `vote-on-proposal(proposal-id: uint, vote-for: bool)` - Cast a vote on a proposal
- `finalize-proposal(proposal-id: uint)` - Finalize a proposal after voting period

#### Compensation Management
- `mark-compensation-paid(proposal-id: uint)` - Mark compensation as paid (owner only)

#### Governance Settings
- `update-minimum-quorum(new-quorum: uint)` - Update quorum requirements (owner only)
- `update-voting-period(new-period: uint)` - Update voting period duration (owner only)

### Read-Only Functions

- `get-board-member(member: principal)` - Get board member information
- `get-proposal(proposal-id: uint)` - Get proposal details
- `get-vote(proposal-id: uint, voter: principal)` - Get specific vote information
- `get-compensation-approval(proposal-id: uint)` - Get compensation approval details
- `get-proposal-counter()` - Get current proposal counter
- `get-minimum-quorum()` - Get current quorum requirement
- `get-voting-period()` - Get current voting period
- `is-board-member(member: principal)` - Check if address is an active board member
- `get-total-votes(proposal-id: uint)` - Get total votes cast for a proposal

### Constants

#### Error Codes
- `ERR_UNAUTHORIZED (u100)` - Caller not authorized
- `ERR_NOT_BOARD_MEMBER (u101)` - Caller is not a board member
- `ERR_PROPOSAL_NOT_FOUND (u102)` - Proposal does not exist
- `ERR_PROPOSAL_EXPIRED (u103)` - Proposal voting period has ended
- `ERR_ALREADY_VOTED (u104)` - Member has already voted on this proposal
- `ERR_PROPOSAL_NOT_ACTIVE (u105)` - Proposal is not in active status
- `ERR_INSUFFICIENT_VOTES (u106)` - Not enough votes to finalize proposal
- `ERR_MEMBER_ALREADY_EXISTS (u107)` - Board member already exists
- `ERR_MEMBER_NOT_FOUND (u108)` - Board member not found

#### Proposal Types
- `PROPOSAL_TYPE_COMPENSATION (u1)` - Executive compensation proposals
- `PROPOSAL_TYPE_GOVERNANCE (u2)` - Governance and policy proposals
- `PROPOSAL_TYPE_BOARD_CHANGE (u3)` - Board membership change proposals

#### Proposal Status
- `PROPOSAL_ACTIVE (u1)` - Proposal is open for voting
- `PROPOSAL_PASSED (u2)` - Proposal has been approved
- `PROPOSAL_REJECTED (u3)` - Proposal has been rejected
- `PROPOSAL_EXPIRED (u4)` - Proposal voting period expired

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .DirectorSelect add-board-member tx-sender u1)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deploy --network testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deploy --network mainnet
```

## Testing

Run the test suite:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## Security Notes

### Access Control
- Contract owner has exclusive rights to add/remove board members and update governance settings
- Only active board members can create proposals and vote
- Each member can only vote once per proposal

### Governance Safeguards
- Minimum quorum requirements prevent decisions with insufficient participation
- Voting periods have defined expiration to ensure timely decision-making
- All votes and proposals are permanently recorded on-chain for transparency

### Best Practices
- Regularly review board member list and voting powers
- Set appropriate quorum levels based on board size
- Monitor proposal expiration periods to ensure adequate voting time
- Implement multi-signature requirements for critical owner functions in production

### Considerations
- The contract owner has significant privileges and should be secured appropriately
- Consider implementing timelock mechanisms for critical governance changes
- Regular security audits are recommended before mainnet deployment
- Monitor gas costs for large-scale voting operations

## License

This project is licensed under the ISC License.

## Contributing

Please read the contributing guidelines and submit pull requests for any improvements.

## Support

For technical support and questions, please open an issue in the project repository.