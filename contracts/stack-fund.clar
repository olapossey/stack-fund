;; =============================================================
;; stack-fund.clar
;; A decentralized crowdfunding platform built on Stacks
;; Creators can launch campaigns, users can fund, and refunds
;; occur automatically if targets aren't met by deadline
;; =============================================================

(define-constant ERR_NOT_FOUND (err u100))
(define-constant ERR_ALREADY_FUNDED (err u101))
(define-constant ERR_NOT_CREATOR (err u102))
(define-constant ERR_GOAL_NOT_REACHED (err u103))
(define-constant ERR_CAMPAIGN_ENDED (err u104))
(define-constant ERR_INVALID_AMOUNT (err u105))
(define-constant ERR_ALREADY_CLAIMED (err u106))
(define-constant ERR_NOT_BACKER (err u107))

(define-data-var campaign-counter uint u0)

(define-map campaigns
  { id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 250),
    goal: uint,
    deadline: uint,
    total-funded: uint,
    claimed: bool
  }
)

(define-map backers
  { campaign-id: uint, backer: principal }
  { amount: uint })

;; Event structures using tuples
(define-constant EVENT_CAMPAIGN_CREATED (tuple (id "uint") (creator "principal") (goal "uint")))
(define-constant EVENT_FUNDED (tuple (campaign-id "uint") (backer "principal") (amount "uint")))
(define-constant EVENT_CLAIMED (tuple (campaign-id "uint") (amount "uint")))
(define-constant EVENT_REFUNDED (tuple (campaign-id "uint") (backer "principal") (amount "uint")))

;; -------------------------------
;; CORE FUNCTIONS
;; -------------------------------

;; Create a new campaign
(define-public (create-campaign (title (string-ascii 100)) (description (string-ascii 250)) (goal uint) (duration uint))
  (begin
    (if (<= goal u0)
        ERR_INVALID_AMOUNT
        (let ((id (+ (var-get campaign-counter) u1))
              (deadline (+ stacks-block-height duration)))
          (map-set campaigns { id: id }
            {
              creator: tx-sender,
              title: title,
              description: description,
              goal: goal,
              deadline: deadline,
              total-funded: u0,
              claimed: false
            })
          (var-set campaign-counter id)
          (print (tuple (id id) (creator tx-sender) (goal goal)))
          (ok id)))))

;;Fund a campaign
(define-public (fund (campaign-id uint) (amount uint))
  (let ((campaign (map-get? campaigns { id: campaign-id })))
    (if (is-none campaign)
        ERR_NOT_FOUND
        (let ((data (unwrap-panic campaign)))
          (if (> stacks-block-height (get deadline data))
              ERR_CAMPAIGN_ENDED
              (if (<= amount u0)
                  ERR_INVALID_AMOUNT
                  (let ((existing-entry (map-get? backers { campaign-id: campaign-id, backer: tx-sender })))
                    (let ((existing (if (is-none existing-entry) u0 (get amount (unwrap-panic existing-entry)))))
                      (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
                      (map-set backers { campaign-id: campaign-id, backer: tx-sender } { amount: (+ existing amount) })
                      (map-set campaigns { id: campaign-id }
                        (merge data { total-funded: (+ (get total-funded data) amount) }))
                      (print (tuple (campaign-id campaign-id) (backer tx-sender) (amount amount)))
                      (ok "Funded successfully"))
                  )
              )
          )
        )
    )
  )
)

;;Creator claims funds if goal reached
(define-public (claim-funds (campaign-id uint))
  (let ((campaign (map-get? campaigns { id: campaign-id })))
    (if (is-none campaign)
        ERR_NOT_FOUND
        (let ((data (unwrap-panic campaign)))
          (if (not (is-eq (get creator data) tx-sender))
              ERR_NOT_CREATOR
              (if (< (get total-funded data) (get goal data))
                  ERR_GOAL_NOT_REACHED
                  (if (get claimed data)
                      ERR_ALREADY_CLAIMED
                        (begin
                          (map-set campaigns { id: campaign-id } (merge data { claimed: true }))
                          (try! (stx-transfer? (get total-funded data) (as-contract tx-sender) (get creator data)))
                          (print (tuple (campaign-id campaign-id) (amount (get total-funded data))))
                          (ok "Funds claimed successfully")
                        )
                      )
                  )
              )
          )
        )
    )
  )


;;Backer refunds if goal not reached and deadline passed
(define-public (refund (campaign-id uint))
  (let (
        (campaign (map-get? campaigns { id: campaign-id }))
        (backer-data (map-get? backers { campaign-id: campaign-id, backer: tx-sender }))
       )
    (if (or (is-none campaign) (is-none backer-data))
        ERR_NOT_BACKER
        (let ((c (unwrap-panic campaign)) (b (unwrap-panic backer-data)))
          (if (< stacks-block-height (get deadline c))
              ERR_CAMPAIGN_ENDED
              (if (>= (get total-funded c) (get goal c))
                  ERR_GOAL_NOT_REACHED
                  (begin
                    (try! (stx-transfer? (get amount b) (as-contract tx-sender) tx-sender))
                    (map-delete backers { campaign-id: campaign-id, backer: tx-sender })
                    (print (tuple (campaign-id campaign-id) (backer tx-sender) (amount (get amount b))))
                    (ok "Refund successful")
                  )
                  )
              )
          )
        )
    )
  )


;; -------------------------------
;; READ-ONLY FUNCTIONS
;; -------------------------------

(define-read-only (get-campaign (campaign-id uint))
  (map-get? campaigns { id: campaign-id })
)

(define-read-only (get-backer (campaign-id uint) (backer principal))
  (map-get? backers { campaign-id: campaign-id, backer: backer })
)

(define-read-only (get-campaign-count)
  (ok (var-get campaign-counter))
)

(define-read-only (contract-balance)
  (ok (stx-get-balance (as-contract tx-sender)))
)
