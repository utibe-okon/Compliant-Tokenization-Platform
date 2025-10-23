;; Compliant Tokenization Platform
;; A robust security token platform with KYC/AML compliance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-not-whitelisted (err u102))
(define-constant err-frozen (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-self-transfer (err u106))
(define-constant err-paused (err u107))
(define-constant err-already-exists (err u108))
(define-constant err-not-found (err u109))
(define-constant err-invalid-principal (err u110))

;; Token metadata
(define-fungible-token compliant-token)
(define-data-var token-name (string-ascii 32) "Compliant Security Token")
(define-data-var token-symbol (string-ascii 10) "CST")
(define-data-var token-decimals uint u6)
(define-data-var total-supply uint u0)
(define-data-var max-supply uint u1000000000000)

;; Governance & Control
(define-data-var contract-paused bool false)
(define-data-var compliance-officer principal contract-owner)
(define-map authorized-operators principal bool)

;; Compliance Maps
(define-map whitelisted-investors principal {
    kyc-verified: bool,
    accredited: bool,
    jurisdiction: (string-ascii 3),
    expiry-block: uint
})

(define-map frozen-accounts principal bool)
(define-map transfer-restrictions 
    {from-jurisdiction: (string-ascii 3), to-jurisdiction: (string-ascii 3)}
    bool
)

;; Transaction tracking
(define-map daily-transfer-limits principal uint)
(define-map daily-transfer-amounts principal {amount: uint, reset-block: uint})

;; Dividend/Distribution tracking
(define-map dividend-balances principal uint)
(define-data-var total-dividends uint u0)

;; Read-only functions
(define-read-only (get-name)
    (ok (var-get token-name))
)

(define-read-only (get-symbol)
    (ok (var-get token-symbol))
)

(define-read-only (get-decimals)
    (ok (var-get token-decimals))
)

(define-read-only (get-balance (account principal))
    (ok (ft-get-balance compliant-token account))
)

(define-read-only (get-total-supply)
    (ok (var-get total-supply))
)

(define-read-only (is-whitelisted (investor principal))
    (match (map-get? whitelisted-investors investor)
        entry (ok (and (get kyc-verified entry) (> (get expiry-block entry) block-height)))
        (ok false)
    )
)

(define-read-only (is-frozen (account principal))
    (ok (default-to false (map-get? frozen-accounts account)))
)

(define-read-only (get-investor-info (investor principal))
    (ok (map-get? whitelisted-investors investor))
)

(define-read-only (is-transfer-allowed (from-jurisdiction (string-ascii 3)) (to-jurisdiction (string-ascii 3)))
    (ok (not (default-to false (map-get? transfer-restrictions {from-jurisdiction: from-jurisdiction, to-jurisdiction: to-jurisdiction}))))
)

(define-read-only (get-dividend-balance (investor principal))
    (ok (default-to u0 (map-get? dividend-balances investor)))
)

;; Authorization checks
(define-private (is-owner)
    (is-eq tx-sender contract-owner)
)

(define-private (is-compliance-officer)
    (is-eq tx-sender (var-get compliance-officer))
)

(define-private (is-authorized-operator)
    (or (is-owner) (is-compliance-officer) 
        (default-to false (map-get? authorized-operators tx-sender)))
)

;; Validation helpers
(define-private (is-valid-principal (account principal))
    (not (is-eq account contract-owner))
)

(define-private (is-valid-amount (amount uint))
    (and (> amount u0) (<= amount (var-get max-supply)))
)

(define-private (is-valid-jurisdiction (jurisdiction (string-ascii 3)))
    (> (len jurisdiction) u0)
)

;; Compliance validation
(define-private (validate-transfer (sender principal) (recipient principal) (amount uint))
    (let (
        (sender-info (map-get? whitelisted-investors sender))
        (recipient-info (map-get? whitelisted-investors recipient))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (not (is-eq sender recipient)) err-self-transfer)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (not (default-to false (map-get? frozen-accounts sender))) err-frozen)
    (asserts! (not (default-to false (map-get? frozen-accounts recipient))) err-frozen)
    (asserts! (is-some sender-info) err-not-whitelisted)
    (asserts! (is-some recipient-info) err-not-whitelisted)
    (asserts! (get kyc-verified (unwrap-panic sender-info)) err-not-whitelisted)
    (asserts! (get kyc-verified (unwrap-panic recipient-info)) err-not-whitelisted)
    (asserts! (> (get expiry-block (unwrap-panic sender-info)) block-height) err-not-whitelisted)
    (asserts! (> (get expiry-block (unwrap-panic recipient-info)) block-height) err-not-whitelisted)
    (ok true))
)

;; Admin functions
(define-public (set-compliance-officer (new-officer principal))
    (begin
        (asserts! (is-owner) err-owner-only)
        (asserts! (not (is-eq new-officer contract-owner)) err-invalid-principal)
        (ok (var-set compliance-officer new-officer))
    )
)

(define-public (add-authorized-operator (operator principal))
    (begin
        (asserts! (is-owner) err-owner-only)
        (asserts! (not (is-eq operator contract-owner)) err-invalid-principal)
        (ok (map-set authorized-operators operator true))
    )
)

(define-public (remove-authorized-operator (operator principal))
    (begin
        (asserts! (is-owner) err-owner-only)
        (ok (map-delete authorized-operators operator))
    )
)

(define-public (pause-contract)
    (begin
        (asserts! (is-authorized-operator) err-not-authorized)
        (var-set contract-paused true)
        (ok true)
    )
)

(define-public (unpause-contract)
    (begin
        (asserts! (is-authorized-operator) err-not-authorized)
        (var-set contract-paused false)
        (ok true)
    )
)

;; Compliance functions
(define-public (whitelist-investor (investor principal) (accredited bool) (jurisdiction (string-ascii 3)) (validity-blocks uint))
    (begin
        (asserts! (is-authorized-operator) err-not-authorized)
        (asserts! (not (is-eq investor contract-owner)) err-invalid-principal)
        (asserts! (is-valid-jurisdiction jurisdiction) err-invalid-amount)
        (asserts! (> validity-blocks u0) err-invalid-amount)
        (asserts! (< validity-blocks u5256000) err-invalid-amount)
        (ok (map-set whitelisted-investors investor {
            kyc-verified: true,
            accredited: accredited,
            jurisdiction: jurisdiction,
            expiry-block: (+ block-height validity-blocks)
        }))
    )
)

(define-public (revoke-whitelist (investor principal))
    (begin
        (asserts! (is-authorized-operator) err-not-authorized)
        (ok (map-delete whitelisted-investors investor))
    )
)

(define-public (freeze-account (account principal))
    (begin
        (asserts! (is-authorized-operator) err-not-authorized)
        (asserts! (not (is-eq account contract-owner)) err-invalid-principal)
        (ok (map-set frozen-accounts account true))
    )
)

(define-public (unfreeze-account (account principal))
    (begin
        (asserts! (is-authorized-operator) err-not-authorized)
        (ok (map-delete frozen-accounts account))
    )
)

(define-public (set-jurisdiction-restriction (from-j (string-ascii 3)) (to-j (string-ascii 3)) (restricted bool))
    (begin
        (asserts! (is-authorized-operator) err-not-authorized)
        (asserts! (is-valid-jurisdiction from-j) err-invalid-amount)
        (asserts! (is-valid-jurisdiction to-j) err-invalid-amount)
        (if restricted
            (ok (map-set transfer-restrictions {from-jurisdiction: from-j, to-jurisdiction: to-j} true))
            (ok (map-delete transfer-restrictions {from-jurisdiction: from-j, to-jurisdiction: to-j}))
        )
    )
)

;; Token operations
(define-public (mint (recipient principal) (amount uint))
    (begin
        (asserts! (is-authorized-operator) err-not-authorized)
        (asserts! (not (var-get contract-paused)) err-paused)
        (asserts! (not (is-eq recipient contract-owner)) err-invalid-principal)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= (+ (var-get total-supply) amount) (var-get max-supply)) err-invalid-amount)
        (try! (ft-mint? compliant-token amount recipient))
        (var-set total-supply (+ (var-get total-supply) amount))
        (ok true)
    )
)

(define-public (burn (amount uint))
    (let ((balance (ft-get-balance compliant-token tx-sender)))
        (asserts! (not (var-get contract-paused)) err-paused)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= balance amount) err-insufficient-balance)
        (try! (ft-burn? compliant-token amount tx-sender))
        (var-set total-supply (- (var-get total-supply) amount))
        (ok true)
    )
)

(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (or (is-eq tx-sender sender) (is-authorized-operator)) err-not-authorized)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (not (is-eq sender recipient)) err-self-transfer)
        (try! (validate-transfer sender recipient amount))
        (try! (ft-transfer? compliant-token amount sender recipient))
        (print {action: "transfer", sender: sender, recipient: recipient, amount: amount, memo: memo})
        (ok true)
    )
)

;; Dividend distribution
(define-public (distribute-dividends (amount-per-token uint))
    (begin
        (asserts! (is-authorized-operator) err-not-authorized)
        (asserts! (> amount-per-token u0) err-invalid-amount)
        (ok (var-set total-dividends (+ (var-get total-dividends) amount-per-token)))
    )
)

(define-public (claim-dividends)
    (let (
        (balance (ft-get-balance compliant-token tx-sender))
        (dividend-rate (var-get total-dividends))
        (already-claimed (default-to u0 (map-get? dividend-balances tx-sender)))
        (claimable (- (* balance dividend-rate) already-claimed))
    )
        (asserts! (> claimable u0) err-invalid-amount)
        (map-set dividend-balances tx-sender (* balance dividend-rate))
        (print {action: "claim-dividends", investor: tx-sender, amount: claimable})
        (ok claimable)
    )
)

;; Forced transfer for regulatory compliance
(define-public (force-transfer (from principal) (to principal) (amount uint) (reason (string-ascii 256)))
    (begin
        (asserts! (is-authorized-operator) err-not-authorized)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (not (is-eq from to)) err-self-transfer)
        (asserts! (not (is-eq from contract-owner)) err-invalid-principal)
        (asserts! (not (is-eq to contract-owner)) err-invalid-principal)
        (try! (ft-transfer? compliant-token amount from to))
        (print {action: "force-transfer", from: from, to: to, amount: amount, reason: reason})
        (ok true)
    )
)