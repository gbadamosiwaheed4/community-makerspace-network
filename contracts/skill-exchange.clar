;; Community Makerspace Network - Skill Exchange Contract
;; Facilitate peer-to-peer learning, mentorship, and knowledge sharing

(define-data-var skill-counter uint u0)
(define-data-var workshop-counter uint u0)
(define-data-var mentorship-counter uint u0)

(define-constant ERR-UNAUTHORIZED (err u2000))
(define-constant ERR-SKILL-NOT-FOUND (err u2001))
(define-constant ERR-WORKSHOP-NOT-FOUND (err u2002))
(define-constant ERR-MENTORSHIP-NOT-FOUND (err u2003))
(define-constant ERR-INVALID-RATING (err u2004))
(define-constant ERR-CAPACITY-FULL (err u2005))

(define-constant SKILL-LEVEL-BEGINNER u1)
(define-constant SKILL-LEVEL-INTERMEDIATE u2)
(define-constant SKILL-LEVEL-ADVANCED u3)
(define-constant SKILL-LEVEL-EXPERT u4)

(define-constant WORKSHOP-STATUS-PLANNED u1)
(define-constant WORKSHOP-STATUS-ACTIVE u2)
(define-constant WORKSHOP-STATUS-COMPLETED u3)
(define-constant WORKSHOP-STATUS-CANCELLED u4)

(define-constant MENTORSHIP-STATUS-ACTIVE u1)
(define-constant MENTORSHIP-STATUS-COMPLETED u2)
(define-constant MENTORSHIP-STATUS-PAUSED u3)

(define-map skill-profiles principal {
    maker-id: principal,
    display-name: (string-ascii 100),
    bio: (string-ascii 500),
    skills-offered: (string-ascii 300),
    skills-wanted: (string-ascii 300),
    experience-years: uint,
    teaching-rating: uint,
    learning-engagement: uint,
    workshops-taught: uint,
    workshops-attended: uint,
    mentorships-given: uint,
    mentorships-received: uint,
    verified: bool
})

(define-map skills uint {
    skill-id: uint,
    name: (string-ascii 100),
    category: (string-ascii 50),
    description: (string-ascii 300),
    difficulty-level: uint,
    required-tools: (string-ascii 200),
    learning-time-hours: uint,
    prerequisites: (string-ascii 200),
    certification-available: bool,
    experts-count: uint,
    learners-count: uint
})

(define-map workshops uint {
    workshop-id: uint,
    title: (string-ascii 100),
    instructor: principal,
    skill-focus: (string-ascii 100),
    description: (string-ascii 400),
    max-participants: uint,
    current-participants: uint,
    start-date: uint,
    duration-hours: uint,
    location: (string-ascii 100),
    cost: uint,
    materials-included: bool,
    certification-offered: bool,
    status: uint,
    rating: uint
})

(define-map workshop-registrations { workshop-id: uint, participant: principal } {
    registration-date: uint,
    attendance-confirmed: bool,
    completion-status: bool,
    skill-assessment-before: uint,
    skill-assessment-after: uint,
    feedback-rating: uint,
    feedback-text: (string-ascii 300)
})

(define-map mentorship-relationships uint {
    mentorship-id: uint,
    mentor: principal,
    mentee: principal,
    skill-focus: (string-ascii 100),
    goals: (string-ascii 300),
    start-date: uint,
    duration-weeks: uint,
    meeting-frequency: uint,
    progress-milestones: uint,
    completed-milestones: uint,
    status: uint,
    satisfaction-score: uint
})

(define-map skill-certifications { maker: principal, skill-id: uint } {
    certification-date: uint,
    certifying-expert: principal,
    skill-level-achieved: uint,
    assessment-score: uint,
    practical-demonstration: bool,
    valid-until: uint,
    renewal-required: bool
})

(define-map knowledge-contributions uint {
    contribution-id: uint,
    contributor: principal,
    title: (string-ascii 100),
    content-type: (string-ascii 50),
    description: (string-ascii 400),
    skill-category: (string-ascii 50),
    difficulty-level: uint,
    views: uint,
    ratings: uint,
    average-rating: uint,
    creation-date: uint
})

(define-public (create-skill-profile (display-name (string-ascii 100)) (bio (string-ascii 500)) 
                                   (skills-offered (string-ascii 300)) (skills-wanted (string-ascii 300)) 
                                   (experience-years uint))
    (begin
        (map-set skill-profiles tx-sender {
            maker-id: tx-sender,
            display-name: display-name,
            bio: bio,
            skills-offered: skills-offered,
            skills-wanted: skills-wanted,
            experience-years: experience-years,
            teaching-rating: u0,
            learning-engagement: u0,
            workshops-taught: u0,
            workshops-attended: u0,
            mentorships-given: u0,
            mentorships-received: u0,
            verified: false
        })
        (ok true)
    )
)

(define-public (register-skill (name (string-ascii 100)) (category (string-ascii 50)) (description (string-ascii 300)) 
                             (difficulty-level uint) (required-tools (string-ascii 200)) 
                             (learning-time-hours uint) (prerequisites (string-ascii 200)) 
                             (certification-available bool))
    (let (
        (skill-id (+ (var-get skill-counter) u1))
    )
        (map-set skills skill-id {
            skill-id: skill-id,
            name: name,
            category: category,
            description: description,
            difficulty-level: difficulty-level,
            required-tools: required-tools,
            learning-time-hours: learning-time-hours,
            prerequisites: prerequisites,
            certification-available: certification-available,
            experts-count: u0,
            learners-count: u0
        })
        (var-set skill-counter skill-id)
        (ok skill-id)
    )
)

(define-public (create-workshop (title (string-ascii 100)) (skill-focus (string-ascii 100)) 
                              (description (string-ascii 400)) (max-participants uint) 
                              (start-date uint) (duration-hours uint) (location (string-ascii 100)) 
                              (cost uint) (materials-included bool) (certification-offered bool))
    (let (
        (workshop-id (+ (var-get workshop-counter) u1))
    )
        (map-set workshops workshop-id {
            workshop-id: workshop-id,
            title: title,
            instructor: tx-sender,
            skill-focus: skill-focus,
            description: description,
            max-participants: max-participants,
            current-participants: u0,
            start-date: start-date,
            duration-hours: duration-hours,
            location: location,
            cost: cost,
            materials-included: materials-included,
            certification-offered: certification-offered,
            status: WORKSHOP-STATUS-PLANNED,
            rating: u0
        })
        (var-set workshop-counter workshop-id)
        (ok workshop-id)
    )
)

(define-public (register-for-workshop (workshop-id uint))
    (let (
        (workshop (unwrap! (map-get? workshops workshop-id) ERR-WORKSHOP-NOT-FOUND))
        (profile (unwrap! (map-get? skill-profiles tx-sender) ERR-UNAUTHORIZED))
    )
        (asserts! (< (get current-participants workshop) (get max-participants workshop)) ERR-CAPACITY-FULL)
        (map-set workshop-registrations {workshop-id: workshop-id, participant: tx-sender} {
            registration-date: stacks-block-height,
            attendance-confirmed: false,
            completion-status: false,
            skill-assessment-before: u0,
            skill-assessment-after: u0,
            feedback-rating: u0,
            feedback-text: ""
        })
        (map-set workshops workshop-id (merge workshop {
            current-participants: (+ (get current-participants workshop) u1)
        }))
        (ok true)
    )
)

(define-public (create-mentorship (mentee principal) (skill-focus (string-ascii 100)) 
                                (goals (string-ascii 300)) (duration-weeks uint) 
                                (meeting-frequency uint) (progress-milestones uint))
    (let (
        (mentorship-id (+ (var-get mentorship-counter) u1))
    )
        (map-set mentorship-relationships mentorship-id {
            mentorship-id: mentorship-id,
            mentor: tx-sender,
            mentee: mentee,
            skill-focus: skill-focus,
            goals: goals,
            start-date: stacks-block-height,
            duration-weeks: duration-weeks,
            meeting-frequency: meeting-frequency,
            progress-milestones: progress-milestones,
            completed-milestones: u0,
            status: MENTORSHIP-STATUS-ACTIVE,
            satisfaction-score: u0
        })
        (var-set mentorship-counter mentorship-id)
        (ok mentorship-id)
    )
)

(define-public (certify-skill (maker principal) (skill-id uint) (skill-level-achieved uint) 
                            (assessment-score uint) (practical-demonstration bool))
    (let (
        (skill (unwrap! (map-get? skills skill-id) ERR-SKILL-NOT-FOUND))
    )
        (asserts! (get certification-available skill) ERR-UNAUTHORIZED)
        (map-set skill-certifications {maker: maker, skill-id: skill-id} {
            certification-date: stacks-block-height,
            certifying-expert: tx-sender,
            skill-level-achieved: skill-level-achieved,
            assessment-score: assessment-score,
            practical-demonstration: practical-demonstration,
            valid-until: (+ stacks-block-height u52560),
            renewal-required: false
        })
        (ok true)
    )
)

(define-public (submit-knowledge-contribution (title (string-ascii 100)) (content-type (string-ascii 50)) 
                                            (description (string-ascii 400)) (skill-category (string-ascii 50)) 
                                            (difficulty-level uint))
    (let (
        (contribution-id (+ (var-get skill-counter) u1))
    )
        (map-set knowledge-contributions contribution-id {
            contribution-id: contribution-id,
            contributor: tx-sender,
            title: title,
            content-type: content-type,
            description: description,
            skill-category: skill-category,
            difficulty-level: difficulty-level,
            views: u0,
            ratings: u0,
            average-rating: u0,
            creation-date: stacks-block-height
        })
        (ok contribution-id)
    )
)

(define-public (complete-workshop-attendance (workshop-id uint) (skill-assessment-after uint) 
                                           (feedback-rating uint) (feedback-text (string-ascii 300)))
    (let (
        (registration (unwrap! (map-get? workshop-registrations {workshop-id: workshop-id, participant: tx-sender}) ERR-UNAUTHORIZED))
    )
        (asserts! (and (>= feedback-rating u1) (<= feedback-rating u5)) ERR-INVALID-RATING)
        (map-set workshop-registrations {workshop-id: workshop-id, participant: tx-sender} (merge registration {
            attendance-confirmed: true,
            completion-status: true,
            skill-assessment-after: skill-assessment-after,
            feedback-rating: feedback-rating,
            feedback-text: feedback-text
        }))
        (ok true)
    )
)

(define-read-only (get-skill-profile (maker principal))
    (map-get? skill-profiles maker)
)

(define-read-only (get-skill (skill-id uint))
    (map-get? skills skill-id)
)

(define-read-only (get-workshop (workshop-id uint))
    (map-get? workshops workshop-id)
)

(define-read-only (get-workshop-registration (workshop-id uint) (participant principal))
    (map-get? workshop-registrations {workshop-id: workshop-id, participant: participant})
)

(define-read-only (get-mentorship (mentorship-id uint))
    (map-get? mentorship-relationships mentorship-id)
)

(define-read-only (get-skill-certification (maker principal) (skill-id uint))
    (map-get? skill-certifications {maker: maker, skill-id: skill-id})
)

(define-read-only (get-knowledge-contribution (contribution-id uint))
    (map-get? knowledge-contributions contribution-id)
)

(define-read-only (get-skill-count)
    (var-get skill-counter)
)

(define-read-only (get-workshop-count)
    (var-get workshop-counter)
)

(define-read-only (get-mentorship-count)
    (var-get mentorship-counter)
)
