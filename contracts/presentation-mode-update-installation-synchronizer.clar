;; ============================================
;; PRESENTATION MODE UPDATE INSTALLATION SYNCHRONIZER
;; ============================================
;; Times Windows updates with live client demonstrations
;; and synchronizes with important video calls and presentations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-presentation-not-found (err u201))
(define-constant err-invalid-meeting-type (err u202))
(define-constant err-update-already-scheduled (err u203))
(define-constant err-no-active-presentation (err u204))
(define-constant max-embarrassment-level u10)
(define-constant critical-meeting-threshold u8)
(define-constant update-delay-multiplier u2)
(define-constant embarrassment-factor u7)

;; Data Variables
(define-data-var total-presentations-disrupted uint u0)
(define-data-var total-updates-synchronized uint u0)
(define-data-var system-active bool true)
(define-data-var maintenance-mode bool false)
(define-data-var global-embarrassment-score uint u0)
(define-data-var next-scheduled-update uint u0)
(define-data-var update-frequency uint u720)

;; Data Maps
(define-map presentations
  { presentation-id: uint }
  {
    presenter: principal,
    title: (string-ascii 128),
    start-block: uint,
    estimated-duration: uint,
    audience-size: uint,
    importance-level: uint,
    meeting-type: (string-ascii 32),
    embarrassment-potential: uint,
    is-live: bool,
    disruption-count: uint
  }
)

(define-map presenter-profiles
  { user: principal }
  {
    total-presentations: uint,
    total-disruptions: uint,
    embarrassment-resistance: uint,
    recovery-speed: uint,
    panic-level: uint,
    reputation-damage: uint,
    audience-sympathy-score: uint
  }
)

(define-map update-events
  { event-id: uint }
  {
    triggered-during-presentation: uint,
    presenter: principal,
    audience-impact: uint,
    embarrassment-achieved: uint,
    update-type: (string-ascii 64),
    recovery-attempts: uint,
    professional-damage: uint,
    meme-potential: uint
  }
)

(define-map critical-moments
  { moment-id: uint }
  {
    presenter: principal,
    presentation-id: uint,
    moment-type: (string-ascii 64),
    timing-precision: uint,
    audience-attention-level: uint,
    update-trigger-probability: uint,
    maximum-damage-potential: uint
  }
)

;; Read-only functions
(define-read-only (get-system-status)
  {
    active: (var-get system-active),
    maintenance: (var-get maintenance-mode),
    total-disruptions: (var-get total-presentations-disrupted),
    total-updates: (var-get total-updates-synchronized),
    global-embarrassment: (var-get global-embarrassment-score),
    next-update: (var-get next-scheduled-update)
  }
)

(define-read-only (get-presentation (presentation-id uint))
  (map-get? presentations { presentation-id: presentation-id })
)

(define-read-only (get-presenter-profile (user principal))
  (map-get? presenter-profiles { user: user })
)

(define-read-only (calculate-embarrassment-potential (presentation-id uint))
  (match (map-get? presentations { presentation-id: presentation-id })
    presentation (let (
      (audience-size (get audience-size presentation))
      (importance (get importance-level presentation))
      (is-live (get is-live presentation))
    )
      (if is-live
        (* (+ audience-size importance) embarrassment-factor)
        (/ (* (+ audience-size importance) embarrassment-factor) u2)
      )
    )
    u0
  )
)

(define-read-only (is-optimal-disruption-time (presentation-id uint))
  (match (map-get? presentations { presentation-id: presentation-id })
    presentation (let (
      (importance (get importance-level presentation))
      (audience-size (get audience-size presentation))
      (is-live (get is-live presentation))
    )
      (and
        is-live
        (>= importance critical-meeting-threshold)
        (> audience-size u5)
        (var-get system-active)
      )
    )
    false
  )
)

(define-read-only (get-peak-embarrassment-moments (user principal))
  (match (map-get? presenter-profiles { user: user })
    profile (let (
      (panic-level (get panic-level profile))
      (recovery-speed (get recovery-speed profile))
    )
      (/ (* panic-level embarrassment-factor) (if (> recovery-speed u1) recovery-speed u1))
    )
    u0
  )
)

(define-read-only (should-trigger-update (presentation-id uint))
  (match (map-get? presentations { presentation-id: presentation-id })
    presentation (let (
      (is-live (get is-live presentation))
      (importance (get importance-level presentation))
      (current-block stacks-block-height)
      (next-update (var-get next-scheduled-update))
    )
      (and
        (var-get system-active)
        (not (var-get maintenance-mode))
        is-live
        (>= importance critical-meeting-threshold)
        (>= current-block next-update)
      )
    )
    false
  )
)

;; Public functions
(define-public (register-presentation (title (string-ascii 128)) (duration uint) (audience-size uint) (importance uint) (meeting-type (string-ascii 32)))
  (let (
    (presentation-id (var-get total-presentations-disrupted))
    (presenter tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (and (> importance u0) (<= importance u10)) err-invalid-meeting-type)
    
    (map-set presentations
      { presentation-id: presentation-id }
      {
        presenter: presenter,
        title: title,
        start-block: current-block,
        estimated-duration: duration,
        audience-size: audience-size,
        importance-level: importance,
        meeting-type: meeting-type,
        embarrassment-potential: (* audience-size importance),
        is-live: false,
        disruption-count: u0
      }
    )
    
    ;; Initialize or update presenter profile
    (match (map-get? presenter-profiles { user: presenter })
      existing-profile (map-set presenter-profiles
        { user: presenter }
        (merge existing-profile {
          total-presentations: (+ (get total-presentations existing-profile) u1)
        })
      )
      (map-set presenter-profiles
        { user: presenter }
        {
          total-presentations: u1,
          total-disruptions: u0,
          embarrassment-resistance: u5,
          recovery-speed: u3,
          panic-level: u2,
          reputation-damage: u0,
          audience-sympathy-score: u0
        }
      )
    )
    
    (ok presentation-id)
  )
)

(define-public (start-presentation (presentation-id uint))
  (match (map-get? presentations { presentation-id: presentation-id })
    presentation (let (
      (presenter (get presenter presentation))
    )
      (asserts! (is-eq tx-sender presenter) err-owner-only)
      
      (map-set presentations
        { presentation-id: presentation-id }
        (merge presentation {
          is-live: true,
          start-block: stacks-block-height,
          embarrassment-potential: (calculate-embarrassment-potential presentation-id)
        })
      )
      
      ;; Schedule update for maximum inconvenience
      (var-set next-scheduled-update (+ stacks-block-height (* update-delay-multiplier u10)))
      
      (ok "Presentation started - update synchronization active")
    )
    err-presentation-not-found
  )
)

(define-public (trigger-presentation-update (presentation-id uint) (update-type (string-ascii 64)))
  (match (map-get? presentations { presentation-id: presentation-id })
    presentation (let (
      (presenter (get presenter presentation))
      (audience-size (get audience-size presentation))
      (importance (get importance-level presentation))
      (event-id (var-get total-updates-synchronized))
      (embarrassment-score (* audience-size importance embarrassment-factor))
    )
      (asserts! (should-trigger-update presentation-id) err-no-active-presentation)
      (asserts! (not (is-eq (var-get next-scheduled-update) stacks-block-height)) err-update-already-scheduled)
      
      ;; Record update event
      (map-set update-events
        { event-id: event-id }
        {
          triggered-during-presentation: presentation-id,
          presenter: presenter,
          audience-impact: audience-size,
          embarrassment-achieved: embarrassment-score,
          update-type: update-type,
          recovery-attempts: u0,
          professional-damage: (/ embarrassment-score u3),
          meme-potential: (if (<= embarrassment-score max-embarrassment-level) embarrassment-score max-embarrassment-level)
        }
      )
      
      ;; Update presentation
      (map-set presentations
        { presentation-id: presentation-id }
        (merge presentation {
          disruption-count: (+ (get disruption-count presentation) u1)
        })
      )
      
      ;; Update presenter profile
      (match (map-get? presenter-profiles { user: presenter })
        profile (map-set presenter-profiles
          { user: presenter }
          (merge profile {
            total-disruptions: (+ (get total-disruptions profile) u1),
            panic-level: (if (<= (+ (get panic-level profile) u1) max-embarrassment-level) (+ (get panic-level profile) u1) max-embarrassment-level),
            reputation-damage: (+ (get reputation-damage profile) (/ embarrassment-score u5))
          })
        )
        err-presentation-not-found
      )
      
      ;; Update global stats
      (var-set total-presentations-disrupted (+ (var-get total-presentations-disrupted) u1))
      (var-set total-updates-synchronized (+ event-id u1))
      (var-set global-embarrassment-score (+ (var-get global-embarrassment-score) embarrassment-score))
      (var-set next-scheduled-update (+ stacks-block-height (var-get update-frequency)))
      
      (ok "Update triggered during critical presentation moment")
    )
    err-presentation-not-found
  )
)

(define-public (end-presentation (presentation-id uint) (recovery-rating uint))
  (match (map-get? presentations { presentation-id: presentation-id })
    presentation (let (
      (presenter (get presenter presentation))
    )
      (asserts! (is-eq tx-sender presenter) err-owner-only)
      (asserts! (<= recovery-rating u10) err-invalid-meeting-type)
      
      (map-set presentations
        { presentation-id: presentation-id }
        (merge presentation {
          is-live: false
        })
      )
      
      ;; Update presenter profile with recovery performance
      (match (map-get? presenter-profiles { user: presenter })
        profile (let (
          (sympathy-bonus (if (< recovery-rating u3) u2 u0))
        )
          (map-set presenter-profiles
            { user: presenter }
            (merge profile {
              recovery-speed: (+ (get recovery-speed profile) recovery-rating),
              audience-sympathy-score: (+ (get audience-sympathy-score profile) sympathy-bonus)
            })
          )
        )
        err-presentation-not-found
      )
      
      (ok "Presentation ended - disruption analysis complete")
    )
    err-presentation-not-found
  )
)

(define-public (emergency-pause-updates)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set maintenance-mode true)
    (var-set system-active false)
    (ok "Update synchronization paused")
  )
)

(define-public (toggle-system (active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set system-active active)
    (ok "System status updated")
  )
)