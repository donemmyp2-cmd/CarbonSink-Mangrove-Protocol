;; Community Stewardship Contract
;; Rewards local communities for protection and monitoring activities

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u500))
(define-constant err-not-found (err u501))
(define-constant err-unauthorized (err u502))
(define-constant err-insufficient-funds (err u503))
(define-constant err-invalid-amount (err u504))
(define-constant err-already-claimed (err u505))
(define-constant err-invalid-task (err u506))

;; Data Variables
(define-data-var reward-pool uint u0)
(define-data-var task-counter uint u0)
(define-data-var community-counter uint u0)
(define-data-var base-monitoring-reward uint u1000)
(define-data-var base-protection-reward uint u2000)

;; Data Maps
(define-map community-groups
  { community-id: uint }
  {
    community-name: (string-ascii 100),
    location: (string-ascii 100),
    member-count: uint,
    lead-contact: principal,
    total-rewards-earned: uint,
    reputation-score: uint,
    active: bool
  }
)

(define-map community-members
  { member: principal }
  {
    community-id: uint,
    join-date: uint,
    tasks-completed: uint,
    total-earned: uint,
    active: bool
  }
)

(define-map stewardship-tasks
  { task-id: uint }
  {
    site-id: uint,
    task-type: (string-ascii 50),
    description: (string-ascii 200),
    reward-amount: uint,
    assigned-community: uint,
    assigned-member: (optional principal),
    status: (string-ascii 20),
    created-date: uint,
    completion-date: (optional uint)
  }
)

(define-map reward-claims
  { claim-id: uint }
  {
    task-id: uint,
    claimant: principal,
    amount: uint,
    claim-date: uint,
    approved: bool,
    paid: bool
  }
)

(define-map monitoring-activities
  { activity-id: uint }
  {
    site-id: uint,
    community-id: uint,
    member: principal,
    activity-type: (string-ascii 50),
    activity-date: uint,
    verification-data: (string-ascii 200),
    reward-earned: uint
  }
)

(define-map protection-activities
  { activity-id: uint }
  {
    site-id: uint,
    community-id: uint,
    member: principal,
    protection-type: (string-ascii 50),
    activity-date: uint,
    area-protected: uint,
    reward-earned: uint
  }
)

;; Private Functions
(define-private (is-community-lead (community-id uint) (caller principal))
  (match (map-get? community-groups { community-id: community-id })
    community (is-eq caller (get lead-contact community))
    false
  )
)

(define-private (is-community-member (caller principal))
  (match (map-get? community-members { member: caller })
    member (get active member)
    false
  )
)

(define-private (calculate-bonus-reward (base-reward uint) (reputation uint))
  (let (
    (bonus-percentage (/ reputation u10))
  )
    (+ base-reward (/ (* base-reward bonus-percentage) u100))
  )
)

;; Public Functions
(define-public (register-community
  (community-name (string-ascii 100))
  (location (string-ascii 100))
  (member-count uint)
)
  (let (
    (new-community-id (+ (var-get community-counter) u1))
  )
    (asserts! (> member-count u0) err-invalid-amount)
    
    (map-set community-groups
      { community-id: new-community-id }
      {
        community-name: community-name,
        location: location,
        member-count: member-count,
        lead-contact: tx-sender,
        total-rewards-earned: u0,
        reputation-score: u50,
        active: true
      }
    )
    (var-set community-counter new-community-id)
    (ok new-community-id)
  )
)

(define-public (join-community (community-id uint))
  (let (
    (community (unwrap! (map-get? community-groups { community-id: community-id }) err-not-found))
  )
    (asserts! (get active community) err-invalid-task)
    
    (map-set community-members
      { member: tx-sender }
      {
        community-id: community-id,
        join-date: stacks-block-height,
        tasks-completed: u0,
        total-earned: u0,
        active: true
      }
    )
    (ok true)
  )
)

(define-public (create-stewardship-task
  (site-id uint)
  (task-type (string-ascii 50))
  (description (string-ascii 200))
  (reward-amount uint)
  (assigned-community uint)
)
  (let (
    (new-task-id (+ (var-get task-counter) u1))
  )
    (asserts! (or (is-eq tx-sender contract-owner) (is-community-lead assigned-community tx-sender)) err-unauthorized)
    (asserts! (> reward-amount u0) err-invalid-amount)
    
    (map-set stewardship-tasks
      { task-id: new-task-id }
      {
        site-id: site-id,
        task-type: task-type,
        description: description,
        reward-amount: reward-amount,
        assigned-community: assigned-community,
        assigned-member: none,
        status: "open",
        created-date: stacks-block-height,
        completion-date: none
      }
    )
    (var-set task-counter new-task-id)
    (ok new-task-id)
  )
)

(define-public (claim-task (task-id uint))
  (let (
    (task (unwrap! (map-get? stewardship-tasks { task-id: task-id }) err-not-found))
    (member (unwrap! (map-get? community-members { member: tx-sender }) err-unauthorized))
  )
    (asserts! (is-eq (get status task) "open") err-invalid-task)
    (asserts! (is-eq (get community-id member) (get assigned-community task)) err-unauthorized)
    
    (map-set stewardship-tasks
      { task-id: task-id }
      (merge task {
        assigned-member: (some tx-sender),
        status: "in-progress"
      })
    )
    (ok true)
  )
)

(define-public (complete-task (task-id uint))
  (let (
    (task (unwrap! (map-get? stewardship-tasks { task-id: task-id }) err-not-found))
  )
    (asserts! (is-eq (some tx-sender) (get assigned-member task)) err-unauthorized)
    (asserts! (is-eq (get status task) "in-progress") err-invalid-task)
    
    (map-set stewardship-tasks
      { task-id: task-id }
      (merge task {
        status: "completed",
        completion-date: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

(define-public (record-monitoring-activity
  (site-id uint)
  (activity-type (string-ascii 50))
  (verification-data (string-ascii 200))
)
  (let (
    (member (unwrap! (map-get? community-members { member: tx-sender }) err-unauthorized))
    (community (unwrap! (map-get? community-groups { community-id: (get community-id member) }) err-not-found))
    (new-activity-id (+ (var-get task-counter) u1))
    (reward (calculate-bonus-reward (var-get base-monitoring-reward) (get reputation-score community)))
  )
    (asserts! (get active member) err-unauthorized)
    
    (map-set monitoring-activities
      { activity-id: new-activity-id }
      {
        site-id: site-id,
        community-id: (get community-id member),
        member: tx-sender,
        activity-type: activity-type,
        activity-date: stacks-block-height,
        verification-data: verification-data,
        reward-earned: reward
      }
    )
    
    (map-set community-members
      { member: tx-sender }
      (merge member {
        tasks-completed: (+ (get tasks-completed member) u1),
        total-earned: (+ (get total-earned member) reward)
      })
    )
    (var-set task-counter new-activity-id)
    (ok reward)
  )
)

(define-public (record-protection-activity
  (site-id uint)
  (protection-type (string-ascii 50))
  (area-protected uint)
)
  (let (
    (member (unwrap! (map-get? community-members { member: tx-sender }) err-unauthorized))
    (community (unwrap! (map-get? community-groups { community-id: (get community-id member) }) err-not-found))
    (new-activity-id (+ (var-get task-counter) u1))
    (reward (calculate-bonus-reward (var-get base-protection-reward) (get reputation-score community)))
  )
    (asserts! (get active member) err-unauthorized)
    (asserts! (> area-protected u0) err-invalid-amount)
    
    (map-set protection-activities
      { activity-id: new-activity-id }
      {
        site-id: site-id,
        community-id: (get community-id member),
        member: tx-sender,
        protection-type: protection-type,
        activity-date: stacks-block-height,
        area-protected: area-protected,
        reward-earned: reward
      }
    )
    
    (map-set community-members
      { member: tx-sender }
      (merge member {
        tasks-completed: (+ (get tasks-completed member) u1),
        total-earned: (+ (get total-earned member) reward)
      })
    )
    (var-set task-counter new-activity-id)
    (ok reward)
  )
)

(define-public (update-community-reputation (community-id uint) (new-score uint))
  (let (
    (community (unwrap! (map-get? community-groups { community-id: community-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-score u100) err-invalid-amount)
    
    (map-set community-groups
      { community-id: community-id }
      (merge community { reputation-score: new-score })
    )
    (ok true)
  )
)

(define-public (fund-reward-pool (amount uint))
  (begin
    (var-set reward-pool (+ (var-get reward-pool) amount))
    (ok true)
  )
)

;; Read Only Functions
(define-read-only (get-community-info (community-id uint))
  (map-get? community-groups { community-id: community-id })
)

(define-read-only (get-member-info (member principal))
  (map-get? community-members { member: member })
)

(define-read-only (get-task-info (task-id uint))
  (map-get? stewardship-tasks { task-id: task-id })
)

(define-read-only (get-monitoring-activity (activity-id uint))
  (map-get? monitoring-activities { activity-id: activity-id })
)

(define-read-only (get-protection-activity (activity-id uint))
  (map-get? protection-activities { activity-id: activity-id })
)

(define-read-only (get-reward-pool-balance)
  (ok (var-get reward-pool))
)

(define-read-only (get-total-communities)
  (ok (var-get community-counter))
)

;; title: community-stewardship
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

