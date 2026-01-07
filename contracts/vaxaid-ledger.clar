;; VaxAid - Blockchain Vaccine Donation Ledger
;; A transparent system for tracking vaccine donations from donors to recipients

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-expired (err u105))
(define-constant err-invalid-quantity (err u106))
(define-constant err-org-not-verified (err u107))
(define-constant err-invalid-params (err u108))

;; Donation status constants
(define-constant status-pledged u1)
(define-constant status-confirmed u2)
(define-constant status-in-transit u3)
(define-constant status-delivered u4)
(define-constant status-cancelled u5)

;; Data Variables
(define-data-var donation-id-nonce uint u0)
(define-data-var organization-id-nonce uint u0)
(define-data-var total-donations uint u0)
(define-data-var total-doses-donated uint u0)
(define-data-var total-doses-delivered uint u0)

;; Data Maps

;; Organization registry
(define-map organizations
  uint
  {
    org-principal: principal,
    org-name: (string-ascii 100),
    region: (string-ascii 50),
    verified: bool,
    total-received: uint,
    total-delivered: uint,
    reputation-score: uint,
    registered-at: uint
  }
)

;; Principal to organization ID mapping
(define-map principal-to-org principal uint)

;; Donation records
(define-map donations
  uint
  {
    donor: principal,
    vaccine-type: (string-ascii 50),
    manufacturer: (string-ascii 50),
    quantity: uint,
    batch-number: (string-ascii 50),
    expiration-date: uint,
    status: uint,
    recipient-org-id: (optional uint),
    created-at: uint,
    confirmed-at: (optional uint),
    delivered-at: (optional uint),
    notes: (string-ascii 200)
  }
)

;; Donor donation history
(define-map donor-donations
  { donor: principal, index: uint }
  uint
)

(define-map donor-donation-count principal uint)

;; Organization received donations
(define-map org-donations
  { org-id: uint, index: uint }
  uint
)

(define-map org-donation-count uint uint)

;; Delivery confirmations
(define-map delivery-confirmations
  uint
  {
    confirmer: principal,
    confirmed-quantity: uint,
    delivery-location: (string-ascii 100),
    confirmation-notes: (string-ascii 200),
    confirmed-at: uint
  }
)

;; Vaccine type statistics
(define-map vaccine-stats
  (string-ascii 50)
  {
    total-donated: uint,
    total-delivered: uint,
    donation-count: uint
  }
)

;; Read-only functions

(define-read-only (get-donation (donation-id uint))
  (map-get? donations donation-id)
)

(define-read-only (get-organization (org-id uint))
  (map-get? organizations org-id)
)

(define-read-only (get-org-by-principal (org-principal principal))
  (match (map-get? principal-to-org org-principal)
    org-id (map-get? organizations org-id)
    none
  )
)

(define-read-only (get-delivery-confirmation (donation-id uint))
  (map-get? delivery-confirmations donation-id)
)

(define-read-only (get-donor-donation (donor principal) (index uint))
  (map-get? donor-donations { donor: donor, index: index })
)

(define-read-only (get-donor-donation-count (donor principal))
  (default-to u0 (map-get? donor-donation-count donor))
)

(define-read-only (get-org-donation (org-id uint) (index uint))
  (map-get? org-donations { org-id: org-id, index: index })
)

(define-read-only (get-org-donation-count (org-id uint))
  (default-to u0 (map-get? org-donation-count org-id))
)

(define-read-only (get-vaccine-stats (vaccine-type (string-ascii 50)))
  (map-get? vaccine-stats vaccine-type)
)

(define-read-only (get-total-donations)
  (var-get total-donations)
)

(define-read-only (get-total-doses-donated)
  (var-get total-doses-donated)
)

(define-read-only (get-total-doses-delivered)
  (var-get total-doses-delivered)
)

(define-read-only (get-current-donation-id)
  (var-get donation-id-nonce)
)

(define-read-only (get-current-org-id)
  (var-get organization-id-nonce)
)

(define-read-only (is-organization-verified (org-id uint))
  (match (map-get? organizations org-id)
    org (get verified org)
    false
  )
)

;; Private functions

(define-private (update-vaccine-stats (vaccine-type (string-ascii 50)) (quantity uint) (is-delivery bool))
  (let
    (
      (current-stats (default-to 
        { total-donated: u0, total-delivered: u0, donation-count: u0 }
        (map-get? vaccine-stats vaccine-type)
      ))
    )
    (if is-delivery
      (map-set vaccine-stats vaccine-type
        (merge current-stats { total-delivered: (+ (get total-delivered current-stats) quantity) })
      )
      (map-set vaccine-stats vaccine-type
        {
          total-donated: (+ (get total-donated current-stats) quantity),
          total-delivered: (get total-delivered current-stats),
          donation-count: (+ (get donation-count current-stats) u1)
        }
      )
    )
  )
)

(define-private (add-donation-to-donor-history (donor principal) (donation-id uint))
  (let
    (
      (current-count (get-donor-donation-count donor))
    )
    (map-set donor-donations { donor: donor, index: current-count } donation-id)
    (map-set donor-donation-count donor (+ current-count u1))
  )
)

(define-private (add-donation-to-org-history (org-id uint) (donation-id uint))
  (let
    (
      (current-count (get-org-donation-count org-id))
    )
    (map-set org-donations { org-id: org-id, index: current-count } donation-id)
    (map-set org-donation-count org-id (+ current-count u1))
  )
)

;; Public functions

;; Register a new organization
(define-public (register-organization (org-name (string-ascii 100)) (region (string-ascii 50)))
  (let
    (
      (new-org-id (+ (var-get organization-id-nonce) u1))
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? principal-to-org caller)) err-already-exists)
    (asserts! (> (len org-name) u0) err-invalid-params)
    (asserts! (> (len region) u0) err-invalid-params)
    
    (map-set organizations new-org-id
      {
        org-principal: caller,
        org-name: org-name,
        region: region,
        verified: false,
        total-received: u0,
        total-delivered: u0,
        reputation-score: u100,
        registered-at: stacks-block-height
      }
    )
    (map-set principal-to-org caller new-org-id)
    (var-set organization-id-nonce new-org-id)
    (ok new-org-id)
  )
)

;; Verify an organization (owner only)
(define-public (verify-organization (org-id uint))
  (let
    (
      (org (unwrap! (map-get? organizations org-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set organizations org-id (merge org { verified: true }))
    (ok true)
  )
)

;; Create a new donation
(define-public (create-donation 
  (vaccine-type (string-ascii 50))
  (manufacturer (string-ascii 50))
  (quantity uint)
  (batch-number (string-ascii 50))
  (expiration-date uint)
  (notes (string-ascii 200))
)
  (let
    (
      (new-donation-id (+ (var-get donation-id-nonce) u1))
      (donor tx-sender)
    )
    (asserts! (> quantity u0) err-invalid-quantity)
    (asserts! (> expiration-date stacks-block-height) err-expired)
    (asserts! (> (len vaccine-type) u0) err-invalid-params)
    (asserts! (> (len manufacturer) u0) err-invalid-params)
    (asserts! (> (len batch-number) u0) err-invalid-params)
    
    (map-set donations new-donation-id
      {
        donor: donor,
        vaccine-type: vaccine-type,
        manufacturer: manufacturer,
        quantity: quantity,
        batch-number: batch-number,
        expiration-date: expiration-date,
        status: status-pledged,
        recipient-org-id: none,
        created-at: stacks-block-height,
        confirmed-at: none,
        delivered-at: none,
        notes: notes
      }
    )
    
    (add-donation-to-donor-history donor new-donation-id)
    (update-vaccine-stats vaccine-type quantity false)
    (var-set donation-id-nonce new-donation-id)
    (var-set total-donations (+ (var-get total-donations) u1))
    (var-set total-doses-donated (+ (var-get total-doses-donated) quantity))
    
    (ok new-donation-id)
  )
)

;; Confirm donation (donor only)
(define-public (confirm-donation (donation-id uint))
  (let
    (
      (donation (unwrap! (map-get? donations donation-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get donor donation)) err-unauthorized)
    (asserts! (is-eq (get status donation) status-pledged) err-invalid-status)
    (asserts! (> (get expiration-date donation) stacks-block-height) err-expired)
    
    (map-set donations donation-id
      (merge donation 
        {
          status: status-confirmed,
          confirmed-at: (some stacks-block-height)
        }
      )
    )
    (ok true)
  )
)

;; Assign donation to recipient organization
(define-public (assign-to-organization (donation-id uint) (org-id uint))
  (let
    (
      (donation (unwrap! (map-get? donations donation-id) err-not-found))
      (org (unwrap! (map-get? organizations org-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get donor donation)) err-unauthorized)
    (asserts! (get verified org) err-org-not-verified)
    (asserts! (or 
      (is-eq (get status donation) status-confirmed)
      (is-eq (get status donation) status-pledged)
    ) err-invalid-status)
    (asserts! (> (get expiration-date donation) stacks-block-height) err-expired)
    
    (map-set donations donation-id
      (merge donation { recipient-org-id: (some org-id) })
    )
    
    (add-donation-to-org-history org-id donation-id)
    (map-set organizations org-id
      (merge org { total-received: (+ (get total-received org) (get quantity donation)) })
    )
    
    (ok true)
  )
)

;; Update donation status to in-transit
(define-public (mark-in-transit (donation-id uint))
  (let
    (
      (donation (unwrap! (map-get? donations donation-id) err-not-found))
      (org-id (unwrap! (get recipient-org-id donation) err-not-found))
      (org (unwrap! (map-get? organizations org-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get org-principal org)) err-unauthorized)
    (asserts! (or
      (is-eq (get status donation) status-confirmed)
      (is-eq (get status donation) status-pledged)
    ) err-invalid-status)
    
    (map-set donations donation-id
      (merge donation { status: status-in-transit })
    )
    (ok true)
  )
)

;; Confirm delivery
(define-public (confirm-delivery 
  (donation-id uint)
  (confirmed-quantity uint)
  (delivery-location (string-ascii 100))
  (confirmation-notes (string-ascii 200))
)
  (let
    (
      (donation (unwrap! (map-get? donations donation-id) err-not-found))
      (org-id (unwrap! (get recipient-org-id donation) err-not-found))
      (org (unwrap! (map-get? organizations org-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get org-principal org)) err-unauthorized)
    (asserts! (or
      (is-eq (get status donation) status-in-transit)
      (is-eq (get status donation) status-confirmed)
    ) err-invalid-status)
    (asserts! (<= confirmed-quantity (get quantity donation)) err-invalid-quantity)
    (asserts! (> (len delivery-location) u0) err-invalid-params)
    
    (map-set donations donation-id
      (merge donation 
        {
          status: status-delivered,
          delivered-at: (some stacks-block-height)
        }
      )
    )
    
    (map-set delivery-confirmations donation-id
      {
        confirmer: tx-sender,
        confirmed-quantity: confirmed-quantity,
        delivery-location: delivery-location,
        confirmation-notes: confirmation-notes,
        confirmed-at: stacks-block-height
      }
    )
    
    (map-set organizations org-id
      (merge org 
        {
          total-delivered: (+ (get total-delivered org) confirmed-quantity),
          reputation-score: (+ (get reputation-score org) u10)
        }
      )
    )
    
    (update-vaccine-stats (get vaccine-type donation) confirmed-quantity true)
    (var-set total-doses-delivered (+ (var-get total-doses-delivered) confirmed-quantity))
    
    (ok true)
  )
)

;; Cancel donation (donor only)
(define-public (cancel-donation (donation-id uint))
  (let
    (
      (donation (unwrap! (map-get? donations donation-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get donor donation)) err-unauthorized)
    (asserts! (or
      (is-eq (get status donation) status-pledged)
      (is-eq (get status donation) status-confirmed)
    ) err-invalid-status)
    
    (map-set donations donation-id
      (merge donation { status: status-cancelled })
    )
    (ok true)
  )
)

;; Update organization reputation (owner only)
(define-public (update-org-reputation (org-id uint) (new-score uint))
  (let
    (
      (org (unwrap! (map-get? organizations org-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set organizations org-id (merge org { reputation-score: new-score }))
    (ok true)
  )
)

;; Revoke organization verification (owner only)
(define-public (revoke-organization-verification (org-id uint))
  (let
    (
      (org (unwrap! (map-get? organizations org-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set organizations org-id (merge org { verified: false }))
    (ok true)
  )
)

;; title: vaxaid-ledger
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

