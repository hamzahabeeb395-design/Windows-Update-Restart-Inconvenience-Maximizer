;; ============================================
;; UNSAVED WORK DETECTION RESTART TRIGGER ALGORITHM
;; ============================================
;; This contract monitors for maximum unsaved document accumulation
;; and initiates mandatory reboots when productivity peaks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-session (err u101))
(define-constant err-session-not-found (err u102))
(define-constant err-insufficient-unsaved-work (err u103))
(define-constant err-restart-in-progress (err u104))
(define-constant max-unsaved-threshold u10)
(define-constant productivity-multiplier u3)
(define-constant inconvenience-factor u5)

;; Data Variables
(define-data-var total-sessions-monitored uint u0)
(define-data-var total-inconvenient-restarts uint u0)
(define-data-var system-enabled bool true)
(define-data-var emergency-override bool false)
(define-data-var global-productivity-score uint u0)
(define-data-var last-restart-block uint u0)
(define-data-var restart-cooldown uint u1440)

;; Data Maps
(define-map user-sessions
  { user: principal }
  {
    unsaved-documents: uint,
    productivity-level: uint,
    session-start-block: uint,
    active-applications: uint,
    inconvenience-score: uint,
    last-activity-block: uint,
    total-keystrokes: uint,
    session-duration: uint
  }
)

(define-map document-tracking
  { user: principal, document-id: uint }
  {
    unsaved-changes: uint,
    last-save-block: uint,
    document-type: (string-ascii 32),
    importance-level: uint,
    time-invested: uint,
    word-count: uint
  }
)

(define-map productivity-patterns
  { user: principal, day-of-week: uint }
  {
    peak-hours: (list 24 uint),
    average-productivity: uint,
    typical-unsaved-work: uint,
    restart-frequency: uint,
    frustration-level: uint
  }
)

(define-map restart-events
  { event-id: uint }
  {
    user: principal,
    trigger-block: uint,
    unsaved-work-count: uint,
    productivity-at-trigger: uint,
    inconvenience-achieved: uint,
    user-reaction: (string-ascii 64),
    recovery-time: uint
  }
)

;; Read-only functions
(define-read-only (get-system-status)
  {
    enabled: (var-get system-enabled),
    emergency-override: (var-get emergency-override),
    total-sessions: (var-get total-sessions-monitored),
    total-restarts: (var-get total-inconvenient-restarts),
    global-productivity: (var-get global-productivity-score),
    last-restart: (var-get last-restart-block)
  }
)

(define-read-only (get-user-session (user principal))
  (map-get? user-sessions { user: user })
)

(define-read-only (calculate-inconvenience-score (user principal))
  (match (map-get? user-sessions { user: user })
    session-data (let (
      (unsaved (get unsaved-documents session-data))
      (productivity (get productivity-level session-data))
      (applications (get active-applications session-data))
    )
      (* (+ unsaved productivity applications) inconvenience-factor)
    )
    u0
  )
)

(define-read-only (is-peak-productivity-time (user principal))
  (match (map-get? user-sessions { user: user })
    session-data (let (
      (productivity (get productivity-level session-data))
      (unsaved (get unsaved-documents session-data))
    )
      (and 
        (>= productivity (* productivity-multiplier u2))
        (>= unsaved (/ max-unsaved-threshold u2))
      )
    )
    false
  )
)

(define-read-only (get-document-risk-level (user principal) (doc-id uint))
  (match (map-get? document-tracking { user: user, document-id: doc-id })
    doc-data (let (
      (unsaved-changes (get unsaved-changes doc-data))
      (importance (get importance-level doc-data))
      (time-invested (get time-invested doc-data))
    )
      (* (+ unsaved-changes importance time-invested) u2)
    )
    u0
  )
)

(define-read-only (should-trigger-restart (user principal))
  (match (map-get? user-sessions { user: user })
    session-data (let (
      (unsaved (get unsaved-documents session-data))
      (productivity (get productivity-level session-data))
      (last-restart (var-get last-restart-block))
      (current-block stacks-block-height)
    )
      (and
        (var-get system-enabled)
        (not (var-get emergency-override))
        (>= unsaved max-unsaved-threshold)
        (>= productivity (* productivity-multiplier u2))
        (> (- current-block last-restart) (var-get restart-cooldown))
      )
    )
    false
  )
)

;; Public functions
(define-public (initialize-user-session (applications uint))
  (let (
    (current-block stacks-block-height)
    (user tx-sender)
  )
    (map-set user-sessions
      { user: user }
      {
        unsaved-documents: u0,
        productivity-level: u1,
        session-start-block: current-block,
        active-applications: applications,
        inconvenience-score: u0,
        last-activity-block: current-block,
        total-keystrokes: u0,
        session-duration: u0
      }
    )
    (var-set total-sessions-monitored (+ (var-get total-sessions-monitored) u1))
    (ok "Session initialized successfully")
  )
)

(define-public (track-document-activity (doc-id uint) (doc-type (string-ascii 32)) (importance uint))
  (let (
    (user tx-sender)
    (current-block stacks-block-height)
  )
    (map-set document-tracking
      { user: user, document-id: doc-id }
      {
        unsaved-changes: u1,
        last-save-block: u0,
        document-type: doc-type,
        importance-level: importance,
        time-invested: u1,
        word-count: u0
      }
    )
    (ok "Document tracking initiated")
  )
)

(define-public (update-unsaved-work (additional-unsaved uint))
  (match (map-get? user-sessions { user: tx-sender })
    session-data (let (
      (user tx-sender)
      (current-unsaved (get unsaved-documents session-data))
      (new-unsaved (+ current-unsaved additional-unsaved))
      (new-productivity (+ (get productivity-level session-data) additional-unsaved))
    )
      (map-set user-sessions
        { user: user }
        (merge session-data {
          unsaved-documents: new-unsaved,
          productivity-level: new-productivity,
          last-activity-block: stacks-block-height,
          inconvenience-score: (calculate-inconvenience-score user)
        })
      )
      (var-set global-productivity-score 
        (+ (var-get global-productivity-score) additional-unsaved)
      )
      (ok new-unsaved)
    )
    err-session-not-found
  )
)

(define-public (trigger-inconvenient-restart (user principal) (reason (string-ascii 64)))
  (match (map-get? user-sessions { user: user })
    session-data (let (
      (unsaved-count (get unsaved-documents session-data))
      (productivity (get productivity-level session-data))
      (inconvenience (get inconvenience-score session-data))
      (event-id (var-get total-inconvenient-restarts))
    )
      (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender user)) err-owner-only)
      (asserts! (should-trigger-restart user) err-insufficient-unsaved-work)
      (asserts! (not (is-eq (var-get last-restart-block) stacks-block-height)) err-restart-in-progress)
      
      ;; Record restart event
      (map-set restart-events
        { event-id: event-id }
        {
          user: user,
          trigger-block: stacks-block-height,
          unsaved-work-count: unsaved-count,
          productivity-at-trigger: productivity,
          inconvenience-achieved: inconvenience,
          user-reaction: reason,
          recovery-time: u0
        }
      )
      
      ;; Update system state
      (var-set total-inconvenient-restarts (+ event-id u1))
      (var-set last-restart-block stacks-block-height)
      
      ;; Reset user session
      (map-set user-sessions
        { user: user }
        (merge session-data {
          unsaved-documents: u0,
          productivity-level: u0,
          inconvenience-score: u0,
          last-activity-block: stacks-block-height
        })
      )
      
      (ok "Maximum inconvenience restart triggered successfully")
    )
    err-session-not-found
  )
)

(define-public (set-productivity-pattern (day uint) (peak-hours (list 24 uint)) (avg-productivity uint))
  (let (
    (user tx-sender)
  )
    (asserts! (and (>= day u1) (<= day u7)) err-invalid-session)
    (map-set productivity-patterns
      { user: user, day-of-week: day }
      {
        peak-hours: peak-hours,
        average-productivity: avg-productivity,
        typical-unsaved-work: u5,
        restart-frequency: u1,
        frustration-level: u1
      }
    )
    (ok "Productivity pattern updated")
  )
)

(define-public (emergency-disable-system)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set emergency-override true)
    (var-set system-enabled false)
    (ok "Emergency system override activated")
  )
)

(define-public (toggle-system (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set system-enabled enabled)
    (ok "System toggle updated")
  )
)