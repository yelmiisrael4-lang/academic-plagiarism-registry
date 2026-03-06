;; Academic Plagiarism Registry Smart Contract
;; Blockchain-based system for timestamping and verifying original academic work

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-work-exists (err u101))
(define-constant err-work-not-found (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-not-owner (err u104))
(define-constant err-already-coauthor (err u105))
(define-constant err-dispute-exists (err u106))
(define-constant err-dispute-not-found (err u107))
(define-constant err-invalid-status (err u108))

;; Data Variables
(define-data-var work-id-nonce uint u0)
(define-data-var dispute-id-nonce uint u0)
(define-data-var contract-admin principal contract-owner)

;; Work visibility constants
(define-constant visibility-public u1)
(define-constant visibility-private u2)

;; Dispute status constants
(define-constant dispute-pending u1)
(define-constant dispute-resolved u2)
(define-constant dispute-rejected u3)

;; Data Maps
(define-map works
  { work-id: uint }
  {
    content-hash: (buff 32),
    primary-author: principal,
    title: (string-ascii 256),
    abstract: (string-utf8 1024),
    keywords: (string-ascii 512),
    institution: (string-ascii 256),
    registration-block: uint,
    registration-timestamp: uint,
    visibility: uint,
    work-type: (string-ascii 64),
    is-active: bool
  }
)

(define-map work-hash-to-id
  { content-hash: (buff 32) }
  { work-id: uint }
)

(define-map coauthors
  { work-id: uint, author: principal }
  { added-at: uint, role: (string-ascii 64) }
)

(define-map author-work-count
  { author: principal }
  { count: uint }
)

(define-map disputes
  { dispute-id: uint }
  {
    work-id: uint,
    reporter: principal,
    accused-work-id: uint,
    reason: (string-utf8 512),
    status: uint,
    filed-at: uint,
    resolved-at: (optional uint),
    resolution: (optional (string-utf8 512))
  }
)

(define-map work-disputes
  { work-id: uint }
  { dispute-count: uint }
)

(define-map work-versions
  { work-id: uint, version: uint }
  {
    updated-hash: (buff 32),
    updated-at: uint,
    change-description: (string-utf8 256)
  }
)

(define-map work-version-count
  { work-id: uint }
  { version-count: uint }
)

;; Private Functions
(define-private (increment-work-id)
  (let ((current-id (var-get work-id-nonce)))
    (var-set work-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (increment-dispute-id)
  (let ((current-id (var-get dispute-id-nonce)))
    (var-set dispute-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (is-valid-visibility (visibility uint))
  (or (is-eq visibility visibility-public)
      (is-eq visibility visibility-private))
)

(define-private (is-valid-dispute-status (status uint))
  (or (is-eq status dispute-pending)
      (or (is-eq status dispute-resolved)
          (is-eq status dispute-rejected)))
)

;; Public Functions
(define-public (register-work
  (content-hash (buff 32))
  (title (string-ascii 256))
  (abstract (string-utf8 1024))
  (keywords (string-ascii 512))
  (institution (string-ascii 256))
  (work-type (string-ascii 64))
  (visibility uint)
  )
  (let
    (
      (new-work-id (increment-work-id))
      (author tx-sender)
    )
    (asserts! (is-valid-visibility visibility) err-invalid-input)
    (asserts! (is-none (map-get? work-hash-to-id { content-hash: content-hash })) err-work-exists)
    (asserts! (> (len title) u0) err-invalid-input)
    
    (map-set works
      { work-id: new-work-id }
      {
        content-hash: content-hash,
        primary-author: author,
        title: title,
        abstract: abstract,
        keywords: keywords,
        institution: institution,
        registration-block: stacks-block-height,
        registration-timestamp: burn-block-height,
        visibility: visibility,
        work-type: work-type,
        is-active: true
      }
    )
    
    (map-set work-hash-to-id
      { content-hash: content-hash }
      { work-id: new-work-id }
    )
    
    (map-set author-work-count
      { author: author }
      { count: (+ (default-to u0 (get count (map-get? author-work-count { author: author }))) u1) }
    )
    
    (ok new-work-id)
  )
)

(define-public (add-coauthor
  (work-id uint)
  (coauthor principal)
  (role (string-ascii 64))
  )
  (let
    (
      (work (unwrap! (map-get? works { work-id: work-id }) err-work-not-found))
    )
    (asserts! (is-eq tx-sender (get primary-author work)) err-not-owner)
    (asserts! (is-none (map-get? coauthors { work-id: work-id, author: coauthor })) err-already-coauthor)
    (asserts! (> (len role) u0) err-invalid-input)
    
    (map-set coauthors
      { work-id: work-id, author: coauthor }
      { added-at: stacks-block-height, role: role }
    )
    
    (ok true)
  )
)

(define-public (update-work-metadata
  (work-id uint)
  (new-abstract (string-utf8 1024))
  (new-keywords (string-ascii 512))
  )
  (let
    (
      (work (unwrap! (map-get? works { work-id: work-id }) err-work-not-found))
    )
    (asserts! (is-eq tx-sender (get primary-author work)) err-not-owner)
    (asserts! (get is-active work) err-invalid-status)
    
    (map-set works
      { work-id: work-id }
      (merge work {
        abstract: new-abstract,
        keywords: new-keywords
      })
    )
    
    (ok true)
  )
)

(define-public (transfer-ownership
  (work-id uint)
  (new-owner principal)
  )
  (let
    (
      (work (unwrap! (map-get? works { work-id: work-id }) err-work-not-found))
    )
    (asserts! (is-eq tx-sender (get primary-author work)) err-not-owner)
    (asserts! (get is-active work) err-invalid-status)
    
    (map-set works
      { work-id: work-id }
      (merge work { primary-author: new-owner })
    )
    
    (ok true)
  )
)

(define-public (set-work-visibility
  (work-id uint)
  (new-visibility uint)
  )
  (let
    (
      (work (unwrap! (map-get? works { work-id: work-id }) err-work-not-found))
    )
    (asserts! (is-eq tx-sender (get primary-author work)) err-not-owner)
    (asserts! (is-valid-visibility new-visibility) err-invalid-input)
    
    (map-set works
      { work-id: work-id }
      (merge work { visibility: new-visibility })
    )
    
    (ok true)
  )
)

(define-public (add-work-version
  (work-id uint)
  (updated-hash (buff 32))
  (change-description (string-utf8 256))
  )
  (let
    (
      (work (unwrap! (map-get? works { work-id: work-id }) err-work-not-found))
      (current-version (default-to u0 (get version-count (map-get? work-version-count { work-id: work-id }))))
      (new-version (+ current-version u1))
    )
    (asserts! (is-eq tx-sender (get primary-author work)) err-not-owner)
    (asserts! (get is-active work) err-invalid-status)
    (asserts! (> (len change-description) u0) err-invalid-input)
    
    (map-set work-versions
      { work-id: work-id, version: new-version }
      {
        updated-hash: updated-hash,
        updated-at: stacks-block-height,
        change-description: change-description
      }
    )
    
    (map-set work-version-count
      { work-id: work-id }
      { version-count: new-version }
    )
    
    (ok new-version)
  )
)

(define-public (flag-plagiarism
  (original-work-id uint)
  (accused-work-id uint)
  (reason (string-utf8 512))
  )
  (let
    (
      (original-work (unwrap! (map-get? works { work-id: original-work-id }) err-work-not-found))
      (accused-work (unwrap! (map-get? works { work-id: accused-work-id }) err-work-not-found))
      (new-dispute-id (increment-dispute-id))
    )
    (asserts! (> (len reason) u0) err-invalid-input)
    (asserts! (not (is-eq original-work-id accused-work-id)) err-invalid-input)
    
    (map-set disputes
      { dispute-id: new-dispute-id }
      {
        work-id: original-work-id,
        reporter: tx-sender,
        accused-work-id: accused-work-id,
        reason: reason,
        status: dispute-pending,
        filed-at: stacks-block-height,
        resolved-at: none,
        resolution: none
      }
    )
    
    (map-set work-disputes
      { work-id: accused-work-id }
      { dispute-count: (+ (default-to u0 (get dispute-count (map-get? work-disputes { work-id: accused-work-id }))) u1) }
    )
    
    (ok new-dispute-id)
  )
)

(define-public (resolve-dispute
  (dispute-id uint)
  (resolution-status uint)
  (resolution-text (string-utf8 512))
  )
  (let
    (
      (dispute (unwrap! (map-get? disputes { dispute-id: dispute-id }) err-dispute-not-found))
    )
    (asserts! (is-eq tx-sender (var-get contract-admin)) err-not-authorized)
    (asserts! (is-eq (get status dispute) dispute-pending) err-invalid-status)
    (asserts! (is-valid-dispute-status resolution-status) err-invalid-input)
    (asserts! (> (len resolution-text) u0) err-invalid-input)
    
    (map-set disputes
      { dispute-id: dispute-id }
      (merge dispute {
        status: resolution-status,
        resolved-at: (some stacks-block-height),
        resolution: (some resolution-text)
      })
    )
    
    (ok true)
  )
)

(define-public (deactivate-work
  (work-id uint)
  )
  (let
    (
      (work (unwrap! (map-get? works { work-id: work-id }) err-work-not-found))
    )
    (asserts! (is-eq tx-sender (get primary-author work)) err-not-owner)
    
    (map-set works
      { work-id: work-id }
      (merge work { is-active: false })
    )
    
    (ok true)
  )
)

(define-public (update-admin
  (new-admin principal)
  )
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) err-not-authorized)
    (var-set contract-admin new-admin)
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-work-details (work-id uint))
  (map-get? works { work-id: work-id })
)

(define-read-only (check-hash-exists (content-hash (buff 32)))
  (is-some (map-get? work-hash-to-id { content-hash: content-hash }))
)

(define-read-only (get-work-by-hash (content-hash (buff 32)))
  (match (map-get? work-hash-to-id { content-hash: content-hash })
    work-info (map-get? works { work-id: (get work-id work-info) })
    none
  )
)

(define-read-only (get-registration-timestamp (work-id uint))
  (match (map-get? works { work-id: work-id })
    work (some (get registration-timestamp work))
    none
  )
)

(define-read-only (is-coauthor (work-id uint) (author principal))
  (is-some (map-get? coauthors { work-id: work-id, author: author }))
)

(define-read-only (get-coauthor-info (work-id uint) (author principal))
  (map-get? coauthors { work-id: work-id, author: author })
)

(define-read-only (get-author-work-count (author principal))
  (default-to u0 (get count (map-get? author-work-count { author: author })))
)

(define-read-only (get-dispute-details (dispute-id uint))
  (map-get? disputes { dispute-id: dispute-id })
)

(define-read-only (get-dispute-status (dispute-id uint))
  (match (map-get? disputes { dispute-id: dispute-id })
    dispute (some (get status dispute))
    none
  )
)

(define-read-only (get-work-dispute-count (work-id uint))
  (default-to u0 (get dispute-count (map-get? work-disputes { work-id: work-id })))
)

(define-read-only (get-work-version (work-id uint) (version uint))
  (map-get? work-versions { work-id: work-id, version: version })
)

(define-read-only (get-work-version-count (work-id uint))
  (default-to u0 (get version-count (map-get? work-version-count { work-id: work-id })))
)

(define-read-only (get-current-work-id)
  (var-get work-id-nonce)
)

(define-read-only (get-current-dispute-id)
  (var-get dispute-id-nonce)
)

(define-read-only (get-contract-admin)
  (var-get contract-admin)
)

(define-read-only (is-work-owner (work-id uint) (user principal))
  (match (map-get? works { work-id: work-id })
    work (is-eq (get primary-author work) user)
    false
  )
)

(define-read-only (is-work-active (work-id uint))
  (match (map-get? works { work-id: work-id })
    work (get is-active work)
    false
  )
)

(define-read-only (get-work-visibility (work-id uint))
  (match (map-get? works { work-id: work-id })
    work (some (get visibility work))
    none
  )
)


