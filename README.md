# BioProof

A decentralized system to tokenize organic certifications, enforcing strict on-chain traceability from farm to consumer.

## Overview

BioProof is a Clarity smart contract built on the Stacks blockchain that provides a transparent, immutable system for managing organic certifications. The system uses Non-Fungible Tokens (NFTs) to represent organic certificates, enabling complete traceability throughout the supply chain from farm to consumer.

## Features

- **NFT-Based Certifications**: Each organic certificate is represented as a unique NFT, ensuring authenticity and ownership
- **Authorized Certifier Management**: Only authorized certifiers can issue organic certificates
- **Farm Registry**: On-chain registration system for farms with ownership and location tracking
- **Certificate Lifecycle Management**: Issue, transfer, and revoke certificates with full audit trails
- **Supply Chain Traceability**: Track products through the entire supply chain with timestamped events
- **Expiration Management**: Automatic validation of certificate expiry dates
- **Revocation System**: Certifiers and contract owners can revoke certificates when necessary
- **Ownership Verification**: Real-time verification of certificate holders throughout the supply chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Token Standard**: Non-Fungible Token (NFT)
- **Contract Name**: BioProof

### Data Structures

#### Certificates
Each certificate contains:
- Farm ID (string, max 50 characters)
- Certifier principal
- Product type (string, max 100 characters)
- Issue date (block height)
- Expiry date (block height)
- Certification standard (string, max 50 characters)
- Revocation status (boolean)

#### Farms
Each registered farm includes:
- Owner principal
- Farm name (string, max 100 characters)
- Location (string, max 100 characters)
- Registration date (block height)

#### Supply Chain Events
Each event records:
- Event type (string, max 50 characters)
- Location (string, max 100 characters)
- Handler principal
- Timestamp (block height)
- Notes (string, max 200 characters)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/nodes-and-miners/stacks-cli)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BioProof
```

2. Navigate to the contract directory:
```bash
cd BioProof_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### 1. Register a Farm

```clarity
(contract-call? .BioProof register-farm
    "FARM-001"
    "Green Valley Organic Farm"
    "California, USA")
```

### 2. Add an Authorized Certifier (Owner Only)

```clarity
(contract-call? .BioProof add-certifier 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 3. Issue an Organic Certificate (Certifier Only)

```clarity
(contract-call? .BioProof issue-certificate
    "FARM-001"
    "Organic Tomatoes"
    u52560
    "USDA Organic")
```

Note: The expiry-date is specified in block height (approximately u52560 = ~1 year if ~10 min/block)

### 4. Add a Supply Chain Event

```clarity
(contract-call? .BioProof add-supply-chain-event
    u1
    "harvest"
    "Green Valley Farm, CA"
    "Harvested 500kg of organic tomatoes")
```

### 5. Transfer Certificate

```clarity
(contract-call? .BioProof transfer-certificate
    u1
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### 6. Check Certificate Validity

```clarity
(contract-call? .BioProof is-certificate-valid u1)
```

### 7. Get Certificate Details

```clarity
(contract-call? .BioProof get-certificate u1)
```

### 8. Revoke a Certificate

```clarity
(contract-call? .BioProof revoke-certificate u1)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**`add-certifier`**
- **Access**: Contract owner only
- **Parameters**: `certifier` (principal)
- **Returns**: `(response bool uint)`
- **Description**: Authorizes a certifier to issue organic certificates

**`remove-certifier`**
- **Access**: Contract owner only
- **Parameters**: `certifier` (principal)
- **Returns**: `(response bool uint)`
- **Description**: Removes authorization from a certifier

#### Farm Management

**`register-farm`**
- **Access**: Public
- **Parameters**:
  - `farm-id` (string-ascii 50)
  - `name` (string-ascii 100)
  - `location` (string-ascii 100)
- **Returns**: `(response bool uint)`
- **Description**: Registers a new farm in the system

#### Certificate Management

**`issue-certificate`**
- **Access**: Authorized certifiers only
- **Parameters**:
  - `farm-id` (string-ascii 50)
  - `product-type` (string-ascii 100)
  - `expiry-date` (uint)
  - `certification-standard` (string-ascii 50)
- **Returns**: `(response uint uint)`
- **Description**: Issues a new organic certificate as an NFT to the farm owner

**`revoke-certificate`**
- **Access**: Contract owner or issuing certifier
- **Parameters**: `cert-id` (uint)
- **Returns**: `(response bool uint)`
- **Description**: Revokes a certificate, making it invalid for transfers and events

**`transfer-certificate`**
- **Access**: Current certificate holder
- **Parameters**:
  - `cert-id` (uint)
  - `recipient` (principal)
- **Returns**: `(response bool uint)`
- **Description**: Transfers certificate ownership to the next handler in the supply chain

#### Supply Chain Tracking

**`add-supply-chain-event`**
- **Access**: Current certificate holder
- **Parameters**:
  - `cert-id` (uint)
  - `event-type` (string-ascii 50)
  - `location` (string-ascii 100)
  - `notes` (string-ascii 200)
- **Returns**: `(response uint uint)`
- **Description**: Records a supply chain event (e.g., harvest, processing, transport, retail)

### Read-Only Functions

**`is-authorized-certifier`**
- **Parameters**: `certifier` (principal)
- **Returns**: `bool`
- **Description**: Checks if a principal is an authorized certifier

**`get-certificate`**
- **Parameters**: `cert-id` (uint)
- **Returns**: `(optional {...})`
- **Description**: Retrieves complete certificate metadata

**`get-farm`**
- **Parameters**: `farm-id` (string-ascii 50)
- **Returns**: `(optional {...})`
- **Description**: Retrieves farm registration details

**`get-supply-chain-event`**
- **Parameters**:
  - `cert-id` (uint)
  - `event-id` (uint)
- **Returns**: `(optional {...})`
- **Description**: Retrieves a specific supply chain event

**`get-event-count`**
- **Parameters**: `cert-id` (uint)
- **Returns**: `uint`
- **Description**: Returns the total number of supply chain events for a certificate

**`get-certificate-owner`**
- **Parameters**: `cert-id` (uint)
- **Returns**: `(optional principal)`
- **Description**: Returns the current owner of a certificate

**`is-certificate-valid`**
- **Parameters**: `cert-id` (uint)
- **Returns**: `bool`
- **Description**: Checks if a certificate is valid (not revoked and not expired)

**`get-cert-nonce`**
- **Parameters**: None
- **Returns**: `uint`
- **Description**: Returns the current certificate ID counter

### Error Codes

- `u100` - Owner only: Action restricted to contract owner
- `u101` - Not found: Resource does not exist
- `u102` - Unauthorized: Caller lacks permission
- `u103` - Already exists: Resource already registered
- `u104` - Invalid certifier: Caller is not an authorized certifier
- `u105` - Expired: Certificate has expired
- `u106` - Revoked: Certificate has been revoked
- `u107` - Invalid transfer: Transfer conditions not met

## Deployment Guide

### Deploy to Devnet

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .BioProof ...)
```

### Deploy to Testnet

1. Configure your testnet settings in `BioProof_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Deploy to Mainnet

1. Review and update mainnet settings in `BioProof_contract/settings/Mainnet.toml`

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify the contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. **Initialize Certifiers**: Add authorized certifiers using the `add-certifier` function
2. **Document Contract Address**: Record the deployed contract address for frontend integration
3. **Monitor Events**: Set up monitoring for certificate issuance and transfers
4. **Backup**: Maintain backups of deployment configurations and contract source

## Security Notes

### Access Control

- **Contract Owner**: The deployer address has exclusive rights to add/remove certifiers
- **Authorized Certifiers**: Only authorized certifiers can issue certificates
- **Certificate Holders**: Only current owners can add supply chain events or transfer certificates

### Best Practices

1. **Certifier Management**: Carefully vet certifiers before authorization. Only add trusted certification bodies
2. **Expiry Dates**: Set realistic expiry dates based on product type and certification standards
3. **Private Key Security**: Protect private keys for contract owner and certifier accounts
4. **Farm Registration**: Verify farm identity before registration to prevent fraudulent entries
5. **Event Validation**: Validate off-chain before recording supply chain events on-chain

### Known Limitations

- **Block Height as Timestamp**: The contract uses block height instead of Unix timestamps. Consider the average block time (~10 minutes) when setting expiry dates
- **String Limits**: Field lengths are capped (farm-id: 50, product-type: 100, etc.). Plan data accordingly
- **Immutable Events**: Supply chain events cannot be edited once recorded. Ensure accuracy before submission
- **No Batch Operations**: Each certificate must be issued individually. Consider gas costs for large-scale operations
- **Event Storage**: Events are stored on-chain, which may increase costs for products with long supply chains

### Audit Recommendations

- Conduct a professional security audit before mainnet deployment
- Test all functions with edge cases and boundary conditions
- Verify authorization checks in all state-changing functions
- Review NFT transfer logic for potential vulnerabilities
- Test revocation and expiry mechanisms thoroughly

## Use Cases

1. **Organic Farms**: Tokenize organic certifications for crops and products
2. **Food Distributors**: Track certified organic products through distribution
3. **Retailers**: Verify organic certification authenticity at point of sale
4. **Consumers**: Scan QR codes to view complete certification and supply chain history
5. **Certification Bodies**: Issue and manage certifications digitally
6. **Regulators**: Audit organic certification compliance on-chain

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project's license should be specified by the repository owner.

## Support

For issues, questions, or contributions, please open an issue in the repository or contact the development team.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for organic certification transparency.