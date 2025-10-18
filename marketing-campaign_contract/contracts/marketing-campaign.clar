;; title: marketing-campaign
;; version: 1.0.0
;; summary: IP registry for advertising campaign concepts and creative strategy ownership
;; description: This contract enables creators to register, manage, and license advertising
;; campaign concepts and creative strategies on the Stacks blockchain, providing immutable
;; proof of ownership and creation timestamp.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-parameters (err u104))
(define-constant err-not-licensed (err u105))

;; data vars
(define-data-var campaign-nonce uint u0)

;; data maps
;; Maps campaign ID to campaign details
(define-map campaigns
  { campaign-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    concept-hash: (buff 32),
    created-at: uint,
    updated-at: uint,
    is-active: bool
  }
)

;; Maps campaign ID to licensing terms
(define-map campaign-licenses
  { campaign-id: uint }
  {
    is-licensable: bool,
    license-fee: uint,
    exclusive: bool
  }
)

;; Maps licensee to campaign ID for tracking who has licenses
(define-map licensees
  { campaign-id: uint, licensee: principal }
  {
    granted-at: uint,
    expires-at: (optional uint),
    is-active: bool
  }
)

;; Maps creator to their campaigns for easy lookup
(define-map creator-campaigns
  { creator: principal, campaign-id: uint }
  { registered: bool }
)

;; public functions

;; Register a new advertising campaign concept
(define-public (register-campaign
    (title (string-ascii 100))
    (description (string-utf8 500))
    (concept-hash (buff 32))
    (is-licensable bool)
    (license-fee uint)
    (exclusive bool))
  (let
    (
      (campaign-id (+ (var-get campaign-nonce) u1))
      (current-block block-height)
    )
    ;; Validate inputs
    (asserts! (> (len title) u0) err-invalid-parameters)
    (asserts! (> (len description) u0) err-invalid-parameters)

    ;; Store campaign details
    (map-set campaigns
      { campaign-id: campaign-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        concept-hash: concept-hash,
        created-at: current-block,
        updated-at: current-block,
        is-active: true
      }
    )

    ;; Store licensing terms
    (map-set campaign-licenses
      { campaign-id: campaign-id }
      {
        is-licensable: is-licensable,
        license-fee: license-fee,
        exclusive: exclusive
      }
    )

    ;; Track creator's campaigns
    (map-set creator-campaigns
      { creator: tx-sender, campaign-id: campaign-id }
      { registered: true }
    )

    ;; Increment nonce
    (var-set campaign-nonce campaign-id)

    (ok campaign-id)
  )
)

;; Update campaign details (only by creator)
(define-public (update-campaign
    (campaign-id uint)
    (title (string-ascii 100))
    (description (string-utf8 500))
    (concept-hash (buff 32)))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    ;; Verify caller is the creator
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)
    (asserts! (get is-active campaign) err-not-found)

    ;; Validate inputs
    (asserts! (> (len title) u0) err-invalid-parameters)
    (asserts! (> (len description) u0) err-invalid-parameters)

    ;; Update campaign
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign {
        title: title,
        description: description,
        concept-hash: concept-hash,
        updated-at: block-height
      })
    )

    (ok true)
  )
)

;; Update licensing terms (only by creator)
(define-public (update-license-terms
    (campaign-id uint)
    (is-licensable bool)
    (license-fee uint)
    (exclusive bool))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (license (unwrap! (map-get? campaign-licenses { campaign-id: campaign-id }) err-not-found))
    )
    ;; Verify caller is the creator
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)
    (asserts! (get is-active campaign) err-not-found)

    ;; Update licensing terms
    (map-set campaign-licenses
      { campaign-id: campaign-id }
      {
        is-licensable: is-licensable,
        license-fee: license-fee,
        exclusive: exclusive
      }
    )

    (ok true)
  )
)

;; Acquire a license for a campaign
(define-public (acquire-license
    (campaign-id uint)
    (duration-blocks (optional uint)))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (license (unwrap! (map-get? campaign-licenses { campaign-id: campaign-id }) err-not-found))
      (creator (get creator campaign))
      (fee (get license-fee license))
    )
    ;; Verify campaign is active and licensable
    (asserts! (get is-active campaign) err-not-found)
    (asserts! (get is-licensable license) err-unauthorized)

    ;; Transfer license fee to creator if fee > 0
    (if (> fee u0)
      (try! (stx-transfer? fee tx-sender creator))
      true
    )

    ;; Grant license
    (map-set licensees
      { campaign-id: campaign-id, licensee: tx-sender }
      {
        granted-at: block-height,
        expires-at: duration-blocks,
        is-active: true
      }
    )

    (ok true)
  )
)

;; Revoke a license (only by campaign creator)
(define-public (revoke-license
    (campaign-id uint)
    (licensee principal))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (license-info (unwrap! (map-get? licensees { campaign-id: campaign-id, licensee: licensee }) err-not-found))
    )
    ;; Verify caller is the creator
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)

    ;; Revoke license
    (map-set licensees
      { campaign-id: campaign-id, licensee: licensee }
      (merge license-info { is-active: false })
    )

    (ok true)
  )
)

;; Deactivate a campaign (only by creator)
(define-public (deactivate-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    ;; Verify caller is the creator
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)
    (asserts! (get is-active campaign) err-not-found)

    ;; Deactivate campaign
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign {
        is-active: false,
        updated-at: block-height
      })
    )

    (ok true)
  )
)

;; Reactivate a campaign (only by creator)
(define-public (reactivate-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    ;; Verify caller is the creator
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)
    (asserts! (not (get is-active campaign)) err-invalid-parameters)

    ;; Reactivate campaign
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign {
        is-active: true,
        updated-at: block-height
      })
    )

    (ok true)
  )
)

;; read only functions

;; Get campaign details
(define-read-only (get-campaign (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

;; Get campaign license terms
(define-read-only (get-license-terms (campaign-id uint))
  (map-get? campaign-licenses { campaign-id: campaign-id })
)

;; Get licensee information
(define-read-only (get-licensee-info (campaign-id uint) (licensee principal))
  (map-get? licensees { campaign-id: campaign-id, licensee: licensee })
)

;; Check if a principal has an active license for a campaign
(define-read-only (has-active-license (campaign-id uint) (licensee principal))
  (match (map-get? licensees { campaign-id: campaign-id, licensee: licensee })
    license-info
      (and
        (get is-active license-info)
        (match (get expires-at license-info)
          expiry (>= expiry block-height)
          true
        )
      )
    false
  )
)

;; Check if creator has registered a campaign
(define-read-only (is-creator-campaign (creator principal) (campaign-id uint))
  (default-to false (get registered (map-get? creator-campaigns { creator: creator, campaign-id: campaign-id })))
)

;; Get total number of campaigns registered
(define-read-only (get-campaign-count)
  (ok (var-get campaign-nonce))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)
