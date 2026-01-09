;; AquaProof - Water Quality Oracle Smart Contract
;; IoT-based water purity verification and quality management system
;; This contract manages water quality data from IoT sensors, validates readings, and provides quality assessments

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-READING (err u101))
(define-constant ERR-DEVICE-NOT-REGISTERED (err u102))
(define-constant ERR-READING-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-TIMESTAMP (err u104))
(define-constant ERR-INVALID-QUALITY-RANGE (err u105))
(define-constant ERR-DEVICE-SUSPENDED (err u106))
(define-constant ERR-INSUFFICIENT-CALIBRATION (err u107))

;; Quality thresholds (parts per million or appropriate units)
(define-constant PH-MIN u65) ;; pH 6.5
(define-constant PH-MAX u85) ;; pH 8.5
(define-constant TDS-MAX u500) ;; Total Dissolved Solids max 500 ppm
(define-constant TURBIDITY-MAX u4) ;; Max 4 NTU
(define-constant CHLORINE-MIN u2) ;; Min 0.2 ppm
(define-constant CHLORINE-MAX u40) ;; Max 4.0 ppm

;; Quality grades
(define-constant QUALITY-EXCELLENT u5)
(define-constant QUALITY-GOOD u4)
(define-constant QUALITY-FAIR u3)
(define-constant QUALITY-POOR u2)
(define-constant QUALITY-UNSAFE u1)

;; Contract owner
(define-data-var contract-owner principal tx-sender)
(define-data-var total-devices uint u0)
(define-data-var total-readings uint u0)
(define-data-var quality-assessment-fee uint u1000) ;; Fee in microSTX

;; IoT Device registration data
(define-map devices
  { device-id: (string-ascii 64) }
  {
    owner: principal,
    location: (string-ascii 100),
    device-type: (string-ascii 50),
    calibrated-at: uint,
    is-active: bool,
    readings-count: uint,
    last-reading-at: uint
  }
)

;; Water quality readings from IoT devices
(define-map water-readings
  { device-id: (string-ascii 64), timestamp: uint }
  {
    ph-level: uint, ;; pH * 10 (e.g., 75 = 7.5)
    tds-level: uint, ;; Total Dissolved Solids in ppm
    turbidity: uint, ;; Turbidity in NTU * 10
    chlorine-level: uint, ;; Chlorine in ppm * 10
    temperature: uint, ;; Temperature in Celsius * 10
    quality-score: uint, ;; Overall quality score (1-5)
    is-safe: bool,
    validator: principal
  }
)

;; Quality assessment history
(define-map quality-assessments
  { assessment-id: uint }
  {
    device-id: (string-ascii 64),
    timestamp: uint,
    ph-score: uint,
    tds-score: uint,
    turbidity-score: uint,
    chlorine-score: uint,
    overall-score: uint,
    safety-status: bool,
    assessor: principal
  }
)

;; Device authorization for validators
(define-map authorized-validators
  { validator: principal }
  { is-authorized: bool, authorized-at: uint }
)

;; Quality alerts and notifications
(define-map quality-alerts
  { alert-id: uint }
  {
    device-id: (string-ascii 64),
    alert-type: (string-ascii 50),
    severity: uint, ;; 1-5 scale
    timestamp: uint,
    resolved: bool,
    resolver: (optional principal)
  }
)

(define-data-var next-assessment-id uint u1)
(define-data-var next-alert-id uint u1)

;; Private helper functions

;; Calculate pH quality score (1-5 scale)
(define-private (calculate-ph-score (ph-level uint))
  (if (and (>= ph-level PH-MIN) (<= ph-level PH-MAX))
    QUALITY-EXCELLENT
    (if (or (and (>= ph-level u60) (< ph-level PH-MIN))
            (and (> ph-level PH-MAX) (<= ph-level u90)))
      QUALITY-GOOD
      (if (or (and (>= ph-level u55) (< ph-level u60))
              (and (> ph-level u90) (<= ph-level u95)))
        QUALITY-FAIR
        QUALITY-UNSAFE
      )
    )
  )
)

;; Calculate TDS quality score
(define-private (calculate-tds-score (tds-level uint))
  (if (<= tds-level u150)
    QUALITY-EXCELLENT
    (if (<= tds-level u300)
      QUALITY-GOOD
      (if (<= tds-level TDS-MAX)
        QUALITY-FAIR
        QUALITY-UNSAFE
      )
    )
  )
)

;; Calculate turbidity quality score
(define-private (calculate-turbidity-score (turbidity uint))
  (if (<= turbidity u10) ;; <= 1.0 NTU
    QUALITY-EXCELLENT
    (if (<= turbidity u20) ;; <= 2.0 NTU
      QUALITY-GOOD
      (if (<= turbidity TURBIDITY-MAX) ;; <= 4.0 NTU
        QUALITY-FAIR
        QUALITY-UNSAFE
      )
    )
  )
)

;; Calculate chlorine quality score
(define-private (calculate-chlorine-score (chlorine-level uint))
  (if (and (>= chlorine-level CHLORINE-MIN) (<= chlorine-level u20)) ;; 0.2-2.0 ppm
    QUALITY-EXCELLENT
    (if (and (>= chlorine-level u1) (<= chlorine-level CHLORINE-MAX)) ;; 0.1-4.0 ppm
      QUALITY-GOOD
      (if (and (>= chlorine-level u0) (< chlorine-level u1)) ;; < 0.1 ppm
        QUALITY-POOR
        QUALITY-UNSAFE
      )
    )
  )
)

;; Calculate overall quality score from individual scores
(define-private (calculate-overall-quality (ph-score uint) (tds-score uint) (turbidity-score uint) (chlorine-score uint))
  (let ((total-score (+ ph-score tds-score turbidity-score chlorine-score))
        (avg-score (/ total-score u4)))
    (if (>= avg-score u5)
      QUALITY-EXCELLENT
      (if (>= avg-score u4)
        QUALITY-GOOD
        (if (>= avg-score u3)
          QUALITY-FAIR
          (if (>= avg-score u2)
            QUALITY-POOR
            QUALITY-UNSAFE
          )
        )
      )
    )
  )
)

;; Check if water is safe based on individual parameters
(define-private (is-water-safe (ph uint) (tds uint) (turbidity uint) (chlorine uint))
  (and
    (and (>= ph u55) (<= ph u95)) ;; pH between 5.5-9.5
    (<= tds u600) ;; TDS below 600 ppm
    (<= turbidity u50) ;; Turbidity below 5.0 NTU
    (>= chlorine u1) ;; Minimum chlorine present
  )
)

;; Validate device exists and is active
(define-private (validate-device (device-id (string-ascii 64)))
  (match (map-get? devices { device-id: device-id })
    device-info (ok (get is-active device-info))
    ERR-DEVICE-NOT-REGISTERED
  )
)

;; Check if validator is authorized
(define-private (is-authorized-validator (validator principal))
  (default-to false (get is-authorized (map-get? authorized-validators { validator: validator })))
)

;; Public functions

;; Register a new IoT device
(define-public (register-device (device-id (string-ascii 64)) (location (string-ascii 100)) (device-type (string-ascii 50)))
  (let ((current-block-height stacks-block-height))
    (asserts! (is-none (map-get? devices { device-id: device-id })) ERR-READING-ALREADY-EXISTS)
    (asserts! (> (len device-id) u0) ERR-INVALID-READING)
    (asserts! (> (len location) u0) ERR-INVALID-READING)
    
    (map-set devices
      { device-id: device-id }
      {
        owner: tx-sender,
        location: location,
        device-type: device-type,
        calibrated-at: current-block-height,
        is-active: true,
        readings-count: u0,
        last-reading-at: u0
      }
    )
    
    (var-set total-devices (+ (var-get total-devices) u1))
    (ok true)
  )
)

;; Submit water quality reading from IoT device
(define-public (submit-reading
    (device-id (string-ascii 64))
    (ph-level uint)
    (tds-level uint)
    (turbidity uint)
    (chlorine-level uint)
    (temperature uint)
  )
  (let ((current-block-height stacks-block-height)
        (reading-key { device-id: device-id, timestamp: current-block-height }))
    
    ;; Validate device
    (asserts! (unwrap! (validate-device device-id) ERR-DEVICE-NOT-REGISTERED) ERR-DEVICE-SUSPENDED)
    
    ;; Validate reading parameters
    (asserts! (and (> ph-level u0) (<= ph-level u140)) ERR-INVALID-READING) ;; pH 0-14
    (asserts! (<= tds-level u2000) ERR-INVALID-READING) ;; TDS max 2000 ppm
    (asserts! (<= turbidity u1000) ERR-INVALID-READING) ;; Turbidity max 100 NTU
    (asserts! (<= chlorine-level u100) ERR-INVALID-READING) ;; Chlorine max 10 ppm
    (asserts! (and (>= temperature u0) (<= temperature u1000)) ERR-INVALID-READING) ;; Temp 0-100C
    
    ;; Check reading doesn't already exist
    (asserts! (is-none (map-get? water-readings reading-key)) ERR-READING-ALREADY-EXISTS)
    
    ;; Calculate quality scores
    (let ((ph-score (calculate-ph-score ph-level))
          (tds-score (calculate-tds-score tds-level))
          (turbidity-score (calculate-turbidity-score turbidity))
          (chlorine-score (calculate-chlorine-score chlorine-level))
          (overall-quality (calculate-overall-quality ph-score tds-score turbidity-score chlorine-score))
          (water-safety (is-water-safe ph-level tds-level turbidity chlorine-level)))
      
      ;; Store the reading
      (map-set water-readings
        reading-key
        {
          ph-level: ph-level,
          tds-level: tds-level,
          turbidity: turbidity,
          chlorine-level: chlorine-level,
          temperature: temperature,
          quality-score: overall-quality,
          is-safe: water-safety,
          validator: tx-sender
        }
      )
      
      ;; Update device statistics
      (match (map-get? devices { device-id: device-id })
        device-info
        (map-set devices
          { device-id: device-id }
          (merge device-info {
            readings-count: (+ (get readings-count device-info) u1),
            last-reading-at: current-block-height
          })
        )
        false ;; Should not happen due to earlier validation
      )
      
      ;; Create quality alert if water is unsafe
      (if (not water-safety)
        (begin
          (map-set quality-alerts
            { alert-id: (var-get next-alert-id) }
            {
              device-id: device-id,
              alert-type: "UNSAFE_WATER_DETECTED",
              severity: u5,
              timestamp: current-block-height,
              resolved: false,
              resolver: none
            }
          )
          (var-set next-alert-id (+ (var-get next-alert-id) u1))
        )
        true
      )
      
      (var-set total-readings (+ (var-get total-readings) u1))
      (ok { quality-score: overall-quality, is-safe: water-safety })
    )
  )
)

;; Get water quality reading
(define-read-only (get-reading (device-id (string-ascii 64)) (timestamp uint))
  (map-get? water-readings { device-id: device-id, timestamp: timestamp })
)

;; Get device information
(define-read-only (get-device-info (device-id (string-ascii 64)))
  (map-get? devices { device-id: device-id })
)

;; Get latest reading for a device (approximation)
(define-read-only (get-device-status (device-id (string-ascii 64)))
  (match (map-get? devices { device-id: device-id })
    device-info
    (ok {
      device-id: device-id,
      location: (get location device-info),
      is-active: (get is-active device-info),
      total-readings: (get readings-count device-info),
      last-reading-at: (get last-reading-at device-info)
    })
    ERR-DEVICE-NOT-REGISTERED
  )
)

;; Authorize a validator
(define-public (authorize-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (map-set authorized-validators
      { validator: validator }
      { is-authorized: true, authorized-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Create comprehensive quality assessment
(define-public (create-quality-assessment (device-id (string-ascii 64)) (timestamp uint))
  (let ((assessment-id (var-get next-assessment-id))
        (current-block-height stacks-block-height))
    
    ;; Only authorized validators can create assessments
    (asserts! (is-authorized-validator tx-sender) ERR-NOT-AUTHORIZED)
    
    ;; Get the reading data
    (match (map-get? water-readings { device-id: device-id, timestamp: timestamp })
      reading-data
      (let ((ph-score (calculate-ph-score (get ph-level reading-data)))
            (tds-score (calculate-tds-score (get tds-level reading-data)))
            (turbidity-score (calculate-turbidity-score (get turbidity reading-data)))
            (chlorine-score (calculate-chlorine-score (get chlorine-level reading-data)))
            (overall-score (calculate-overall-quality ph-score tds-score turbidity-score chlorine-score)))
        
        (map-set quality-assessments
          { assessment-id: assessment-id }
          {
            device-id: device-id,
            timestamp: timestamp,
            ph-score: ph-score,
            tds-score: tds-score,
            turbidity-score: turbidity-score,
            chlorine-score: chlorine-score,
            overall-score: overall-score,
            safety-status: (get is-safe reading-data),
            assessor: tx-sender
          }
        )
        
        (var-set next-assessment-id (+ assessment-id u1))
        (ok assessment-id)
      )
      ERR-INVALID-READING
    )
  )
)

;; Get quality assessment
(define-read-only (get-quality-assessment (assessment-id uint))
  (map-get? quality-assessments { assessment-id: assessment-id })
)

;; Get system statistics
(define-read-only (get-system-stats)
  (ok {
    total-devices: (var-get total-devices),
    total-readings: (var-get total-readings),
    contract-owner: (var-get contract-owner),
    assessment-fee: (var-get quality-assessment-fee)
  })
)

;; Deactivate a device (owner only)
(define-public (deactivate-device (device-id (string-ascii 64)))
  (match (map-get? devices { device-id: device-id })
    device-info
    (begin
      (asserts! (is-eq tx-sender (get owner device-info)) ERR-NOT-AUTHORIZED)
      (map-set devices
        { device-id: device-id }
        (merge device-info { is-active: false })
      )
      (ok true)
    )
    ERR-DEVICE-NOT-REGISTERED
  )
)

;; Update contract owner (current owner only)
(define-public (update-contract-owner (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (var-set contract-owner new-owner)
    (ok true)
  )
)
