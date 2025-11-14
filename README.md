
A blockchain-based system for tracking hospital equipment donations with verifiable NFT certificates on the Stacks blockchain.

## Overview

This smart contract provides a transparent and immutable registry for medical equipment donations to hospitals and healthcare facilities. Each piece of donated equipment receives a unique NFT certificate that contains metadata about the equipment, donor, recipient, and verification status.

## Core Features

### Equipment Registration
- Register medical equipment with detailed specifications
- Assign unique NFT certificates to each equipment piece
- Record donor and recipient information
- Track equipment status and location

### Donation Tracking
- Complete donation history for each equipment item
- Verification workflow for equipment condition
- Transfer management between facilities
- Audit trail for compliance purposes

### NFT Certificates
- Unique digital certificates for each equipment piece
- Immutable proof of donation and ownership
- Metadata includes equipment type, serial number, value
- Transferable between authorized healthcare facilities

### Verification System
- Multi-party verification of equipment condition
- Inspector assignment and approval workflow
- Time-stamped verification records
- Dispute resolution mechanism

## Technical Architecture

### Data Structures
- **Equipment Registry**: Maps equipment ID to complete equipment details
- **NFT Ownership**: Tracks current owner of each equipment certificate
- **Verification Records**: Stores inspection and approval data
- **Donation History**: Complete timeline of equipment lifecycle

### Access Control
- Contract owner administrative functions
- Authorized inspectors for verification
- Facility-specific permissions
- Public read access for transparency

## Smart Contract Functions

### Public Functions
- `register-equipment`: Create new equipment entry with NFT
- `transfer-equipment`: Transfer ownership between facilities
- `verify-equipment`: Inspector verification of equipment condition
- `update-equipment-status`: Update operational status
- `approve-inspector`: Authorize verification personnel

### Read-Only Functions
- `get-equipment-details`: Retrieve complete equipment information
- `get-equipment-owner`: Check current NFT owner
- `get-verification-status`: View verification records
- `get-donation-history`: Access complete audit trail
- `is-authorized-inspector`: Verify inspector credentials

## Use Cases

1. **Hospital Equipment Donations**: Track large equipment donations between facilities
2. **Disaster Relief**: Manage emergency medical equipment distribution
3. **International Aid**: Verify cross-border medical equipment transfers
4. **Regulatory Compliance**: Maintain auditable records for health authorities
5. **Insurance Claims**: Provide verifiable proof of equipment provenance

## Security Features

- Ownership validation on all transfers
- Inspector authorization requirements
- Equipment value limits and validation
- Status transition rules enforcement
- Time-locked verification periods

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for contract deployment

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
```bash
clarinet integrate
```

## Contract Configuration

The contract is configured in `Clarinet.toml` with appropriate network settings for Devnet, Testnet, and Mainnet deployments.

## Testing

Comprehensive test suite covering:
- Equipment registration workflows
- NFT transfer mechanics
- Verification processes
- Authorization checks
- Error handling scenarios

## License

MIT License

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.
