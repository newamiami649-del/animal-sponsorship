;; Animal Adoption Sponsorship Platform
;; A transparent blockchain-based system for sponsoring shelter animals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-invalid-category (err u107))
(define-constant err-animal-inactive (err u108))

;; Data Variables
(define-data-var animal-id-nonce uint u0)
(define-data-var donation-id-nonce uint u0)
(define-data-var expense-id-nonce uint u0)
(define-data-var shelter-id-nonce uint u0)

;; Data Maps

;; Animal profiles with detailed information
(define-map animals
  { animal-id: uint }
  {
    name: (string-ascii 50),
    species: (string-ascii 30),
    age: uint,
    description: (string-ascii 500),
    medical-needs: (string-ascii 200),
    shelter-id: uint,
    funding-goal: uint,
    total-received: uint,
    total-spent: uint,
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint
  }
)

;; Individual donation records
(define-map donations
  { donation-id: uint }
  {
    animal-id: uint,
    donor: principal,
    amount: uint,
    message: (string-ascii 200),
    timestamp: uint
  }
)

;; Expense tracking for transparency
(define-map expenses
  { expense-id: uint }
  {
    animal-id: uint,
    shelter-id: uint,
    amount: uint,
    category: (string-ascii 30),
    description: (string-ascii 300),
    timestamp: uint,
    authorized-by: principal
  }
)

;; Registered shelter organizations
(define-map shelters
  { shelter-id: uint }
  {
    name: (string-ascii 100),
    principal: principal,
    location: (string-ascii 100),
    active: bool,
    registered-at: uint
  }
)

;; Donor contribution tracking
(define-map donor-stats
  { donor: principal, animal-id: uint }
  {
    total-donated: uint,
    donation-count: uint,
    first-donation: uint,
    last-donation: uint
  }
)

;; Animal donation counters
(define-map animal-donation-count
  { animal-id: uint }
  { count: uint }
)

;; Animal expense counters
(define-map animal-expense-count
  { animal-id: uint }
  { count: uint }
)

;; Shelter principal mapping
(define-map shelter-principals
  { principal: principal }
  { shelter-id: uint }
)

;; Public Functions

;; Register a new shelter organization
(define-public (register-shelter (name (string-ascii 100)) (location (string-ascii 100)))
  (let
    (
      (new-shelter-id (+ (var-get shelter-id-nonce) u1))
      (caller tx-sender)
    )
    (asserts! (is-eq caller contract-owner) err-owner-only)
    (asserts! (is-none (map-get? shelter-principals { principal: caller })) err-already-exists)
    
    (map-set shelters
      { shelter-id: new-shelter-id }
      {
        name: name,
        principal: caller,
        location: location,
        active: true,
        registered-at: stacks-block-height
      }
    )
    
    (map-set shelter-principals
      { principal: caller }
      { shelter-id: new-shelter-id }
    )
    
    (var-set shelter-id-nonce new-shelter-id)
    (ok new-shelter-id)
  )
)

;; Create a new animal profile for sponsorship
(define-public (create-animal-profile 
    (name (string-ascii 50))
    (species (string-ascii 30))
    (age uint)
    (description (string-ascii 500))
    (medical-needs (string-ascii 200))
    (funding-goal uint)
  )
  (let
    (
      (caller tx-sender)
      (shelter-data (map-get? shelter-principals { principal: caller }))
      (new-animal-id (+ (var-get animal-id-nonce) u1))
    )
    (asserts! (is-some shelter-data) err-unauthorized)
    (asserts! (> funding-goal u0) err-invalid-amount)
    
    (let
      (
        (shelter-id (get shelter-id (unwrap-panic shelter-data)))
      )
      (map-set animals
        { animal-id: new-animal-id }
        {
          name: name,
          species: species,
          age: age,
          description: description,
          medical-needs: medical-needs,
          shelter-id: shelter-id,
          funding-goal: funding-goal,
          total-received: u0,
          total-spent: u0,
          status: "active",
          created-at: stacks-block-height,
          updated-at: stacks-block-height
        }
      )
      
      (map-set animal-donation-count
        { animal-id: new-animal-id }
        { count: u0 }
      )
      
      (map-set animal-expense-count
        { animal-id: new-animal-id }
        { count: u0 }
      )
      
      (var-set animal-id-nonce new-animal-id)
      (ok new-animal-id)
    )
  )
)

;; Sponsor an animal with a donation
(define-public (sponsor-animal (animal-id uint) (amount uint) (message (string-ascii 200)))
  (let
    (
      (caller tx-sender)
      (animal-data (map-get? animals { animal-id: animal-id }))
      (new-donation-id (+ (var-get donation-id-nonce) u1))
    )
    (asserts! (is-some animal-data) err-not-found)
    (asserts! (> amount u0) err-invalid-amount)
    
    (let
      (
        (animal (unwrap-panic animal-data))
        (current-status (get status animal))
      )
      (asserts! (is-eq current-status "active") err-animal-inactive)
      
      ;; Transfer STX to contract
      (try! (stx-transfer? amount caller (as-contract tx-sender)))
      
      ;; Record donation
      (map-set donations
        { donation-id: new-donation-id }
        {
          animal-id: animal-id,
          donor: caller,
          amount: amount,
          message: message,
          timestamp: stacks-block-height
        }
      )
      
      ;; Update animal total received
      (map-set animals
        { animal-id: animal-id }
        (merge animal { 
          total-received: (+ (get total-received animal) amount),
          updated-at: stacks-block-height
        })
      )
      
      ;; Update donation count
      (let
        (
          (donation-count-data (default-to { count: u0 } (map-get? animal-donation-count { animal-id: animal-id })))
        )
        (map-set animal-donation-count
          { animal-id: animal-id }
          { count: (+ (get count donation-count-data) u1) }
        )
      )
      
      ;; Update donor stats
      (let
        (
          (donor-data (map-get? donor-stats { donor: caller, animal-id: animal-id }))
        )
        (match donor-data
          existing-stats
            (map-set donor-stats
              { donor: caller, animal-id: animal-id }
              {
                total-donated: (+ (get total-donated existing-stats) amount),
                donation-count: (+ (get donation-count existing-stats) u1),
                first-donation: (get first-donation existing-stats),
                last-donation: stacks-block-height
              }
            )
          (map-set donor-stats
            { donor: caller, animal-id: animal-id }
            {
              total-donated: amount,
              donation-count: u1,
              first-donation: stacks-block-height,
              last-donation: stacks-block-height
            }
          )
        )
      )
      
      (var-set donation-id-nonce new-donation-id)
      (ok new-donation-id)
    )
  )
)

;; Record an expense for an animal
(define-public (record-expense
    (animal-id uint)
    (amount uint)
    (category (string-ascii 30))
    (description (string-ascii 300))
  )
  (let
    (
      (caller tx-sender)
      (shelter-data (map-get? shelter-principals { principal: caller }))
      (animal-data (map-get? animals { animal-id: animal-id }))
      (new-expense-id (+ (var-get expense-id-nonce) u1))
    )
    (asserts! (is-some shelter-data) err-unauthorized)
    (asserts! (is-some animal-data) err-not-found)
    (asserts! (> amount u0) err-invalid-amount)
    
    (let
      (
        (shelter-id (get shelter-id (unwrap-panic shelter-data)))
        (animal (unwrap-panic animal-data))
        (available-funds (- (get total-received animal) (get total-spent animal)))
      )
      (asserts! (is-eq shelter-id (get shelter-id animal)) err-unauthorized)
      (asserts! (>= available-funds amount) err-insufficient-funds)
      
      ;; Validate category
      (asserts! (or 
        (is-eq category "medical")
        (or (is-eq category "food")
        (or (is-eq category "supplies")
        (is-eq category "shelter"))))
        err-invalid-category
      )
      
      ;; Record expense
      (map-set expenses
        { expense-id: new-expense-id }
        {
          animal-id: animal-id,
          shelter-id: shelter-id,
          amount: amount,
          category: category,
          description: description,
          timestamp: stacks-block-height,
          authorized-by: caller
        }
      )
      
      ;; Update animal total spent
      (map-set animals
        { animal-id: animal-id }
        (merge animal {
          total-spent: (+ (get total-spent animal) amount),
          updated-at: stacks-block-height
        })
      )
      
      ;; Update expense count
      (let
        (
          (expense-count-data (default-to { count: u0 } (map-get? animal-expense-count { animal-id: animal-id })))
        )
        (map-set animal-expense-count
          { animal-id: animal-id }
          { count: (+ (get count expense-count-data) u1) }
        )
      )
      
      (var-set expense-id-nonce new-expense-id)
      (ok new-expense-id)
    )
  )
)

;; Update animal status
(define-public (update-animal-status (animal-id uint) (new-status (string-ascii 20)))
  (let
    (
      (caller tx-sender)
      (shelter-data (map-get? shelter-principals { principal: caller }))
      (animal-data (map-get? animals { animal-id: animal-id }))
    )
    (asserts! (is-some shelter-data) err-unauthorized)
    (asserts! (is-some animal-data) err-not-found)
    
    (let
      (
        (shelter-id (get shelter-id (unwrap-panic shelter-data)))
        (animal (unwrap-panic animal-data))
      )
      (asserts! (is-eq shelter-id (get shelter-id animal)) err-unauthorized)
      
      ;; Validate status
      (asserts! (or
        (is-eq new-status "active")
        (or (is-eq new-status "paused")
        (or (is-eq new-status "adopted")
        (is-eq new-status "completed"))))
        err-invalid-status
      )
      
      (map-set animals
        { animal-id: animal-id }
        (merge animal {
          status: new-status,
          updated-at: stacks-block-height
        })
      )
      
      (ok true)
    )
  )
)

;; Update animal information
(define-public (update-animal-info
    (animal-id uint)
    (description (string-ascii 500))
    (medical-needs (string-ascii 200))
  )
  (let
    (
      (caller tx-sender)
      (shelter-data (map-get? shelter-principals { principal: caller }))
      (animal-data (map-get? animals { animal-id: animal-id }))
    )
    (asserts! (is-some shelter-data) err-unauthorized)
    (asserts! (is-some animal-data) err-not-found)
    
    (let
      (
        (shelter-id (get shelter-id (unwrap-panic shelter-data)))
        (animal (unwrap-panic animal-data))
      )
      (asserts! (is-eq shelter-id (get shelter-id animal)) err-unauthorized)
      
      (map-set animals
        { animal-id: animal-id }
        (merge animal {
          description: description,
          medical-needs: medical-needs,
          updated-at: stacks-block-height
        })
      )
      
      (ok true)
    )
  )
)

;; Read-only Functions

;; Get animal details
(define-read-only (get-animal-details (animal-id uint))
  (map-get? animals { animal-id: animal-id })
)

;; Get donation details
(define-read-only (get-donation-details (donation-id uint))
  (map-get? donations { donation-id: donation-id })
)

;; Get expense details
(define-read-only (get-expense-details (expense-id uint))
  (map-get? expenses { expense-id: expense-id })
)

;; Get shelter details
(define-read-only (get-shelter-details (shelter-id uint))
  (map-get? shelters { shelter-id: shelter-id })
)

;; Get shelter by principal
(define-read-only (get-shelter-by-principal (principal-address principal))
  (map-get? shelter-principals { principal: principal-address })
)

;; Get donor stats for specific animal
(define-read-only (get-donor-stats (donor principal) (animal-id uint))
  (map-get? donor-stats { donor: donor, animal-id: animal-id })
)

;; Get remaining funds for an animal
(define-read-only (get-remaining-funds (animal-id uint))
  (match (map-get? animals { animal-id: animal-id })
    animal
      (ok (- (get total-received animal) (get total-spent animal)))
    err-not-found
  )
)

;; Get funding progress percentage
(define-read-only (get-funding-progress (animal-id uint))
  (match (map-get? animals { animal-id: animal-id })
    animal
      (let
        (
          (goal (get funding-goal animal))
          (received (get total-received animal))
        )
        (if (> goal u0)
          (ok (/ (* received u100) goal))
          (ok u0)
        )
      )
    err-not-found
  )
)

;; Get animal donation count
(define-read-only (get-animal-donation-count (animal-id uint))
  (default-to { count: u0 } (map-get? animal-donation-count { animal-id: animal-id }))
)

;; Get animal expense count
(define-read-only (get-animal-expense-count (animal-id uint))
  (default-to { count: u0 } (map-get? animal-expense-count { animal-id: animal-id }))
)

;; Get current nonces
(define-read-only (get-animal-nonce)
  (ok (var-get animal-id-nonce))
)

(define-read-only (get-donation-nonce)
  (ok (var-get donation-id-nonce))
)

(define-read-only (get-expense-nonce)
  (ok (var-get expense-id-nonce))
)

(define-read-only (get-shelter-nonce)
  (ok (var-get shelter-id-nonce))
)

;; Check if animal has reached funding goal
(define-read-only (is-funding-goal-met (animal-id uint))
  (match (map-get? animals { animal-id: animal-id })
    animal
      (ok (>= (get total-received animal) (get funding-goal animal)))
    err-not-found
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: animal-sponsorship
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

