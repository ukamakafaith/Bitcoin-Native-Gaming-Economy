;; Bitcoin-Native Gaming Economy Smart Contract
;; Manages in-game assets, rewards, marketplace, and player progression

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-not-for-sale (err u106))
(define-constant err-invalid-price (err u107))
(define-constant err-cooldown-active (err u108))

;; Data Variables
(define-data-var game-treasury uint u0)
(define-data-var platform-fee uint u250)
(define-data-var next-asset-id uint u1)
(define-data-var next-listing-id uint u1)

;; Data Maps
(define-map players principal {
    xp: uint,
    level: uint,
    tokens: uint,
    total-earned: uint,
    games-played: uint,
    last-claim: uint
})

(define-map game-assets uint {
    owner: principal,
    asset-type: (string-ascii 20),
    rarity: (string-ascii 10),
    power: uint,
    created-at: uint
})

(define-map marketplace-listings uint {
    asset-id: uint,
    seller: principal,
    price: uint,
    active: bool
})

(define-map achievement-claims {player: principal, achievement-id: uint} bool)

;; Read-only functions
(define-read-only (get-player-stats (player principal))
    (default-to 
        {xp: u0, level: u1, tokens: u0, total-earned: u0, games-played: u0, last-claim: u0}
        (map-get? players player)
    )
)

(define-read-only (get-asset-details (asset-id uint))
    (map-get? game-assets asset-id)
)

(define-read-only (get-listing-details (listing-id uint))
    (map-get? marketplace-listings listing-id)
)

(define-read-only (get-treasury-balance)
    (var-get game-treasury)
)

(define-read-only (calculate-level (xp uint))
    (+ u1 (/ xp u1000))
)

(define-read-only (get-platform-fee)
    (var-get platform-fee)
)

;; Public functions - Player Management
(define-public (register-player)
    (let ((existing (map-get? players tx-sender)))
        (if (is-none existing)
            (begin
                (map-set players tx-sender {
                    xp: u0,
                    level: u1,
                    tokens: u100,
                    total-earned: u0,
                    games-played: u0,
                    last-claim: block-height
                })
                (ok true)
            )
            (err err-already-exists)
        )
    )
)

(define-public (complete-game (xp-earned uint) (tokens-earned uint))
    (let (
        (player-data (unwrap! (map-get? players tx-sender) err-not-found))
        (new-xp (+ (get xp player-data) xp-earned))
        (new-level (calculate-level new-xp))
        (new-tokens (+ (get tokens player-data) tokens-earned))
    )
        (map-set players tx-sender (merge player-data {
            xp: new-xp,
            level: new-level,
            tokens: new-tokens,
            total-earned: (+ (get total-earned player-data) tokens-earned),
            games-played: (+ (get games-played player-data) u1)
        }))
        (ok {xp: new-xp, level: new-level, tokens: new-tokens})
    )
)

;; Asset Management
(define-public (mint-asset (asset-type (string-ascii 20)) (rarity (string-ascii 10)) (power uint))
    (let (
        (asset-id (var-get next-asset-id))
        (player-data (unwrap! (map-get? players tx-sender) err-not-found))
    )
        (asserts! (>= (get tokens player-data) u50) err-insufficient-balance)
        (map-set players tx-sender (merge player-data {
            tokens: (- (get tokens player-data) u50)
        }))
        (map-set game-assets asset-id {
            owner: tx-sender,
            asset-type: asset-type,
            rarity: rarity,
            power: power,
            created-at: block-height
        })
        (var-set next-asset-id (+ asset-id u1))
        (ok asset-id)
    )
)

(define-public (transfer-asset (asset-id uint) (recipient principal))
    (let ((asset (unwrap! (map-get? game-assets asset-id) err-not-found)))
        (asserts! (is-eq (get owner asset) tx-sender) err-unauthorized)
        (map-set game-assets asset-id (merge asset {owner: recipient}))
        (ok true)
    )
)

;; Marketplace Functions
(define-public (list-asset-for-sale (asset-id uint) (price uint))
    (let (
        (asset (unwrap! (map-get? game-assets asset-id) err-not-found))
        (listing-id (var-get next-listing-id))
    )
        (asserts! (is-eq (get owner asset) tx-sender) err-unauthorized)
        (asserts! (> price u0) err-invalid-price)
        (map-set marketplace-listings listing-id {
            asset-id: asset-id,
            seller: tx-sender,
            price: price,
            active: true
        })
        (var-set next-listing-id (+ listing-id u1))
        (ok listing-id)
    )
)

(define-public (buy-asset (listing-id uint))
    (let (
        (listing (unwrap! (map-get? marketplace-listings listing-id) err-not-found))
        (asset (unwrap! (map-get? game-assets (get asset-id listing)) err-not-found))
        (buyer-data (unwrap! (map-get? players tx-sender) err-not-found))
        (seller-data (unwrap! (map-get? players (get seller listing)) err-not-found))
        (fee (/ (* (get price listing) (var-get platform-fee)) u10000))
        (seller-amount (- (get price listing) fee))
    )
        (asserts! (get active listing) err-not-for-sale)
        (asserts! (>= (get tokens buyer-data) (get price listing)) err-insufficient-balance)
        (asserts! (not (is-eq tx-sender (get seller listing))) err-unauthorized)
        (map-set players tx-sender (merge buyer-data {
            tokens: (- (get tokens buyer-data) (get price listing))
        }))
        (map-set players (get seller listing) (merge seller-data {
            tokens: (+ (get tokens seller-data) seller-amount)
        }))
        (var-set game-treasury (+ (var-get game-treasury) fee))
        (map-set game-assets (get asset-id listing) (merge asset {owner: tx-sender}))
        (map-set marketplace-listings listing-id (merge listing {active: false}))
        (ok true)
    )
)

(define-public (cancel-listing (listing-id uint))
    (let ((listing (unwrap! (map-get? marketplace-listings listing-id) err-not-found)))
        (asserts! (is-eq (get seller listing) tx-sender) err-unauthorized)
        (asserts! (get active listing) err-not-for-sale)
        (map-set marketplace-listings listing-id (merge listing {active: false}))
        (ok true)
    )
)

;; Achievement System
(define-public (claim-achievement (achievement-id uint) (reward uint))
    (let ((player-data (unwrap! (map-get? players tx-sender) err-not-found)))
        (asserts! (is-none (map-get? achievement-claims {player: tx-sender, achievement-id: achievement-id})) err-already-exists)
        (map-set achievement-claims {player: tx-sender, achievement-id: achievement-id} true)
        (map-set players tx-sender (merge player-data {
            tokens: (+ (get tokens player-data) reward),
            total-earned: (+ (get total-earned player-data) reward)
        }))
        (ok reward)
    )
)

;; Daily Rewards
(define-public (claim-daily-reward)
    (let (
        (player-data (unwrap! (map-get? players tx-sender) err-not-found))
        (blocks-since-last (- block-height (get last-claim player-data)))
        (reward (+ u10 (* (get level player-data) u2)))
    )
        (asserts! (>= blocks-since-last u144) err-cooldown-active)
        (map-set players tx-sender (merge player-data {
            tokens: (+ (get tokens player-data) reward),
            total-earned: (+ (get total-earned player-data) reward),
            last-claim: block-height
        }))
        (ok reward)
    )
)

;; Admin Functions
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-amount)
        (var-set platform-fee new-fee)
        (ok true)
    )
)

(define-public (withdraw-treasury (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= amount (var-get game-treasury)) err-insufficient-balance)
        (var-set game-treasury (- (var-get game-treasury) amount))
        (ok true)
    )
)