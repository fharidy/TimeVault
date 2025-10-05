;; TimeVault - Temporal Asset Storage System
;; Secure time-locked asset distribution across timelines

;; Error codes
(define-constant ERR-NOT-CHRONONAUT (err u600))
(define-constant ERR-VAULT-EXISTS (err u601))
(define-constant ERR-VAULT-NOT-FOUND (err u602))
(define-constant ERR-INVALID-BENEFICIARY (err u603))
(define-constant ERR-TIMELINE-LOCKED (err u604))
(define-constant ERR-INVALID-WATCHER (err u605))
(define-constant ERR-INVALID-ERA (err u606))
(define-constant ERR-INVALID-SHARE (err u607))

;; Constants
(define-constant TIME-ERAS (list "ANCIENT" "MEDIEVAL" "INDUSTRIAL" "MODERN" "FUTURE"))
(define-constant MAX-SHARE-AMOUNT u100)
(define-constant MIN-SHARE-AMOUNT u1)

;; Data structures
(define-map temporal-vaults
    principal
    {
        active: bool,
        watcher: principal,
        last-sync: uint,
        locked: bool,
        total-shares: uint
    }
)

(define-map asset-distributions
    { chrononaut: principal, beneficiary: principal }
    {
        share-amount: uint,
        time-era: (string-ascii 10),
        temporal-note: (optional (string-utf8 256))
    }
)

(define-map chrononaut-activity
    principal
    {
        last-jump: uint,
        stasis-period: uint
    }
)

;; Data variables
(define-data-var time-keeper principal tx-sender)
(define-data-var min-stasis-duration uint u2592000)

;; Validation
(define-private (valid-era (era (string-ascii 10)))
    (is-some (index-of TIME-ERAS era))
)

(define-private (valid-share (amount uint))
    (and (>= amount MIN-SHARE-AMOUNT) (<= amount MAX-SHARE-AMOUNT))
)

(define-private (sanitize-share (amount uint))
    (if (valid-share amount) amount MIN-SHARE-AMOUNT)
)

;; Public functions
(define-public (initialize-vault (watcher principal))
    (let ((chrononaut tx-sender))
        (asserts! (not (is-eq watcher chrononaut)) ERR-INVALID-WATCHER)
        (asserts! (is-none (map-get? temporal-vaults chrononaut)) ERR-VAULT-EXISTS)
        (ok (map-set temporal-vaults chrononaut
            {
                active: true,
                watcher: watcher,
                last-sync: block-height,
                locked: false,
                total-shares: u0
            }
        ))
    )
)

(define-public (distribute-assets (beneficiary principal) (amount uint) (era (string-ascii 10)) (note (optional (string-utf8 256))))
    (let
        (
            (chrononaut tx-sender)
            (vault (unwrap! (map-get? temporal-vaults chrononaut) ERR-VAULT-NOT-FOUND))
            (current-dist (map-get? asset-distributions { chrononaut: chrononaut, beneficiary: beneficiary }))
            (current-amount (default-to u0 (get share-amount current-dist)))
            (clean-amount (sanitize-share amount))
        )
        (asserts! (not (is-eq beneficiary chrononaut)) ERR-INVALID-BENEFICIARY)
        (asserts! (not (get locked vault)) ERR-TIMELINE-LOCKED)
        (asserts! (valid-era era) ERR-INVALID-ERA)
        (asserts! (<= (- (+ (get total-shares vault) clean-amount) current-amount) MAX-SHARE-AMOUNT) ERR-INVALID-SHARE)
        
        (map-set temporal-vaults chrononaut
            (merge vault { 
                total-shares: (- (+ (get total-shares vault) clean-amount) current-amount),
                last-sync: block-height
            })
        )
        
        (ok (map-set asset-distributions { chrononaut: chrononaut, beneficiary: beneficiary }
            { share-amount: clean-amount, time-era: era, temporal-note: note }
        ))
    )
)

(define-public (temporal-jump (stasis (optional uint)))
    (let
        (
            (chrononaut tx-sender)
            (stasis-time (default-to (var-get min-stasis-duration) stasis))
        )
        (ok (map-set chrononaut-activity chrononaut
            { last-jump: block-height, stasis-period: stasis-time }
        ))
    )
)

(define-public (seal-timeline (chrononaut principal))
    (let
        (
            (watcher tx-sender)
            (vault (unwrap! (map-get? temporal-vaults chrononaut) ERR-VAULT-NOT-FOUND))
        )
        (asserts! (is-eq watcher (get watcher vault)) ERR-NOT-CHRONONAUT)
        (asserts! (not (get locked vault)) ERR-TIMELINE-LOCKED)
        
        (ok (map-set temporal-vaults chrononaut
            (merge vault { locked: true, active: false, last-sync: block-height })
        ))
    )
)

;; Read-only functions
(define-read-only (get-vault (chrononaut principal))
    (map-get? temporal-vaults chrononaut)
)

(define-read-only (get-distribution (chrononaut principal) (beneficiary principal))
    (map-get? asset-distributions { chrononaut: chrononaut, beneficiary: beneficiary })
)

(define-read-only (is-vault-operational (chrononaut principal))
    (match (map-get? temporal-vaults chrononaut)
        vault (and (get active vault) (not (get locked vault)))
        false
    )
)