;; Transaction Validation Pipeline Contract
;; Compatible with Clarity 3.7.0
;; Optimized for faster block confirmation times

(define-constant ERR-INVALID-TRANSACTION (err u1))
(define-constant ERR-UNAUTHORIZED (err u2))
(define-constant ERR-VALIDATOR-EXISTS (err u3))
(define-constant ERR-VALIDATOR-NOT-FOUND (err u4))
(define-constant ERR-INVALID-NONCE (err u5))

;; Data structures for transaction validation pipeline
(define-map authorized-validators principal bool)
(define-map transaction-cache (buff 32) bool)
(define-map validator-nonces principal uint)

;; Add an authorized validator to the pipeline
(define-public (add-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-caller) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? authorized-validators validator)) ERR-VALIDATOR-EXISTS)
    (map-set authorized-validators validator true)
    (ok true)
  )
)

;; Remove an authorized validator
(define-public (remove-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-caller) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? authorized-validators validator)) ERR-VALIDATOR-NOT-FOUND)
    (map-delete authorized-validators validator)
    (ok true)
  )
)

;; Validate a transaction hash
(define-public (validate-transaction (tx-hash (buff 32)))
  (begin
    (asserts! (is-some (map-get? authorized-validators tx-sender)) ERR-VALIDATOR-NOT-FOUND)
    (map-set transaction-cache tx-hash true)
    (ok true)
  )
)

;; Batch validate multiple transactions for efficient pipeline processing
(define-public (batch-validate (tx-hashes (list 10 (buff 32))))
  (begin
    (asserts! (is-some (map-get? authorized-validators tx-sender)) ERR-VALIDATOR-NOT-FOUND)
    (map map-set-transaction-cache tx-hashes (list true true true true true true true true true true))
    (ok true)
  )
)

;; Helper function for batch processing
(define-private (map-set-transaction-cache (tx-hash (buff 32)) (validated bool))
  (map-set transaction-cache tx-hash validated)
)

;; Check if a transaction is validated
(define-read-only (is-transaction-validated (tx-hash (buff 32)))
  (default-to false (map-get? transaction-cache tx-hash))
)

;; Check if a principal is an authorized validator
(define-read-only (is-authorized-validator (validator principal))
  (default-to false (map-get? authorized-validators validator))
)

;; Get validator nonce for ordering
(define-read-only (get-validator-nonce (validator principal))
  (default-to u0 (map-get? validator-nonces validator))
)

;; Increment validator nonce for transaction ordering
(define-public (increment-validator-nonce)
  (let ((current-nonce (default-to u0 (map-get? validator-nonces tx-sender))))
    (begin
      (asserts! (default-to false (map-get? authorized-validators tx-sender)) ERR-VALIDATOR-NOT-FOUND)
      (map-set validator-nonces tx-sender (+ current-nonce u1))
      (ok (+ current-nonce u1))
    )
  )
)
