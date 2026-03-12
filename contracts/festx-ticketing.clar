;; FestX - Blockchain Festival Ticketing System
;; Prevents counterfeit tickets through immutable on-chain verification

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-EVENT-NOT-FOUND (err u101))
(define-constant ERR-TICKET-NOT-FOUND (err u102))
(define-constant ERR-SOLD-OUT (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-ALREADY-VALIDATED (err u105))
(define-constant ERR-NOT-TICKET-OWNER (err u106))
(define-constant ERR-TRANSFERS-DISABLED (err u107))
(define-constant ERR-ALREADY-EXISTS (err u108))
(define-constant ERR-INVALID-PRICE (err u109))
(define-constant ERR-REFUND-NOT-ALLOWED (err u110))
(define-constant ERR-EVENT-PASSED (err u111))
(define-constant ERR-INVALID-PARAMETERS (err u112))

;; Data Variables
(define-data-var event-counter uint u0)
(define-data-var ticket-counter uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% represented as 250/10000

;; Data Maps

;; Event storage with comprehensive details
(define-map events
  { event-id: uint }
  {
    name: (string-ascii 100),
    organizer: principal,
    total-capacity: uint,
    tickets-sold: uint,
    ticket-price: uint,
    event-date: uint,
    transfers-enabled: bool,
    refunds-enabled: bool,
    max-resale-price: uint,
    is-active: bool,
    created-at: uint
  }
)

;; Ticket information and status tracking
(define-map tickets
  { ticket-id: uint }
  {
    event-id: uint,
    owner: principal,
    purchase-price: uint,
    is-validated: bool,
    validation-timestamp: (optional uint),
    minted-at: uint,
    transfer-count: uint
  }
)

;; Organizer permissions management
(define-map organizers
  { address: principal }
  { is-authorized: bool }
)

;; Event organizer relationship
(define-map event-organizers
  { event-id: uint, organizer: principal }
  { authorized: bool }
)

;; Ticket ownership index for quick lookups
(define-map ticket-ownership
  { ticket-id: uint }
  { owner: principal }
)

;; User ticket balance per event
(define-map user-event-tickets
  { owner: principal, event-id: uint }
  { count: uint }
)

;; Refund eligibility tracking
(define-map refund-requests
  { ticket-id: uint }
  { 
    requester: principal,
    requested-at: uint,
    status: (string-ascii 20)
  }
)

;; Revenue tracking per event
(define-map event-revenue
  { event-id: uint }
  { 
    primary-sales: uint,
    secondary-sales: uint,
    platform-fees: uint
  }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if caller is authorized organizer
(define-private (is-organizer (address principal))
  (default-to false (get is-authorized (map-get? organizers { address: address })))
)

;; Check if caller is organizer for specific event
(define-private (is-event-organizer (event-id uint) (address principal))
  (default-to false (get authorized (map-get? event-organizers { event-id: event-id, organizer: address })))
)

;; Validate event exists
(define-private (event-exists (event-id uint))
  (is-some (map-get? events { event-id: event-id }))
)

;; Validate ticket exists
(define-private (ticket-exists (ticket-id uint))
  (is-some (map-get? tickets { ticket-id: ticket-id }))
)

;; Calculate platform fee
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u10000)
)

;; Get current block height as timestamp proxy
(define-private (get-current-time)
  stacks-block-height
)

;; Public Functions - Administrative

;; Initialize contract owner as organizer
(map-set organizers { address: CONTRACT-OWNER } { is-authorized: true })

;; Add authorized event organizer
(define-public (add-organizer (new-organizer principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (ok (map-set organizers { address: new-organizer } { is-authorized: true }))
  )
)

;; Remove organizer authorization
(define-public (remove-organizer (organizer-address principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (ok (map-set organizers { address: organizer-address } { is-authorized: false }))
  )
)

;; Create a new festival event
(define-public (create-event 
    (name (string-ascii 100))
    (capacity uint)
    (price uint)
    (event-date uint)
    (max-resale uint))
  (let
    (
      (new-event-id (+ (var-get event-counter) u1))
      (caller tx-sender)
    )
    (asserts! (is-organizer caller) ERR-NOT-AUTHORIZED)
    (asserts! (> capacity u0) ERR-INVALID-PARAMETERS)
    (asserts! (> price u0) ERR-INVALID-PARAMETERS)
    (asserts! (>= max-resale price) ERR-INVALID-PARAMETERS)
    
    (map-set events
      { event-id: new-event-id }
      {
        name: name,
        organizer: caller,
        total-capacity: capacity,
        tickets-sold: u0,
        ticket-price: price,
        event-date: event-date,
        transfers-enabled: true,
        refunds-enabled: true,
        max-resale-price: max-resale,
        is-active: true,
        created-at: (get-current-time)
      }
    )
    
    (map-set event-organizers
      { event-id: new-event-id, organizer: caller }
      { authorized: true }
    )
    
    (map-set event-revenue
      { event-id: new-event-id }
      { primary-sales: u0, secondary-sales: u0, platform-fees: u0 }
    )
    
    (var-set event-counter new-event-id)
    (ok new-event-id)
  )
)

;; Toggle transfer capability for an event
(define-public (toggle-transfers (event-id uint) (enabled bool))
  (let
    (
      (event (unwrap! (map-get? events { event-id: event-id }) ERR-EVENT-NOT-FOUND))
    )
    (asserts! (is-event-organizer event-id tx-sender) ERR-NOT-AUTHORIZED)
    (ok (map-set events
      { event-id: event-id }
      (merge event { transfers-enabled: enabled })
    ))
  )
)

;; Toggle refund capability for an event
(define-public (toggle-refunds (event-id uint) (enabled bool))
  (let
    (
      (event (unwrap! (map-get? events { event-id: event-id }) ERR-EVENT-NOT-FOUND))
    )
    (asserts! (is-event-organizer event-id tx-sender) ERR-NOT-AUTHORIZED)
    (ok (map-set events
      { event-id: event-id }
      (merge event { refunds-enabled: enabled })
    ))
  )
)

;; Update event active status
(define-public (set-event-status (event-id uint) (active bool))
  (let
    (
      (event (unwrap! (map-get? events { event-id: event-id }) ERR-EVENT-NOT-FOUND))
    )
    (asserts! (is-event-organizer event-id tx-sender) ERR-NOT-AUTHORIZED)
    (ok (map-set events
      { event-id: event-id }
      (merge event { is-active: active })
    ))
  )
)

;; Public Functions - Ticket Operations

;; Mint (purchase) a new ticket
(define-public (mint-ticket (event-id uint))
  (let
    (
      (event (unwrap! (map-get? events { event-id: event-id }) ERR-EVENT-NOT-FOUND))
      (new-ticket-id (+ (var-get ticket-counter) u1))
      (ticket-price (get ticket-price event))
      (platform-fee (calculate-platform-fee ticket-price))
      (organizer-payment (- ticket-price platform-fee))
      (current-sold (get tickets-sold event))
      (user-ticket-count (default-to u0 (get count (map-get? user-event-tickets { owner: tx-sender, event-id: event-id }))))
      (revenue (unwrap! (map-get? event-revenue { event-id: event-id }) ERR-EVENT-NOT-FOUND))
    )
    (asserts! (get is-active event) ERR-NOT-AUTHORIZED)
    (asserts! (< current-sold (get total-capacity event)) ERR-SOLD-OUT)
    
    ;; Transfer payment to organizer
    (try! (stx-transfer? organizer-payment tx-sender (get organizer event)))
    
    ;; Transfer platform fee to contract
    (try! (stx-transfer? platform-fee tx-sender CONTRACT-OWNER))
    
    ;; Create ticket
    (map-set tickets
      { ticket-id: new-ticket-id }
      {
        event-id: event-id,
        owner: tx-sender,
        purchase-price: ticket-price,
        is-validated: false,
        validation-timestamp: none,
        minted-at: (get-current-time),
        transfer-count: u0
      }
    )
    
    ;; Update ownership index
    (map-set ticket-ownership
      { ticket-id: new-ticket-id }
      { owner: tx-sender }
    )
    
    ;; Update user ticket count
    (map-set user-event-tickets
      { owner: tx-sender, event-id: event-id }
      { count: (+ user-ticket-count u1) }
    )
    
    ;; Update event sold count
    (map-set events
      { event-id: event-id }
      (merge event { tickets-sold: (+ current-sold u1) })
    )
    
    ;; Update revenue tracking
    (map-set event-revenue
      { event-id: event-id }
      (merge revenue { 
        primary-sales: (+ (get primary-sales revenue) organizer-payment),
        platform-fees: (+ (get platform-fees revenue) platform-fee)
      })
    )
    
    (var-set ticket-counter new-ticket-id)
    (ok new-ticket-id)
  )
)

;; Transfer ticket to another user
(define-public (transfer-ticket (ticket-id uint) (recipient principal))
  (let
    (
      (ticket (unwrap! (map-get? tickets { ticket-id: ticket-id }) ERR-TICKET-NOT-FOUND))
      (event (unwrap! (map-get? events { event-id: (get event-id ticket) }) ERR-EVENT-NOT-FOUND))
      (current-owner (get owner ticket))
      (sender-count (default-to u0 (get count (map-get? user-event-tickets { owner: tx-sender, event-id: (get event-id ticket) }))))
      (recipient-count (default-to u0 (get count (map-get? user-event-tickets { owner: recipient, event-id: (get event-id ticket) }))))
    )
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-TICKET-OWNER)
    (asserts! (not (get is-validated ticket)) ERR-ALREADY-VALIDATED)
    (asserts! (get transfers-enabled event) ERR-TRANSFERS-DISABLED)
    
    ;; Update ticket ownership
    (map-set tickets
      { ticket-id: ticket-id }
      (merge ticket { 
        owner: recipient,
        transfer-count: (+ (get transfer-count ticket) u1)
      })
    )
    
    ;; Update ownership index
    (map-set ticket-ownership
      { ticket-id: ticket-id }
      { owner: recipient }
    )
    
    ;; Update sender ticket count
    (map-set user-event-tickets
      { owner: tx-sender, event-id: (get event-id ticket) }
      { count: (- sender-count u1) }
    )
    
    ;; Update recipient ticket count
    (map-set user-event-tickets
      { owner: recipient, event-id: (get event-id ticket) }
      { count: (+ recipient-count u1) }
    )
    
    (ok true)
  )
)

;; Validate ticket at event entrance
(define-public (validate-ticket (ticket-id uint))
  (let
    (
      (ticket (unwrap! (map-get? tickets { ticket-id: ticket-id }) ERR-TICKET-NOT-FOUND))
      (event (unwrap! (map-get? events { event-id: (get event-id ticket) }) ERR-EVENT-NOT-FOUND))
    )
    (asserts! (is-event-organizer (get event-id ticket) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-validated ticket)) ERR-ALREADY-VALIDATED)
    
    (ok (map-set tickets
      { ticket-id: ticket-id }
      (merge ticket { 
        is-validated: true,
        validation-timestamp: (some (get-current-time))
      })
    ))
  )
)

;; Request refund for ticket
(define-public (request-refund (ticket-id uint))
  (let
    (
      (ticket (unwrap! (map-get? tickets { ticket-id: ticket-id }) ERR-TICKET-NOT-FOUND))
      (event (unwrap! (map-get? events { event-id: (get event-id ticket) }) ERR-EVENT-NOT-FOUND))
      (refund-amount (get purchase-price ticket))
    )
    (asserts! (is-eq tx-sender (get owner ticket)) ERR-NOT-TICKET-OWNER)
    (asserts! (not (get is-validated ticket)) ERR-ALREADY-VALIDATED)
    (asserts! (get refunds-enabled event) ERR-REFUND-NOT-ALLOWED)
    
    ;; Process refund
    (try! (as-contract (stx-transfer? refund-amount CONTRACT-OWNER tx-sender)))
    
    ;; Mark ticket as refunded by removing ownership
    (map-delete tickets { ticket-id: ticket-id })
    (map-delete ticket-ownership { ticket-id: ticket-id })
    
    ;; Update sold count
    (map-set events
      { event-id: (get event-id ticket) }
      (merge event { tickets-sold: (- (get tickets-sold event) u1) })
    )
    
    (ok refund-amount)
  )
)

;; Read-only Functions

;; Get event details
(define-read-only (get-event-details (event-id uint))
  (map-get? events { event-id: event-id })
)

;; Get ticket information
(define-read-only (get-ticket-info (ticket-id uint))
  (map-get? tickets { ticket-id: ticket-id })
)

;; Check if address owns specific ticket
(define-read-only (check-ownership (ticket-id uint) (address principal))
  (match (map-get? ticket-ownership { ticket-id: ticket-id })
    ownership (is-eq (get owner ownership) address)
    false
  )
)

;; Get available tickets for event
(define-read-only (get-available-tickets (event-id uint))
  (match (map-get? events { event-id: event-id })
    event (ok (- (get total-capacity event) (get tickets-sold event)))
    ERR-EVENT-NOT-FOUND
  )
)

;; Get user's ticket count for event
(define-read-only (get-user-ticket-count (owner principal) (event-id uint))
  (default-to u0 (get count (map-get? user-event-tickets { owner: owner, event-id: event-id })))
)

;; Get event revenue statistics
(define-read-only (get-event-revenue (event-id uint))
  (map-get? event-revenue { event-id: event-id })
)

;; Check if user is authorized organizer
(define-read-only (is-authorized-organizer (address principal))
  (is-organizer address)
)

;; Get total events created
(define-read-only (get-total-events)
  (ok (var-get event-counter))
)

;; Get total tickets minted
(define-read-only (get-total-tickets)
  (ok (var-get ticket-counter))
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-percentage))
)

;; Verify ticket authenticity and status
(define-read-only (verify-ticket (ticket-id uint))
  (match (map-get? tickets { ticket-id: ticket-id })
    ticket (ok {
      exists: true,
      owner: (get owner ticket),
      event-id: (get event-id ticket),
      is-validated: (get is-validated ticket),
      transfer-count: (get transfer-count ticket)
    })
    (ok { exists: false, owner: CONTRACT-OWNER, event-id: u0, is-validated: false, transfer-count: u0 })
  )
)

;; title: festx-ticketing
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

