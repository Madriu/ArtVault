;; title: ArtVault
;; version: 1.0.0
;; summary: Synthetic assets smart contract for fine art and collectibles price exposure
;; description: ArtVault allows users to mint synthetic tokens that track the price of traditional assets like fine art and collectibles

;; traits
;;

;; token definitions
(define-fungible-token syn-art)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-INSUFFICIENT-COLLATERAL (err u103))
(define-constant ERR-ASSET-NOT-FOUND (err u104))
(define-constant ERR-PRICE-STALE (err u105))
(define-constant ERR-LIQUIDATION-RATIO (err u106))
(define-constant ERR-INSUFFICIENT-BALANCE (err u107))

;; Collateral ratio (150% = 1.5 * 10000 = 15000)
(define-constant COLLATERAL-RATIO u15000)
(define-constant LIQUIDATION-RATIO u12000)
(define-constant BASIS-POINTS u10000)

;; data vars
(define-data-var contract-owner principal CONTRACT-OWNER)
(define-data-var total-collateral uint u0)
(define-data-var emergency-shutdown bool false)

;; data maps
;; Asset information: name -> {price, last-update, is-active}
(define-map assets 
  { asset-name: (string-ascii 64) }
  { 
    price: uint,
    last-update: uint,
    is-active: bool
  }
)

;; User positions: user -> {collateral-amount, debt-amount}
(define-map user-positions
  { user: principal }
  {
    collateral-amount: uint,
    debt-amount: uint
  }
)

;; Oracle operators authorized to update prices
(define-map oracle-operators principal bool)

;; private functions

;; Check if contract is not in emergency shutdown
(define-private (check-not-shutdown)
  (not (var-get emergency-shutdown))
)

;; public functions

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
    (var-set contract-owner new-owner)
    (ok new-owner)
  )
)

;; Initialize an asset with initial price
(define-public (add-asset (asset-name (string-ascii 64)) (initial-price uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
    (asserts! (> initial-price u0) ERR-INVALID-AMOUNT)
    (ok (map-set assets
      { asset-name: asset-name }
      {
        price: initial-price,
        last-update: block-height,
        is-active: true
      }
    ))
  )
)

;; Add or remove oracle operator
(define-public (set-oracle-operator (operator principal) (is-operator bool))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
    (ok (map-set oracle-operators operator is-operator))
  )
)

;; Update asset price (oracle function)
(define-public (update-price (asset-name (string-ascii 64)) (new-price uint))
  (let (
    (is-oracle (default-to false (map-get? oracle-operators tx-sender)))
    (asset-data (map-get? assets { asset-name: asset-name }))
  )
    (asserts! (or is-oracle (is-eq tx-sender (var-get contract-owner))) ERR-NOT-AUTHORIZED)
    (asserts! (is-some asset-data) ERR-ASSET-NOT-FOUND)
    (asserts! (> new-price u0) ERR-INVALID-AMOUNT)
    (ok (map-set assets
      { asset-name: asset-name }
      {
        price: new-price,
        last-update: block-height,
        is-active: (get is-active (unwrap-panic asset-data))
      }
    ))
  )
)

;; Emergency shutdown (owner only)
(define-public (emergency-shutdown-toggle)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
    (var-set emergency-shutdown true)
    (ok true)
  )
)

;; Deposit STX as collateral
(define-public (deposit-collateral (amount uint))
  (let (
    (current-position (default-to 
      { collateral-amount: u0, debt-amount: u0 } 
      (map-get? user-positions { user: tx-sender })
    ))
  )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (check-not-shutdown) ERR-NOT-AUTHORIZED)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update user position
    (map-set user-positions
      { user: tx-sender }
      {
        collateral-amount: (+ (get collateral-amount current-position) amount),
        debt-amount: (get debt-amount current-position)
      }
    )
    
    ;; Update total collateral
    (var-set total-collateral (+ (var-get total-collateral) amount))
    (ok amount)
  )
)

;; Mint synthetic tokens against collateral
(define-public (mint-synthetic (asset-name (string-ascii 64)) (amount uint))
  (let (
    (user-position (default-to 
      { collateral-amount: u0, debt-amount: u0 } 
      (map-get? user-positions { user: tx-sender })
    ))
    (asset-data (map-get? assets { asset-name: asset-name }))
    (asset-price (get price (unwrap! asset-data ERR-ASSET-NOT-FOUND)))
    (required-collateral (/ (* amount asset-price COLLATERAL-RATIO) BASIS-POINTS))
  )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (check-not-shutdown) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active (unwrap! asset-data ERR-ASSET-NOT-FOUND)) ERR-ASSET-NOT-FOUND)
    
    ;; Check collateral is sufficient
    (asserts! (>= (get collateral-amount user-position) required-collateral) ERR-INSUFFICIENT-COLLATERAL)
    
    ;; Mint synthetic tokens
    (try! (ft-mint? syn-art amount tx-sender))
    
    ;; Update user debt
    (map-set user-positions
      { user: tx-sender }
      {
        collateral-amount: (get collateral-amount user-position),
        debt-amount: (+ (get debt-amount user-position) amount)
      }
    )
    
    (ok amount)
  )
)

;; Burn synthetic tokens to reduce debt
(define-public (burn-synthetic (amount uint))
  (let (
    (user-position (default-to 
      { collateral-amount: u0, debt-amount: u0 } 
      (map-get? user-positions { user: tx-sender })
    ))
  )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= (get debt-amount user-position) amount) ERR-INSUFFICIENT-BALANCE)
    
    ;; Burn synthetic tokens
    (try! (ft-burn? syn-art amount tx-sender))
    
    ;; Update user debt
    (map-set user-positions
      { user: tx-sender }
      {
        collateral-amount: (get collateral-amount user-position),
        debt-amount: (- (get debt-amount user-position) amount)
      }
    )
    
    (ok amount)
  )
)

;; Withdraw collateral (only if debt allows it)
(define-public (withdraw-collateral (amount uint))
  (let (
    (user-position (default-to 
      { collateral-amount: u0, debt-amount: u0 } 
      (map-get? user-positions { user: tx-sender })
    ))
    (remaining-collateral (- (get collateral-amount user-position) amount))
  )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= (get collateral-amount user-position) amount) ERR-INSUFFICIENT-COLLATERAL)
    
    ;; If user has debt, check collateral ratio
    (if (> (get debt-amount user-position) u0)
      (asserts! (>= (* remaining-collateral BASIS-POINTS) 
                   (* (get debt-amount user-position) COLLATERAL-RATIO)) 
                ERR-LIQUIDATION-RATIO)
      true
    )
    
    ;; Transfer STX back to user from contract
    (try! (as-contract (stx-transfer? amount (as-contract tx-sender) tx-sender)))
    
    ;; Update user position
    (map-set user-positions
      { user: tx-sender }
      {
        collateral-amount: remaining-collateral,
        debt-amount: (get debt-amount user-position)
      }
    )
    
    ;; Update total collateral
    (var-set total-collateral (- (var-get total-collateral) amount))
    (ok amount)
  )
)

;; read only functions

;; Get asset information
(define-read-only (get-asset (asset-name (string-ascii 64)))
  (map-get? assets { asset-name: asset-name })
)

;; Get user position
(define-read-only (get-user-position (user principal))
  (map-get? user-positions { user: user })
)

;; Check if user is oracle operator
(define-read-only (is-oracle-operator (user principal))
  (default-to false (map-get? oracle-operators user))
)

;; Get synthetic token info
(define-read-only (get-balance (user principal))
  (ft-get-balance syn-art user)
)

(define-read-only (get-total-supply)
  (ft-get-supply syn-art)
)

;; Calculate collateral ratio for a user
(define-read-only (get-collateral-ratio (user principal))
  (let (
    (position (map-get? user-positions { user: user }))
  )
    (match position
      user-data 
        (if (> (get debt-amount user-data) u0)
          (some (/ (* (get collateral-amount user-data) BASIS-POINTS) (get debt-amount user-data)))
          none
        )
      none
    )
  )
)

;; Check if position is liquidatable (depends on get-collateral-ratio)
(define-read-only (is-liquidatable (user principal))
  (let (
    (ratio (get-collateral-ratio user))
  )
    (match ratio
      ratio-value (< ratio-value LIQUIDATION-RATIO)
      false
    )
  )
)