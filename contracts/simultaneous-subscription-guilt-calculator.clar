;; Simultaneous Subscription Guilt Calculator Contract
;; Quantifies paying for multiple streaming platforms and tracks utilization
;; Helps users understand their subscription efficiency and costs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-cost (err u201))
(define-constant err-subscription-not-found (err u202))
(define-constant err-subscription-exists (err u203))
(define-constant err-invalid-name (err u204))
(define-constant err-max-subscriptions (err u205))
(define-constant err-calculation-error (err u206))

(define-constant max-subscriptions-per-user u50)
(define-constant guilt-threshold u5000) ;; 50% utilization threshold in basis points

;; Data Variables
(define-data-var total-subscriptions uint u0)
(define-data-var total-monthly-cost uint u0)

;; Data Maps

;; User subscription registry
(define-map user-subscriptions
  { user: principal, subscription-id: uint }
  {
    service-name: (string-ascii 50),
    monthly-cost: uint,
    registration-time: uint,
    usage-count: uint,
    last-used: uint,
    is-active: bool
  }
)

;; User subscription counter
(define-map user-subscription-count
  principal
  uint
)

;; User total costs
(define-map user-total-costs
  principal
  {
    monthly-total: uint,
    active-subscriptions: uint
  }
)

;; Usage tracking per subscription
(define-map subscription-usage-log
  { user: principal, subscription-id: uint, usage-id: uint }
  {
    timestamp: uint,
    duration-minutes: uint,
    usage-type: (string-ascii 30)
  }
)

;; Usage counter per subscription
(define-map subscription-usage-counter
  { user: principal, subscription-id: uint }
  uint
)

;; Guilt score cache
(define-map user-guilt-scores
  principal
  {
    score: uint,
    last-calculated: uint,
    wasted-amount: uint
  }
)

;; Private Functions

;; Get subscription count for user
(define-private (get-user-sub-count (user principal))
  (default-to u0 (map-get? user-subscription-count user))
)

;; Get usage count for subscription
(define-private (get-usage-count (user principal) (subscription-id uint))
  (default-to u0 (map-get? subscription-usage-counter { user: user, subscription-id: subscription-id }))
)

;; Calculate guilt score based on cost and usage
(define-private (calculate-guilt (monthly-cost uint) (usage-count uint) (months-active uint))
  (let
    (
      (expected-usage (* months-active u4)) ;; Expect 4 uses per month minimum
      (usage-ratio (if (> expected-usage u0)
                     (/ (* usage-count u10000) expected-usage)
                     u0))
      (guilt-multiplier (if (< usage-ratio guilt-threshold)
                          (- u10000 usage-ratio)
                          u0))
    )
    (/ (* monthly-cost guilt-multiplier) u10000)
  )
)

;; Public Functions

;; Register a new subscription
(define-public (register-subscription (service-name (string-ascii 50)) (monthly-cost uint))
  (let
    (
      (user tx-sender)
      (current-count (get-user-sub-count user))
      (subscription-id current-count)
      (user-costs (default-to { monthly-total: u0, active-subscriptions: u0 }
                    (map-get? user-total-costs user)))
    )
    ;; Validations
    (asserts! (< current-count max-subscriptions-per-user) err-max-subscriptions)
    (asserts! (> monthly-cost u0) err-invalid-cost)
    (asserts! (> (len service-name) u0) err-invalid-name)
    
    ;; Create subscription record
    (map-set user-subscriptions { user: user, subscription-id: subscription-id }
      {
        service-name: service-name,
        monthly-cost: monthly-cost,
        registration-time: stacks-block-height,
        usage-count: u0,
        last-used: u0,
        is-active: true
      }
    )
    
    ;; Update counters
    (map-set user-subscription-count user (+ current-count u1))
    
    ;; Update user costs
    (map-set user-total-costs user
      {
        monthly-total: (+ (get monthly-total user-costs) monthly-cost),
        active-subscriptions: (+ (get active-subscriptions user-costs) u1)
      }
    )
    
    ;; Update global stats
    (var-set total-subscriptions (+ (var-get total-subscriptions) u1))
    (var-set total-monthly-cost (+ (var-get total-monthly-cost) monthly-cost))
    
    (ok subscription-id)
  )
)

;; Record subscription usage
(define-public (record-usage (subscription-id uint) (duration-minutes uint) (usage-type (string-ascii 30)))
  (let
    (
      (user tx-sender)
      (subscription (map-get? user-subscriptions { user: user, subscription-id: subscription-id }))
      (usage-count (get-usage-count user subscription-id))
    )
    (asserts! (is-some subscription) err-subscription-not-found)
    
    (let
      (
        (sub-data (unwrap-panic subscription))
      )
      (asserts! (get is-active sub-data) err-subscription-not-found)
      
      ;; Update subscription with usage
      (map-set user-subscriptions { user: user, subscription-id: subscription-id }
        (merge sub-data {
          usage-count: (+ (get usage-count sub-data) u1),
          last-used: stacks-block-height
        })
      )
      
      ;; Log usage details
      (map-set subscription-usage-log 
        { user: user, subscription-id: subscription-id, usage-id: usage-count }
        {
          timestamp: stacks-block-height,
          duration-minutes: duration-minutes,
          usage-type: usage-type
        }
      )
      
      ;; Update usage counter
      (map-set subscription-usage-counter 
        { user: user, subscription-id: subscription-id }
        (+ usage-count u1)
      )
      
      (ok usage-count)
    )
  )
)

;; Cancel/deactivate a subscription
(define-public (remove-subscription (subscription-id uint))
  (let
    (
      (user tx-sender)
      (subscription (map-get? user-subscriptions { user: user, subscription-id: subscription-id }))
    )
    (asserts! (is-some subscription) err-subscription-not-found)
    
    (let
      (
        (sub-data (unwrap-panic subscription))
        (user-costs (default-to { monthly-total: u0, active-subscriptions: u0 }
                      (map-get? user-total-costs user)))
      )
      (asserts! (get is-active sub-data) err-subscription-not-found)
      
      ;; Deactivate subscription
      (map-set user-subscriptions { user: user, subscription-id: subscription-id }
        (merge sub-data { is-active: false })
      )
      
      ;; Update user costs
      (map-set user-total-costs user
        {
          monthly-total: (- (get monthly-total user-costs) (get monthly-cost sub-data)),
          active-subscriptions: (- (get active-subscriptions user-costs) u1)
        }
      )
      
      ;; Update global stats
      (var-set total-monthly-cost (- (var-get total-monthly-cost) (get monthly-cost sub-data)))
      
      (ok true)
    )
  )
)

;; Calculate and cache guilt score for user
(define-public (calculate-user-guilt-score)
  (let
    (
      (user tx-sender)
      (subscription-count (get-user-sub-count user))
      (user-costs (default-to { monthly-total: u0, active-subscriptions: u0 }
                    (map-get? user-total-costs user)))
    )
    (let
      (
        (total-guilt (fold calculate-subscription-guilt 
                           (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9)
                           { user: user, total: u0, count: subscription-count }))
      )
      ;; Cache the guilt score
      (map-set user-guilt-scores user
        {
          score: (get total total-guilt),
          last-calculated: stacks-block-height,
          wasted-amount: (get total total-guilt)
        }
      )
      
      (ok (get total total-guilt))
    )
  )
)

;; Helper for fold operation in guilt calculation
(define-private (calculate-subscription-guilt 
                  (idx uint) 
                  (accumulator { user: principal, total: uint, count: uint }))
  (if (< idx (get count accumulator))
    (let
      (
        (user (get user accumulator))
        (subscription (map-get? user-subscriptions { user: user, subscription-id: idx }))
      )
      (match subscription
        sub-data
          (if (get is-active sub-data)
            (let
              (
                (months-active (/ (- stacks-block-height (get registration-time sub-data)) u144)) ;; ~144 blocks per day
                (adjusted-months (if (> months-active u0) months-active u1))
                (guilt (calculate-guilt 
                         (get monthly-cost sub-data)
                         (get usage-count sub-data)
                         adjusted-months))
              )
              { 
                user: user,
                total: (+ (get total accumulator) guilt),
                count: (get count accumulator)
              }
            )
            accumulator
          )
        accumulator
      )
    )
    accumulator
  )
)

;; Read-only Functions

;; Get subscription details
(define-read-only (get-subscription-details (user principal) (subscription-id uint))
  (ok (map-get? user-subscriptions { user: user, subscription-id: subscription-id }))
)

;; Get user's total monthly cost
(define-read-only (get-user-monthly-cost (user principal))
  (ok (map-get? user-total-costs user))
)

;; Get user's cached guilt score
(define-read-only (get-cached-guilt-score (user principal))
  (ok (map-get? user-guilt-scores user))
)

;; Get specific usage log entry
(define-read-only (get-usage-log (user principal) (subscription-id uint) (usage-id uint))
  (ok (map-get? subscription-usage-log { user: user, subscription-id: subscription-id, usage-id: usage-id }))
)

;; Get subscription usage count
(define-read-only (get-subscription-usage-count (user principal) (subscription-id uint))
  (ok (get-usage-count user subscription-id))
)

;; Get user subscription count
(define-read-only (get-user-subscription-count (user principal))
  (ok (get-user-sub-count user))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-subscriptions: (var-get total-subscriptions),
    total-monthly-cost: (var-get total-monthly-cost)
  })
)

;; Check if user should feel guilty (guilt score above threshold)
(define-read-only (should-feel-guilty (user principal))
  (let
    (
      (guilt-data (map-get? user-guilt-scores user))
    )
    (match guilt-data
      data
        (ok (> (get score data) u0))
      (ok false)
    )
  )
)

;; Calculate potential savings by removing unused subscriptions
(define-read-only (get-potential-savings (user principal))
  (let
    (
      (guilt-data (map-get? user-guilt-scores user))
    )
    (match guilt-data
      data
        (ok (get wasted-amount data))
      (ok u0)
    )
  )
)

;; title: simultaneous-subscription-guilt-calculator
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

