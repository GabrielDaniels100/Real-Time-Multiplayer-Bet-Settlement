(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-GAME (err u101))
(define-constant ERR-INVALID-BET (err u102))
(define-constant ERR-GAME-ENDED (err u103))
(define-constant ERR-INSUFFICIENT-STAKE (err u104))
(define-constant ERR-BET-NOT-FOUND (err u105))
(define-constant ERR-GAME-NOT-ENDED (err u106))
(define-constant ERR-ALREADY-SETTLED (err u107))
(define-constant ERR-INVALID-OUTCOME (err u108))
(define-constant ERR-GAME-EXPIRED (err u109))
(define-constant ERR-TOO-EARLY-SETTLEMENT (err u110))

(define-constant MIN-BET-AMOUNT u1000000)
(define-constant MAX-BET-AMOUNT u100000000000)
(define-constant HOUSE-EDGE u300)
(define-constant SETTLEMENT-DELAY u144)
(define-constant GAME-EXPIRY u1008)
(define-constant FEE-DENOMINATOR u10000)

(define-data-var contract-owner principal tx-sender)
(define-data-var game-counter uint u0)
(define-data-var total-volume uint u0)
(define-data-var house-balance uint u0)

(define-map games uint {
    creator: principal,
    game-type: (string-ascii 32),
    start-block: uint,
    end-block: uint,
    status: uint,
    winner: (optional uint),
    total-pool: uint,
    min-bet: uint,
    max-players: uint,
    current-players: uint,
    metadata: (string-ascii 256)
})

(define-map bets { game-id: uint, player: principal } {
    amount: uint,
    prediction: uint,
    timestamp: uint,
    settled: bool,
    payout: uint
})

(define-map player-stats principal {
    games-played: uint,
    total-wagered: uint,
    total-won: uint,
    win-rate: uint
})

(define-map game-participants uint (list 50 principal))

(define-map oracle-nodes principal bool)

(define-public (initialize-contract)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (ok true)
    )
)

(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (map-set oracle-nodes oracle true)
        (ok true)
    )
)

(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (map-delete oracle-nodes oracle)
        (ok true)
    )
)

(define-public (create-game 
    (game-type (string-ascii 32))
    (duration uint)
    (min-bet uint)
    (max-players uint)
    (metadata (string-ascii 256))
)
    (let (
        (game-id (+ (var-get game-counter) u1))
        (current-block burn-block-height)
        (end-block (+ current-block duration))
    )
        (asserts! (>= min-bet MIN-BET-AMOUNT) ERR-INVALID-BET)
        (asserts! (<= min-bet MAX-BET-AMOUNT) ERR-INVALID-BET)
        (asserts! (> duration u0) ERR-INVALID-GAME)
        (asserts! (> max-players u1) ERR-INVALID-GAME)
        (asserts! (<= max-players u50) ERR-INVALID-GAME)
        
        (map-set games game-id {
            creator: tx-sender,
            game-type: game-type,
            start-block: current-block,
            end-block: end-block,
            status: u0,
            winner: none,
            total-pool: u0,
            min-bet: min-bet,
            max-players: max-players,
            current-players: u0,
            metadata: metadata
        })
        
        (map-set game-participants game-id (list))
        (var-set game-counter game-id)
        (ok game-id)
    )
)

(define-public (update-game-metadata (game-id uint) (new-metadata (string-ascii 256)))
    (let (
        (game (unwrap! (map-get? games game-id) ERR-INVALID-GAME))
        (is-owner (is-eq tx-sender (var-get contract-owner)))
        (is-creator (is-eq tx-sender (get creator game)))
    )
        (asserts! (or is-owner is-creator) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status game) u0) ERR-GAME-ENDED)
        (map-set games game-id (merge game { metadata: new-metadata }))
        (ok true)
    )
)

(define-public (place-bet (game-id uint) (prediction uint) (amount uint))
    (let (
        (game (unwrap! (map-get? games game-id) ERR-INVALID-GAME))
        (current-block burn-block-height)
        (participants (default-to (list) (map-get? game-participants game-id)))
    )
        (asserts! (< current-block (get end-block game)) ERR-GAME-ENDED)
        (asserts! (is-eq (get status game) u0) ERR-GAME-ENDED)
        (asserts! (>= amount (get min-bet game)) ERR-INSUFFICIENT-STAKE)
        (asserts! (<= amount MAX-BET-AMOUNT) ERR-INVALID-BET)
        (asserts! (< (get current-players game) (get max-players game)) ERR-INVALID-GAME)
        (asserts! (is-none (map-get? bets { game-id: game-id, player: tx-sender })) ERR-ALREADY-SETTLED)
        
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        (map-set bets { game-id: game-id, player: tx-sender } {
            amount: amount,
            prediction: prediction,
            timestamp: current-block,
            settled: false,
            payout: u0
        })
        
        (map-set games game-id (merge game {
            total-pool: (+ (get total-pool game) amount),
            current-players: (+ (get current-players game) u1)
        }))
        
        (if (is-some (index-of participants tx-sender))
            true
            (begin
                (map-set game-participants game-id (unwrap! (as-max-len? (append participants tx-sender) u50) ERR-INVALID-GAME))
                true
            )
        )
        
        (var-set total-volume (+ (var-get total-volume) amount))
        (update-player-stats tx-sender amount false u0)
        (ok true)
    )
)

(define-public (settle-game (game-id uint) (winning-outcome uint))
    (let (
        (game (unwrap! (map-get? games game-id) ERR-INVALID-GAME))
        (current-block burn-block-height)
        (oracle-authorized (default-to false (map-get? oracle-nodes tx-sender)))
        (is-creator (is-eq tx-sender (get creator game)))
    )
        (asserts! (or oracle-authorized is-creator) ERR-NOT-AUTHORIZED)
        (asserts! (>= current-block (+ (get end-block game) SETTLEMENT-DELAY)) ERR-TOO-EARLY-SETTLEMENT)
        (asserts! (is-eq (get status game) u0) ERR-ALREADY-SETTLED)
        (asserts! (<= current-block (+ (get end-block game) GAME-EXPIRY)) ERR-GAME-EXPIRED)
        
        (map-set games game-id (merge game {
            status: u1,
            winner: (some winning-outcome)
        }))
        
        (ok true)
    )
)

(define-public (claim-winnings (game-id uint))
    (let (
        (game (unwrap! (map-get? games game-id) ERR-INVALID-GAME))
        (bet-info (unwrap! (map-get? bets { game-id: game-id, player: tx-sender }) ERR-BET-NOT-FOUND))
        (winning-outcome (unwrap! (get winner game) ERR-GAME-NOT-ENDED))
    )
        (asserts! (is-eq (get status game) u1) ERR-GAME-NOT-ENDED)
        (asserts! (not (get settled bet-info)) ERR-ALREADY-SETTLED)
        
        (if (is-eq (get prediction bet-info) winning-outcome)
            (let (
                (winners-pool (calculate-winners-pool game-id winning-outcome))
                (house-fee (/ (* (get total-pool game) HOUSE-EDGE) FEE-DENOMINATOR))
                (prize-pool (- (get total-pool game) house-fee))
                (player-share (/ (* prize-pool (get amount bet-info)) winners-pool))
            )
                (map-set bets { game-id: game-id, player: tx-sender } (merge bet-info {
                    settled: true,
                    payout: player-share
                }))
                
                (var-set house-balance (+ (var-get house-balance) house-fee))
                (update-player-stats tx-sender u0 true player-share)
                (try! (as-contract (stx-transfer? player-share tx-sender tx-sender)))
                (ok player-share)
            )
            (begin
                (map-set bets { game-id: game-id, player: tx-sender } (merge bet-info {
                    settled: true,
                    payout: u0
                }))
                (ok u0)
            )
        )
    )
)

(define-public (emergency-refund (game-id uint))
    (let (
        (game (unwrap! (map-get? games game-id) ERR-INVALID-GAME))
        (bet-info (unwrap! (map-get? bets { game-id: game-id, player: tx-sender }) ERR-BET-NOT-FOUND))
        (current-block burn-block-height)
    )
        (asserts! (> current-block (+ (get end-block game) GAME-EXPIRY)) ERR-TOO-EARLY-SETTLEMENT)
        (asserts! (is-eq (get status game) u0) ERR-ALREADY-SETTLED)
        (asserts! (not (get settled bet-info)) ERR-ALREADY-SETTLED)
        
        (map-set bets { game-id: game-id, player: tx-sender } (merge bet-info {
            settled: true,
            payout: (get amount bet-info)
        }))
        
        (as-contract (stx-transfer? (get amount bet-info) tx-sender tx-sender))
    )
)

(define-public (withdraw-house-balance (amount uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (<= amount (var-get house-balance)) ERR-INSUFFICIENT-STAKE)
        
        (var-set house-balance (- (var-get house-balance) amount))
        (as-contract (stx-transfer? amount tx-sender (var-get contract-owner)))
    )
)

(define-private (calculate-winners-pool (game-id uint) (winning-outcome uint))
    (let (
        (participants (default-to (list) (map-get? game-participants game-id)))
    )
        (fold calculate-winner-amount participants u0)
    )
)

(define-private (calculate-winner-amount (player principal) (acc uint))
    (let (
        (game-id (var-get game-counter))
        (bet-info (map-get? bets { game-id: game-id, player: player }))
    )
        (match bet-info
            some-bet (if (is-eq (get prediction some-bet) u1) (+ acc (get amount some-bet)) acc)
            acc
        )
    )
)

(define-private (update-player-stats (player principal) (wagered uint) (won bool) (amount uint))
    (let (
        (current-stats (default-to { games-played: u0, total-wagered: u0, total-won: u0, win-rate: u0 } (map-get? player-stats player)))
        (new-games-played (+ (get games-played current-stats) u1))
        (new-total-wagered (+ (get total-wagered current-stats) wagered))
        (new-total-won (if won (+ (get total-won current-stats) amount) (get total-won current-stats)))
        (new-win-rate (if (> new-games-played u0) (/ (* (if won u1 u0) u100) new-games-played) u0))
    )
        (map-set player-stats player {
            games-played: new-games-played,
            total-wagered: new-total-wagered,
            total-won: new-total-won,
            win-rate: new-win-rate
        })
        true
    )
)

(define-read-only (get-game (game-id uint))
    (map-get? games game-id)
)

(define-read-only (get-bet (game-id uint) (player principal))
    (map-get? bets { game-id: game-id, player: player })
)

(define-read-only (get-player-stats (player principal))
    (map-get? player-stats player)
)

(define-read-only (get-game-participants (game-id uint))
    (map-get? game-participants game-id)
)

(define-read-only (get-contract-stats)
    {
        game-counter: (var-get game-counter),
        total-volume: (var-get total-volume),
        house-balance: (var-get house-balance)
    }
)

(define-read-only (is-oracle (address principal))
    (default-to false (map-get? oracle-nodes address))
)

(define-read-only (get-current-block)
    burn-block-height
)

(define-read-only (can-settle-game (game-id uint))
    (let (
        (game (map-get? games game-id))
        (current-block burn-block-height)
    )
        (match game
            some-game (and 
                (is-eq (get status some-game) u0)
                (>= current-block (+ (get end-block some-game) SETTLEMENT-DELAY))
                (<= current-block (+ (get end-block some-game) GAME-EXPIRY))
            )
            false
        )
    )
)

(define-private (sum-winners (player principal) (acc { sum: uint, gid: uint, outcome: uint }))
    (let (
        (bet (map-get? bets { game-id: (get gid acc), player: player }))
    )
        (match bet
            some-bet (if (is-eq (get prediction some-bet) (get outcome acc))
                { sum: (+ (get sum acc) (get amount some-bet)), gid: (get gid acc), outcome: (get outcome acc) }
                acc
            )
            acc
        )
    )
)

(define-read-only (quote-claim (game-id uint) (player principal))
    (let (
        (game (map-get? games game-id))
    )
        (match game
            some-game (let (
                (winner (get winner some-game))
            )
                (match winner
                    some-winner (let (
                        (bet (map-get? bets { game-id: game-id, player: player }))
                    )
                        (match bet
                            some-bet (if (is-eq (get prediction some-bet) some-winner)
                                (let (
                                    (participants (default-to (list) (map-get? game-participants game-id)))
                                    (acc0 { sum: u0, gid: game-id, outcome: some-winner })
                                    (accN (fold sum-winners participants acc0))
                                    (winners-sum (get sum accN))
                                    (house-fee (/ (* (get total-pool some-game) HOUSE-EDGE) FEE-DENOMINATOR))
                                    (prize-pool (- (get total-pool some-game) house-fee))
                                    (share (if (> winners-sum u0) (/ (* prize-pool (get amount some-bet)) winners-sum) u0))
                                )
                                    (ok share)
                                )
                                (ok u0)
                            )
                            ERR-BET-NOT-FOUND
                        )
                    )
                    ERR-GAME-NOT-ENDED
                )
            )
            ERR-INVALID-GAME
        )
    )
)
