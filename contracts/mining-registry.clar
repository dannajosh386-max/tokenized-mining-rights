;; Tokenized Mining Rights Registry
;; A comprehensive system for managing mineral extraction rights and revenue distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-inactive (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-zero-amount (err u107))

;; Data Variables
(define-data-var property-nonce uint u0)
(define-data-var extraction-nonce uint u0)

;; Data Maps

;; Property information storage
(define-map properties
  { property-id: uint }
  {
    owner: principal,
    location-lat: int,
    location-long: int,
    mineral-type: (string-ascii 50),
    total-resources: uint,
    extracted-amount: uint,
    royalty-rate: uint,
    active: bool,
    registered-height: uint
  }
)

;; Fractional ownership tracking
(define-map rights-balances
  { property-id: uint, holder: principal }
  { balance: uint }
)

;; Total rights issued per property
(define-map total-rights-issued
  { property-id: uint }
  { total: uint }
)

;; Revenue accounts for withdrawals
(define-map revenue-balances
  { holder: principal }
  { amount: uint }
)

;; Extraction event log
(define-map extraction-records
  { extraction-id: uint }
  {
    property-id: uint,
    quantity: uint,
    revenue-amount: uint,
    timestamp: uint,
    recorded-by: principal
  }
)

;; Property metadata
(define-map property-metadata
  { property-id: uint }
  {
    description: (string-utf8 500),
    operational-start: uint,
    estimated-lifetime: uint
  }
)

;; Read-only functions

(define-read-only (get-property (property-id uint))
  (map-get? properties { property-id: property-id })
)

(define-read-only (get-rights-balance (property-id uint) (holder principal))
  (default-to 
    { balance: u0 }
    (map-get? rights-balances { property-id: property-id, holder: holder })
  )
)

(define-read-only (get-total-rights-issued (property-id uint))
  (default-to
    { total: u0 }
    (map-get? total-rights-issued { property-id: property-id })
  )
)

(define-read-only (get-revenue-balance (holder principal))
  (default-to
    { amount: u0 }
    (map-get? revenue-balances { holder: holder })
  )
)

(define-read-only (get-extraction-record (extraction-id uint))
  (map-get? extraction-records { extraction-id: extraction-id })
)

(define-read-only (get-property-metadata (property-id uint))
  (map-get? property-metadata { property-id: property-id })
)

(define-read-only (get-current-property-nonce)
  (var-get property-nonce)
)

(define-read-only (get-current-extraction-nonce)
  (var-get extraction-nonce)
)

(define-read-only (calculate-ownership-percentage (property-id uint) (holder principal))
  (let
    (
      (holder-balance (get balance (get-rights-balance property-id holder)))
      (total-issued (get total (get-total-rights-issued property-id)))
    )
    (if (> total-issued u0)
      (ok (/ (* holder-balance u10000) total-issued))
      (ok u0)
    )
  )
)

(define-read-only (get-remaining-resources (property-id uint))
  (match (get-property property-id)
    property-data
      (ok (- (get total-resources property-data) (get extracted-amount property-data)))
    err-not-found
  )
)

;; Public functions

(define-public (register-property 
    (location-lat int)
    (location-long int)
    (mineral-type (string-ascii 50))
    (total-resources uint)
    (royalty-rate uint)
    (description (string-utf8 500))
    (estimated-lifetime uint)
  )
  (let
    (
      (new-property-id (+ (var-get property-nonce) u1))
    )
    (asserts! (> total-resources u0) err-zero-amount)
    (asserts! (<= royalty-rate u10000) err-invalid-amount)
    
    (map-set properties
      { property-id: new-property-id }
      {
        owner: tx-sender,
        location-lat: location-lat,
        location-long: location-long,
        mineral-type: mineral-type,
        total-resources: total-resources,
        extracted-amount: u0,
        royalty-rate: royalty-rate,
        active: true,
        registered-height: stacks-block-height
      }
    )
    
    (map-set property-metadata
      { property-id: new-property-id }
      {
        description: description,
        operational-start: stacks-block-height,
        estimated-lifetime: estimated-lifetime
      }
    )
    
    (var-set property-nonce new-property-id)
    (ok new-property-id)
  )
)

(define-public (issue-rights (property-id uint) (recipient principal) (amount uint))
  (let
    (
      (property (unwrap! (get-property property-id) err-not-found))
      (current-balance (get balance (get-rights-balance property-id recipient)))
      (current-total (get total (get-total-rights-issued property-id)))
    )
    (asserts! (is-eq tx-sender (get owner property)) err-unauthorized)
    (asserts! (> amount u0) err-zero-amount)
    
    (map-set rights-balances
      { property-id: property-id, holder: recipient }
      { balance: (+ current-balance amount) }
    )
    
    (map-set total-rights-issued
      { property-id: property-id }
      { total: (+ current-total amount) }
    )
    
    (ok true)
  )
)

(define-public (transfer-rights (property-id uint) (recipient principal) (amount uint))
  (let
    (
      (sender-balance (get balance (get-rights-balance property-id tx-sender)))
      (recipient-balance (get balance (get-rights-balance property-id recipient)))
    )
    (asserts! (>= sender-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-zero-amount)
    
    (map-set rights-balances
      { property-id: property-id, holder: tx-sender }
      { balance: (- sender-balance amount) }
    )
    
    (map-set rights-balances
      { property-id: property-id, holder: recipient }
      { balance: (+ recipient-balance amount) }
    )
    
    (ok true)
  )
)

(define-public (record-extraction (property-id uint) (quantity uint) (revenue-amount uint))
  (let
    (
      (property (unwrap! (get-property property-id) err-not-found))
      (new-extraction-id (+ (var-get extraction-nonce) u1))
      (new-extracted-total (+ (get extracted-amount property) quantity))
    )
    (asserts! (is-eq tx-sender (get owner property)) err-unauthorized)
    (asserts! (get active property) err-inactive)
    (asserts! (<= new-extracted-total (get total-resources property)) err-invalid-amount)
    (asserts! (> quantity u0) err-zero-amount)
    (asserts! (> revenue-amount u0) err-zero-amount)
    
    (map-set properties
      { property-id: property-id }
      (merge property { extracted-amount: new-extracted-total })
    )
    
    (map-set extraction-records
      { extraction-id: new-extraction-id }
      {
        property-id: property-id,
        quantity: quantity,
        revenue-amount: revenue-amount,
        timestamp: stacks-block-height,
        recorded-by: tx-sender
      }
    )
    
    (var-set extraction-nonce new-extraction-id)
    (ok new-extraction-id)
  )
)

(define-private (distribute-revenue (property-id uint) (revenue-amount uint))
  (ok true)
)

(define-public (distribute-to-holder (property-id uint) (holder principal) (revenue-amount uint))
  (let
    (
      (property (unwrap! (get-property property-id) err-not-found))
      (holder-balance (get balance (get-rights-balance property-id holder)))
      (total-issued (get total (get-total-rights-issued property-id)))
      (holder-share (/ (* revenue-amount holder-balance) total-issued))
      (current-revenue (get amount (get-revenue-balance holder)))
    )
    (asserts! (is-eq tx-sender (get owner property)) err-unauthorized)
    (asserts! (> total-issued u0) err-invalid-amount)
    (asserts! (> holder-balance u0) err-zero-amount)
    
    (map-set revenue-balances
      { holder: holder }
      { amount: (+ current-revenue holder-share) }
    )
    
    (ok holder-share)
  )
)

(define-public (withdraw-revenue)
  (let
    (
      (current-balance (get amount (get-revenue-balance tx-sender)))
    )
    (asserts! (> current-balance u0) err-zero-amount)
    
    (map-set revenue-balances
      { holder: tx-sender }
      { amount: u0 }
    )
    
    (ok current-balance)
  )
)

(define-public (update-property-status (property-id uint) (active bool))
  (let
    (
      (property (unwrap! (get-property property-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner property)) err-unauthorized)
    
    (map-set properties
      { property-id: property-id }
      (merge property { active: active })
    )
    
    (ok true)
  )
)

(define-public (update-royalty-rate (property-id uint) (new-rate uint))
  (let
    (
      (property (unwrap! (get-property property-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner property)) err-unauthorized)
    (asserts! (<= new-rate u10000) err-invalid-amount)
    
    (map-set properties
      { property-id: property-id }
      (merge property { royalty-rate: new-rate })
    )
    
    (ok true)
  )
)

(define-public (transfer-property-ownership (property-id uint) (new-owner principal))
  (let
    (
      (property (unwrap! (get-property property-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner property)) err-unauthorized)
    
    (map-set properties
      { property-id: property-id }
      (merge property { owner: new-owner })
    )
    
    (ok true)
  )
)

(define-public (update-property-metadata 
    (property-id uint)
    (description (string-utf8 500))
    (estimated-lifetime uint)
  )
  (let
    (
      (property (unwrap! (get-property property-id) err-not-found))
      (metadata (unwrap! (get-property-metadata property-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner property)) err-unauthorized)
    
    (map-set property-metadata
      { property-id: property-id }
      (merge metadata 
        { 
          description: description,
          estimated-lifetime: estimated-lifetime
        }
      )
    )
    
    (ok true)
  )
)

;; title: mining-registry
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

