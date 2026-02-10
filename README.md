
## Overview

CivicNet provides a decentralized solution for local government recordkeeping, enabling secure storage and management of civic records such as property records, permits, licenses, certificates, complaints, and resolutions. The system ensures transparency while maintaining proper access controls and audit trails.

## Features

### Core Functionality
- **Secure Record Management**: Create, update, and manage civic records with proper authorization
- **Department Organization**: Organize records by government departments with designated heads
- **Authorization System**: Multi-level access control for government officials and citizens
- **Audit Trail**: Complete history tracking for all record modifications
- **Record Sealing**: Immutable sealing of records with cryptographic signatures
- **Citizen Access**: Controlled citizen access to relevant public records

### Record Categories
1. **Property Records** - Real estate and property-related documents
2. **Permits** - Building permits, business permits, and regulatory approvals
3. **Licenses** - Professional licenses and certifications
4. **Certificates** - Birth certificates, marriage certificates, and official documents
5. **Complaints** - Citizen complaints and grievances
6. **Resolutions** - Government resolutions and decisions

### Priority Levels
- **Low Priority** - Routine administrative tasks
- **Medium Priority** - Standard civic matters
- **High Priority** - Urgent civic issues
- **Critical Priority** - Emergency situations requiring immediate attention

## Smart Contract Architecture

### Main Contract: `civic-registry.clar`

The smart contract is structured with the following key components:

#### Data Storage
- **civic-records**: Main storage for all civic records
- **departments**: Government department registry
- **authorized-officials**: Official authorization tracking
- **record-history**: Complete audit trail
- **record-signatures**: Cryptographic signatures for sealed records
- **citizen-access**: Citizen access permissions
- **department-stats**: Performance statistics

#### Key Functions

##### Department Management
- `create-department`: Create new government departments
- `authorize-official`: Grant authorization to government officials

##### Record Management
- `create-record`: Create new civic records
- `update-record-status`: Update record status with audit trail
- `assign-record`: Assign records to specific officials
- `seal-record`: Permanently seal records with cryptographic signatures
- `grant-citizen-access`: Grant citizens access to specific records

##### Read-Only Functions
- `get-record`: Retrieve record information
- `get-department`: Get department details
- `get-official`: Check official authorization
- `get-record-history`: Access audit trail
- `get-department-stats`: View department performance metrics

## Installation & Setup

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js (for testing)

### Local Development

1. **Clone the repository**:
   ```bash
   cd ~/Documents/OCTOBERRESUB/civicnet
   ```

2. **Check contract syntax**:
   ```bash
   clarinet check
   ```

3. **Run tests**:
   ```bash
   npm install
   npm test
   ```

4. **Deploy locally**:
   ```bash
   clarinet console
   ```

## Usage Examples

### Creating a Department
```clarity
(contract-call? .civic-registry create-department 
  "Public Works" 
  'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE
  "City Hall, Room 205, phone: 555-0123")
```

### Authorizing an Official
```clarity
(contract-call? .civic-registry authorize-official 
  'ST2JHG361ZXG51QTQTQN2NXR5C1KTBG2ZKRX6YW5X
  "Jane Smith"
  "Building Inspector"
  u1)
```

### Creating a Record
```clarity
(contract-call? .civic-registry create-record
  "Building Permit Application"
  "Commercial building permit for 123 Main Street"
  u2  ;; CATEGORY-PERMITS
  u2  ;; PRIORITY-MEDIUM
  u1  ;; department-id
  "Property ID: 12345, Owner: John Doe")
```

### Updating Record Status
```clarity
(contract-call? .civic-registry update-record-status
  u1  ;; record-id
  u3  ;; STATUS-APPROVED
  "Approved after structural review")
```

## Security Features

- **Authorization Levels**: Multi-tier access control system
- **Immutable Records**: Sealed records cannot be modified
- **Audit Trail**: Complete history of all actions
- **Cryptographic Signatures**: Digital signatures for legal validation
- **Access Control**: Granular permissions for citizens and officials

## Error Handling

The contract includes comprehensive error handling:
- `ERR-UNAUTHORIZED (u100)`: Insufficient permissions
- `ERR-NOT-FOUND (u101)`: Resource not found
- `ERR-ALREADY-EXISTS (u102)`: Duplicate entry
- `ERR-INVALID-STATUS (u103)`: Invalid status code
- `ERR-INVALID-CATEGORY (u104)`: Invalid category
- `ERR-INVALID-PRIORITY (u105)`: Invalid priority level
- `ERR-RECORD-SEALED (u106)`: Attempt to modify sealed record
- `ERR-INVALID-SIGNATURE (u107)`: Invalid cryptographic signature

## Data Integrity

- **Validation**: Input validation for all parameters
- **Consistency**: Referential integrity between data structures
- **Immutability**: Sealed records provide permanent record keeping
- **Transparency**: Public audit trail for accountability

## Configuration Files

- **Clarinet.toml**: Project configuration and contract definitions
- **package.json**: Node.js dependencies and test scripts
- **settings/**: Network-specific configurations (Mainnet, Testnet, Devnet)

## Testing

The project includes comprehensive test coverage:
- Unit tests for all public functions
- Integration tests for complete workflows
- Edge case testing for error conditions
- Performance testing for scalability

Run tests with:
```bash
npm test
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Run `clarinet check` to validate syntax
5. Submit a pull request

## License

This project is open source and available under the MIT License.

## Support

For questions, issues, or feature requests, please create an issue in the project repository.

## Compliance

CivicNet is designed to support government transparency initiatives while maintaining appropriate access controls for sensitive information. The system provides audit trails and immutable record keeping to support regulatory compliance and public accountability.