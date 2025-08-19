
;; title: CommunityVault
;; version: 1.0.0
;; summary: A DeFi lending protocol driven by community decisions and collective risk management
;; description: CommunityVault allows users to deposit STX, borrow against their collateral,
;; and participate in governance decisions for protocol parameters and risk management.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_INSUFFICIENT_FUNDS (err u402))
(define-constant ERR_INVALID_AMOUNT (err u403))
(define-constant ERR_LOAN_NOT_FOUND (err u404))
(define-constant ERR_INSUFFICIENT_COLLATERAL (err u405))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u406))
(define-constant ERR_ALREADY_VOTED (err u407))
(define-constant ERR_VOTING_CLOSED (err u408))

;; Protocol parameters
(define-constant MIN_COLLATERAL_RATIO u150) ;; 150% minimum collateralization
(define-constant LIQUIDATION_THRESHOLD u120) ;; 120% liquidation threshold
(define-constant BASE_INTEREST_RATE u500) ;; 5% base interest rate (in basis points)
(define-constant VOTING_PERIOD u1440) ;; 1440 blocks (~1 day)

;; data vars
(define-data-var total-deposits uint u0)
(define-data-var total-borrowed uint u0)
(define-data-var next-loan-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var protocol-fee uint u50) ;; 0.5% protocol fee

;; data maps
;; User deposits and voting power
(define-map user-deposits principal uint)
(define-map user-voting-power principal uint)

;; Loan structure
(define-map loans uint {
    borrower: principal,
    collateral-amount: uint,
    borrowed-amount: uint,
    interest-rate: uint,
    created-at: uint,
    last-interest-update: uint
})

;; Governance proposals
(define-map proposals uint {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    parameter: (string-ascii 50),
    new-value: uint,
    votes-for: uint,
    votes-against: uint,
    created-at: uint,
    ends-at: uint,
    executed: bool
})

;; User votes on proposals
(define-map user-votes {proposal-id: uint, voter: principal} bool)

;; public functions

;; Deposit STX to earn yield and gain voting power
(define-public (deposit (amount uint))
    (begin
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (let ((current-deposit (default-to u0 (map-get? user-deposits tx-sender))))
            (map-set user-deposits tx-sender (+ current-deposit amount))
            (map-set user-voting-power tx-sender (+ current-deposit amount))
            (var-set total-deposits (+ (var-get total-deposits) amount))
            (ok true)
        )
    )
)

;; Withdraw deposited STX (if not used as collateral)
(define-public (withdraw (amount uint))
    (let ((user-deposit (default-to u0 (map-get? user-deposits tx-sender))))
        (asserts! (>= user-deposit amount) ERR_INSUFFICIENT_FUNDS)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (map-set user-deposits tx-sender (- user-deposit amount))
        (map-set user-voting-power tx-sender (- user-deposit amount))
        (var-set total-deposits (- (var-get total-deposits) amount))
        (ok true)
    )
)

;; Create a loan by depositing collateral
(define-public (create-loan (collateral-amount uint) (borrow-amount uint))
    (begin
        (asserts! (> collateral-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (> borrow-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= (* collateral-amount u100) (* borrow-amount MIN_COLLATERAL_RATIO)) ERR_INSUFFICIENT_COLLATERAL)
        
        ;; Transfer collateral to contract
        (try! (stx-transfer? collateral-amount tx-sender (as-contract tx-sender)))
        
        ;; Check if vault has enough liquidity
        (asserts! (>= (- (var-get total-deposits) (var-get total-borrowed)) borrow-amount) ERR_INSUFFICIENT_FUNDS)
        
        ;; Create loan record
        (let ((loan-id (var-get next-loan-id)))
            (map-set loans loan-id {
                borrower: tx-sender,
                collateral-amount: collateral-amount,
                borrowed-amount: borrow-amount,
                interest-rate: BASE_INTEREST_RATE,
                created-at: block-height,
                last-interest-update: block-height
            })
            
            ;; Update state
            (var-set next-loan-id (+ loan-id u1))
            (var-set total-borrowed (+ (var-get total-borrowed) borrow-amount))
            
            ;; Transfer borrowed amount to user
            (try! (as-contract (stx-transfer? borrow-amount tx-sender tx-sender)))
            (ok loan-id)
        )
    )
)

;; Repay loan (partial or full)
(define-public (repay-loan (loan-id uint) (amount uint))
    (let ((loan (unwrap! (map-get? loans loan-id) ERR_LOAN_NOT_FOUND)))
        (asserts! (is-eq (get borrower loan) tx-sender) ERR_UNAUTHORIZED)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (<= amount (get borrowed-amount loan)) ERR_INVALID_AMOUNT)
        
        ;; Transfer repayment to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Update loan
        (let ((new-borrowed (- (get borrowed-amount loan) amount)))
            (if (is-eq new-borrowed u0)
                ;; Full repayment - return collateral and delete loan
                (begin
                    (try! (as-contract (stx-transfer? (get collateral-amount loan) tx-sender tx-sender)))
                    (map-delete loans loan-id)
                )
                ;; Partial repayment - update loan
                (map-set loans loan-id (merge loan {borrowed-amount: new-borrowed}))
            )
            (var-set total-borrowed (- (var-get total-borrowed) amount))
            (ok true)
        )
    )
)

;; Create governance proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (parameter (string-ascii 50)) (new-value uint))
    (let ((voting-power (default-to u0 (map-get? user-voting-power tx-sender))))
        (asserts! (> voting-power u0) ERR_UNAUTHORIZED) ;; Must have voting power to propose
        
        (let ((proposal-id (var-get next-proposal-id)))
            (map-set proposals proposal-id {
                proposer: tx-sender,
                title: title,
                description: description,
                parameter: parameter,
                new-value: new-value,
                votes-for: u0,
                votes-against: u0,
                created-at: block-height,
                ends-at: (+ block-height VOTING_PERIOD),
                executed: false
            })
            (var-set next-proposal-id (+ proposal-id u1))
            (ok proposal-id)
        )
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (support bool))
    (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
          (voting-power (default-to u0 (map-get? user-voting-power tx-sender)))
          (vote-key {proposal-id: proposal-id, voter: tx-sender}))
        
        (asserts! (> voting-power u0) ERR_UNAUTHORIZED)
        (asserts! (< block-height (get ends-at proposal)) ERR_VOTING_CLOSED)
        (asserts! (is-none (map-get? user-votes vote-key)) ERR_ALREADY_VOTED)
        
        ;; Record vote
        (map-set user-votes vote-key true)
        
        ;; Update proposal vote counts
        (if support
            (map-set proposals proposal-id (merge proposal {votes-for: (+ (get votes-for proposal) voting-power)}))
            (map-set proposals proposal-id (merge proposal {votes-against: (+ (get votes-against proposal) voting-power)}))
        )
        (ok true)
    )
)

;; Execute passed proposal (simplified - only protocol fee changes)
(define-public (execute-proposal (proposal-id uint))
    (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND)))
        (asserts! (>= block-height (get ends-at proposal)) ERR_VOTING_CLOSED)
        (asserts! (not (get executed proposal)) ERR_UNAUTHORIZED)
        (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR_UNAUTHORIZED)
        
        ;; Execute proposal (only protocol fee for now)
        (if (is-eq (get parameter proposal) "protocol-fee")
            (var-set protocol-fee (get new-value proposal))
            false ;; Other parameters not implemented yet
        )
        
        ;; Mark as executed
        (map-set proposals proposal-id (merge proposal {executed: true}))
        (ok true)
    )
)

;; read only functions

;; Get user deposit amount
(define-read-only (get-user-deposit (user principal))
    (default-to u0 (map-get? user-deposits user))
)

;; Get user voting power
(define-read-only (get-user-voting-power (user principal))
    (default-to u0 (map-get? user-voting-power user))
)

;; Get loan details
(define-read-only (get-loan (loan-id uint))
    (map-get? loans loan-id)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get protocol stats
(define-read-only (get-protocol-stats)
    {
        total-deposits: (var-get total-deposits),
        total-borrowed: (var-get total-borrowed),
        utilization-rate: (if (> (var-get total-deposits) u0)
            (/ (* (var-get total-borrowed) u10000) (var-get total-deposits))
            u0
        ),
        protocol-fee: (var-get protocol-fee)
    }
)

;; Calculate loan health (collateral ratio)
(define-read-only (get-loan-health (loan-id uint))
    (match (map-get? loans loan-id)
        loan (/ (* (get collateral-amount loan) u100) (get borrowed-amount loan))
        u0
    )
)

;; Check if loan is liquidatable
(define-read-only (is-loan-liquidatable (loan-id uint))
    (< (get-loan-health loan-id) LIQUIDATION_THRESHOLD)
)

;; private functions

;; Calculate interest (simplified - could be expanded)
(define-private (calculate-interest (principal uint) (rate uint) (blocks uint))
    (/ (* (* principal rate) blocks) u10000)
)

