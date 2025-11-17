;; SatsBoost - Yield Aggregator for Stacks Ecosystem
;; Automatically allocates user funds to highest-yielding protocols

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-protocol-not-found (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-withdrawal-failed (err u104))
(define-constant err-protocol-exists (err u105))
(define-constant err-rebalance-failed (err u106))

;; Data Variables
(define-data-var total-value-locked uint u0)
(define-data-var protocol-count uint u0)
(define-data-var management-fee uint u50) ;; 0.5% in basis points

;; Data Maps
(define-map user-deposits principal uint)
(define-map user-shares principal uint)
(define-map total-shares-minted uint uint)

;; Protocol registry - stores whitelisted yield protocols
(define-map protocols 
  uint 
  {
    name: (string-ascii 50),
    apy: uint, ;; in basis points (e.g., 1000 = 10%)
    tvl: uint,
    is-active: bool,
    risk-score: uint ;; 1-10, 1 being lowest risk
  }
)

;; Protocol allocations - tracks how much is allocated to each protocol
(define-map protocol-allocations uint uint)

;; Read-only functions

(define-read-only (get-user-balance (user principal))
  (default-to u0 (map-get? user-deposits user))
)

(define-read-only (get-user-shares (user principal))
  (default-to u0 (map-get? user-shares user))
)

(define-read-only (get-total-value-locked)
  (var-get total-value-locked)
)

(define-read-only (get-protocol (protocol-id uint))
  (map-get? protocols protocol-id)
)

(define-read-only (get-protocol-allocation (protocol-id uint))
  (default-to u0 (map-get? protocol-allocations protocol-id))
)

(define-read-only (get-protocol-count)
  (var-get protocol-count)
)

(define-read-only (calculate-share-value (shares uint))
  (let (
    (total-shares (default-to u1 (map-get? total-shares-minted u0)))
    (tvl (var-get total-value-locked))
  )
    (if (is-eq total-shares u0)
      u0
      (/ (* shares tvl) total-shares)
    )
  )
)

;; Public functions

;; Deposit STX into the yield aggregator
(define-public (deposit (amount uint))
  (let (
    (sender tx-sender)
    (current-balance (get-user-balance sender))
    (current-shares (get-user-shares sender))
    (total-shares (default-to u0 (map-get? total-shares-minted u0)))
    (tvl (var-get total-value-locked))
    (shares-to-mint 
      (if (is-eq tvl u0)
        amount
        (/ (* amount total-shares) tvl)
      )
    )
  )
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX from user to contract
    (try! (stx-transfer? amount sender (as-contract tx-sender)))
    
    ;; Update user deposits and shares
    (map-set user-deposits sender (+ current-balance amount))
    (map-set user-shares sender (+ current-shares shares-to-mint))
    (map-set total-shares-minted u0 (+ total-shares shares-to-mint))
    
    ;; Update TVL
    (var-set total-value-locked (+ tvl amount))
    
    (ok shares-to-mint)
  )
)

;; Withdraw STX from the yield aggregator
(define-public (withdraw (shares uint))
  (let (
    (sender tx-sender)
    (user-share-balance (get-user-shares sender))
    (withdrawal-amount (calculate-share-value shares))
    (total-shares (default-to u0 (map-get? total-shares-minted u0)))
  )
    (asserts! (>= user-share-balance shares) err-insufficient-balance)
    (asserts! (> shares u0) err-invalid-amount)
    
    ;; Update user shares
    (map-set user-shares sender (- user-share-balance shares))
    (map-set total-shares-minted u0 (- total-shares shares))
    
    ;; Update TVL
    (var-set total-value-locked (- (var-get total-value-locked) withdrawal-amount))
    
    ;; Transfer STX back to user
    (try! (as-contract (stx-transfer? withdrawal-amount tx-sender sender)))
    
    (ok withdrawal-amount)
  )
)

;; Admin functions

;; Add a new protocol to the registry
(define-public (add-protocol (name (string-ascii 50)) (apy uint) (risk-score uint))
  (let (
    (protocol-id (+ (var-get protocol-count) u1))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= risk-score u10) err-invalid-amount)
    
    (asserts! (is-none (map-get? protocols protocol-id)) err-protocol-exists)
    
    (map-set protocols protocol-id {
      name: name,
      apy: apy,
      tvl: u0,
      is-active: true,
      risk-score: risk-score
    })
    
    (var-set protocol-count protocol-id)
    (ok protocol-id)
  )
)

;; Update protocol APY
(define-public (update-protocol-apy (protocol-id uint) (new-apy uint))
  (let (
    (protocol (unwrap! (map-get? protocols protocol-id) err-protocol-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set protocols protocol-id (merge protocol { apy: new-apy }))
    (ok true)
  )
)

;; Allocate funds to a specific protocol
(define-public (allocate-to-protocol (protocol-id uint) (amount uint))
  (let (
    (protocol (unwrap! (map-get? protocols protocol-id) err-protocol-not-found))
    (current-allocation (get-protocol-allocation protocol-id))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get is-active protocol) err-protocol-not-found)
    (asserts! (<= amount (var-get total-value-locked)) err-insufficient-balance)
    
    ;; Update allocation
    (map-set protocol-allocations protocol-id (+ current-allocation amount))
    
    ;; Update protocol TVL
    (map-set protocols protocol-id 
      (merge protocol { tvl: (+ (get tvl protocol) amount) })
    )
    
    (ok true)
  )
)

;; Rebalance funds across protocols based on APY
(define-public (rebalance)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; In a production contract, this would contain logic to:
    ;; 1. Withdraw from lower-yielding protocols
    ;; 2. Deposit into higher-yielding protocols
    ;; 3. Optimize allocation based on APY and risk
    (ok true)
  )
)

;; Toggle protocol active status
(define-public (toggle-protocol-status (protocol-id uint))
  (let (
    (protocol (unwrap! (map-get? protocols protocol-id) err-protocol-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set protocols protocol-id 
      (merge protocol { is-active: (not (get is-active protocol)) })
    )
    (ok true)
  )
)

;; Set management fee
(define-public (set-management-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u500) err-invalid-amount) ;; Max 5%
    (var-set management-fee new-fee)
    (ok true)
  )
)