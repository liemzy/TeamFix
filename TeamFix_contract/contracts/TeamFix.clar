;; title: TeamFix
;; version: 1.0.0
;; summary: A protocol that issues effectiveness scores to emergency response teams
;; description: Tracks incident resolution times and performance to calculate team effectiveness scores

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-team-not-found (err u101))
(define-constant err-incident-not-found (err u102))
(define-constant err-incident-already-resolved (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-score (err u105))
(define-constant err-team-already-exists (err u106))

;; data vars
(define-data-var next-team-id uint u1)
(define-data-var next-incident-id uint u1)

;; data maps
;; Team registry with basic info and performance metrics
(define-map teams
  { team-id: uint }
  {
    name: (string-ascii 50),
    leader: principal,
    total-incidents: uint,
    resolved-incidents: uint,
    total-response-time: uint,
    effectiveness-score: uint,
    active: bool
  }
)

;; Incident tracking
(define-map incidents
  { incident-id: uint }
  {
    team-id: uint,
    reporter: principal,
    reported-at: uint,
    resolved-at: (optional uint),
    response-time: (optional uint),
    severity: uint,
    description: (string-ascii 200),
    resolved: bool
  }
)

;; Team leader authorization
(define-map team-leaders
  { leader: principal }
  { team-id: uint }
)

;; Performance history (optional tracking)
(define-map team-performance-history
  { team-id: uint, incident-id: uint }
  {
    response-time: uint,
    score-impact: uint
  }
)

;; private functions

;; Calculate effectiveness score based on resolution rate and average response time
;; Score is out of 100
(define-private (calculate-effectiveness-score (total-incidents uint) (resolved-incidents uint) (avg-response-time uint))
  (let
    (
      (resolution-rate (if (> total-incidents u0)
                         (/ (* resolved-incidents u100) total-incidents)
                         u0))
      ;; Response time score: faster is better (assuming times are in blocks)
      ;; Good response: < 100 blocks, Fair: 100-500, Poor: > 500
      (response-score (if (is-eq avg-response-time u0)
                        u50
                        (if (<= avg-response-time u100)
                          u50
                          (if (<= avg-response-time u500)
                            u30
                            u10))))
      ;; Weight: 50% resolution rate, 50% response time
      (final-score (/ (+ (/ resolution-rate u2) response-score) u1))
    )
    final-score
  )
)

;; Update team effectiveness score
(define-private (update-team-score (team-id uint))
  (match (map-get? teams { team-id: team-id })
    team
    (let
      (
        (avg-response-time (if (> (get resolved-incidents team) u0)
                             (/ (get total-response-time team) (get resolved-incidents team))
                             u0))
        (new-score (calculate-effectiveness-score
                     (get total-incidents team)
                     (get resolved-incidents team)
                     avg-response-time))
      )
      (map-set teams
        { team-id: team-id }
        (merge team { effectiveness-score: new-score })
      )
      (ok new-score)
    )
    err-team-not-found
  )
)

;; public functions

;; Register a new emergency response team
(define-public (register-team (name (string-ascii 50)) (leader principal))
  (let
    (
      (team-id (var-get next-team-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? team-leaders { leader: leader })) err-team-already-exists)

    (map-set teams
      { team-id: team-id }
      {
        name: name,
        leader: leader,
        total-incidents: u0,
        resolved-incidents: u0,
        total-response-time: u0,
        effectiveness-score: u0,
        active: true
      }
    )

    (map-set team-leaders
      { leader: leader }
      { team-id: team-id }
    )

    (var-set next-team-id (+ team-id u1))
    (ok team-id)
  )
)

;; Report a new incident and assign to a team
(define-public (report-incident (team-id uint) (severity uint) (description (string-ascii 200)))
  (let
    (
      (incident-id (var-get next-incident-id))
      (current-block stacks-block-height)
    )
    (match (map-get? teams { team-id: team-id })
      team
      (begin
        (asserts! (get active team) err-team-not-found)

        (map-set incidents
          { incident-id: incident-id }
          {
            team-id: team-id,
            reporter: tx-sender,
            reported-at: current-block,
            resolved-at: none,
            response-time: none,
            severity: severity,
            description: description,
            resolved: false
          }
        )

        ;; Update team total incidents
        (map-set teams
          { team-id: team-id }
          (merge team { total-incidents: (+ (get total-incidents team) u1) })
        )

        (var-set next-incident-id (+ incident-id u1))
        (ok incident-id)
      )
      err-team-not-found
    )
  )
)

;; Resolve an incident (only team leader can do this)
(define-public (resolve-incident (incident-id uint))
  (let
    (
      (current-block stacks-block-height)
    )
    (match (map-get? incidents { incident-id: incident-id })
      incident
      (begin
        (asserts! (not (get resolved incident)) err-incident-already-resolved)

        (match (map-get? team-leaders { leader: tx-sender })
          leader-data
          (begin
            (asserts! (is-eq (get team-id leader-data) (get team-id incident)) err-unauthorized)

            (let
              (
                (response-time (- current-block (get reported-at incident)))
              )
              ;; Update incident
              (map-set incidents
                { incident-id: incident-id }
                (merge incident {
                  resolved-at: (some current-block),
                  response-time: (some response-time),
                  resolved: true
                })
              )

              ;; Update team statistics
              (match (map-get? teams { team-id: (get team-id incident) })
                team
                (begin
                  (map-set teams
                    { team-id: (get team-id incident) }
                    (merge team {
                      resolved-incidents: (+ (get resolved-incidents team) u1),
                      total-response-time: (+ (get total-response-time team) response-time)
                    })
                  )

                  ;; Record performance history
                  (map-set team-performance-history
                    { team-id: (get team-id incident), incident-id: incident-id }
                    {
                      response-time: response-time,
                      score-impact: u0
                    }
                  )

                  ;; Update effectiveness score
                  (update-team-score (get team-id incident))
                )
                err-team-not-found
              )
            )
          )
          err-unauthorized
        )
      )
      err-incident-not-found
    )
  )
)

;; Deactivate a team (contract owner only)
(define-public (deactivate-team (team-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (match (map-get? teams { team-id: team-id })
      team
      (begin
        (map-set teams
          { team-id: team-id }
          (merge team { active: false })
        )
        (ok true)
      )
      err-team-not-found
    )
  )
)

;; Reactivate a team (contract owner only)
(define-public (reactivate-team (team-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (match (map-get? teams { team-id: team-id })
      team
      (begin
        (map-set teams
          { team-id: team-id }
          (merge team { active: true })
        )
        (ok true)
      )
      err-team-not-found
    )
  )
)

;; read only functions

;; Get team information and effectiveness score
(define-read-only (get-team-info (team-id uint))
  (ok (map-get? teams { team-id: team-id }))
)

;; Get incident details
(define-read-only (get-incident-info (incident-id uint))
  (ok (map-get? incidents { incident-id: incident-id }))
)

;; Get team effectiveness score
(define-read-only (get-team-score (team-id uint))
  (match (map-get? teams { team-id: team-id })
    team
    (ok (get effectiveness-score team))
    err-team-not-found
  )
)

;; Get team by leader principal
(define-read-only (get-team-by-leader (leader principal))
  (match (map-get? team-leaders { leader: leader })
    leader-data
    (ok (some (get team-id leader-data)))
    (ok none)
  )
)

;; Get average response time for a team
(define-read-only (get-avg-response-time (team-id uint))
  (match (map-get? teams { team-id: team-id })
    team
    (ok (if (> (get resolved-incidents team) u0)
          (/ (get total-response-time team) (get resolved-incidents team))
          u0))
    err-team-not-found
  )
)

;; Get team resolution rate (percentage)
(define-read-only (get-resolution-rate (team-id uint))
  (match (map-get? teams { team-id: team-id })
    team
    (ok (if (> (get total-incidents team) u0)
          (/ (* (get resolved-incidents team) u100) (get total-incidents team))
          u0))
    err-team-not-found
  )
)

;; Get current team count
(define-read-only (get-team-count)
  (ok (- (var-get next-team-id) u1))
)

;; Get current incident count
(define-read-only (get-incident-count)
  (ok (- (var-get next-incident-id) u1))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)
