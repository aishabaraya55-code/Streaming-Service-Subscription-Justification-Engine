;; Content Browsing to Watching Ratio Contract
;; Tracks the ratio between time spent browsing content vs actually watching
;; Helps users understand their streaming efficiency

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-duration (err u101))
(define-constant err-invalid-user (err u102))
(define-constant err-no-data (err u103))
(define-constant err-overflow (err u104))
(define-constant err-division-by-zero (err u105))

;; Data Variables
(define-data-var total-browsing-time uint u0)
(define-data-var total-watching-time uint u0)
(define-data-var total-sessions uint u0)

;; Data Maps
;; User browsing statistics
(define-map user-browsing-stats
  principal
  {
    total-browsing-minutes: uint,
    browsing-sessions: uint,
    last-browsing-time: uint,
    first-browsing-time: uint
  }
)

;; User viewing statistics
(define-map user-viewing-stats
  principal
  {
    total-viewing-minutes: uint,
    viewing-sessions: uint,
    last-viewing-time: uint,
    first-viewing-time: uint
  }
)

;; Individual browsing session records
(define-map browsing-sessions
  { user: principal, session-id: uint }
  {
    duration-minutes: uint,
    timestamp: uint,
    session-type: (string-ascii 20)
  }
)

;; Individual viewing session records
(define-map viewing-sessions
  { user: principal, session-id: uint }
  {
    duration-minutes: uint,
    timestamp: uint,
    content-type: (string-ascii 30)
  }
)

;; User session counters
(define-map user-session-counter
  principal
  { browsing-count: uint, viewing-count: uint }
)

;; Private Functions

;; Calculate ratio with precision (returns basis points - 10000 = 100%)
(define-private (calculate-ratio (numerator uint) (denominator uint))
  (if (is-eq denominator u0)
    (ok u0)
    (ok (/ (* numerator u10000) denominator))
  )
)

;; Get or initialize session counter
(define-private (get-session-counter (user principal))
  (default-to { browsing-count: u0, viewing-count: u0 }
    (map-get? user-session-counter user))
)

;; Public Functions

;; Record a browsing session
(define-public (record-browsing-session (duration-minutes uint) (session-type (string-ascii 20)))
  (let
    (
      (user tx-sender)
      (current-stats (default-to 
        { total-browsing-minutes: u0, browsing-sessions: u0, last-browsing-time: u0, first-browsing-time: stacks-block-height }
        (map-get? user-browsing-stats user)))
      (counter (get-session-counter user))
      (session-id (get browsing-count counter))
    )
    (asserts! (> duration-minutes u0) err-invalid-duration)
    
    ;; Update browsing statistics
    (map-set user-browsing-stats user
      {
        total-browsing-minutes: (+ (get total-browsing-minutes current-stats) duration-minutes),
        browsing-sessions: (+ (get browsing-sessions current-stats) u1),
        last-browsing-time: stacks-block-height,
        first-browsing-time: (get first-browsing-time current-stats)
      }
    )
    
    ;; Store session details
    (map-set browsing-sessions { user: user, session-id: session-id }
      {
        duration-minutes: duration-minutes,
        timestamp: stacks-block-height,
        session-type: session-type
      }
    )
    
    ;; Update counter
    (map-set user-session-counter user
      {
        browsing-count: (+ session-id u1),
        viewing-count: (get viewing-count counter)
      }
    )
    
    ;; Update global stats
    (var-set total-browsing-time (+ (var-get total-browsing-time) duration-minutes))
    (var-set total-sessions (+ (var-get total-sessions) u1))
    
    (ok session-id)
  )
)

;; Record a viewing session
(define-public (record-viewing-session (duration-minutes uint) (content-type (string-ascii 30)))
  (let
    (
      (user tx-sender)
      (current-stats (default-to 
        { total-viewing-minutes: u0, viewing-sessions: u0, last-viewing-time: u0, first-viewing-time: stacks-block-height }
        (map-get? user-viewing-stats user)))
      (counter (get-session-counter user))
      (session-id (get viewing-count counter))
    )
    (asserts! (> duration-minutes u0) err-invalid-duration)
    
    ;; Update viewing statistics
    (map-set user-viewing-stats user
      {
        total-viewing-minutes: (+ (get total-viewing-minutes current-stats) duration-minutes),
        viewing-sessions: (+ (get viewing-sessions current-stats) u1),
        last-viewing-time: stacks-block-height,
        first-viewing-time: (get first-viewing-time current-stats)
      }
    )
    
    ;; Store session details
    (map-set viewing-sessions { user: user, session-id: session-id }
      {
        duration-minutes: duration-minutes,
        timestamp: stacks-block-height,
        content-type: content-type
      }
    )
    
    ;; Update counter
    (map-set user-session-counter user
      {
        browsing-count: (get browsing-count counter),
        viewing-count: (+ session-id u1)
      }
    )
    
    ;; Update global stats
    (var-set total-watching-time (+ (var-get total-watching-time) duration-minutes))
    (var-set total-sessions (+ (var-get total-sessions) u1))
    
    (ok session-id)
  )
)

;; Read-only Functions

;; Get user's efficiency ratio (viewing time / total time) in basis points
(define-read-only (get-user-efficiency-ratio (user principal))
  (let
    (
      (browsing-stats (map-get? user-browsing-stats user))
      (viewing-stats (map-get? user-viewing-stats user))
    )
    (match browsing-stats
      browsing-data
        (match viewing-stats
          viewing-data
            (let
              (
                (total-browsing (get total-browsing-minutes browsing-data))
                (total-viewing (get total-viewing-minutes viewing-data))
                (total-time (+ total-browsing total-viewing))
              )
              (if (> total-time u0)
                (calculate-ratio total-viewing total-time)
                (ok u0)
              )
            )
          (ok u0)
        )
      (ok u0)
    )
  )
)

;; Get browsing statistics for a user
(define-read-only (get-browsing-stats (user principal))
  (ok (map-get? user-browsing-stats user))
)

;; Get viewing statistics for a user
(define-read-only (get-viewing-stats (user principal))
  (ok (map-get? user-viewing-stats user))
)

;; Get specific browsing session
(define-read-only (get-browsing-session (user principal) (session-id uint))
  (ok (map-get? browsing-sessions { user: user, session-id: session-id }))
)

;; Get specific viewing session
(define-read-only (get-viewing-session (user principal) (session-id uint))
  (ok (map-get? viewing-sessions { user: user, session-id: session-id }))
)

;; Get total time spent by user
(define-read-only (get-user-total-time (user principal))
  (let
    (
      (browsing-stats (default-to 
        { total-browsing-minutes: u0, browsing-sessions: u0, last-browsing-time: u0, first-browsing-time: u0 }
        (map-get? user-browsing-stats user)))
      (viewing-stats (default-to 
        { total-viewing-minutes: u0, viewing-sessions: u0, last-viewing-time: u0, first-viewing-time: u0 }
        (map-get? user-viewing-stats user)))
    )
    (ok {
      total-minutes: (+ (get total-browsing-minutes browsing-stats) (get total-viewing-minutes viewing-stats)),
      browsing-minutes: (get total-browsing-minutes browsing-stats),
      viewing-minutes: (get total-viewing-minutes viewing-stats)
    })
  )
)

;; Get session counters for user
(define-read-only (get-user-session-counts (user principal))
  (ok (get-session-counter user))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-browsing-time: (var-get total-browsing-time),
    total-watching-time: (var-get total-watching-time),
    total-sessions: (var-get total-sessions)
  })
)

;; Calculate waste ratio - browsing vs watching (higher = more time wasted browsing)
(define-read-only (get-user-waste-ratio (user principal))
  (let
    (
      (browsing-stats (map-get? user-browsing-stats user))
      (viewing-stats (map-get? user-viewing-stats user))
    )
    (match browsing-stats
      browsing-data
        (match viewing-stats
          viewing-data
            (let
              (
                (browsing-time (get total-browsing-minutes browsing-data))
                (viewing-time (get total-viewing-minutes viewing-data))
              )
              (if (> viewing-time u0)
                (calculate-ratio browsing-time viewing-time)
                (ok u0)
              )
            )
          (ok u0)
        )
      (ok u0)
    )
  )
)

;; title: content-browsing-to-watching-ratio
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

