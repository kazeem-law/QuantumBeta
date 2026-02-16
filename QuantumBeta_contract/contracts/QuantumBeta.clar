;; title: QuantumBeta
;; version: 1.0.0
;; summary: Quantum computing sector exposure through synthetic asset primitives
;; description: A smart contract enabling users to gain exposure to quantum computing
;; sector through synthetic assets backed by collateral with dynamic pricing and risk management

;; traits
;;

;; token definitions
(define-fungible-token quantum-beta)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-collateral (err u101))
(define-constant err-position-not-found (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-price-too-old (err u104))
(define-constant err-oracle-not-authorized (err u105))
(define-constant err-insufficient-balance (err u106))
(define-constant err-liquidation-threshold-not-met (err u107))
(define-constant err-position-already-exists (err u108))

;; Collateral ratio: 150% (1.5x in basis points)
(define-constant collateral-ratio u15000)
(define-constant basis-points u10000)

;; Liquidation threshold: 120% (1.2x in basis points)
(define-constant liquidation-threshold u12000)

;; data vars
(define-data-var quantum-price uint u100000000) ;; Price in micro-STX (8 decimals)
(define-data-var price-last-updated uint u0)
(define-data-var price-update-interval uint u144) ;; ~24 hours in blocks (~10 min per block)
(define-data-var total-collateral uint u0)
(define-data-var total-synthetic-minted uint u0)
(define-data-var protocol-fee-rate uint u50) ;; 0.5% in basis points

;; data maps
(define-map authorized-oracles principal bool)

(define-map user-positions principal {
    collateral: uint,
    synthetic-minted: uint,
    last-interaction-block: uint
})

(define-map collateral-balances principal uint)

;; Track protocol fees collected
(define-map protocol-fees principal uint)

;; private functions

;; Calculate required collateral for a given synthetic amount
(define-private (calculate-required-collateral (synthetic-amount uint))
    (let (
        (price (var-get quantum-price))
        (value (* synthetic-amount price))
    )
    (/ (* value collateral-ratio) basis-points))
)

;; Calculate collateralization ratio for a position
(define-private (calculate-collateral-ratio (collateral uint) (synthetic-minted uint))
    (let (
        (price (var-get quantum-price))
        (synthetic-value (* synthetic-minted price))
    )
    (if (is-eq synthetic-value u0)
        u0
        (/ (* collateral basis-points) synthetic-value)))
)

;; Calculate protocol fee
(define-private (calculate-fee (amount uint))
    (/ (* amount (var-get protocol-fee-rate)) basis-points)
)

;; public functions

;; Initialize the contract (can only be called once by owner)
(define-public (initialize (initial-price uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (var-get price-last-updated) u0) (err u109))
        (var-set quantum-price initial-price)
        (var-set price-last-updated burn-block-height)
        (map-set authorized-oracles contract-owner true)
        (ok true)
    )
)

;; Add authorized oracle
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-oracles oracle true))
    )
)

;; Remove authorized oracle
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete authorized-oracles oracle))
    )
)

;; Update quantum sector price (oracle function)
(define-public (update-price (new-price uint))
    (begin
        (asserts! (default-to false (map-get? authorized-oracles tx-sender)) err-oracle-not-authorized)
        (asserts! (> new-price u0) err-invalid-amount)
        (var-set quantum-price new-price)
        (var-set price-last-updated burn-block-height)
        (ok true)
    )
)

;; Deposit collateral
(define-public (deposit-collateral (amount uint))
    (let (
        (current-balance (default-to u0 (map-get? collateral-balances tx-sender)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set collateral-balances tx-sender (+ current-balance amount))
    (var-set total-collateral (+ (var-get total-collateral) amount))
    (ok amount))
)

;; Withdraw collateral (only if it doesn't break collateral ratio)
(define-public (withdraw-collateral (amount uint))
    (let (
        (current-balance (default-to u0 (map-get? collateral-balances tx-sender)))
        (position (default-to {collateral: u0, synthetic-minted: u0, last-interaction-block: u0}
                   (map-get? user-positions tx-sender)))
        (remaining-collateral (- current-balance amount))
        (required-collateral (calculate-required-collateral (get synthetic-minted position)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= current-balance amount) err-insufficient-balance)
    (asserts! (>= remaining-collateral required-collateral) err-insufficient-collateral)
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    (map-set collateral-balances tx-sender remaining-collateral)
    (var-set total-collateral (- (var-get total-collateral) amount))
    (ok amount))
)

;; Mint synthetic quantum assets
(define-public (mint-synthetic (amount uint))
    (let (
        (collateral-balance (default-to u0 (map-get? collateral-balances tx-sender)))
        (position (default-to {collateral: u0, synthetic-minted: u0, last-interaction-block: u0}
                   (map-get? user-positions tx-sender)))
        (new-synthetic-total (+ (get synthetic-minted position) amount))
        (required-collateral (calculate-required-collateral new-synthetic-total))
        (fee (calculate-fee amount))
        (amount-after-fee (- amount fee))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= collateral-balance required-collateral) err-insufficient-collateral)

    ;; Mint synthetic tokens
    (try! (ft-mint? quantum-beta amount-after-fee tx-sender))

    ;; Update position
    (map-set user-positions tx-sender {
        collateral: collateral-balance,
        synthetic-minted: new-synthetic-total,
        last-interaction-block: burn-block-height
    })

    ;; Track protocol fees
    (map-set protocol-fees tx-sender
        (+ (default-to u0 (map-get? protocol-fees tx-sender)) fee))

    (var-set total-synthetic-minted (+ (var-get total-synthetic-minted) amount))
    (ok amount-after-fee))
)

;; Burn synthetic assets to reduce position
(define-public (burn-synthetic (amount uint))
    (let (
        (position (unwrap! (map-get? user-positions tx-sender) err-position-not-found))
        (synthetic-balance (ft-get-balance quantum-beta tx-sender))
        (new-synthetic-total (- (get synthetic-minted position) amount))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (get synthetic-minted position) amount) err-insufficient-balance)
    (asserts! (>= synthetic-balance amount) err-insufficient-balance)

    ;; Burn synthetic tokens
    (try! (ft-burn? quantum-beta amount tx-sender))

    ;; Update position
    (map-set user-positions tx-sender {
        collateral: (get collateral position),
        synthetic-minted: new-synthetic-total,
        last-interaction-block: burn-block-height
    })

    (var-set total-synthetic-minted (- (var-get total-synthetic-minted) amount))
    (ok amount))
)

;; Liquidate undercollateralized position
(define-public (liquidate-position (user principal))
    (let (
        (position (unwrap! (map-get? user-positions user) err-position-not-found))
        (collateral (get collateral position))
        (synthetic-minted (get synthetic-minted position))
        (current-ratio (calculate-collateral-ratio collateral synthetic-minted))
        (liquidator-reward (/ collateral u10)) ;; 10% reward
    )
    (asserts! (< current-ratio liquidation-threshold) err-liquidation-threshold-not-met)

    ;; Transfer liquidation reward to liquidator
    (try! (as-contract (stx-transfer? liquidator-reward tx-sender tx-sender)))

    ;; Clear the position
    (map-delete user-positions user)
    (map-set collateral-balances user u0)

    (ok true))
)

;; Update protocol fee rate (owner only)
(define-public (update-fee-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-rate u1000) err-invalid-amount) ;; Max 10%
        (var-set protocol-fee-rate new-rate)
        (ok true)
    )
)

;; read only functions

;; Get current quantum price
(define-read-only (get-quantum-price)
    (ok (var-get quantum-price))
)

;; Get price last updated block
(define-read-only (get-price-last-updated)
    (ok (var-get price-last-updated))
)

;; Check if price is stale
(define-read-only (is-price-stale)
    (ok (> (- burn-block-height (var-get price-last-updated)) (var-get price-update-interval)))
)

;; Get user position
(define-read-only (get-user-position (user principal))
    (ok (map-get? user-positions user))
)

;; Get user collateral balance
(define-read-only (get-collateral-balance (user principal))
    (ok (default-to u0 (map-get? collateral-balances user)))
)

;; Get user's collateralization ratio
(define-read-only (get-collateralization-ratio (user principal))
    (let (
        (position (unwrap! (map-get? user-positions user) err-position-not-found))
    )
    (ok (calculate-collateral-ratio (get collateral position) (get synthetic-minted position))))
)

;; Check if user position is liquidatable
(define-read-only (is-liquidatable (user principal))
    (let (
        (position (unwrap! (map-get? user-positions user) err-position-not-found))
        (ratio (calculate-collateral-ratio (get collateral position) (get synthetic-minted position)))
    )
    (ok (< ratio liquidation-threshold)))
)

;; Get total protocol stats
(define-read-only (get-protocol-stats)
    (ok {
        total-collateral: (var-get total-collateral),
        total-synthetic-minted: (var-get total-synthetic-minted),
        current-price: (var-get quantum-price),
        protocol-fee-rate: (var-get protocol-fee-rate)
    })
)

;; Check if oracle is authorized
(define-read-only (is-authorized-oracle (oracle principal))
    (ok (default-to false (map-get? authorized-oracles oracle)))
)

;; Get synthetic token balance
(define-read-only (get-synthetic-balance (user principal))
    (ok (ft-get-balance quantum-beta user))
)

;; Get required collateral for amount
(define-read-only (get-required-collateral (synthetic-amount uint))
    (ok (calculate-required-collateral synthetic-amount))
)

;; Get protocol fees collected by user
(define-read-only (get-protocol-fees (user principal))
    (ok (default-to u0 (map-get? protocol-fees user)))
)
