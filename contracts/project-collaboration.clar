;; Community Makerspace Network - Project Collaboration Contract
;; Enable collaborative innovation and project development across the maker community

(define-data-var project-counter uint u0)
(define-data-var milestone-counter uint u0)
(define-data-var showcase-counter uint u0)

(define-constant ERR-UNAUTHORIZED (err u2100))
(define-constant ERR-PROJECT-NOT-FOUND (err u2101))
(define-constant ERR-MILESTONE-NOT-FOUND (err u2102))
(define-constant ERR-INVALID-STATUS (err u2103))
(define-constant ERR-TEAM-FULL (err u2104))
(define-constant ERR-ALREADY-MEMBER (err u2105))

(define-constant PROJECT-STATUS-IDEATION u1)
(define-constant PROJECT-STATUS-PLANNING u2)
(define-constant PROJECT-STATUS-DEVELOPMENT u3)
(define-constant PROJECT-STATUS-TESTING u4)
(define-constant PROJECT-STATUS-COMPLETED u5)
(define-constant PROJECT-STATUS-ARCHIVED u6)

(define-constant MILESTONE-STATUS-PENDING u1)
(define-constant MILESTONE-STATUS-IN-PROGRESS u2)
(define-constant MILESTONE-STATUS-COMPLETED u3)
(define-constant MILESTONE-STATUS-BLOCKED u4)

(define-map projects uint {
    project-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    creator: principal,
    category: (string-ascii 50),
    difficulty-level: uint,
    required-skills: (string-ascii 300),
    estimated-duration: uint,
    max-team-size: uint,
    current-team-size: uint,
    resources-needed: (string-ascii 300),
    budget-requirement: uint,
    status: uint,
    start-date: uint,
    target-completion: uint,
    actual-completion: uint,
    community-rating: uint,
    impact-score: uint
})

(define-map project-team-members { project-id: uint, member: principal } {
    join-date: uint,
    role: (string-ascii 50),
    skills-contributed: (string-ascii 200),
    hours-contributed: uint,
    commitment-level: uint,
    performance-rating: uint,
    active: bool
})

(define-map project-milestones uint {
    milestone-id: uint,
    project-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 300),
    assigned-to: principal,
    target-date: uint,
    completion-date: uint,
    status: uint,
    deliverables: (string-ascii 200),
    verification-required: bool,
    community-review: bool
})

(define-map resource-allocations { project-id: uint, resource-type: (string-ascii 50) } {
    resource-name: (string-ascii 100),
    quantity-needed: uint,
    duration-needed: uint,
    allocated: bool,
    allocation-date: uint,
    return-date: uint,
    condition-check: bool
})

(define-map project-updates uint {
    update-id: uint,
    project-id: uint,
    author: principal,
    title: (string-ascii 100),
    content: (string-ascii 500),
    update-type: (string-ascii 50),
    timestamp: uint,
    attachments: (string-ascii 200),
    community-feedback: uint
})

(define-map innovation-showcase uint {
    showcase-id: uint,
    project-id: uint,
    presenter: principal,
    title: (string-ascii 100),
    description: (string-ascii 400),
    demonstration-type: (string-ascii 50),
    showcase-date: uint,
    audience-size: uint,
    innovation-rating: uint,
    commercial-potential: uint,
    community-impact: uint,
    technical-achievement: uint
})

(define-map project-feedback { project-id: uint, reviewer: principal } {
    rating: uint,
    feedback-text: (string-ascii 300),
    innovation-score: uint,
    execution-quality: uint,
    community-benefit: uint,
    technical-merit: uint,
    review-date: uint,
    verified-reviewer: bool
})

(define-public (create-project (title (string-ascii 100)) (description (string-ascii 500)) 
                             (category (string-ascii 50)) (difficulty-level uint) 
                             (required-skills (string-ascii 300)) (estimated-duration uint) 
                             (max-team-size uint) (resources-needed (string-ascii 300)) 
                             (budget-requirement uint) (target-completion uint))
    (let (
        (project-id (+ (var-get project-counter) u1))
    )
        (map-set projects project-id {
            project-id: project-id,
            title: title,
            description: description,
            creator: tx-sender,
            category: category,
            difficulty-level: difficulty-level,
            required-skills: required-skills,
            estimated-duration: estimated-duration,
            max-team-size: max-team-size,
            current-team-size: u1,
            resources-needed: resources-needed,
            budget-requirement: budget-requirement,
            status: PROJECT-STATUS-IDEATION,
            start-date: stacks-block-height,
            target-completion: target-completion,
            actual-completion: u0,
            community-rating: u0,
            impact-score: u0
        })
        (map-set project-team-members {project-id: project-id, member: tx-sender} {
            join-date: stacks-block-height,
            role: "Lead",
            skills-contributed: "Leadership",
            hours-contributed: u0,
            commitment-level: u5,
            performance-rating: u0,
            active: true
        })
        (var-set project-counter project-id)
        (ok project-id)
    )
)

(define-public (join-project (project-id uint) (role (string-ascii 50)) 
                           (skills-contributed (string-ascii 200)) (commitment-level uint))
    (let (
        (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
    )
        (asserts! (< (get current-team-size project) (get max-team-size project)) ERR-TEAM-FULL)
        (asserts! (is-none (map-get? project-team-members {project-id: project-id, member: tx-sender})) ERR-ALREADY-MEMBER)
        (map-set project-team-members {project-id: project-id, member: tx-sender} {
            join-date: stacks-block-height,
            role: role,
            skills-contributed: skills-contributed,
            hours-contributed: u0,
            commitment-level: commitment-level,
            performance-rating: u0,
            active: true
        })
        (map-set projects project-id (merge project {
            current-team-size: (+ (get current-team-size project) u1)
        }))
        (ok true)
    )
)

(define-public (create-milestone (project-id uint) (title (string-ascii 100)) 
                               (description (string-ascii 300)) (assigned-to principal) 
                               (target-date uint) (deliverables (string-ascii 200)) 
                               (verification-required bool) (community-review bool))
    (let (
        (milestone-id (+ (var-get milestone-counter) u1))
        (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get creator project)) ERR-UNAUTHORIZED)
        (map-set project-milestones milestone-id {
            milestone-id: milestone-id,
            project-id: project-id,
            title: title,
            description: description,
            assigned-to: assigned-to,
            target-date: target-date,
            completion-date: u0,
            status: MILESTONE-STATUS-PENDING,
            deliverables: deliverables,
            verification-required: verification-required,
            community-review: community-review
        })
        (var-set milestone-counter milestone-id)
        (ok milestone-id)
    )
)

(define-public (allocate-resource (project-id uint) (resource-type (string-ascii 50)) 
                                (resource-name (string-ascii 100)) (quantity-needed uint) 
                                (duration-needed uint))
    (let (
        (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get creator project)) ERR-UNAUTHORIZED)
        (map-set resource-allocations {project-id: project-id, resource-type: resource-type} {
            resource-name: resource-name,
            quantity-needed: quantity-needed,
            duration-needed: duration-needed,
            allocated: true,
            allocation-date: stacks-block-height,
            return-date: (+ stacks-block-height duration-needed),
            condition-check: false
        })
        (ok true)
    )
)

(define-public (post-project-update (project-id uint) (title (string-ascii 100)) 
                                  (content (string-ascii 500)) (update-type (string-ascii 50)) 
                                  (attachments (string-ascii 200)))
    (let (
        (update-id (+ (var-get milestone-counter) u1))
        (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
    )
        (asserts! (is-some (map-get? project-team-members {project-id: project-id, member: tx-sender})) ERR-UNAUTHORIZED)
        (map-set project-updates update-id {
            update-id: update-id,
            project-id: project-id,
            author: tx-sender,
            title: title,
            content: content,
            update-type: update-type,
            timestamp: stacks-block-height,
            attachments: attachments,
            community-feedback: u0
        })
        (ok update-id)
    )
)

(define-public (complete-milestone (milestone-id uint))
    (let (
        (milestone (unwrap! (map-get? project-milestones milestone-id) ERR-MILESTONE-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get assigned-to milestone)) ERR-UNAUTHORIZED)
        (map-set project-milestones milestone-id (merge milestone {
            completion-date: stacks-block-height,
            status: MILESTONE-STATUS-COMPLETED
        }))
        (ok true)
    )
)

(define-public (create-innovation-showcase (project-id uint) (title (string-ascii 100)) 
                                         (description (string-ascii 400)) 
                                         (demonstration-type (string-ascii 50)) 
                                         (showcase-date uint))
    (let (
        (showcase-id (+ (var-get showcase-counter) u1))
        (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
    )
        (asserts! (is-some (map-get? project-team-members {project-id: project-id, member: tx-sender})) ERR-UNAUTHORIZED)
        (map-set innovation-showcase showcase-id {
            showcase-id: showcase-id,
            project-id: project-id,
            presenter: tx-sender,
            title: title,
            description: description,
            demonstration-type: demonstration-type,
            showcase-date: showcase-date,
            audience-size: u0,
            innovation-rating: u0,
            commercial-potential: u0,
            community-impact: u0,
            technical-achievement: u0
        })
        (var-set showcase-counter showcase-id)
        (ok showcase-id)
    )
)

(define-public (submit-project-feedback (project-id uint) (rating uint) (feedback-text (string-ascii 300)) 
                                       (innovation-score uint) (execution-quality uint) 
                                       (community-benefit uint) (technical-merit uint))
    (let (
        (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
    )
        (asserts! (and (>= rating u1) (<= rating u5)) ERR-UNAUTHORIZED)
        (map-set project-feedback {project-id: project-id, reviewer: tx-sender} {
            rating: rating,
            feedback-text: feedback-text,
            innovation-score: innovation-score,
            execution-quality: execution-quality,
            community-benefit: community-benefit,
            technical-merit: technical-merit,
            review-date: stacks-block-height,
            verified-reviewer: false
        })
        (ok true)
    )
)

(define-public (update-project-status (project-id uint) (new-status uint))
    (let (
        (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get creator project)) ERR-UNAUTHORIZED)
        (map-set projects project-id (merge project {
            status: new-status,
            actual-completion: (if (is-eq new-status PROJECT-STATUS-COMPLETED) stacks-block-height u0)
        }))
        (ok true)
    )
)

(define-read-only (get-project (project-id uint))
    (map-get? projects project-id)
)

(define-read-only (get-team-member (project-id uint) (member principal))
    (map-get? project-team-members {project-id: project-id, member: member})
)

(define-read-only (get-milestone (milestone-id uint))
    (map-get? project-milestones milestone-id)
)

(define-read-only (get-resource-allocation (project-id uint) (resource-type (string-ascii 50)))
    (map-get? resource-allocations {project-id: project-id, resource-type: resource-type})
)

(define-read-only (get-project-update (update-id uint))
    (map-get? project-updates update-id)
)

(define-read-only (get-innovation-showcase (showcase-id uint))
    (map-get? innovation-showcase showcase-id)
)

(define-read-only (get-project-feedback (project-id uint) (reviewer principal))
    (map-get? project-feedback {project-id: project-id, reviewer: reviewer})
)

(define-read-only (get-project-count)
    (var-get project-counter)
)

(define-read-only (get-milestone-count)
    (var-get milestone-counter)
)

(define-read-only (get-showcase-count)
    (var-get showcase-counter)
)
