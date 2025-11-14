;; Medical Equipment Registry Smart Contract
;; A blockchain-based system for tracking hospital equipment donations with verifiable NFT certificates

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-value (err u105))
(define-constant err-not-owner (err u106))
(define-constant err-already-verified (err u107))
(define-constant err-not-inspector (err u108))
(define-constant err-invalid-transfer (err u109))
(define-constant err-equipment-not-operational (err u110))

;; Equipment status types
(define-constant status-pending u1)
(define-constant status-verified u2)
(define-constant status-operational u3)
(define-constant status-maintenance u4)
(define-constant status-decommissioned u5)

;; Data Variables
(define-data-var equipment-id-nonce uint u0)
(define-data-var total-equipment-value uint u0)
(define-data-var total-donations uint u0)

;; Data Maps

;; Equipment registry with complete details
(define-map equipment-registry
  { equipment-id: uint }
  {
    equipment-name: (string-ascii 100),
    equipment-type: (string-ascii 50),
    serial-number: (string-ascii 100),
    manufacturer: (string-ascii 100),
    model: (string-ascii 100),
    equipment-value: uint,
    donor: principal,
    recipient: principal,
    status: uint,
    registration-block: uint,
    last-updated: uint,
    location: (string-ascii 200)
  }
)

;; NFT ownership mapping
(define-map equipment-ownership
  { equipment-id: uint }
  { owner: principal }
)

;; Verification records
(define-map verification-records
  { equipment-id: uint }
  {
    inspector: principal,
    verification-date: uint,
    condition-rating: uint,
    notes: (string-ascii 500),
    verified: bool
  }
)

;; Authorized inspectors
(define-map authorized-inspectors
  { inspector: principal }
  { 
    authorized: bool,
    authorization-date: uint,
    total-verifications: uint
  }
)

;; Transfer history for audit trail
(define-map transfer-history
  { equipment-id: uint, transfer-index: uint }
  {
    from: principal,
    to: principal,
    transfer-date: uint,
    reason: (string-ascii 200)
  }
)

;; Equipment transfer count for indexing
(define-map transfer-count
  { equipment-id: uint }
  { count: uint }
)

;; Facility equipment count
(define-map facility-equipment-count
  { facility: principal }
  { count: uint }
)

;; Donor statistics
(define-map donor-stats
  { donor: principal }
  {
    total-donations: uint,
    total-value: uint,
    last-donation-block: uint
  }
)

;; Private Functions

(define-private (increment-equipment-id)
  (let ((current-id (var-get equipment-id-nonce)))
    (var-set equipment-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (is-valid-status (status uint))
  (or
    (is-eq status status-pending)
    (is-eq status status-verified)
    (is-eq status status-operational)
    (is-eq status status-maintenance)
    (is-eq status status-decommissioned)
  )
)

(define-private (update-facility-count (facility principal) (delta int))
  (let (
    (current-count (default-to u0 (get count (map-get? facility-equipment-count { facility: facility }))))
    (new-count (if (> delta 0)
                  (+ current-count (to-uint delta))
                  (- current-count (to-uint (* delta -1)))))
  )
    (map-set facility-equipment-count
      { facility: facility }
      { count: new-count }
    )
  )
)

(define-private (record-transfer-event (equipment-id uint) (from principal) (to principal) (reason (string-ascii 200)) (block-height-value uint))
  (let (
    (current-count (default-to u0 (get count (map-get? transfer-count { equipment-id: equipment-id }))))
  )
    (map-set transfer-history
      { equipment-id: equipment-id, transfer-index: current-count }
      {
        from: from,
        to: to,
        transfer-date: block-height-value,
        reason: reason
      }
    )
    (map-set transfer-count
      { equipment-id: equipment-id }
      { count: (+ current-count u1) }
    )
  )
)

(define-private (update-donor-statistics (donor principal) (value uint) (block-height-value uint))
  (let (
    (current-stats (default-to 
      { total-donations: u0, total-value: u0, last-donation-block: u0 }
      (map-get? donor-stats { donor: donor })
    ))
  )
    (map-set donor-stats
      { donor: donor }
      {
        total-donations: (+ (get total-donations current-stats) u1),
        total-value: (+ (get total-value current-stats) value),
        last-donation-block: block-height-value
      }
    )
  )
)

;; Public Functions

;; Register new medical equipment with NFT certificate
(define-public (register-equipment
  (equipment-name (string-ascii 100))
  (equipment-type (string-ascii 50))
  (serial-number (string-ascii 100))
  (manufacturer (string-ascii 100))
  (model (string-ascii 100))
  (equipment-value uint)
  (recipient principal)
  (location (string-ascii 200))
)
  (let (
    (new-equipment-id (increment-equipment-id))
    (current-block stacks-block-height)
  )
    (asserts! (> equipment-value u0) err-invalid-value)
    (asserts! (> (len equipment-name) u0) err-invalid-value)
    (asserts! (> (len serial-number) u0) err-invalid-value)
    
    (map-set equipment-registry
      { equipment-id: new-equipment-id }
      {
        equipment-name: equipment-name,
        equipment-type: equipment-type,
        serial-number: serial-number,
        manufacturer: manufacturer,
        model: model,
        equipment-value: equipment-value,
        donor: tx-sender,
        recipient: recipient,
        status: status-pending,
        registration-block: current-block,
        last-updated: current-block,
        location: location
      }
    )
    
    (map-set equipment-ownership
      { equipment-id: new-equipment-id }
      { owner: recipient }
    )
    
    (update-facility-count recipient 1)
    (update-donor-statistics tx-sender equipment-value current-block)
    (var-set total-equipment-value (+ (var-get total-equipment-value) equipment-value))
    (var-set total-donations (+ (var-get total-donations) u1))
    
    (ok new-equipment-id)
  )
)

;; Transfer equipment ownership between facilities
(define-public (transfer-equipment
  (equipment-id uint)
  (new-owner principal)
  (reason (string-ascii 200))
)
  (let (
    (equipment (unwrap! (map-get? equipment-registry { equipment-id: equipment-id }) err-not-found))
    (ownership (unwrap! (map-get? equipment-ownership { equipment-id: equipment-id }) err-not-found))
    (current-owner (get owner ownership))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender current-owner) err-not-owner)
    (asserts! (not (is-eq current-owner new-owner)) err-invalid-transfer)
    (asserts! (is-eq (get status equipment) status-operational) err-equipment-not-operational)
    
    (map-set equipment-ownership
      { equipment-id: equipment-id }
      { owner: new-owner }
    )
    
    (map-set equipment-registry
      { equipment-id: equipment-id }
      (merge equipment { recipient: new-owner, last-updated: current-block })
    )
    
    (update-facility-count current-owner -1)
    (update-facility-count new-owner 1)
    (record-transfer-event equipment-id current-owner new-owner reason current-block)
    
    (ok true)
  )
)

;; Verify equipment condition by authorized inspector
(define-public (verify-equipment
  (equipment-id uint)
  (condition-rating uint)
  (notes (string-ascii 500))
)
  (let (
    (equipment (unwrap! (map-get? equipment-registry { equipment-id: equipment-id }) err-not-found))
    (inspector-auth (unwrap! (map-get? authorized-inspectors { inspector: tx-sender }) err-not-inspector))
    (current-block stacks-block-height)
  )
    (asserts! (get authorized inspector-auth) err-not-inspector)
    (asserts! (<= condition-rating u100) err-invalid-value)
    
    (map-set verification-records
      { equipment-id: equipment-id }
      {
        inspector: tx-sender,
        verification-date: current-block,
        condition-rating: condition-rating,
        notes: notes,
        verified: true
      }
    )
    
    (map-set equipment-registry
      { equipment-id: equipment-id }
      (merge equipment { 
        status: status-verified,
        last-updated: current-block
      })
    )
    
    (map-set authorized-inspectors
      { inspector: tx-sender }
      (merge inspector-auth { total-verifications: (+ (get total-verifications inspector-auth) u1) })
    )
    
    (ok true)
  )
)

;; Update equipment operational status
(define-public (update-equipment-status
  (equipment-id uint)
  (new-status uint)
)
  (let (
    (equipment (unwrap! (map-get? equipment-registry { equipment-id: equipment-id }) err-not-found))
    (ownership (unwrap! (map-get? equipment-ownership { equipment-id: equipment-id }) err-not-found))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender (get owner ownership)) err-not-owner)
    (asserts! (is-valid-status new-status) err-invalid-status)
    
    (map-set equipment-registry
      { equipment-id: equipment-id }
      (merge equipment { 
        status: new-status,
        last-updated: current-block
      })
    )
    
    (ok true)
  )
)

;; Authorize inspector for equipment verification
(define-public (approve-inspector (inspector principal))
  (let (
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set authorized-inspectors
      { inspector: inspector }
      {
        authorized: true,
        authorization-date: current-block,
        total-verifications: u0
      }
    )
    
    (ok true)
  )
)

;; Revoke inspector authorization
(define-public (revoke-inspector (inspector principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (let (
      (inspector-data (unwrap! (map-get? authorized-inspectors { inspector: inspector }) err-not-found))
    )
      (map-set authorized-inspectors
        { inspector: inspector }
        (merge inspector-data { authorized: false })
      )
      
      (ok true)
    )
  )
)

;; Update equipment location
(define-public (update-equipment-location
  (equipment-id uint)
  (new-location (string-ascii 200))
)
  (let (
    (equipment (unwrap! (map-get? equipment-registry { equipment-id: equipment-id }) err-not-found))
    (ownership (unwrap! (map-get? equipment-ownership { equipment-id: equipment-id }) err-not-found))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender (get owner ownership)) err-not-owner)
    
    (map-set equipment-registry
      { equipment-id: equipment-id }
      (merge equipment { 
        location: new-location,
        last-updated: current-block
      })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get complete equipment details
(define-read-only (get-equipment-details (equipment-id uint))
  (map-get? equipment-registry { equipment-id: equipment-id })
)

;; Get equipment NFT owner
(define-read-only (get-equipment-owner (equipment-id uint))
  (map-get? equipment-ownership { equipment-id: equipment-id })
)

;; Get verification status and details
(define-read-only (get-verification-status (equipment-id uint))
  (map-get? verification-records { equipment-id: equipment-id })
)

;; Check if address is authorized inspector
(define-read-only (is-authorized-inspector (inspector principal))
  (match (map-get? authorized-inspectors { inspector: inspector })
    inspector-data (get authorized inspector-data)
    false
  )
)

;; Get transfer history entry
(define-read-only (get-transfer-record (equipment-id uint) (transfer-index uint))
  (map-get? transfer-history { equipment-id: equipment-id, transfer-index: transfer-index })
)

;; Get total transfers for equipment
(define-read-only (get-transfer-count (equipment-id uint))
  (default-to u0 (get count (map-get? transfer-count { equipment-id: equipment-id })))
)

;; Get facility equipment count
(define-read-only (get-facility-equipment-count (facility principal))
  (default-to u0 (get count (map-get? facility-equipment-count { facility: facility })))
)

;; Get donor statistics
(define-read-only (get-donor-stats (donor principal))
  (map-get? donor-stats { donor: donor })
)

;; Get total equipment value in registry
(define-read-only (get-total-equipment-value)
  (var-get total-equipment-value)
)

;; Get total number of donations
(define-read-only (get-total-donations)
  (var-get total-donations)
)

;; Get current equipment ID nonce
(define-read-only (get-equipment-count)
  (var-get equipment-id-nonce)
)

;; Get inspector statistics
(define-read-only (get-inspector-stats (inspector principal))
  (map-get? authorized-inspectors { inspector: inspector })
)

;; Check equipment status
(define-read-only (is-equipment-operational (equipment-id uint))
  (match (map-get? equipment-registry { equipment-id: equipment-id })
    equipment (is-eq (get status equipment) status-operational)
    false
  )
)

;; Get equipment by serial number (for validation)
(define-read-only (get-equipment-value (equipment-id uint))
  (match (map-get? equipment-registry { equipment-id: equipment-id })
    equipment (some (get equipment-value equipment))
    none
  )
)

;; title: medical-equipment-registry
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

