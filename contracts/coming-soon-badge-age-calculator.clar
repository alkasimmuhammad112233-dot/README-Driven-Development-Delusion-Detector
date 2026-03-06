;; title: coming-soon-badge-age-calculator
;; version: 1.0.0
;; summary: Tracks feature promises and calculates accountability metrics
;; description: Manages lifecycle of feature promises, tracking when features are marked as
;;              "coming soon" and calculating how long they remain in that state to provide
;;              transparency and accountability metrics for software projects.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-FEATURE-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STATUS (err u102))
(define-constant ERR-FEATURE-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-TIMESTAMP (err u104))
(define-constant ERR-PROJECT-NOT-FOUND (err u105))

;; Feature status codes
(define-constant STATUS-PLANNED u1)
(define-constant STATUS-IN-PROGRESS u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-ABANDONED u4)

;; Data Variables
(define-data-var feature-id-nonce uint u0)
(define-data-var project-id-nonce uint u0)

;; Data Maps

;; Projects registry
(define-map projects
  { project-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    created-at: uint,
    total-features: uint,
    completed-features: uint
  }
)

;; Feature promises tracking
(define-map features
  { feature-id: uint }
  {
    project-id: uint,
    owner: principal,
    description: (string-utf8 256),
    status: uint,
    promised-at: uint,
    started-at: (optional uint),
    completed-at: (optional uint),
    last-updated: uint
  }
)

;; Project ownership lookup
(define-map project-owners
  { owner: principal, name: (string-ascii 100) }
  { project-id: uint }
)

;; Feature lookup by project
(define-map project-features
  { project-id: uint, feature-index: uint }
  { feature-id: uint }
)

;; Reputation scores
(define-map reputation-scores
  { project-id: uint }
  {
    total-promises: uint,
    kept-promises: uint,
    broken-promises: uint,
    avg-completion-time: uint,
    score: uint
  }
)

;; Public Functions

;; Register a new project
(define-public (register-project (project-name (string-ascii 100)))
  (let
    (
      (new-project-id (+ (var-get project-id-nonce) u1))
      (current-time stacks-block-height)
    )
    (asserts! (is-none (map-get? project-owners { owner: tx-sender, name: project-name })) ERR-FEATURE-ALREADY-EXISTS)
    
    (map-set projects
      { project-id: new-project-id }
      {
        owner: tx-sender,
        name: project-name,
        created-at: current-time,
        total-features: u0,
        completed-features: u0
      }
    )
    
    (map-set project-owners
      { owner: tx-sender, name: project-name }
      { project-id: new-project-id }
    )
    
    (map-set reputation-scores
      { project-id: new-project-id }
      {
        total-promises: u0,
        kept-promises: u0,
        broken-promises: u0,
        avg-completion-time: u0,
        score: u100
      }
    )
    
    (var-set project-id-nonce new-project-id)
    (ok new-project-id)
  )
)

;; Register a new feature promise
(define-public (register-feature-promise 
    (project-id uint)
    (description (string-utf8 256))
    (promised-at uint))
  (let
    (
      (new-feature-id (+ (var-get feature-id-nonce) u1))
      (project-info (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get owner project-info)) ERR-NOT-AUTHORIZED)
    (asserts! (<= promised-at current-time) ERR-INVALID-TIMESTAMP)
    
    (map-set features
      { feature-id: new-feature-id }
      {
        project-id: project-id,
        owner: tx-sender,
        description: description,
        status: STATUS-PLANNED,
        promised-at: promised-at,
        started-at: none,
        completed-at: none,
        last-updated: current-time
      }
    )
    
    (map-set project-features
      { project-id: project-id, feature-index: (get total-features project-info) }
      { feature-id: new-feature-id }
    )
    
    (map-set projects
      { project-id: project-id }
      (merge project-info { total-features: (+ (get total-features project-info) u1) })
    )
    
    (var-set feature-id-nonce new-feature-id)
    (ok new-feature-id)
  )
)

;; Update feature status
(define-public (update-feature-status (feature-id uint) (new-status uint))
  (let
    (
      (feature-info (unwrap! (map-get? features { feature-id: feature-id }) ERR-FEATURE-NOT-FOUND))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get owner feature-info)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-status STATUS-ABANDONED) ERR-INVALID-STATUS)
    (asserts! (>= new-status STATUS-PLANNED) ERR-INVALID-STATUS)
    
    (if (is-eq new-status STATUS-IN-PROGRESS)
      (begin
        (map-set features
          { feature-id: feature-id }
          (merge feature-info {
            status: new-status,
            started-at: (some current-time),
            last-updated: current-time
          })
        )
        (ok true)
      )
      (if (is-eq new-status STATUS-COMPLETED)
        (begin
          (map-set features
            { feature-id: feature-id }
            (merge feature-info {
              status: new-status,
              completed-at: (some current-time),
              last-updated: current-time
            })
          )
          (update-project-completion (get project-id feature-info))
        )
        (begin
          (map-set features
            { feature-id: feature-id }
            (merge feature-info {
              status: new-status,
              last-updated: current-time
            })
          )
          (ok true)
        )
      )
    )
  )
)

;; Read-only Functions

;; Get project information
(define-read-only (get-project (project-id uint))
  (ok (map-get? projects { project-id: project-id }))
)

;; Get feature information
(define-read-only (get-feature (feature-id uint))
  (ok (map-get? features { feature-id: feature-id }))
)

;; Calculate promise age in blocks
(define-read-only (calculate-promise-age (feature-id uint))
  (let
    (
      (feature-info (unwrap! (map-get? features { feature-id: feature-id }) ERR-FEATURE-NOT-FOUND))
      (current-time stacks-block-height)
    )
    (if (is-eq (get status feature-info) STATUS-COMPLETED)
      (ok (- (default-to current-time (get completed-at feature-info)) (get promised-at feature-info)))
      (ok (- current-time (get promised-at feature-info)))
    )
  )
)

;; Get reputation score for a project
(define-read-only (get-reputation-score (project-id uint))
  (ok (map-get? reputation-scores { project-id: project-id }))
)

;; Calculate project completion rate
(define-read-only (get-completion-rate (project-id uint))
  (let
    (
      (project-info (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    )
    (if (is-eq (get total-features project-info) u0)
      (ok u0)
      (ok (/ (* (get completed-features project-info) u100) (get total-features project-info)))
    )
  )
)

;; Get project ID by owner and name
(define-read-only (get-project-id (owner principal) (name (string-ascii 100)))
  (ok (map-get? project-owners { owner: owner, name: name }))
)

;; Get feature by project and index
(define-read-only (get-project-feature (project-id uint) (feature-index uint))
  (ok (map-get? project-features { project-id: project-id, feature-index: feature-index }))
)

;; Private Functions

;; Update project completion metrics
(define-private (update-project-completion (project-id uint))
  (let
    (
      (project-info (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    )
    (map-set projects
      { project-id: project-id }
      (merge project-info {
        completed-features: (+ (get completed-features project-info) u1)
      })
    )
    (ok true)
  )
)

