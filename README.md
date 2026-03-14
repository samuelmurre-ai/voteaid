
## Overview

VoteAid creates a transparent and democratic system where community members can:
- Submit relief proposals describing specific community needs
- Vote on proposals using a weighted voting mechanism
- Track approved proposals through their funding lifecycle
- Ensure accountability through on-chain transparency

## Core Features

### Proposal Management
- Submit detailed relief proposals with funding requirements
- Track proposal status (pending, active, approved, rejected, completed)
- Automatic proposal lifecycle management

### Democratic Voting System
- One-address-one-vote mechanism
- Weighted voting based on proposal priority
- Vote tallying with configurable approval thresholds
- Prevention of duplicate voting

### Treasury Management
- Transparent fund allocation
- Automatic disbursement upon proposal approval
- Contribution tracking from donors
- Real-time treasury balance monitoring

### Governance Controls
- Admin oversight for critical operations
- Proposal activation windows
- Configurable voting periods
- Emergency pause functionality

## Technical Architecture

Built entirely in Clarity, VoteAid leverages:
- Map-based data structures for efficient storage
- Event emission for off-chain indexing
- Principal-based access control
- Atomic transaction guarantees

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
cd voteaid
clarinet check
npm install
```

### Running Tests

```bash
clarinet test
```

### Deployment

Configure your deployment settings in `settings/Devnet.toml`, `settings/Testnet.toml`, or `settings/Mainnet.toml` depending on your target network.

## Contract Functions

### Public Functions
- `initialize`: Set up the DAO with initial parameters
- `submit-proposal`: Create a new relief proposal
- `activate-proposal`: Make a proposal available for voting
- `cast-vote`: Vote on an active proposal
- `finalize-proposal`: Complete voting and determine outcome
- `disburse-funds`: Transfer approved funding to proposer
- `contribute-to-treasury`: Add funds to the DAO treasury
- `mark-proposal-completed`: Update status after work completion

### Read-Only Functions
- `get-proposal`: Retrieve proposal details
- `get-vote-record`: Check if an address has voted
- `get-proposal-votes`: Get current vote count
- `get-treasury-balance`: Check available funds
- `get-proposal-status`: Query proposal state
- `get-voting-power`: Calculate an address's voting weight

## Security Considerations

- Admin functions are restricted to contract deployer
- Voting is limited to one vote per address per proposal
- Funds can only be disbursed to approved proposals
- All state transitions are validated and reversible

## Contributing

VoteAid is designed for community governance. Contributions and improvements are welcome through standard governance processes.

## License

This project is open source and available for community use and modification.
