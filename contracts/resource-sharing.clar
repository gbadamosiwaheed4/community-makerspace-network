;; Community Makerspace Network - Resource Sharing Contract
;; Enable transparent sharing of tools, equipment, and materials across makerspaces

(define-data-var resource-counter uint u0)
(define-data-var booking-counter uint u0)
(define-data-var makerspace-counter uint u0)

(define-constant ERR-UNAUTHORIZED (err u1900))
(define-constant ERR-RESOURCE-NOT-FOUND (err u1901))
(define-constant ERR-BOOKING-NOT-FOUND (err u1902))
(define-constant ERR-RESOURCE-UNAVAILABLE (err u1903))
(define-constant ERR-INVALID-TIME-SLOT (err u1904))
(define-constant ERR-MAKERSPACE-NOT-FOUND (err u1905))

(define-constant RESOURCE-STATUS-AVAILABLE u1)
(define-constant RESOURCE-STATUS-IN-USE u2)
(define-constant RESOURCE-STATUS-MAINTENANCE u3)
(define-constant RESOURCE-STATUS-RETIRED u4)

(define-constant BOOKING-STATUS-RESERVED u1)
(define-constant BOOKING-STATUS-ACTIVE u2)
(define-constant BOOKING-STATUS-COMPLETED u3)
(define-constant BOOKING-STATUS-CANCELLED u4)

(define-map makerspaces uint {
    space-id: uint,
    name: (string-ascii 100),
    operator: principal,
    location: (string-ascii 200),
    capacity: uint,
    specialization: (string-ascii 100),
    operating-hours: (string-ascii 100),
    safety-protocols: (string-ascii 300),
    member-count: uint,
    resources-count: uint,
    verified: bool
})

(define-map resources uint {
    resource-id: uint,
    name: (string-ascii 100),
    category: (string-ascii 50),
    description: (string-ascii 300),
    owner-space: uint,
    hourly-rate: uint,
    daily-rate: uint,
    requires-training: bool,
    safety-requirements: (string-ascii 200),
    maintenance-schedule: (string-ascii 100),
    condition: (string-ascii 50),
    total-usage-hours: uint,
    status: uint,
    next-maintenance-due: uint
})

(define-map resource-bookings uint {
    booking-id: uint,
    resource-id: uint,
    user: principal,
    start-time: uint,
    end-time: uint,
    booking-date: uint,
    status: uint,
    cost: uint,
    purpose: (string-ascii 200),
    completion-notes: (string-ascii 300),
    rating: uint
})

(define-map resource-access-permissions { resource-id: uint, user: principal } {
    training-completed: bool,
    certification-level: uint,
    last-training-date: uint,
    access-granted: bool,
    usage-count: uint,
    safety-incidents: uint
})

(define-map cost-sharing-agreements uint {
    resource-id: uint,
    participants: uint,
    cost-per-participant: uint,
    payment-schedule: (string-ascii 50),
    total-cost: uint,
    maintenance-fund: uint,
    upgrade-fund: uint,
    active: bool
})

(define-map maintenance-logs { resource-id: uint, maintenance-date: uint } {
    performed-by: principal,
    maintenance-type: (string-ascii 50),
    description: (string-ascii 300),
    parts-replaced: (string-ascii 200),
    cost: uint,
    next-service-due: uint,
    condition-after: (string-ascii 50)
})

(define-public (register-makerspace (name (string-ascii 100)) (location (string-ascii 200)) (capacity uint) 
                                  (specialization (string-ascii 100)) (operating-hours (string-ascii 100)) 
                                  (safety-protocols (string-ascii 300)))
    (let (
        (space-id (+ (var-get makerspace-counter) u1))
    )
        (map-set makerspaces space-id {
            space-id: space-id,
            name: name,
            operator: tx-sender,
            location: location,
            capacity: capacity,
            specialization: specialization,
            operating-hours: operating-hours,
            safety-protocols: safety-protocols,
            member-count: u0,
            resources-count: u0,
            verified: false
        })
        (var-set makerspace-counter space-id)
        (ok space-id)
    )
)

(define-public (add-resource (name (string-ascii 100)) (category (string-ascii 50)) (description (string-ascii 300)) 
                           (owner-space uint) (hourly-rate uint) (daily-rate uint) (requires-training bool) 
                           (safety-requirements (string-ascii 200)) (maintenance-schedule (string-ascii 100)) 
                           (condition (string-ascii 50)))
    (let (
        (resource-id (+ (var-get resource-counter) u1))
        (space (unwrap! (map-get? makerspaces owner-space) ERR-MAKERSPACE-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get operator space)) ERR-UNAUTHORIZED)
        (map-set resources resource-id {
            resource-id: resource-id,
            name: name,
            category: category,
            description: description,
            owner-space: owner-space,
            hourly-rate: hourly-rate,
            daily-rate: daily-rate,
            requires-training: requires-training,
            safety-requirements: safety-requirements,
            maintenance-schedule: maintenance-schedule,
            condition: condition,
            total-usage-hours: u0,
            status: RESOURCE-STATUS-AVAILABLE,
            next-maintenance-due: (+ stacks-block-height u8760)
        })
        (map-set makerspaces owner-space (merge space {
            resources-count: (+ (get resources-count space) u1)
        }))
        (var-set resource-counter resource-id)
        (ok resource-id)
    )
)

(define-public (book-resource (resource-id uint) (start-time uint) (end-time uint) (purpose (string-ascii 200)))
    (let (
        (resource (unwrap! (map-get? resources resource-id) ERR-RESOURCE-NOT-FOUND))
        (booking-id (+ (var-get booking-counter) u1))
        (duration (- end-time start-time))
        (cost (if (> duration u24) 
                 (* (get daily-rate resource) (/ duration u24))
                 (* (get hourly-rate resource) duration)))
    )
        (asserts! (is-eq (get status resource) RESOURCE-STATUS-AVAILABLE) ERR-RESOURCE-UNAVAILABLE)
        (asserts! (< start-time end-time) ERR-INVALID-TIME-SLOT)
        (map-set resource-bookings booking-id {
            booking-id: booking-id,
            resource-id: resource-id,
            user: tx-sender,
            start-time: start-time,
            end-time: end-time,
            booking-date: stacks-block-height,
            status: BOOKING-STATUS-RESERVED,
            cost: cost,
            purpose: purpose,
            completion-notes: "",
            rating: u0
        })
        (var-set booking-counter booking-id)
        (ok booking-id)
    )
)

(define-public (grant-resource-access (resource-id uint) (user principal) (certification-level uint))
    (let (
        (resource (unwrap! (map-get? resources resource-id) ERR-RESOURCE-NOT-FOUND))
        (space (unwrap! (map-get? makerspaces (get owner-space resource)) ERR-MAKERSPACE-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get operator space)) ERR-UNAUTHORIZED)
        (map-set resource-access-permissions {resource-id: resource-id, user: user} {
            training-completed: true,
            certification-level: certification-level,
            last-training-date: stacks-block-height,
            access-granted: true,
            usage-count: u0,
            safety-incidents: u0
        })
        (ok true)
    )
)

(define-public (create-cost-sharing-agreement (resource-id uint) (participants uint) (total-cost uint) 
                                            (payment-schedule (string-ascii 50)))
    (let (
        (resource (unwrap! (map-get? resources resource-id) ERR-RESOURCE-NOT-FOUND))
        (space (unwrap! (map-get? makerspaces (get owner-space resource)) ERR-MAKERSPACE-NOT-FOUND))
        (cost-per-participant (/ total-cost participants))
    )
        (asserts! (is-eq tx-sender (get operator space)) ERR-UNAUTHORIZED)
        (map-set cost-sharing-agreements resource-id {
            resource-id: resource-id,
            participants: participants,
            cost-per-participant: cost-per-participant,
            payment-schedule: payment-schedule,
            total-cost: total-cost,
            maintenance-fund: (/ total-cost u10),
            upgrade-fund: (/ total-cost u20),
            active: true
        })
        (ok cost-per-participant)
    )
)

(define-public (log-maintenance (resource-id uint) (maintenance-type (string-ascii 50)) 
                              (description (string-ascii 300)) (parts-replaced (string-ascii 200)) 
                              (cost uint) (condition-after (string-ascii 50)))
    (let (
        (resource (unwrap! (map-get? resources resource-id) ERR-RESOURCE-NOT-FOUND))
        (space (unwrap! (map-get? makerspaces (get owner-space resource)) ERR-MAKERSPACE-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get operator space)) ERR-UNAUTHORIZED)
        (map-set maintenance-logs {resource-id: resource-id, maintenance-date: stacks-block-height} {
            performed-by: tx-sender,
            maintenance-type: maintenance-type,
            description: description,
            parts-replaced: parts-replaced,
            cost: cost,
            next-service-due: (+ stacks-block-height u4380),
            condition-after: condition-after
        })
        (map-set resources resource-id (merge resource {
            condition: condition-after,
            next-maintenance-due: (+ stacks-block-height u4380)
        }))
        (ok true)
    )
)

(define-public (complete-booking (booking-id uint) (completion-notes (string-ascii 300)) (rating uint))
    (let (
        (booking (unwrap! (map-get? resource-bookings booking-id) ERR-BOOKING-NOT-FOUND))
        (resource (unwrap! (map-get? resources (get resource-id booking)) ERR-RESOURCE-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get user booking)) ERR-UNAUTHORIZED)
        (asserts! (and (>= rating u1) (<= rating u5)) ERR-UNAUTHORIZED)
        (map-set resource-bookings booking-id (merge booking {
            status: BOOKING-STATUS-COMPLETED,
            completion-notes: completion-notes,
            rating: rating
        }))
        (map-set resources (get resource-id booking) (merge resource {
            total-usage-hours: (+ (get total-usage-hours resource) (- (get end-time booking) (get start-time booking)))
        }))
        (ok true)
    )
)

(define-read-only (get-makerspace (space-id uint))
    (map-get? makerspaces space-id)
)

(define-read-only (get-resource (resource-id uint))
    (map-get? resources resource-id)
)

(define-read-only (get-booking (booking-id uint))
    (map-get? resource-bookings booking-id)
)

(define-read-only (get-resource-access (resource-id uint) (user principal))
    (map-get? resource-access-permissions {resource-id: resource-id, user: user})
)

(define-read-only (get-cost-sharing-agreement (resource-id uint))
    (map-get? cost-sharing-agreements resource-id)
)

(define-read-only (get-maintenance-log (resource-id uint) (maintenance-date uint))
    (map-get? maintenance-logs {resource-id: resource-id, maintenance-date: maintenance-date})
)

(define-read-only (get-resource-count)
    (var-get resource-counter)
)

(define-read-only (get-booking-count)
    (var-get booking-counter)
)

(define-read-only (get-makerspace-count)
    (var-get makerspace-counter)
)
