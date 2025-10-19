;; Creative Registry Contract
;; Registers creative works with immutable attribution and licensing information.
;; Tracks derivative works and remixes, maintains creator royalty distributions,
;; and ensures proper license compliance throughout the creation chain.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u1001))
(define-constant ERR-INVALID-WORK-ID (err u1002))
(define-constant ERR-WORK-ALREADY-EXISTS (err u1003))
(define-constant ERR-INVALID-ROYALTY-RATE (err u1004))
(define-constant ERR-INVALID-LICENSE (err u1005))
(define-constant ERR-DERIVATIVE-NOT-ALLOWED (err u1006))
(define-constant ERR-INVALID-ATTRIBUTION (err u1007))

;; Data Structures
(define-map creative-works
  { work-id: uint }
  {
    title: (string-ascii 256),
    creator: principal,
    content-hash: (string-ascii 128),
    license-type: (string-ascii 32),
    description: (string-utf8 1024),
    royalty-rate: uint,
    created-at: uint,
    parent-work: (optional uint),
    is-derivative: bool,
    total-earned: uint,
    view-count: uint
  }
)

(define-map work-metadata
  { work-id: uint }
  {
    tags: (list 10 (string-ascii 64)),
    category: (string-ascii 64),
    file-type: (string-ascii 32),
    file-size: uint,
    external-url: (optional (string-ascii 256))
  }
)

(define-map derivative-relationships
  { derivative-id: uint, parent-id: uint }
  {
    attribution-percentage: uint,
    approved-by-parent: bool,
    created-at: uint
  }
)

(define-map creator-stats
  { creator: principal }
  {
    total-works: uint,
    total-earned: uint,
    reputation-score: uint,
    joined-at: uint
  }
)

(define-map license-permissions
  { license-type: (string-ascii 32) }
  {
    allows-commercial: bool,
    allows-derivatives: bool,
    requires-attribution: bool,
    requires-share-alike: bool
  }
)

;; Data Variables
(define-data-var next-work-id uint u1)
(define-data-var platform-fee-rate uint u250) ;; 2.5% in basis points
(define-data-var total-works-registered uint u0)
(define-data-var contract-paused bool false)

;; Initialize supported Creative Commons licenses
(map-set license-permissions 
  { license-type: "CC0" }
  { allows-commercial: true, allows-derivatives: true, requires-attribution: false, requires-share-alike: false })

(map-set license-permissions 
  { license-type: "CC-BY" }
  { allows-commercial: true, allows-derivatives: true, requires-attribution: true, requires-share-alike: false })

(map-set license-permissions 
  { license-type: "CC-BY-SA" }
  { allows-commercial: true, allows-derivatives: true, requires-attribution: true, requires-share-alike: true })

(map-set license-permissions 
  { license-type: "CC-BY-NC" }
  { allows-commercial: false, allows-derivatives: true, requires-attribution: true, requires-share-alike: false })

(map-set license-permissions 
  { license-type: "CC-BY-NC-SA" }
  { allows-commercial: false, allows-derivatives: true, requires-attribution: true, requires-share-alike: true })

(map-set license-permissions 
  { license-type: "CC-BY-ND" }
  { allows-commercial: true, allows-derivatives: false, requires-attribution: true, requires-share-alike: false })

(map-set license-permissions 
  { license-type: "CC-BY-NC-ND" }
  { allows-commercial: false, allows-derivatives: false, requires-attribution: true, requires-share-alike: false })

;; Private Functions
(define-private (is-valid-license (license (string-ascii 32)))
  (is-some (map-get? license-permissions { license-type: license })))

(define-private (license-allows-derivatives (license (string-ascii 32)))
  (default-to false (get allows-derivatives (map-get? license-permissions { license-type: license }))))

(define-private (update-creator-stats (creator principal) (earned uint))
  (let ((current-stats (default-to 
    { total-works: u0, total-earned: u0, reputation-score: u0, joined-at: burn-block-height }
    (map-get? creator-stats { creator: creator }))))
    (map-set creator-stats 
      { creator: creator }
      (merge current-stats {
        total-works: (+ (get total-works current-stats) u1),
        total-earned: (+ (get total-earned current-stats) earned),
        reputation-score: (+ (get reputation-score current-stats) u10)
      }))))

;; Public Functions
(define-public (register-work 
  (title (string-ascii 256))
  (content-hash (string-ascii 128))
  (license-type (string-ascii 32))
  (description (string-utf8 1024))
  (royalty-rate uint))
  (let ((work-id (var-get next-work-id)))
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-license license-type) ERR-INVALID-LICENSE)
    (asserts! (<= royalty-rate u1000) ERR-INVALID-ROYALTY-RATE) ;; Max 10%
    (asserts! (> (len title) u0) ERR-INVALID-WORK-ID)
    (asserts! (> (len content-hash) u0) ERR-INVALID-WORK-ID)
    
    (map-set creative-works
      { work-id: work-id }
      {
        title: title,
        creator: tx-sender,
        content-hash: content-hash,
        license-type: license-type,
        description: description,
        royalty-rate: royalty-rate,
        created-at: burn-block-height,
        parent-work: none,
        is-derivative: false,
        total-earned: u0,
        view-count: u0
      })
    
    (update-creator-stats tx-sender u0)
    (var-set next-work-id (+ work-id u1))
    (var-set total-works-registered (+ (var-get total-works-registered) u1))
    (ok work-id)))

(define-public (register-derivative-work
  (title (string-ascii 256))
  (content-hash (string-ascii 128))
  (license-type (string-ascii 32))
  (description (string-utf8 1024))
  (royalty-rate uint)
  (parent-work-id uint)
  (attribution-percentage uint))
  (let ((work-id (var-get next-work-id))
        (parent-work (map-get? creative-works { work-id: parent-work-id })))
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-some parent-work) ERR-INVALID-WORK-ID)
    (asserts! (is-valid-license license-type) ERR-INVALID-LICENSE)
    (asserts! (<= royalty-rate u1000) ERR-INVALID-ROYALTY-RATE)
    (asserts! (<= attribution-percentage u100) ERR-INVALID-ATTRIBUTION)
    (asserts! (> attribution-percentage u0) ERR-INVALID-ATTRIBUTION)
    (asserts! (> (len title) u0) ERR-INVALID-WORK-ID)
    
    (let ((parent-license (get license-type (unwrap-panic parent-work))))
      (asserts! (license-allows-derivatives parent-license) ERR-DERIVATIVE-NOT-ALLOWED)
      
      (map-set creative-works
        { work-id: work-id }
        {
          title: title,
          creator: tx-sender,
          content-hash: content-hash,
          license-type: license-type,
          description: description,
          royalty-rate: royalty-rate,
          created-at: burn-block-height,
          parent-work: (some parent-work-id),
          is-derivative: true,
          total-earned: u0,
          view-count: u0
        })
      
      (map-set derivative-relationships
        { derivative-id: work-id, parent-id: parent-work-id }
        {
          attribution-percentage: attribution-percentage,
          approved-by-parent: true,
          created-at: burn-block-height
        })
      
      (update-creator-stats tx-sender u0)
      (var-set next-work-id (+ work-id u1))
      (var-set total-works-registered (+ (var-get total-works-registered) u1))
      (ok work-id))))

(define-public (add-work-metadata
  (work-id uint)
  (tags (list 10 (string-ascii 64)))
  (category (string-ascii 64))
  (file-type (string-ascii 32))
  (file-size uint)
  (external-url (optional (string-ascii 256))))
  (let ((work-data (map-get? creative-works { work-id: work-id })))
    (asserts! (is-some work-data) ERR-INVALID-WORK-ID)
    (asserts! (is-eq tx-sender (get creator (unwrap-panic work-data))) ERR-NOT-AUTHORIZED)
    
    (map-set work-metadata
      { work-id: work-id }
      {
        tags: tags,
        category: category,
        file-type: file-type,
        file-size: file-size,
        external-url: external-url
      })
    (ok true)))

(define-public (increment-view-count (work-id uint))
  (let ((work-data (map-get? creative-works { work-id: work-id })))
    (asserts! (is-some work-data) ERR-INVALID-WORK-ID)
    
    (let ((current-work (unwrap-panic work-data)))
      (map-set creative-works
        { work-id: work-id }
        (merge current-work { view-count: (+ (get view-count current-work) u1) }))
      (ok true))))

(define-public (distribute-royalties (work-id uint) (amount uint))
  (let ((work-data (map-get? creative-works { work-id: work-id })))
    (asserts! (is-some work-data) ERR-INVALID-WORK-ID)
    
    (let ((work (unwrap-panic work-data))
          (creator (get creator work))
          (royalty-amount (/ (* amount (get royalty-rate work)) u10000))
          (platform-fee (/ (* amount (var-get platform-fee-rate)) u10000)))
      
      ;; Update work earnings
      (map-set creative-works
        { work-id: work-id }
        (merge work { total-earned: (+ (get total-earned work) royalty-amount) }))
      
      ;; Update creator stats
      (let ((creator-data (default-to
        { total-works: u0, total-earned: u0, reputation-score: u0, joined-at: burn-block-height }
        (map-get? creator-stats { creator: creator }))))
        (map-set creator-stats
          { creator: creator }
          (merge creator-data { total-earned: (+ (get total-earned creator-data) royalty-amount) })))
      
      (ok { creator-amount: royalty-amount, platform-fee: platform-fee }))))

;; Read-only Functions
(define-read-only (get-work-info (work-id uint))
  (map-get? creative-works { work-id: work-id }))

(define-read-only (get-work-metadata (work-id uint))
  (map-get? work-metadata { work-id: work-id }))

(define-read-only (get-derivative-relationship (derivative-id uint) (parent-id uint))
  (map-get? derivative-relationships { derivative-id: derivative-id, parent-id: parent-id }))

(define-read-only (get-creator-stats (creator principal))
  (map-get? creator-stats { creator: creator }))

(define-read-only (get-license-permissions (license-type (string-ascii 32)))
  (map-get? license-permissions { license-type: license-type }))

(define-read-only (get-next-work-id)
  (var-get next-work-id))

(define-read-only (get-total-works)
  (var-get total-works-registered))

(define-read-only (get-platform-fee-rate)
  (var-get platform-fee-rate))

;; Admin Functions
(define-public (set-platform-fee-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-rate u1000) ERR-INVALID-ROYALTY-RATE) ;; Max 10%
    (var-set platform-fee-rate new-rate)
    (ok true)))

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))))
