;; Refugee Resettlement Services Coordinator
;; A comprehensive platform for managing refugee housing, employment, language training, and community integration

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-capacity-exceeded (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-housing-occupied (err u106))
(define-constant err-class-full (err u107))
(define-constant err-invalid-progress-type (err u108))

;; Data Variables
(define-data-var housing-nonce uint u0)
(define-data-var employment-nonce uint u0)
(define-data-var class-nonce uint u0)
(define-data-var resource-nonce uint u0)
(define-data-var milestone-nonce uint u0)

;; Data Maps

;; Housing Units
(define-map housing-units
    { housing-id: uint }
    {
        provider: principal,
        location: (string-ascii 100),
        capacity: uint,
        current-occupancy: uint,
        housing-type: (string-ascii 50),
        is-available: bool,
        created-at: uint
    }
)

;; Housing Assignments
(define-map housing-assignments
    { refugee: principal }
    {
        housing-id: uint,
        assigned-at: uint,
        family-size: uint,
        status: (string-ascii 20)
    }
)

;; Employment Opportunities
(define-map employment-opportunities
    { job-id: uint }
    {
        employer: principal,
        position-title: (string-ascii 100),
        required-skills: (string-ascii 200),
        wage-level: uint,
        is-filled: bool,
        posted-at: uint
    }
)

;; Employment Placements
(define-map employment-placements
    { refugee: principal }
    {
        job-id: uint,
        placement-date: uint,
        status: (string-ascii 20),
        employer: principal
    }
)

;; Language Classes
(define-map language-classes
    { class-id: uint }
    {
        instructor: principal,
        language: (string-ascii 50),
        proficiency-level: (string-ascii 20),
        capacity: uint,
        current-enrollment: uint,
        schedule: (string-ascii 100),
        is-active: bool
    }
)

;; Class Enrollments
(define-map class-enrollments
    { refugee: principal, class-id: uint }
    {
        enrollment-date: uint,
        attendance-rate: uint,
        progress-level: uint,
        is-active: bool
    }
)

;; Refugee Progress
(define-map refugee-progress
    { refugee: principal }
    {
        total-milestones: uint,
        housing-secured: bool,
        employed: bool,
        language-training: bool,
        community-connected: bool,
        integration-score: uint
    }
)

;; Progress Milestones
(define-map progress-milestones
    { milestone-id: uint }
    {
        refugee: principal,
        milestone-type: (string-ascii 50),
        description: (string-ascii 200),
        achieved-at: uint,
        verified-by: principal
    }
)

;; Community Resources
(define-map community-resources
    { resource-id: uint }
    {
        organization: principal,
        resource-name: (string-ascii 100),
        service-category: (string-ascii 50),
        contact-info: (string-ascii 100),
        is-active: bool,
        registered-at: uint
    }
)

;; Resource Connections
(define-map resource-connections
    { refugee: principal, resource-id: uint }
    {
        connected-at: uint,
        service-status: (string-ascii 20),
        notes: (string-ascii 200)
    }
)

;; Authorized Coordinators
(define-map authorized-coordinators
    { coordinator: principal }
    { is-authorized: bool }
)

;; Read-only functions

(define-read-only (get-housing-unit (housing-id uint))
    (map-get? housing-units { housing-id: housing-id })
)

(define-read-only (get-housing-assignment (refugee principal))
    (map-get? housing-assignments { refugee: refugee })
)

(define-read-only (get-employment-opportunity (job-id uint))
    (map-get? employment-opportunities { job-id: job-id })
)

(define-read-only (get-employment-placement (refugee principal))
    (map-get? employment-placements { refugee: refugee })
)

(define-read-only (get-language-class (class-id uint))
    (map-get? language-classes { class-id: class-id })
)

(define-read-only (get-class-enrollment (refugee principal) (class-id uint))
    (map-get? class-enrollments { refugee: refugee, class-id: class-id })
)

(define-read-only (get-refugee-progress (refugee principal))
    (map-get? refugee-progress { refugee: refugee })
)

(define-read-only (get-milestone (milestone-id uint))
    (map-get? progress-milestones { milestone-id: milestone-id })
)

(define-read-only (get-community-resource (resource-id uint))
    (map-get? community-resources { resource-id: resource-id })
)

(define-read-only (get-resource-connection (refugee principal) (resource-id uint))
    (map-get? resource-connections { refugee: refugee, resource-id: resource-id })
)

(define-read-only (is-coordinator (coordinator principal))
    (default-to false (get is-authorized (map-get? authorized-coordinators { coordinator: coordinator })))
)

(define-read-only (get-housing-nonce)
    (var-get housing-nonce)
)

(define-read-only (get-employment-nonce)
    (var-get employment-nonce)
)

(define-read-only (get-class-nonce)
    (var-get class-nonce)
)

;; Private functions

(define-private (is-contract-owner)
    (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-coordinator)
    (or (is-contract-owner) (is-coordinator tx-sender))
)

;; Public functions

;; Progress Update Helper
(define-public (update-refugee-progress (refugee principal) (progress-type (string-ascii 20)))
    (let
        (
            (current-progress (default-to 
                {
                    total-milestones: u0,
                    housing-secured: false,
                    employed: false,
                    language-training: false,
                    community-connected: false,
                    integration-score: u0
                }
                (map-get? refugee-progress { refugee: refugee })
            ))
        )
        (asserts! (is-authorized-coordinator) err-unauthorized)
        (if (is-eq progress-type "housing-secured")
            (begin
                (map-set refugee-progress { refugee: refugee } (merge current-progress { housing-secured: true, total-milestones: (+ (get total-milestones current-progress) u1), integration-score: (+ (get integration-score current-progress) u25) }))
                (ok true)
            )
            (if (is-eq progress-type "employed")
                (begin
                    (map-set refugee-progress { refugee: refugee } (merge current-progress { employed: true, total-milestones: (+ (get total-milestones current-progress) u1), integration-score: (+ (get integration-score current-progress) u25) }))
                    (ok true)
                )
                (if (is-eq progress-type "language-training")
                    (begin
                        (map-set refugee-progress { refugee: refugee } (merge current-progress { language-training: true, total-milestones: (+ (get total-milestones current-progress) u1), integration-score: (+ (get integration-score current-progress) u25) }))
                        (ok true)
                    )
                    (if (is-eq progress-type "community-connected")
                        (begin
                            (map-set refugee-progress { refugee: refugee } (merge current-progress { community-connected: true, total-milestones: (+ (get total-milestones current-progress) u1), integration-score: (+ (get integration-score current-progress) u25) }))
                            (ok true)
                        )
                        err-invalid-progress-type
                    )
                )
            )
        )
    )
)

;; Authorization Management
(define-public (add-coordinator (coordinator principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (ok (map-set authorized-coordinators { coordinator: coordinator } { is-authorized: true }))
    )
)

(define-public (remove-coordinator (coordinator principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (ok (map-set authorized-coordinators { coordinator: coordinator } { is-authorized: false }))
    )
)

;; Housing Management

(define-public (register-housing (location (string-ascii 100)) (capacity uint) (housing-type (string-ascii 50)))
    (let
        (
            (housing-id (+ (var-get housing-nonce) u1))
        )
        (asserts! (is-authorized-coordinator) err-unauthorized)
        (asserts! (> capacity u0) err-invalid-input)
        (map-set housing-units
            { housing-id: housing-id }
            {
                provider: tx-sender,
                location: location,
                capacity: capacity,
                current-occupancy: u0,
                housing-type: housing-type,
                is-available: true,
                created-at: block-height
            }
        )
        (var-set housing-nonce housing-id)
        (ok housing-id)
    )
)

(define-public (assign-housing (refugee principal) (housing-id uint) (family-size uint))
    (let
        (
            (housing (unwrap! (map-get? housing-units { housing-id: housing-id }) err-not-found))
        )
        (asserts! (is-authorized-coordinator) err-unauthorized)
        (asserts! (get is-available housing) err-housing-occupied)
        (asserts! (<= (+ (get current-occupancy housing) family-size) (get capacity housing)) err-capacity-exceeded)
        
        (map-set housing-assignments
            { refugee: refugee }
            {
                housing-id: housing-id,
                assigned-at: block-height,
                family-size: family-size,
                status: "active"
            }
        )
        
        (map-set housing-units
            { housing-id: housing-id }
            (merge housing { 
                current-occupancy: (+ (get current-occupancy housing) family-size),
                is-available: (< (+ (get current-occupancy housing) family-size) (get capacity housing))
            })
        )
        
        (try! (update-refugee-progress refugee "housing-secured"))
        (ok true)
    )
)

;; Employment Management

(define-public (create-employment-opportunity 
    (position-title (string-ascii 100)) 
    (required-skills (string-ascii 200)) 
    (wage-level uint))
    (let
        (
            (job-id (+ (var-get employment-nonce) u1))
        )
        (asserts! (is-authorized-coordinator) err-unauthorized)
        (asserts! (> wage-level u0) err-invalid-input)
        
        (map-set employment-opportunities
            { job-id: job-id }
            {
                employer: tx-sender,
                position-title: position-title,
                required-skills: required-skills,
                wage-level: wage-level,
                is-filled: false,
                posted-at: block-height
            }
        )
        (var-set employment-nonce job-id)
        (ok job-id)
    )
)

(define-public (place-in-employment (refugee principal) (job-id uint))
    (let
        (
            (job (unwrap! (map-get? employment-opportunities { job-id: job-id }) err-not-found))
        )
        (asserts! (is-authorized-coordinator) err-unauthorized)
        (asserts! (not (get is-filled job)) err-already-exists)
        
        (map-set employment-placements
            { refugee: refugee }
            {
                job-id: job-id,
                placement-date: block-height,
                status: "active",
                employer: (get employer job)
            }
        )
        
        (map-set employment-opportunities
            { job-id: job-id }
            (merge job { is-filled: true })
        )
        
        (try! (update-refugee-progress refugee "employed"))
        (ok true)
    )
)

;; Language Training Management

(define-public (create-language-class 
    (language (string-ascii 50)) 
    (proficiency-level (string-ascii 20)) 
    (capacity uint)
    (schedule (string-ascii 100)))
    (let
        (
            (class-id (+ (var-get class-nonce) u1))
        )
        (asserts! (is-authorized-coordinator) err-unauthorized)
        (asserts! (> capacity u0) err-invalid-input)
        
        (map-set language-classes
            { class-id: class-id }
            {
                instructor: tx-sender,
                language: language,
                proficiency-level: proficiency-level,
                capacity: capacity,
                current-enrollment: u0,
                schedule: schedule,
                is-active: true
            }
        )
        (var-set class-nonce class-id)
        (ok class-id)
    )
)

(define-public (enroll-in-class (refugee principal) (class-id uint))
    (let
        (
            (class (unwrap! (map-get? language-classes { class-id: class-id }) err-not-found))
        )
        (asserts! (is-authorized-coordinator) err-unauthorized)
        (asserts! (get is-active class) err-not-found)
        (asserts! (< (get current-enrollment class) (get capacity class)) err-class-full)
        
        (map-set class-enrollments
            { refugee: refugee, class-id: class-id }
            {
                enrollment-date: block-height,
                attendance-rate: u0,
                progress-level: u0,
                is-active: true
            }
        )
        
        (map-set language-classes
            { class-id: class-id }
            (merge class { current-enrollment: (+ (get current-enrollment class) u1) })
        )
        
        (try! (update-refugee-progress refugee "language-training"))
        (ok true)
    )
)

;; Progress Tracking

(define-public (record-progress-milestone 
    (refugee principal) 
    (milestone-type (string-ascii 50))
    (description (string-ascii 200)))
    (let
        (
            (milestone-id (+ (var-get milestone-nonce) u1))
        )
        (asserts! (is-authorized-coordinator) err-unauthorized)
        
        (map-set progress-milestones
            { milestone-id: milestone-id }
            {
                refugee: refugee,
                milestone-type: milestone-type,
                description: description,
                achieved-at: block-height,
                verified-by: tx-sender
            }
        )
        (var-set milestone-nonce milestone-id)
        (ok milestone-id)
    )
)

;; Community Resource Management

(define-public (register-community-resource 
    (resource-name (string-ascii 100))
    (service-category (string-ascii 50))
    (contact-info (string-ascii 100)))
    (let
        (
            (resource-id (+ (var-get resource-nonce) u1))
        )
        (asserts! (is-authorized-coordinator) err-unauthorized)
        
        (map-set community-resources
            { resource-id: resource-id }
            {
                organization: tx-sender,
                resource-name: resource-name,
                service-category: service-category,
                contact-info: contact-info,
                is-active: true,
                registered-at: block-height
            }
        )
        (var-set resource-nonce resource-id)
        (ok resource-id)
    )
)

(define-public (connect-to-resource 
    (refugee principal) 
    (resource-id uint)
    (notes (string-ascii 200)))
    (let
        (
            (resource (unwrap! (map-get? community-resources { resource-id: resource-id }) err-not-found))
        )
        (asserts! (is-authorized-coordinator) err-unauthorized)
        (asserts! (get is-active resource) err-not-found)
        
        (map-set resource-connections
            { refugee: refugee, resource-id: resource-id }
            {
                connected-at: block-height,
                service-status: "active",
                notes: notes
            }
        )
        
        (try! (update-refugee-progress refugee "community-connected"))
        (ok true)
    )
)

;; Update Functions

(define-public (update-housing-status (housing-id uint) (is-available bool))
    (let
        (
            (housing (unwrap! (map-get? housing-units { housing-id: housing-id }) err-not-found))
        )
        (asserts! (is-authorized-coordinator) err-unauthorized)
        (asserts! (is-eq tx-sender (get provider housing)) err-unauthorized)
        
        (ok (map-set housing-units
            { housing-id: housing-id }
            (merge housing { is-available: is-available })
        ))
    )
)

(define-public (update-class-enrollment-progress (refugee principal) (class-id uint) (attendance-rate uint) (progress-level uint))
    (let
        (
            (enrollment (unwrap! (map-get? class-enrollments { refugee: refugee, class-id: class-id }) err-not-found))
        )
        (asserts! (is-authorized-coordinator) err-unauthorized)
        
        (ok (map-set class-enrollments
            { refugee: refugee, class-id: class-id }
            (merge enrollment { 
                attendance-rate: attendance-rate,
                progress-level: progress-level
            })
        ))
    )
)

