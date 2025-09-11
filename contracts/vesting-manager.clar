(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_DURATION (err u101))
(define-constant ERR_VESTING_NOT_FOUND (err u102))
(define-constant ERR_CLIFF_NOT_REACHED (err u103))
(define-constant ERR_NO_VESTED_AMOUNT (err u104))
(define-constant ERR_INVALID_AMOUNT (err u105))

(define-data-var contract-owner principal tx-sender)

(define-map vesting-schedules 
    {beneficiary: principal, schedule-id: uint}
    {
        total-amount: uint,
        released-amount: uint,
        start-block: uint,
        duration-blocks: uint,
        cliff-blocks: uint
    }
)

(define-data-var next-schedule-id uint u1)

(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

(define-private (is-owner)
    (is-eq tx-sender (var-get contract-owner))
)

(define-public (create-vesting-schedule 
    (beneficiary principal) 
    (total-amount uint) 
    (duration-blocks uint) 
    (cliff-blocks uint))
    (let ((schedule-id (var-get next-schedule-id)))
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (> total-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (> duration-blocks u0) ERR_INVALID_DURATION)
        (asserts! (<= cliff-blocks duration-blocks) ERR_INVALID_DURATION)
        (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))
        (map-set vesting-schedules 
            {beneficiary: beneficiary, schedule-id: schedule-id}
            {
                total-amount: total-amount,
                released-amount: u0,
                start-block: stacks-block-height,
                duration-blocks: duration-blocks,
                cliff-blocks: cliff-blocks
            }
        )
        (var-set next-schedule-id (+ schedule-id u1))
        (ok schedule-id)
    )
)

(define-read-only (get-vesting-schedule (beneficiary principal) (schedule-id uint))
    (map-get? vesting-schedules {beneficiary: beneficiary, schedule-id: schedule-id})
)

(define-read-only (calculate-vested-amount (beneficiary principal) (schedule-id uint))
    (match (get-vesting-schedule beneficiary schedule-id)
        vesting-data
        (let ((current-block stacks-block-height)
              (start-block (get start-block vesting-data))
              (cliff-end (+ start-block (get cliff-blocks vesting-data)))
              (vesting-end (+ start-block (get duration-blocks vesting-data))))
            (if (< current-block cliff-end)
                u0
                (if (>= current-block vesting-end)
                    (get total-amount vesting-data)
                    (/ (* (get total-amount vesting-data) (- current-block start-block)) 
                       (get duration-blocks vesting-data))
                )
            )
        )
        u0
    )
)

(define-read-only (calculate-releasable-amount (beneficiary principal) (schedule-id uint))
    (let ((vested-amount (calculate-vested-amount beneficiary schedule-id)))
        (match (get-vesting-schedule beneficiary schedule-id)
            vesting-data (- vested-amount (get released-amount vesting-data))
            u0
        )
    )
)

(define-public (release-vested-tokens (schedule-id uint))
    (let ((releasable-amount (calculate-releasable-amount tx-sender schedule-id)))
        (asserts! (> releasable-amount u0) ERR_NO_VESTED_AMOUNT)
        (match (get-vesting-schedule tx-sender schedule-id)
            vesting-data
            (begin
                (try! (as-contract (stx-transfer? releasable-amount tx-sender tx-sender)))
                (map-set vesting-schedules
                    {beneficiary: tx-sender, schedule-id: schedule-id}
                    (merge vesting-data {released-amount: (+ (get released-amount vesting-data) releasable-amount)})
                )
                (ok releasable-amount)
            )
            ERR_VESTING_NOT_FOUND
        )
    )
)
