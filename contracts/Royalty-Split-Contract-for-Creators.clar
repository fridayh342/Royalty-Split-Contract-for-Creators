(define-constant ERR_UNAUTHORIZED (err u1))
(define-constant ERR_INVALID_PERCENTAGE (err u2))
(define-constant ERR_COLLABORATOR_EXISTS (err u3))
(define-constant ERR_COLLABORATOR_NOT_FOUND (err u4))
(define-constant ERR_INSUFFICIENT_BALANCE (err u5))
(define-constant ERR_ZERO_AMOUNT (err u6))
(define-constant ERR_TOTAL_EXCEEDS_100 (err u7))
(define-constant ERR_NO_COLLABORATORS (err u8))

(define-constant ERR_VESTING_NOT_FOUND (err u9))
(define-constant ERR_VESTING_EXISTS (err u10))
(define-constant ERR_INVALID_CLIFF (err u11))
(define-constant ERR_FUNDS_LOCKED (err u12))

(define-data-var contract-owner principal tx-sender)
(define-data-var project-name (string-utf8 100) u"")
(define-data-var total-royalties-collected uint u0)

(define-map collaborators principal {percentage: uint, total-earned: uint})
(define-map pending-withdrawals principal uint)

(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

(define-read-only (get-project-name)
    (var-get project-name)
)

(define-read-only (get-total-royalties-collected)
    (var-get total-royalties-collected)
)

(define-read-only (get-collaborator (collaborator principal))
    (map-get? collaborators collaborator)
)

(define-read-only (get-pending-withdrawal (collaborator principal))
    (default-to u0 (map-get? pending-withdrawals collaborator))
)

(define-read-only (get-contract-balance)
    (stx-get-balance (as-contract tx-sender))
)

(define-private (is-owner)
    (is-eq tx-sender (var-get contract-owner))
)

(define-public (initialize-project (name (string-utf8 100)))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (var-set project-name name)
        (ok true)
    )
)

(define-public (add-collaborator (collaborator principal) (percentage uint))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (and (> percentage u0) (<= percentage u100)) ERR_INVALID_PERCENTAGE)
        (asserts! (is-none (map-get? collaborators collaborator)) ERR_COLLABORATOR_EXISTS)
        (map-set collaborators collaborator {percentage: percentage, total-earned: u0})
        (ok true)
    )
)

(define-public (update-collaborator-percentage (collaborator principal) (new-percentage uint))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (and (> new-percentage u0) (<= new-percentage u100)) ERR_INVALID_PERCENTAGE)
        (asserts! (is-some (map-get? collaborators collaborator)) ERR_COLLABORATOR_NOT_FOUND)
        (let ((collaborator-data (unwrap-panic (map-get? collaborators collaborator))))
            (map-set collaborators collaborator 
                {percentage: new-percentage, total-earned: (get total-earned collaborator-data)})
            (ok true)
        )
    )
)

(define-public (remove-collaborator (collaborator principal))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (is-some (map-get? collaborators collaborator)) ERR_COLLABORATOR_NOT_FOUND)
        (map-delete collaborators collaborator)
        (ok true)
    )
)

(define-public (deposit-royalty (amount uint))
    (begin
        (asserts! (> amount u0) ERR_ZERO_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set total-royalties-collected (+ (var-get total-royalties-collected) amount))
        (ok amount)
    )
)

(define-public (withdraw-earnings)
    (let ((pending-amount (get-pending-withdrawal tx-sender)))
        (asserts! (> pending-amount u0) ERR_INSUFFICIENT_BALANCE)
        (try! (as-contract (stx-transfer? pending-amount tx-sender tx-sender)))
        (map-delete pending-withdrawals tx-sender)
        (ok pending-amount)
    )
)

(define-public (emergency-withdraw)
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (let ((contract-balance (get-contract-balance)))
            (asserts! (> contract-balance u0) ERR_INSUFFICIENT_BALANCE)
            (try! (as-contract (stx-transfer? contract-balance tx-sender (var-get contract-owner))))
            (ok contract-balance)
        )
    )
)

(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

(define-public (process-royalty-split (recipients (list 10 {recipient: principal, percentage: uint})) (amount uint))
    (begin
        (asserts! (> amount u0) ERR_ZERO_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (split-among-recipients amount recipients)
        (var-set total-royalties-collected (+ (var-get total-royalties-collected) amount))
        (ok amount)
    )
)

(define-private (split-among-recipients (amount uint) (recipients (list 10 {recipient: principal, percentage: uint})))
    (fold distribute-to-recipient recipients {amount: amount, success: true})
)

(define-private (distribute-to-recipient 
    (recipient-data {recipient: principal, percentage: uint}) 
    (acc {amount: uint, success: bool}))
    (let ((share (/ (* (get amount acc) (get percentage recipient-data)) u100)))
        (if (get success acc)
            (match (as-contract (stx-transfer? share tx-sender (get recipient recipient-data)))
                success {amount: (get amount acc), success: true}
                error {amount: (get amount acc), success: false}
            )
            acc
        )
    )
)

(define-public (distribute-to-collaborator (collaborator principal) (amount uint))
    (let ((collaborator-info (unwrap! (map-get? collaborators collaborator) ERR_COLLABORATOR_NOT_FOUND))
          (share (/ (* amount (get percentage collaborator-info)) u100)))
        (try! (as-contract (stx-transfer? share tx-sender collaborator)))
        (map-set collaborators collaborator 
            {percentage: (get percentage collaborator-info), 
             total-earned: (+ (get total-earned collaborator-info) share)})
        (ok share)
    )
)

(define-public (batch-distribute (amount uint))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (> amount u0) ERR_ZERO_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set total-royalties-collected (+ (var-get total-royalties-collected) amount))
        (ok amount)
    )
)

(define-read-only (calculate-share (amount uint) (percentage uint))
    (/ (* amount percentage) u100)
)

(define-read-only (get-contract-info)
    {
        owner: (var-get contract-owner),
        project-name: (var-get project-name),
        total-collected: (var-get total-royalties-collected),
        contract-balance: (get-contract-balance),
        block-height: stacks-block-height
    }
)

(define-public (add-pending-withdrawal (collaborator principal) (amount uint))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (let ((current-pending (get-pending-withdrawal collaborator)))
            (map-set pending-withdrawals collaborator (+ current-pending amount))
            (ok true)
        )
    )
)

(define-read-only (validate-percentages (recipients (list 10 {recipient: principal, percentage: uint})))
    (let ((total-percentage (fold + (map get-recipient-percentage recipients) u0)))
        (<= total-percentage u100)
    )
)

(define-private (get-recipient-percentage (recipient {recipient: principal, percentage: uint}))
    (get percentage recipient)
)


(define-map vesting-schedules 
    principal 
    {
        total-amount: uint,
        start-height: uint,
        cliff-height: uint,
        end-height: uint,
        withdrawn: uint
    }
)

(define-read-only (get-vesting-schedule (collaborator principal))
    (map-get? vesting-schedules collaborator)
)

(define-read-only (calculate-vested-amount (collaborator principal))
    (match (map-get? vesting-schedules collaborator)
        schedule
            (let (
                (current-height stacks-block-height)
                (total (get total-amount schedule))
                (start (get start-height schedule))
                (cliff (get cliff-height schedule))
                (end (get end-height schedule))
                (withdrawn (get withdrawn schedule))
            )
            (if (< current-height cliff)
                u0
                (if (>= current-height end)
                    (- total withdrawn)
                    (let ((elapsed (- current-height start))
                          (duration (- end start))
                          (vested (/ (* total elapsed) duration)))
                        (- vested withdrawn)
                    )
                )
            ))
        u0
    )
)

(define-public (create-vesting-schedule 
    (collaborator principal) 
    (amount uint) 
    (cliff-blocks uint) 
    (vesting-blocks uint))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (> amount u0) ERR_ZERO_AMOUNT)
        (asserts! (< cliff-blocks vesting-blocks) ERR_INVALID_CLIFF)
        (asserts! (is-none (map-get? vesting-schedules collaborator)) ERR_VESTING_EXISTS)
        (let ((start-height stacks-block-height)
              (cliff-height (+ stacks-block-height cliff-blocks))
              (end-height (+ stacks-block-height vesting-blocks)))
            (map-set vesting-schedules collaborator {
                total-amount: amount,
                start-height: start-height,
                cliff-height: cliff-height,
                end-height: end-height,
                withdrawn: u0
            })
            (ok true)
        )
    )
)

(define-public (withdraw-vested-earnings)
    (let ((vested-amount (calculate-vested-amount tx-sender)))
        (asserts! (> vested-amount u0) ERR_FUNDS_LOCKED)
        (let ((schedule (unwrap! (map-get? vesting-schedules tx-sender) ERR_VESTING_NOT_FOUND)))
            (try! (as-contract (stx-transfer? vested-amount tx-sender tx-sender)))
            (map-set vesting-schedules tx-sender 
                (merge schedule {withdrawn: (+ (get withdrawn schedule) vested-amount)}))
            (ok vested-amount)
        )
    )
)