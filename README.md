# PharmaChain

PharmaChain is a comprehensive supply chain tracking smart contract built on the Stacks blockchain for pharmaceutical drug authentication and anti-counterfeiting. The contract provides end-to-end traceability from manufacturer to patient, ensuring drug authenticity and preventing counterfeit medications from entering the supply chain.

## Features

- **Complete Supply Chain Tracking**: Track pharmaceutical drugs through all stages from manufacturing to patient dispensing
- **Entity Authorization**: Secure authorization system for manufacturers, distributors, and pharmacies
- **Drug Authentication**: Comprehensive verification system to validate drug authenticity
- **Expiry Management**: Automatic expiry date validation to prevent dispensing of expired medications
- **Audit Trail**: Immutable history of all drug movements and stage transitions
- **Batch Tracking**: Track drugs by batch numbers for recall management
- **Prescription Management**: Link drug dispensing to prescription IDs for regulatory compliance

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PharmaChain
```

2. Navigate to the contract directory:
```bash
cd PharmaChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Entity Authorization

Before any operations, entities must be authorized by the contract owner:

```clarity
;; Authorize a manufacturer
(contract-call? .PharmaChain authorize-entity 'SP123...MANUFACTURER u1 "PharmaCorp Inc" "MFG-12345")

;; Authorize a distributor
(contract-call? .PharmaChain authorize-entity 'SP456...DISTRIBUTOR u2 "MedDistribution LLC" "DIST-67890")

;; Authorize a pharmacy
(contract-call? .PharmaChain authorize-entity 'SP789...PHARMACY u3 "HealthPharmacy" "PHARM-54321")
```

### Drug Registration

Manufacturers can register new drugs:

```clarity
(contract-call? .PharmaChain register-drug
  "Acetaminophen 500mg"          ;; name
  "BATCH-2024-001"               ;; batch-number
  u1000                          ;; manufacturing-date (block height)
  u2000                          ;; expiry-date (block height)
  "500mg tablets"                ;; dosage
  "Acetaminophen 500mg"          ;; active-ingredients
)
```

### Supply Chain Transfers

Transfer drug through the supply chain:

```clarity
;; Manufacturer to Distributor
(contract-call? .PharmaChain transfer-to-distributor
  u1                                    ;; drug-id
  'SP456...DISTRIBUTOR                  ;; distributor
  (some "Distribution Center A")        ;; location
  (some "Temperature controlled")       ;; notes
)

;; Distributor to Pharmacy
(contract-call? .PharmaChain transfer-to-pharmacy
  u1                                    ;; drug-id
  'SP789...PHARMACY                     ;; pharmacy
  (some "Main Street Pharmacy")         ;; location
  (some "Refrigerated storage")         ;; notes
)

;; Pharmacy to Patient
(contract-call? .PharmaChain dispense-drug
  u1                                    ;; drug-id
  'SP101...PATIENT                      ;; patient
  "RX-2024-001"                         ;; prescription-id
  (some "30-day supply")                ;; notes
)
```

### Drug Verification

Verify drug authenticity:

```clarity
;; Get comprehensive drug verification
(contract-call? .PharmaChain verify-drug-authenticity u1)

;; Check if drug is expired
(contract-call? .PharmaChain is-drug-expired u1)

;; Get current supply chain status
(contract-call? .PharmaChain get-supply-chain-status u1)
```

## Contract Functions Documentation

### Public Functions

#### Entity Management

- **`authorize-entity`**: Authorize an entity to participate in the supply chain
  - Parameters: `entity` (principal), `entity-type` (uint), `name` (string), `license-number` (string)
  - Access: Contract owner only
  - Entity types: 1=manufacturer, 2=distributor, 3=pharmacy

- **`revoke-entity-authorization`**: Revoke authorization for an entity
  - Parameters: `entity` (principal)
  - Access: Contract owner only

#### Drug Management

- **`register-drug`**: Register a new pharmaceutical drug
  - Parameters: `name`, `batch-number`, `manufacturing-date`, `expiry-date`, `dosage`, `active-ingredients`
  - Access: Authorized manufacturers only
  - Returns: Drug ID

- **`deactivate-drug`**: Deactivate a drug (emergency use)
  - Parameters: `drug-id` (uint)
  - Access: Contract owner only

#### Supply Chain Operations

- **`transfer-to-distributor`**: Transfer drug from manufacturer to distributor
  - Parameters: `drug-id`, `distributor`, `location` (optional), `notes` (optional)
  - Access: Current holder (manufacturer) only

- **`transfer-to-pharmacy`**: Transfer drug from distributor to pharmacy
  - Parameters: `drug-id`, `pharmacy`, `location` (optional), `notes` (optional)
  - Access: Current holder (distributor) only

- **`dispense-drug`**: Dispense drug to patient
  - Parameters: `drug-id`, `patient`, `prescription-id`, `notes` (optional)
  - Access: Current holder (pharmacy) only

### Read-Only Functions

- **`get-drug-info`**: Get basic drug information
- **`get-supply-chain-status`**: Get current supply chain status
- **`get-stage-history`**: Get history for specific stage
- **`get-entity-authorization`**: Get entity authorization details
- **`is-authorized-entity`**: Check if entity is authorized for specific type
- **`is-drug-expired`**: Check if drug has expired
- **`verify-drug-authenticity`**: Comprehensive authenticity verification
- **`get-contract-owner`**: Get contract owner address
- **`get-next-drug-id`**: Get next available drug ID

## Supply Chain Stages

The contract tracks drugs through four distinct stages:

1. **Manufactured** (u1): Drug is produced and registered by manufacturer
2. **Distributed** (u2): Drug is transferred to distributor
3. **Pharmacy** (u3): Drug is received by pharmacy
4. **Dispensed** (u4): Drug is dispensed to patient

## Error Codes

- `u100`: Owner only operation
- `u101`: Entity/drug not found
- `u102`: Unauthorized operation
- `u103`: Entity/drug already exists
- `u104`: Invalid stage for operation
- `u105`: Drug has expired
- `u106`: Invalid entity type
- `u107`: Invalid dates (expiry before manufacturing)
- `u108`: Manufacturing date in future

## Deployment Guide

### Development Deployment

1. Start local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contracts
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

## Security Notes

### Access Control

- Contract owner has exclusive rights to authorize/revoke entities
- Only authorized entities can perform operations specific to their type
- Current holder validation prevents unauthorized transfers
- Stage validation ensures proper supply chain progression

### Data Integrity

- Immutable audit trail of all drug movements
- Batch number tracking for recall management
- Expiry date validation prevents dispensing expired drugs
- Drug authenticity verification through multiple checks

### Best Practices

1. **Entity Verification**: Always verify entity authorization before operations
2. **Expiry Checks**: Implement frontend validation for drug expiry
3. **Audit Trails**: Regularly monitor stage history for compliance
4. **Emergency Procedures**: Use deactivate-drug function for immediate recalls
5. **Backup Authorization**: Maintain multiple authorized entities per type

### Known Limitations

- Block height is used for timestamps (not human-readable dates)
- String length limitations for names and descriptions
- No built-in multi-signature support for high-value operations
- Limited to single-unit drug tracking (not bulk quantities)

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

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the ISC License - see the LICENSE file for details.

## Support

For questions, issues, or feature requests, please open an issue in the repository or contact the development team.