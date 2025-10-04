;; ============================================
;; BLUE SCREEN NOSTALGIA RECREATION SERVICE
;; ============================================
;; Recreates classic BSOD anxiety through modern update failure scenarios
;; and provides authentic Windows error experiences

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-invalid-error-type (err u301))
(define-constant err-scenario-not-found (err u302))
(define-constant err-insufficient-anxiety-level (err u303))
(define-constant err-bsod-in-progress (err u304))
(define-constant max-panic-level u10)
(define-constant nostalgia-multiplier u4)
(define-constant anxiety-threshold u7)
(define-constant classic-bsod-factor u9)

;; Data Variables
(define-data-var total-bsods-generated uint u0)
(define-data-var total-panic-events uint u0)
(define-data-var system-operational bool true)
(define-data-var nostalgia-mode bool true)
(define-data-var global-anxiety-score uint u0)
(define-data-var last-bsod-block uint u0)
(define-data-var bsod-cooldown uint u2880)
(define-data-var error-message-count uint u0)

;; Data Maps
(define-map user-panic-profiles
  { user: principal }
  {
    total-bsod-experiences: uint,
    panic-resistance: uint,
    nostalgia-appreciation: uint,
    recovery-attempts: uint,
    last-panic-level: uint,
    cumulative-anxiety: uint,
    favorite-error-type: (string-ascii 64),
    trauma-score: uint
  }
)

(define-map bsod-scenarios
  { scenario-id: uint }
  {
    name: (string-ascii 128),
    error-message: (string-ascii 128),
    panic-intensity: uint,
    nostalgia-factor: uint,
    recovery-difficulty: uint,
    meme-potential: uint,
    classic-authenticity: uint,
    user-reported-accuracy: uint
  }
)

(define-map panic-events
  { event-id: uint }
  {
    user: principal,
    scenario-used: uint,
    trigger-block: uint,
    initial-panic-level: uint,
    peak-panic-reached: uint,
    recovery-time-blocks: uint,
    error-message-displayed: (string-ascii 128),
    user-reaction: (string-ascii 64),
    nostalgia-triggered: bool
  }
)

(define-map error-message-library
  { message-id: uint }
  {
    error-code: (string-ascii 32),
    display-text: (string-ascii 128),
    panic-rating: uint,
    era: (string-ascii 16),
    frequency-of-use: uint,
    community-fear-rating: uint,
    technical-accuracy: uint
  }
)

(define-map nostalgia-sessions
  { session-id: uint }
  {
    user: principal,
    start-block: uint,
    duration: uint,
    errors-experienced: uint,
    nostalgia-satisfaction: uint,
    authenticity-rating: uint,
    would-recommend: bool,
    favorite-moment: (string-ascii 64)
  }
)

;; Read-only functions
(define-read-only (get-system-status)
  {
    operational: (var-get system-operational),
    nostalgia-mode: (var-get nostalgia-mode),
    total-bsods: (var-get total-bsods-generated),
    total-panic-events: (var-get total-panic-events),
    global-anxiety: (var-get global-anxiety-score),
    last-bsod: (var-get last-bsod-block),
    cooldown: (var-get bsod-cooldown)
  }
)

(define-read-only (get-user-panic-profile (user principal))
  (map-get? user-panic-profiles { user: user })
)

(define-read-only (get-bsod-scenario (scenario-id uint))
  (map-get? bsod-scenarios { scenario-id: scenario-id })
)

(define-read-only (calculate-panic-intensity (user principal) (scenario-id uint))
  (match (map-get? user-panic-profiles { user: user })
    user-profile (match (map-get? bsod-scenarios { scenario-id: scenario-id })
      scenario (let (
        (resistance (get panic-resistance user-profile))
        (base-intensity (get panic-intensity scenario))
      )
        (/ (* base-intensity (- max-panic-level resistance)) max-panic-level)
      )
      u0
    )
    u0
  )
)

(define-read-only (is-nostalgia-worthy (scenario-id uint))
  (match (map-get? bsod-scenarios { scenario-id: scenario-id })
    scenario (let (
      (nostalgia-factor (get nostalgia-factor scenario))
      (authenticity (get classic-authenticity scenario))
    )
      (and
        (>= nostalgia-factor u6)
        (>= authenticity u7)
        (var-get nostalgia-mode)
      )
    )
    false
  )
)

(define-read-only (should-trigger-bsod (user principal))
  (match (map-get? user-panic-profiles { user: user })
    user-profile (let (
      (anxiety-level (get cumulative-anxiety user-profile))
      (last-bsod (var-get last-bsod-block))
      (current-block stacks-block-height)
    )
      (and
        (var-get system-operational)
        (>= anxiety-level anxiety-threshold)
        (> (- current-block last-bsod) (var-get bsod-cooldown))
      )
    )
    false
  )
)

(define-read-only (calculate-nostalgia-score (user principal))
  (match (map-get? user-panic-profiles { user: user })
    profile (let (
      (experiences (get total-bsod-experiences profile))
      (appreciation (get nostalgia-appreciation profile))
      (trauma (get trauma-score profile))
    )
      (* (+ experiences appreciation) (- nostalgia-multiplier (/ trauma u3)))
    )
    u0
  )
)

;; Public functions
(define-public (initialize-panic-profile)
  (let (
    (user tx-sender)
  )
    (map-set user-panic-profiles
      { user: user }
      {
        total-bsod-experiences: u0,
        panic-resistance: u3,
        nostalgia-appreciation: u5,
        recovery-attempts: u0,
        last-panic-level: u0,
        cumulative-anxiety: u1,
        favorite-error-type: "SYSTEM_THREAD_EXCEPTION_NOT_HANDLED",
        trauma-score: u0
      }
    )
    (ok "Panic profile initialized - ready for authentic BSOD experiences")
  )
)

(define-public (create-bsod-scenario (name (string-ascii 128)) (error-msg (string-ascii 128)) (panic-intensity uint) (nostalgia-factor uint))
  (let (
    (scenario-id (var-get total-bsods-generated))
  )
    (asserts! (and (> panic-intensity u0) (<= panic-intensity max-panic-level)) err-invalid-error-type)
    (asserts! (and (> nostalgia-factor u0) (<= nostalgia-factor max-panic-level)) err-invalid-error-type)
    
    (map-set bsod-scenarios
      { scenario-id: scenario-id }
      {
        name: name,
        error-message: error-msg,
        panic-intensity: panic-intensity,
        nostalgia-factor: nostalgia-factor,
        recovery-difficulty: (/ (+ panic-intensity nostalgia-factor) u2),
        meme-potential: (if (<= panic-intensity classic-bsod-factor) panic-intensity classic-bsod-factor),
        classic-authenticity: (if (>= nostalgia-factor u7) classic-bsod-factor u5),
        user-reported-accuracy: u0
      }
    )
    
    (ok scenario-id)
  )
)

(define-public (trigger-bsod-experience (scenario-id uint) (user-context (string-ascii 64)))
  (match (map-get? bsod-scenarios { scenario-id: scenario-id })
    scenario (match (map-get? user-panic-profiles { user: tx-sender })
      user-profile (let (
        (user tx-sender)
        (panic-intensity (calculate-panic-intensity user scenario-id))
        (event-id (var-get total-panic-events))
        (error-message (get error-message scenario))
      )
        (asserts! (should-trigger-bsod user) err-insufficient-anxiety-level)
        (asserts! (not (is-eq (var-get last-bsod-block) stacks-block-height)) err-bsod-in-progress)
        
        ;; Record panic event
        (map-set panic-events
          { event-id: event-id }
          {
            user: user,
            scenario-used: scenario-id,
            trigger-block: stacks-block-height,
            initial-panic-level: (get last-panic-level user-profile),
            peak-panic-reached: panic-intensity,
            recovery-time-blocks: u0,
            error-message-displayed: error-message,
            user-reaction: user-context,
            nostalgia-triggered: (is-nostalgia-worthy scenario-id)
          }
        )
        
        ;; Update user profile
        (map-set user-panic-profiles
          { user: user }
          (merge user-profile {
            total-bsod-experiences: (+ (get total-bsod-experiences user-profile) u1),
            last-panic-level: panic-intensity,
            cumulative-anxiety: (+ (get cumulative-anxiety user-profile) panic-intensity),
            trauma-score: (+ (get trauma-score user-profile) (/ panic-intensity u2))
          })
        )
        
        ;; Update global statistics
        (var-set total-bsods-generated (+ (var-get total-bsods-generated) u1))
        (var-set total-panic-events (+ event-id u1))
        (var-set global-anxiety-score (+ (var-get global-anxiety-score) panic-intensity))
        (var-set last-bsod-block stacks-block-height)
        
        (ok "BSOD experience initiated - panic levels rising")
      )
      err-scenario-not-found
    )
    err-scenario-not-found
  )
)

(define-public (complete-recovery (event-id uint) (recovery-time uint) (satisfaction-rating uint))
  (match (map-get? panic-events { event-id: event-id })
    panic-event (let (
      (user (get user panic-event))
    )
      (asserts! (is-eq tx-sender user) err-owner-only)
      (asserts! (<= satisfaction-rating u10) err-invalid-error-type)
      
      ;; Update panic event with recovery info
      (map-set panic-events
        { event-id: event-id }
        (merge panic-event {
          recovery-time-blocks: recovery-time
        })
      )
      
      ;; Update user profile with recovery performance
      (match (map-get? user-panic-profiles { user: user })
        user-profile (let (
          (resistance-bonus (if (< recovery-time u10) u1 u0))
        )
          (map-set user-panic-profiles
            { user: user }
            (merge user-profile {
              recovery-attempts: (+ (get recovery-attempts user-profile) u1),
              panic-resistance: (+ (get panic-resistance user-profile) resistance-bonus),
              nostalgia-appreciation: (if (> satisfaction-rating u7)
                                       (+ (get nostalgia-appreciation user-profile) u1)
                                       (get nostalgia-appreciation user-profile))
            })
          )
        )
        err-scenario-not-found
      )
      
      (ok "Recovery complete - BSOD experience archived")
    )
    err-scenario-not-found
  )
)

(define-public (start-nostalgia-session)
  (let (
    (user tx-sender)
    (session-id (var-get total-panic-events))
  )
    (map-set nostalgia-sessions
      { session-id: session-id }
      {
        user: user,
        start-block: stacks-block-height,
        duration: u0,
        errors-experienced: u0,
        nostalgia-satisfaction: u0,
        authenticity-rating: u0,
        would-recommend: false,
        favorite-moment: "startup"
      }
    )
    
    (ok "Nostalgia session started - preparing classic error experiences")
  )
)

(define-public (add-error-message (error-code (string-ascii 32)) (display-text (string-ascii 128)) (panic-rating uint) (era (string-ascii 16)))
  (let (
    (message-id (var-get error-message-count))
  )
    (asserts! (and (> panic-rating u0) (<= panic-rating max-panic-level)) err-invalid-error-type)
    
    (map-set error-message-library
      { message-id: message-id }
      {
        error-code: error-code,
        display-text: display-text,
        panic-rating: panic-rating,
        era: era,
        frequency-of-use: u1,
        community-fear-rating: panic-rating,
        technical-accuracy: u8
      }
    )
    
    (var-set error-message-count (+ message-id u1))
    (ok "Error message added to authentic library")
  )
)

(define-public (rate-scenario-authenticity (scenario-id uint) (accuracy-rating uint))
  (match (map-get? bsod-scenarios { scenario-id: scenario-id })
    scenario (begin
      (asserts! (<= accuracy-rating u10) err-invalid-error-type)
      
      (map-set bsod-scenarios
        { scenario-id: scenario-id }
        (merge scenario {
          user-reported-accuracy: (/ (+ (get user-reported-accuracy scenario) accuracy-rating) u2)
        })
      )
      
      (ok "Scenario authenticity rating updated")
    )
    err-scenario-not-found
  )
)

(define-public (emergency-disable-bsods)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set system-operational false)
    (var-set nostalgia-mode false)
    (ok "BSOD generation emergency disabled")
  )
)

(define-public (toggle-nostalgia-mode (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set nostalgia-mode enabled)
    (ok "Nostalgia mode toggled")
  )
)