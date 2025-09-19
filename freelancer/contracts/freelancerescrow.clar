;; Decentralized Freelancer Escrow Platform
;; Secure payment system for freelance work with milestone-based releases

;; Constants
(define-constant PLATFORM_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u400))
(define-constant ERR_PROJECT_NOT_FOUND (err u401))
(define-constant ERR_INSUFFICIENT_FUNDS (err u402))
(define-constant ERR_INVALID_STATUS (err u403))
(define-constant ERR_MILESTONE_NOT_FOUND (err u404))
(define-constant ERR_ALREADY_COMPLETED (err u405))
(define-constant ERR_DISPUTE_ACTIVE (err u406))
(define-constant ERR_INVALID_INPUT (err u407))
(define-constant ERR_DEADLINE_PASSED (err u408))

;; Data Variables
(define-data-var next-project-id uint u1)
(define-data-var next-milestone-id uint u1)
(define-data-var platform-commission uint u3) ;; 3% commission
(define-data-var dispute-resolution-fee uint u50) ;; 50 STX dispute fee

;; Data Maps
(define-map projects
  { project-id: uint }
  {
    title: (string-ascii 200),
    description: (string-ascii 500),
    client: principal,
    freelancer: principal,
    total-budget: uint,
    escrowed-amount: uint,
    status: (string-ascii 20), ;; "active", "completed", "disputed", "cancelled"
    deadline: uint,
    created-at: uint
  }
)

(define-map milestones
  { milestone-id: uint }
  {
    project-id: uint,
    title: (string-ascii 150),
    description: (string-ascii 300),
    payment-amount: uint,
    status: (string-ascii 15), ;; "pending", "submitted", "approved", "paid"
    deadline: uint,
    submission-hash: (string-ascii 64),
    created-at: uint
  }
)

(define-map freelancer-profiles
  { freelancer: principal }
  {
    name: (string-ascii 100),
    skills: (string-ascii 200),
    hourly-rate: uint,
    completed-projects: uint,
    total-earned: uint,
    reputation-score: uint,
    is-verified: bool
  }
)

(define-map client-profiles
  { client: principal }
  {
    company-name: (string-ascii 100),
    projects-posted: uint,
    total-spent: uint,
    reputation-score: uint,
    is-verified: bool
  }
)

(define-map disputes
  { project-id: uint }
  {
    raised-by: principal,
    reason: (string-ascii 300),
    status: (string-ascii 15), ;; "open", "resolved", "closed"
    resolution: (string-ascii 300),
    resolved-at: uint,
    created-at: uint
  }
)

;; Input Validation Functions
(define-private (is-valid-string-100 (input (string-ascii 100)))
  (and (> (len input) u0) (<= (len input) u100))
)

(define-private (is-valid-string-200 (input (string-ascii 200)))
  (and (> (len input) u0) (<= (len input) u200))
)

(define-private (is-valid-string-500 (input (string-ascii 500)))
  (and (> (len input) u0) (<= (len input) u500))
)

(define-private (is-valid-string-150 (input (string-ascii 150)))
  (and (> (len input) u0) (<= (len input) u150))
)

(define-private (is-valid-string-300 (input (string-ascii 300)))
  (and (> (len input) u0) (<= (len input) u300))
)

;; Added validation for submission hash
(define-private (is-valid-submission-hash (hash (string-ascii 64)))
  (and (> (len hash) u0) (<= (len hash) u64))
)

;; Added validation for milestone ID
(define-private (is-valid-milestone-id (milestone-id uint))
  (and (> milestone-id u0) (< milestone-id (var-get next-milestone-id)))
)

;; Added validation for principal addresses
(define-private (is-valid-principal (user principal))
  (not (is-eq user 'SP000000000000000000002Q6VF78))
)

(define-private (is-valid-budget (amount uint))
  (and (> amount u0) (<= amount u10000000)) ;; Max 10M STX
)

(define-private (is-valid-deadline (deadline uint))
  (> deadline stacks-block-height)
)

(define-private (is-project-active (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project-data (is-eq (get status project-data) "active")
    false
  )
)

;; Profile Management Functions
(define-public (create-freelancer-profile 
  (name (string-ascii 100)) 
  (skills (string-ascii 200)) 
  (hourly-rate uint))
  (begin
    ;; Fixed validation function call to match parameter type
    (asserts! (is-valid-string-100 name) ERR_INVALID_INPUT)
    (asserts! (is-valid-string-200 skills) ERR_INVALID_INPUT)
    (asserts! (> hourly-rate u0) ERR_INVALID_INPUT)
    
    (ok (map-set freelancer-profiles
      { freelancer: tx-sender }
      {
        name: name,
        skills: skills,
        hourly-rate: hourly-rate,
        completed-projects: u0,
        total-earned: u0,
        reputation-score: u100,
        is-verified: false
      }
    ))
  )
)

(define-public (create-client-profile (company-name (string-ascii 100)))
  (begin
    ;; Fixed validation function call to match parameter type
    (asserts! (is-valid-string-100 company-name) ERR_INVALID_INPUT)
    
    (ok (map-set client-profiles
      { client: tx-sender }
      {
        company-name: company-name,
        projects-posted: u0,
        total-spent: u0,
        reputation-score: u100,
        is-verified: false
      }
    ))
  )
)

;; Project Management Functions
(define-public (create-project 
  (title (string-ascii 200)) 
  (description (string-ascii 500)) 
  (freelancer principal) 
  (total-budget uint) 
  (deadline uint))
  (let ((project-id (var-get next-project-id)))
    (asserts! (is-valid-string-200 title) ERR_INVALID_INPUT)
    (asserts! (is-valid-string-500 description) ERR_INVALID_INPUT)
    ;; Added validation for freelancer principal
    (asserts! (is-valid-principal freelancer) ERR_INVALID_INPUT)
    (asserts! (is-valid-budget total-budget) ERR_INVALID_INPUT)
    (asserts! (is-valid-deadline deadline) ERR_INVALID_INPUT)
    (asserts! (is-some (map-get? freelancer-profiles { freelancer: freelancer })) ERR_UNAUTHORIZED)
    
    (map-set projects
      { project-id: project-id }
      {
        title: title,
        description: description,
        client: tx-sender,
        freelancer: freelancer,
        total-budget: total-budget,
        escrowed-amount: u0,
        status: "active",
        deadline: deadline,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-project-id (+ project-id u1))
    (ok project-id)
  )
)

(define-public (create-milestone 
  (project-id uint) 
  (title (string-ascii 150)) 
  (description (string-ascii 300)) 
  (payment-amount uint) 
  (deadline uint))
  (let (
    (milestone-id (var-get next-milestone-id))
    (project-data (unwrap! (map-get? projects { project-id: project-id }) ERR_PROJECT_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get client project-data)) ERR_UNAUTHORIZED)
    (asserts! (is-project-active project-id) ERR_INVALID_STATUS)
    (asserts! (is-valid-string-150 title) ERR_INVALID_INPUT)
    ;; Added validation for description parameter
    (asserts! (is-valid-string-300 description) ERR_INVALID_INPUT)
    (asserts! (is-valid-budget payment-amount) ERR_INVALID_INPUT)
    (asserts! (is-valid-deadline deadline) ERR_INVALID_INPUT)
    
    (map-set milestones
      { milestone-id: milestone-id }
      {
        project-id: project-id,
        title: title,
        description: description,
        payment-amount: payment-amount,
        status: "pending",
        deadline: deadline,
        submission-hash: "",
        created-at: stacks-block-height
      }
    )
    
    (var-set next-milestone-id (+ milestone-id u1))
    (ok milestone-id)
  )
)

(define-public (submit-milestone (milestone-id uint) (submission-hash (string-ascii 64)))
  (let (
    (milestone-data (unwrap! (map-get? milestones { milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
    (project-data (unwrap! (map-get? projects { project-id: (get project-id milestone-data) }) ERR_PROJECT_NOT_FOUND))
  )
    ;; Added validation for milestone-id parameter
    (asserts! (is-valid-milestone-id milestone-id) ERR_INVALID_INPUT)
    (asserts! (is-eq tx-sender (get freelancer project-data)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status milestone-data) "pending") ERR_INVALID_STATUS)
    ;; Added proper validation for submission-hash parameter
    (asserts! (is-valid-submission-hash submission-hash) ERR_INVALID_INPUT)
    
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone-data { 
        status: "submitted", 
        submission-hash: submission-hash 
      })
    )
    
    (ok true)
  )
)

(define-public (approve-milestone (milestone-id uint))
  (let (
    (milestone-data (unwrap! (map-get? milestones { milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
    (project-data (unwrap! (map-get? projects { project-id: (get project-id milestone-data) }) ERR_PROJECT_NOT_FOUND))
  )
    ;; Added validation for milestone-id parameter
    (asserts! (is-valid-milestone-id milestone-id) ERR_INVALID_INPUT)
    (asserts! (is-eq tx-sender (get client project-data)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status milestone-data) "submitted") ERR_INVALID_STATUS)
    
    ;; Mark milestone as approved and ready for payment
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone-data { status: "approved" })
    )
    
    (ok true)
  )
)

;; Dispute Management
(define-public (raise-dispute (project-id uint) (reason (string-ascii 300)))
  (let ((project-data (unwrap! (map-get? projects { project-id: project-id }) ERR_PROJECT_NOT_FOUND)))
    (asserts! (or (is-eq tx-sender (get client project-data)) 
                  (is-eq tx-sender (get freelancer project-data))) ERR_UNAUTHORIZED)
    (asserts! (is-project-active project-id) ERR_INVALID_STATUS)
    (asserts! (> (len reason) u0) ERR_INVALID_INPUT)
    
    (map-set disputes
      { project-id: project-id }
      {
        raised-by: tx-sender,
        reason: reason,
        status: "open",
        resolution: "",
        resolved-at: u0,
        created-at: stacks-block-height
      }
    )
    
    ;; Update project status to disputed
    (map-set projects
      { project-id: project-id }
      (merge project-data { status: "disputed" })
    )
    
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-project (project-id uint))
  (map-get? projects { project-id: project-id })
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones { milestone-id: milestone-id })
)

(define-read-only (get-freelancer-profile (freelancer principal))
  (map-get? freelancer-profiles { freelancer: freelancer })
)

(define-read-only (get-client-profile (client principal))
  (map-get? client-profiles { client: client })
)

(define-read-only (get-dispute (project-id uint))
  (map-get? disputes { project-id: project-id })
)

(define-read-only (get-platform-commission)
  (var-get platform-commission)
)
