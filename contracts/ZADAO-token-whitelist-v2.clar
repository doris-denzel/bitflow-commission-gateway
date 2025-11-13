;; Mock Token Whitelist Contract
;; This is a simple mock implementation for testing purposes

;; Storage for whitelisted tokens
(define-map token-whitelist principal bool)

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Error constants
(define-constant ERR_UNAUTHORIZED (err u1))
(define-constant ERR_NOT_FOUND (err u2))

;; Check if a token is enabled
(define-read-only (is-token-enabled (token principal))
  (ok (default-to false (map-get? token-whitelist token)))
)

;; Add a token to the whitelist (owner only)
(define-public (add-token (token principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
    (ok (map-set token-whitelist token true))
  )
)

;; Remove a token from the whitelist (owner only)
(define-public (remove-token (token principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
    (ok (map-set token-whitelist token false))
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok (var-get contract-owner))
)
