# Precious Metal Vault Token System Smart Contract

A decentralized platform for tokenizing physically-stored precious metals with vault custody, enabling fractional ownership of audited gold, silver, platinum, and palladium reserves.

## Overview

This smart contract provides a comprehensive system for creating and managing tokens that represent ownership of physical precious metals stored in audited vault facilities. The platform includes role-based access control, transparent audit trails, and secure custody management.

## Features

- Tokenization of four precious metal types: Gold, Silver, Platinum, and Palladium
- Fractional ownership through token-based representation
- Physical vault facility registration and management
- Role-based access control (Administrator, Minters, Auditors)
- Automated platform fee system
- Comprehensive audit trail and verification
- Trading suspension/activation controls
- Emergency pause functionality

## Constants

### Metal Classifications
- `metal-classification-gold`: u1
- `metal-classification-silver`: u2
- `metal-classification-platinum`: u3
- `metal-classification-palladium`: u4

### System Parameters
- Maximum fee: 10% (1000 basis points)
- Minimum purity: 50% (5000 basis points)
- Maximum purity: 100% (10000 basis points)
- Maximum decimal places: 8
- Default platform fee: 2.5% (250 basis points)

## Error Codes

### Authorization Errors (100-104)
- `ERR-ADMINISTRATOR-ONLY`: u100 - Action requires administrator privileges
- `ERR-UNAUTHORIZED-ACCESS`: u101 - Unauthorized access attempt
- `ERR-MINTER-PRIVILEGE-REQUIRED`: u102 - Minting privileges required
- `ERR-AUDITOR-PRIVILEGE-REQUIRED`: u103 - Auditing privileges required
- `ERR-VAULT-ACCESS-DENIED`: u104 - Vault access permission required

### Transaction Errors (200-204)
- `ERR-BALANCE-INSUFFICIENT`: u200 - Insufficient token balance
- `ERR-VAULT-METAL-INSUFFICIENT`: u201 - Insufficient physical metal in vault
- `ERR-SELF-TRANSFER-PROHIBITED`: u202 - Cannot transfer to self
- `ERR-TRANSFER-EXECUTION-FAILED`: u203 - Transfer operation failed
- `ERR-ALLOWANCE-LIMIT-EXCEEDED`: u204 - Spending allowance exceeded

### Validation Errors (300-306)
- `ERR-AMOUNT-INVALID`: u300 - Invalid amount value
- `ERR-RECIPIENT-INVALID`: u301 - Invalid recipient address
- `ERR-PRINCIPAL-INVALID`: u302 - Invalid principal address
- `ERR-STRING-FORMAT-INVALID`: u303 - Invalid string format
- `ERR-BUFFER-FORMAT-INVALID`: u304 - Invalid buffer format
- `ERR-PRICE-VALUE-INVALID`: u305 - Invalid price value
- `ERR-VAULT-IDENTIFIER-INVALID`: u306 - Invalid vault identifier

### Resource State Errors (400-405)
- `ERR-ASSET-NOT-REGISTERED`: u400 - Asset not found in registry
- `ERR-VAULT-NOT-REGISTERED`: u401 - Vault not found in registry
- `ERR-RESOURCE-ALREADY-EXISTS`: u402 - Resource already exists
- `ERR-ASSET-TRADING-SUSPENDED`: u403 - Asset trading is suspended
- `ERR-VAULT-STATUS-INACTIVE`: u404 - Vault is inactive
- `ERR-CONTRACT-OPERATIONS-PAUSED`: u405 - Contract is paused

## Core Functions

### Administrative Functions

#### `pause-all-operations`
Suspends all contract operations for emergency situations.
- Requires: Administrator privileges
- Returns: `(ok true)`

#### `resume-all-operations`
Resumes normal contract operations after pause.
- Requires: Administrator privileges
- Returns: `(ok true)`

#### `update-platform-fee (new-fee-basis-points uint)`
Updates the platform transaction fee rate.
- Parameters: Fee in basis points (max 1000)
- Requires: Administrator privileges
- Returns: `(ok true)`

### Role Management

#### `authorize-minter (minter-principal principal)`
Grants minting authorization to a principal.
- Requires: Administrator privileges
- Returns: `(ok true)`

#### `revoke-minter-authorization (minter-principal principal)`
Revokes minting authorization from a principal.
- Requires: Administrator privileges
- Returns: `(ok true)`

#### `authorize-auditor (auditor-principal principal)`
Grants auditing authorization to a principal.
- Requires: Administrator privileges
- Returns: `(ok true)`

#### `revoke-auditor-authorization (auditor-principal principal)`
Revokes auditing authorization from a principal.
- Requires: Administrator privileges
- Returns: `(ok true)`

### Asset Management

#### `register-metal-asset`
Registers a new tokenized precious metal asset.
- Parameters:
  - `asset-name`: String (max 50 chars)
  - `ticker-symbol`: String (max 10 chars)
  - `metal-classification`: uint (1-4)
  - `purity-level-basis-points`: uint (5000-10000)
  - `decimal-precision`: uint (max 8)
  - `initial-price-per-gram`: uint
- Requires: Administrator privileges
- Returns: `(ok asset-identifier)`

#### `update-asset-price (asset-identifier uint) (new-price-per-gram uint)`
Updates the market price per gram for a tokenized asset.
- Requires: Administrator privileges
- Returns: `(ok true)`

#### `suspend-asset-trading (asset-identifier uint)`
Suspends trading operations for a specific asset.
- Requires: Administrator privileges
- Returns: `(ok true)`

#### `reactivate-asset-trading (asset-identifier uint)`
Reactivates trading operations for a specific asset.
- Requires: Administrator privileges
- Returns: `(ok true)`

### Vault Management

#### `register-vault-facility`
Registers a new physical vault facility with custody details.
- Parameters:
  - `vault-identifier`: uint
  - `metal-classification`: uint
  - `physical-metal-grams`: uint
  - `geographical-location`: String (max 100 chars)
  - `custody-provider`: String (max 100 chars)
  - `audit-verification-hash`: Buffer (32 bytes)
- Requires: Administrator or Minter privileges
- Returns: `(ok true)`

#### `record-vault-audit (vault-identifier uint)`
Records completion of a vault audit with block height timestamp.
- Requires: Auditor privileges
- Returns: `(ok true)`

#### `grant-vault-access (user-principal principal) (vault-identifier uint)`
Grants vault access permission to a user.
- Requires: Administrator privileges
- Returns: `(ok true)`

#### `revoke-vault-access (user-principal principal) (vault-identifier uint)`
Revokes vault access permission from a user.
- Requires: Administrator privileges
- Returns: `(ok true)`

### Token Operations

#### `mint-tokens (asset-identifier uint) (gross-mint-amount uint) (recipient-principal principal)`
Mints new tokens with automatic platform fee deduction.
- Requires: Administrator or Minter privileges
- Returns: `(ok net-recipient-amount)`

#### `burn-tokens (asset-identifier uint) (burn-amount uint)`
Burns tokens from circulation, reducing total supply.
- Returns: `(ok true)`

#### `transfer-tokens (asset-identifier uint) (transfer-amount uint) (recipient-principal principal)`
Transfers tokens from sender to recipient.
- Returns: `(ok true)`

#### `approve-spender (asset-identifier uint) (spender-principal principal) (allowance-amount uint)`
Approves spending allowance for designated spender.
- Returns: `(ok true)`

#### `transfer-from-allowance`
Executes transfer using pre-approved spending allowance.
- Parameters:
  - `asset-identifier`: uint
  - `token-owner`: principal
  - `recipient-principal`: principal
  - `transfer-amount`: uint
- Returns: `(ok true)`

#### `mint-from-vault-reserves (vault-identifier uint) (mint-amount uint) (recipient-principal principal)`
Mints tokens backed by physical vault metal reserves.
- Requires: Administrator privileges or vault access permission
- Returns: `(ok true)`

### Read-Only Functions

- `get-asset-details (asset-identifier uint)`
- `get-account-balance (asset-identifier uint) (account-holder principal)`
- `get-spending-allowance (asset-identifier uint) (token-owner principal) (approved-spender principal)`
- `get-vault-information (vault-identifier uint)`
- `get-circulating-supply (asset-identifier uint)`
- `get-contract-paused-status`
- `check-minter-authorization (user-principal principal)`
- `check-auditor-authorization (user-principal principal)`
- `get-current-platform-fee`
- `compute-transaction-fee (transaction-amount uint)`
- `verify-vault-access-permission (user-principal principal) (vault-identifier uint)`
- `get-total-asset-count`

## Data Structures

### Tokenized Metal Assets
Stores complete metadata for each registered asset including name, symbol, classification, purity, supply, decimals, price, and trading status.

### Account Token Balances
Tracks token balances for each account holder by asset.

### Transfer Allowances
Manages delegated transfer permissions between token owners and approved spenders.

### Physical Vault Facilities
Records vault information including stored metal type, physical quantity, location, custody provider, audit hash, last audit block height, and operational status.

### Authorization Maps
- `authorized-minters`: Tracks principals with minting privileges
- `authorized-auditors`: Tracks principals with auditing privileges
- `vault-access-permissions`: Manages user access to specific vaults

## Security Features

- Role-based access control with separate privileges for minting, auditing, and administration
- Emergency pause functionality to halt all operations
- Comprehensive input validation on all public functions
- Protection against self-transfers and invalid addresses
- Audit trail with event logging for all critical operations
- Vault custody verification through cryptographic hashes
- Trading suspension capabilities for individual assets

## Usage Example

1. Register a new gold asset
2. Register a vault facility containing physical gold
3. Authorize minters and auditors
4. Mint tokens backed by vault reserves
5. Transfer tokens between accounts
6. Conduct periodic vault audits
7. Update market prices as needed

## Initialization

Upon deployment, the contract administrator is automatically granted both minting and auditing privileges.