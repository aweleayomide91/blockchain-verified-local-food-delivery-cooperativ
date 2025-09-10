;; Delivery Shares Smart Contract
;; Manages cooperative ownership and profit distribution for the food delivery cooperative

;; Constants
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INSUFFICIENT_BALANCE (err u101))
(define-constant ERR_INVALID_AMOUNT (err u102))
(define-constant ERR_TRANSFER_FAILED (err u103))
(define-constant ERR_ALREADY_MEMBER (err u104))
(define-constant ERR_NOT_MEMBER (err u105))
(define-constant ERR_INVALID_RECIPIENT (err u106))
(define-constant ERR_MINIMUM_SHARES_REQUIRED (err u107))

(define-constant CONTRACT_OWNER tx-sender)
(define-constant MINIMUM_SHARES u100)
(define-constant MAX_SUPPLY u1000000)
(define-constant PROFIT_DISTRIBUTION_THRESHOLD u1000)

;; Data Variables
(define-data-var total-shares uint u0)
(define-data-var total-members uint u0)
(define-data-var total-profits-distributed uint u0)
(define-data-var profit-pool uint u0)
(define-data-var contract-active bool true)

;; Data Maps
(define-map ShareBalances
  principal
  {
    shares: uint,
    joined-at: uint,
    total-earnings: uint,
    voting-power: uint,
    is-active: bool
  }
)

(define-map MemberVotes
  { voter: principal, proposal-id: uint }
  { voted: bool, vote-power: uint }
)

(define-map Proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    votes-for: uint,
    votes-against: uint,
    expiry: uint,
    executed: bool,
    proposal-type: (string-ascii 50)
  }
)

(define-map ProfitDistribution
  uint
  {
    total-amount: uint,
    per-share-amount: uint,
    distribution-date: uint,
    participants: uint
  }
)

(define-data-var next-proposal-id uint u1)
(define-data-var next-distribution-id uint u1)

;; Private Functions

;; Calculate voting power based on shares and membership duration
(define-private (calculate-voting-power (shares uint) (joined-at uint))
  (let (
    (membership-bonus (/ (- block-height joined-at) u1000))
    (base-power (/ shares u10))
  )
    (+ base-power membership-bonus)
  )
)

;; Validate member exists and is active
(define-private (is-valid-member (member principal))
  (match (map-get? ShareBalances member)
    member-data (get is-active member-data)
    false
  )
)

;; Calculate profit share for a member
(define-private (calculate-profit-share (member principal) (total-amount uint))
  (match (map-get? ShareBalances member)
    member-data 
    (let (
      (member-shares (get shares member-data))
      (total-supply (var-get total-shares))
    )
      (if (> total-supply u0)
        (/ (* member-shares total-amount) total-supply)
        u0
      )
    )
    u0
  )
)

;; Update member earnings
(define-private (update-member-earnings (member principal) (amount uint))
  (match (map-get? ShareBalances member)
    member-data
    (map-set ShareBalances member
      (merge member-data { total-earnings: (+ (get total-earnings member-data) amount) })
    )
    false
  )
)

;; Public Functions

;; Initialize new member with shares
(define-public (mint-shares (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= (+ (var-get total-shares) amount) MAX_SUPPLY) ERR_INVALID_AMOUNT)
    (asserts! (var-get contract-active) ERR_NOT_AUTHORIZED)
    
    (match (map-get? ShareBalances recipient)
      existing-data
      ;; Member exists - add to existing shares
      (let (
        (new-shares (+ (get shares existing-data) amount))
        (new-voting-power (calculate-voting-power new-shares (get joined-at existing-data)))
      )
        (map-set ShareBalances recipient
          (merge existing-data 
            { 
              shares: new-shares,
              voting-power: new-voting-power
            }
          )
        )
        (var-set total-shares (+ (var-get total-shares) amount))
        (ok amount)
      )
      ;; New member
      (begin
        (map-set ShareBalances recipient
          {
            shares: amount,
            joined-at: block-height,
            total-earnings: u0,
            voting-power: (calculate-voting-power amount block-height),
            is-active: true
          }
        )
        (var-set total-shares (+ (var-get total-shares) amount))
        (var-set total-members (+ (var-get total-members) u1))
        (ok amount)
      )
    )
  )
)

;; Transfer shares between members
(define-public (transfer-shares (amount uint) (recipient principal))
  (let (
    (sender-data (unwrap! (map-get? ShareBalances tx-sender) ERR_NOT_MEMBER))
    (sender-balance (get shares sender-data))
  )
    (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (not (is-eq tx-sender recipient)) ERR_INVALID_RECIPIENT)
    (asserts! (var-get contract-active) ERR_NOT_AUTHORIZED)
    
    ;; Update sender balance
    (map-set ShareBalances tx-sender
      (merge sender-data 
        { 
          shares: (- sender-balance amount),
          voting-power: (calculate-voting-power (- sender-balance amount) (get joined-at sender-data))
        }
      )
    )
    
    ;; Update recipient balance
    (match (map-get? ShareBalances recipient)
      recipient-data
      ;; Existing member
      (let (
        (new-shares (+ (get shares recipient-data) amount))
      )
        (map-set ShareBalances recipient
          (merge recipient-data 
            { 
              shares: new-shares,
              voting-power: (calculate-voting-power new-shares (get joined-at recipient-data))
            }
          )
        )
      )
      ;; New member
      (begin
        (map-set ShareBalances recipient
          {
            shares: amount,
            joined-at: block-height,
            total-earnings: u0,
            voting-power: (calculate-voting-power amount block-height),
            is-active: true
          }
        )
        (var-set total-members (+ (var-get total-members) u1))
      )
    )
    
    (ok true)
  )
)

;; Distribute profits to all share holders
(define-public (distribute-profits (total-amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (> total-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= total-amount PROFIT_DISTRIBUTION_THRESHOLD) ERR_INVALID_AMOUNT)
    
    (let (
      (distribution-id (var-get next-distribution-id))
      (per-share-amount (/ total-amount (var-get total-shares)))
    )
      ;; Record distribution
      (map-set ProfitDistribution distribution-id
        {
          total-amount: total-amount,
          per-share-amount: per-share-amount,
          distribution-date: block-height,
          participants: (var-get total-members)
        }
      )
      
      ;; Update tracking variables
      (var-set total-profits-distributed (+ (var-get total-profits-distributed) total-amount))
      (var-set next-distribution-id (+ distribution-id u1))
      
      (ok distribution-id)
    )
  )
)

;; Claim profit share for a member
(define-public (claim-profit-share (distribution-id uint))
  (let (
    (member-data (unwrap! (map-get? ShareBalances tx-sender) ERR_NOT_MEMBER))
    (distribution (unwrap! (map-get? ProfitDistribution distribution-id) ERR_INVALID_AMOUNT))
    (member-shares (get shares member-data))
    (per-share-amount (get per-share-amount distribution))
    (claim-amount (* member-shares per-share-amount))
  )
    (asserts! (get is-active member-data) ERR_NOT_MEMBER)
    (asserts! (> claim-amount u0) ERR_INVALID_AMOUNT)
    
    ;; Update member earnings
    (update-member-earnings tx-sender claim-amount)
    
    (ok claim-amount)
  )
)

;; Create governance proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (proposal-type (string-ascii 50)))
  (let (
    (proposer-data (unwrap! (map-get? ShareBalances tx-sender) ERR_NOT_MEMBER))
    (proposal-id (var-get next-proposal-id))
  )
    (asserts! (>= (get shares proposer-data) MINIMUM_SHARES) ERR_MINIMUM_SHARES_REQUIRED)
    (asserts! (get is-active proposer-data) ERR_NOT_MEMBER)
    
    (map-set Proposals proposal-id
      {
        proposer: tx-sender,
        title: title,
        description: description,
        votes-for: u0,
        votes-against: u0,
        expiry: (+ block-height u1000),
        executed: false,
        proposal-type: proposal-type
      }
    )
    
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let (
    (voter-data (unwrap! (map-get? ShareBalances tx-sender) ERR_NOT_MEMBER))
    (proposal (unwrap! (map-get? Proposals proposal-id) ERR_INVALID_AMOUNT))
    (vote-power (get voting-power voter-data))
    (vote-key { voter: tx-sender, proposal-id: proposal-id })
  )
    (asserts! (get is-active voter-data) ERR_NOT_MEMBER)
    (asserts! (< block-height (get expiry proposal)) ERR_NOT_AUTHORIZED)
    (asserts! (not (get executed proposal)) ERR_NOT_AUTHORIZED)
    (asserts! (is-none (map-get? MemberVotes vote-key)) ERR_ALREADY_MEMBER)
    
    ;; Record vote
    (map-set MemberVotes vote-key { voted: true, vote-power: vote-power })
    
    ;; Update proposal vote count
    (if vote-for
      (map-set Proposals proposal-id
        (merge proposal { votes-for: (+ (get votes-for proposal) vote-power) })
      )
      (map-set Proposals proposal-id
        (merge proposal { votes-against: (+ (get votes-against proposal) vote-power) })
      )
    )
    
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-share-balance (owner principal))
  (match (map-get? ShareBalances owner)
    balance-data (ok (get shares balance-data))
    (ok u0)
  )
)

(define-read-only (get-member-info (member principal))
  (map-get? ShareBalances member)
)

(define-read-only (get-total-shares)
  (var-get total-shares)
)

(define-read-only (get-total-members)
  (var-get total-members)
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? Proposals proposal-id)
)

(define-read-only (get-distribution (distribution-id uint))
  (map-get? ProfitDistribution distribution-id)
)

(define-read-only (get-contract-stats)
  {
    total-shares: (var-get total-shares),
    total-members: (var-get total-members),
    total-profits-distributed: (var-get total-profits-distributed),
    contract-active: (var-get contract-active)
  }
)
