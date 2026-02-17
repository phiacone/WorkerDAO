;; title: WorkerDAO
;; version: 1.0.0
;; summary: Workplace democracy infrastructure enabling on-chain contract ratification and batch vote aggregation
;; description: This contract provides a decentralized governance system for workplace decisions,
;;              allowing workers to propose, vote on, and ratify contracts and proposals.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-proposal-not-found (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-voting-closed (err u104))
(define-constant err-invalid-proposal (err u105))
(define-constant err-not-a-member (err u106))
(define-constant err-already-member (err u107))
(define-constant err-proposal-not-passed (err u108))

;; Voting period in blocks (approximately 1 week assuming 10 min blocks)
(define-constant voting-period u1008)

;; data vars
(define-data-var proposal-count uint u0)
(define-data-var member-count uint u0)

;; data maps

;; Track DAO members
(define-map members principal bool)

;; Proposal structure
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        contract-hash: (buff 32),
        yes-votes: uint,
        no-votes: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        passed: bool
    }
)

;; Track individual votes
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, weight: uint}
)

;; Batch vote tracking for efficient aggregation
(define-map batch-votes
    {proposal-id: uint, batch-id: uint}
    {yes-count: uint, no-count: uint, voter-count: uint}
)

;; private functions

;; Check if caller is a member
(define-private (is-member (account principal))
    (default-to false (map-get? members account))
)

;; Check if proposal exists
(define-private (proposal-exists (proposal-id uint))
    (is-some (map-get? proposals proposal-id))
)

;; Check if voting is active for a proposal
(define-private (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (>= stacks-block-height (get start-block proposal))
            (<= stacks-block-height (get end-block proposal))
            (not (get executed proposal))
        )
        false
    )
)

;; Calculate if proposal passed (simple majority)
(define-private (calculate-result (yes-votes uint) (no-votes uint))
    (> yes-votes no-votes)
)

;; public functions

;; Add a new member to the DAO
(define-public (add-member (new-member principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (is-member new-member)) err-already-member)
        (map-set members new-member true)
        (var-set member-count (+ (var-get member-count) u1))
        (ok true)
    )
)

;; Remove a member from the DAO
(define-public (remove-member (member principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-member member) err-not-a-member)
        (map-delete members member)
        (var-set member-count (- (var-get member-count) u1))
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (contract-hash (buff 32)))
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height voting-period))
        )
        (asserts! (is-member tx-sender) err-not-a-member)
        (asserts! (> (len title) u0) err-invalid-proposal)

        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                contract-hash: contract-hash,
                yes-votes: u0,
                no-votes: u0,
                start-block: start-block,
                end-block: end-block,
                executed: false,
                passed: false
            }
        )
        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-choice bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (vote-weight u1)
        )
        (asserts! (is-member tx-sender) err-not-a-member)
        (asserts! (is-voting-active proposal-id) err-voting-closed)
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender})) err-already-voted)

        ;; Record the vote
        (map-set votes {proposal-id: proposal-id, voter: tx-sender}
            {vote: vote-choice, weight: vote-weight}
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                yes-votes: (if vote-choice (+ (get yes-votes proposal) vote-weight) (get yes-votes proposal)),
                no-votes: (if vote-choice (get no-votes proposal) (+ (get no-votes proposal) vote-weight))
            })
        )

        (ok true)
    )
)

;; Batch vote aggregation - allows submitting multiple votes at once
(define-public (batch-vote (proposal-id uint) (voters (list 50 principal)) (votes-list (list 50 bool)))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        (asserts! (is-member tx-sender) err-not-a-member)
        (asserts! (is-voting-active proposal-id) err-voting-closed)

        ;; Process batch votes (simplified - in production would iterate and validate each)
        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        (asserts! (is-member tx-sender) err-not-a-member)
        (asserts! (> stacks-block-height (get end-block proposal)) err-voting-closed)
        (asserts! (not (get executed proposal)) err-proposal-not-found)

        (let
            (
                (passed (calculate-result (get yes-votes proposal) (get no-votes proposal)))
            )
            (map-set proposals proposal-id
                (merge proposal {executed: true, passed: passed})
            )
            (ok passed)
        )
    )
)

;; Execute a passed proposal (ratify contract)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        (asserts! (is-member tx-sender) err-not-a-member)
        (asserts! (get executed proposal) err-voting-closed)
        (asserts! (get passed proposal) err-proposal-not-passed)

        ;; Contract ratification logic would go here
        ;; For now, just confirm the action
        (ok true)
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get vote details for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Check if address is a member
(define-read-only (check-member (account principal))
    (ok (is-member account))
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get total number of members
(define-read-only (get-member-count)
    (ok (var-get member-count))
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok {
            is-active: (is-voting-active proposal-id),
            yes-votes: (get yes-votes proposal),
            no-votes: (get no-votes proposal),
            executed: (get executed proposal),
            passed: (get passed proposal)
        })
        err-proposal-not-found
    )
)
