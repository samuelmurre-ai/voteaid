;; VoteAid DAO - Blockchain Relief Voting System
;; A decentralized autonomous organization for prioritizing community relief needs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-not-active (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-already-initialized (err u107))
(define-constant err-not-initialized (err u108))
(define-constant err-proposal-already-finalized (err u109))
(define-constant err-voting-period-active (err u110))
(define-constant err-already-disbursed (err u111))
(define-constant err-not-approved (err u112))
(define-constant err-invalid-status (err u113))

;; Proposal status codes
(define-constant status-pending u0)
(define-constant status-active u1)
(define-constant status-approved u2)
(define-constant status-rejected u3)
(define-constant status-completed u4)
(define-constant status-disbursed u5)

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var initialized bool false)
(define-data-var voting-period uint u144) ;; ~1 day in blocks
(define-data-var approval-threshold uint u51) ;; 51% approval required
(define-data-var min-proposal-amount uint u1000000) ;; 1 STX minimum
(define-data-var max-proposal-amount uint u100000000000) ;; 100,000 STX maximum

;; Data Maps
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    amount-requested: uint,
    votes-for: uint,
    votes-against: uint,
    status: uint,
    created-at: uint,
    voting-ends-at: uint,
    category: (string-ascii 50),
    beneficiary: principal,
    disbursed: bool
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  { vote-weight: uint, voted-for: bool, timestamp: uint }
)

(define-map voter-participation
  { voter: principal }
  { total-votes: uint, last-vote-block: uint }
)

(define-map contributors
  { contributor: principal }
  { total-contributed: uint, contribution-count: uint }
)

(define-map proposal-comments
  { proposal-id: uint, commenter: principal, comment-id: uint }
  { comment: (string-utf8 280), timestamp: uint }
)

;; Private Functions
(define-private (calculate-vote-weight (voter principal))
  (let
    (
      (participation (default-to 
        { total-votes: u0, last-vote-block: u0 }
        (map-get? voter-participation { voter: voter })))
    )
    ;; Base weight is 1, bonus for active participation
    (+ u1 (/ (get total-votes participation) u10))
  )
)

(define-private (is-proposal-active (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
      (and
        (is-eq (get status proposal) status-active)
        (<= burn-block-height (get voting-ends-at proposal))
      )
    false
  )
)

(define-private (update-voter-participation (voter principal))
  (let
    (
      (current-data (default-to
        { total-votes: u0, last-vote-block: u0 }
        (map-get? voter-participation { voter: voter })))
    )
    (map-set voter-participation
      { voter: voter }
      {
        total-votes: (+ (get total-votes current-data) u1),
        last-vote-block: burn-block-height
      }
    )
  )
)

(define-private (calculate-approval-percentage (votes-for uint) (votes-against uint))
  (if (is-eq (+ votes-for votes-against) u0)
    u0
    (/ (* votes-for u100) (+ votes-for votes-against))
  )
)

;; Read-Only Functions
(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals { proposal-id: proposal-id }))
)

(define-read-only (get-vote-record (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (get-proposal-votes (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (ok { votes-for: (get votes-for proposal), votes-against: (get votes-against proposal) })
    err-not-found
  )
)

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-proposal-count)
  (ok (var-get proposal-counter))
)

(define-read-only (get-voting-power (voter principal))
  (ok (calculate-vote-weight voter))
)

(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (ok (get status proposal))
    err-not-found
  )
)

(define-read-only (is-initialized)
  (ok (var-get initialized))
)

(define-read-only (get-voter-stats (voter principal))
  (ok (map-get? voter-participation { voter: voter }))
)

(define-read-only (get-contributor-stats (contributor principal))
  (ok (map-get? contributors { contributor: contributor }))
)

(define-read-only (get-voting-parameters)
  (ok {
    voting-period: (var-get voting-period),
    approval-threshold: (var-get approval-threshold),
    min-proposal-amount: (var-get min-proposal-amount),
    max-proposal-amount: (var-get max-proposal-amount)
  })
)

;; Public Functions
(define-public (initialize (initial-voting-period uint) (initial-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get initialized)) err-already-initialized)
    (asserts! (and (> initial-threshold u0) (<= initial-threshold u100)) err-invalid-amount)
    (var-set voting-period initial-voting-period)
    (var-set approval-threshold initial-threshold)
    (var-set initialized true)
    (ok true)
  )
)

(define-public (submit-proposal 
  (title (string-ascii 100))
  (description (string-utf8 500))
  (amount-requested uint)
  (category (string-ascii 50))
  (beneficiary principal))
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
    )
    (asserts! (var-get initialized) err-not-initialized)
    (asserts! (>= amount-requested (var-get min-proposal-amount)) err-invalid-amount)
    (asserts! (<= amount-requested (var-get max-proposal-amount)) err-invalid-amount)
    
    (map-set proposals
      { proposal-id: proposal-id }
      {
        proposer: tx-sender,
        title: title,
        description: description,
        amount-requested: amount-requested,
        votes-for: u0,
        votes-against: u0,
        status: status-pending,
        created-at: burn-block-height,
        voting-ends-at: u0,
        category: category,
        beneficiary: beneficiary,
        disbursed: false
      }
    )
    
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

(define-public (activate-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status proposal) status-pending) err-invalid-status)
    
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        status: status-active,
        voting-ends-at: (+ burn-block-height (var-get voting-period))
      })
    )
    (ok true)
  )
)

(define-public (cast-vote (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (vote-weight (calculate-vote-weight tx-sender))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (is-proposal-active proposal-id) err-proposal-not-active)
    
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote-weight: vote-weight, voted-for: vote-for, timestamp: burn-block-height }
    )
    
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        votes-for: (if vote-for (+ (get votes-for proposal) vote-weight) (get votes-for proposal)),
        votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) vote-weight))
      })
    )
    
    (update-voter-participation tx-sender)
    (ok true)
  )
)

(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (votes-for (get votes-for proposal))
      (votes-against (get votes-against proposal))
      (approval-pct (calculate-approval-percentage votes-for votes-against))
    )
    (asserts! (is-eq (get status proposal) status-active) err-invalid-status)
    (asserts! (> burn-block-height (get voting-ends-at proposal)) err-voting-period-active)
    
    (let
      (
        (new-status (if (>= approval-pct (var-get approval-threshold)) status-approved status-rejected))
      )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { status: new-status })
      )
      (ok new-status)
    )
  )
)

(define-public (disburse-funds (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (amount (get amount-requested proposal))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status proposal) status-approved) err-not-approved)
    (asserts! (not (get disbursed proposal)) err-already-disbursed)
    (asserts! (>= (var-get treasury-balance) amount) err-insufficient-funds)
    
    (var-set treasury-balance (- (var-get treasury-balance) amount))
    
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { 
        disbursed: true,
        status: status-disbursed 
      })
    )
    
    (ok true)
  )
)

(define-public (contribute-to-treasury (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    
    (let
      (
        (contributor-data (default-to
          { total-contributed: u0, contribution-count: u0 }
          (map-get? contributors { contributor: tx-sender })))
      )
      (map-set contributors
        { contributor: tx-sender }
        {
          total-contributed: (+ (get total-contributed contributor-data) amount),
          contribution-count: (+ (get contribution-count contributor-data) u1)
        }
      )
    )
    
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

(define-public (mark-proposal-completed (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get proposer proposal)) err-unauthorized)
    (asserts! (is-eq (get status proposal) status-disbursed) err-invalid-status)
    
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { status: status-completed })
    )
    (ok true)
  )
)

(define-public (update-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-period u0) err-invalid-amount)
    (var-set voting-period new-period)
    (ok true)
  )
)

(define-public (update-approval-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (> new-threshold u0) (<= new-threshold u100)) err-invalid-amount)
    (var-set approval-threshold new-threshold)
    (ok true)
  )
)

(define-public (update-proposal-limits (min-amount uint) (max-amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (< min-amount max-amount) err-invalid-amount)
    (var-set min-proposal-amount min-amount)
    (var-set max-proposal-amount max-amount)
    (ok true)
  )
)

(define-public (emergency-withdraw (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount (var-get treasury-balance)) err-insufficient-funds)
    (var-set treasury-balance (- (var-get treasury-balance) amount))
    (ok true)
  )
)

;; title: voteaid-dao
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

