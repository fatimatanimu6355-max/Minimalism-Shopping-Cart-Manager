;; aspirational-aesthetic-profiler
;; Maps Pinterest boards to monthly credit card confessions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-month (err u205))

;; Data Variables
(define-data-var next-inspiration-id uint u1)
(define-data-var next-confession-id uint u1)
(define-data-var total-profiles uint u0)

;; Data Maps
;; Aesthetic profiles for users
(define-map aesthetic-profiles
  principal
  {
    profile-name: (string-ascii 100),
    aesthetic-style: (string-ascii 50),
    target-monthly-budget: uint,
    actual-monthly-spending: uint,
    total-inspirations: uint,
    total-purchases: uint,
    created-at: uint,
    last-updated: uint
  }
)

;; Inspiration sources (Pinterest, Instagram, etc.)
(define-map inspiration-sources
  uint
  {
    owner: principal,
    source-name: (string-ascii 100),
    source-type: (string-ascii 50),
    aesthetic-tags: (string-ascii 200),
    estimated-cost: uint,
    date-added: uint,
    status: (string-ascii 20)
  }
)

;; Monthly purchase records
(define-map monthly-purchases
  { user: principal, month: uint, year: uint }
  {
    total-spent: uint,
    purchase-count: uint,
    budget-target: uint,
    overspend-amount: uint,
    confession-status: (string-ascii 20)
  }
)

;; Financial confessions
(define-map confessions
  uint
  {
    author: principal,
    month: uint,
    year: uint,
    confession-text: (string-ascii 500),
    amount-spent: uint,
    guilt-level: uint,
    confession-date: uint
  }
)

;; Purchase entries
(define-map purchase-entries
  { user: principal, entry-id: uint }
  {
    item-name: (string-ascii 100),
    amount: uint,
    category: (string-ascii 50),
    inspiration-source-id: uint,
    purchase-date: uint,
    justified: bool
  }
)

;; Aesthetic trend tracking
(define-map aesthetic-trends
  (string-ascii 50)
  {
    total-followers: uint,
    average-spending: uint,
    trend-score: uint
  }
)

;; Read-Only Functions

(define-read-only (get-aesthetic-profile (user principal))
  (ok (map-get? aesthetic-profiles user))
)

(define-read-only (get-inspiration-source (source-id uint))
  (ok (map-get? inspiration-sources source-id))
)

(define-read-only (get-monthly-spending (user principal) (month uint) (year uint))
  (ok (map-get? monthly-purchases { user: user, month: month, year: year }))
)

(define-read-only (get-confession (confession-id uint))
  (ok (map-get? confessions confession-id))
)

(define-read-only (get-aspiration-gap (user principal) (month uint) (year uint))
  (let
    (
      (monthly-data (unwrap! (map-get? monthly-purchases { user: user, month: month, year: year }) (err err-not-found)))
    )
    (ok {
      budget-target: (get budget-target monthly-data),
      actual-spent: (get total-spent monthly-data),
      gap: (if (> (get total-spent monthly-data) (get budget-target monthly-data))
             (- (get total-spent monthly-data) (get budget-target monthly-data))
             u0),
      within-budget: (<= (get total-spent monthly-data) (get budget-target monthly-data))
    })
  )
)

(define-read-only (get-aesthetic-trend (style (string-ascii 50)))
  (ok (map-get? aesthetic-trends style))
)

(define-read-only (get-total-profiles)
  (ok (var-get total-profiles))
)

(define-read-only (get-purchase-entry (user principal) (entry-id uint))
  (ok (map-get? purchase-entries { user: user, entry-id: entry-id }))
)

;; Public Functions

(define-public (create-aesthetic-profile
  (profile-name (string-ascii 100))
  (aesthetic-style (string-ascii 50))
  (target-budget uint)
)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? aesthetic-profiles caller)) err-already-exists)
    (asserts! (> target-budget u0) err-invalid-input)
    
    (map-set aesthetic-profiles caller {
      profile-name: profile-name,
      aesthetic-style: aesthetic-style,
      target-monthly-budget: target-budget,
      actual-monthly-spending: u0,
      total-inspirations: u0,
      total-purchases: u0,
      created-at: stacks-block-height,
      last-updated: stacks-block-height
    })
    
    (var-set total-profiles (+ (var-get total-profiles) u1))
    
    (ok true)
  )
)

(define-public (log-inspiration-source
  (source-name (string-ascii 100))
  (source-type (string-ascii 50))
  (aesthetic-tags (string-ascii 200))
  (estimated-cost uint)
)
  (let
    (
      (caller tx-sender)
      (source-id (var-get next-inspiration-id))
      (profile (unwrap! (map-get? aesthetic-profiles caller) err-not-found))
    )
    (map-set inspiration-sources source-id {
      owner: caller,
      source-name: source-name,
      source-type: source-type,
      aesthetic-tags: aesthetic-tags,
      estimated-cost: estimated-cost,
      date-added: stacks-block-height,
      status: "active"
    })
    
    (map-set aesthetic-profiles caller (merge profile {
      total-inspirations: (+ (get total-inspirations profile) u1),
      last-updated: stacks-block-height
    }))
    
    (var-set next-inspiration-id (+ source-id u1))
    
    (ok source-id)
  )
)

(define-public (record-monthly-purchase
  (item-name (string-ascii 100))
  (amount uint)
  (category (string-ascii 50))
  (inspiration-source-id uint)
  (month uint)
  (year uint)
  (justified bool)
)
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? aesthetic-profiles caller) err-not-found))
      (monthly-key { user: caller, month: month, year: year })
      (existing-monthly (default-to 
        { total-spent: u0, purchase-count: u0, budget-target: (get target-monthly-budget profile), overspend-amount: u0, confession-status: "pending" }
        (map-get? monthly-purchases monthly-key)
      ))
      (new-total (+ (get total-spent existing-monthly) amount))
      (new-count (+ (get purchase-count existing-monthly) u1))
      (entry-id (get total-purchases profile))
    )
    (asserts! (> amount u0) err-invalid-input)
    (asserts! (and (>= month u1) (<= month u12)) err-invalid-month)
    (asserts! (> year u2020) err-invalid-input)
    
    ;; Record individual purchase
    (map-set purchase-entries { user: caller, entry-id: entry-id } {
      item-name: item-name,
      amount: amount,
      category: category,
      inspiration-source-id: inspiration-source-id,
      purchase-date: stacks-block-height,
      justified: justified
    })
    
    ;; Update monthly totals
    (map-set monthly-purchases monthly-key {
      total-spent: new-total,
      purchase-count: new-count,
      budget-target: (get target-monthly-budget profile),
      overspend-amount: (if (> new-total (get target-monthly-budget profile))
                          (- new-total (get target-monthly-budget profile))
                          u0),
      confession-status: (if (> new-total (get target-monthly-budget profile)) "required" "optional")
    })
    
    ;; Update profile
    (map-set aesthetic-profiles caller (merge profile {
      total-purchases: (+ (get total-purchases profile) u1),
      actual-monthly-spending: new-total,
      last-updated: stacks-block-height
    }))
    
    (ok entry-id)
  )
)

(define-public (generate-confession
  (month uint)
  (year uint)
  (confession-text (string-ascii 500))
  (guilt-level uint)
)
  (let
    (
      (caller tx-sender)
      (confession-id (var-get next-confession-id))
      (monthly-data (unwrap! (map-get? monthly-purchases { user: caller, month: month, year: year }) err-not-found))
    )
    (asserts! (and (>= month u1) (<= month u12)) err-invalid-month)
    (asserts! (<= guilt-level u10) err-invalid-input)
    
    (map-set confessions confession-id {
      author: caller,
      month: month,
      year: year,
      confession-text: confession-text,
      amount-spent: (get total-spent monthly-data),
      guilt-level: guilt-level,
      confession-date: stacks-block-height
    })
    
    (map-set monthly-purchases { user: caller, month: month, year: year } (merge monthly-data {
      confession-status: "completed"
    }))
    
    (var-set next-confession-id (+ confession-id u1))
    
    (ok confession-id)
  )
)

(define-public (update-aesthetic-style (new-style (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? aesthetic-profiles caller) err-not-found))
    )
    (ok (map-set aesthetic-profiles caller (merge profile {
      aesthetic-style: new-style,
      last-updated: stacks-block-height
    })))
  )
)

(define-public (update-monthly-budget (new-budget uint))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? aesthetic-profiles caller) err-not-found))
    )
    (asserts! (> new-budget u0) err-invalid-input)
    
    (ok (map-set aesthetic-profiles caller (merge profile {
      target-monthly-budget: new-budget,
      last-updated: stacks-block-height
    })))
  )
)

(define-public (track-aesthetic-trend
  (style (string-ascii 50))
  (followers uint)
  (avg-spending uint)
  (score uint)
)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set aesthetic-trends style {
      total-followers: followers,
      average-spending: avg-spending,
      trend-score: score
    }))
  )
)

;; Initialize default aesthetic trends
(map-set aesthetic-trends "minimalist" { total-followers: u0, average-spending: u50000, trend-score: u85 })
(map-set aesthetic-trends "maximalist" { total-followers: u0, average-spending: u150000, trend-score: u72 })
(map-set aesthetic-trends "scandinavian" { total-followers: u0, average-spending: u75000, trend-score: u90 })
(map-set aesthetic-trends "bohemian" { total-followers: u0, average-spending: u60000, trend-score: u78 })
(map-set aesthetic-trends "industrial" { total-followers: u0, average-spending: u100000, trend-score: u68 })

;; title: aspirational-aesthetic-profiler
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

