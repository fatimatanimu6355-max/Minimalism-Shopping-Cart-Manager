;; declutter-to-purchase-transpiler
;; Converts 'get rid of stuff' into 'buy matching bins'

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-budget-exceeded (err u105))

;; Data Variables
(define-data-var next-item-id uint u1)
(define-data-var next-purchase-id uint u1)

;; Data Maps
;; User profiles with decluttering stats
(define-map user-profiles
  principal
  {
    total-items-decluttered: uint,
    total-purchases: uint,
    total-spent: uint,
    budget-limit: uint,
    member-since: uint
  }
)

;; Individual declutter items
(define-map declutter-items
  uint
  {
    owner: principal,
    item-name: (string-ascii 100),
    category: (string-ascii 50),
    quantity: uint,
    declutter-date: uint,
    status: (string-ascii 20)
  }
)

;; User's declutter item list
(define-map user-items
  { user: principal, item-id: uint }
  bool
)

;; Purchase records
(define-map purchases
  uint
  {
    buyer: principal,
    product-name: (string-ascii 100),
    product-type: (string-ascii 50),
    price: uint,
    related-item-id: uint,
    purchase-date: uint
  }
)

;; Product recommendations by category
(define-map category-recommendations
  (string-ascii 50)
  (string-ascii 200)
)

;; Read-Only Functions

(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles user))
)

(define-read-only (get-declutter-item (item-id uint))
  (ok (map-get? declutter-items item-id))
)

(define-read-only (get-purchase (purchase-id uint))
  (ok (map-get? purchases purchase-id))
)

(define-read-only (get-item-recommendations (category (string-ascii 50)))
  (ok (map-get? category-recommendations category))
)

(define-read-only (get-spending-summary (user principal))
  (let
    (
      (profile (unwrap! (map-get? user-profiles user) (err err-not-found)))
    )
    (ok {
      total-spent: (get total-spent profile),
      budget-limit: (get budget-limit profile),
      remaining-budget: (- (get budget-limit profile) (get total-spent profile))
    })
  )
)

(define-read-only (check-user-item-exists (user principal) (item-id uint))
  (ok (default-to false (map-get? user-items { user: user, item-id: item-id })))
)

(define-read-only (get-next-item-id)
  (ok (var-get next-item-id))
)

(define-read-only (get-next-purchase-id)
  (ok (var-get next-purchase-id))
)

;; Public Functions

(define-public (initialize-user-profile (budget uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? user-profiles caller)) err-already-exists)
    (asserts! (> budget u0) err-invalid-amount)
    (ok (map-set user-profiles caller {
      total-items-decluttered: u0,
      total-purchases: u0,
      total-spent: u0,
      budget-limit: budget,
      member-since: stacks-block-height
    }))
  )
)

(define-public (register-declutter-item 
  (item-name (string-ascii 100))
  (category (string-ascii 50))
  (quantity uint)
)
  (let
    (
      (caller tx-sender)
      (item-id (var-get next-item-id))
      (profile (unwrap! (map-get? user-profiles caller) err-not-found))
    )
    (asserts! (> quantity u0) err-invalid-amount)
    
    ;; Create declutter item
    (map-set declutter-items item-id {
      owner: caller,
      item-name: item-name,
      category: category,
      quantity: quantity,
      declutter-date: stacks-block-height,
      status: "pending"
    })
    
    ;; Link item to user
    (map-set user-items { user: caller, item-id: item-id } true)
    
    ;; Update user profile
    (map-set user-profiles caller (merge profile {
      total-items-decluttered: (+ (get total-items-decluttered profile) u1)
    }))
    
    ;; Increment item ID
    (var-set next-item-id (+ item-id u1))
    
    (ok item-id)
  )
)

(define-public (record-purchase
  (product-name (string-ascii 100))
  (product-type (string-ascii 50))
  (price uint)
  (related-item-id uint)
)
  (let
    (
      (caller tx-sender)
      (purchase-id (var-get next-purchase-id))
      (profile (unwrap! (map-get? user-profiles caller) err-not-found))
      (new-total (+ (get total-spent profile) price))
    )
    (asserts! (> price u0) err-invalid-amount)
    (asserts! (<= new-total (get budget-limit profile)) err-budget-exceeded)
    
    ;; Create purchase record
    (map-set purchases purchase-id {
      buyer: caller,
      product-name: product-name,
      product-type: product-type,
      price: price,
      related-item-id: related-item-id,
      purchase-date: stacks-block-height
    })
    
    ;; Update user profile
    (map-set user-profiles caller (merge profile {
      total-purchases: (+ (get total-purchases profile) u1),
      total-spent: new-total
    }))
    
    ;; Increment purchase ID
    (var-set next-purchase-id (+ purchase-id u1))
    
    (ok purchase-id)
  )
)

(define-public (update-budget (new-budget uint))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? user-profiles caller) err-not-found))
    )
    (asserts! (> new-budget u0) err-invalid-amount)
    (asserts! (>= new-budget (get total-spent profile)) err-invalid-amount)
    
    (ok (map-set user-profiles caller (merge profile {
      budget-limit: new-budget
    })))
  )
)

(define-public (remove-declutter-item (item-id uint))
  (let
    (
      (caller tx-sender)
      (item (unwrap! (map-get? declutter-items item-id) err-not-found))
    )
    (asserts! (is-eq caller (get owner item)) err-unauthorized)
    
    (map-set declutter-items item-id (merge item {
      status: "removed"
    }))
    
    (ok true)
  )
)

(define-public (add-category-recommendation
  (category (string-ascii 50))
  (recommendation (string-ascii 200))
)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set category-recommendations category recommendation))
  )
)

;; Initialize default recommendations
(map-set category-recommendations "clothing" "Storage bins, hanging organizers, vacuum bags")
(map-set category-recommendations "books" "Bookshelves, storage boxes, kindle device")
(map-set category-recommendations "kitchen" "Drawer organizers, spice racks, container sets")
(map-set category-recommendations "toys" "Toy bins, shelf organizers, label makers")
(map-set category-recommendations "electronics" "Cable organizers, device stands, storage cases")

;; title: declutter-to-purchase-transpiler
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

