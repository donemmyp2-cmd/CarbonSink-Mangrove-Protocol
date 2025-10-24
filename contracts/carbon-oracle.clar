;; Carbon Oracle Contract
;; Handles biomass measurements and soil carbon sampling data feeds

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-oracle-not-found (err u201))
(define-constant err-unauthorized-oracle (err u202))
(define-constant err-invalid-data (err u203))
(define-constant err-measurement-exists (err u204))
(define-constant err-stale-data (err u205))

;; Data Variables
(define-data-var measurement-counter uint u0)
(define-data-var data-validity-period uint u144) ;; ~1 day in blocks

;; Data Maps
(define-map authorized-oracles
  { oracle: principal }
  {
    authorized: bool,
    specialization: (string-ascii 50),
    reputation-score: uint
  }
)

(define-map biomass-measurements
  { measurement-id: uint }
  {
    site-id: uint,
    measurement-date: uint,
    above-ground-biomass: uint,
    below-ground-biomass: uint,
    total-carbon-stock: uint,
    measurement-method: (string-ascii 50),
    oracle: principal,
    verified: bool
  }
)

(define-map soil-carbon-samples
  { sample-id: uint }
  {
    site-id: uint,
    sampling-date: uint,
    soil-depth: uint,
    carbon-density: uint,
    organic-matter-content: uint,
    sample-location: (string-ascii 100),
    oracle: principal,
    verified: bool
  }
)

(define-map verification-records
  { measurement-id: uint, verifier: principal }
  {
    verification-date: uint,
    verification-status: bool,
    notes: (string-ascii 200)
  }
)

(define-map oracle-submissions
  { oracle: principal }
  { total-submissions: uint, verified-submissions: uint }
)

;; Private Functions
(define-private (is-authorized-oracle (oracle principal))
  (default-to false (get authorized (map-get? authorized-oracles { oracle: oracle })))
)

(define-private (is-data-fresh (timestamp uint))
  (let (
    (current-height stacks-block-height)
    (validity-period (var-get data-validity-period))
  )
    (<= (- current-height timestamp) validity-period)
  )
)

(define-private (update-oracle-stats (oracle principal) (verified bool))
  (let (
    (stats (default-to 
      { total-submissions: u0, verified-submissions: u0 }
      (map-get? oracle-submissions { oracle: oracle })
    ))
  )
    (map-set oracle-submissions
      { oracle: oracle }
      {
        total-submissions: (+ (get total-submissions stats) u1),
        verified-submissions: (if verified 
          (+ (get verified-submissions stats) u1)
          (get verified-submissions stats)
        )
      }
    )
  )
)

;; Public Functions
(define-public (authorize-oracle
  (oracle principal)
  (specialization (string-ascii 50))
)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set authorized-oracles
      { oracle: oracle }
      {
        authorized: true,
        specialization: specialization,
        reputation-score: u100
      }
    )
    (ok true)
  )
)

(define-public (revoke-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (match (map-get? authorized-oracles { oracle: oracle })
      oracle-data
      (begin
        (map-set authorized-oracles
          { oracle: oracle }
          (merge oracle-data { authorized: false })
        )
        (ok true)
      )
      err-oracle-not-found
    )
  )
)

(define-public (submit-biomass-measurement
  (site-id uint)
  (above-ground-biomass uint)
  (below-ground-biomass uint)
  (total-carbon-stock uint)
  (measurement-method (string-ascii 50))
)
  (let (
    (new-measurement-id (+ (var-get measurement-counter) u1))
  )
    (asserts! (is-authorized-oracle tx-sender) err-unauthorized-oracle)
    (asserts! (> total-carbon-stock u0) err-invalid-data)
    (asserts! (>= total-carbon-stock (+ above-ground-biomass below-ground-biomass)) err-invalid-data)
    
    (map-set biomass-measurements
      { measurement-id: new-measurement-id }
      {
        site-id: site-id,
        measurement-date: stacks-block-height,
        above-ground-biomass: above-ground-biomass,
        below-ground-biomass: below-ground-biomass,
        total-carbon-stock: total-carbon-stock,
        measurement-method: measurement-method,
        oracle: tx-sender,
        verified: false
      }
    )
    (var-set measurement-counter new-measurement-id)
    (update-oracle-stats tx-sender false)
    (ok new-measurement-id)
  )
)

(define-public (submit-soil-carbon-sample
  (site-id uint)
  (soil-depth uint)
  (carbon-density uint)
  (organic-matter-content uint)
  (sample-location (string-ascii 100))
)
  (let (
    (new-sample-id (+ (var-get measurement-counter) u1))
  )
    (asserts! (is-authorized-oracle tx-sender) err-unauthorized-oracle)
    (asserts! (> carbon-density u0) err-invalid-data)
    (asserts! (> soil-depth u0) err-invalid-data)
    
    (map-set soil-carbon-samples
      { sample-id: new-sample-id }
      {
        site-id: site-id,
        sampling-date: stacks-block-height,
        soil-depth: soil-depth,
        carbon-density: carbon-density,
        organic-matter-content: organic-matter-content,
        sample-location: sample-location,
        oracle: tx-sender,
        verified: false
      }
    )
    (var-set measurement-counter new-sample-id)
    (update-oracle-stats tx-sender false)
    (ok new-sample-id)
  )
)

(define-public (verify-measurement
  (measurement-id uint)
  (verification-status bool)
  (notes (string-ascii 200))
)
  (let (
    (measurement (unwrap! (map-get? biomass-measurements { measurement-id: measurement-id }) err-oracle-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set biomass-measurements
      { measurement-id: measurement-id }
      (merge measurement { verified: verification-status })
    )
    
    (map-set verification-records
      { measurement-id: measurement-id, verifier: tx-sender }
      {
        verification-date: stacks-block-height,
        verification-status: verification-status,
        notes: notes
      }
    )
    
    (if verification-status
      (update-oracle-stats (get oracle measurement) true)
      true
    )
    (ok true)
  )
)

(define-public (update-oracle-reputation (oracle principal) (new-score uint))
  (let (
    (oracle-data (unwrap! (map-get? authorized-oracles { oracle: oracle }) err-oracle-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-score u100) err-invalid-data)
    
    (map-set authorized-oracles
      { oracle: oracle }
      (merge oracle-data { reputation-score: new-score })
    )
    (ok true)
  )
)

(define-public (set-data-validity-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set data-validity-period new-period)
    (ok true)
  )
)

;; Read Only Functions
(define-read-only (get-oracle-info (oracle principal))
  (map-get? authorized-oracles { oracle: oracle })
)

(define-read-only (get-biomass-measurement (measurement-id uint))
  (map-get? biomass-measurements { measurement-id: measurement-id })
)

(define-read-only (get-soil-sample (sample-id uint))
  (map-get? soil-carbon-samples { sample-id: sample-id })
)

(define-read-only (get-verification-record (measurement-id uint) (verifier principal))
  (map-get? verification-records { measurement-id: measurement-id, verifier: verifier })
)

(define-read-only (get-oracle-statistics (oracle principal))
  (map-get? oracle-submissions { oracle: oracle })
)

(define-read-only (is-measurement-verified (measurement-id uint))
  (match (map-get? biomass-measurements { measurement-id: measurement-id })
    measurement (ok (get verified measurement))
    err-oracle-not-found
  )
)

(define-read-only (get-total-measurements)
  (ok (var-get measurement-counter))
)

;; title: carbon-oracle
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

