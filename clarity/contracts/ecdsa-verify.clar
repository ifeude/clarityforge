;; ECDSA Signature Verification Contract
;; Compatible with Clarity 3.7.0

(define-constant ERR-INVALID-SIGNATURE (err u1))
(define-constant ERR-UNAUTHORIZED (err u2))
(define-constant ERR-SIGNER-EXISTS (err u3))
(define-constant ERR-SIGNER-NOT-FOUND (err u4))

;; Data storage for authorized signers
(define-map authorized-signers principal bool)
(define-map signature-nonces principal uint)

;; Add an authorized signer to the contract
(define-public (add-signer (signer principal))
  (begin
    (asserts! (is-eq tx-sender contract-caller) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? authorized-signers signer)) ERR-SIGNER-EXISTS)
    (map-set authorized-signers signer true)
    (ok true)
  )
)

;; Remove an authorized signer
(define-public (remove-signer (signer principal))
  (begin
    (asserts! (is-eq tx-sender contract-caller) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? authorized-signers signer)) ERR-SIGNER-NOT-FOUND)
    (map-delete authorized-signers signer)
    (ok true)
  )
)

;; Verify a single ECDSA signature
(define-public (verify-signature 
  (message-hash (buff 32))
  (signature (buff 65))
  (signer-pubkey (buff 33))
)
  (begin
    (asserts! 
      (secp256k1-verify message-hash signature signer-pubkey)
      ERR-INVALID-SIGNATURE
    )
    (ok true)
  )
)

;; Verify signature from authorized signer
(define-public (verify-authorized-signature
  (message-hash (buff 32))
  (signature (buff 65))
  (signer-pubkey (buff 33))
  (signer principal)
)
  (begin
    (asserts! (default-to false (map-get? authorized-signers signer)) ERR-SIGNER-NOT-FOUND)
    (asserts! 
      (secp256k1-verify message-hash signature signer-pubkey)
      ERR-INVALID-SIGNATURE
    )
    (ok true)
  )
)

;; Check if a principal is an authorized signer
(define-read-only (is-authorized-signer (signer principal))
  (default-to false (map-get? authorized-signers signer))
)

;; Get the current nonce for a signer (for replay protection)
(define-read-only (get-signer-nonce (signer principal))
  (default-to u0 (map-get? signature-nonces signer))
)

;; Increment nonce for replay protection
(define-public (increment-nonce (signer principal))
  (let ((current-nonce (default-to u0 (map-get? signature-nonces signer))))
    (begin
      (asserts! (default-to false (map-get? authorized-signers signer)) ERR-SIGNER-NOT-FOUND)
      (map-set signature-nonces signer (+ current-nonce u1))
      (ok (+ current-nonce u1))
    )
  )
)

;; Verify signature with nonce for replay protection
(define-public (verify-with-nonce
  (message-hash (buff 32))
  (signature (buff 65))
  (signer-pubkey (buff 33))
  (signer principal)
  (nonce uint)
)
  (begin
    (asserts! (default-to false (map-get? authorized-signers signer)) ERR-SIGNER-NOT-FOUND)
    (asserts! (is-eq nonce (get-signer-nonce signer)) ERR-INVALID-SIGNATURE)
    (asserts! 
      (secp256k1-verify message-hash signature signer-pubkey)
      ERR-INVALID-SIGNATURE
    )
    (map-set signature-nonces signer (+ nonce u1))
    (ok true)
  )
)