;; Tokenized Clean Cooking Energy Initiative
;; Rewards households for adopting clean energy cooking technologies

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-params (err u104))
(define-constant err-paused (err u105))
(define-constant err-not-verified (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-claim-too-soon (err u108))
(define-constant err-inactive-household (err u109))

;; Technology type constants
(define-constant tech-electric u1)
(define-constant tech-biogas u2)
(define-constant tech-solar u3)
(define-constant tech-improved-biomass u4)
(define-constant tech-lpg u5)

;; Reward calculation constants
(define-constant base-reward-rate u100)
(define-constant verification-bonus u50)
(define-constant long-term-bonus-threshold u180) ;; days
(define-constant long-term-bonus-multiplier u150) ;; 1.5x
(define-constant min-claim-interval u30) ;; days in blocks (approx 4320 blocks)

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var total-households uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var total-emission-reductions uint u0)
(define-data-var reward-pool uint u0)
(define-data-var base-emission-factor uint u1000) ;; kg CO2 per year traditional cooking

;; Data Maps
(define-map households
  { household-id: uint }
  {
    owner: principal,
    location: (string-ascii 100),
    technology-type: uint,
    installation-date: uint,
    last-verification-date: uint,
    last-claim-date: uint,
    total-rewards-earned: uint,
    verification-count: uint,
    household-size: uint,
    active: bool,
    reputation-score: uint
  }
)

(define-map household-by-principal
  { owner: principal }
  { household-id: uint }
)

(define-map technology-specs
  { tech-type: uint }
  {
    name: (string-ascii 50),
    emission-reduction-rate: uint, ;; percentage (0-100)
    approved: bool,
    reward-multiplier: uint ;; base 100
  }
)

(define-map assessors
  { assessor: principal }
  { authorized: bool, verification-count: uint }
)

(define-map verification-records
  { household-id: uint, verification-id: uint }
  {
    assessor: principal,
    verification-date: uint,
    compliance-status: bool,
    usage-days: uint,
    notes: (string-ascii 200)
  }
)

(define-map household-verification-count
  { household-id: uint }
  { count: uint }
)

;; Private Functions
(define-private (calculate-emission-reduction (household-id uint) (days uint))
  (let
    (
      (household (unwrap! (map-get? households { household-id: household-id }) u0))
      (tech-type (get technology-type household))
      (tech-spec (unwrap! (map-get? technology-specs { tech-type: tech-type }) u0))
      (household-size (get household-size household))
      (reduction-rate (get emission-reduction-rate tech-spec))
      (daily-emission-baseline (/ (* (var-get base-emission-factor) household-size) u365))
    )
    (/ (* (* daily-emission-baseline days) reduction-rate) u100)
  )
)

(define-private (calculate-reward-amount (household-id uint) (days uint))
  (let
    (
      (household (unwrap! (map-get? households { household-id: household-id }) u0))
      (tech-type (get technology-type household))
      (tech-spec (unwrap! (map-get? technology-specs { tech-type: tech-type }) u0))
      (base-reward (* days base-reward-rate))
      (tech-multiplier (get reward-multiplier tech-spec))
      (multiplied-reward (/ (* base-reward tech-multiplier) u100))
      (verification-count (get verification-count household))
      (bonus-amount (if (>= verification-count u5) verification-bonus u0))
      (long-term-bonus (if (>= days long-term-bonus-threshold)
                           (/ (* multiplied-reward long-term-bonus-multiplier) u100)
                           u0))
    )
    (+ multiplied-reward bonus-amount long-term-bonus)
  )
)

(define-private (is-assessor (caller principal))
  (match (map-get? assessors { assessor: caller })
    assessor-data (get authorized assessor-data)
    false
  )
)

(define-private (get-verification-count (household-id uint))
  (default-to u0
    (get count (map-get? household-verification-count { household-id: household-id }))
  )
)

;; Public Functions - Administrative
(define-public (initialize-technologies)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set technology-specs
      { tech-type: tech-electric }
      { name: "Electric Induction", emission-reduction-rate: u95, approved: true, reward-multiplier: u120 }
    )
    
    (map-set technology-specs
      { tech-type: tech-biogas }
      { name: "Biogas System", emission-reduction-rate: u90, approved: true, reward-multiplier: u110 }
    )
    
    (map-set technology-specs
      { tech-type: tech-solar }
      { name: "Solar Cooker", emission-reduction-rate: u100, approved: true, reward-multiplier: u130 }
    )
    
    (map-set technology-specs
      { tech-type: tech-improved-biomass }
      { name: "Improved Biomass Stove", emission-reduction-rate: u60, approved: true, reward-multiplier: u80 }
    )
    
    (map-set technology-specs
      { tech-type: tech-lpg }
      { name: "LPG Efficient System", emission-reduction-rate: u85, approved: true, reward-multiplier: u100 }
    )
    
    (ok true)
  )
)

(define-public (add-assessor (assessor principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set assessors
      { assessor: assessor }
      { authorized: true, verification-count: u0 }
    )
    (ok true)
  )
)

(define-public (remove-assessor (assessor principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set assessors
      { assessor: assessor }
      { authorized: false, verification-count: u0 }
    )
    (ok true)
  )
)

(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

(define-public (fund-reward-pool (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set reward-pool (+ (var-get reward-pool) amount))
    (ok true)
  )
)

(define-public (update-base-emission-factor (new-factor uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-factor u0) err-invalid-params)
    (var-set base-emission-factor new-factor)
    (ok true)
  )
)

;; Public Functions - Household Management
(define-public (register-household
    (owner principal)
    (location (string-ascii 100))
    (technology-type uint)
    (household-size uint)
  )
  (let
    (
      (household-id (+ (var-get total-households) u1))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-assessor tx-sender)) err-unauthorized)
    (asserts! (is-none (map-get? household-by-principal { owner: owner })) err-already-exists)
    (asserts! (> household-size u0) err-invalid-params)
    (asserts! (and (>= technology-type u1) (<= technology-type u5)) err-invalid-params)
    
    (map-set households
      { household-id: household-id }
      {
        owner: owner,
        location: location,
        technology-type: technology-type,
        installation-date: stacks-block-height,
        last-verification-date: u0,
        last-claim-date: u0,
        total-rewards-earned: u0,
        verification-count: u0,
        household-size: household-size,
        active: true,
        reputation-score: u100
      }
    )
    
    (map-set household-by-principal
      { owner: owner }
      { household-id: household-id }
    )
    
    (map-set household-verification-count
      { household-id: household-id }
      { count: u0 }
    )
    
    (var-set total-households household-id)
    (ok household-id)
  )
)

(define-public (submit-verification
    (household-id uint)
    (compliance-status bool)
    (usage-days uint)
    (notes (string-ascii 200))
  )
  (let
    (
      (household (unwrap! (map-get? households { household-id: household-id }) err-not-found))
      (verification-id (+ (get-verification-count household-id) u1))
      (assessor-data (unwrap! (map-get? assessors { assessor: tx-sender }) err-unauthorized))
    )
    (asserts! (get authorized assessor-data) err-unauthorized)
    (asserts! (get active household) err-inactive-household)
    (asserts! (not (var-get contract-paused)) err-paused)
    
    (map-set verification-records
      { household-id: household-id, verification-id: verification-id }
      {
        assessor: tx-sender,
        verification-date: stacks-block-height,
        compliance-status: compliance-status,
        usage-days: usage-days,
        notes: notes
      }
    )
    
    (map-set household-verification-count
      { household-id: household-id }
      { count: verification-id }
    )
    
    (map-set households
      { household-id: household-id }
      (merge household
        {
          last-verification-date: stacks-block-height,
          verification-count: (+ (get verification-count household) u1),
          reputation-score: (if compliance-status
                               (if (> (+ (get reputation-score household) u10) u200)
                                   u200
                                   (+ (get reputation-score household) u10))
                               (if (< (get reputation-score household) u20)
                                   u0
                                   (- (get reputation-score household) u20)))
        }
      )
    )
    
    (map-set assessors
      { assessor: tx-sender }
      (merge assessor-data { verification-count: (+ (get verification-count assessor-data) u1) })
    )
    
    (if compliance-status
      (let
        (
          (emission-reduction (calculate-emission-reduction household-id usage-days))
        )
        (var-set total-emission-reductions (+ (var-get total-emission-reductions) emission-reduction))
        (ok verification-id)
      )
      (ok verification-id)
    )
  )
)

(define-public (claim-rewards (household-id uint) (usage-days uint))
  (let
    (
      (household (unwrap! (map-get? households { household-id: household-id }) err-not-found))
      (caller-household-id (get household-id (unwrap! (map-get? household-by-principal { owner: tx-sender }) err-unauthorized)))
      (reward-amount (calculate-reward-amount household-id usage-days))
      (blocks-since-last-claim (- stacks-block-height (get last-claim-date household)))
    )
    (asserts! (is-eq household-id caller-household-id) err-unauthorized)
    (asserts! (get active household) err-inactive-household)
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (> (get verification-count household) u0) err-not-verified)
    (asserts! (or (is-eq (get last-claim-date household) u0)
                  (>= blocks-since-last-claim (* min-claim-interval u144))) err-claim-too-soon)
    (asserts! (>= (var-get reward-pool) reward-amount) err-insufficient-balance)
    
    (var-set reward-pool (- (var-get reward-pool) reward-amount))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward-amount))
    
    (map-set households
      { household-id: household-id }
      (merge household
        {
          last-claim-date: stacks-block-height,
          total-rewards-earned: (+ (get total-rewards-earned household) reward-amount)
        }
      )
    )
    
    (ok reward-amount)
  )
)

(define-public (deactivate-household (household-id uint))
  (let
    (
      (household (unwrap! (map-get? households { household-id: household-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-assessor tx-sender)) err-unauthorized)
    
    (map-set households
      { household-id: household-id }
      (merge household { active: false })
    )
    (ok true)
  )
)

(define-public (reactivate-household (household-id uint))
  (let
    (
      (household (unwrap! (map-get? households { household-id: household-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-assessor tx-sender)) err-unauthorized)
    
    (map-set households
      { household-id: household-id }
      (merge household { active: true })
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-household-info (household-id uint))
  (ok (unwrap! (map-get? households { household-id: household-id }) err-not-found))
)

(define-read-only (get-household-by-owner (owner principal))
  (match (map-get? household-by-principal { owner: owner })
    household-ref (ok (unwrap! (map-get? households { household-id: (get household-id household-ref) }) err-not-found))
    err-not-found
  )
)

(define-read-only (get-technology-info (tech-type uint))
  (ok (unwrap! (map-get? technology-specs { tech-type: tech-type }) err-not-found))
)

(define-read-only (get-verification-record (household-id uint) (verification-id uint))
  (ok (unwrap! (map-get? verification-records { household-id: household-id, verification-id: verification-id }) err-not-found))
)

(define-read-only (is-authorized-assessor (assessor principal))
  (ok (is-assessor assessor))
)

(define-read-only (get-contract-stats)
  (ok {
    total-households: (var-get total-households),
    total-rewards-distributed: (var-get total-rewards-distributed),
    total-emission-reductions: (var-get total-emission-reductions),
    reward-pool: (var-get reward-pool),
    contract-paused: (var-get contract-paused)
  })
)

(define-read-only (get-assessor-info (assessor principal))
  (ok (unwrap! (map-get? assessors { assessor: assessor }) err-not-found))
)

(define-read-only (calculate-potential-reward (household-id uint) (days uint))
  (ok (calculate-reward-amount household-id days))
)

(define-read-only (calculate-potential-emission-reduction (household-id uint) (days uint))
  (ok (calculate-emission-reduction household-id days))
)

(define-read-only (get-household-verification-count-info (household-id uint))
  (ok (get-verification-count household-id))
)

(define-read-only (is-contract-owner (caller principal))
  (ok (is-eq caller contract-owner))
)

;; title: clean-cooking-rewards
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

