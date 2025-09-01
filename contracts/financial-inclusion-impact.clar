;; Financial Inclusion Impact Measurement System
;; A comprehensive smart contract for tracking and measuring financial inclusion impact
;; across multiple dimensions including baseline establishment, progress tracking,
;; service adoption analytics, barrier identification, and stakeholder engagement

;; ============================================================================
;; CONSTANTS
;; ============================================================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INVALID-PARAMS (err u400))
(define-constant ERR-INSUFFICIENT-PERMISSIONS (err u403))

;; Impact measurement categories
(define-constant IMPACT-ECONOMIC u1)
(define-constant IMPACT-SOCIAL u2)
(define-constant IMPACT-ACCESS u3)

;; Stakeholder roles
(define-constant ROLE-ADMINISTRATOR u1)
(define-constant ROLE-EVALUATOR u2)
(define-constant ROLE-REPORTER u3)
(define-constant ROLE-VIEWER u4)

;; Service categories
(define-constant SERVICE-BANKING u1)
(define-constant SERVICE-CREDIT u2)
(define-constant SERVICE-INSURANCE u3)
(define-constant SERVICE-PAYMENTS u4)
(define-constant SERVICE-SAVINGS u5)

;; ============================================================================
;; DATA VARIABLES
;; ============================================================================

(define-data-var next-program-id uint u1)
(define-data-var next-measurement-id uint u1)
(define-data-var next-barrier-id uint u1)
(define-data-var next-service-id uint u1)
(define-data-var contract-active bool true)

;; ============================================================================
;; DATA MAPS
;; ============================================================================

;; Stakeholder management
(define-map stakeholders 
  { address: principal }
  {
    role: uint,
    name: (string-ascii 64),
    organization: (string-ascii 128),
    registered-at: uint,
    active: bool
  }
)

;; Financial inclusion programs
(define-map programs
  { program-id: uint }
  {
    name: (string-ascii 128),
    description: (string-ascii 256),
    target-population: uint,
    start-block: uint,
    end-block: (optional uint),
    administrator: principal,
    active: bool
  }
)

;; Baseline measurements for programs
(define-map baselines
  { program-id: uint }
  {
    economic-score: uint,
    social-score: uint,
    access-score: uint,
    total-beneficiaries: uint,
    measurement-date: uint,
    measured-by: principal
  }
)

;; Progress measurements over time
(define-map measurements
  { measurement-id: uint }
  {
    program-id: uint,
    measurement-type: uint,
    score: uint,
    beneficiaries-count: uint,
    measurement-date: uint,
    measured-by: principal,
    notes: (string-ascii 256)
  }
)

;; Service adoption tracking
(define-map services
  { service-id: uint }
  {
    program-id: uint,
    service-type: uint,
    service-name: (string-ascii 64),
    adoption-count: uint,
    usage-frequency: uint,
    geographic-area: (string-ascii 64),
    demographic-group: (string-ascii 64),
    recorded-at: uint
  }
)

;; Barrier identification and tracking
(define-map barriers
  { barrier-id: uint }
  {
    program-id: uint,
    barrier-type: (string-ascii 64),
    description: (string-ascii 256),
    severity-level: uint,
    affected-population: uint,
    identified-date: uint,
    solution-proposed: (optional (string-ascii 256)),
    solution-implemented: bool,
    identified-by: principal
  }
)

;; Impact reports for stakeholder engagement
(define-map impact-reports
  { program-id: uint, report-period: uint }
  {
    economic-improvement: uint,
    social-improvement: uint,
    access-improvement: uint,
    services-adopted: uint,
    barriers-addressed: uint,
    beneficiaries-reached: uint,
    report-date: uint,
    generated-by: principal
  }
)

;; Program participant tracking
(define-map participants
  { program-id: uint, participant-id: principal }
  {
    enrollment-date: uint,
    baseline-economic: uint,
    baseline-social: uint,
    baseline-access: uint,
    current-economic: uint,
    current-social: uint,
    current-access: uint,
    services-used: (list 10 uint),
    last-updated: uint
  }
)

;; ============================================================================
;; PRIVATE FUNCTIONS
;; ============================================================================

(define-private (is-authorized (required-role uint))
  (let ((stakeholder (map-get? stakeholders { address: tx-sender })))
    (match stakeholder
      some-stakeholder (and 
        (get active some-stakeholder)
        (>= (get role some-stakeholder) required-role)
      )
      false
    )
  )
)

(define-private (program-exists (program-id uint))
  (is-some (map-get? programs { program-id: program-id }))
)

(define-private (calculate-impact-score (economic uint) (social uint) (access uint))
  (/ (+ economic social access) u3)
)

(define-private (increment-program-id)
  (let ((current-id (var-get next-program-id)))
    (var-set next-program-id (+ current-id u1))
    current-id
  )
)

(define-private (increment-measurement-id)
  (let ((current-id (var-get next-measurement-id)))
    (var-set next-measurement-id (+ current-id u1))
    current-id
  )
)

(define-private (increment-barrier-id)
  (let ((current-id (var-get next-barrier-id)))
    (var-set next-barrier-id (+ current-id u1))
    current-id
  )
)

(define-private (increment-service-id)
  (let ((current-id (var-get next-service-id)))
    (var-set next-service-id (+ current-id u1))
    current-id
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - STAKEHOLDER MANAGEMENT
;; ============================================================================

(define-public (register-stakeholder 
  (address principal) 
  (role uint) 
  (name (string-ascii 64)) 
  (organization (string-ascii 128))
)
  (begin
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized ROLE-ADMINISTRATOR)) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? stakeholders { address: address })) ERR-ALREADY-EXISTS)
    (asserts! (<= role ROLE-VIEWER) ERR-INVALID-PARAMS)
    
    (map-set stakeholders
      { address: address }
      {
        role: role,
        name: name,
        organization: organization,
        registered-at: block-height,
        active: true
      }
    )
    (ok true)
  )
)

(define-public (update-stakeholder-status (address principal) (active bool))
  (begin
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized ROLE-ADMINISTRATOR)) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? stakeholders { address: address })) ERR-NOT-FOUND)
    
    (map-set stakeholders
      { address: address }
      (merge 
        (unwrap! (map-get? stakeholders { address: address }) ERR-NOT-FOUND)
        { active: active }
      )
    )
    (ok true)
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - PROGRAM MANAGEMENT
;; ============================================================================

(define-public (create-program
  (name (string-ascii 128))
  (description (string-ascii 256))
  (target-population uint)
  (duration-blocks uint)
)
  (let ((program-id (increment-program-id)))
    (begin
      (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
      (asserts! (is-authorized ROLE-ADMINISTRATOR) ERR-UNAUTHORIZED)
      (asserts! (> target-population u0) ERR-INVALID-PARAMS)
      (asserts! (> duration-blocks u0) ERR-INVALID-PARAMS)
      
      (map-set programs
        { program-id: program-id }
        {
          name: name,
          description: description,
          target-population: target-population,
          start-block: block-height,
          end-block: (some (+ block-height duration-blocks)),
          administrator: tx-sender,
          active: true
        }
      )
      (ok program-id)
    )
  )
)

(define-public (update-program-status (program-id uint) (active bool))
  (begin
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-authorized ROLE-ADMINISTRATOR) ERR-UNAUTHORIZED)
    (asserts! (program-exists program-id) ERR-NOT-FOUND)
    
    (map-set programs
      { program-id: program-id }
      (merge 
        (unwrap! (map-get? programs { program-id: program-id }) ERR-NOT-FOUND)
        { active: active }
      )
    )
    (ok true)
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - BASELINE AND MEASUREMENTS
;; ============================================================================

(define-public (establish-baseline
  (program-id uint)
  (economic-score uint)
  (social-score uint)
  (access-score uint)
  (total-beneficiaries uint)
)
  (begin
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-authorized ROLE-EVALUATOR) ERR-UNAUTHORIZED)
    (asserts! (program-exists program-id) ERR-NOT-FOUND)
    (asserts! (is-none (map-get? baselines { program-id: program-id })) ERR-ALREADY-EXISTS)
    (asserts! (and (<= economic-score u100) (<= social-score u100) (<= access-score u100)) ERR-INVALID-PARAMS)
    (asserts! (> total-beneficiaries u0) ERR-INVALID-PARAMS)
    
    (map-set baselines
      { program-id: program-id }
      {
        economic-score: economic-score,
        social-score: social-score,
        access-score: access-score,
        total-beneficiaries: total-beneficiaries,
        measurement-date: block-height,
        measured-by: tx-sender
      }
    )
    (ok true)
  )
)

(define-public (record-measurement
  (program-id uint)
  (measurement-type uint)
  (score uint)
  (beneficiaries-count uint)
  (notes (string-ascii 256))
)
  (let ((measurement-id (increment-measurement-id)))
    (begin
      (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
      (asserts! (is-authorized ROLE-EVALUATOR) ERR-UNAUTHORIZED)
      (asserts! (program-exists program-id) ERR-NOT-FOUND)
      (asserts! (<= measurement-type IMPACT-ACCESS) ERR-INVALID-PARAMS)
      (asserts! (<= score u100) ERR-INVALID-PARAMS)
      (asserts! (> beneficiaries-count u0) ERR-INVALID-PARAMS)
      
      (map-set measurements
        { measurement-id: measurement-id }
        {
          program-id: program-id,
          measurement-type: measurement-type,
          score: score,
          beneficiaries-count: beneficiaries-count,
          measurement-date: block-height,
          measured-by: tx-sender,
          notes: notes
        }
      )
      (ok measurement-id)
    )
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - SERVICE ADOPTION TRACKING
;; ============================================================================

(define-public (record-service-adoption
  (program-id uint)
  (service-type uint)
  (service-name (string-ascii 64))
  (adoption-count uint)
  (usage-frequency uint)
  (geographic-area (string-ascii 64))
  (demographic-group (string-ascii 64))
)
  (let ((service-id (increment-service-id)))
    (begin
      (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
      (asserts! (is-authorized ROLE-EVALUATOR) ERR-UNAUTHORIZED)
      (asserts! (program-exists program-id) ERR-NOT-FOUND)
      (asserts! (<= service-type SERVICE-SAVINGS) ERR-INVALID-PARAMS)
      (asserts! (> adoption-count u0) ERR-INVALID-PARAMS)
      
      (map-set services
        { service-id: service-id }
        {
          program-id: program-id,
          service-type: service-type,
          service-name: service-name,
          adoption-count: adoption-count,
          usage-frequency: usage-frequency,
          geographic-area: geographic-area,
          demographic-group: demographic-group,
          recorded-at: block-height
        }
      )
      (ok service-id)
    )
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - BARRIER IDENTIFICATION
;; ============================================================================

(define-public (identify-barrier
  (program-id uint)
  (barrier-type (string-ascii 64))
  (description (string-ascii 256))
  (severity-level uint)
  (affected-population uint)
)
  (let ((barrier-id (increment-barrier-id)))
    (begin
      (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
      (asserts! (is-authorized ROLE-EVALUATOR) ERR-UNAUTHORIZED)
      (asserts! (program-exists program-id) ERR-NOT-FOUND)
      (asserts! (and (>= severity-level u1) (<= severity-level u5)) ERR-INVALID-PARAMS)
      (asserts! (> affected-population u0) ERR-INVALID-PARAMS)
      
      (map-set barriers
        { barrier-id: barrier-id }
        {
          program-id: program-id,
          barrier-type: barrier-type,
          description: description,
          severity-level: severity-level,
          affected-population: affected-population,
          identified-date: block-height,
          solution-proposed: none,
          solution-implemented: false,
          identified-by: tx-sender
        }
      )
      (ok barrier-id)
    )
  )
)

(define-public (propose-solution
  (barrier-id uint)
  (solution (string-ascii 256))
)
  (begin
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-authorized ROLE-EVALUATOR) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? barriers { barrier-id: barrier-id })) ERR-NOT-FOUND)
    
    (map-set barriers
      { barrier-id: barrier-id }
      (merge 
        (unwrap! (map-get? barriers { barrier-id: barrier-id }) ERR-NOT-FOUND)
        { solution-proposed: (some solution) }
      )
    )
    (ok true)
  )
)

(define-public (mark-solution-implemented (barrier-id uint))
  (begin
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-authorized ROLE-ADMINISTRATOR) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? barriers { barrier-id: barrier-id })) ERR-NOT-FOUND)
    
    (map-set barriers
      { barrier-id: barrier-id }
      (merge 
        (unwrap! (map-get? barriers { barrier-id: barrier-id }) ERR-NOT-FOUND)
        { solution-implemented: true }
      )
    )
    (ok true)
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - IMPACT REPORTING
;; ============================================================================

(define-public (generate-impact-report
  (program-id uint)
  (report-period uint)
  (economic-improvement uint)
  (social-improvement uint)
  (access-improvement uint)
  (services-adopted uint)
  (barriers-addressed uint)
  (beneficiaries-reached uint)
)
  (begin
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-authorized ROLE-REPORTER) ERR-UNAUTHORIZED)
    (asserts! (program-exists program-id) ERR-NOT-FOUND)
    (asserts! (> report-period u0) ERR-INVALID-PARAMS)
    
    (map-set impact-reports
      { program-id: program-id, report-period: report-period }
      {
        economic-improvement: economic-improvement,
        social-improvement: social-improvement,
        access-improvement: access-improvement,
        services-adopted: services-adopted,
        barriers-addressed: barriers-addressed,
        beneficiaries-reached: beneficiaries-reached,
        report-date: block-height,
        generated-by: tx-sender
      }
    )
    (ok true)
  )
)

;; ============================================================================
;; READ-ONLY FUNCTIONS
;; ============================================================================

(define-read-only (get-stakeholder (address principal))
  (map-get? stakeholders { address: address })
)

(define-read-only (get-program (program-id uint))
  (map-get? programs { program-id: program-id })
)

(define-read-only (get-baseline (program-id uint))
  (map-get? baselines { program-id: program-id })
)

(define-read-only (get-measurement (measurement-id uint))
  (map-get? measurements { measurement-id: measurement-id })
)

(define-read-only (get-service (service-id uint))
  (map-get? services { service-id: service-id })
)

(define-read-only (get-barrier (barrier-id uint))
  (map-get? barriers { barrier-id: barrier-id })
)

(define-read-only (get-impact-report (program-id uint) (report-period uint))
  (map-get? impact-reports { program-id: program-id, report-period: report-period })
)

(define-read-only (get-program-impact-score (program-id uint))
  (match (map-get? baselines { program-id: program-id })
    some-baseline (ok (calculate-impact-score 
      (get economic-score some-baseline)
      (get social-score some-baseline)
      (get access-score some-baseline)
    ))
    ERR-NOT-FOUND
  )
)

(define-read-only (get-contract-info)
  {
    owner: CONTRACT-OWNER,
    active: (var-get contract-active),
    next-program-id: (var-get next-program-id),
    next-measurement-id: (var-get next-measurement-id),
    next-barrier-id: (var-get next-barrier-id),
    next-service-id: (var-get next-service-id)
  }
)

;; ============================================================================
;; ADMINISTRATIVE FUNCTIONS
;; ============================================================================

(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)

;; Initialize contract owner as administrator
(map-set stakeholders
  { address: CONTRACT-OWNER }
  {
    role: ROLE-ADMINISTRATOR,
    name: "Contract Owner",
    organization: "Financial Inclusion Impact System",
    registered-at: block-height,
    active: true
  }
)
