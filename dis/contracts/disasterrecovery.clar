;; disaster-recovery-support.clar - Secure disaster recovery fund management system
;; Enhanced with emergency response, rapid disbursement, and damage assessment

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_STATE (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_INVALID_INPUT (err u104))
(define-constant ERR_DUPLICATE_ENTRY (err u105))
(define-constant ERR_AMOUNT_EXCEEDS_LIMIT (err u106))
(define-constant ERR_EMERGENCY_NOT_VERIFIED (err u107))

;; Constants
(define-constant RESPONDER_TYPES {emergency-agency: u1, relief-coordinator: u2, assessor: u3})
(define-constant EMERGENCY_STATUS {declared: u1, active: u2, recovery: u3, closed: u4})
(define-constant CLAIM_STATUS {pending: u1, verified: u2, approved: u3, rejected: u4})
(define-constant MAX_EMERGENCY_FUND u2000000000) ;; 2 billion STX max per emergency
(define-constant ZERO_ADDRESS 'SP000000000000000000002Q6VF78)

;; Data variables
(define-data-var recovery-director principal tx-sender)
(define-data-var emergency-counter uint u0)
(define-data-var total-claims-processed uint u0)
(define-data-var total-recovery-funds-distributed uint u0)

;; Data maps
(define-map emergency-responders principal {
  responder-type: uint,
  verified: bool,
  name: (string-utf8 50),
  authorized: bool,
  created-at: uint
})

(define-map disaster-emergencies uint {
  name: (string-utf8 50),
  coordinator: principal,
  emergency-budget: uint,
  allocated-budget: uint,
  distributed-amount: uint,
  status: uint,
  disaster-type: (string-utf8 50),
  affected-region: (string-utf8 50),
  created-at: uint,
  updated-at: uint
})

(define-map recovery-claims {emergency-id: uint, claim-id: (string-utf8 30)} {
  claimant: principal,
  damage-description: (string-utf8 50),
  claimed-amount: uint,
  approved-amount: uint,
  status: uint,
  verified-by: principal,
  created-at: uint
})

(define-map claim-disbursements {emergency-id: uint, disbursement-id: uint} {
  claim-id: (string-utf8 30),
  amount: uint,
  timestamp: uint
})

(define-data-var disbursement-counter uint u0)

;; Read-only functions
(define-read-only (get-responder (responder principal))
  (map-get? emergency-responders responder))

(define-read-only (get-emergency (emergency-id uint))
  (map-get? disaster-emergencies emergency-id))

(define-read-only (get-recovery-claim (emergency-id uint) (claim-id (string-utf8 30)))
  (map-get? recovery-claims {emergency-id: emergency-id, claim-id: claim-id}))

(define-read-only (get-total-claims-processed)
  (var-get total-claims-processed))

(define-read-only (get-total-recovery-funds-distributed)
  (var-get total-recovery-funds-distributed))

;; Helper functions
(define-private (is-director)
  (is-eq tx-sender (var-get recovery-director)))

(define-private (is-verified-responder)
  (match (get-responder tx-sender)
    responder (and (get verified responder) (get authorized responder))
    false))

(define-private (validate-string-50 (input (string-utf8 50)))
  (and (> (len input) u0) (<= (len input) u50)))

(define-private (validate-string-30 (input (string-utf8 30)))
  (and (> (len input) u0) (<= (len input) u30)))

(define-private (validate-principal-address (input principal))
  (not (is-eq input ZERO_ADDRESS)))

(define-private (validate-amount (amount uint))
  (and (> amount u0) (<= amount MAX_EMERGENCY_FUND)))

;; Public functions
(define-public (register-emergency-responder (responder-type uint) (name (string-utf8 50)))
  (begin
    (asserts! (and (>= responder-type (get emergency-agency RESPONDER_TYPES))
                   (<= responder-type (get assessor RESPONDER_TYPES)))
              ERR_UNAUTHORIZED)
    (asserts! (validate-string-50 name) ERR_INVALID_INPUT)
    (asserts! (is-none (get-responder tx-sender)) ERR_DUPLICATE_ENTRY)
    (map-set emergency-responders tx-sender {
      responder-type: responder-type,
      verified: false,
      name: name,
      authorized: false,
      created-at: stacks-block-height
    })
    (ok true)))

(define-public (declare-disaster-emergency (name (string-utf8 50)) (budget uint) (disaster-type (string-utf8 50)) (region (string-utf8 50)))
  (begin
    (asserts! (is-verified-responder) ERR_UNAUTHORIZED)
    (asserts! (validate-string-50 name) ERR_INVALID_INPUT)
    (asserts! (validate-amount budget) ERR_INVALID_INPUT)
    (asserts! (validate-string-50 disaster-type) ERR_INVALID_INPUT)
    (asserts! (validate-string-50 region) ERR_INVALID_INPUT)
    (let ((emergency-id (+ (var-get emergency-counter) u1)))
      (var-set emergency-counter emergency-id)
      (map-set disaster-emergencies emergency-id {
        name: name,
        coordinator: tx-sender,
        emergency-budget: budget,
        allocated-budget: u0,
        distributed-amount: u0,
        status: (get declared EMERGENCY_STATUS),
        disaster-type: disaster-type,
        affected-region: region,
        created-at: stacks-block-height,
        updated-at: stacks-block-height
      })
      (ok emergency-id))))

(define-public (allocate-emergency-funds (emergency-id uint) (amount uint))
  (let ((emergency (unwrap! (get-emergency emergency-id) ERR_NOT_FOUND)))
    (asserts! (is-eq (get status emergency) (get declared EMERGENCY_STATUS)) ERR_INVALID_STATE)
    (asserts! (validate-amount amount) ERR_INVALID_INPUT)
    (asserts! (<= (+ (get allocated-budget emergency) amount) (get emergency-budget emergency)) ERR_AMOUNT_EXCEEDS_LIMIT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set disaster-emergencies emergency-id (merge emergency {
      allocated-budget: (+ (get allocated-budget emergency) amount),
      status: (get active EMERGENCY_STATUS),
      updated-at: stacks-block-height
    }))
    (ok true)))

(define-public (file-recovery-claim 
                (emergency-id uint)
                (claim-id (string-utf8 30))
                (damage-description (string-utf8 50))
                (claimed-amount uint))
  (let ((emergency (unwrap! (get-emergency emergency-id) ERR_NOT_FOUND)))
    (asserts! (is-eq (get status emergency) (get active EMERGENCY_STATUS)) ERR_INVALID_STATE)
    (asserts! (validate-string-30 claim-id) ERR_INVALID_INPUT)
    (asserts! (validate-string-50 damage-description) ERR_INVALID_INPUT)
    (asserts! (validate-amount claimed-amount) ERR_INVALID_INPUT)
    (asserts! (<= (+ (get distributed-amount emergency) claimed-amount) (get allocated-budget emergency)) ERR_INSUFFICIENT_FUNDS)
    (asserts! (is-none (get-recovery-claim emergency-id claim-id)) ERR_DUPLICATE_ENTRY)
    (map-set recovery-claims {emergency-id: emergency-id, claim-id: claim-id} {
      claimant: tx-sender,
      damage-description: damage-description,
      claimed-amount: claimed-amount,
      approved-amount: u0,
      status: (get pending CLAIM_STATUS),
      verified-by: ZERO_ADDRESS,
      created-at: stacks-block-height
    })
    (ok true)))

(define-public (verify-recovery-claim (emergency-id uint) (claim-id (string-utf8 30)) (approved-amount uint))
  (let ((emergency (unwrap! (get-emergency emergency-id) ERR_NOT_FOUND))
        (claim (unwrap! (get-recovery-claim emergency-id claim-id) ERR_NOT_FOUND)))
    (asserts! (is-director) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status claim) (get pending CLAIM_STATUS)) ERR_INVALID_STATE)
    (asserts! (validate-amount approved-amount) ERR_INVALID_INPUT)
    (asserts! (<= approved-amount (get claimed-amount claim)) ERR_AMOUNT_EXCEEDS_LIMIT)
    (map-set recovery-claims {emergency-id: emergency-id, claim-id: claim-id}
      (merge claim {
        approved-amount: approved-amount,
        status: (get verified CLAIM_STATUS),
        verified-by: tx-sender
      }))
    (ok true)))

(define-public (approve-recovery-claim (emergency-id uint) (claim-id (string-utf8 30)))
  (let ((claim (unwrap! (get-recovery-claim emergency-id claim-id) ERR_NOT_FOUND)))
    (asserts! (is-director) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status claim) (get verified CLAIM_STATUS)) ERR_INVALID_STATE)
    (map-set recovery-claims {emergency-id: emergency-id, claim-id: claim-id}
      (merge claim {status: (get approved CLAIM_STATUS)}))
    (ok true)))

(define-public (disburse-recovery-funds (emergency-id uint) (claim-id (string-utf8 30)))
  (let ((emergency (unwrap! (get-emergency emergency-id) ERR_NOT_FOUND))
        (claim (unwrap! (get-recovery-claim emergency-id claim-id) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get coordinator emergency)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status claim) (get approved CLAIM_STATUS)) ERR_INVALID_STATE)
    (asserts! (is-eq (get status emergency) (get active EMERGENCY_STATUS)) ERR_INVALID_STATE)
    
    ;; Update claim record
    (map-set recovery-claims {emergency-id: emergency-id, claim-id: claim-id}
      (merge claim {status: (get rejected CLAIM_STATUS)}))
    
    ;; Update emergency record
    (map-set disaster-emergencies emergency-id
      (merge emergency {
        distributed-amount: (+ (get distributed-amount emergency) (get approved-amount claim)),
        updated-at: stacks-block-height
      }))
    
    ;; Log disbursement
    (let ((disbursement-id (+ (var-get disbursement-counter) u1)))
      (var-set disbursement-counter disbursement-id)
      (map-set claim-disbursements {emergency-id: emergency-id, disbursement-id: disbursement-id} {
        claim-id: claim-id,
        amount: (get approved-amount claim),
        timestamp: stacks-block-height
      })
      (var-set total-recovery-funds-distributed (+ (var-get total-recovery-funds-distributed) (get approved-amount claim)))
      (var-set total-claims-processed (+ (var-get total-claims-processed) u1))
      (ok true))))

(define-public (transition-to-recovery (emergency-id uint))
  (let ((emergency (unwrap! (get-emergency emergency-id) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get coordinator emergency)) ERR_UNAUTHORIZED)
    (map-set disaster-emergencies emergency-id
      (merge emergency {
        status: (get recovery EMERGENCY_STATUS),
        updated-at: stacks-block-height
      }))
    (ok true)))

(define-public (close-emergency (emergency-id uint))
  (let ((emergency (unwrap! (get-emergency emergency-id) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get coordinator emergency)) ERR_UNAUTHORIZED)
    (map-set disaster-emergencies emergency-id
      (merge emergency {
        status: (get closed EMERGENCY_STATUS),
        updated-at: stacks-block-height
      }))
    (ok true)))

;; Admin functions
(define-public (verify-emergency-responder (responder principal))
  (begin
    (asserts! (is-director) ERR_UNAUTHORIZED)
    (asserts! (validate-principal-address responder) ERR_INVALID_INPUT)
    (let ((responder-data (unwrap! (get-responder responder) ERR_NOT_FOUND)))
      (map-set emergency-responders responder (merge responder-data {verified: true}))
      (ok true))))

(define-public (authorize-emergency-responder (responder principal))
  (begin
    (asserts! (is-director) ERR_UNAUTHORIZED)
    (asserts! (validate-principal-address responder) ERR_INVALID_INPUT)
    (let ((responder-data (unwrap! (get-responder responder) ERR_NOT_FOUND)))
      (asserts! (get verified responder-data) ERR_INVALID_STATE)
      (map-set emergency-responders responder (merge responder-data {authorized: true}))
      (ok true))))

(define-public (transfer-recovery-director (new-director principal))
  (begin
    (asserts! (is-director) ERR_UNAUTHORIZED)
    (asserts! (validate-principal-address new-director) ERR_INVALID_INPUT)
    (var-set recovery-director new-director)
    (ok true)))
