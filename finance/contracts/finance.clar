;; StackFlow Finance - Invoice Financing Protocol
;; A decentralized invoice factoring platform on Stacks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-funded (err u105))
(define-constant err-not-funded (err u106))
(define-constant err-already-repaid (err u107))
(define-constant err-expired (err u108))
(define-constant err-not-expired (err u109))
(define-constant err-insufficient-balance (err u110))

;; Data Variables
(define-data-var invoice-nonce uint u0)
(define-data-var platform-fee-percent uint u250) ;; 2.5% in basis points (250/10000)

;; Data Maps
(define-map invoices
    uint
    {
        seller: principal,
        buyer: principal,
        invoice-amount: uint,
        discount-rate: uint, ;; in basis points (e.g., 500 = 5%)
        advance-amount: uint,
        funding-deadline: uint,
        payment-deadline: uint,
        funder: (optional principal),
        status: (string-ascii 20), ;; "open", "funded", "repaid", "defaulted"
        created-at: uint
    }
)

(define-map user-invoices
    principal
    (list 100 uint)
)

(define-map funder-investments
    principal
    (list 100 uint)
)

;; Read-only functions

(define-read-only (get-invoice (invoice-id uint))
    (map-get? invoices invoice-id)
)

(define-read-only (get-user-invoices (user principal))
    (default-to (list) (map-get? user-invoices user))
)

(define-read-only (get-funder-investments (funder principal))
    (default-to (list) (map-get? funder-investments funder))
)

(define-read-only (get-platform-fee-percent)
    (ok (var-get platform-fee-percent))
)

(define-read-only (calculate-advance-amount (invoice-amount uint) (discount-rate uint))
    (let
        (
            (discount (/ (* invoice-amount discount-rate) u10000))
        )
        (ok (- invoice-amount discount))
    )
)

;; Public functions

(define-public (create-invoice 
    (buyer principal)
    (invoice-amount uint)
    (discount-rate uint)
    (funding-deadline uint)
    (payment-deadline uint)
)
    (let
        (
            (invoice-id (+ (var-get invoice-nonce) u1))
            (advance-amount (unwrap! (calculate-advance-amount invoice-amount discount-rate) err-invalid-amount))
            (seller-invoices (get-user-invoices tx-sender))
        )
        (asserts! (> invoice-amount u0) err-invalid-amount)
        (asserts! (< discount-rate u10000) err-invalid-amount)
        (asserts! (> funding-deadline block-height) err-expired)
        (asserts! (> payment-deadline funding-deadline) err-invalid-amount)
        
        (map-set invoices invoice-id
            {
                seller: tx-sender,
                buyer: buyer,
                invoice-amount: invoice-amount,
                discount-rate: discount-rate,
                advance-amount: advance-amount,
                funding-deadline: funding-deadline,
                payment-deadline: payment-deadline,
                funder: none,
                status: "open",
                created-at: block-height
            }
        )
        
        (map-set user-invoices tx-sender (unwrap! (as-max-len? (append seller-invoices invoice-id) u100) err-invalid-amount))
        (var-set invoice-nonce invoice-id)
        (ok invoice-id)
    )
)

(define-public (fund-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (get-invoice invoice-id) err-not-found))
            (advance-amount (get advance-amount invoice))
            (seller (get seller invoice))
            (funder-investments-list (get-funder-investments tx-sender))
        )
        (asserts! (is-eq (get status invoice) "open") err-already-funded)
        (asserts! (<= block-height (get funding-deadline invoice)) err-expired)
        
        ;; Transfer STX from funder to seller
        (try! (stx-transfer? advance-amount tx-sender seller))
        
        ;; Update invoice
        (map-set invoices invoice-id
            (merge invoice {
                funder: (some tx-sender),
                status: "funded"
            })
        )
        
        ;; Track funder's investment
        (map-set funder-investments tx-sender 
            (unwrap! (as-max-len? (append funder-investments-list invoice-id) u100) err-invalid-amount))
        
        (ok true)
    )
)

(define-public (repay-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (get-invoice invoice-id) err-not-found))
            (invoice-amount (get invoice-amount invoice))
            (funder (unwrap! (get funder invoice) err-not-funded))
            (platform-fee (/ (* invoice-amount (var-get platform-fee-percent)) u10000))
            (funder-payment (- invoice-amount platform-fee))
        )
        (asserts! (is-eq (get status invoice) "funded") err-already-repaid)
        (asserts! (or (is-eq tx-sender (get buyer invoice)) (is-eq tx-sender (get seller invoice))) err-unauthorized)
        
        ;; Transfer payment to funder
        (try! (stx-transfer? funder-payment tx-sender funder))
        
        ;; Transfer platform fee to contract owner
        (try! (stx-transfer? platform-fee tx-sender contract-owner))
        
        ;; Update invoice status
        (map-set invoices invoice-id
            (merge invoice {
                status: "repaid"
            })
        )
        
        (ok true)
    )
)

(define-public (mark-defaulted (invoice-id uint))
    (let
        (
            (invoice (unwrap! (get-invoice invoice-id) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (get status invoice) "funded") err-not-funded)
        (asserts! (> block-height (get payment-deadline invoice)) err-not-expired)
        
        (map-set invoices invoice-id
            (merge invoice {
                status: "defaulted"
            })
        )
        
        (ok true)
    )
)

(define-public (cancel-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (get-invoice invoice-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get seller invoice)) err-unauthorized)
        (asserts! (is-eq (get status invoice) "open") err-already-funded)
        
        (map-set invoices invoice-id
            (merge invoice {
                status: "cancelled"
            })
        )
        
        (ok true)
    )
)

;; Admin functions

(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (< new-fee u10000) err-invalid-amount)
        (var-set platform-fee-percent new-fee)
        (ok true)
    )
)