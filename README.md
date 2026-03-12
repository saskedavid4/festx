## Overview

FestX provides festival organizers with a secure, transparent ticketing infrastructure. Each ticket is represented as a unique digital asset on the blockchain, making it impossible to forge or duplicate. The system handles ticket creation, transfers, validation, refunds, and secondary market controls.

## Core Features

### Ticket Management
- **Unique Ticket Minting**: Organizers create tickets with specific event details, pricing, and supply limits
- **Anti-Counterfeit**: Each ticket has a unique on-chain identifier that cannot be replicated
- **Ownership Verification**: Instant verification of ticket authenticity and ownership

### Access Control
- **Role-Based Permissions**: Festival organizers have exclusive rights to create and manage events
- **Gate Validation**: Security staff can verify tickets at entry points without central database access
- **Transfer Management**: Control over whether tickets can be transferred or resold

### Secondary Market
- **Price Caps**: Prevent scalping by enforcing maximum resale prices
- **Transfer Tracking**: Complete history of ticket ownership changes
- **Royalty System**: Original organizers receive a percentage on resales

### Refund Mechanism
- **Conditional Refunds**: Automated refund processing based on predefined rules
- **Partial Refunds**: Support for tiered refund amounts based on timing
- **Event Cancellation**: Mass refund capability for cancelled events

## Technical Architecture

### Smart Contract Functions

**Administrative Functions**
- `create-event`: Initialize a new festival with parameters (name, date, capacity, pricing)
- `add-organizer`: Grant event management permissions to addresses
- `toggle-transfers`: Enable or disable secondary market for specific events

**Ticket Operations**
- `mint-ticket`: Purchase tickets directly from the primary sale
- `transfer-ticket`: Move ticket ownership between addresses
- `validate-ticket`: Mark a ticket as used for event entry
- `request-refund`: Process refunds according to event policies

**Query Functions**
- `get-event-details`: Retrieve comprehensive event information
- `get-ticket-info`: View specific ticket data including ownership and status
- `check-ownership`: Verify if an address owns a particular ticket
- `get-available-tickets`: Count remaining tickets for sale

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet configured
- Node.js environment

### Installation

```bash
# Clone the repository
cd festx

# Check contract syntax
clarinet check

# Run test suite
clarinet test
```

### Contract Deployment

```bash
# Test on Devnet
clarinet integrate

# Deploy to Testnet
clarinet deploy --testnet

# Deploy to Mainnet
clarinet deploy --mainnet
```

## Usage Examples

### Creating a Festival Event

```clarity
(contract-call? .festx-ticketing create-event 
  "Summer Music Fest 2024" 
  u1000 
  u50000000 
  u1672531200)
```

### Purchasing a Ticket

```clarity
(contract-call? .festx-ticketing mint-ticket u1)
```

### Transferring a Ticket

```clarity
(contract-call? .festx-ticketing transfer-ticket u42 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Validating at Entry

```clarity
(contract-call? .festx-ticketing validate-ticket u42)
```

## Security Features

- **Immutable Records**: All ticket transactions permanently recorded on-chain
- **No Central Point of Failure**: Decentralized verification doesn't rely on company servers
- **Cryptographic Proof**: Mathematical guarantee of ticket authenticity
- **Transparent History**: Complete audit trail for compliance and dispute resolution

## Benefits

**For Organizers**
- Eliminate revenue loss from counterfeits
- Collect royalties on resales
- Real-time attendance analytics
- Reduced operational costs

**For Attendees**
- Guaranteed authentic tickets
- Safe peer-to-peer transfers
- Protection from scalpers
- Easy refund processing

**For Venues**
- Faster entry validation
- Reduced security staffing needs
- Improved crowd management
- Enhanced safety protocols

## Project Structure

```
festx/
├── contracts/
│   └── festx-ticketing.clar
├── tests/
│   └── festx-ticketing.test.ts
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

## License

MIT License - See LICENSE file for details

## Contributing

Contributions welcome. Please submit pull requests with comprehensive test coverage.

## Support

For issues or questions, open a GitHub issue or contact the development team.
