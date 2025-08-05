;; Fuel Consumption Monitoring Contract
;; Records fuel usage and identifies opportunities for efficiency improvements

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-VEHICLE-NOT-FOUND (err u201))
(define-constant ERR-INVALID-INPUT (err u202))
(define-constant ERR-FUEL-RECORD-EXISTS (err u203))

;; Data Variables
(define-data-var next-fuel-record-id uint u1)
(define-data-var total-fuel-cost uint u0)
(define-data-var total-gallons-purchased uint u0)

;; Data Maps
(define-map fuel-records
  { fuel-record-id: uint }
  {
    vehicle-id: uint,
    fill-date: uint,
    gallons: uint,
    cost-per-gallon: uint,
    total-cost: uint,
    odometer-reading: uint,
    location: (string-ascii 100),
    fuel-type: (string-ascii 20),
    vendor: (string-ascii 50)
  }
)

(define-map vehicle-fuel-stats
  { vehicle-id: uint }
  {
    total-gallons: uint,
    total-cost: uint,
    last-fill-date: uint,
    last-odometer: uint,
    average-mpg: uint,
    fill-count: uint
  }
)

(define-map fuel-efficiency-alerts
  { vehicle-id: uint }
  {
    alert-type: (string-ascii 30),
    threshold-mpg: uint,
    current-mpg: uint,
    alert-date: uint,
    resolved: bool
  }
)

(define-map authorized-users
  { user: principal }
  { authorized: bool }
)

;; Authorization Functions
(define-private (is-authorized (user principal))
  (or
    (is-eq user CONTRACT-OWNER)
    (default-to false (get authorized (map-get? authorized-users { user: user })))
  )
)

;; Private Functions
(define-private (calculate-mpg (miles-driven uint) (gallons-used uint))
  (if (> gallons-used u0)
    (/ miles-driven gallons-used)
    u0
  )
)

;; Public Functions

;; Add Authorized User
(define-public (add-authorized-user (user principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-users { user: user } { authorized: true }))
  )
)

;; Record Fuel Purchase
(define-public (record-fuel-purchase
  (vehicle-id uint)
  (gallons uint)
  (cost-per-gallon uint)
  (odometer-reading uint)
  (location (string-ascii 100))
  (fuel-type (string-ascii 20))
  (vendor (string-ascii 50)))
  (let
    (
      (fuel-record-id (var-get next-fuel-record-id))
      (total-cost (* gallons cost-per-gallon))
    )
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> gallons u0) ERR-INVALID-INPUT)
    (asserts! (> cost-per-gallon u0) ERR-INVALID-INPUT)
    (asserts! (> odometer-reading u0) ERR-INVALID-INPUT)

    ;; Record fuel purchase
    (map-set fuel-records
      { fuel-record-id: fuel-record-id }
      {
        vehicle-id: vehicle-id,
        fill-date: block-height,
        gallons: gallons,
        cost-per-gallon: cost-per-gallon,
        total-cost: total-cost,
        odometer-reading: odometer-reading,
        location: location,
        fuel-type: fuel-type,
        vendor: vendor
      }
    )

    ;; Update vehicle fuel stats
    (match (map-get? vehicle-fuel-stats { vehicle-id: vehicle-id })
      existing-stats
        (let
          (
            (miles-driven (- odometer-reading (get last-odometer existing-stats)))
            (new-mpg (calculate-mpg miles-driven gallons))
          )
          (map-set vehicle-fuel-stats
            { vehicle-id: vehicle-id }
            {
              total-gallons: (+ (get total-gallons existing-stats) gallons),
              total-cost: (+ (get total-cost existing-stats) total-cost),
              last-fill-date: block-height,
              last-odometer: odometer-reading,
              average-mpg: new-mpg,
              fill-count: (+ (get fill-count existing-stats) u1)
            }
          )
        )
      ;; First fuel record for this vehicle
      (map-set vehicle-fuel-stats
        { vehicle-id: vehicle-id }
        {
          total-gallons: gallons,
          total-cost: total-cost,
          last-fill-date: block-height,
          last-odometer: odometer-reading,
          average-mpg: u0,
          fill-count: u1
        }
      )
    )

    ;; Update global totals
    (var-set total-fuel-cost (+ (var-get total-fuel-cost) total-cost))
    (var-set total-gallons-purchased (+ (var-get total-gallons-purchased) gallons))
    (var-set next-fuel-record-id (+ fuel-record-id u1))

    (ok fuel-record-id)
  )
)

;; Create Efficiency Alert
(define-public (create-efficiency-alert
  (vehicle-id uint)
  (alert-type (string-ascii 30))
  (threshold-mpg uint)
  (current-mpg uint))
  (begin
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> threshold-mpg u0) ERR-INVALID-INPUT)
    (asserts! (< current-mpg threshold-mpg) ERR-INVALID-INPUT)

    (ok (map-set fuel-efficiency-alerts
      { vehicle-id: vehicle-id }
      {
        alert-type: alert-type,
        threshold-mpg: threshold-mpg,
        current-mpg: current-mpg,
        alert-date: block-height,
        resolved: false
      }
    ))
  )
)

;; Resolve Efficiency Alert
(define-public (resolve-efficiency-alert (vehicle-id uint))
  (begin
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (match (map-get? fuel-efficiency-alerts { vehicle-id: vehicle-id })
      alert-data (ok (map-set fuel-efficiency-alerts
        { vehicle-id: vehicle-id }
        (merge alert-data { resolved: true })
      ))
      ERR-VEHICLE-NOT-FOUND
    )
  )
)

;; Read-only Functions

;; Get Fuel Record
(define-read-only (get-fuel-record (fuel-record-id uint))
  (map-get? fuel-records { fuel-record-id: fuel-record-id })
)

;; Get Vehicle Fuel Stats
(define-read-only (get-vehicle-fuel-stats (vehicle-id uint))
  (map-get? vehicle-fuel-stats { vehicle-id: vehicle-id })
)

;; Get Efficiency Alert
(define-read-only (get-efficiency-alert (vehicle-id uint))
  (map-get? fuel-efficiency-alerts { vehicle-id: vehicle-id })
)

;; Get Total Fuel Cost
(define-read-only (get-total-fuel-cost)
  (var-get total-fuel-cost)
)

;; Get Total Gallons Purchased
(define-read-only (get-total-gallons-purchased)
  (var-get total-gallons-purchased)
)

;; Calculate Fleet Average MPG
(define-read-only (calculate-fleet-average-mpg)
  (let ((total-gallons (var-get total-gallons-purchased)))
    (if (> total-gallons u0)
      ;; Simplified calculation - in practice would aggregate all vehicle miles
      (/ u25000 total-gallons) ;; Assuming 25,000 total miles driven
      u0
    )
  )
)
