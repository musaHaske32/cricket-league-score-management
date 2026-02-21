;; title: cricket_league_score_management
;; version: 1.0.0
;; summary: Smart contract for Cricket League Score Management

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-INVALID-SCORE (err u400))
(define-constant ERR-MATCH-CLOSED (err u403))

(define-data-var next-match-id uint u0)
(define-data-var total-matches uint u0)

(define-map matches
  { match-id: uint }
  {
    team-a: (string-ascii 50),
    team-b: (string-ascii 50),
    score-a: uint,
    score-b: uint,
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint
  }
)

(define-map player-stats
  { match-id: uint, player-name: (string-ascii 50) }
  {
    runs: uint,
    wickets: uint,
    balls-faced: uint
  }
)

(define-map league-standings
  { team-name: (string-ascii 50) }
  {
    matches-played: uint,
    wins: uint,
    losses: uint,
    points: uint
  }
)

(define-public (create-match (team-a (string-ascii 50)) (team-b (string-ascii 50)))
  (let ((match-id (var-get next-match-id)))
    (map-set matches
      { match-id: match-id }
      {
        team-a: team-a,
        team-b: team-b,
        score-a: u0,
        score-b: u0,
        status: "live",
        created-at: burn-block-height,
        updated-at: burn-block-height
      }
    )
    (var-set next-match-id (+ match-id u1))
    (var-set total-matches (+ (var-get total-matches) u1))
    (ok match-id)
  )
)

(define-public (update-match-score (match-id uint) (score-a uint) (score-b uint))
  (let ((match-data (map-get? matches { match-id: match-id })))
    (if (is-none match-data)
      (err u404)
      (if (not (is-eq (get status (unwrap-panic match-data)) "live"))
        (err u403)
        (begin
          (map-set matches
            { match-id: match-id }
            (merge
              (unwrap-panic match-data)
              {
                score-a: score-a,
                score-b: score-b,
                updated-at: burn-block-height
              }
            )
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (close-match (match-id uint) (winning-team (string-ascii 50)) (losing-team (string-ascii 50)))
  (let (
    (match-data (map-get? matches { match-id: match-id }))
    (winning-stats (default-to { matches-played: u0, wins: u0, losses: u0, points: u0 } (map-get? league-standings { team-name: winning-team })))
    (losing-stats (default-to { matches-played: u0, wins: u0, losses: u0, points: u0 } (map-get? league-standings { team-name: losing-team })))
  )
    (if (is-none match-data)
      (err u404)
      (begin
        (map-set matches
          { match-id: match-id }
          (merge
            (unwrap-panic match-data)
            { status: "closed" }
          )
        )
        (map-set league-standings
          { team-name: winning-team }
          {
            matches-played: (+ (get matches-played winning-stats) u1),
            wins: (+ (get wins winning-stats) u1),
            losses: (get losses winning-stats),
            points: (+ (get points winning-stats) u2)
          }
        )
        (map-set league-standings
          { team-name: losing-team }
          {
            matches-played: (+ (get matches-played losing-stats) u1),
            wins: (get wins losing-stats),
            losses: (+ (get losses losing-stats) u1),
            points: (get points losing-stats)
          }
        )
        (ok true)
      )
    )
  )
)

(define-public (record-player-stats (match-id uint) (player-name (string-ascii 50)) (runs uint) (wickets uint) (balls-faced uint))
  (begin
    (map-set player-stats
      { match-id: match-id, player-name: player-name }
      { runs: runs, wickets: wickets, balls-faced: balls-faced }
    )
    (ok true)
  )
)

(define-read-only (get-match-details (match-id uint))
  (map-get? matches { match-id: match-id })
)

(define-read-only (get-player-stats (match-id uint) (player-name (string-ascii 50)))
  (map-get? player-stats { match-id: match-id, player-name: player-name })
)

(define-read-only (get-team-standings (team-name (string-ascii 50)))
  (map-get? league-standings { team-name: team-name })
)
