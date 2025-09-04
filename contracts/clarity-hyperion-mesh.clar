;; hyperion-mesh-protocol

;; Core system administrator principal
(define-constant NEXUS-ADMIN tx-sender)

;; System error response definitions
(define-constant ERROR-NODE-EXISTS (err u502))
(define-constant ERROR-INVALID-FORMAT (err u503))
(define-constant ERROR-ACCESS-DENIED (err u500))
(define-constant ERROR-NODE-NOT-FOUND (err u501))
(define-constant ERROR-RESTRICTED-ACTION (err u504))

;; Node interaction tracking system
(define-map quantum-node-interactions
  { node-id: uint }
  {
    last-ping: uint,
    ping-count: uint,
    recent-operation: (string-ascii 50)
  }
)

;; Global registry size counter
(define-data-var nexus-node-count uint u0)

;; Registry access control matrix
(define-map nexus-access-control
  { node-id: uint, accessor-principal: principal }
  { access-authorized: bool }
)

;; Primary node information repository
(define-map quantum-node-registry
  { node-id: uint }
  {
    display-name: (string-ascii 50),
    owner-principal: principal,
    creation-block: uint,
    description-text: (string-ascii 160),
    classification-tags: (list 5 (string-ascii 30))
  }
)

;; Tag format validation helper
(define-private (is-valid-tag (tag-value (string-ascii 30)))
  (and
    (> (len tag-value) u0)
    (< (len tag-value) u31)
  )
)

;; Complete tag list validation
(define-private (validate-tag-collection (tag-list (list 5 (string-ascii 30))))
  (and
    (> (len tag-list) u0)
    (<= (len tag-list) u5)
    (is-eq (len (filter is-valid-tag tag-list)) (len tag-list))
  )
)

;; Node existence verification
(define-private (node-exists-check (target-node-id uint))
  (is-some (map-get? quantum-node-registry { node-id: target-node-id }))
)

;; Ownership verification mechanism
(define-private (confirm-node-ownership (target-node-id uint) (claiming-principal principal))
  (match (map-get? quantum-node-registry { node-id: target-node-id })
    node-record (is-eq (get owner-principal node-record) claiming-principal)
    false
  )
)

;; Primary node registration function
(define-public (register-quantum-node
    (display-name (string-ascii 50)) 
    (description-text (string-ascii 160)) 
    (classification-tags (list 5 (string-ascii 30))))
  (let
    (
      (assigned-node-id (+ (var-get nexus-node-count) u1))
    )
    ;; Input parameter validation suite
    (asserts! (and (> (len display-name) u0) (< (len display-name) u51)) ERROR-INVALID-FORMAT)
    (asserts! (and (> (len description-text) u0) (< (len description-text) u161)) ERROR-INVALID-FORMAT)
    (asserts! (validate-tag-collection classification-tags) ERROR-INVALID-FORMAT)

    ;; Node record creation in registry
    (map-insert quantum-node-registry
      { node-id: assigned-node-id }
      {
        display-name: display-name,
        owner-principal: tx-sender,
        creation-block: block-height,
        description-text: description-text,
        classification-tags: classification-tags
      }
    )

    ;; Default access control setup
    (map-insert nexus-access-control
      { node-id: assigned-node-id, accessor-principal: tx-sender }
      { access-authorized: true }
    )

    ;; Registry counter increment
    (var-set nexus-node-count assigned-node-id)
    (ok assigned-node-id)
  )
)

;; Node ping activity recorder
(define-public (log-node-ping (target-node-id uint))
  (let
    (
      (current-metrics (default-to 
        { last-ping: u0, ping-count: u0, recent-operation: "None" }
        (map-get? quantum-node-interactions { node-id: target-node-id })))
    )
    (asserts! (node-exists-check target-node-id) ERROR-NODE-NOT-FOUND)
    (map-set quantum-node-interactions
      { node-id: target-node-id }
      {
        last-ping: block-height,
        ping-count: (+ (get ping-count current-metrics) u1),
        recent-operation: "ping"
      }
    )
    (ok true)
  )
)

;; Node classification tags modification
(define-public (update-node-tags (target-node-id uint) (new-classification-tags (list 5 (string-ascii 30))))
  (let
    (
      (node-record (unwrap! (map-get? quantum-node-registry { node-id: target-node-id }) ERROR-NODE-NOT-FOUND))
    )
    ;; Authorization and validation checks
    (asserts! (node-exists-check target-node-id) ERROR-NODE-NOT-FOUND)
    (asserts! (is-eq (get owner-principal node-record) tx-sender) ERROR-RESTRICTED-ACTION)
    (asserts! (validate-tag-collection new-classification-tags) ERROR-INVALID-FORMAT)

    ;; Tag update execution
    (map-set quantum-node-registry
      { node-id: target-node-id }
      (merge node-record { classification-tags: new-classification-tags })
    )
    (ok true)
  )
)

;; Secondary node enrollment pathway
(define-public (enroll-nexus-participant 
    (display-name (string-ascii 50)) 
    (description-text (string-ascii 160)) 
    (classification-tags (list 5 (string-ascii 30))))
  (let
    (
      (new-participant-id (+ (var-get nexus-node-count) u1))
    )
    ;; Parameter validation protocol
    (asserts! (and (> (len display-name) u0) (< (len display-name) u51)) ERROR-INVALID-FORMAT)
    (asserts! (and (> (len description-text) u0) (< (len description-text) u161)) ERROR-INVALID-FORMAT)
    (asserts! (validate-tag-collection classification-tags) ERROR-INVALID-FORMAT)

    ;; Participant record establishment
    (map-insert quantum-node-registry
      { node-id: new-participant-id }
      {
        display-name: display-name,
        owner-principal: tx-sender,
        creation-block: block-height,
        description-text: description-text,
        classification-tags: classification-tags
      }
    )

    ;; Access permissions initialization
    (map-insert nexus-access-control
      { node-id: new-participant-id, accessor-principal: tx-sender }
      { access-authorized: true }
    )

    ;; System counter advancement
    (var-set nexus-node-count new-participant-id)
    (ok new-participant-id)
  )
)

;; Node display name modification
(define-public (change-node-display-name (target-node-id uint) (updated-display-name (string-ascii 50)))
  (let
    (
      (node-record (unwrap! (map-get? quantum-node-registry { node-id: target-node-id }) ERROR-NODE-NOT-FOUND))
    )
    ;; Ownership verification protocol
    (asserts! (node-exists-check target-node-id) ERROR-NODE-NOT-FOUND)
    (asserts! (is-eq (get owner-principal node-record) tx-sender) ERROR-RESTRICTED-ACTION)

    ;; Display name update execution
    (map-set quantum-node-registry
      { node-id: target-node-id }
      (merge node-record { display-name: updated-display-name })
    )
    (ok true)
  )
)

;; Rapid tag classification update mechanism
(define-public (swift-tag-refresh (target-node-id uint) (refreshed-tags (list 5 (string-ascii 30))))
  (begin
    (asserts! (node-exists-check target-node-id) ERROR-NODE-NOT-FOUND)
    (asserts! (validate-tag-collection refreshed-tags) ERROR-INVALID-FORMAT)
    (map-set quantum-node-registry
      { node-id: target-node-id }
      (merge (unwrap! (map-get? quantum-node-registry { node-id: target-node-id }) ERROR-NODE-NOT-FOUND) 
             { classification-tags: refreshed-tags })
    )
    (ok "Node classification tags successfully updated")
  )
)

;; Privacy enforcement for node access
(define-public (secure-node-access (target-node-id uint) (requesting-principal principal))
  (let
    (
      (node-record (unwrap! (map-get? quantum-node-registry { node-id: target-node-id }) ERROR-NODE-NOT-FOUND))
    )
    ;; Access authorization verification
    (asserts! (is-eq (get owner-principal node-record) requesting-principal) ERROR-RESTRICTED-ACTION)
    (ok true)
  )
)

;; Comprehensive node profile update system
(define-public (execute-complete-node-update (target-node-id uint) (updated-display-name (string-ascii 50)) 
                                          (updated-description-text (string-ascii 160)) (updated-classification-tags (list 5 (string-ascii 30))))
  (let
    (
      (node-record (unwrap! (map-get? quantum-node-registry { node-id: target-node-id }) ERROR-NODE-NOT-FOUND))
    )
    ;; Comprehensive validation and authorization
    (asserts! (node-exists-check target-node-id) ERROR-NODE-NOT-FOUND)
    (asserts! (is-eq (get owner-principal node-record) tx-sender) ERROR-RESTRICTED-ACTION)
    (asserts! (> (len updated-display-name) u0) ERROR-INVALID-FORMAT)
    (asserts! (< (len updated-display-name) u51) ERROR-INVALID-FORMAT)
    (asserts! (validate-tag-collection updated-classification-tags) ERROR-INVALID-FORMAT)

    ;; Complete profile update execution
    (map-set quantum-node-registry
      { node-id: target-node-id }
      (merge node-record { 
        display-name: updated-display-name, 
        description-text: updated-description-text, 
        classification-tags: updated-classification-tags 
      })
    )
    (ok true)
  )
)

;; Node ownership verification service
(define-public (verify-ownership-claim (target-node-id uint) (claimant-principal principal))
  (let
    (
      (node-record (unwrap! (map-get? quantum-node-registry { node-id: target-node-id }) ERROR-NODE-NOT-FOUND))
    )
    (ok (is-eq claimant-principal (get owner-principal node-record)))
  )
)

