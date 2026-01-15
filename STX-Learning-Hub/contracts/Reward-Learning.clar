;; learning-platform
;; A smart contract for rewarding users who learn about Stacks (STX)

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-REGISTERED (err u102))
(define-constant ERR-INVALID-SESSION (err u103))
(define-constant ERR-SESSION-TOO-LONG (err u104))
(define-constant ERR-INSUFFICIENT-REWARDS (err u105))
(define-constant ERR-LESSON-NOT-FOUND (err u106))
(define-constant ERR-LESSON-ALREADY-EXISTS (err u107))
(define-constant ERR-ALREADY-COMPLETED (err u108))
(define-constant ERR-INVALID-TIME (err u109))
(define-constant ERR-SESSION-ACTIVE (err u110))
(define-constant ERR-INVALID-INPUT (err u111))
(define-constant ERR-INVALID-DURATION (err u112))
(define-constant ERR-INVALID-MULTIPLIER (err u113))
(define-constant ERR-INVALID-RATE (err u114))
(define-constant ERR-EMPTY-STRING (err u115))

;; Validation Constants
(define-constant MAX-REWARD-MULTIPLIER u1000)
(define-constant MAX-ESTIMATED-DURATION u86400) ;; 24 hours in seconds
(define-constant MAX-REWARD-RATE u1000000) ;; 1 STX per hour max
(define-constant MAX-SESSION-DURATION-LIMIT u86400) ;; 24 hours max

;; Data Variables
(define-data-var reward-rate uint u10) ;; STX per hour (in micro-STX)
(define-data-var max-session-duration uint u14400) ;; 4 hours in seconds
(define-data-var min-session-duration uint u60) ;; 1 minute in seconds
(define-data-var total-users uint u0)
(define-data-var total-lessons uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var platform-paused bool false)

;; Data Maps
(define-map users
    principal
    {
        registered-at: uint,
        total-time-spent: uint,
        total-rewards-earned: uint,
        lessons-completed: uint,
        last-session-end: uint,
        active-session: bool
    }
)

(define-map learning-sessions
    {user: principal, session-id: uint}
    {
        start-time: uint,
        end-time: uint,
        duration: uint,
        reward-amount: uint,
        lesson-id: uint
    }
)

(define-map user-session-count principal uint)

(define-map lessons
    uint
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        estimated-duration: uint,
        reward-multiplier: uint,
        active: bool,
        created-at: uint
    }
)

(define-map lesson-completions
    {user: principal, lesson-id: uint}
    {
        completed-at: uint,
        time-spent: uint,
        reward-earned: uint
    }
)

(define-map active-sessions
    principal
    {
        session-id: uint,
        lesson-id: uint,
        start-time: uint
    }
)

;; Private Functions
(define-private (calculate-reward (duration uint) (multiplier uint))
    (let
        (
            (hours-in-microseconds (/ (* duration u1000000) u3600))
            (base-reward (/ (* (var-get reward-rate) hours-in-microseconds) u1000000))
            (final-reward (/ (* base-reward multiplier) u100))
        )
        final-reward
    )
)

(define-private (is-valid-string (str (string-ascii 100)))
    (> (len str) u0)
)

(define-private (is-valid-description (desc (string-ascii 500)))
    (> (len desc) u0)
)

;; Public Functions

;; Register a new user
(define-public (register-user)
    (let
        (
            (user tx-sender)
        )
        (asserts! (is-none (map-get? users user)) ERR-ALREADY-REGISTERED)
        (map-set users user {
            registered-at: stacks-block-height,
            total-time-spent: u0,
            total-rewards-earned: u0,
            lessons-completed: u0,
            last-session-end: u0,
            active-session: false
        })
        (var-set total-users (+ (var-get total-users) u1))
        (ok true)
    )
)

;; Create a new lesson (admin only)
(define-public (create-lesson (title (string-ascii 100)) (description (string-ascii 500)) 
                               (estimated-duration uint) (reward-multiplier uint))
    (let
        (
            (lesson-id (+ (var-get total-lessons) u1))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-string title) ERR-EMPTY-STRING)
        (asserts! (is-valid-description description) ERR-EMPTY-STRING)
        (asserts! (and (> estimated-duration u0) (<= estimated-duration MAX-ESTIMATED-DURATION)) 
                  ERR-INVALID-DURATION)
        (asserts! (and (> reward-multiplier u0) (<= reward-multiplier MAX-REWARD-MULTIPLIER)) 
                  ERR-INVALID-MULTIPLIER)
        (asserts! (is-none (map-get? lessons lesson-id)) ERR-LESSON-ALREADY-EXISTS)
        (map-set lessons lesson-id {
            title: title,
            description: description,
            estimated-duration: estimated-duration,
            reward-multiplier: reward-multiplier,
            active: true,
            created-at: stacks-block-height
        })
        (var-set total-lessons lesson-id)
        (ok lesson-id)
    )
)

;; Start a learning session
(define-public (start-session (lesson-id uint))
    (let
        (
            (user tx-sender)
            (user-data (unwrap! (map-get? users user) ERR-NOT-REGISTERED))
            (lesson (unwrap! (map-get? lessons lesson-id) ERR-LESSON-NOT-FOUND))
            (session-id (+ (default-to u0 (map-get? user-session-count user)) u1))
        )
        (asserts! (not (var-get platform-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get active-session user-data)) ERR-SESSION-ACTIVE)
        (asserts! (get active lesson) ERR-LESSON-NOT-FOUND)
        
        (map-set active-sessions user {
            session-id: session-id,
            lesson-id: lesson-id,
            start-time: stacks-block-height
        })
        
        (map-set users user (merge user-data {active-session: true}))
        (map-set user-session-count user session-id)
        (ok session-id)
    )
)

;; End a learning session
(define-public (end-session)
    (let
        (
            (user tx-sender)
            (user-data (unwrap! (map-get? users user) ERR-NOT-REGISTERED))
            (active-session (unwrap! (map-get? active-sessions user) ERR-INVALID-SESSION))
            (session-id (get session-id active-session))
            (lesson-id (get lesson-id active-session))
            (start-time (get start-time active-session))
            (end-time stacks-block-height)
            (duration (- end-time start-time))
            (lesson (unwrap! (map-get? lessons lesson-id) ERR-LESSON-NOT-FOUND))
            (reward-amount (calculate-reward duration (get reward-multiplier lesson)))
        )
        (asserts! (not (var-get platform-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (get active-session user-data) ERR-INVALID-SESSION)
        (asserts! (>= duration (var-get min-session-duration)) ERR-INVALID-TIME)
        (asserts! (<= duration (var-get max-session-duration)) ERR-SESSION-TOO-LONG)
        
        ;; Record the session
        (map-set learning-sessions {user: user, session-id: session-id} {
            start-time: start-time,
            end-time: end-time,
            duration: duration,
            reward-amount: reward-amount,
            lesson-id: lesson-id
        })
        
        ;; Update user data
        (map-set users user {
            registered-at: (get registered-at user-data),
            total-time-spent: (+ (get total-time-spent user-data) duration),
            total-rewards-earned: (+ (get total-rewards-earned user-data) reward-amount),
            lessons-completed: (get lessons-completed user-data),
            last-session-end: end-time,
            active-session: false
        })
        
        ;; Clear active session
        (map-delete active-sessions user)
        
        ;; Update total rewards distributed
        (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward-amount))
        
        ;; Transfer reward
        (try! (as-contract (stx-transfer? reward-amount tx-sender user)))
        (ok reward-amount)
    )
)

;; Complete a lesson
(define-public (complete-lesson (lesson-id uint))
    (let
        (
            (user tx-sender)
            (user-data (unwrap! (map-get? users user) ERR-NOT-REGISTERED))
            (lesson (unwrap! (map-get? lessons lesson-id) ERR-LESSON-NOT-FOUND))
            (active-session (unwrap! (map-get? active-sessions user) ERR-INVALID-SESSION))
        )
        (asserts! (is-eq (get lesson-id active-session) lesson-id) ERR-INVALID-SESSION)
        (asserts! (is-none (map-get? lesson-completions {user: user, lesson-id: lesson-id})) 
                  ERR-ALREADY-COMPLETED)
        
        (map-set lesson-completions {user: user, lesson-id: lesson-id} {
            completed-at: stacks-block-height,
            time-spent: u0,
            reward-earned: u0
        })
        
        (map-set users user (merge user-data {
            lessons-completed: (+ (get lessons-completed user-data) u1)
        }))
        
        (ok true)
    )
)

;; Claim accumulated rewards
(define-public (claim-rewards)
    (let
        (
            (user tx-sender)
            (user-data (unwrap! (map-get? users user) ERR-NOT-REGISTERED))
            (rewards (get total-rewards-earned user-data))
        )
        (asserts! (> rewards u0) ERR-INSUFFICIENT-REWARDS)
        (try! (as-contract (stx-transfer? rewards tx-sender user)))
        (ok rewards)
    )
)

;; Admin: Update reward rate
(define-public (update-reward-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (and (> new-rate u0) (<= new-rate MAX-REWARD-RATE)) ERR-INVALID-RATE)
        (var-set reward-rate new-rate)
        (ok true)
    )
)

;; Admin: Update session duration limits
(define-public (update-session-limits (min-duration uint) (max-duration uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> min-duration u0) ERR-INVALID-DURATION)
        (asserts! (and (> max-duration min-duration) (<= max-duration MAX-SESSION-DURATION-LIMIT)) 
                  ERR-INVALID-DURATION)
        (var-set min-session-duration min-duration)
        (var-set max-session-duration max-duration)
        (ok true)
    )
)

;; Admin: Toggle lesson active status
(define-public (toggle-lesson-status (lesson-id uint))
    (let
        (
            (lesson (unwrap! (map-get? lessons lesson-id) ERR-LESSON-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> lesson-id u0) ERR-INVALID-INPUT)
        (asserts! (<= lesson-id (var-get total-lessons)) ERR-LESSON-NOT-FOUND)
        (map-set lessons lesson-id (merge lesson {active: (not (get active lesson))}))
        (ok true)
    )
)

;; Admin: Pause/unpause platform
(define-public (toggle-platform-pause)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set platform-paused (not (var-get platform-paused)))
        (ok (var-get platform-paused))
    )
)

;; Admin: Fund contract with STX
(define-public (fund-contract (amount uint))
    (begin
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok true)
    )
)

;; Read-only Functions

(define-read-only (get-user-stats (user principal))
    (map-get? users user)
)

(define-read-only (get-lesson (lesson-id uint))
    (map-get? lessons lesson-id)
)

(define-read-only (get-session (user principal) (session-id uint))
    (map-get? learning-sessions {user: user, session-id: session-id})
)

(define-read-only (get-lesson-completion (user principal) (lesson-id uint))
    (map-get? lesson-completions {user: user, lesson-id: lesson-id})
)

(define-read-only (get-active-session (user principal))
    (map-get? active-sessions user)
)

(define-read-only (get-reward-rate)
    (var-get reward-rate)
)

(define-read-only (get-total-users)
    (var-get total-users)
)

(define-read-only (get-total-lessons)
    (var-get total-lessons)
)

(define-read-only (get-total-rewards-distributed)
    (var-get total-rewards-distributed)
)

(define-read-only (is-platform-paused)
    (var-get platform-paused)
)

(define-read-only (get-session-limits)
    {
        min-duration: (var-get min-session-duration),
        max-duration: (var-get max-session-duration)
    }
)

(define-read-only (get-contract-balance)
    (stx-get-balance (as-contract tx-sender))
)

(define-read-only (is-user-registered (user principal))
    (is-some (map-get? users user))
)

(define-read-only (has-active-session (user principal))
    (match (map-get? users user)
        user-data (get active-session user-data)
        false
    )
)

(define-read-only (get-user-session-count (user principal))
    (default-to u0 (map-get? user-session-count user))
)