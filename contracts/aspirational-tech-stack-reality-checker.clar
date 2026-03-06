;; title: aspirational-tech-stack-reality-checker
;; version: 1.0.0
;; summary: Analyzes alignment between claimed and actual technology usage
;; description: Tracks technology claims made in project documentation and compares them
;;              against actual implementation to provide transparency scores and identify
;;              discrepancies between aspirational and real tech stacks.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-PROJECT-NOT-FOUND (err u201))
(define-constant ERR-TECH-NOT-FOUND (err u202))
(define-constant ERR-PROJECT-ALREADY-EXISTS (err u203))
(define-constant ERR-INVALID-PERCENTAGE (err u204))
(define-constant ERR-TECH-ALREADY-EXISTS (err u205))

;; Technology category constants
(define-constant CATEGORY-FRONTEND u1)
(define-constant CATEGORY-BACKEND u2)
(define-constant CATEGORY-DATABASE u3)
(define-constant CATEGORY-DEVOPS u4)
(define-constant CATEGORY-OTHER u5)

;; Data Variables
(define-data-var project-counter uint u0)
(define-data-var tech-claim-counter uint u0)
(define-data-var tech-usage-counter uint u0)

;; Data Maps

;; Project registry
(define-map tech-projects
  { project-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    repository-url: (string-utf8 256),
    created-at: uint,
    last-updated: uint,
    total-claims: uint,
    verified-claims: uint
  }
)

;; Project name lookup
(define-map project-lookup
  { owner: principal, name: (string-ascii 100) }
  { project-id: uint }
)

;; Technology claims (what's documented)
(define-map technology-claims
  { claim-id: uint }
  {
    project-id: uint,
    technology-name: (string-ascii 50),
    category: uint,
    claimed-at: uint,
    claimed-usage-percentage: uint,
    is-verified: bool
  }
)

;; Actual technology usage (what's implemented)
(define-map technology-usage
  { usage-id: uint }
  {
    project-id: uint,
    technology-name: (string-ascii 50),
    category: uint,
    actual-usage-percentage: uint,
    verified-at: uint,
    verifier: principal
  }
)

;; Project technology claims lookup
(define-map project-tech-claims
  { project-id: uint, claim-index: uint }
  { claim-id: uint }
)

;; Project technology usage lookup
(define-map project-tech-usage
  { project-id: uint, usage-index: uint }
  { usage-id: uint }
)

;; Transparency scores
(define-map transparency-scores
  { project-id: uint }
  {
    total-claims: uint,
    verified-claims: uint,
    false-claims: uint,
    alignment-score: uint,
    credibility-rating: uint
  }
)

;; Technology claim to usage mapping
(define-map claim-usage-mapping
  { project-id: uint, technology-name: (string-ascii 50) }
  {
    claim-id: (optional uint),
    usage-id: (optional uint),
    discrepancy: int
  }
)

;; Public Functions

;; Register a new project for tracking
(define-public (register-tech-project 
    (project-name (string-ascii 100))
    (repository-url (string-utf8 256)))
  (let
    (
      (new-project-id (+ (var-get project-counter) u1))
      (current-time stacks-block-height)
    )
    (asserts! (is-none (map-get? project-lookup { owner: tx-sender, name: project-name })) ERR-PROJECT-ALREADY-EXISTS)
    
    (map-set tech-projects
      { project-id: new-project-id }
      {
        owner: tx-sender,
        name: project-name,
        repository-url: repository-url,
        created-at: current-time,
        last-updated: current-time,
        total-claims: u0,
        verified-claims: u0
      }
    )
    
    (map-set project-lookup
      { owner: tx-sender, name: project-name }
      { project-id: new-project-id }
    )
    
    (map-set transparency-scores
      { project-id: new-project-id }
      {
        total-claims: u0,
        verified-claims: u0,
        false-claims: u0,
        alignment-score: u100,
        credibility-rating: u100
      }
    )
    
    (var-set project-counter new-project-id)
    (ok new-project-id)
  )
)

;; Register a technology claim
(define-public (register-tech-claim
    (project-id uint)
    (technology-name (string-ascii 50))
    (category uint)
    (claimed-usage-percentage uint))
  (let
    (
      (new-claim-id (+ (var-get tech-claim-counter) u1))
      (project-info (unwrap! (map-get? tech-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get owner project-info)) ERR-NOT-AUTHORIZED)
    (asserts! (<= claimed-usage-percentage u100) ERR-INVALID-PERCENTAGE)
    (asserts! (>= category CATEGORY-FRONTEND) ERR-INVALID-PERCENTAGE)
    (asserts! (<= category CATEGORY-OTHER) ERR-INVALID-PERCENTAGE)
    
    (map-set technology-claims
      { claim-id: new-claim-id }
      {
        project-id: project-id,
        technology-name: technology-name,
        category: category,
        claimed-at: current-time,
        claimed-usage-percentage: claimed-usage-percentage,
        is-verified: false
      }
    )
    
    (map-set project-tech-claims
      { project-id: project-id, claim-index: (get total-claims project-info) }
      { claim-id: new-claim-id }
    )
    
    (map-set tech-projects
      { project-id: project-id }
      (merge project-info {
        total-claims: (+ (get total-claims project-info) u1),
        last-updated: current-time
      })
    )
    
    (map-set claim-usage-mapping
      { project-id: project-id, technology-name: technology-name }
      {
        claim-id: (some new-claim-id),
        usage-id: none,
        discrepancy: 0
      }
    )
    
    (var-set tech-claim-counter new-claim-id)
    (ok new-claim-id)
  )
)

;; Record actual technology usage
(define-public (record-tech-usage
    (project-id uint)
    (technology-name (string-ascii 50))
    (category uint)
    (actual-usage-percentage uint))
  (let
    (
      (new-usage-id (+ (var-get tech-usage-counter) u1))
      (project-info (unwrap! (map-get? tech-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
      (current-time stacks-block-height)
      (usage-count (get verified-claims project-info))
    )
    (asserts! (is-eq tx-sender (get owner project-info)) ERR-NOT-AUTHORIZED)
    (asserts! (<= actual-usage-percentage u100) ERR-INVALID-PERCENTAGE)
    
    (map-set technology-usage
      { usage-id: new-usage-id }
      {
        project-id: project-id,
        technology-name: technology-name,
        category: category,
        actual-usage-percentage: actual-usage-percentage,
        verified-at: current-time,
        verifier: tx-sender
      }
    )
    
    (map-set project-tech-usage
      { project-id: project-id, usage-index: usage-count }
      { usage-id: new-usage-id }
    )
    
    (map-set tech-projects
      { project-id: project-id }
      (merge project-info {
        verified-claims: (+ usage-count u1),
        last-updated: current-time
      })
    )
    
    (try! (update-claim-mapping project-id technology-name new-usage-id actual-usage-percentage))
    
    (var-set tech-usage-counter new-usage-id)
    (ok new-usage-id)
  )
)

;; Update transparency score
(define-public (calculate-transparency-score (project-id uint))
  (let
    (
      (project-info (unwrap! (map-get? tech-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
      (total-claims (get total-claims project-info))
      (verified-claims (get verified-claims project-info))
    )
    (asserts! (is-eq tx-sender (get owner project-info)) ERR-NOT-AUTHORIZED)
    
    (if (is-eq total-claims u0)
      (ok u100)
      (let
        (
          (alignment (/ (* verified-claims u100) total-claims))
        )
        (map-set transparency-scores
          { project-id: project-id }
          {
            total-claims: total-claims,
            verified-claims: verified-claims,
            false-claims: (- total-claims verified-claims),
            alignment-score: alignment,
            credibility-rating: alignment
          }
        )
        (ok alignment)
      )
    )
  )
)

;; Read-only Functions

;; Get project information
(define-read-only (get-tech-project (project-id uint))
  (ok (map-get? tech-projects { project-id: project-id }))
)

;; Get technology claim
(define-read-only (get-tech-claim (claim-id uint))
  (ok (map-get? technology-claims { claim-id: claim-id }))
)

;; Get technology usage
(define-read-only (get-tech-usage (usage-id uint))
  (ok (map-get? technology-usage { usage-id: usage-id }))
)

;; Get transparency score
(define-read-only (get-transparency-score (project-id uint))
  (ok (map-get? transparency-scores { project-id: project-id }))
)

;; Get project by name
(define-read-only (get-project-by-name (owner principal) (name (string-ascii 100)))
  (ok (map-get? project-lookup { owner: owner, name: name }))
)

;; Calculate stack alignment ratio
(define-read-only (calculate-stack-alignment (project-id uint))
  (let
    (
      (project-info (unwrap! (map-get? tech-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
      (total-claims (get total-claims project-info))
      (verified-claims (get verified-claims project-info))
    )
    (if (is-eq total-claims u0)
      (ok u0)
      (ok (/ (* verified-claims u100) total-claims))
    )
  )
)

;; Get claim-usage discrepancy for a technology
(define-read-only (get-tech-discrepancy 
    (project-id uint)
    (technology-name (string-ascii 50)))
  (ok (map-get? claim-usage-mapping { project-id: project-id, technology-name: technology-name }))
)

;; Private Functions

;; Update claim-usage mapping when usage is recorded
(define-private (update-claim-mapping 
    (project-id uint)
    (technology-name (string-ascii 50))
    (usage-id uint)
    (actual-percentage uint))
  (let
    (
      (existing-mapping (map-get? claim-usage-mapping { project-id: project-id, technology-name: technology-name }))
    )
    (match existing-mapping
      mapping
        (let
          (
            (claim-id-opt (get claim-id mapping))
          )
          (match claim-id-opt
            claim-id
              (let
                (
                  (claim-info (unwrap! (map-get? technology-claims { claim-id: claim-id }) ERR-TECH-NOT-FOUND))
                  (claimed-percentage (get claimed-usage-percentage claim-info))
                  (discrepancy (if (>= actual-percentage claimed-percentage)
                    (to-int (- actual-percentage claimed-percentage))
                    (to-int (- claimed-percentage actual-percentage))))
                )
                (map-set claim-usage-mapping
                  { project-id: project-id, technology-name: technology-name }
                  {
                    claim-id: (some claim-id),
                    usage-id: (some usage-id),
                    discrepancy: discrepancy
                  }
                )
                (ok true)
              )
            (begin
              (map-set claim-usage-mapping
                { project-id: project-id, technology-name: technology-name }
                {
                  claim-id: none,
                  usage-id: (some usage-id),
                  discrepancy: (to-int actual-percentage)
                }
              )
              (ok true)
            )
          )
        )
      (begin
        (map-set claim-usage-mapping
          { project-id: project-id, technology-name: technology-name }
          {
            claim-id: none,
            usage-id: (some usage-id),
            discrepancy: (to-int actual-percentage)
          }
        )
        (ok true)
      )
    )
  )
)

