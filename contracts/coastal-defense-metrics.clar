;; Coastal Defense Metrics Contract
;; Quantifies wave attenuation and erosion prevention from mangrove ecosystems

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-site-not-found (err u301))
(define-constant err-invalid-measurement (err u302))
(define-constant err-unauthorized (err u303))
(define-constant err-duplicate-entry (err u304))

;; Data Variables
(define-data-var metric-counter uint u0)
(define-data-var wave-reduction-threshold uint u20) ;; Minimum 20% reduction

;; Data Maps
(define-map coastal-sites
  { site-id: uint }
  {
    site-name: (string-ascii 100),
    coastline-length: uint,
    mangrove-coverage: uint,
    baseline-established: bool,
    monitoring-authority: principal
  }
)

(define-map wave-attenuation-data
  { metric-id: uint }
  {
    site-id: uint,
    measurement-date: uint,
    wave-height-before: uint,
    wave-height-after: uint,
    attenuation-percentage: uint,
    storm-category: (string-ascii 30),
    recorded-by: principal
  }
)

(define-map erosion-prevention-data
  { metric-id: uint }
  {
    site-id: uint,
    measurement-date: uint,
    sediment-retention: uint,
    shoreline-change: int,
    erosion-rate-reduction: uint,
    measurement-period: uint,
    recorded-by: principal
  }
)

(define-map infrastructure-protection
  { site-id: uint }
  {
    protected-structures: uint,
    estimated-value: uint,
    risk-reduction-percentage: uint,
    last-assessment: uint
  }
)

(define-map storm-surge-events
  { event-id: uint }
  {
    site-id: uint,
    event-date: uint,
    surge-height: uint,
    mangrove-buffer-effectiveness: uint,
    damage-prevented-estimate: uint,
    event-severity: (string-ascii 30)
  }
)

(define-map authorized-monitors
  { monitor: principal }
  { authorized: bool, specialization: (string-ascii 50) }
)

;; Private Functions
(define-private (is-authorized-monitor (monitor principal))
  (or
    (is-eq monitor contract-owner)
    (default-to false (get authorized (map-get? authorized-monitors { monitor: monitor })))
  )
)

(define-private (calculate-attenuation (before uint) (after uint))
  (if (is-eq before u0)
    u0
    (/ (* (- before after) u100) before)
  )
)

(define-private (is-site-manager (site-id uint) (caller principal))
  (match (map-get? coastal-sites { site-id: site-id })
    site (or
      (is-eq caller contract-owner)
      (is-eq caller (get monitoring-authority site))
    )
    false
  )
)

;; Public Functions
(define-public (register-coastal-site
  (site-name (string-ascii 100))
  (coastline-length uint)
  (mangrove-coverage uint)
)
  (let (
    (new-site-id (+ (var-get metric-counter) u1))
  )
    (asserts! (> coastline-length u0) err-invalid-measurement)
    (asserts! (<= mangrove-coverage coastline-length) err-invalid-measurement)
    
    (map-set coastal-sites
      { site-id: new-site-id }
      {
        site-name: site-name,
        coastline-length: coastline-length,
        mangrove-coverage: mangrove-coverage,
        baseline-established: false,
        monitoring-authority: tx-sender
      }
    )
    (var-set metric-counter new-site-id)
    (ok new-site-id)
  )
)

(define-public (authorize-monitor
  (monitor principal)
  (specialization (string-ascii 50))
)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set authorized-monitors
      { monitor: monitor }
      { authorized: true, specialization: specialization }
    )
    (ok true)
  )
)

(define-public (record-wave-attenuation
  (site-id uint)
  (wave-height-before uint)
  (wave-height-after uint)
  (storm-category (string-ascii 30))
)
  (let (
    (new-metric-id (+ (var-get metric-counter) u1))
    (attenuation (calculate-attenuation wave-height-before wave-height-after))
  )
    (asserts! (is-some (map-get? coastal-sites { site-id: site-id })) err-site-not-found)
    (asserts! (is-authorized-monitor tx-sender) err-unauthorized)
    (asserts! (>= wave-height-before wave-height-after) err-invalid-measurement)
    
    (map-set wave-attenuation-data
      { metric-id: new-metric-id }
      {
        site-id: site-id,
        measurement-date: stacks-block-height,
        wave-height-before: wave-height-before,
        wave-height-after: wave-height-after,
        attenuation-percentage: attenuation,
        storm-category: storm-category,
        recorded-by: tx-sender
      }
    )
    (var-set metric-counter new-metric-id)
    (ok new-metric-id)
  )
)

(define-public (record-erosion-prevention
  (site-id uint)
  (sediment-retention uint)
  (shoreline-change int)
  (erosion-rate-reduction uint)
  (measurement-period uint)
)
  (let (
    (new-metric-id (+ (var-get metric-counter) u1))
  )
    (asserts! (is-some (map-get? coastal-sites { site-id: site-id })) err-site-not-found)
    (asserts! (is-authorized-monitor tx-sender) err-unauthorized)
    (asserts! (<= erosion-rate-reduction u100) err-invalid-measurement)
    
    (map-set erosion-prevention-data
      { metric-id: new-metric-id }
      {
        site-id: site-id,
        measurement-date: stacks-block-height,
        sediment-retention: sediment-retention,
        shoreline-change: shoreline-change,
        erosion-rate-reduction: erosion-rate-reduction,
        measurement-period: measurement-period,
        recorded-by: tx-sender
      }
    )
    (var-set metric-counter new-metric-id)
    (ok new-metric-id)
  )
)

(define-public (update-infrastructure-protection
  (site-id uint)
  (protected-structures uint)
  (estimated-value uint)
  (risk-reduction-percentage uint)
)
  (begin
    (asserts! (is-some (map-get? coastal-sites { site-id: site-id })) err-site-not-found)
    (asserts! (is-site-manager site-id tx-sender) err-unauthorized)
    (asserts! (<= risk-reduction-percentage u100) err-invalid-measurement)
    
    (map-set infrastructure-protection
      { site-id: site-id }
      {
        protected-structures: protected-structures,
        estimated-value: estimated-value,
        risk-reduction-percentage: risk-reduction-percentage,
        last-assessment: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (record-storm-surge-event
  (site-id uint)
  (surge-height uint)
  (buffer-effectiveness uint)
  (damage-prevented uint)
  (event-severity (string-ascii 30))
)
  (let (
    (new-event-id (+ (var-get metric-counter) u1))
  )
    (asserts! (is-some (map-get? coastal-sites { site-id: site-id })) err-site-not-found)
    (asserts! (is-authorized-monitor tx-sender) err-unauthorized)
    (asserts! (<= buffer-effectiveness u100) err-invalid-measurement)
    
    (map-set storm-surge-events
      { event-id: new-event-id }
      {
        site-id: site-id,
        event-date: stacks-block-height,
        surge-height: surge-height,
        mangrove-buffer-effectiveness: buffer-effectiveness,
        damage-prevented-estimate: damage-prevented,
        event-severity: event-severity
      }
    )
    (var-set metric-counter new-event-id)
    (ok new-event-id)
  )
)

(define-public (establish-baseline (site-id uint))
  (let (
    (site (unwrap! (map-get? coastal-sites { site-id: site-id }) err-site-not-found))
  )
    (asserts! (is-site-manager site-id tx-sender) err-unauthorized)
    
    (map-set coastal-sites
      { site-id: site-id }
      (merge site { baseline-established: true })
    )
    (ok true)
  )
)

;; Read Only Functions
(define-read-only (get-coastal-site (site-id uint))
  (map-get? coastal-sites { site-id: site-id })
)

(define-read-only (get-wave-attenuation-metric (metric-id uint))
  (map-get? wave-attenuation-data { metric-id: metric-id })
)

(define-read-only (get-erosion-prevention-metric (metric-id uint))
  (map-get? erosion-prevention-data { metric-id: metric-id })
)

(define-read-only (get-infrastructure-protection (site-id uint))
  (map-get? infrastructure-protection { site-id: site-id })
)

(define-read-only (get-storm-surge-event (event-id uint))
  (map-get? storm-surge-events { event-id: event-id })
)

(define-read-only (get-total-metrics)
  (ok (var-get metric-counter))
)

(define-read-only (is-monitor-authorized (monitor principal))
  (ok (is-authorized-monitor monitor))
)

;; title: coastal-defense-metrics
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

