;; EcoChain: Environmental Data Collection Platform
;; Version: 1.0.0

(define-data-var data-coordinator principal tx-sender)
(define-data-var observation-bank uint u0)
(define-data-var eco-token-rate uint u68) ;; eco tokens per observation cycle
(define-data-var last-token-mint uint u0) ;; last block when tokens were minted

(define-map scientist-observations principal uint)

;; Helper function to ensure only the data coordinator can perform certain actions
(define-private (is-data-coordinator (caller principal))
  (begin
    (asserts! (is-eq caller (var-get data-coordinator)) (err u200))
    (ok true)))

;; Initialize the environmental data platform
(define-public (launch-eco-network (coordinator principal))
  (begin
    (asserts! (is-none (map-get? scientist-observations coordinator)) (err u201))
    (var-set data-coordinator coordinator)
    (ok "EcoChain environmental network launched")))

;; Submit environmental observations
(define-public (submit-environmental-data (observations uint))
  (begin
    (asserts! (> observations u0) (err u202))
    (let ((current-observations (default-to u0 (map-get? scientist-observations tx-sender))))
      (map-set scientist-observations tx-sender (+ current-observations observations))
      (var-set observation-bank (+ (var-get observation-bank) observations))
      (ok (+ current-observations observations)))))

;; Distribute eco-tokens for all citizen scientists
(define-public (distribute-eco-tokens)
  (begin
    (try! (is-data-coordinator tx-sender))
    (let ((current-block stacks-block-height)
          (previous-mint (var-get last-token-mint)))
      (asserts! (> current-block previous-mint) (err u203))
      ;; Calculate tokens based on blocks elapsed
      (let ((elapsed (- current-block previous-mint))
            (total-tokens (* elapsed (var-get eco-token-rate))))
        (var-set last-token-mint current-block)
        (var-set observation-bank (+ (var-get observation-bank) total-tokens))
        (ok total-tokens)))))

;; Claim conservation rewards and withdraw observations
(define-public (claim-conservation-rewards)
  (begin
    (let ((scientist-data (default-to u0 (map-get? scientist-observations tx-sender))))
      (asserts! (> scientist-data u0) (err u204))
      (let ((total-bank (var-get observation-bank))
            (new-tokens (* (var-get eco-token-rate) (- stacks-block-height (var-get last-token-mint))))
            (observation-ratio (/ (* scientist-data u100000) total-bank)))
        ;; Calculate rewards based on observation ratio
        (let ((reward-amount (/ (* observation-ratio new-tokens) u100000)))
          (map-delete scientist-observations tx-sender)
          (var-set observation-bank (- (var-get observation-bank) scientist-data))
          (ok (+ scientist-data reward-amount)))))))

;; Read-only functions
(define-read-only (get-scientist-observations (scientist principal))
  (default-to u0 (map-get? scientist-observations scientist)))

(define-read-only (get-environmental-stats)
  {
    coordinator: (var-get data-coordinator),
    total-bank: (var-get observation-bank),
    token-rate: (var-get eco-token-rate),
    last-mint: (var-get last-token-mint)
  })

(define-read-only (get-observation-bank)
  (var-get observation-bank))