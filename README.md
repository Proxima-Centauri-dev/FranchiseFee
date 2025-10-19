# FranchiseFee

A multi-signature wallet smart contract for franchise payments requiring approval from both franchisor and franchisee before execution on the Stacks blockchain.

## Overview

FranchiseFee is a Clarity smart contract designed to manage franchise payments with a dual-approval mechanism. The contract ensures that all payment transactions require explicit consent from both the franchisor and franchisee, providing transparency and security for franchise fee management.

## Features

- **Multi-Signature Authorization**: Requires approval from both franchisor and franchisee for payment execution
- **Payment Tracking**: Comprehensive payment management with unique identifiers and metadata
- **Deposit Functionality**: Allows authorized parties to deposit STX into the contract
- **Approval Workflow**: Independent approval and revocation capabilities for each party
- **Payment History**: Immutable record of all payment requests with timestamps and descriptions
- **Balance Management**: Track contract balance and ensure sufficient funds before execution
- **Role-Based Access Control**: Distinct roles for contract owner, franchisor, and franchisee
- **Payment Verification**: Query payment status and approval state before execution

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Contract Name**: FranchiseFee

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-franchisor | Caller is not the franchisor |
| u102 | err-not-franchisee | Caller is not the franchisee |
| u103 | err-payment-not-found | Payment ID does not exist |
| u104 | err-already-approved | Party has already approved this payment |
| u105 | err-not-approved | Payment not approved by required parties |
| u106 | err-already-executed | Payment has already been executed |
| u107 | err-insufficient-balance | Contract balance insufficient for payment |
| u108 | err-invalid-amount | Amount must be greater than zero |
| u109 | err-invalid-address | Invalid principal address provided |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd FranchiseFee
```

2. Navigate to the contract directory:
```bash
cd FranchiseFee_contract
```

3. Install dependencies (if any):
```bash
npm install
```

4. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Read-Only Functions

#### Get Franchisor Address
```clarity
(contract-call? .FranchiseFee get-franchisor)
```

#### Get Franchisee Address
```clarity
(contract-call? .FranchiseFee get-franchisee)
```

#### Get Payment Details
```clarity
(contract-call? .FranchiseFee get-payment u1)
```

#### Get Contract Balance
```clarity
(contract-call? .FranchiseFee get-contract-balance)
```

#### Check Payment Approval Status
```clarity
(contract-call? .FranchiseFee is-payment-approved u1)
```

#### Get Current Payment Nonce
```clarity
(contract-call? .FranchiseFee get-payment-nonce)
```

### Public Functions

#### Set Franchisor (Owner Only)
```clarity
(contract-call? .FranchiseFee set-franchisor 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Set Franchisee (Owner Only)
```clarity
(contract-call? .FranchiseFee set-franchisee 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

#### Deposit STX to Contract
```clarity
(contract-call? .FranchiseFee deposit u1000000)
```

#### Create Payment Request
```clarity
(contract-call? .FranchiseFee create-payment
    'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC
    u500000
    "Monthly franchise fee - January 2024")
```

#### Approve Payment
```clarity
(contract-call? .FranchiseFee approve-payment u1)
```

#### Execute Payment
```clarity
(contract-call? .FranchiseFee execute-payment u1)
```

#### Revoke Approval
```clarity
(contract-call? .FranchiseFee revoke-approval u1)
```

## Contract Functions Documentation

### Administrative Functions

#### `set-franchisor`
Sets the franchisor principal address.

**Parameters:**
- `new-franchisor` (principal): The address of the new franchisor

**Authorization:** Contract owner only

**Returns:** `(response bool uint)`

---

#### `set-franchisee`
Sets the franchisee principal address.

**Parameters:**
- `new-franchisee` (principal): The address of the new franchisee

**Authorization:** Contract owner only

**Returns:** `(response bool uint)`

---

### Payment Management Functions

#### `deposit`
Deposits STX tokens into the contract.

**Parameters:**
- `amount` (uint): Amount of STX to deposit (in microSTX)

**Authorization:** Any user

**Returns:** `(response bool uint)`

---

#### `create-payment`
Creates a new payment request. The creator automatically approves the payment.

**Parameters:**
- `recipient` (principal): Address to receive the payment
- `amount` (uint): Payment amount in microSTX
- `description` (string-ascii 256): Payment description

**Authorization:** Franchisor or franchisee

**Returns:** `(response uint uint)` - Payment ID on success

**Behavior:**
- Automatically approves payment for the creating party
- Increments payment nonce
- Records creation timestamp (block height)

---

#### `approve-payment`
Approves a pending payment request.

**Parameters:**
- `payment-id` (uint): The ID of the payment to approve

**Authorization:** Franchisor or franchisee (who hasn't already approved)

**Returns:** `(response bool uint)`

**Validations:**
- Payment must exist
- Payment must not be executed
- Caller must not have already approved

---

#### `execute-payment`
Executes a fully approved payment, transferring funds to the recipient.

**Parameters:**
- `payment-id` (uint): The ID of the payment to execute

**Authorization:** Franchisor or franchisee

**Returns:** `(response bool uint)`

**Requirements:**
- Both franchisor and franchisee must have approved
- Payment must not be already executed
- Contract must have sufficient balance

---

#### `revoke-approval`
Revokes a previously granted approval.

**Parameters:**
- `payment-id` (uint): The ID of the payment to revoke approval for

**Authorization:** Franchisor or franchisee (who has approved)

**Returns:** `(response bool uint)`

**Validations:**
- Payment must exist
- Payment must not be executed
- Caller must have previously approved

---

### Query Functions

#### `get-franchisor`
Returns the current franchisor address.

**Returns:** `(response principal uint)`

---

#### `get-franchisee`
Returns the current franchisee address.

**Returns:** `(response principal uint)`

---

#### `get-payment`
Retrieves payment details by ID.

**Parameters:**
- `payment-id` (uint): The payment ID to query

**Returns:** `(response (optional {...}) uint)`

**Payment Structure:**
```clarity
{
    recipient: principal,
    amount: uint,
    description: (string-ascii 256),
    franchisor-approved: bool,
    franchisee-approved: bool,
    executed: bool,
    created-by: principal,
    created-at: uint
}
```

---

#### `get-payment-nonce`
Returns the current payment nonce (next payment ID).

**Returns:** `(response uint uint)`

---

#### `get-contract-balance`
Returns the contract's STX balance.

**Returns:** `(response uint uint)`

---

#### `is-payment-approved`
Checks if a payment has been approved by both parties.

**Parameters:**
- `payment-id` (uint): The payment ID to check

**Returns:** `(response bool uint)`

---

## Deployment Guide

### Local Development (Clarinet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy and test the contract in the REPL:
```clarity
(contract-call? .FranchiseFee get-contract-balance)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production configuration

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize the contract:
   - Set the franchisor address
   - Set the franchisee address
   - Deposit initial funds if needed

## Workflow Example

### Complete Payment Lifecycle

1. **Initialization** (Contract Owner):
```clarity
(contract-call? .FranchiseFee set-franchisor 'ST1FRANCHISOR...)
(contract-call? .FranchiseFee set-franchisee 'ST1FRANCHISEE...)
```

2. **Fund the Contract**:
```clarity
(contract-call? .FranchiseFee deposit u10000000)
```

3. **Create Payment** (Either party):
```clarity
(contract-call? .FranchiseFee create-payment
    'ST1RECIPIENT...
    u1000000
    "Q1 2024 Franchise Fee")
;; Returns (ok u0) - payment ID 0
```

4. **Second Party Approves**:
```clarity
(contract-call? .FranchiseFee approve-payment u0)
```

5. **Verify Approval Status**:
```clarity
(contract-call? .FranchiseFee is-payment-approved u0)
;; Returns (ok true)
```

6. **Execute Payment** (Either party):
```clarity
(contract-call? .FranchiseFee execute-payment u0)
```

## Security Notes

### Best Practices

1. **Role Assignment**: Ensure franchisor and franchisee addresses are set immediately after deployment
2. **Address Validation**: Verify all principal addresses before setting roles
3. **Balance Monitoring**: Regularly check contract balance before creating large payment requests
4. **Payment Review**: Always review payment details before approval
5. **Approval Timing**: Be aware that either party can execute once both have approved

### Security Features

- **Immutable Ownership**: Contract owner is set at deployment and cannot be changed
- **Dual Authorization**: No single party can unilaterally execute payments
- **Idempotent Execution**: Payments can only be executed once
- **Balance Checks**: Automatic validation of sufficient funds before transfer
- **Approval Revocation**: Either party can revoke approval before execution

### Audit Considerations

- The contract does not implement withdrawal functions beyond approved payments
- All state changes are logged on-chain and can be audited
- Payment descriptions are limited to 256 ASCII characters
- No emergency stop or pause mechanism is implemented
- Contract owner cannot execute payments or approve on behalf of others

### Known Limitations

1. **No Timeouts**: Payments do not expire automatically
2. **No Batch Operations**: Payments must be approved and executed individually
3. **Fixed Roles**: Franchisor and franchisee roles can be changed by owner but not transferred autonomously
4. **No Fund Recovery**: Deposited funds can only be withdrawn through approved payment execution
5. **Description Immutability**: Payment descriptions cannot be modified after creation

## Testing

### Run Tests
```bash
clarinet test
```

### Check Contract
```bash
clarinet check
```

### Contract Analysis
```bash
clarinet check --analyze
```

## Contributing

Contributions are welcome. Please ensure:
- All tests pass before submitting pull requests
- Code follows Clarity best practices
- Documentation is updated for new features
- Security implications are considered and documented

## License

This project is provided as-is for educational and commercial use.

## Support

For issues, questions, or contributions, please open an issue in the project repository.

---

**Version**: 1.0.0
**Last Updated**: 2024
