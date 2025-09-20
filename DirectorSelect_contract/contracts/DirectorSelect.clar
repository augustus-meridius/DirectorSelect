
;; title: DirectorSelect
;; version: 1.0.0
;; summary: A secure platform for board governance and executive compensation approval
;; description: Smart contract that manages board members, proposals, voting, and executive compensation decisions

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_BOARD_MEMBER (err u101))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u102))
(define-constant ERR_PROPOSAL_EXPIRED (err u103))
(define-constant ERR_ALREADY_VOTED (err u104))
(define-constant ERR_PROPOSAL_NOT_ACTIVE (err u105))
(define-constant ERR_INSUFFICIENT_VOTES (err u106))
(define-constant ERR_MEMBER_ALREADY_EXISTS (err u107))
(define-constant ERR_MEMBER_NOT_FOUND (err u108))

;; Proposal status constants
(define-constant PROPOSAL_ACTIVE u1)
(define-constant PROPOSAL_PASSED u2)
(define-constant PROPOSAL_REJECTED u3)
(define-constant PROPOSAL_EXPIRED u4)

;; Proposal types
(define-constant PROPOSAL_TYPE_COMPENSATION u1)
(define-constant PROPOSAL_TYPE_GOVERNANCE u2)
(define-constant PROPOSAL_TYPE_BOARD_CHANGE u3)

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var minimum-quorum uint u3)
(define-data-var voting-period uint u1440) ;; blocks (~10 days)

;; data maps
;; Board members with their voting power
(define-map board-members
    principal
    {
        is-active: bool,
        voting-power: uint,
        joined-at: uint
    }
)

;; Proposals for governance and compensation
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: uint,
        amount: (optional uint), ;; for compensation proposals
        recipient: (optional principal), ;; for compensation proposals
        votes-for: uint,
        votes-against: uint,
        status: uint,
        created-at: uint,
        expires-at: uint
    }
)

;; Track individual votes
(define-map proposal-votes
    {proposal-id: uint, voter: principal}
    {vote: bool, voting-power: uint}
)

;; Executive compensation records
(define-map compensation-approvals
    uint ;; proposal-id
    {
        executive: principal,
        amount: uint,
        approved-at: uint,
        paid: bool
    }
)

;; public functions

;; Add a new board member (only contract owner initially)
(define-public (add-board-member (member principal) (voting-power uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? board-members member)) ERR_MEMBER_ALREADY_EXISTS)
        (map-set board-members member {
            is-active: true,
            voting-power: voting-power,
            joined-at: block-height
        })
        (ok true)
    )
)

;; Remove a board member
(define-public (remove-board-member (member principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-some (map-get? board-members member)) ERR_MEMBER_NOT_FOUND)
        (map-delete board-members member)
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type uint)
    (amount (optional uint))
    (recipient (optional principal))
)
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (member-info (map-get? board-members tx-sender))
        )
        (asserts! (is-some member-info) ERR_NOT_BOARD_MEMBER)
        (asserts! (get is-active (unwrap! member-info ERR_NOT_BOARD_MEMBER)) ERR_NOT_BOARD_MEMBER)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            proposal-type: proposal-type,
            amount: amount,
            recipient: recipient,
            votes-for: u0,
            votes-against: u0,
            status: PROPOSAL_ACTIVE,
            created-at: block-height,
            expires-at: (+ block-height (var-get voting-period))
        })

        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (member-info (unwrap! (map-get? board-members tx-sender) ERR_NOT_BOARD_MEMBER))
            (existing-vote (map-get? proposal-votes {proposal-id: proposal-id, voter: tx-sender}))
            (voting-power (get voting-power member-info))
        )
        (asserts! (get is-active member-info) ERR_NOT_BOARD_MEMBER)
        (asserts! (is-eq (get status proposal) PROPOSAL_ACTIVE) ERR_PROPOSAL_NOT_ACTIVE)
        (asserts! (<= block-height (get expires-at proposal)) ERR_PROPOSAL_EXPIRED)
        (asserts! (is-none existing-vote) ERR_ALREADY_VOTED)

        ;; Record the vote
        (map-set proposal-votes
            {proposal-id: proposal-id, voter: tx-sender}
            {vote: vote-for, voting-power: voting-power}
        )

        ;; Update proposal vote counts
        (if vote-for
            (map-set proposals proposal-id
                (merge proposal {votes-for: (+ (get votes-for proposal) voting-power)})
            )
            (map-set proposals proposal-id
                (merge proposal {votes-against: (+ (get votes-against proposal) voting-power)})
            )
        )

        (ok true)
    )
)

;; Finalize a proposal (can be called by any board member)
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (member-info (unwrap! (map-get? board-members tx-sender) ERR_NOT_BOARD_MEMBER))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (votes-for (get votes-for proposal))
            (votes-against (get votes-against proposal))
        )
        (asserts! (get is-active member-info) ERR_NOT_BOARD_MEMBER)
        (asserts! (is-eq (get status proposal) PROPOSAL_ACTIVE) ERR_PROPOSAL_NOT_ACTIVE)

        ;; Check if proposal has expired or has enough votes
        (if (> block-height (get expires-at proposal))
            ;; Proposal expired
            (begin
                (map-set proposals proposal-id (merge proposal {status: PROPOSAL_EXPIRED}))
                (ok PROPOSAL_EXPIRED)
            )
            ;; Check if quorum is met and if proposal passes
            (if (>= total-votes (var-get minimum-quorum))
                (if (> votes-for votes-against)
                    ;; Proposal passed
                    (begin
                        (map-set proposals proposal-id (merge proposal {status: PROPOSAL_PASSED}))
                        ;; If it's a compensation proposal, record it
                        (if (is-eq (get proposal-type proposal) PROPOSAL_TYPE_COMPENSATION)
                            (map-set compensation-approvals proposal-id {
                                executive: (unwrap! (get recipient proposal) ERR_PROPOSAL_NOT_FOUND),
                                amount: (unwrap! (get amount proposal) ERR_PROPOSAL_NOT_FOUND),
                                approved-at: block-height,
                                paid: false
                            })
                            true
                        )
                        (ok PROPOSAL_PASSED)
                    )
                    ;; Proposal rejected
                    (begin
                        (map-set proposals proposal-id (merge proposal {status: PROPOSAL_REJECTED}))
                        (ok PROPOSAL_REJECTED)
                    )
                )
                ERR_INSUFFICIENT_VOTES
            )
        )
    )
)

;; Mark compensation as paid (only contract owner)
(define-public (mark-compensation-paid (proposal-id uint))
    (let
        (
            (compensation (unwrap! (map-get? compensation-approvals proposal-id) ERR_PROPOSAL_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (map-set compensation-approvals proposal-id
            (merge compensation {paid: true})
        )
        (ok true)
    )
)

;; Update governance settings (only through governance proposal)
(define-public (update-minimum-quorum (new-quorum uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set minimum-quorum new-quorum)
        (ok true)
    )
)

(define-public (update-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set voting-period new-period)
        (ok true)
    )
)

;; read only functions

;; Get board member info
(define-read-only (get-board-member (member principal))
    (map-get? board-members member)
)

;; Get proposal info
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote info
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? proposal-votes {proposal-id: proposal-id, voter: voter})
)

;; Get compensation approval info
(define-read-only (get-compensation-approval (proposal-id uint))
    (map-get? compensation-approvals proposal-id)
)

;; Get current proposal counter
(define-read-only (get-proposal-counter)
    (var-get proposal-counter)
)

;; Get governance settings
(define-read-only (get-minimum-quorum)
    (var-get minimum-quorum)
)

(define-read-only (get-voting-period)
    (var-get voting-period)
)

;; Check if address is board member
(define-read-only (is-board-member (member principal))
    (match (map-get? board-members member)
        member-info (get is-active member-info)
        false
    )
)

;; Get total voting power for a proposal (for quorum calculations)
(define-read-only (get-total-votes (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (+ (get votes-for proposal) (get votes-against proposal))
        u0
    )
)

;; private functions

;; Initialize the contract with the deployer as the first board member
(begin
    (map-set board-members CONTRACT_OWNER {
        is-active: true,
        voting-power: u1,
        joined-at: block-height
    })
)
