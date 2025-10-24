;; Restoration Registry Contract
;; Tracks mangrove restoration sites, species planted, and survival rates

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-site-not-found (err u101))
(define-constant err-site-exists (err u102))
(define-constant err-invalid-coordinates (err u103))
(define-constant err-invalid-survival-rate (err u104))
(define-constant err-unauthorized (err u105))

;; Data Variables
(define-data-var site-counter uint u0)

;; Data Maps
(define-map restoration-sites
  { site-id: uint }
  {
    site-name: (string-ascii 100),
    latitude: int,
    longitude: int,
    total-area: uint,
    planting-date: uint,
    manager: principal,
    active: bool
  }
)

(define-map species-plantings
  { site-id: uint, species-id: uint }
  {
    species-name: (string-ascii 50),
    quantity-planted: uint,
    planting-density: uint,
    survival-count: uint,
    last-updated: uint
  }
)

(define-map site-managers
  { site-id: uint, manager: principal }
  { authorized: bool }
)

(define-map monitoring-records
  { site-id: uint, record-id: uint }
  {
    monitoring-date: uint,
    recorded-by: principal,
    notes: (string-ascii 200),
    health-score: uint
  }
)

;; Private Functions
(define-private (is-site-manager (site-id uint) (caller principal))
  (let (
    (site (unwrap! (map-get? restoration-sites { site-id: site-id }) false))
  )
    (or
      (is-eq caller contract-owner)
      (is-eq caller (get manager site))
      (default-to false (get authorized (map-get? site-managers { site-id: site-id, manager: caller })))
    )
  )
)

(define-private (calculate-survival-rate (survived uint) (planted uint))
  (if (is-eq planted u0)
    u0
    (/ (* survived u100) planted)
  )
)

;; Public Functions
(define-public (register-restoration-site
  (site-name (string-ascii 100))
  (latitude int)
  (longitude int)
  (total-area uint)
)
  (let (
    (new-site-id (+ (var-get site-counter) u1))
  )
    (asserts! (and (>= latitude -90000000) (<= latitude 90000000)) err-invalid-coordinates)
    (asserts! (and (>= longitude -180000000) (<= longitude 180000000)) err-invalid-coordinates)
    
    (map-set restoration-sites
      { site-id: new-site-id }
      {
        site-name: site-name,
        latitude: latitude,
        longitude: longitude,
        total-area: total-area,
        planting-date: stacks-block-height,
        manager: tx-sender,
        active: true
      }
    )
    (var-set site-counter new-site-id)
    (ok new-site-id)
  )
)

(define-public (add-species-planting
  (site-id uint)
  (species-id uint)
  (species-name (string-ascii 50))
  (quantity-planted uint)
  (planting-density uint)
)
  (begin
    (asserts! (is-some (map-get? restoration-sites { site-id: site-id })) err-site-not-found)
    (asserts! (is-site-manager site-id tx-sender) err-unauthorized)
    
    (map-set species-plantings
      { site-id: site-id, species-id: species-id }
      {
        species-name: species-name,
        quantity-planted: quantity-planted,
        planting-density: planting-density,
        survival-count: quantity-planted,
        last-updated: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (update-survival-count
  (site-id uint)
  (species-id uint)
  (survival-count uint)
)
  (let (
    (planting (unwrap! (map-get? species-plantings { site-id: site-id, species-id: species-id }) err-site-not-found))
  )
    (asserts! (is-site-manager site-id tx-sender) err-unauthorized)
    (asserts! (<= survival-count (get quantity-planted planting)) err-invalid-survival-rate)
    
    (map-set species-plantings
      { site-id: site-id, species-id: species-id }
      (merge planting {
        survival-count: survival-count,
        last-updated: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (add-monitoring-record
  (site-id uint)
  (record-id uint)
  (notes (string-ascii 200))
  (health-score uint)
)
  (begin
    (asserts! (is-some (map-get? restoration-sites { site-id: site-id })) err-site-not-found)
    (asserts! (is-site-manager site-id tx-sender) err-unauthorized)
    (asserts! (<= health-score u100) err-invalid-survival-rate)
    
    (map-set monitoring-records
      { site-id: site-id, record-id: record-id }
      {
        monitoring-date: stacks-block-height,
        recorded-by: tx-sender,
        notes: notes,
        health-score: health-score
      }
    )
    (ok true)
  )
)

(define-public (authorize-manager (site-id uint) (manager principal))
  (let (
    (site (unwrap! (map-get? restoration-sites { site-id: site-id }) err-site-not-found))
  )
    (asserts! (is-eq tx-sender (get manager site)) err-owner-only)
    
    (map-set site-managers
      { site-id: site-id, manager: manager }
      { authorized: true }
    )
    (ok true)
  )
)

(define-public (deactivate-site (site-id uint))
  (let (
    (site (unwrap! (map-get? restoration-sites { site-id: site-id }) err-site-not-found))
  )
    (asserts! (is-eq tx-sender (get manager site)) err-owner-only)
    
    (map-set restoration-sites
      { site-id: site-id }
      (merge site { active: false })
    )
    (ok true)
  )
)

;; Read Only Functions
(define-read-only (get-site-info (site-id uint))
  (map-get? restoration-sites { site-id: site-id })
)

(define-read-only (get-species-info (site-id uint) (species-id uint))
  (map-get? species-plantings { site-id: site-id, species-id: species-id })
)

(define-read-only (get-monitoring-record (site-id uint) (record-id uint))
  (map-get? monitoring-records { site-id: site-id, record-id: record-id })
)

(define-read-only (get-survival-rate (site-id uint) (species-id uint))
  (match (map-get? species-plantings { site-id: site-id, species-id: species-id })
    planting (ok (calculate-survival-rate (get survival-count planting) (get quantity-planted planting)))
    err-site-not-found
  )
)

(define-read-only (get-total-sites)
  (ok (var-get site-counter))
)

(define-read-only (is-authorized-manager (site-id uint) (manager principal))
  (ok (is-site-manager site-id manager))
)

;; title: restoration-registry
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

