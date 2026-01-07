## Overview

VaxAid is a decentralized transparency platform built on the Stacks blockchain that tracks vaccine donations from donors to recipients. The system creates an immutable record of every vaccine contribution, ensuring accountability and visibility in global health aid distribution.

## Purpose

In the realm of humanitarian health efforts, tracking vaccine donations across borders presents significant challenges. VaxAid solves this by providing:

- **Complete Transparency**: Every donation is recorded on-chain with full traceability
- **Donor Confidence**: Contributors can verify their donations reached intended recipients
- **Distribution Accountability**: Health organizations must record delivery confirmations
- **Impact Metrics**: Real-time statistics on global vaccine distribution efforts
- **Fraud Prevention**: Immutable records prevent duplicate claims and misreporting

## Core Features

### Donation Management
- Register vaccine donations with batch details (type, quantity, expiration)
- Track donation status from pledged through delivered
- Link donations to specific donor identities and recipient organizations

### Organization Registry
- Verified health organizations can register on the platform
- Organizations maintain reputation scores based on delivery confirmations
- Regional tracking for targeted distribution insights

### Recipient Verification
- Record vaccine deliveries to specific locations
- Multiple verification levels (organization, independent auditor, recipient)
- Timestamped delivery confirmations

### Analytics & Reporting
- Query donation history by donor, recipient, or vaccine type
- Calculate total doses distributed by region
- Track organization performance and reliability
- Generate transparency reports for stakeholders

## Technical Architecture

Built entirely in Clarity smart contract language, VaxAid uses:
- Map-based storage for donations, organizations, and recipients
- Uint-based sequential IDs for tracking entities
- Principal-based access control for authorized actions
- Event logging for off-chain indexing and notifications

## Smart Contract Functions

### Administrative Functions
- Initialize platform parameters
- Register verified organizations
- Update organization status

### Donation Lifecycle
- Create donation records
- Update donation status
- Assign donations to recipients
- Confirm delivery with verification

### Query Functions
- Retrieve donation details
- List donations by donor or recipient
- Calculate aggregate statistics
- Check organization credentials

## Data Integrity

All vaccine donations include:
- Unique donation ID
- Donor principal address
- Vaccine type and manufacturer details
- Quantity in doses
- Batch number for tracking
- Expiration date
- Current status
- Timestamp of creation
- Recipient organization (when assigned)
- Delivery confirmation (when completed)

## Use Cases

1. **International NGOs**: Track donations across multiple countries
2. **Pharmaceutical Companies**: Prove charitable contribution delivery
3. **Government Agencies**: Monitor vaccine distribution programs
4. **Private Donors**: Verify humanitarian contributions reached recipients
5. **Audit Organizations**: Independent verification of health aid flows

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for testnet deployment

### Installation

```bash
cd vaxaid
clarinet check
```

### Running Tests

```bash
clarinet test
```

### Deployment

Configure deployment settings in `settings/Devnet.toml`, `settings/Testnet.toml`, or `settings/Mainnet.toml` before deploying.

## Security Considerations

- Only registered organizations can confirm deliveries
- Donations cannot be deleted, only status updated
- Expiration dates are enforced to prevent invalid distribution
- Access controls prevent unauthorized modifications

## Future Enhancements

- Multi-signature verification for high-value donations
- Integration with cold chain IoT sensors
- Reputation scoring algorithms for organizations
- Cross-border regulatory compliance tracking

## License

MIT License

## Contributing

Contributions welcome. Please submit pull requests with detailed descriptions of changes.

## Contact

For questions about VaxAid implementation or deployment, please open an issue in the repository.
