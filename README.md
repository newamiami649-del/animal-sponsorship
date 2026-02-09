A blockchain-based sponsorship system enabling transparent donations to shelter animals with verifiable fund allocation and spending records.

## Overview

This platform connects donors with shelter animals through cryptocurrency-powered sponsorships. Every transaction is recorded on-chain, providing complete transparency for how funds are allocated and spent on animal care.

## Core Features

### Sponsorship Management
- Create sponsorship campaigns for individual shelter animals
- Track active, paused, and completed sponsorships
- Record animal details including species, age, and medical status
- Set funding goals and monitor progress

### Transparent Donations
- Direct cryptocurrency contributions to specific animals
- Real-time tracking of donation amounts and donors
- Milestone-based funding with goal tracking
- Public donation ledger for full transparency

### Fund Allocation
- Designated spending categories (medical, food, supplies, shelter)
- Shelter-authorized expense recording
- Itemized spending history per animal
- Remaining balance tracking

### Donor Recognition
- Track individual donor contributions
- Lifetime giving statistics
- Multi-animal sponsorship support
- Donor achievement milestones

## Technical Architecture

### Data Structures
- **Animals**: Profile data, funding goals, current status
- **Sponsorships**: Donation records, donor information, timestamps
- **Expenses**: Spending records with categories and descriptions
- **Shelters**: Authorized organization registry

### Access Controls
- Contract owner for system administration
- Authorized shelters for expense recording
- Public donation and query functions
- Protected administrative functions

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the project
cd animal-sponsorship

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Contract Functions

### Public Functions
- `create-animal-profile`: Register a new shelter animal
- `sponsor-animal`: Contribute funds to an animal's care
- `record-expense`: Log authorized spending (shelter-only)
- `update-animal-status`: Modify animal profile information
- `register-shelter`: Add authorized shelter organizations

### Read-Only Functions
- `get-animal-details`: Retrieve animal profile and funding data
- `get-total-donations`: Calculate total contributions for an animal
- `get-donor-contributions`: Track individual donor giving history
- `get-expense-history`: View spending records by category
- `get-remaining-funds`: Check available balance per animal

## Use Cases

1. **Shelter Registration**: Authorized organizations register and receive spending privileges
2. **Animal Onboarding**: Shelters create profiles for animals needing sponsorship
3. **Community Donations**: Donors browse animals and contribute cryptocurrency
4. **Transparent Spending**: Shelters record expenses with itemized descriptions
5. **Impact Tracking**: Donors monitor exactly how their contributions help animals

## Security Features

- Principal-based authentication for shelters
- Owner-only administrative controls
- Immutable spending records
- Balance validation before expense recording
- Status checks preventing double-spending

## Future Enhancements

- Adoption finalization with bonus distributions
- Recurring sponsorship subscriptions
- Multi-signature expense approvals
- Integration with adoption databases
- Donor reward tokens

## License

MIT License - Open source animal welfare initiative
