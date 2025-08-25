;; Assembly and Testing Contract
;; Manages component assembly processes, testing protocols, and quality assurance

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-INVALID-INPUT (err u301))
(define-constant ERR-ASSEMBLY-LINE-NOT-FOUND (err u302))
(define-constant ERR-ASSEMBLY-BATCH-NOT-FOUND (err u303))
(define-constant ERR-TEST-PROTOCOL-NOT-FOUND (err u304))
(define-constant ERR-TEST-RESULT-NOT-FOUND (err u305))
(define-constant ERR-COMPONENT-NOT-FOUND (err u306))
(define-constant ERR-ALREADY-EXISTS (err u307))
(define-constant ERR-INVALID-STATUS (err u308))
(define-constant ERR-CERTIFICATION-NOT-FOUND (err u309))

;; Data Variables
(define-data-var next-assembly-line-id uint u1)
(define-data-var next-assembly-batch-id uint u1)
(define-data-var next-test-protocol-id uint u1)
(define-data-var next-test-result-id uint u1)
(define-data-var next-component-id uint u1)
(define-data-var next-certification-id uint u1)

;; Data Maps

;; Assembly line information
(define-map assembly-lines
  { line-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 200),
    component-type: (string-ascii 100),
    capacity-per-day: uint,
    equipment-specs: (string-ascii 500),
    certification-level: uint,
    status: (string-ascii 20),
    supervisor: principal,
    installation-date: uint,
    last-calibration: uint
  }
)

;; Test protocols definition
(define-map test-protocols
  { protocol-id: uint }
  {
    name: (string-ascii 100),
    component-type: (string-ascii 100),
    test-type: (string-ascii 50),
    description: (string-ascii 500),
    duration-minutes: uint,
    pass-criteria: (string-ascii 300),
    equipment-required: (string-ascii 200),
    safety-requirements: (string-ascii 300),
    created-by: principal,
    created-date: uint
  }
)

;; Assembly batches
(define-map assembly-batches
  { batch-id: uint }
  {
    manufacturing-batch-id: uint,
    assembly-line-id: uint,
    target-components: uint,
    assembled-components: uint,
    start-time: uint,
    end-time: uint,
    status: (string-ascii 20),
    assembler: principal,
    quality-inspector: principal,
    overall-quality-score: uint
  }
)

;; Individual components
(define-map components
  { component-id: uint }
  {
    assembly-batch-id: uint,
    component-serial: (string-ascii 50),
    component-type: (string-ascii 100),
    assembly-date: uint,
    assembler: principal,
    quality-grade: (string-ascii 10),
    status: (string-ascii 20),
    notes: (string-ascii 300)
  }
)

;; Test results
(define-map test-results
  { result-id: uint }
  {
    component-id: uint,
    protocol-id: uint,
    test-date: uint,
    tester: principal,
    duration-actual: uint,
    passed: bool,
    performance-score: uint,
    measured-values: (string-ascii 500),
    observations: (string-ascii 300),
    retest-required: bool
  }
)

;; Performance metrics
(define-map performance-metrics
  { metric-id: uint }
  {
    component-id: uint,
    metric-type: (string-ascii 50),
    value: uint,
    unit: (string-ascii 20),
    benchmark-value: uint,
    performance-ratio: uint,
    measurement-date: uint,
    measured-by: principal
  }
)

(define-data-var next-metric-id uint u1)

;; Component certifications
(define-map component-certifications
  { cert-id: uint }
  {
    component-id: uint,
    certification-type: (string-ascii 100),
    issuing-authority: (string-ascii 100),
    certificate-number: (string-ascii 50),
    issue-date: uint,
    expiry-date: uint,
    compliance-standards: (string-ascii 200),
    verified: bool,
    issued-by: principal
  }
)

;; Read-only functions

(define-read-only (get-assembly-line (line-id uint))
  (map-get? assembly-lines { line-id: line-id })
)

(define-read-only (get-test-protocol (protocol-id uint))
  (map-get? test-protocols { protocol-id: protocol-id })
)

(define-read-only (get-assembly-batch (batch-id uint))
  (map-get? assembly-batches { batch-id: batch-id })
)

(define-read-only (get-component (component-id uint))
  (map-get? components { component-id: component-id })
)

(define-read-only (get-test-result (result-id uint))
  (map-get? test-results { result-id: result-id })
)

(define-read-only (get-component-certification (cert-id uint))
  (map-get? component-certifications { cert-id: cert-id })
)

(define-read-only (get-next-assembly-line-id)
  (var-get next-assembly-line-id)
)

(define-read-only (get-next-component-id)
  (var-get next-component-id)
)

;; Validation functions

(define-private (is-valid-rating (rating uint))
  (and (>= rating u1) (<= rating u10))
)

(define-private (is-valid-quantity (quantity uint))
  (> quantity u0)
)

(define-private (is-valid-time (time uint))
  (> time u0)
)

(define-private (is-valid-performance-ratio (ratio uint))
  (and (>= ratio u0) (<= ratio u200))
)

;; Public functions

;; Register assembly line
(define-public (register-assembly-line
  (name (string-ascii 100))
  (location (string-ascii 200))
  (component-type (string-ascii 100))
  (capacity-per-day uint)
  (equipment-specs (string-ascii 500))
  (certification-level uint))
  (let ((line-id (var-get next-assembly-line-id)))
    (asserts! (is-valid-rating certification-level) ERR-INVALID-INPUT)
    (asserts! (is-valid-quantity capacity-per-day) ERR-INVALID-INPUT)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)

    (map-set assembly-lines
      { line-id: line-id }
      {
        name: name,
        location: location,
        component-type: component-type,
        capacity-per-day: capacity-per-day,
        equipment-specs: equipment-specs,
        certification-level: certification-level,
        status: "active",
        supervisor: tx-sender,
        installation-date: block-height,
        last-calibration: block-height
      }
    )

    (var-set next-assembly-line-id (+ line-id u1))
    (ok line-id)
  )
)

;; Create test protocol
(define-public (create-test-protocol
  (name (string-ascii 100))
  (component-type (string-ascii 100))
  (test-type (string-ascii 50))
  (description (string-ascii 500))
  (duration-minutes uint)
  (pass-criteria (string-ascii 300))
  (equipment-required (string-ascii 200))
  (safety-requirements (string-ascii 300)))
  (let ((protocol-id (var-get next-test-protocol-id)))
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> duration-minutes u0) ERR-INVALID-INPUT)

    (map-set test-protocols
      { protocol-id: protocol-id }
      {
        name: name,
        component-type: component-type,
        test-type: test-type,
        description: description,
        duration-minutes: duration-minutes,
        pass-criteria: pass-criteria,
        equipment-required: equipment-required,
        safety-requirements: safety-requirements,
        created-by: tx-sender,
        created-date: block-height
      }
    )

    (var-set next-test-protocol-id (+ protocol-id u1))
    (ok protocol-id)
  )
)

;; Start assembly batch
(define-public (start-assembly-batch
  (manufacturing-batch-id uint)
  (assembly-line-id uint)
  (target-components uint)
  (quality-inspector principal))
  (let ((batch-id (var-get next-assembly-batch-id)))
    (asserts! (is-some (get-assembly-line assembly-line-id)) ERR-ASSEMBLY-LINE-NOT-FOUND)
    (asserts! (is-valid-quantity target-components) ERR-INVALID-INPUT)

    (map-set assembly-batches
      { batch-id: batch-id }
      {
        manufacturing-batch-id: manufacturing-batch-id,
        assembly-line-id: assembly-line-id,
        target-components: target-components,
        assembled-components: u0,
        start-time: block-height,
        end-time: u0,
        status: "in-progress",
        assembler: tx-sender,
        quality-inspector: quality-inspector,
        overall-quality-score: u0
      }
    )

    (var-set next-assembly-batch-id (+ batch-id u1))
    (ok batch-id)
  )
)

;; Register assembled component
(define-public (register-component
  (assembly-batch-id uint)
  (component-serial (string-ascii 50))
  (component-type (string-ascii 100))
  (quality-grade (string-ascii 10))
  (notes (string-ascii 300)))
  (let ((component-id (var-get next-component-id)))
    (asserts! (is-some (get-assembly-batch assembly-batch-id)) ERR-ASSEMBLY-BATCH-NOT-FOUND)
    (asserts! (> (len component-serial) u0) ERR-INVALID-INPUT)

    (map-set components
      { component-id: component-id }
      {
        assembly-batch-id: assembly-batch-id,
        component-serial: component-serial,
        component-type: component-type,
        assembly-date: block-height,
        assembler: tx-sender,
        quality-grade: quality-grade,
        status: "assembled",
        notes: notes
      }
    )

    (var-set next-component-id (+ component-id u1))
    (ok component-id)
  )
)

;; Execute test protocol
(define-public (execute-test
  (component-id uint)
  (protocol-id uint)
  (duration-actual uint)
  (passed bool)
  (performance-score uint)
  (measured-values (string-ascii 500))
  (observations (string-ascii 300))
  (retest-required bool))
  (let ((result-id (var-get next-test-result-id)))
    (asserts! (is-some (get-component component-id)) ERR-COMPONENT-NOT-FOUND)
    (asserts! (is-some (get-test-protocol protocol-id)) ERR-TEST-PROTOCOL-NOT-FOUND)
    (asserts! (is-valid-time duration-actual) ERR-INVALID-INPUT)
    (asserts! (is-valid-rating performance-score) ERR-INVALID-INPUT)

    (map-set test-results
      { result-id: result-id }
      {
        component-id: component-id,
        protocol-id: protocol-id,
        test-date: block-height,
        tester: tx-sender,
        duration-actual: duration-actual,
        passed: passed,
        performance-score: performance-score,
        measured-values: measured-values,
        observations: observations,
        retest-required: retest-required
      }
    )

    ;; Update component status based on test result
    (let ((component (unwrap! (get-component component-id) ERR-COMPONENT-NOT-FOUND)))
      (map-set components
        { component-id: component-id }
        (merge component {
          status: (if passed "tested-pass" "tested-fail")
        })
      )
    )

    (var-set next-test-result-id (+ result-id u1))
    (ok result-id)
  )
)

;; Record performance metric
(define-public (record-performance-metric
  (component-id uint)
  (metric-type (string-ascii 50))
  (value uint)
  (unit (string-ascii 20))
  (benchmark-value uint))
  (let ((metric-id (var-get next-metric-id)))
    (asserts! (is-some (get-component component-id)) ERR-COMPONENT-NOT-FOUND)
    (asserts! (> (len metric-type) u0) ERR-INVALID-INPUT)
    (asserts! (> benchmark-value u0) ERR-INVALID-INPUT)

    (let ((performance-ratio (/ (* value u100) benchmark-value)))
      (asserts! (is-valid-performance-ratio performance-ratio) ERR-INVALID-INPUT)

      (map-set performance-metrics
        { metric-id: metric-id }
        {
          component-id: component-id,
          metric-type: metric-type,
          value: value,
          unit: unit,
          benchmark-value: benchmark-value,
          performance-ratio: performance-ratio,
          measurement-date: block-height,
          measured-by: tx-sender
        }
      )

      (var-set next-metric-id (+ metric-id u1))
      (ok metric-id)
    )
  )
)

;; Issue component certification
(define-public (issue-certification
  (component-id uint)
  (certification-type (string-ascii 100))
  (issuing-authority (string-ascii 100))
  (certificate-number (string-ascii 50))
  (expiry-date uint)
  (compliance-standards (string-ascii 200)))
  (let ((cert-id (var-get next-certification-id)))
    (asserts! (is-some (get-component component-id)) ERR-COMPONENT-NOT-FOUND)
    (asserts! (> (len certification-type) u0) ERR-INVALID-INPUT)
    (asserts! (> expiry-date block-height) ERR-INVALID-INPUT)

    (map-set component-certifications
      { cert-id: cert-id }
      {
        component-id: component-id,
        certification-type: certification-type,
        issuing-authority: issuing-authority,
        certificate-number: certificate-number,
        issue-date: block-height,
        expiry-date: expiry-date,
        compliance-standards: compliance-standards,
        verified: false,
        issued-by: tx-sender
      }
    )

    (var-set next-certification-id (+ cert-id u1))
    (ok cert-id)
  )
)

;; Verify certification (admin only)
(define-public (verify-certification (cert-id uint))
  (let ((cert (unwrap! (get-component-certification cert-id) ERR-CERTIFICATION-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set component-certifications
      { cert-id: cert-id }
      (merge cert { verified: true })
    )

    (ok true)
  )
)

;; Complete assembly batch
(define-public (complete-assembly-batch
  (batch-id uint)
  (assembled-components uint)
  (overall-quality-score uint))
  (let ((batch (unwrap! (get-assembly-batch batch-id) ERR-ASSEMBLY-BATCH-NOT-FOUND)))
    (asserts! (is-valid-quantity assembled-components) ERR-INVALID-INPUT)
    (asserts! (is-valid-rating overall-quality-score) ERR-INVALID-INPUT)
    (asserts! (is-eq (get status batch) "in-progress") ERR-INVALID-STATUS)

    (map-set assembly-batches
      { batch-id: batch-id }
      (merge batch {
        assembled-components: assembled-components,
        end-time: block-height,
        status: "completed",
        overall-quality-score: overall-quality-score
      })
    )

    (ok true)
  )
)

;; Update assembly line calibration
(define-public (update-calibration (line-id uint))
  (let ((line (unwrap! (get-assembly-line line-id) ERR-ASSEMBLY-LINE-NOT-FOUND)))
    (map-set assembly-lines
      { line-id: line-id }
      (merge line { last-calibration: block-height })
    )

    (ok true)
  )
)
