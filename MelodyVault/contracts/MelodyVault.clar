;; MelodyVault
;; A decentralized music album production platform with track-based milestone releases

;; Constants
(define-constant AUDIO_ENGINEER tx-sender)
(define-constant MINIMUM_LISTENER_STAKE u200)
(define-constant LISTENING_SESSION u672) ;; ~7 days in blocks
(define-constant LISTENER_CONSENSUS u550) ;; 55.0% represented as 550/1000
(define-constant MAX_ALBUM_FUND u600000000)
(define-constant MIN_ALBUM_NAME_LENGTH u8)
(define-constant MIN_BIO_LENGTH u20)

;; Error codes
(define-constant ERR_ENGINEER_ONLY (err u400))
(define-constant ERR_INVALID_ALBUM (err u401))
(define-constant ERR_DUPLICATE_STAKE (err u402))
(define-constant ERR_INSUFFICIENT_STAKE (err u403))
(define-constant ERR_SESSION_CLOSED (err u404))
(define-constant ERR_TRACK_INVALID (err u405))
(define-constant ERR_ALBUM_NOT_FUNDED (err u406))
(define-constant ERR_INVALID_FUND (err u407))
(define-constant ERR_INVALID_TRACK_COUNT (err u408))
(define-constant ERR_INVALID_ALBUM_NAME (err u409))
(define-constant ERR_INVALID_BIO (err u410))

;; Data Maps and Variables
(define-map MusicAlbums
    { album-id: uint }
    {
        musician: principal,
        album-name: (string-ascii 100),
        artist-bio: (string-ascii 500),
        production-fund: uint,
        track-count: uint,
        current-track: uint,
        release-announcement: uint,
        session-deadline: uint,
        status: (string-ascii 20),
        total-upvotes: uint,
        total-downvotes: uint,
        total-listener-power: uint
    }
)

(define-map AlbumTracks
    { album-id: uint, track-id: uint }
    {
        track-budget: uint,
        track-concept: (string-ascii 200),
        status: (string-ascii 20),
        production-notes: (optional (string-ascii 200))
    }
)

(define-map ListenerStakes
    { album-id: uint, listener: principal }
    {
        stake-amount: uint,
        upvotes-album: bool,
        invested-total: uint
    }
)

(define-map ListenerPortfolio
    { listener: principal }
    { total-invested: uint }
)

(define-data-var album-counter uint u0)

;; Helper function to get current block height
(define-private (get-current-block-height)
    burn-block-height
)

;; Private functions
(define-private (is-audio-engineer)
    (is-eq tx-sender AUDIO_ENGINEER)
)

(define-private (calculate-listener-power (stake-amount uint))
    stake-amount
)

(define-private (is-valid-album-id (album-id uint))
    (and (> album-id u0) (<= album-id (var-get album-counter)))
)

(define-private (is-valid-track-id (track-id uint) (track-count uint))
    (< track-id track-count)
)

(define-private (is-valid-fund (amount uint))
    (and (> amount u0) (<= amount MAX_ALBUM_FUND))
)

(define-private (is-valid-album-name (name (string-ascii 100)))
    (>= (len name) MIN_ALBUM_NAME_LENGTH)
)

(define-private (is-valid-bio (bio (string-ascii 500)))
    (>= (len bio) MIN_BIO_LENGTH)
)

(define-private (validate-and-process-stake (vote-choice bool) (listener-power uint) (album-data (tuple (total-upvotes uint) (total-downvotes uint) (total-listener-power uint))))
    (let (
        (safe-vote (validate-vote-choice vote-choice))
        (current-upvotes (get total-upvotes album-data))
        (current-downvotes (get total-downvotes album-data))
        (current-total-power (get total-listener-power album-data))
    )
        {
            total-upvotes: (if safe-vote 
                (+ current-upvotes listener-power)
                current-upvotes
            ),
            total-downvotes: (if safe-vote
                current-downvotes
                (+ current-downvotes listener-power)
            ),
            total-listener-power: (+ current-total-power listener-power)
        }
    )
)

(define-private (validate-vote-choice (vote-choice bool))
    (if vote-choice true false)
)

(define-private (safe-merge-album-stake (album-map {
        musician: principal,
        album-name: (string-ascii 100),
        artist-bio: (string-ascii 500),
        production-fund: uint,
        track-count: uint,
        current-track: uint,
        release-announcement: uint,
        session-deadline: uint,
        status: (string-ascii 20),
        total-upvotes: uint,
        total-downvotes: uint,
        total-listener-power: uint
    }) 
    (stake-updates {
        total-upvotes: uint,
        total-downvotes: uint,
        total-listener-power: uint
    }))
    (merge album-map
        {
            total-upvotes: (get total-upvotes stake-updates),
            total-downvotes: (get total-downvotes stake-updates),
            total-listener-power: (get total-listener-power stake-updates)
        }
    )
)

;; Public functions
(define-public (propose-music-album (album-name (string-ascii 100)) 
                                        (artist-bio (string-ascii 500)) 
                                        (production-fund uint)
                                        (track-count uint))
    (begin
        (asserts! (is-valid-album-name album-name) ERR_INVALID_ALBUM_NAME)
        (asserts! (is-valid-bio artist-bio) ERR_INVALID_BIO)
        (asserts! (is-valid-fund production-fund) ERR_INVALID_FUND)
        (asserts! (and (> track-count u0) (<= track-count u5)) ERR_INVALID_TRACK_COUNT)
        
        (let ((album-id (+ (var-get album-counter) u1))
              (current-height (get-current-block-height)))
            (map-set MusicAlbums
                { album-id: album-id }
                {
                    musician: tx-sender,
                    album-name: album-name,
                    artist-bio: artist-bio,
                    production-fund: production-fund,
                    track-count: track-count,
                    current-track: u0,
                    release-announcement: current-height,
                    session-deadline: (+ current-height LISTENING_SESSION),
                    status: "LISTENING",
                    total-upvotes: u0,
                    total-downvotes: u0,
                    total-listener-power: u0
                }
            )
            (var-set album-counter album-id)
            (ok album-id)
        )
    )
)

(define-public (design-album-track (album-id uint) 
                                   (track-id uint)
                                   (track-budget uint)
                                   (track-concept (string-ascii 200)))
    (begin
        (asserts! (>= (len track-concept) MIN_BIO_LENGTH) ERR_INVALID_BIO)
        (let ((album (unwrap! (map-get? MusicAlbums {album-id: album-id}) ERR_INVALID_ALBUM)))
            (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM)
            (asserts! (is-valid-fund track-budget) ERR_INVALID_FUND)
            (asserts! (is-valid-track-id track-id (get track-count album)) ERR_TRACK_INVALID)
            (asserts! (is-eq (get musician album) tx-sender) ERR_ENGINEER_ONLY)
            
            (map-set AlbumTracks
                { album-id: album-id, track-id: track-id }
                {
                    track-budget: track-budget,
                    track-concept: track-concept,
                    status: "RECORDING",
                    production-notes: none
                }
            )
            (ok true)
        )
    )
)

(define-public (provide-listener-stake (album-id uint) (upvote-album bool) (stake-amount uint))
    (let (
        (album (unwrap! (map-get? MusicAlbums {album-id: album-id}) ERR_INVALID_ALBUM))
        (current-block (get-current-block-height))
        (listener-power (calculate-listener-power stake-amount))
        (safe-vote (validate-vote-choice upvote-album))
    )
        (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM)
        (asserts! (>= stake-amount MINIMUM_LISTENER_STAKE) ERR_INSUFFICIENT_STAKE)
        (asserts! (<= current-block (get session-deadline album)) ERR_SESSION_CLOSED)
        (asserts! (is-none (map-get? ListenerStakes {album-id: album-id, listener: tx-sender})) ERR_DUPLICATE_STAKE)
        
        (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
        
        (map-set ListenerStakes
            {album-id: album-id, listener: tx-sender}
            {
                stake-amount: stake-amount,
                upvotes-album: safe-vote,
                invested-total: stake-amount
            }
        )
        
        (let (
            (updated-stake (validate-and-process-stake 
                safe-vote
                listener-power
                {
                    total-upvotes: (get total-upvotes album),
                    total-downvotes: (get total-downvotes album),
                    total-listener-power: (get total-listener-power album)
                }
            ))
        )
            (map-set MusicAlbums
                {album-id: album-id}
                (safe-merge-album-stake album updated-stake)
            )
            (ok true)
        )
    )
)

(define-public (submit-production-notes 
    (album-id uint)
    (track-id uint)
    (notes (string-ascii 200)))
    
    (let (
        (album (unwrap! (map-get? MusicAlbums {album-id: album-id}) ERR_INVALID_ALBUM))
        (track (unwrap! (map-get? AlbumTracks {album-id: album-id, track-id: track-id}) ERR_TRACK_INVALID))
    )
        (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM)
        (asserts! (is-valid-track-id track-id (get track-count album)) ERR_TRACK_INVALID)
        (asserts! (is-eq (get musician album) tx-sender) ERR_ENGINEER_ONLY)
        (asserts! (is-eq track-id (get current-track album)) ERR_TRACK_INVALID)
        
        (map-set AlbumTracks
            {album-id: album-id, track-id: track-id}
            (merge track
                {
                    status: "MIXING",
                    production-notes: (some notes)
                }
            )
        )
        (ok true)
    )
)

(define-public (approve-track-completion (album-id uint) (track-id uint))
    (let (
        (album (unwrap! (map-get? MusicAlbums {album-id: album-id}) ERR_INVALID_ALBUM))
        (track (unwrap! (map-get? AlbumTracks {album-id: album-id, track-id: track-id}) ERR_TRACK_INVALID))
    )
        (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM)
        (asserts! (is-valid-track-id track-id (get track-count album)) ERR_TRACK_INVALID)
        (asserts! (is-audio-engineer) ERR_ENGINEER_ONLY)
        
        (try! (as-contract (stx-transfer? (get track-budget track) tx-sender (get musician album))))
        
        (map-set AlbumTracks
            {album-id: album-id, track-id: track-id}
            (merge track {status: "RELEASED"})
        )
        
        (map-set MusicAlbums
            {album-id: album-id}
            (merge album
                {
                    current-track: (+ track-id u1),
                    status: (if (>= (+ track-id u1) (get track-count album))
                        "PLATINUM"
                        "LISTENING"
                    )
                }
            )
        )
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-music-album (album-id uint))
    (map-get? MusicAlbums {album-id: album-id})
)

(define-read-only (get-album-track (album-id uint) (track-id uint))
    (map-get? AlbumTracks {album-id: album-id, track-id: track-id})
)

(define-read-only (get-listener-stake (album-id uint) (listener principal))
    (map-get? ListenerStakes {album-id: album-id, listener: listener})
)

(define-read-only (get-album-verdict (album-id uint))
    (let ((album (unwrap! (map-get? MusicAlbums {album-id: album-id}) ERR_INVALID_ALBUM))
          (current-block (get-current-block-height)))
        (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM)
        (if (>= current-block (get session-deadline album))
            (let (
                (total-power (get total-listener-power album))
                (upvote-support (get total-upvotes album))
            )
                (if (and
                    (> total-power u0)
                    (>= (* upvote-support u1000) (* total-power LISTENER_CONSENSUS))
                )
                    (ok "FUNDED")
                    (ok "DECLINED")
                )
            )
            (ok "SESSION_ACTIVE")
        )
    )
)

(define-read-only (get-album-counter)
    (var-get album-counter)
)

(define-read-only (get-listener-portfolio (listener principal))
    (default-to { total-invested: u0 } (map-get? ListenerPortfolio { listener: listener }))
)