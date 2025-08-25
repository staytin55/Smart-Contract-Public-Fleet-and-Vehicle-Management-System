;; Driver Certification Tracking Contract
;; Ensures government employees have valid licenses and training for specialized vehicles

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-DRIVER-NOT-FOUND (err u401))
(define-constant ERR-INVALID-INPUT (err u402))
(define-constant ERR-CERTIFICATION-EXISTS (err u403))
(define-constant ERR-LICENSE-EXPIRED (err u404))

;; Data Variables
(define-data-var next-driver-id uint u1)
(define-data-var next-certification-id uint u1)
(define-data-var total-active-drivers uint u0)

;; Data Maps
(define-map drivers
  { driver-id: uint }
  {
    employee-id: (string-ascii 20),
    first-name: (string-ascii 30),
    last-name: (string-ascii 30),
    license-number: (string-ascii 20),
    license-class: (string-ascii 10),
    license-expiration: uint,
    hire-date: uint,
    department: (string-ascii 50),
    status: (string-ascii 15)
  }
)

(define-map certifications
  { certification-id: uint }
  {
    driver-id: uint,
    certification-type: (string-ascii 50),
    vehicle-type: (string-ascii 30),
    issue-date: uint,
    expiration-date: uint,
    training-hours: uint,
    instructor: (string-ascii 50),
    test-score: uint,
    status: (string-ascii 15)
  }
)

(define-map vehicle-assignments
  { driver-id: uint, vehicle-id: uint }
  {
    assignment-date: uint,
    authorized-by: principal,
    active: bool,
    restrictions: (string-ascii 200)
  }
)

(define-map training-requirements
  { vehicle-type: (string-ascii 30) }
  {
    required-license-class: (string-ascii 10),
    minimum-training-hours: uint,
    certification-valid-months: uint,
    renewal-required: bool,
    special-endorsements: (string-ascii 100)
  }
)

(define-map compliance-alerts
  { driver-id: uint }
  {
    alert-type: (string-ascii 30),
    alert-message: (string-ascii 200),
    alert-date: uint,
    expiration-date: uint,
    resolved: bool,
    priority: uint
  }
)

(define-map authorized-supervisors
  { supervisor: principal }
  { authorized: bool }
)

;; Authorization Functions
(define-private (is-authorized (user principal))
  (or
    (is-eq user CONTRACT-OWNER)
    (default-to false (get authorized (map-get? authorized-supervisors { supervisor: user })))
  )
)

;; Private Functions
(define-private (is-license-valid (expiration-date uint))
  (> expiration-date block-height)
)

(define-private (is-certification-valid (expiration-date uint))
  (> expiration-date block-height)
)

;; Public Functions

;; Add Authorized Supervisor
(define-public (add-authorized-supervisor (supervisor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-supervisors { supervisor: supervisor } { authorized: true }))
  )
)

;; Register Driver
(define-public (register-driver
  (employee-id (string-ascii 20))
  (first-name (string-ascii 30))
  (last-name (string-ascii 30))
  (license-number (string-ascii 20))
  (license-class (string-ascii 10))
  (license-expiration uint)
  (department (string-ascii 50)))
  (let ((driver-id (var-get next-driver-id)))
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> license-expiration block-height) ERR-LICENSE-EXPIRED)

    (map-set drivers
      { driver-id: driver-id }
      {
        employee-id: employee-id,
        first-name: first-name,
        last-name: last-name,
        license-number: license-number,
        license-class: license-class,
        license-expiration: license-expiration,
        hire-date: block-height,
        department: department,
        status: "active"
      }
    )

    (var-set next-driver-id (+ driver-id u1))
    (var-set total-active-drivers (+ (var-get total-active-drivers) u1))
    (ok driver-id)
  )
)

;; Add Certification
(define-public (add-certification
  (driver-id uint)
  (certification-type (string-ascii 50))
  (vehicle-type (string-ascii 30))
  (expiration-date uint)
  (training-hours uint)
  (instructor (string-ascii 50))
  (test-score uint))
  (let ((certification-id (var-get next-certification-id)))
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? drivers { driver-id: driver-id })) ERR-DRIVER-NOT-FOUND)
    (asserts! (> expiration-date block-height) ERR-INVALID-INPUT)
    (asserts! (<= test-score u100) ERR-INVALID-INPUT)
    (asserts! (>= test-score u70) ERR-INVALID-INPUT) ;; Minimum passing score

    (map-set certifications
      { certification-id: certification-id }
      {
        driver-id: driver-id,
        certification-type: certification-type,
        vehicle-type: vehicle-type,
        issue-date: block-height,
        expiration-date: expiration-date,
        training-hours: training-hours,
        instructor: instructor,
        test-score: test-score,
        status: "active"
      }
    )

    (var-set next-certification-id (+ certification-id u1))
    (ok certification-id)
  )
)

;; Assign Vehicle to Driver
(define-public (assign-vehicle-to-driver
  (driver-id uint)
  (vehicle-id uint)
  (restrictions (string-ascii 200)))
  (begin
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? drivers { driver-id: driver-id })) ERR-DRIVER-NOT-FOUND)

    (ok (map-set vehicle-assignments
      { driver-id: driver-id, vehicle-id: vehicle-id }
      {
        assignment-date: block-height,
        authorized-by: tx-sender,
        active: true,
        restrictions: restrictions
      }
    ))
  )
)

;; Set Training Requirements
(define-public (set-training-requirements
  (vehicle-type (string-ascii 30))
  (required-license-class (string-ascii 10))
  (minimum-training-hours uint)
  (certification-valid-months uint)
  (special-endorsements (string-ascii 100)))
  (begin
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> minimum-training-hours u0) ERR-INVALID-INPUT)
    (asserts! (> certification-valid-months u0) ERR-INVALID-INPUT)

    (ok (map-set training-requirements
      { vehicle-type: vehicle-type }
      {
        required-license-class: required-license-class,
        minimum-training-hours: minimum-training-hours,
        certification-valid-months: certification-valid-months,
        renewal-required: true,
        special-endorsements: special-endorsements
      }
    ))
  )
)

;; Create Compliance Alert
(define-public (create-compliance-alert
  (driver-id uint)
  (alert-type (string-ascii 30))
  (alert-message (string-ascii 200))
  (expiration-date uint)
  (priority uint))
  (begin
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? drivers { driver-id: driver-id })) ERR-DRIVER-NOT-FOUND)
    (asserts! (<= priority u5) ERR-INVALID-INPUT)

    (ok (map-set compliance-alerts
      { driver-id: driver-id }
      {
        alert-type: alert-type,
        alert-message: alert-message,
        alert-date: block-height,
        expiration-date: expiration-date,
        resolved: false,
        priority: priority
      }
    ))
  )
)

;; Update Driver Status
(define-public (update-driver-status (driver-id uint) (new-status (string-ascii 15)))
  (begin
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (match (map-get? drivers { driver-id: driver-id })
      driver-data (ok (map-set drivers
        { driver-id: driver-id }
        (merge driver-data { status: new-status })
      ))
      ERR-DRIVER-NOT-FOUND
    )
  )
)

;; Renew Certification
(define-public (renew-certification
  (certification-id uint)
  (new-expiration-date uint)
  (training-hours uint)
  (test-score uint))
  (begin
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> new-expiration-date block-height) ERR-INVALID-INPUT)
    (asserts! (<= test-score u100) ERR-INVALID-INPUT)
    (asserts! (>= test-score u70) ERR-INVALID-INPUT)

    (match (map-get? certifications { certification-id: certification-id })
      cert-data (ok (map-set certifications
        { certification-id: certification-id }
        (merge cert-data {
          expiration-date: new-expiration-date,
          training-hours: (+ (get training-hours cert-data) training-hours),
          test-score: test-score,
          status: "active"
        })
      ))
      ERR-INVALID-INPUT
    )
  )
)

;; Read-only Functions

;; Get Driver Info
(define-read-only (get-driver (driver-id uint))
  (map-get? drivers { driver-id: driver-id })
)

;; Get Certification
(define-read-only (get-certification (certification-id uint))
  (map-get? certifications { certification-id: certification-id })
)

;; Get Vehicle Assignment
(define-read-only (get-vehicle-assignment (driver-id uint) (vehicle-id uint))
  (map-get? vehicle-assignments { driver-id: driver-id, vehicle-id: vehicle-id })
)

;; Get Training Requirements
(define-read-only (get-training-requirements (vehicle-type (string-ascii 30)))
  (map-get? training-requirements { vehicle-type: vehicle-type })
)

;; Get Compliance Alert
(define-read-only (get-compliance-alert (driver-id uint))
  (map-get? compliance-alerts { driver-id: driver-id })
)

;; Check Driver Authorization for Vehicle Type
(define-read-only (is-driver-authorized-for-vehicle (driver-id uint) (vehicle-type (string-ascii 30)))
  (match (map-get? drivers { driver-id: driver-id })
    driver-data
      (let ((license-valid (is-license-valid (get license-expiration driver-data))))
        (and
          license-valid
          (is-eq (get status driver-data) "active")
        )
      )
    false
  )
)

;; Get Total Active Drivers
(define-read-only (get-total-active-drivers)
  (var-get total-active-drivers)
)

;; Check License Expiration Status
(define-read-only (check-license-expiration (driver-id uint))
  (match (map-get? drivers { driver-id: driver-id })
    driver-data
      (let
        (
          (expiration (get license-expiration driver-data))
          (days-until-expiration (/ (- expiration block-height) u144)) ;; Approximate blocks per day
        )
        (some {
          expires-in-days: days-until-expiration,
          is-expired: (<= expiration block-height),
          needs-renewal: (< days-until-expiration u30)
        })
      )
    none
  )
)
