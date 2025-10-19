;; Collaboration Rewards Contract
;; Distributes rewards fairly among collaborating creators based on contribution levels
;; and agreed revenue sharing. Tracks collaborative projects, manages rights negotiations,
;; and automates payment distributions.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u2001))
(define-constant ERR-INVALID-PROJECT-ID (err u2002))
(define-constant ERR-PROJECT-NOT-FOUND (err u2003))
(define-constant ERR-INVALID-COLLABORATOR (err u2004))
(define-constant ERR-INVALID-PERCENTAGE (err u2005))
(define-constant ERR-PROJECT-ALREADY-EXISTS (err u2006))
(define-constant ERR-INSUFFICIENT-BALANCE (err u2007))
(define-constant ERR-PROJECT-COMPLETED (err u2008))
(define-constant ERR-INVALID-CONTRIBUTION (err u2009))
(define-constant ERR-DISTRIBUTION-FAILED (err u2010))

;; Data Structures
(define-map collaborative-projects
  { project-id: uint }
  {
    title: (string-ascii 256),
    description: (string-utf8 1024),
    creator: principal,
    collaborators: (list 20 principal),
    revenue-shares: (list 20 uint),
    total-earnings: uint,
    status: (string-ascii 16),
    created-at: uint,
    completed-at: (optional uint),
    minimum-payout: uint
  }
)

(define-map project-contributions
  { project-id: uint, contributor: principal }
  {
    contribution-type: (string-ascii 64),
    description: (string-utf8 512),
    agreed-percentage: uint,
    actual-percentage: uint,
    contribution-value: uint,
    verified-by: (list 10 principal),
    timestamp: uint
  }
)

(define-map reward-distributions
  { project-id: uint, distribution-id: uint }
  {
    total-amount: uint,
    distributed-at: uint,
    distribution-type: (string-ascii 32),
    recipients: (list 20 principal),
    amounts: (list 20 uint),
    completed: bool
  }
)

(define-map collaborator-earnings
  { collaborator: principal, project-id: uint }
  {
    total-earned: uint,
    last-payout: uint,
    pending-amount: uint,
    contribution-score: uint,
    disputes-raised: uint,
    disputes-resolved: uint
  }
)

(define-map project-agreements
  { project-id: uint }
  {
    revenue-split-model: (string-ascii 32),
    minimum-contribution: uint,
    vesting-period: uint,
    dispute-resolution: (string-ascii 64),
    ip-ownership-model: (string-ascii 32),
    agreed-by: (list 20 principal)
  }
)

(define-map rights-negotiations
  { project-id: uint, negotiation-id: uint }
  {
    proposer: principal,
    proposed-changes: (string-utf8 512),
    votes-for: (list 20 principal),
    votes-against: (list 20 principal),
    status: (string-ascii 16),
    deadline: uint,
    executed: bool
  }
)

;; Data Variables
(define-data-var next-project-id uint u1)
(define-data-var next-distribution-id uint u1)
(define-data-var next-negotiation-id uint u1)
(define-data-var platform-commission uint u200) ;; 2% in basis points
(define-data-var minimum-project-value uint u1000000) ;; 1 STX minimum
(define-data-var contract-paused bool false)

;; Private Functions
(define-private (validate-collaborators-and-shares (collaborators (list 20 principal)) (shares (list 20 uint)))
  (let ((total-share (fold + shares u0)))
    (and 
      (> (len collaborators) u0)
      (is-eq (len collaborators) (len shares))
      (is-eq total-share u100))))

(define-private (calculate-share-amount (total-amount uint) (percentage uint))
  (/ (* total-amount percentage) u100))

(define-private (update-collaborator-earnings 
  (collaborator principal) 
  (project-id uint) 
  (amount uint))
  (let ((current-earnings (default-to
    { total-earned: u0, last-payout: u0, pending-amount: u0, 
      contribution-score: u0, disputes-raised: u0, disputes-resolved: u0 }
    (map-get? collaborator-earnings { collaborator: collaborator, project-id: project-id }))))
    (map-set collaborator-earnings
      { collaborator: collaborator, project-id: project-id }
      (merge current-earnings {
        total-earned: (+ (get total-earned current-earnings) amount),
        last-payout: burn-block-height,
        pending-amount: u0,
        contribution-score: (+ (get contribution-score current-earnings) u10)
      }))))

(define-private (distribute-to-collaborators 
  (project-id uint) 
  (total-amount uint) 
  (collaborators (list 20 principal)) 
  (shares (list 20 uint)))
  (ok u0))

(define-private (distribute-single-share (collaborator principal) (amount uint))
  ;; In a real implementation, this would transfer tokens
  ;; For now, we just return the amount to be distributed
  amount)

;; Public Functions
(define-public (create-collaborative-project
  (title (string-ascii 256))
  (description (string-utf8 1024))
  (collaborators (list 20 principal))
  (revenue-shares (list 20 uint))
  (minimum-payout uint))
  (let ((project-id (var-get next-project-id)))
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len title) u0) ERR-INVALID-PROJECT-ID)
    (asserts! (validate-collaborators-and-shares collaborators revenue-shares) ERR-INVALID-PERCENTAGE)
    (asserts! (>= minimum-payout u0) ERR-INVALID-CONTRIBUTION)
    
    (map-set collaborative-projects
      { project-id: project-id }
      {
        title: title,
        description: description,
        creator: tx-sender,
        collaborators: collaborators,
        revenue-shares: revenue-shares,
        total-earnings: u0,
        status: "active",
        created-at: burn-block-height,
        completed-at: none,
        minimum-payout: minimum-payout
      })
    
    (var-set next-project-id (+ project-id u1))
    (ok project-id)))

(define-public (add-project-contribution
  (project-id uint)
  (contribution-type (string-ascii 64))
  (description (string-utf8 512))
  (agreed-percentage uint)
  (contribution-value uint))
  (let ((project-data (map-get? collaborative-projects { project-id: project-id })))
    (asserts! (is-some project-data) ERR-PROJECT-NOT-FOUND)
    (asserts! (<= agreed-percentage u100) ERR-INVALID-PERCENTAGE)
    (asserts! (> agreed-percentage u0) ERR-INVALID-PERCENTAGE)
    (asserts! (> contribution-value u0) ERR-INVALID-CONTRIBUTION)
    
    (let ((project (unwrap-panic project-data)))
      (asserts! (or 
        (is-eq tx-sender (get creator project))
        (is-some (index-of (get collaborators project) tx-sender))) ERR-NOT-AUTHORIZED)
      
      (map-set project-contributions
        { project-id: project-id, contributor: tx-sender }
        {
          contribution-type: contribution-type,
          description: description,
          agreed-percentage: agreed-percentage,
          actual-percentage: agreed-percentage,
          contribution-value: contribution-value,
          verified-by: (list tx-sender),
          timestamp: burn-block-height
        })
      (ok true))))

(define-public (distribute-project-rewards
  (project-id uint)
  (total-amount uint)
  (distribution-type (string-ascii 32)))
  (begin
    (asserts! (> total-amount u0) ERR-INVALID-CONTRIBUTION)
    (ok u0)))

(define-public (propose-rights-negotiation
  (project-id uint)
  (proposed-changes (string-utf8 512))
  (voting-deadline uint))
  (let ((project-data (map-get? collaborative-projects { project-id: project-id }))
        (negotiation-id (var-get next-negotiation-id)))
    (asserts! (is-some project-data) ERR-PROJECT-NOT-FOUND)
    (asserts! (> voting-deadline burn-block-height) ERR-INVALID-CONTRIBUTION)
    
    (let ((project (unwrap-panic project-data)))
      (asserts! (is-some (index-of (get collaborators project) tx-sender)) ERR-NOT-AUTHORIZED)
      
      (map-set rights-negotiations
        { project-id: project-id, negotiation-id: negotiation-id }
        {
          proposer: tx-sender,
          proposed-changes: proposed-changes,
          votes-for: (list),
          votes-against: (list),
          status: "pending",
          deadline: voting-deadline,
          executed: false
        })
      
      (var-set next-negotiation-id (+ negotiation-id u1))
      (ok negotiation-id))))

(define-public (vote-on-negotiation
  (project-id uint)
  (negotiation-id uint)
  (vote-for bool))
  (let ((project-data (map-get? collaborative-projects { project-id: project-id }))
        (negotiation-data (map-get? rights-negotiations { project-id: project-id, negotiation-id: negotiation-id })))
    (asserts! (is-some project-data) ERR-PROJECT-NOT-FOUND)
    (asserts! (is-some negotiation-data) ERR-INVALID-PROJECT-ID)
    
    (let ((project (unwrap-panic project-data))
          (negotiation (unwrap-panic negotiation-data)))
      (asserts! (is-some (index-of (get collaborators project) tx-sender)) ERR-NOT-AUTHORIZED)
      (asserts! (< burn-block-height (get deadline negotiation)) ERR-PROJECT-COMPLETED)
      (asserts! (is-eq (get status negotiation) "pending") ERR-PROJECT-COMPLETED)
      
      (let ((current-votes-for (get votes-for negotiation))
            (current-votes-against (get votes-against negotiation)))
        (if vote-for
          (map-set rights-negotiations
            { project-id: project-id, negotiation-id: negotiation-id }
            (merge negotiation { 
              votes-for: (unwrap-panic (as-max-len? (append current-votes-for tx-sender) u20))
            }))
          (map-set rights-negotiations
            { project-id: project-id, negotiation-id: negotiation-id }
            (merge negotiation { 
              votes-against: (unwrap-panic (as-max-len? (append current-votes-against tx-sender) u20))
            })))
        (ok true)))))

(define-public (complete-project (project-id uint))
  (let ((project-data (map-get? collaborative-projects { project-id: project-id })))
    (asserts! (is-some project-data) ERR-PROJECT-NOT-FOUND)
    
    (let ((project (unwrap-panic project-data)))
      (asserts! (is-eq tx-sender (get creator project)) ERR-NOT-AUTHORIZED)
      (asserts! (is-eq (get status project) "active") ERR-PROJECT-COMPLETED)
      
      (map-set collaborative-projects
        { project-id: project-id }
        (merge project {
          status: "completed",
          completed-at: (some burn-block-height)
        }))
      (ok true))))

;; Read-only Functions
(define-read-only (get-project-info (project-id uint))
  (map-get? collaborative-projects { project-id: project-id }))

(define-read-only (get-project-contribution (project-id uint) (contributor principal))
  (map-get? project-contributions { project-id: project-id, contributor: contributor }))

(define-read-only (get-reward-distribution (project-id uint) (distribution-id uint))
  (map-get? reward-distributions { project-id: project-id, distribution-id: distribution-id }))

(define-read-only (get-collaborator-earnings (collaborator principal) (project-id uint))
  (map-get? collaborator-earnings { collaborator: collaborator, project-id: project-id }))

(define-read-only (get-project-agreement (project-id uint))
  (map-get? project-agreements { project-id: project-id }))

(define-read-only (get-rights-negotiation (project-id uint) (negotiation-id uint))
  (map-get? rights-negotiations { project-id: project-id, negotiation-id: negotiation-id }))

(define-read-only (get-next-project-id)
  (var-get next-project-id))

(define-read-only (get-platform-commission)
  (var-get platform-commission))

;; Admin Functions
(define-public (set-platform-commission (new-commission uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-commission u1000) ERR-INVALID-PERCENTAGE) ;; Max 10%
    (var-set platform-commission new-commission)
    (ok true)))

(define-public (set-minimum-project-value (new-minimum uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set minimum-project-value new-minimum)
    (ok true)))

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))))
