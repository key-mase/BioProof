;; title: BioProof
;; version: 1.0.0
;; summary: Decentralized organic certification tokenization system
;; description: A smart contract to tokenize organic certifications with strict on-chain traceability from farm to consumer

;; traits
;;

;; token definitions
;; Define a non-fungible token for organic certifications
(define-non-fungible-token organic-certificate uint)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-certifier (err u104))
(define-constant err-expired (err u105))
(define-constant err-revoked (err u106))
(define-constant err-invalid-transfer (err u107))

;; data vars
;;
(define-data-var cert-id-nonce uint u0)

;; data maps
;;
;; Authorized certifiers who can issue certifications
(define-map authorized-certifiers principal bool)

;; Certificate metadata
(define-map certificates
    uint
    {
        farm-id: (string-ascii 50),
        certifier: principal,
        product-type: (string-ascii 100),
        issue-date: uint,
        expiry-date: uint,
        certification-standard: (string-ascii 50),
        revoked: bool
    }
)

;; Supply chain tracking - maps certificate ID to array of checkpoints
(define-map supply-chain-events
    { cert-id: uint, event-id: uint }
    {
        event-type: (string-ascii 50),
        location: (string-ascii 100),
        handler: principal,
        timestamp: uint,
        notes: (string-ascii 200)
    }
)

;; Counter for supply chain events per certificate
(define-map cert-event-count uint uint)

;; Farm registry
(define-map farms
    (string-ascii 50)
    {
        owner: principal,
        name: (string-ascii 100),
        location: (string-ascii 100),
        registered-date: uint
    }
)

;; public functions
;;

;; Owner-only: Add authorized certifier
(define-public (add-certifier (certifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-certifiers certifier true))
    )
)

;; Owner-only: Remove authorized certifier
(define-public (remove-certifier (certifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-certifiers certifier false))
    )
)

;; Register a farm
(define-public (register-farm
    (farm-id (string-ascii 50))
    (name (string-ascii 100))
    (location (string-ascii 100)))
    (begin
        (asserts! (is-none (map-get? farms farm-id)) err-already-exists)
        (ok (map-set farms farm-id {
            owner: tx-sender,
            name: name,
            location: location,
            registered-date: stacks-block-height
        }))
    )
)

;; Issue a new organic certificate (certifiers only)
(define-public (issue-certificate
    (farm-id (string-ascii 50))
    (product-type (string-ascii 100))
    (expiry-date uint)
    (certification-standard (string-ascii 50)))
    (let
        (
            (new-cert-id (+ (var-get cert-id-nonce) u1))
            (farm-data (unwrap! (map-get? farms farm-id) err-not-found))
        )
        (asserts! (default-to false (map-get? authorized-certifiers tx-sender)) err-invalid-certifier)
        (asserts! (> expiry-date stacks-block-height) err-invalid-transfer)

        ;; Mint the NFT to the farm owner
        (try! (nft-mint? organic-certificate new-cert-id (get owner farm-data)))

        ;; Store certificate metadata
        (map-set certificates new-cert-id {
            farm-id: farm-id,
            certifier: tx-sender,
            product-type: product-type,
            issue-date: stacks-block-height,
            expiry-date: expiry-date,
            certification-standard: certification-standard,
            revoked: false
        })

        ;; Initialize event counter
        (map-set cert-event-count new-cert-id u0)

        ;; Update nonce
        (var-set cert-id-nonce new-cert-id)

        (ok new-cert-id)
    )
)

;; Revoke a certificate (certifier or owner only)
(define-public (revoke-certificate (cert-id uint))
    (let
        (
            (cert-data (unwrap! (map-get? certificates cert-id) err-not-found))
        )
        (asserts!
            (or
                (is-eq tx-sender contract-owner)
                (is-eq tx-sender (get certifier cert-data))
            )
            err-unauthorized
        )
        (ok (map-set certificates cert-id
            (merge cert-data { revoked: true })
        ))
    )
)

;; Add supply chain event
(define-public (add-supply-chain-event
    (cert-id uint)
    (event-type (string-ascii 50))
    (location (string-ascii 100))
    (notes (string-ascii 200)))
    (let
        (
            (cert-data (unwrap! (map-get? certificates cert-id) err-not-found))
            (current-owner (unwrap! (nft-get-owner? organic-certificate cert-id) err-not-found))
            (event-count (default-to u0 (map-get? cert-event-count cert-id)))
            (new-event-id (+ event-count u1))
        )
        ;; Only current certificate holder can add events
        (asserts! (is-eq tx-sender current-owner) err-unauthorized)

        ;; Check certificate is not revoked
        (asserts! (not (get revoked cert-data)) err-revoked)

        ;; Check certificate is not expired
        (asserts! (< stacks-block-height (get expiry-date cert-data)) err-expired)

        ;; Record the event
        (map-set supply-chain-events
            { cert-id: cert-id, event-id: new-event-id }
            {
                event-type: event-type,
                location: location,
                handler: tx-sender,
                timestamp: stacks-block-height,
                notes: notes
            }
        )

        ;; Update event counter
        (map-set cert-event-count cert-id new-event-id)

        (ok new-event-id)
    )
)

;; Transfer certificate to next handler in supply chain
(define-public (transfer-certificate (cert-id uint) (recipient principal))
    (let
        (
            (cert-data (unwrap! (map-get? certificates cert-id) err-not-found))
        )
        ;; Check certificate is not revoked
        (asserts! (not (get revoked cert-data)) err-revoked)

        ;; Check certificate is not expired
        (asserts! (< stacks-block-height (get expiry-date cert-data)) err-expired)

        ;; Transfer the NFT
        (nft-transfer? organic-certificate cert-id tx-sender recipient)
    )
)

;; read only functions
;;

;; Check if a certifier is authorized
(define-read-only (is-authorized-certifier (certifier principal))
    (default-to false (map-get? authorized-certifiers certifier))
)

;; Get certificate details
(define-read-only (get-certificate (cert-id uint))
    (map-get? certificates cert-id)
)

;; Get farm details
(define-read-only (get-farm (farm-id (string-ascii 50)))
    (map-get? farms farm-id)
)

;; Get supply chain event
(define-read-only (get-supply-chain-event (cert-id uint) (event-id uint))
    (map-get? supply-chain-events { cert-id: cert-id, event-id: event-id })
)

;; Get total number of events for a certificate
(define-read-only (get-event-count (cert-id uint))
    (default-to u0 (map-get? cert-event-count cert-id))
)

;; Get certificate owner
(define-read-only (get-certificate-owner (cert-id uint))
    (nft-get-owner? organic-certificate cert-id)
)

;; Check if certificate is valid (not revoked and not expired)
(define-read-only (is-certificate-valid (cert-id uint))
    (match (map-get? certificates cert-id)
        cert-data
            (and
                (not (get revoked cert-data))
                (< stacks-block-height (get expiry-date cert-data))
            )
        false
    )
)

;; Get current certificate ID nonce
(define-read-only (get-cert-nonce)
    (var-get cert-id-nonce)
)

;; private functions
;;
