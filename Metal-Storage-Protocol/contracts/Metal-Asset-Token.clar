;; Precious Metal Vault Token System Smart Contract
;; A decentralized platform for tokenizing physically-stored precious metals with vault custody
;; Enables fractional ownership of audited gold, silver, platinum, and palladium reserves
;; with comprehensive role-based access control and transparent audit trails

;; Administrative principal with full contract control
(define-constant contract-administrator tx-sender)

;; Authorization error codes
(define-constant ERR-ADMINISTRATOR-ONLY (err u100))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u101))
(define-constant ERR-MINTER-PRIVILEGE-REQUIRED (err u102))
(define-constant ERR-AUDITOR-PRIVILEGE-REQUIRED (err u103))
(define-constant ERR-VAULT-ACCESS-DENIED (err u104))

;; Transaction and balance error codes
(define-constant ERR-BALANCE-INSUFFICIENT (err u200))
(define-constant ERR-VAULT-METAL-INSUFFICIENT (err u201))
(define-constant ERR-SELF-TRANSFER-PROHIBITED (err u202))
(define-constant ERR-TRANSFER-EXECUTION-FAILED (err u203))
(define-constant ERR-ALLOWANCE-LIMIT-EXCEEDED (err u204))

;; Input validation error codes
(define-constant ERR-AMOUNT-INVALID (err u300))
(define-constant ERR-RECIPIENT-INVALID (err u301))
(define-constant ERR-PRINCIPAL-INVALID (err u302))
(define-constant ERR-STRING-FORMAT-INVALID (err u303))
(define-constant ERR-BUFFER-FORMAT-INVALID (err u304))
(define-constant ERR-PRICE-VALUE-INVALID (err u305))
(define-constant ERR-VAULT-IDENTIFIER-INVALID (err u306))

;; Resource state error codes
(define-constant ERR-ASSET-NOT-REGISTERED (err u400))
(define-constant ERR-VAULT-NOT-REGISTERED (err u401))
(define-constant ERR-RESOURCE-ALREADY-EXISTS (err u402))
(define-constant ERR-ASSET-TRADING-SUSPENDED (err u403))
(define-constant ERR-VAULT-STATUS-INACTIVE (err u404))
(define-constant ERR-CONTRACT-OPERATIONS-PAUSED (err u405))

;; Precious metal classification identifiers
(define-constant metal-classification-gold u1)
(define-constant metal-classification-silver u2)
(define-constant metal-classification-platinum u3)
(define-constant metal-classification-palladium u4)

;; System configuration parameters
(define-constant maximum-fee-basis-points u1000)
(define-constant minimum-purity-basis-points u5000)
(define-constant maximum-purity-basis-points u10000)
(define-constant maximum-decimal-places u8)
(define-constant basis-point-denominator u10000)
(define-constant maximum-string-characters u100)
(define-constant cryptographic-hash-bytes u32)

;; Global contract state management
(define-data-var operations-paused-status bool false)
(define-data-var total-registered-asset-count uint u0)
(define-data-var platform-transaction-fee-basis-points uint u250)

;; Tokenized metal asset registry with complete metadata
(define-map tokenized-metal-assets
  { asset-identifier: uint }
  {
    asset-name: (string-ascii 50),
    ticker-symbol: (string-ascii 10),
    metal-classification: uint,
    purity-level-basis-points: uint,
    circulating-token-supply: uint,
    decimal-precision: uint,
    price-per-gram-micro-units: uint,
    trading-active-status: bool
  }
)

;; Account balances indexed by asset and owner
(define-map account-token-balances
  { asset-identifier: uint, account-holder: principal }
  uint
)

;; Delegated transfer allowances between accounts
(define-map transfer-allowances
  { asset-identifier: uint, token-owner: principal, approved-spender: principal }
  uint
)

;; Physical vault facility records with custody information
(define-map physical-vault-facilities
  { vault-identifier: uint }
  {
    stored-metal-classification: uint,
    physical-metal-grams: uint,
    geographical-location: (string-ascii 100),
    custody-provider: (string-ascii 100),
    audit-verification-hash: (buff 32),
    last-audit-block-height: uint,
    operational-status: bool
  }
)

;; Authorized token minting principals
(define-map authorized-minters
  principal
  bool
)

;; Authorized vault audit principals
(define-map authorized-auditors
  principal
  bool
)

;; Vault access permissions per user
(define-map vault-access-permissions
  { user-principal: principal, vault-identifier: uint }
  bool
)

;; Retrieves complete asset configuration and metadata
(define-read-only (get-asset-details (asset-identifier uint))
  (map-get? tokenized-metal-assets { asset-identifier: asset-identifier })
)

;; Queries account token balance for specific asset
(define-read-only (get-account-balance (asset-identifier uint) (account-holder principal))
  (default-to u0 (map-get? account-token-balances { asset-identifier: asset-identifier, account-holder: account-holder }))
)

;; Retrieves approved spending allowance between parties
(define-read-only (get-spending-allowance (asset-identifier uint) (token-owner principal) (approved-spender principal))
  (default-to u0 (map-get? transfer-allowances { asset-identifier: asset-identifier, token-owner: token-owner, approved-spender: approved-spender }))
)

;; Queries vault facility information and status
(define-read-only (get-vault-information (vault-identifier uint))
  (map-get? physical-vault-facilities { vault-identifier: vault-identifier })
)

;; Calculates total circulating supply for asset
(define-read-only (get-circulating-supply (asset-identifier uint))
  (match (map-get? tokenized-metal-assets { asset-identifier: asset-identifier })
    asset-record (get circulating-token-supply asset-record)
    u0
  )
)

;; Checks if contract operations are currently paused
(define-read-only (get-contract-paused-status)
  (var-get operations-paused-status)
)

;; Verifies if principal has minting authorization
(define-read-only (check-minter-authorization (user-principal principal))
  (default-to false (map-get? authorized-minters user-principal))
)

;; Verifies if principal has auditing authorization
(define-read-only (check-auditor-authorization (user-principal principal))
  (default-to false (map-get? authorized-auditors user-principal))
)

;; Retrieves current platform transaction fee rate
(define-read-only (get-current-platform-fee)
  (var-get platform-transaction-fee-basis-points)
)

;; Computes platform fee for given transaction amount
(define-read-only (compute-transaction-fee (transaction-amount uint))
  (/ (* transaction-amount (var-get platform-transaction-fee-basis-points)) basis-point-denominator)
)

;; Verifies user access permission for specific vault
(define-read-only (verify-vault-access-permission (user-principal principal) (vault-identifier uint))
  (default-to false (map-get? vault-access-permissions { user-principal: user-principal, vault-identifier: vault-identifier }))
)

;; Returns total count of registered assets
(define-read-only (get-total-asset-count)
  (var-get total-registered-asset-count)
)

;; Validates metal classification identifier is recognized
(define-private (validate-metal-classification (metal-classification uint))
  (or (is-eq metal-classification metal-classification-gold)
      (or (is-eq metal-classification metal-classification-silver)
          (or (is-eq metal-classification metal-classification-platinum)
              (is-eq metal-classification metal-classification-palladium))))
)

;; Verifies transaction sender is contract administrator
(define-private (verify-administrator-privileges)
  (is-eq tx-sender contract-administrator)
)

;; Checks if asset identifier exists in registry
(define-private (check-asset-registration (asset-identifier uint))
  (is-some (map-get? tokenized-metal-assets { asset-identifier: asset-identifier }))
)

;; Verifies asset is currently active for trading
(define-private (verify-asset-trading-status (asset-identifier uint))
  (match (map-get? tokenized-metal-assets { asset-identifier: asset-identifier })
    asset-record (get trading-active-status asset-record)
    false
  )
)

;; Updates account balance in storage map
(define-private (update-account-balance (asset-identifier uint) (account-holder principal) (new-balance-amount uint))
  (map-set account-token-balances { asset-identifier: asset-identifier, account-holder: account-holder } new-balance-amount)
)

;; Updates total circulating supply for asset
(define-private (update-circulating-supply (asset-identifier uint) (new-supply-amount uint))
  (map-set tokenized-metal-assets 
    { asset-identifier: asset-identifier }
    (merge 
      (unwrap-panic (map-get? tokenized-metal-assets { asset-identifier: asset-identifier }))
      { circulating-token-supply: new-supply-amount }
    )
  )
)

;; Validates principal is not standard burn address
(define-private (validate-principal-address (user-principal principal))
  (not (is-eq user-principal 'SP000000000000000000002Q6VF78))
)

;; Verifies string has non-zero length
(define-private (validate-string-not-empty (text-input (string-ascii 100)))
  (> (len text-input) u0)
)

;; Validates asset name meets length requirements
(define-private (validate-asset-name-length (asset-name (string-ascii 50)))
  (and (> (len asset-name) u0) (<= (len asset-name) u50))
)

;; Validates ticker symbol meets length requirements
(define-private (validate-symbol-length (ticker-symbol (string-ascii 10)))
  (and (> (len ticker-symbol) u0) (<= (len ticker-symbol) u10))
)

;; Validates vault identifier is positive integer
(define-private (validate-vault-identifier (vault-identifier uint))
  (> vault-identifier u0)
)

;; Validates amount is greater than zero
(define-private (validate-positive-amount (amount-value uint))
  (> amount-value u0)
)

;; Validates cryptographic hash buffer length
(define-private (validate-hash-buffer (hash-buffer (buff 32)))
  (is-eq (len hash-buffer) cryptographic-hash-bytes)
)

;; Suspends all contract operations for emergency situations
(define-public (pause-all-operations)
  (begin
    (asserts! (verify-administrator-privileges) ERR-ADMINISTRATOR-ONLY)
    (var-set operations-paused-status true)
    (print { event: "contract-paused", administrator: tx-sender })
    (ok true)
  )
)

;; Resumes normal contract operations after pause
(define-public (resume-all-operations)
  (begin
    (asserts! (verify-administrator-privileges) ERR-ADMINISTRATOR-ONLY)
    (var-set operations-paused-status false)
    (print { event: "contract-resumed", administrator: tx-sender })
    (ok true)
  )
)

;; Updates platform transaction fee rate with validation
(define-public (update-platform-fee (new-fee-basis-points uint))
  (begin
    (asserts! (verify-administrator-privileges) ERR-ADMINISTRATOR-ONLY)
    (asserts! (<= new-fee-basis-points maximum-fee-basis-points) ERR-AMOUNT-INVALID)
    (var-set platform-transaction-fee-basis-points new-fee-basis-points)
    (print { event: "platform-fee-updated", new-fee: new-fee-basis-points })
    (ok true)
  )
)

;; Grants minting authorization to principal
(define-public (authorize-minter (minter-principal principal))
  (begin
    (asserts! (verify-administrator-privileges) ERR-ADMINISTRATOR-ONLY)
    (asserts! (validate-principal-address minter-principal) ERR-PRINCIPAL-INVALID)
    (map-set authorized-minters minter-principal true)
    (print { event: "minter-authorized", minter: minter-principal })
    (ok true)
  )
)

;; Revokes minting authorization from principal
(define-public (revoke-minter-authorization (minter-principal principal))
  (begin
    (asserts! (verify-administrator-privileges) ERR-ADMINISTRATOR-ONLY)
    (asserts! (validate-principal-address minter-principal) ERR-PRINCIPAL-INVALID)
    (map-delete authorized-minters minter-principal)
    (print { event: "minter-revoked", minter: minter-principal })
    (ok true)
  )
)

;; Grants auditing authorization to principal
(define-public (authorize-auditor (auditor-principal principal))
  (begin
    (asserts! (verify-administrator-privileges) ERR-ADMINISTRATOR-ONLY)
    (asserts! (validate-principal-address auditor-principal) ERR-PRINCIPAL-INVALID)
    (map-set authorized-auditors auditor-principal true)
    (print { event: "auditor-authorized", auditor: auditor-principal })
    (ok true)
  )
)

;; Revokes auditing authorization from principal
(define-public (revoke-auditor-authorization (auditor-principal principal))
  (begin
    (asserts! (verify-administrator-privileges) ERR-ADMINISTRATOR-ONLY)
    (asserts! (validate-principal-address auditor-principal) ERR-PRINCIPAL-INVALID)
    (map-delete authorized-auditors auditor-principal)
    (print { event: "auditor-revoked", auditor: auditor-principal })
    (ok true)
  )
)

;; Registers new tokenized precious metal asset with full metadata
(define-public (register-metal-asset 
  (asset-name (string-ascii 50))
  (ticker-symbol (string-ascii 10))
  (metal-classification uint)
  (purity-level-basis-points uint)
  (decimal-precision uint)
  (initial-price-per-gram uint)
)
  (let
    (
      (next-asset-identifier (+ (var-get total-registered-asset-count) u1))
    )
    (asserts! (verify-administrator-privileges) ERR-ADMINISTRATOR-ONLY)
    (asserts! (not (var-get operations-paused-status)) ERR-CONTRACT-OPERATIONS-PAUSED)
    (asserts! (validate-asset-name-length asset-name) ERR-STRING-FORMAT-INVALID)
    (asserts! (validate-symbol-length ticker-symbol) ERR-STRING-FORMAT-INVALID)
    (asserts! (validate-metal-classification metal-classification) ERR-AMOUNT-INVALID)
    (asserts! (and (>= purity-level-basis-points minimum-purity-basis-points) (<= purity-level-basis-points maximum-purity-basis-points)) ERR-AMOUNT-INVALID)
    (asserts! (<= decimal-precision maximum-decimal-places) ERR-AMOUNT-INVALID)
    (asserts! (> initial-price-per-gram u0) ERR-PRICE-VALUE-INVALID)
    
    (map-set tokenized-metal-assets
      { asset-identifier: next-asset-identifier }
      {
        asset-name: asset-name,
        ticker-symbol: ticker-symbol,
        metal-classification: metal-classification,
        purity-level-basis-points: purity-level-basis-points,
        circulating-token-supply: u0,
        decimal-precision: decimal-precision,
        price-per-gram-micro-units: initial-price-per-gram,
        trading-active-status: true
      }
    )
    (var-set total-registered-asset-count next-asset-identifier)
    
    (print { 
      event: "asset-registered", 
      asset-id: next-asset-identifier,
      name: asset-name,
      symbol: ticker-symbol 
    })
    (ok next-asset-identifier)
  )
)

;; Updates market price per gram for tokenized asset
(define-public (update-asset-price (asset-identifier uint) (new-price-per-gram uint))
  (begin
    (asserts! (verify-administrator-privileges) ERR-ADMINISTRATOR-ONLY)
    (asserts! (not (var-get operations-paused-status)) ERR-CONTRACT-OPERATIONS-PAUSED)
    (asserts! (check-asset-registration asset-identifier) ERR-ASSET-NOT-REGISTERED)
    (asserts! (> new-price-per-gram u0) ERR-PRICE-VALUE-INVALID)
    
    (map-set tokenized-metal-assets
      { asset-identifier: asset-identifier }
      (merge 
        (unwrap-panic (map-get? tokenized-metal-assets { asset-identifier: asset-identifier }))
        { price-per-gram-micro-units: new-price-per-gram }
      )
    )
    
    (print { 
      event: "price-updated", 
      asset-id: asset-identifier, 
      new-price: new-price-per-gram 
    })
    (ok true)
  )
)

;; Suspends trading operations for specific asset
(define-public (suspend-asset-trading (asset-identifier uint))
  (begin
    (asserts! (verify-administrator-privileges) ERR-ADMINISTRATOR-ONLY)
    (asserts! (check-asset-registration asset-identifier) ERR-ASSET-NOT-REGISTERED)
    
    (map-set tokenized-metal-assets
      { asset-identifier: asset-identifier }
      (merge 
        (unwrap-panic (map-get? tokenized-metal-assets { asset-identifier: asset-identifier }))
        { trading-active-status: false }
      )
    )
    
    (print { event: "asset-suspended", asset-id: asset-identifier })
    (ok true)
  )
)

;; Reactivates trading operations for specific asset
(define-public (reactivate-asset-trading (asset-identifier uint))
  (begin
    (asserts! (verify-administrator-privileges) ERR-ADMINISTRATOR-ONLY)
    (asserts! (check-asset-registration asset-identifier) ERR-ASSET-NOT-REGISTERED)
    
    (map-set tokenized-metal-assets
      { asset-identifier: asset-identifier }
      (merge 
        (unwrap-panic (map-get? tokenized-metal-assets { asset-identifier: asset-identifier }))
        { trading-active-status: true }
      )
    )
    
    (print { event: "asset-reactivated", asset-id: asset-identifier })
    (ok true)
  )
)

;; Registers new physical vault facility with custody details
(define-public (register-vault-facility
  (vault-identifier uint)
  (metal-classification uint)
  (physical-metal-grams uint)
  (geographical-location (string-ascii 100))
  (custody-provider (string-ascii 100))
  (audit-verification-hash (buff 32))
)
  (begin
    (asserts! (or (verify-administrator-privileges) (check-minter-authorization tx-sender)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (var-get operations-paused-status)) ERR-CONTRACT-OPERATIONS-PAUSED)
    (asserts! (validate-vault-identifier vault-identifier) ERR-VAULT-IDENTIFIER-INVALID)
    (asserts! (check-asset-registration metal-classification) ERR-ASSET-NOT-REGISTERED)
    (asserts! (verify-asset-trading-status metal-classification) ERR-ASSET-TRADING-SUSPENDED)
    (asserts! (validate-positive-amount physical-metal-grams) ERR-AMOUNT-INVALID)
    (asserts! (validate-string-not-empty geographical-location) ERR-STRING-FORMAT-INVALID)
    (asserts! (validate-string-not-empty custody-provider) ERR-STRING-FORMAT-INVALID)
    (asserts! (validate-hash-buffer audit-verification-hash) ERR-BUFFER-FORMAT-INVALID)
    (asserts! (is-none (map-get? physical-vault-facilities { vault-identifier: vault-identifier })) ERR-RESOURCE-ALREADY-EXISTS)
    
    (map-set physical-vault-facilities
      { vault-identifier: vault-identifier }
      {
        stored-metal-classification: metal-classification,
        physical-metal-grams: physical-metal-grams,
        geographical-location: geographical-location,
        custody-provider: custody-provider,
        audit-verification-hash: audit-verification-hash,
        last-audit-block-height: block-height,
        operational-status: true
      }
    )
    
    (print { 
      event: "vault-registered", 
      vault-id: vault-identifier,
      metal-type: metal-classification,
      metal-grams: physical-metal-grams 
    })
    (ok true)
  )
)

;; Records completion of vault audit with block height timestamp
(define-public (record-vault-audit (vault-identifier uint))
  (begin
    (asserts! (check-auditor-authorization tx-sender) ERR-AUDITOR-PRIVILEGE-REQUIRED)
    (asserts! (not (var-get operations-paused-status)) ERR-CONTRACT-OPERATIONS-PAUSED)
    (asserts! (validate-vault-identifier vault-identifier) ERR-VAULT-IDENTIFIER-INVALID)
    (asserts! (is-some (map-get? physical-vault-facilities { vault-identifier: vault-identifier })) ERR-VAULT-NOT-REGISTERED)
    
    (map-set physical-vault-facilities
      { vault-identifier: vault-identifier }
      (merge 
        (unwrap-panic (map-get? physical-vault-facilities { vault-identifier: vault-identifier }))
        { last-audit-block-height: block-height }
      )
    )
    
    (print { 
      event: "vault-audited", 
      vault-id: vault-identifier, 
      auditor: tx-sender,
      block-height: block-height 
    })
    (ok true)
  )
)

;; Grants vault access permission to user principal
(define-public (grant-vault-access (user-principal principal) (vault-identifier uint))
  (begin
    (asserts! (verify-administrator-privileges) ERR-ADMINISTRATOR-ONLY)
    (asserts! (validate-principal-address user-principal) ERR-PRINCIPAL-INVALID)
    (asserts! (validate-vault-identifier vault-identifier) ERR-VAULT-IDENTIFIER-INVALID)
    (asserts! (is-some (map-get? physical-vault-facilities { vault-identifier: vault-identifier })) ERR-VAULT-NOT-REGISTERED)
    
    (map-set vault-access-permissions { user-principal: user-principal, vault-identifier: vault-identifier } true)
    
    (print { 
      event: "vault-access-granted", 
      user: user-principal, 
      vault-id: vault-identifier 
    })
    (ok true)
  )
)

;; Revokes vault access permission from user principal
(define-public (revoke-vault-access (user-principal principal) (vault-identifier uint))
  (begin
    (asserts! (verify-administrator-privileges) ERR-ADMINISTRATOR-ONLY)
    (asserts! (validate-principal-address user-principal) ERR-PRINCIPAL-INVALID)
    (asserts! (validate-vault-identifier vault-identifier) ERR-VAULT-IDENTIFIER-INVALID)
    
    (map-delete vault-access-permissions { user-principal: user-principal, vault-identifier: vault-identifier })
    
    (print { 
      event: "vault-access-revoked", 
      user: user-principal, 
      vault-id: vault-identifier 
    })
    (ok true)
  )
)

;; Mints new tokens with automatic platform fee deduction
(define-public (mint-tokens (asset-identifier uint) (gross-mint-amount uint) (recipient-principal principal))
  (let
    (
      (recipient-current-balance (get-account-balance asset-identifier recipient-principal))
      (asset-current-supply (get-circulating-supply asset-identifier))
      (platform-fee-amount (compute-transaction-fee gross-mint-amount))
      (net-recipient-amount (- gross-mint-amount platform-fee-amount))
    )
    (asserts! (or (verify-administrator-privileges) (check-minter-authorization tx-sender)) ERR-MINTER-PRIVILEGE-REQUIRED)
    (asserts! (not (var-get operations-paused-status)) ERR-CONTRACT-OPERATIONS-PAUSED)
    (asserts! (check-asset-registration asset-identifier) ERR-ASSET-NOT-REGISTERED)
    (asserts! (verify-asset-trading-status asset-identifier) ERR-ASSET-TRADING-SUSPENDED)
    (asserts! (validate-positive-amount gross-mint-amount) ERR-AMOUNT-INVALID)
    (asserts! (validate-principal-address recipient-principal) ERR-RECIPIENT-INVALID)
    
    (update-account-balance asset-identifier recipient-principal (+ recipient-current-balance net-recipient-amount))
    (update-circulating-supply asset-identifier (+ asset-current-supply gross-mint-amount))
    
    (if (> platform-fee-amount u0)
      (update-account-balance asset-identifier contract-administrator 
        (+ (get-account-balance asset-identifier contract-administrator) platform-fee-amount))
      true
    )
    
    (print { 
      event: "tokens-minted", 
      asset-id: asset-identifier, 
      gross-amount: gross-mint-amount,
      net-amount: net-recipient-amount, 
      fee: platform-fee-amount, 
      recipient: recipient-principal,
      minter: tx-sender
    })
    (ok net-recipient-amount)
  )
)

;; Burns tokens from circulation reducing total supply
(define-public (burn-tokens (asset-identifier uint) (burn-amount uint))
  (let
    (
      (sender-current-balance (get-account-balance asset-identifier tx-sender))
      (asset-current-supply (get-circulating-supply asset-identifier))
    )
    (asserts! (not (var-get operations-paused-status)) ERR-CONTRACT-OPERATIONS-PAUSED)
    (asserts! (check-asset-registration asset-identifier) ERR-ASSET-NOT-REGISTERED)
    (asserts! (validate-positive-amount burn-amount) ERR-AMOUNT-INVALID)
    (asserts! (>= sender-current-balance burn-amount) ERR-BALANCE-INSUFFICIENT)
    
    (update-account-balance asset-identifier tx-sender (- sender-current-balance burn-amount))
    (update-circulating-supply asset-identifier (- asset-current-supply burn-amount))
    
    (print { 
      event: "tokens-burned", 
      asset-id: asset-identifier, 
      amount: burn-amount, 
      burner: tx-sender 
    })
    (ok true)
  )
)

;; Transfers tokens from sender to recipient account
(define-public (transfer-tokens (asset-identifier uint) (transfer-amount uint) (recipient-principal principal))
  (let
    (
      (sender-current-balance (get-account-balance asset-identifier tx-sender))
      (recipient-current-balance (get-account-balance asset-identifier recipient-principal))
    )
    (asserts! (not (var-get operations-paused-status)) ERR-CONTRACT-OPERATIONS-PAUSED)
    (asserts! (check-asset-registration asset-identifier) ERR-ASSET-NOT-REGISTERED)
    (asserts! (verify-asset-trading-status asset-identifier) ERR-ASSET-TRADING-SUSPENDED)
    (asserts! (validate-positive-amount transfer-amount) ERR-AMOUNT-INVALID)
    (asserts! (>= sender-current-balance transfer-amount) ERR-BALANCE-INSUFFICIENT)
    (asserts! (not (is-eq recipient-principal tx-sender)) ERR-SELF-TRANSFER-PROHIBITED)
    (asserts! (validate-principal-address recipient-principal) ERR-RECIPIENT-INVALID)
    
    (update-account-balance asset-identifier tx-sender (- sender-current-balance transfer-amount))
    (update-account-balance asset-identifier recipient-principal (+ recipient-current-balance transfer-amount))
    
    (print { 
      event: "tokens-transferred", 
      asset-id: asset-identifier, 
      amount: transfer-amount, 
      sender: tx-sender, 
      recipient: recipient-principal 
    })
    (ok true)
  )
)

;; Approves spending allowance for designated spender principal
(define-public (approve-spender (asset-identifier uint) (spender-principal principal) (allowance-amount uint))
  (begin
    (asserts! (not (var-get operations-paused-status)) ERR-CONTRACT-OPERATIONS-PAUSED)
    (asserts! (check-asset-registration asset-identifier) ERR-ASSET-NOT-REGISTERED)
    (asserts! (not (is-eq spender-principal tx-sender)) ERR-SELF-TRANSFER-PROHIBITED)
    (asserts! (validate-principal-address spender-principal) ERR-PRINCIPAL-INVALID)
    (asserts! (>= allowance-amount u0) ERR-AMOUNT-INVALID)
    
    (map-set transfer-allowances 
      { asset-identifier: asset-identifier, token-owner: tx-sender, approved-spender: spender-principal }
      allowance-amount
    )
    
    (print { 
      event: "allowance-approved", 
      asset-id: asset-identifier, 
      owner: tx-sender, 
      spender: spender-principal, 
      amount: allowance-amount 
    })
    (ok true)
  )
)

;; Executes transfer using pre-approved spending allowance
(define-public (transfer-from-allowance (asset-identifier uint) (token-owner principal) (recipient-principal principal) (transfer-amount uint))
  (let
    (
      (owner-current-balance (get-account-balance asset-identifier token-owner))
      (recipient-current-balance (get-account-balance asset-identifier recipient-principal))
      (spender-current-allowance (get-spending-allowance asset-identifier token-owner tx-sender))
    )
    (asserts! (not (var-get operations-paused-status)) ERR-CONTRACT-OPERATIONS-PAUSED)
    (asserts! (check-asset-registration asset-identifier) ERR-ASSET-NOT-REGISTERED)
    (asserts! (verify-asset-trading-status asset-identifier) ERR-ASSET-TRADING-SUSPENDED)
    (asserts! (validate-positive-amount transfer-amount) ERR-AMOUNT-INVALID)
    (asserts! (>= owner-current-balance transfer-amount) ERR-BALANCE-INSUFFICIENT)
    (asserts! (>= spender-current-allowance transfer-amount) ERR-ALLOWANCE-LIMIT-EXCEEDED)
    (asserts! (not (is-eq recipient-principal token-owner)) ERR-SELF-TRANSFER-PROHIBITED)
    (asserts! (validate-principal-address token-owner) ERR-PRINCIPAL-INVALID)
    (asserts! (validate-principal-address recipient-principal) ERR-RECIPIENT-INVALID)
    
    (update-account-balance asset-identifier token-owner (- owner-current-balance transfer-amount))
    (update-account-balance asset-identifier recipient-principal (+ recipient-current-balance transfer-amount))
    
    (map-set transfer-allowances 
      { asset-identifier: asset-identifier, token-owner: token-owner, approved-spender: tx-sender }
      (- spender-current-allowance transfer-amount)
    )
    
    (print { 
      event: "tokens-transferred-from-allowance", 
      asset-id: asset-identifier, 
      amount: transfer-amount, 
      owner: token-owner, 
      recipient: recipient-principal, 
      spender: tx-sender 
    })
    (ok true)
  )
)

;; Mints tokens backed by physical vault metal reserves
(define-public (mint-from-vault-reserves (vault-identifier uint) (mint-amount uint) (recipient-principal principal))
  (let
    (
      (vault-data (unwrap! (map-get? physical-vault-facilities { vault-identifier: vault-identifier }) ERR-VAULT-NOT-REGISTERED))
      (asset-identifier (get stored-metal-classification vault-data))
      (available-metal-grams (get physical-metal-grams vault-data))
    )
    (asserts! (or (verify-administrator-privileges) (verify-vault-access-permission tx-sender vault-identifier)) ERR-VAULT-ACCESS-DENIED)
    (asserts! (not (var-get operations-paused-status)) ERR-CONTRACT-OPERATIONS-PAUSED)
    (asserts! (validate-vault-identifier vault-identifier) ERR-VAULT-IDENTIFIER-INVALID)
    (asserts! (validate-positive-amount mint-amount) ERR-AMOUNT-INVALID)
    (asserts! (validate-principal-address recipient-principal) ERR-RECIPIENT-INVALID)
    (asserts! (get operational-status vault-data) ERR-VAULT-STATUS-INACTIVE)
    (asserts! (>= available-metal-grams mint-amount) ERR-VAULT-METAL-INSUFFICIENT)
    
    (map-set physical-vault-facilities
      { vault-identifier: vault-identifier }
      (merge vault-data { physical-metal-grams: (- available-metal-grams mint-amount) })
    )
    
    (try! (mint-tokens asset-identifier mint-amount recipient-principal))
    
    (print { 
      event: "vault-backed-tokens-minted", 
      vault-id: vault-identifier, 
      asset-id: asset-identifier, 
      amount: mint-amount, 
      recipient: recipient-principal,
      operator: tx-sender
    })
    (ok true)
  )
)

;; Initialize contract with administrator privileges for minting and auditing
(map-set authorized-minters contract-administrator true)
(map-set authorized-auditors contract-administrator true)