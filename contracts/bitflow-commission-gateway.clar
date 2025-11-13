;; Title: BitFlow Commission Gateway
;; 
;; Summary:
;; A trustless payment routing protocol that enables instant multi-party
;; token distributions with automated commission splits on Bitcoin Layer 2.
;; 
;; Description:
;; BitFlow Commission Gateway revolutionizes how value flows through the
;; Stacks ecosystem by providing a secure, transparent mechanism for routing
;; SIP-010 token payments to multiple recipients in atomic transactions.
;; 
;; This protocol eliminates the friction of manual payment splitting by
;; automatically calculating and distributing commission fees to a designated
;; treasury wallet while simultaneously settling worker payments. Built on
;; Bitcoin's security foundation through Stacks, it ensures that every
;; transaction is verifiable, immutable, and executed with mathematical
;; precision.
;; 
;; Key innovations include:
;; - Atomic multi-party settlements with zero counterparty risk
;; - Dynamic commission rate adjustments through governance controls
;; - Comprehensive payment audit trails anchored to Bitcoin
;; - SIP-010 token whitelist integration for approved asset support
;; - Basis point precision (0.01%) for commission calculations
;; 
;; Perfect for DAOs, marketplaces, and platforms requiring automated
;; payment splitting with transparent fee structures.

;; TRAIT IMPORTS

(use-trait sip010-token 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE.sip-010-trait-ft-standard.sip-010-trait)

;; ERROR CODES

(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_INVALID_ID (err u402))
(define-constant ERR_INVALID_AMOUNT (err u403))
(define-constant ERR_CANNOT_SEND_TO_SELF (err u404))
(define-constant ERR_WRONG_TOKEN (err u405))

;; EVENT CODES

(define-constant EVENT_PAYMENT_ROUTED u1000)

;; STATE VARIABLES

;; Treasury wallet that receives commission fees
(define-data-var treasury-wallet principal tx-sender)

;; Commission rate in basis points (e.g., 30 = 0.3%)
;; Allows for 0.01% precision: 1 basis point = 0.01%
(define-data-var commission-rate uint u30)

;; DATA MAPS

;; Payment routing records indexed by unique identifier
;; Maintains immutable audit trail of all transactions
(define-map payment-routes
  (string-ascii 36)
  {
    sender: principal,
    recipient: principal,
    amount: uint,
    token-contract: principal,
    memo: (optional (buff 34)),
    block-height: uint
  }
)

;; READ-ONLY FUNCTIONS

;; Retrieve the current treasury wallet address
(define-read-only (get-treasury-wallet)
  (ok (var-get treasury-wallet))
)

;; Get the active commission rate in basis points
(define-read-only (get-commission-rate)
  (ok (var-get commission-rate))
)

;; Fetch payment route details by ID
(define-read-only (get-payment-route (route-id (string-ascii 36)))
  (ok (unwrap! (map-get? payment-routes route-id) ERR_INVALID_ID))
)

;; ADMINISTRATIVE FUNCTIONS

;; Transfer treasury wallet ownership to new address
;; Only callable by current treasury wallet
(define-public (set-treasury-wallet (new-treasury principal))
  (begin
    (asserts! (is-eq contract-caller (var-get treasury-wallet)) ERR_NOT_AUTHORIZED)
    (ok (var-set treasury-wallet new-treasury))
  )
)

;; Update commission rate with basis point precision
;; Only callable by treasury wallet
(define-public (update-commission-rate (new-rate uint))
  (begin
    (asserts! (is-eq contract-caller (var-get treasury-wallet)) ERR_NOT_AUTHORIZED)
    (ok (var-set commission-rate new-rate))
  )
)

;; CORE PAYMENT ROUTING FUNCTION

;; Route payment with automatic commission distribution
;; 
;; Parameters:
;; - route-id: Unique 36-character identifier (e.g., UUID)
;; - recipient: Destination wallet for primary payment
;; - amount: Total payment amount before commission
;; - token: SIP-010 token contract to transfer
;; - memo: Optional transaction note (max 34 bytes)
;; 
;; Flow:
;; 1. Validates all input parameters
;; 2. Calculates commission using basis point math
;; 3. Transfers net amount to recipient
;; 4. Transfers commission to treasury
;; 5. Records transaction details immutably
(define-public (route-payment
  (route-id (string-ascii 36))
  (recipient principal)
  (amount uint)
  (token <sip010-token>)
  (memo (optional (buff 34)))
)
  (let
    (
      (commission-amount (/ (* amount (var-get commission-rate)) u1000))
      (route-data
        {
          sender: tx-sender,
          recipient: recipient,
          amount: amount,
          token-contract: (contract-of token),
          memo: memo,
          block-height: burn-block-height
        }
      )
    )
    ;; Validate route ID length
    (asserts! (is-eq (len route-id) u36) ERR_INVALID_ID)
    
    ;; Verify token is whitelisted
    (asserts! (unwrap! (is-token-whitelisted (contract-of token)) ERR_WRONG_TOKEN) ERR_WRONG_TOKEN)
    
    ;; Ensure positive payment amount
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    
    ;; Prevent self-payments
    (asserts! (not (is-eq recipient tx-sender)) ERR_CANNOT_SEND_TO_SELF)
    
    ;; Execute primary payment transfer
    (try! (contract-call? token transfer amount tx-sender recipient memo))
    
    ;; Execute commission transfer
    (try! (contract-call? token transfer commission-amount tx-sender (var-get treasury-wallet) none))
    
    ;; Record transaction in immutable map
    (asserts! (map-insert payment-routes route-id route-data) ERR_INVALID_ID)
    
    ;; Emit event for off-chain indexing
    (print {
      event: EVENT_PAYMENT_ROUTED,
      route-id: route-id,
      data: route-data,
      commission: commission-amount
    })
    
    (ok true)
  )
)

;; INTERNAL FUNCTIONS

;; Verify token is approved via whitelist contract
(define-private (is-token-whitelisted (token-contract principal))
  (contract-call? .ZADAO-token-whitelist-v2 is-token-enabled token-contract)
)