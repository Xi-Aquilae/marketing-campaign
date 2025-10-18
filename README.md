# Marketing Campaign IP Registry

A decentralized intellectual property registry smart contract for advertising campaign concepts and creative strategy ownership on the Stacks blockchain. This contract enables creators to register, manage, and license their advertising campaign concepts with immutable proof of ownership and timestamps.

## Overview

The Marketing Campaign contract provides a comprehensive solution for protecting and monetizing advertising campaign intellectual property. Creators can register their campaign concepts, set licensing terms, and grant licenses to advertisers while maintaining full ownership rights. All records are stored immutably on the Stacks blockchain, providing transparent and verifiable proof of creation and ownership.

## Features

- **Campaign Registration**: Register advertising campaign concepts with title, description, and cryptographic hash proof
- **Ownership Tracking**: Immutable record of creator identity and creation timestamp
- **License Management**: Set flexible licensing terms including fees, exclusivity, and duration
- **License Acquisition**: Allow others to acquire licenses with automated payment to creators
- **Campaign Updates**: Update campaign details while preserving ownership history
- **License Revocation**: Creators can revoke licenses when necessary
- **Campaign Status Control**: Activate or deactivate campaigns to control availability
- **Creator Portfolio**: Track all campaigns registered by each creator
- **License Verification**: Query active licenses and check authorization status
- **Expiration Handling**: Optional time-limited licenses with automatic expiration checks

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

### Data Structures

#### Campaigns Map
Stores core campaign information:
- `campaign-id`: Unique identifier (uint)
- `creator`: Principal address of the creator
- `title`: Campaign title (string-ascii 100)
- `description`: Campaign description (string-utf8 500)
- `concept-hash`: Cryptographic hash of campaign concept (buff 32)
- `created-at`: Block height of creation (uint)
- `updated-at`: Block height of last update (uint)
- `is-active`: Campaign status (bool)

#### Campaign Licenses Map
Stores licensing terms:
- `campaign-id`: Campaign identifier
- `is-licensable`: Whether licenses can be acquired (bool)
- `license-fee`: Fee in microSTX (uint)
- `exclusive`: Exclusive licensing flag (bool)

#### Licensees Map
Tracks license grants:
- `campaign-id`: Campaign identifier
- `licensee`: Principal address of licensee
- `granted-at`: Block height when license was granted (uint)
- `expires-at`: Optional expiration block height (optional uint)
- `is-active`: License status (bool)

#### Creator Campaigns Map
Maps creators to their registered campaigns for efficient lookup.

### Error Codes

- `u100`: Owner-only operation
- `u101`: Campaign not found
- `u102`: Campaign already exists
- `u103`: Unauthorized operation
- `u104`: Invalid parameters
- `u105`: License not granted

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd marketing-campaign
```

2. Navigate to the contract directory:
```bash
cd marketing-campaign_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

5. Start local development console:
```bash
clarinet console
```

## Usage Examples

### Register a Campaign

```clarity
(contract-call? .marketing-campaign register-campaign
  "Summer Brand Launch"
  "Innovative summer campaign targeting millennials with social media focus"
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
  true      ;; is-licensable
  u1000000  ;; license-fee (1 STX in microSTX)
  false     ;; exclusive
)
;; Returns: (ok u1) - campaign ID
```

### Update Campaign Details

```clarity
(contract-call? .marketing-campaign update-campaign
  u1  ;; campaign-id
  "Updated Summer Brand Launch"
  "Enhanced campaign strategy with influencer partnerships"
  0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890
)
;; Returns: (ok true)
```

### Acquire a License

```clarity
(contract-call? .marketing-campaign acquire-license
  u1              ;; campaign-id
  (some u144000)  ;; duration-blocks (~1 month at 10 min/block)
)
;; Returns: (ok true)
;; Transfers license fee to campaign creator
```

### Update License Terms

```clarity
(contract-call? .marketing-campaign update-license-terms
  u1        ;; campaign-id
  true      ;; is-licensable
  u2000000  ;; new license-fee (2 STX)
  true      ;; exclusive
)
;; Returns: (ok true)
```

### Check Active License

```clarity
(contract-call? .marketing-campaign has-active-license
  u1                                    ;; campaign-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; licensee
)
;; Returns: true or false
```

### Get Campaign Details

```clarity
(contract-call? .marketing-campaign get-campaign u1)
;; Returns: (some {creator: ..., title: ..., description: ..., ...})
```

### Deactivate Campaign

```clarity
(contract-call? .marketing-campaign deactivate-campaign u1)
;; Returns: (ok true)
```

### Revoke License

```clarity
(contract-call? .marketing-campaign revoke-license
  u1                                    ;; campaign-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; licensee
)
;; Returns: (ok true)
```

## Contract Functions Documentation

### Public Functions

#### `register-campaign`
Register a new advertising campaign concept.

**Parameters:**
- `title` (string-ascii 100): Campaign title
- `description` (string-utf8 500): Campaign description
- `concept-hash` (buff 32): Cryptographic hash of the campaign concept
- `is-licensable` (bool): Whether the campaign can be licensed
- `license-fee` (uint): Fee in microSTX for acquiring a license
- `exclusive` (bool): Whether licensing is exclusive

**Returns:** `(ok uint)` - The new campaign ID

**Requirements:**
- Title must not be empty
- Description must not be empty

#### `update-campaign`
Update campaign details (creator only).

**Parameters:**
- `campaign-id` (uint): ID of the campaign to update
- `title` (string-ascii 100): New title
- `description` (string-utf8 500): New description
- `concept-hash` (buff 32): Updated concept hash

**Returns:** `(ok true)`

**Requirements:**
- Caller must be the campaign creator
- Campaign must be active
- Title and description must not be empty

#### `update-license-terms`
Update licensing terms for a campaign (creator only).

**Parameters:**
- `campaign-id` (uint): ID of the campaign
- `is-licensable` (bool): Whether licenses can be acquired
- `license-fee` (uint): New license fee in microSTX
- `exclusive` (bool): Exclusivity flag

**Returns:** `(ok true)`

**Requirements:**
- Caller must be the campaign creator
- Campaign must exist and be active

#### `acquire-license`
Acquire a license for a campaign.

**Parameters:**
- `campaign-id` (uint): ID of the campaign to license
- `duration-blocks` (optional uint): Optional expiration in block heights

**Returns:** `(ok true)`

**Requirements:**
- Campaign must exist and be active
- Campaign must be licensable
- Caller must have sufficient STX for the license fee

**Effects:**
- Transfers license fee to campaign creator
- Grants license to caller

#### `revoke-license`
Revoke a previously granted license (creator only).

**Parameters:**
- `campaign-id` (uint): ID of the campaign
- `licensee` (principal): Address of the licensee

**Returns:** `(ok true)`

**Requirements:**
- Caller must be the campaign creator
- License must exist

#### `deactivate-campaign`
Deactivate a campaign (creator only).

**Parameters:**
- `campaign-id` (uint): ID of the campaign to deactivate

**Returns:** `(ok true)`

**Requirements:**
- Caller must be the campaign creator
- Campaign must be currently active

#### `reactivate-campaign`
Reactivate a previously deactivated campaign (creator only).

**Parameters:**
- `campaign-id` (uint): ID of the campaign to reactivate

**Returns:** `(ok true)`

**Requirements:**
- Caller must be the campaign creator
- Campaign must be currently inactive

### Read-Only Functions

#### `get-campaign`
Retrieve campaign details.

**Parameters:**
- `campaign-id` (uint): Campaign identifier

**Returns:** `(optional {...})` - Campaign details or none

#### `get-license-terms`
Retrieve licensing terms for a campaign.

**Parameters:**
- `campaign-id` (uint): Campaign identifier

**Returns:** `(optional {...})` - License terms or none

#### `get-licensee-info`
Retrieve license information for a specific licensee.

**Parameters:**
- `campaign-id` (uint): Campaign identifier
- `licensee` (principal): Licensee address

**Returns:** `(optional {...})` - License info or none

#### `has-active-license`
Check if a principal has an active, non-expired license.

**Parameters:**
- `campaign-id` (uint): Campaign identifier
- `licensee` (principal): Address to check

**Returns:** `bool` - True if license is active and not expired

#### `is-creator-campaign`
Check if a campaign was registered by a specific creator.

**Parameters:**
- `creator` (principal): Creator address
- `campaign-id` (uint): Campaign identifier

**Returns:** `bool` - True if creator registered the campaign

#### `get-campaign-count`
Get the total number of campaigns registered.

**Returns:** `(ok uint)` - Total campaign count

#### `get-contract-owner`
Get the contract owner address.

**Returns:** `(ok principal)` - Contract owner address

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Check the contract for deployment:
```bash
clarinet check
```

3. Deploy to testnet:
```bash
clarinet deploy --testnet
```

4. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and configure mainnet settings in `settings/Mainnet.toml`

2. Perform comprehensive testing on testnet

3. Audit the contract code and test results

4. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

5. Verify the contract on the Stacks explorer

### Deployment Checklist

- [ ] All tests passing
- [ ] Security audit completed
- [ ] Testnet deployment successful
- [ ] Integration testing completed
- [ ] Documentation updated
- [ ] Contract verified on explorer
- [ ] Emergency procedures documented

## Security Notes

### Best Practices

1. **Concept Hash**: Always use a strong cryptographic hash (SHA-256) of your campaign concept before registration
2. **Private Data**: Never store sensitive campaign details on-chain; use the concept-hash to prove ownership without revealing details
3. **License Fees**: Be aware that license fees are in microSTX (1 STX = 1,000,000 microSTX)
4. **Access Control**: Only campaign creators can update campaigns, modify licensing terms, and revoke licenses
5. **License Expiration**: Track expiration block heights carefully; expired licenses are automatically invalidated

### Security Considerations

1. **Immutability**: Campaign registration is permanent; deactivation only prevents new licenses but doesn't delete data
2. **No Refunds**: License fees are transferred immediately to creators without automatic refund mechanisms
3. **Creator Responsibility**: Creators must manually revoke licenses if needed; no automatic revocation
4. **Hash Verification**: The contract does not verify concept-hash uniqueness; creators should check for conflicts off-chain
5. **Payment Validation**: Always verify you have sufficient STX balance before acquiring licenses
6. **Block Height**: License expiration is based on block heights, not wall-clock time (approximately 10 minutes per block on Stacks)

### Audit Status

This contract has not undergone a formal security audit. Use at your own risk, especially on mainnet with significant value.

### Reporting Issues

If you discover a security vulnerability, please report it responsibly:
1. Do not disclose publicly until a fix is available
2. Contact the maintainers directly
3. Provide detailed reproduction steps

## License

This project is available under the MIT License.

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## Support

For questions, issues, or feature requests, please open an issue on the project repository.

## Additional Resources

- [Clarity Language Reference](https://docs.stacks.co/clarity/overview)
- [Stacks Documentation](https://docs.stacks.co/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Stacks Explorer](https://explorer.stacks.co/)
