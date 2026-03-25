;; StackMint - NFT Minting Contract
;; Implements SIP-009: Non-Fungible Token Standard
;; Author: StackMint
;; Version: 1.0.0

;; ============================================================
;; SIP-009 Trait Definition
;; ============================================================

(define-trait nft-trait
  (
    (get-last-token-id () (response uint uint))
    (get-token-uri (uint) (response (optional (string-ascii 256)) uint))
    (get-owner (uint) (response (optional principal) uint))
    (transfer (uint principal principal) (response bool uint))
  )
)

;; ============================================================
;; Constants
;; ============================================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-OWNER (err u100))
(define-constant ERR-TOKEN-NOT-FOUND (err u101))
(define-constant ERR-NOT-TOKEN-OWNER (err u102))
(define-constant ERR-MINT-LIMIT-REACHED (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-ALREADY-MINTED (err u105))
(define-constant ERR-CONTRACT-PAUSED (err u106))
(define-constant ERR-INVALID-RECIPIENT (err u107))

;; ============================================================
;; Configuration
;; ============================================================

(define-constant MINT-PRICE u5000000)    ;; 5 STX in microSTX
(define-constant MAX-SUPPLY u1000)       ;; Maximum 1,000 NFTs
(define-constant MAX-MINT-PER-WALLET u5) ;; Max 5 NFTs per wallet

;; ============================================================
;; Storage
;; ============================================================

(define-non-fungible-token StackMint uint)

(define-data-var last-token-id uint u0)
(define-data-var base-uri (string-ascii 200) "ipfs://QmYourBaseURIHere/")
(define-data-var contract-paused bool false)
(define-data-var treasury principal CONTRACT-OWNER)

(define-map wallet-mint-count principal uint)
(define-map token-uri-override uint (string-ascii 256))

;; ============================================================
;; Private Helpers
;; ============================================================

(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (get-wallet-mint-count (wallet principal))
  (default-to u0 (map-get? wallet-mint-count wallet))
)

(define-private (increment-wallet-count (wallet principal))
  (map-set wallet-mint-count wallet
    (+ (get-wallet-mint-count wallet) u1)
  )
)

;; Single mint helper used by batch-mint (no recursion)
(define-private (mint-one (recipient principal))
  (let ((new-id (+ (var-get last-token-id) u1)))
    (match (nft-mint? StackMint new-id recipient)
      success (begin
        (var-set last-token-id new-id)
        (increment-wallet-count recipient)
        (ok new-id))
      err-code (err err-code))
  )
)

;; ============================================================
;; SIP-009 Read Functions
;; ============================================================

(define-read-only (get-last-token-id)
  (ok (var-get last-token-id))
)

;; Returns the base URI -- frontend appends /{token-id}.json
(define-read-only (get-token-uri (token-id uint))
  (match (map-get? token-uri-override token-id)
    override-uri (ok (some override-uri))
    (ok (some (var-get base-uri)))
  )
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? StackMint token-id))
)

;; ============================================================
;; SIP-009 Transfer
;; ============================================================

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (is-eq tx-sender sender) ERR-NOT-TOKEN-OWNER)
    (asserts! (not (is-eq recipient sender)) ERR-INVALID-RECIPIENT)
    (asserts! (is-some (nft-get-owner? StackMint token-id)) ERR-TOKEN-NOT-FOUND)
    (asserts! (is-eq (some sender) (nft-get-owner? StackMint token-id)) ERR-NOT-TOKEN-OWNER)
    (nft-transfer? StackMint token-id sender recipient)
  )
)

;; ============================================================
;; Mint Function
;; ============================================================

(define-public (mint (recipient principal))
  (let
    (
      (current-id (var-get last-token-id))
      (new-id (+ current-id u1))
      (wallet-count (get-wallet-mint-count recipient))
    )
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (< current-id MAX-SUPPLY) ERR-MINT-LIMIT-REACHED)
    (asserts! (< wallet-count MAX-MINT-PER-WALLET) ERR-MINT-LIMIT-REACHED)

    (if (not (is-contract-owner))
      (try! (stx-transfer? MINT-PRICE tx-sender (var-get treasury)))
      true
    )

    (try! (nft-mint? StackMint new-id recipient))
    (var-set last-token-id new-id)
    (increment-wallet-count recipient)
    (ok new-id)
  )
)

;; ============================================================
;; Batch Mint (up to 5 - unrolled, no recursion)
;; ============================================================

(define-public (batch-mint (amount uint) (recipient principal))
  (let
    (
      (wallet-count (get-wallet-mint-count recipient))
    )
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (>= amount u1) ERR-MINT-LIMIT-REACHED)
    (asserts! (<= amount u5) ERR-MINT-LIMIT-REACHED)
    (asserts! (<= (+ wallet-count amount) MAX-MINT-PER-WALLET) ERR-MINT-LIMIT-REACHED)
    (asserts! (<= (+ (var-get last-token-id) amount) MAX-SUPPLY) ERR-MINT-LIMIT-REACHED)

    (if (not (is-contract-owner))
      (try! (stx-transfer? (* MINT-PRICE amount) tx-sender (var-get treasury)))
      true
    )

    (try! (mint-one recipient))
    (if (>= amount u2) (try! (mint-one recipient)) (var-get last-token-id))
    (if (>= amount u3) (try! (mint-one recipient)) (var-get last-token-id))
    (if (>= amount u4) (try! (mint-one recipient)) (var-get last-token-id))
    (if (>= amount u5) (try! (mint-one recipient)) (var-get last-token-id))

    (ok (var-get last-token-id))
  )
)

;; ============================================================
;; Admin Functions
;; ============================================================

(define-public (set-paused (paused bool))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-OWNER)
    (var-set contract-paused paused)
    (ok paused)
  )
)

(define-public (set-base-uri (new-uri (string-ascii 200)))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-OWNER)
    (var-set base-uri new-uri)
    (ok new-uri)
  )
)

(define-public (set-token-uri (token-id uint) (uri (string-ascii 256)))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-OWNER)
    (asserts! (<= token-id (var-get last-token-id)) ERR-TOKEN-NOT-FOUND)
    (map-set token-uri-override token-id uri)
    (ok uri)
  )
)

(define-public (set-treasury (new-treasury principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-OWNER)
    (var-set treasury new-treasury)
    (ok new-treasury)
  )
)

;; ============================================================
;; Read-Only Helpers (Frontend Utilities)
;; ============================================================

(define-read-only (get-mint-price)
  (ok MINT-PRICE)
)

(define-read-only (get-max-supply)
  (ok MAX-SUPPLY)
)

(define-read-only (get-total-minted)
  (ok (var-get last-token-id))
)

(define-read-only (get-remaining-supply)
  (ok (- MAX-SUPPLY (var-get last-token-id)))
)

(define-read-only (get-is-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-wallet-minted (wallet principal))
  (ok (get-wallet-mint-count wallet))
)

(define-read-only (can-wallet-mint (wallet principal))
  (ok (and
    (not (var-get contract-paused))
    (< (var-get last-token-id) MAX-SUPPLY)
    (< (get-wallet-mint-count wallet) MAX-MINT-PER-WALLET)
  ))
)