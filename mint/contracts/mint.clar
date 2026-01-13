;; MintForge - NFT Collection Launch Platform
;; A smart contract for creators to launch NFT collections with built-in royalties

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-listing-not-found (err u102))
(define-constant err-nft-not-found (err u103))
(define-constant err-collection-exists (err u104))
(define-constant err-max-supply-reached (err u105))
(define-constant err-invalid-royalty (err u106))
(define-constant err-insufficient-payment (err u107))

;; Data Variables
(define-data-var collection-nonce uint u0)
(define-data-var platform-fee uint u250) ;; 2.5% platform fee

;; Data Maps
(define-map collections
  uint
  {
    creator: principal,
    name: (string-ascii 64),
    symbol: (string-ascii 10),
    base-uri: (string-utf8 256),
    max-supply: uint,
    current-supply: uint,
    royalty-percent: uint,
    mint-price: uint,
    active: bool
  }
)

(define-map nfts
  {collection-id: uint, token-id: uint}
  {
    owner: principal,
    token-uri: (string-utf8 256),
    minted-at: uint
  }
)

(define-map listings
  {collection-id: uint, token-id: uint}
  {
    seller: principal,
    price: uint,
    active: bool
  }
)

(define-map user-collections principal (list 100 uint))

;; Read-only functions
(define-read-only (get-collection (collection-id uint))
  (map-get? collections collection-id)
)

(define-read-only (get-nft (collection-id uint) (token-id uint))
  (map-get? nfts {collection-id: collection-id, token-id: token-id})
)

(define-read-only (get-listing (collection-id uint) (token-id uint))
  (map-get? listings {collection-id: collection-id, token-id: token-id})
)

(define-read-only (get-user-collections (user principal))
  (default-to (list) (map-get? user-collections user))
)

(define-read-only (get-platform-fee)
  (ok (var-get platform-fee))
)

(define-read-only (get-collection-count)
  (ok (var-get collection-nonce))
)

;; Public functions
(define-public (create-collection 
  (name (string-ascii 64))
  (symbol (string-ascii 10))
  (base-uri (string-utf8 256))
  (max-supply uint)
  (royalty-percent uint)
  (mint-price uint))
  (let
    (
      (collection-id (+ (var-get collection-nonce) u1))
    )
    (asserts! (<= royalty-percent u1000) err-invalid-royalty) ;; Max 10% royalty
    (map-set collections collection-id {
      creator: tx-sender,
      name: name,
      symbol: symbol,
      base-uri: base-uri,
      max-supply: max-supply,
      current-supply: u0,
      royalty-percent: royalty-percent,
      mint-price: mint-price,
      active: true
    })
    (var-set collection-nonce collection-id)
    (map-set user-collections tx-sender 
      (unwrap-panic (as-max-len? 
        (append (get-user-collections tx-sender) collection-id) 
        u100)))
    (ok collection-id)
  )
)

(define-public (mint-nft (collection-id uint) (token-uri (string-utf8 256)))
  (let
    (
      (collection (unwrap! (get-collection collection-id) err-nft-not-found))
      (current-supply (get current-supply collection))
      (token-id (+ current-supply u1))
      (mint-price (get mint-price collection))
    )
    (asserts! (is-eq tx-sender (get creator collection)) err-owner-only)
    (asserts! (< current-supply (get max-supply collection)) err-max-supply-reached)
    (asserts! (get active collection) err-nft-not-found)
    
    (map-set nfts 
      {collection-id: collection-id, token-id: token-id}
      {
        owner: tx-sender,
        token-uri: token-uri,
        minted-at: block-height
      })
    
    (map-set collections collection-id 
      (merge collection {current-supply: token-id}))
    
    (ok token-id)
  )
)

(define-public (transfer-nft (collection-id uint) (token-id uint) (recipient principal))
  (let
    (
      (nft (unwrap! (get-nft collection-id token-id) err-nft-not-found))
    )
    (asserts! (is-eq tx-sender (get owner nft)) err-not-token-owner)
    
    (map-set nfts 
      {collection-id: collection-id, token-id: token-id}
      (merge nft {owner: recipient}))
    (ok true)
  )
)

(define-public (list-nft (collection-id uint) (token-id uint) (price uint))
  (let
    (
      (nft (unwrap! (get-nft collection-id token-id) err-nft-not-found))
    )
    (asserts! (is-eq tx-sender (get owner nft)) err-not-token-owner)
    
    (map-set listings 
      {collection-id: collection-id, token-id: token-id}
      {
        seller: tx-sender,
        price: price,
        active: true
      })
    (ok true)
  )
)

(define-public (buy-nft (collection-id uint) (token-id uint))
  (let
    (
      (listing (unwrap! (get-listing collection-id token-id) err-listing-not-found))
      (nft (unwrap! (get-nft collection-id token-id) err-nft-not-found))
      (collection (unwrap! (get-collection collection-id) err-nft-not-found))
      (price (get price listing))
      (seller (get seller listing))
      (creator (get creator collection))
      (royalty-amount (/ (* price (get royalty-percent collection)) u10000))
      (platform-amount (/ (* price (var-get platform-fee)) u10000))
      (seller-amount (- (- price royalty-amount) platform-amount))
    )
    (asserts! (get active listing) err-listing-not-found)
    
    ;; Transfer STX to seller
    (try! (stx-transfer? seller-amount tx-sender seller))
    
    ;; Transfer royalty to creator
    (if (> royalty-amount u0)
      (try! (stx-transfer? royalty-amount tx-sender creator))
      true)
    
    ;; Transfer platform fee to contract owner
    (if (> platform-amount u0)
      (try! (stx-transfer? platform-amount tx-sender contract-owner))
      true)
    
    ;; Transfer NFT ownership
    (map-set nfts 
      {collection-id: collection-id, token-id: token-id}
      (merge nft {owner: tx-sender}))
    
    ;; Deactivate listing
    (map-set listings 
      {collection-id: collection-id, token-id: token-id}
      (merge listing {active: false}))
    
    (ok true)
  )
)

(define-public (cancel-listing (collection-id uint) (token-id uint))
  (let
    (
      (listing (unwrap! (get-listing collection-id token-id) err-listing-not-found))
      (nft (unwrap! (get-nft collection-id token-id) err-nft-not-found))
    )
    (asserts! (is-eq tx-sender (get seller listing)) err-not-token-owner)
    
    (map-set listings 
      {collection-id: collection-id, token-id: token-id}
      (merge listing {active: false}))
    (ok true)
  )
)

;; Admin functions
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-royalty) ;; Max 10% platform fee
    (var-set platform-fee new-fee)
    (ok true)
  )
)