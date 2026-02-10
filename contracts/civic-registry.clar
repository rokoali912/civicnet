;; CivicNet - Blockchain Civic Recordkeeping System
;; A comprehensive local government registry for managing civic records
;; Version: 1.0.0
;; Description: Secure, transparent, and immutable civic record management

;; ===========================================
;; CONSTANTS
;; ===========================================

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-INVALID-CATEGORY (err u104))
(define-constant ERR-INVALID-PRIORITY (err u105))
(define-constant ERR-RECORD-SEALED (err u106))
(define-constant ERR-INVALID-SIGNATURE (err u107))

;; Record statuses
(define-constant STATUS-DRAFT u1)
(define-constant STATUS-PENDING u2)
(define-constant STATUS-APPROVED u3)
(define-constant STATUS-REJECTED u4)
(define-constant STATUS-ARCHIVED u5)
(define-constant STATUS-SEALED u6)

;; Record categories
(define-constant CATEGORY-PROPERTY u1)
(define-constant CATEGORY-PERMITS u2)
(define-constant CATEGORY-LICENSES u3)
(define-constant CATEGORY-CERTIFICATES u4)
(define-constant CATEGORY-COMPLAINTS u5)
(define-constant CATEGORY-RESOLUTIONS u6)

;; Priority levels
(define-constant PRIORITY-LOW u1)
(define-constant PRIORITY-MEDIUM u2)
(define-constant PRIORITY-HIGH u3)
(define-constant PRIORITY-CRITICAL u4)

;; Maximum values
(define-constant MAX-TITLE-LENGTH u100)
(define-constant MAX-DESCRIPTION-LENGTH u500)
(define-constant MAX-METADATA-LENGTH u200)

;; ===========================================
;; DATA VARIABLES
;; ===========================================

;; Contract owner (government authority)
(define-data-var contract-owner principal tx-sender)

;; Global record counter
(define-data-var record-counter uint u0)

;; Department counter
(define-data-var department-counter uint u0)

;; Total active records
(define-data-var active-records-count uint u0)

;; Contract status
(define-data-var contract-active bool true)

;; ===========================================
;; DATA MAPS
;; ===========================================

;; Main civic records storage
(define-map civic-records
  { record-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: uint,
    status: uint,
    priority: uint,
    creator: principal,
    assignee: (optional principal),
    department-id: uint,
    created-at: uint,
    updated-at: uint,
    sealed: bool,
    metadata: (string-ascii 200)
  }
)

;; Department registry
(define-map departments
  { department-id: uint }
  {
    name: (string-ascii 50),
    head: principal,
    contact-info: (string-ascii 100),
    active: bool,
    created-at: uint
  }
)

;; Government officials authorization
(define-map authorized-officials
  { official: principal }
  {
    name: (string-ascii 50),
    role: (string-ascii 30),
    department-id: uint,
    authorized-at: uint,
    active: bool
  }
)

;; Record history/audit trail
(define-map record-history
  { record-id: uint, version: uint }
  {
    action: (string-ascii 30),
    actor: principal,
    timestamp: uint,
    notes: (string-ascii 200),
    previous-status: (optional uint)
  }
)

;; Record signatures (for legal validation)
(define-map record-signatures
  { record-id: uint, signer: principal }
  {
    signature-hash: (buff 32),
    signed-at: uint,
    role: (string-ascii 20)
  }
)

;; Citizen access permissions
(define-map citizen-access
  { citizen: principal, record-id: uint }
  {
    granted-by: principal,
    granted-at: uint,
    access-level: uint,
    expires-at: (optional uint)
  }
)

;; Statistics tracking
(define-map department-stats
  { department-id: uint }
  {
    total-records: uint,
    pending-records: uint,
    completed-records: uint,
    last-updated: uint
  }
)

;; ===========================================
;; AUTHORIZATION FUNCTIONS
;; ===========================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

;; Check if caller is authorized official
(define-private (is-authorized-official)
  (match (map-get? authorized-officials { official: tx-sender })
    official-data (get active official-data)
    false
  )
)

;; Check if caller can access record
(define-private (can-access-record (record-id uint))
  (or
    (is-contract-owner)
    (is-authorized-official)
    (match (map-get? civic-records { record-id: record-id })
      record (is-eq tx-sender (get creator record))
      false
    )
    (is-some (map-get? citizen-access { citizen: tx-sender, record-id: record-id }))
  )
)

;; ===========================================
;; VALIDATION FUNCTIONS
;; ===========================================

;; Validate record status
(define-private (is-valid-status (status uint))
  (and (>= status u1) (<= status u6))
)

;; Validate record category
(define-private (is-valid-category (category uint))
  (and (>= category u1) (<= category u6))
)

;; Validate priority level
(define-private (is-valid-priority (priority uint))
  (and (>= priority u1) (<= priority u4))
)

;; Check if record is sealed
(define-private (is-record-sealed (record-id uint))
  (match (map-get? civic-records { record-id: record-id })
    record (get sealed record)
    false
  )
)

;; ===========================================
;; PUBLIC FUNCTIONS - DEPARTMENT MANAGEMENT
;; ===========================================

;; Create new department
(define-public (create-department (name (string-ascii 50)) (head principal) (contact-info (string-ascii 100)))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (let (
      (new-id (+ (var-get department-counter) u1))
    )
      (map-set departments
        { department-id: new-id }
        {
          name: name,
          head: head,
          contact-info: contact-info,
          active: true,
          created-at: stacks-block-height
        }
      )
      (var-set department-counter new-id)
      (ok new-id)
    )
  )
)

;; Authorize government official
(define-public (authorize-official (official principal) (name (string-ascii 50)) (role (string-ascii 30)) (department-id uint))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? departments { department-id: department-id })) ERR-NOT-FOUND)
    (map-set authorized-officials
      { official: official }
      {
        name: name,
        role: role,
        department-id: department-id,
        authorized-at: stacks-block-height,
        active: true
      }
    )
    (ok true)
  )
)

;; ===========================================
;; PUBLIC FUNCTIONS - RECORD MANAGEMENT
;; ===========================================

;; Create new civic record
(define-public (create-record 
  (title (string-ascii 100)) 
  (description (string-ascii 500)) 
  (category uint) 
  (priority uint) 
  (department-id uint)
  (metadata (string-ascii 200))
)
  (begin
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
    (asserts! (is-valid-priority priority) ERR-INVALID-PRIORITY)
    (asserts! (is-some (map-get? departments { department-id: department-id })) ERR-NOT-FOUND)
    (let (
      (new-record-id (+ (var-get record-counter) u1))
    )
      (map-set civic-records
        { record-id: new-record-id }
        {
          title: title,
          description: description,
          category: category,
          status: STATUS-DRAFT,
          priority: priority,
          creator: tx-sender,
          assignee: none,
          department-id: department-id,
          created-at: stacks-block-height,
          updated-at: stacks-block-height,
          sealed: false,
          metadata: metadata
        }
      )
      (add-record-history new-record-id u1 "CREATED" tx-sender "Record created" none)
      (update-department-stats department-id)
      (var-set record-counter new-record-id)
      (var-set active-records-count (+ (var-get active-records-count) u1))
      (ok new-record-id)
    )
  )
)

;; Update record status
(define-public (update-record-status (record-id uint) (new-status uint) (notes (string-ascii 200)))
  (begin
    (asserts! (is-authorized-official) ERR-UNAUTHORIZED)
    (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
    (asserts! (not (is-record-sealed record-id)) ERR-RECORD-SEALED)
    (match (map-get? civic-records { record-id: record-id })
      record
      (let (
        (old-status (get status record))
        (next-version (+ (get-record-history-count record-id) u1))
      )
        (map-set civic-records
          { record-id: record-id }
          (merge record { 
            status: new-status, 
            updated-at: stacks-block-height
          })
        )
        (add-record-history record-id next-version "STATUS_UPDATED" tx-sender notes (some old-status))
        (update-department-stats (get department-id record))
        (ok true)
      )
      ERR-NOT-FOUND
    )
  )
)

;; Assign record to official
(define-public (assign-record (record-id uint) (assignee principal))
  (begin
    (asserts! (is-authorized-official) ERR-UNAUTHORIZED)
    (asserts! (not (is-record-sealed record-id)) ERR-RECORD-SEALED)
    (asserts! (is-authorized-official) ERR-UNAUTHORIZED)
    (match (map-get? civic-records { record-id: record-id })
      record
      (let (
        (next-version (+ (get-record-history-count record-id) u1))
      )
        (map-set civic-records
          { record-id: record-id }
          (merge record { 
            assignee: (some assignee), 
            updated-at: stacks-block-height
          })
        )
        (add-record-history record-id next-version "ASSIGNED" tx-sender "Record assigned" none)
        (ok true)
      )
      ERR-NOT-FOUND
    )
  )
)

;; Seal record (make immutable)
(define-public (seal-record (record-id uint) (signature-hash (buff 32)))
  (begin
    (asserts! (is-authorized-official) ERR-UNAUTHORIZED)
    (match (map-get? civic-records { record-id: record-id })
      record
      (begin
        (map-set civic-records
          { record-id: record-id }
          (merge record { 
            sealed: true, 
            status: STATUS-SEALED,
            updated-at: stacks-block-height
          })
        )
        (map-set record-signatures
          { record-id: record-id, signer: tx-sender }
          {
            signature-hash: signature-hash,
            signed-at: stacks-block-height,
            role: "SEALER"
          }
        )
        (let (
          (next-version (+ (get-record-history-count record-id) u1))
        )
          (add-record-history record-id next-version "SEALED" tx-sender "Record sealed and secured" none)
        )
        (ok true)
      )
      ERR-NOT-FOUND
    )
  )
)

;; Grant citizen access to record
(define-public (grant-citizen-access (citizen principal) (record-id uint) (access-level uint) (expires-at (optional uint)))
  (begin
    (asserts! (is-authorized-official) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? civic-records { record-id: record-id })) ERR-NOT-FOUND)
    (map-set citizen-access
      { citizen: citizen, record-id: record-id }
      {
        granted-by: tx-sender,
        granted-at: stacks-block-height,
        access-level: access-level,
        expires-at: expires-at
      }
    )
    (ok true)
  )
)

;; ===========================================
;; PRIVATE HELPER FUNCTIONS
;; ===========================================

;; Add entry to record history
(define-private (add-record-history (record-id uint) (version uint) (action (string-ascii 30)) (actor principal) (notes (string-ascii 200)) (previous-status (optional uint)))
  (map-set record-history
    { record-id: record-id, version: version }
    {
      action: action,
      actor: actor,
      timestamp: stacks-block-height,
      notes: notes,
      previous-status: previous-status
    }
  )
)

;; Get record history count
(define-private (get-record-history-count (record-id uint))
  (fold check-history-entry (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) u0)
)

(define-private (check-history-entry (version uint) (count uint))
  (if (is-some (map-get? record-history { record-id: u0, version: version }))
    (+ count u1)
    count
  )
)

;; Update department statistics
(define-private (update-department-stats (department-id uint))
  (let (
    (current-stats (default-to 
      { total-records: u0, pending-records: u0, completed-records: u0, last-updated: u0 }
      (map-get? department-stats { department-id: department-id })
    ))
  )
    (map-set department-stats
      { department-id: department-id }
      (merge current-stats { last-updated: stacks-block-height })
    )
  )
)

;; ===========================================
;; READ-ONLY FUNCTIONS
;; ===========================================

;; Get civic record by ID
(define-read-only (get-record (record-id uint))
  (map-get? civic-records { record-id: record-id })
)

;; Get department info
(define-read-only (get-department (department-id uint))
  (map-get? departments { department-id: department-id })
)

;; Get official info
(define-read-only (get-official (official principal))
  (map-get? authorized-officials { official: official })
)

;; Get record history entry
(define-read-only (get-record-history (record-id uint) (version uint))
  (map-get? record-history { record-id: record-id, version: version })
)

;; Get current record counter
(define-read-only (get-record-counter)
  (var-get record-counter)
)

;; Get total active records
(define-read-only (get-active-records-count)
  (var-get active-records-count)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

;; Check if contract is active
(define-read-only (is-contract-active)
  (var-get contract-active)
)

;; Get department stats
(define-read-only (get-department-stats (department-id uint))
  (map-get? department-stats { department-id: department-id })
)

;; read only functions
;;

;; private functions
;;

