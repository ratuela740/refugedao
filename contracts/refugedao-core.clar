;; RefugeDAO - Blockchain Refugee Assistance DAO
;; A decentralized platform for verified refugee assistance funding

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-registered (err u103))
(define-constant err-not-verified (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-proposal-not-found (err u107))
(define-constant err-proposal-closed (err u108))
(define-constant err-already-voted (err u109))
(define-constant err-proposal-not-approved (err u110))
(define-constant err-proposal-already-executed (err u111))
(define-constant err-invalid-verification-status (err u112))
(define-constant err-not-verifier (err u113))
(define-constant err-invalid-proposal-id (err u114))
(define-constant err-voting-still-active (err u115))

;; Verification status constants
(define-constant status-unverified u0)
(define-constant status-pending u1)
(define-constant status-verified u2)

;; Governance parameters
(define-constant voting-period u1000) ;; ~7 days in blocks
(define-constant quorum-percentage u30) ;; 30% of tokens must participate
(define-constant approval-threshold u60) ;; 60% approval needed

;; Data Variables
(define-data-var treasury-balance uint u0)
(define-data-var total-governance-tokens uint u0)
(define-data-var proposal-nonce uint u0)
(define-data-var total-refugees uint u0)
(define-data-var total-proposals uint u0)
(define-data-var total-donations uint u0)

;; Data Maps

;; Refugee registry with verification status
(define-map refugees
  principal
  {
    name: (string-ascii 100),
    country-of-origin: (string-ascii 50),
    verification-status: uint,
    registration-block: uint,
    verified-by: (optional principal),
    verification-date: (optional uint),
    total-assistance-received: uint,
    active: bool
  }
)

;; Assistance proposals
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 200),
    description: (string-ascii 500),
    requested-amount: uint,
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    approved: bool,
    total-voters: uint
  }
)

;; Track individual votes on proposals
(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voting-power: uint }
)

;; DAO member governance tokens
(define-map governance-tokens
  principal
  { balance: uint, joined-at: uint }
)

;; Authorized verifiers who can verify refugees
(define-map verifiers
  principal
  { authorized: bool, authorized-at: uint, total-verifications: uint }
)

;; Donation tracking
(define-map donations
  { donor: principal, donation-id: uint }
  { amount: uint, donated-at: uint }
)

(define-map donor-donation-count principal uint)

;; Read-only functions

(define-read-only (get-refugee-info (refugee principal))
  (map-get? refugees refugee)
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-governance-tokens (member principal))
  (default-to { balance: u0, joined-at: u0 }
    (map-get? governance-tokens member))
)

(define-read-only (is-verifier (address principal))
  (match (map-get? verifiers address)
    verifier-info (get authorized verifier-info)
    false
  )
)

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-total-governance-tokens)
  (ok (var-get total-governance-tokens))
)

(define-read-only (get-total-refugees)
  (ok (var-get total-refugees))
)

(define-read-only (get-total-proposals)
  (ok (var-get total-proposals))
)

(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (ok (and
        (>= stacks-block-height (get start-block proposal))
        (<= stacks-block-height (get end-block proposal))
        (not (get executed proposal))
      ))
    (err err-proposal-not-found)
  )
)

(define-read-only (calculate-quorum-requirement)
  (let
    (
      (total-tokens (var-get total-governance-tokens))
      (quorum-required (/ (* total-tokens quorum-percentage) u100))
    )
    (ok quorum-required)
  )
)

(define-read-only (has-proposal-reached-quorum (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (let
        (
          (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
          (quorum-required (unwrap-panic (calculate-quorum-requirement)))
        )
        (ok (>= total-votes quorum-required))
      )
    (err err-proposal-not-found)
  )
)

;; Public functions

;; Initialize contract with owner as first verifier
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set verifiers contract-owner {
      authorized: true,
      authorized-at: stacks-block-height,
      total-verifications: u0
    })
    (map-set governance-tokens contract-owner {
      balance: u10000,
      joined-at: stacks-block-height
    })
    (var-set total-governance-tokens u10000)
    (ok true)
  )
)

;; Register as a refugee
(define-public (register-refugee (name (string-ascii 100)) (country (string-ascii 50)))
  (let
    (
      (refugee tx-sender)
    )
    (asserts! (is-none (map-get? refugees refugee)) err-already-registered)
    (map-set refugees refugee {
      name: name,
      country-of-origin: country,
      verification-status: status-unverified,
      registration-block: stacks-block-height,
      verified-by: none,
      verification-date: none,
      total-assistance-received: u0,
      active: true
    })
    (var-set total-refugees (+ (var-get total-refugees) u1))
    (ok true)
  )
)

;; Update refugee verification status (verifiers only)
(define-public (update-verification-status (refugee principal) (new-status uint))
  (let
    (
      (verifier tx-sender)
      (refugee-info (unwrap! (map-get? refugees refugee) err-not-registered))
    )
    (asserts! (is-verifier verifier) err-not-verifier)
    (asserts! (<= new-status status-verified) err-invalid-verification-status)
    (map-set refugees refugee
      (merge refugee-info {
        verification-status: new-status,
        verified-by: (if (is-eq new-status status-verified) (some verifier) none),
        verification-date: (if (is-eq new-status status-verified) (some stacks-block-height) none)
      })
    )
    ;; Update verifier stats
    (if (is-eq new-status status-verified)
      (match (map-get? verifiers verifier)
        verifier-data
          (map-set verifiers verifier
            (merge verifier-data {
              total-verifications: (+ (get total-verifications verifier-data) u1)
            })
          )
        false
      )
      true
    )
    (ok true)
  )
)

;; Submit assistance proposal (verified refugees only)
(define-public (submit-proposal
    (title (string-ascii 200))
    (description (string-ascii 500))
    (amount uint)
  )
  (let
    (
      (proposer tx-sender)
      (refugee-info (unwrap! (map-get? refugees proposer) err-not-registered))
      (proposal-id (+ (var-get proposal-nonce) u1))
    )
    (asserts! (is-eq (get verification-status refugee-info) status-verified) err-not-verified)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (var-get treasury-balance)) err-insufficient-funds)
    
    (map-set proposals proposal-id {
      proposer: proposer,
      title: title,
      description: description,
      requested-amount: amount,
      start-block: stacks-block-height,
      end-block: (+ stacks-block-height voting-period),
      votes-for: u0,
      votes-against: u0,
      executed: false,
      approved: false,
      total-voters: u0
    })
    
    (var-set proposal-nonce proposal-id)
    (var-set total-proposals (+ (var-get total-proposals) u1))
    (ok proposal-id)
  )
)

;; Vote on a proposal (DAO members with governance tokens)
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (voter tx-sender)
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (voter-tokens (get balance (get-governance-tokens voter)))
      (existing-vote (map-get? proposal-votes { proposal-id: proposal-id, voter: voter }))
    )
    (asserts! (> voter-tokens u0) err-not-authorized)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (unwrap! (is-proposal-active proposal-id) err-proposal-closed) err-proposal-closed)
    
    ;; Record vote
    (map-set proposal-votes
      { proposal-id: proposal-id, voter: voter }
      { vote: vote-for, voting-power: voter-tokens }
    )
    
    ;; Update proposal vote counts
    (map-set proposals proposal-id
      (merge proposal {
        votes-for: (if vote-for (+ (get votes-for proposal) voter-tokens) (get votes-for proposal)),
        votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) voter-tokens)),
        total-voters: (+ (get total-voters proposal) u1)
      })
    )
    
    (ok true)
  )
)

;; Execute approved proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (quorum-required (unwrap-panic (calculate-quorum-requirement)))
      (approval-votes-required (/ (* total-votes approval-threshold) u100))
      (refugee-info (unwrap! (map-get? refugees (get proposer proposal)) err-not-registered))
    )
    (asserts! (not (get executed proposal)) err-proposal-already-executed)
    (asserts! (> stacks-block-height (get end-block proposal)) err-voting-still-active)
    (asserts! (>= total-votes quorum-required) err-proposal-not-approved)
    (asserts! (>= (get votes-for proposal) approval-votes-required) err-proposal-not-approved)
    
    ;; Transfer funds to refugee
    (asserts! (>= (var-get treasury-balance) (get requested-amount proposal)) err-insufficient-funds)
    (var-set treasury-balance (- (var-get treasury-balance) (get requested-amount proposal)))
    
    ;; Update proposal status
    (map-set proposals proposal-id
      (merge proposal {
        executed: true,
        approved: true
      })
    )
    
    ;; Update refugee assistance received
    (map-set refugees (get proposer proposal)
      (merge refugee-info {
        total-assistance-received: (+ (get total-assistance-received refugee-info) (get requested-amount proposal))
      })
    )
    
    (ok true)
  )
)

;; Donate to treasury
(define-public (donate-to-treasury (amount uint))
  (let
    (
      (donor tx-sender)
      (donation-count (default-to u0 (map-get? donor-donation-count donor)))
      (donation-id (+ donation-count u1))
    )
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; In a real implementation, this would use stx-transfer
    ;; For this version, we simulate by increasing treasury
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (var-set total-donations (+ (var-get total-donations) amount))
    
    ;; Record donation
    (map-set donations
      { donor: donor, donation-id: donation-id }
      { amount: amount, donated-at: stacks-block-height }
    )
    (map-set donor-donation-count donor donation-id)
    
    (ok true)
  )
)

;; Add authorized verifier (owner only)
(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set verifiers verifier {
      authorized: true,
      authorized-at: stacks-block-height,
      total-verifications: u0
    })
    (ok true)
  )
)

;; Remove verifier (owner only)
(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? verifiers verifier)
      verifier-data
        (begin
          (map-set verifiers verifier
            (merge verifier-data { authorized: false })
          )
          (ok true)
        )
      err-not-authorized
    )
  )
)

;; Grant governance tokens (owner only)
(define-public (grant-governance-tokens (member principal) (amount uint))
  (let
    (
      (current-balance (get balance (get-governance-tokens member)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set governance-tokens member {
      balance: (+ current-balance amount),
      joined-at: (if (is-eq current-balance u0) stacks-block-height (get joined-at (get-governance-tokens member)))
    })
    (var-set total-governance-tokens (+ (var-get total-governance-tokens) amount))
    (ok true)
  )
)

;; Deactivate refugee account
(define-public (deactivate-refugee (refugee principal))
  (let
    (
      (refugee-info (unwrap! (map-get? refugees refugee) err-not-registered))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender refugee)) err-not-authorized)
    (map-set refugees refugee
      (merge refugee-info { active: false })
    )
    (ok true)
  )
)

;; Emergency withdrawal (owner only, for security purposes)
(define-public (emergency-withdrawal (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (var-get treasury-balance) amount) err-insufficient-funds)
    (var-set treasury-balance (- (var-get treasury-balance) amount))
    (ok true)
  )
)

