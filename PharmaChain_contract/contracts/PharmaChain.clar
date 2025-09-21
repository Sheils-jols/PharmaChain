
;; title: PharmaChain
;; version: 1.0.0
;; summary: Supply chain tracking smart contract for pharmaceutical drug authentication and anti-counterfeiting
;; description: This contract enables secure tracking of pharmaceutical drugs through the supply chain,
;;              from manufacturer to end consumer, ensuring authenticity and preventing counterfeiting.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-stage (err u104))
(define-constant err-drug-expired (err u105))

;; Supply chain stages
(define-constant stage-manufactured u1)
(define-constant stage-distributed u2)
(define-constant stage-pharmacy u3)
(define-constant stage-dispensed u4)

;; data vars
;;
(define-data-var next-drug-id uint u1)

;; data maps
;;

;; Drug registry - stores basic drug information
(define-map drugs
  { drug-id: uint }
  {
    name: (string-ascii 100),
    manufacturer: principal,
    batch-number: (string-ascii 50),
    manufacturing-date: uint,
    expiry-date: uint,
    dosage: (string-ascii 50),
    active-ingredients: (string-ascii 200),
    created-at: uint,
    is-active: bool
  }
)

;; Supply chain tracking - tracks movement through supply chain
(define-map supply-chain
  { drug-id: uint }
  {
    current-stage: uint,
    current-holder: principal,
    manufacturer: principal,
    distributor: (optional principal),
    pharmacy: (optional principal),
    last-updated: uint
  }
)

;; Stage history - maintains audit trail of all stage changes
(define-map stage-history
  { drug-id: uint, stage: uint }
  {
    holder: principal,
    timestamp: uint,
    location: (optional (string-ascii 100)),
    notes: (optional (string-ascii 200))
  }
)

;; Authorized entities - controls who can perform operations at each stage
(define-map authorized-entities
  { entity: principal }
  {
    entity-type: uint, ;; 1=manufacturer, 2=distributor, 3=pharmacy
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    is-active: bool,
    authorized-by: principal,
    authorized-at: uint
  }
)

;; public functions
;;

;; Authorize an entity to participate in the supply chain
(define-public (authorize-entity (entity principal) (entity-type uint) (name (string-ascii 100)) (license-number (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= entity-type u1) (<= entity-type u3)) (err u106))
    (map-set authorized-entities
      { entity: entity }
      {
        entity-type: entity-type,
        name: name,
        license-number: license-number,
        is-active: true,
        authorized-by: tx-sender,
        authorized-at: block-height
      }
    )
    (ok true)
  )
)

;; Revoke authorization for an entity
(define-public (revoke-entity-authorization (entity principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? authorized-entities { entity: entity })
      auth-data (begin
        (map-set authorized-entities
          { entity: entity }
          (merge auth-data { is-active: false })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Register a new drug (manufacturer only)
(define-public (register-drug
  (name (string-ascii 100))
  (batch-number (string-ascii 50))
  (manufacturing-date uint)
  (expiry-date uint)
  (dosage (string-ascii 50))
  (active-ingredients (string-ascii 200))
)
  (let
    (
      (drug-id (var-get next-drug-id))
      (manufacturer tx-sender)
    )
    ;; Check if sender is authorized manufacturer
    (asserts! (is-authorized-entity manufacturer u1) err-unauthorized)

    ;; Validate dates
    (asserts! (> expiry-date manufacturing-date) (err u107))
    (asserts! (>= manufacturing-date block-height) (err u108))

    ;; Register the drug
    (map-set drugs
      { drug-id: drug-id }
      {
        name: name,
        manufacturer: manufacturer,
        batch-number: batch-number,
        manufacturing-date: manufacturing-date,
        expiry-date: expiry-date,
        dosage: dosage,
        active-ingredients: active-ingredients,
        created-at: block-height,
        is-active: true
      }
    )

    ;; Initialize supply chain tracking
    (map-set supply-chain
      { drug-id: drug-id }
      {
        current-stage: stage-manufactured,
        current-holder: manufacturer,
        manufacturer: manufacturer,
        distributor: none,
        pharmacy: none,
        last-updated: block-height
      }
    )

    ;; Record initial stage in history
    (map-set stage-history
      { drug-id: drug-id, stage: stage-manufactured }
      {
        holder: manufacturer,
        timestamp: block-height,
        location: none,
        notes: none
      }
    )

    ;; Increment drug ID counter
    (var-set next-drug-id (+ drug-id u1))

    (ok drug-id)
  )
)

;; Transfer drug to distributor
(define-public (transfer-to-distributor (drug-id uint) (distributor principal) (location (optional (string-ascii 100))) (notes (optional (string-ascii 200))))
  (let
    (
      (supply-data (unwrap! (map-get? supply-chain { drug-id: drug-id }) err-not-found))
      (current-holder (get current-holder supply-data))
    )
    ;; Verify sender is current holder and authorized
    (asserts! (is-eq tx-sender current-holder) err-unauthorized)
    (asserts! (is-eq (get current-stage supply-data) stage-manufactured) err-invalid-stage)
    (asserts! (is-authorized-entity distributor u2) err-unauthorized)
    (asserts! (not (is-drug-expired drug-id)) err-drug-expired)

    ;; Update supply chain
    (map-set supply-chain
      { drug-id: drug-id }
      (merge supply-data {
        current-stage: stage-distributed,
        current-holder: distributor,
        distributor: (some distributor),
        last-updated: block-height
      })
    )

    ;; Record stage change in history
    (map-set stage-history
      { drug-id: drug-id, stage: stage-distributed }
      {
        holder: distributor,
        timestamp: block-height,
        location: location,
        notes: notes
      }
    )

    (ok true)
  )
)

;; Transfer drug to pharmacy
(define-public (transfer-to-pharmacy (drug-id uint) (pharmacy principal) (location (optional (string-ascii 100))) (notes (optional (string-ascii 200))))
  (let
    (
      (supply-data (unwrap! (map-get? supply-chain { drug-id: drug-id }) err-not-found))
      (current-holder (get current-holder supply-data))
    )
    ;; Verify sender is current holder and authorized
    (asserts! (is-eq tx-sender current-holder) err-unauthorized)
    (asserts! (is-eq (get current-stage supply-data) stage-distributed) err-invalid-stage)
    (asserts! (is-authorized-entity pharmacy u3) err-unauthorized)
    (asserts! (not (is-drug-expired drug-id)) err-drug-expired)

    ;; Update supply chain
    (map-set supply-chain
      { drug-id: drug-id }
      (merge supply-data {
        current-stage: stage-pharmacy,
        current-holder: pharmacy,
        pharmacy: (some pharmacy),
        last-updated: block-height
      })
    )

    ;; Record stage change in history
    (map-set stage-history
      { drug-id: drug-id, stage: stage-pharmacy }
      {
        holder: pharmacy,
        timestamp: block-height,
        location: location,
        notes: notes
      }
    )

    (ok true)
  )
)

;; Dispense drug to patient (pharmacy only)
(define-public (dispense-drug (drug-id uint) (patient principal) (prescription-id (string-ascii 50)) (notes (optional (string-ascii 200))))
  (let
    (
      (supply-data (unwrap! (map-get? supply-chain { drug-id: drug-id }) err-not-found))
      (current-holder (get current-holder supply-data))
    )
    ;; Verify sender is current holder (pharmacy) and authorized
    (asserts! (is-eq tx-sender current-holder) err-unauthorized)
    (asserts! (is-eq (get current-stage supply-data) stage-pharmacy) err-invalid-stage)
    (asserts! (not (is-drug-expired drug-id)) err-drug-expired)

    ;; Update supply chain
    (map-set supply-chain
      { drug-id: drug-id }
      (merge supply-data {
        current-stage: stage-dispensed,
        current-holder: patient,
        last-updated: block-height
      })
    )

    ;; Record dispensing in history
    (map-set stage-history
      { drug-id: drug-id, stage: stage-dispensed }
      {
        holder: patient,
        timestamp: block-height,
        location: none,
        notes: notes
      }
    )

    (ok true)
  )
)

;; Deactivate a drug (contract owner only)
(define-public (deactivate-drug (drug-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? drugs { drug-id: drug-id })
      drug-data (begin
        (map-set drugs
          { drug-id: drug-id }
          (merge drug-data { is-active: false })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; read only functions
;;

;; Get drug information
(define-read-only (get-drug-info (drug-id uint))
  (map-get? drugs { drug-id: drug-id })
)

;; Get supply chain status
(define-read-only (get-supply-chain-status (drug-id uint))
  (map-get? supply-chain { drug-id: drug-id })
)

;; Get stage history for a specific stage
(define-read-only (get-stage-history (drug-id uint) (stage uint))
  (map-get? stage-history { drug-id: drug-id, stage: stage })
)

;; Get entity authorization status
(define-read-only (get-entity-authorization (entity principal))
  (map-get? authorized-entities { entity: entity })
)

;; Check if entity is authorized for specific type
(define-read-only (is-authorized-entity (entity principal) (entity-type uint))
  (match (map-get? authorized-entities { entity: entity })
    auth-data (and
      (get is-active auth-data)
      (is-eq (get entity-type auth-data) entity-type)
    )
    false
  )
)

;; Check if drug is expired
(define-read-only (is-drug-expired (drug-id uint))
  (match (map-get? drugs { drug-id: drug-id })
    drug-data (>= block-height (get expiry-date drug-data))
    true
  )
)

;; Verify drug authenticity - comprehensive check
(define-read-only (verify-drug-authenticity (drug-id uint))
  (match (map-get? drugs { drug-id: drug-id })
    drug-data
    (let
      (
        (supply-data (map-get? supply-chain { drug-id: drug-id }))
        (is-active (get is-active drug-data))
        (is-expired (>= block-height (get expiry-date drug-data)))
      )
      {
        exists: true,
        is-active: is-active,
        is-expired: is-expired,
        is-authentic: (and is-active (not is-expired)),
        drug-info: (some drug-data),
        supply-info: supply-data
      }
    )
    {
      exists: false,
      is-active: false,
      is-expired: true,
      is-authentic: false,
      drug-info: none,
      supply-info: none
    }
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  contract-owner
)

;; Get next drug ID
(define-read-only (get-next-drug-id)
  (var-get next-drug-id)
)

;; private functions
;;

;; Helper function to check if a principal is the contract owner
(define-private (is-contract-owner (caller principal))
  (is-eq caller contract-owner)
)
