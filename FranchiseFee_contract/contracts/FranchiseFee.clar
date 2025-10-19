;; title: FranchiseFee
;; version: 1.0.0
;; summary: Multi-signature wallet smart contract for franchise payments
;; description: Requires approval from both franchisor and franchisee for payment transactions

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-franchisor (err u101))
(define-constant err-not-franchisee (err u102))
(define-constant err-payment-not-found (err u103))
(define-constant err-already-approved (err u104))
(define-constant err-not-approved (err u105))
(define-constant err-already-executed (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-invalid-address (err u109))

;; data vars
(define-data-var franchisor principal contract-owner)
(define-data-var franchisee principal contract-owner)
(define-data-var payment-nonce uint u0)

;; data maps
(define-map payments
    uint
    {
        recipient: principal,
        amount: uint,
        description: (string-ascii 256),
        franchisor-approved: bool,
        franchisee-approved: bool,
        executed: bool,
        created-by: principal,
        created-at: uint
    }
)

;; private functions
(define-private (is-franchisor (caller principal))
    (is-eq caller (var-get franchisor))
)

(define-private (is-franchisee (caller principal))
    (is-eq caller (var-get franchisee))
)

(define-private (is-authorized (caller principal))
    (or (is-franchisor caller) (is-franchisee caller))
)

;; read only functions
(define-read-only (get-franchisor)
    (ok (var-get franchisor))
)

(define-read-only (get-franchisee)
    (ok (var-get franchisee))
)

(define-read-only (get-payment (payment-id uint))
    (ok (map-get? payments payment-id))
)

(define-read-only (get-payment-nonce)
    (ok (var-get payment-nonce))
)

(define-read-only (get-contract-balance)
    (ok (stx-get-balance (as-contract tx-sender)))
)

(define-read-only (is-payment-approved (payment-id uint))
    (match (map-get? payments payment-id)
        payment (ok (and (get franchisor-approved payment) (get franchisee-approved payment)))
        err-payment-not-found
    )
)

;; public functions
(define-public (set-franchisor (new-franchisor principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (is-eq new-franchisor contract-owner)) err-invalid-address)
        (ok (var-set franchisor new-franchisor))
    )
)

(define-public (set-franchisee (new-franchisee principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (is-eq new-franchisee contract-owner)) err-invalid-address)
        (ok (var-set franchisee new-franchisee))
    )
)

(define-public (deposit (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (stx-transfer? amount tx-sender (as-contract tx-sender))
    )
)

(define-public (create-payment (recipient principal) (amount uint) (description (string-ascii 256)))
    (let
        (
            (payment-id (var-get payment-nonce))
        )
        (asserts! (is-authorized tx-sender) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)

        (map-set payments payment-id
            {
                recipient: recipient,
                amount: amount,
                description: description,
                franchisor-approved: (is-franchisor tx-sender),
                franchisee-approved: (is-franchisee tx-sender),
                executed: false,
                created-by: tx-sender,
                created-at: block-height
            }
        )

        (var-set payment-nonce (+ payment-id u1))
        (ok payment-id)
    )
)

(define-public (approve-payment (payment-id uint))
    (let
        (
            (payment (unwrap! (map-get? payments payment-id) err-payment-not-found))
        )
        (asserts! (is-authorized tx-sender) err-owner-only)
        (asserts! (not (get executed payment)) err-already-executed)

        (if (is-franchisor tx-sender)
            (begin
                (asserts! (not (get franchisor-approved payment)) err-already-approved)
                (map-set payments payment-id (merge payment { franchisor-approved: true }))
                (ok true)
            )
            (if (is-franchisee tx-sender)
                (begin
                    (asserts! (not (get franchisee-approved payment)) err-already-approved)
                    (map-set payments payment-id (merge payment { franchisee-approved: true }))
                    (ok true)
                )
                err-owner-only
            )
        )
    )
)

(define-public (execute-payment (payment-id uint))
    (let
        (
            (payment (unwrap! (map-get? payments payment-id) err-payment-not-found))
            (contract-balance (stx-get-balance (as-contract tx-sender)))
        )
        (asserts! (is-authorized tx-sender) err-owner-only)
        (asserts! (get franchisor-approved payment) err-not-approved)
        (asserts! (get franchisee-approved payment) err-not-approved)
        (asserts! (not (get executed payment)) err-already-executed)
        (asserts! (>= contract-balance (get amount payment)) err-insufficient-balance)

        (try! (as-contract (stx-transfer? (get amount payment) tx-sender (get recipient payment))))

        (map-set payments payment-id (merge payment { executed: true }))
        (ok true)
    )
)

(define-public (revoke-approval (payment-id uint))
    (let
        (
            (payment (unwrap! (map-get? payments payment-id) err-payment-not-found))
        )
        (asserts! (is-authorized tx-sender) err-owner-only)
        (asserts! (not (get executed payment)) err-already-executed)

        (if (is-franchisor tx-sender)
            (begin
                (asserts! (get franchisor-approved payment) err-not-approved)
                (map-set payments payment-id (merge payment { franchisor-approved: false }))
                (ok true)
            )
            (if (is-franchisee tx-sender)
                (begin
                    (asserts! (get franchisee-approved payment) err-not-approved)
                    (map-set payments payment-id (merge payment { franchisee-approved: false }))
                    (ok true)
                )
                err-owner-only
            )
        )
    )
)
