# Compliant Tokenization Platform

A robust, regulation-compliant security token smart contract built on Stacks blockchain using Clarity. This platform enables issuance and management of digital securities with built-in KYC/AML compliance, jurisdiction controls, and regulatory oversight features.

## Features

### 🔐 Compliance & KYC/AML
- **Investor Whitelisting**: Only KYC-verified investors can hold and trade tokens
- **Accredited Investor Status**: Track and verify accredited investor credentials
- **Jurisdiction Tracking**: Associate investors with their regulatory jurisdiction
- **Time-Limited Verification**: KYC approvals expire after specified block height
- **Account Freezing**: Ability to freeze/unfreeze accounts for regulatory compliance

### 🌍 Jurisdiction Controls
- **Cross-Border Restrictions**: Set transfer restrictions between specific jurisdictions
- **Regulatory Compliance**: Prevent transfers that violate jurisdiction-specific regulations
- **Flexible Configuration**: Enable/disable restrictions as regulations change

### 👥 Role-Based Access Control
- **Contract Owner**: Full administrative control
- **Compliance Officer**: Manages KYC/AML and investor whitelisting
- **Authorized Operators**: Delegated permissions for specific operations
- **Multi-Level Authorization**: Granular permission system for different roles

### 💰 Token Operations
- **Minting**: Create new tokens (supply-capped)
- **Burning**: Destroy tokens to reduce supply
- **Compliant Transfers**: Automated compliance checks before every transfer
- **Force Transfers**: Regulatory-mandated transfers with reason logging
- **Pause Mechanism**: Emergency contract pause functionality

### 📊 Dividend Distribution
- **Automated Dividends**: Distribute dividends proportionally to token holders
- **Claim System**: Investors claim accumulated dividends
- **Track Distributions**: Monitor total dividends and individual claims

## Technical Specifications

- **Token Type**: SIP-010 Compliant Fungible Token
- **Token Name**: Compliant Security Token (CST)
- **Decimals**: 6
- **Max Supply**: 1,000,000,000,000 (1 trillion units)
- **Blockchain**: Stacks
- **Language**: Clarity

## Error Codes

| Code | Description |
|------|-------------|
| u100 | Owner-only operation |
| u101 | Unauthorized access |
| u102 | Not whitelisted |
| u103 | Account frozen |
| u104 | Insufficient balance |
| u105 | Invalid amount |
| u106 | Self-transfer not allowed |
| u107 | Contract paused |
| u108 | Already exists |
| u109 | Not found |
| u110 | Invalid principal |

## Core Functions

### Administrative Functions

**`set-compliance-officer`**
- Sets a new compliance officer
- Only owner can call
- Parameters: `new-officer (principal)`

**`add-authorized-operator`** / **`remove-authorized-operator`**
- Manage authorized operators
- Only owner can call
- Parameters: `operator (principal)`

**`pause-contract`** / **`unpause-contract`**
- Emergency pause/unpause mechanism
- Authorized operators can call

### Compliance Functions

**`whitelist-investor`**
- Add investor to whitelist with KYC verification
- Parameters:
  - `investor (principal)`: Investor address
  - `accredited (bool)`: Accredited investor status
  - `jurisdiction (string-ascii 3)`: 3-letter jurisdiction code (e.g., "USA", "SGP")
  - `validity-blocks (uint)`: Number of blocks until expiry

**`revoke-whitelist`**
- Remove investor from whitelist
- Parameters: `investor (principal)`

**`freeze-account`** / **`unfreeze-account`**
- Freeze/unfreeze accounts for compliance
- Parameters: `account (principal)`

**`set-jurisdiction-restriction`**
- Set transfer restrictions between jurisdictions
- Parameters:
  - `from-j (string-ascii 3)`: Source jurisdiction
  - `to-j (string-ascii 3)`: Destination jurisdiction
  - `restricted (bool)`: Enable/disable restriction

### Token Functions

**`mint`**
- Create new tokens
- Only authorized operators
- Parameters: `recipient (principal)`, `amount (uint)`

**`burn`**
- Destroy tokens from caller's balance
- Parameters: `amount (uint)`

**`transfer`**
- Transfer tokens between whitelisted investors
- Validates all compliance rules automatically
- Parameters: `amount (uint)`, `sender (principal)`, `recipient (principal)`, `memo (optional buff)`

**`force-transfer`**
- Regulatory-mandated transfer with reason logging
- Only authorized operators
- Parameters: `from (principal)`, `to (principal)`, `amount (uint)`, `reason (string-ascii 256)`

### Dividend Functions

**`distribute-dividends`**
- Set dividend amount per token
- Parameters: `amount-per-token (uint)`

**`claim-dividends`**
- Claim accumulated dividends
- Returns amount claimed

### Read-Only Functions

- `get-name`: Get token name
- `get-symbol`: Get token symbol
- `get-decimals`: Get token decimals
- `get-balance`: Get balance of account
- `get-total-supply`: Get total token supply
- `is-whitelisted`: Check if investor is whitelisted
- `is-frozen`: Check if account is frozen
- `get-investor-info`: Get full investor compliance data
- `is-transfer-allowed`: Check if transfer between jurisdictions is allowed
- `get-dividend-balance`: Get claimable dividend balance

## Usage Example

### 1. Deploy Contract
```clarity
;; Contract deploys with deployer as owner
```

### 2. Whitelist Investors
```clarity
(contract-call? .compliant-token whitelist-investor 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    true 
    "USA" 
    u52560) ;; ~100 days validity
```

### 3. Mint Tokens
```clarity
(contract-call? .compliant-token mint 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u1000000000) ;; 1000 tokens
```

### 4. Transfer Tokens
```clarity
(contract-call? .compliant-token transfer 
    u500000000 
    tx-sender
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE
    none) ;; Transfer 500 tokens
```

## Security Features

✅ **Validation Checks**: All inputs validated before use (no warnings)  
✅ **Overflow Protection**: Safe arithmetic with Clarity built-in checks  
✅ **Access Control**: Multi-level permission system  
✅ **Compliance Enforcement**: Automatic validation on every transfer  
✅ **Emergency Controls**: Pause mechanism and force transfer capability  
✅ **Audit Trail**: Event logging for all critical operations  

## Compliance Validation Rules

Every transfer is automatically validated against:
1. Contract not paused
2. Sender and recipient are different
3. Amount is positive
4. Sender account not frozen
5. Recipient account not frozen
6. Sender is whitelisted
7. Recipient is whitelisted
8. Sender KYC is verified
9. Recipient KYC is verified
10. Sender KYC not expired
11. Recipient KYC not expired

## Development

### Testing
Test all compliance scenarios:
- Valid transfers between whitelisted investors
- Rejected transfers (frozen accounts, expired KYC, not whitelisted)
- Jurisdiction restrictions
- Role-based access control
- Pause/unpause functionality
- Dividend distribution and claiming

### Deployment Checklist
- [ ] Set appropriate max supply
- [ ] Configure compliance officer
- [ ] Set up authorized operators
- [ ] Whitelist initial investors
- [ ] Configure jurisdiction restrictions
- [ ] Test emergency pause mechanism

