;; ResearchDataSharing - Data Repository Contract
;; Research data sharing platform with secure exchange, attribution tracking, and usage analytics

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u1000))
(define-constant ERR_INSTITUTION_NOT_FOUND (err u1001))
(define-constant ERR_RESEARCHER_NOT_FOUND (err u1002))
(define-constant ERR_DATASET_NOT_FOUND (err u1003))
(define-constant ERR_ACCESS_DENIED (err u1004))
(define-constant ERR_INVALID_PERMISSIONS (err u1005))
(define-constant ERR_ALREADY_REGISTERED (err u1006))
(define-constant ERR_INVALID_CITATION (err u1007))
(define-constant ERR_COLLABORATION_NOT_FOUND (err u1008))
(define-constant ERR_INVALID_STATUS (err u1009))
(define-constant ERR_INSUFFICIENT_VERIFICATION (err u1010))

;; Access permission levels
(define-constant ACCESS_NONE u0)
(define-constant ACCESS_READ u1)
(define-constant ACCESS_WRITE u2)
(define-constant ACCESS_ADMIN u3)
(define-constant ACCESS_OWNER u4)

;; Dataset status codes
(define-constant STATUS_DRAFT u1)
(define-constant STATUS_UNDER_REVIEW u2)
(define-constant STATUS_PUBLISHED u3)
(define-constant STATUS_ARCHIVED u4)
(define-constant STATUS_RESTRICTED u5)

;; Institution types
(define-constant INST_UNIVERSITY u1)
(define-constant INST_RESEARCH_CENTER u2)
(define-constant INST_GOVERNMENT u3)
(define-constant INST_PRIVATE u4)
(define-constant INST_NONPROFIT u5)

;; Data Maps and Variables

;; Research institutions registry
(define-map research-institutions
  { institution-id: uint }
  {
    name: (string-ascii 200),
    institution-type: uint,
    country: (string-ascii 50),
    verification-status: bool,
    registration-date: uint,
    contact-email: (string-ascii 100),
    website: (string-ascii 200),
    active: bool
  }
)

;; Researcher profiles
(define-map researcher-profiles
  { researcher-id: principal }
  {
    name: (string-ascii 100),
    institution-id: uint,
    orcid: (string-ascii 50),
    specialization: (string-ascii 100),
    verification-status: bool,
    reputation-score: uint,
    total-datasets: uint,
    total-citations: uint,
    registration-date: uint,
    last-activity: uint,
    active: bool
  }
)

;; Research datasets
(define-map research-datasets
  { dataset-id: uint }
  {
    title: (string-ascii 200),
    owner: principal,
    institution-id: uint,
    description: (string-ascii 500),
    keywords: (string-ascii 200),
    data-hash: (string-ascii 100),
    data-size: uint,
    file-format: (string-ascii 50),
    license-type: (string-ascii 100),
    status: uint,
    created-date: uint,
    last-modified: uint,
    access-count: uint,
    citation-count: uint,
    embargo-until: (optional uint),
    public: bool
  }
)

;; Data access permissions
(define-map data-permissions
  { permission-id: uint }
  {
    dataset-id: uint,
    researcher: principal,
    permission-level: uint,
    granted-by: principal,
    granted-date: uint,
    expiry-date: (optional uint),
    purpose: (string-ascii 200),
    conditions: (string-ascii 300),
    active: bool
  }
)

;; Usage tracking
(define-map usage-records
  { usage-id: uint }
  {
    dataset-id: uint,
    user: principal,
    access-type: (string-ascii 20),
    access-date: uint,
    ip-hash: (string-ascii 100),
    purpose: (string-ascii 200),
    duration: uint,
    data-downloaded: uint
  }
)

;; Citation tracking
(define-map citation-records
  { citation-id: uint }
  {
    dataset-id: uint,
    citing-publication: (string-ascii 200),
    authors: (string-ascii 300),
    publication-date: uint,
    journal: (string-ascii 100),
    doi: (string-ascii 100),
    citation-type: (string-ascii 50),
    verified: bool
  }
)

;; Research collaborations
(define-map research-collaborations
  { collaboration-id: uint }
  {
    title: (string-ascii 200),
    lead-institution: uint,
    participating-institutions: (list 10 uint),
    lead-researcher: principal,
    start-date: uint,
    end-date: (optional uint),
    status: (string-ascii 20),
    shared-datasets: (list 20 uint),
    agreement-hash: (string-ascii 100),
    budget: uint
  }
)

;; Data access requests
(define-map access-requests
  { request-id: uint }
  {
    dataset-id: uint,
    requester: principal,
    requested-permission: uint,
    justification: (string-ascii 400),
    intended-use: (string-ascii 200),
    request-date: uint,
    reviewed-by: (optional principal),
    review-date: (optional uint),
    status: (string-ascii 20),
    decision-reason: (string-ascii 300)
  }
)

;; Global counters
(define-data-var next-institution-id uint u1)
(define-data-var next-dataset-id uint u1)
(define-data-var next-permission-id uint u1)
(define-data-var next-usage-id uint u1)
(define-data-var next-citation-id uint u1)
(define-data-var next-collaboration-id uint u1)
(define-data-var next-request-id uint u1)
(define-data-var total-datasets uint u0)
(define-data-var total-researchers uint u0)
(define-data-var total-data-shared uint u0)

;; Private Functions

;; Verify researcher credentials and institution affiliation
(define-private (verify-researcher-credentials (researcher principal))
  (match (map-get? researcher-profiles { researcher-id: researcher })
    researcher-data
      (and (get verification-status researcher-data)
           (get active researcher-data)
           (is-some (map-get? research-institutions { institution-id: (get institution-id researcher-data) })))
    false
  )
)

;; Check data access permissions
(define-private (check-access-permission (dataset-id uint) (user principal) (required-level uint))
  (let ((dataset-data (unwrap! (map-get? research-datasets { dataset-id: dataset-id }) false)))
    (if (is-eq user (get owner dataset-data))
        true  ;; Owner has full access
        (match (get-user-permission dataset-id user)
          permission-level
            (>= permission-level required-level)
          false
        )
    )
  )
)

;; Get user's permission level for a dataset
(define-private (get-user-permission (dataset-id uint) (user principal))
  ;; Simplified - in production would iterate through permissions
  (some ACCESS_READ)  ;; Default read access for demo
)

;; Update researcher reputation based on activity
(define-private (update-researcher-reputation (researcher principal) (activity-type (string-ascii 20)) (impact-score uint))
  (let ((current-profile (unwrap! (map-get? researcher-profiles { researcher-id: researcher }) false)))
    (map-set researcher-profiles { researcher-id: researcher }
      {
        name: (get name current-profile),
        institution-id: (get institution-id current-profile),
        orcid: (get orcid current-profile),
        specialization: (get specialization current-profile),
        verification-status: (get verification-status current-profile),
        reputation-score: (+ (get reputation-score current-profile) impact-score),
        total-datasets: (get total-datasets current-profile),
        total-citations: (get total-citations current-profile),
        registration-date: (get registration-date current-profile),
        last-activity: stacks-block-height,
        active: (get active current-profile)
      }
    )
    true
  )
)

;; Validate dataset metadata
(define-private (validate-dataset-metadata (title (string-ascii 200)) (description (string-ascii 500)) (data-hash (string-ascii 100)))
  (and (> (len title) u10)
       (> (len description) u50)
       (> (len data-hash) u20)
       (< (len data-hash) u101))
)

;; Calculate citation impact score
(define-private (calculate-citation-impact (citation-type (string-ascii 50)) (journal (string-ascii 100)))
  (if (is-eq citation-type "primary")
      u10  ;; High impact for primary citations
      (if (is-eq citation-type "secondary")
          u5   ;; Medium impact for secondary citations
          u2   ;; Low impact for mentions
      )
  )
)

;; Public Functions

;; Register research institution
(define-public (register-institution (name (string-ascii 200)) (institution-type uint) (country (string-ascii 50)) (contact-email (string-ascii 100)) (website (string-ascii 200)))
  (let ((institution-id (var-get next-institution-id)))
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= institution-type u5) ERR_INVALID_STATUS)
    (asserts! (> (len name) u5) ERR_INVALID_STATUS)
    
    (map-set research-institutions { institution-id: institution-id }
      {
        name: name,
        institution-type: institution-type,
        country: country,
        verification-status: false,  ;; Requires manual verification
        registration-date: stacks-block-height,
        contact-email: contact-email,
        website: website,
        active: true
      }
    )
    
    (var-set next-institution-id (+ institution-id u1))
    (ok institution-id)
  )
)

;; Register researcher profile
(define-public (register-researcher (name (string-ascii 100)) (institution-id uint) (orcid (string-ascii 50)) (specialization (string-ascii 100)))
  (begin
    (asserts! (is-none (map-get? researcher-profiles { researcher-id: tx-sender })) ERR_ALREADY_REGISTERED)
    (asserts! (is-some (map-get? research-institutions { institution-id: institution-id })) ERR_INSTITUTION_NOT_FOUND)
    (asserts! (> (len name) u3) ERR_RESEARCHER_NOT_FOUND)
    
    (map-set researcher-profiles { researcher-id: tx-sender }
      {
        name: name,
        institution-id: institution-id,
        orcid: orcid,
        specialization: specialization,
        verification-status: false,  ;; Requires institutional verification
        reputation-score: u100,      ;; Starting reputation
        total-datasets: u0,
        total-citations: u0,
        registration-date: stacks-block-height,
        last-activity: stacks-block-height,
        active: true
      }
    )
    
    (var-set total-researchers (+ (var-get total-researchers) u1))
    (ok true)
  )
)

;; Create new research dataset
(define-public (create-dataset (title (string-ascii 200)) (description (string-ascii 500)) (keywords (string-ascii 200)) (data-hash (string-ascii 100)) (data-size uint) (file-format (string-ascii 50)) (license-type (string-ascii 100)) (public bool))
  (let ((dataset-id (var-get next-dataset-id))
        (researcher-data (unwrap! (map-get? researcher-profiles { researcher-id: tx-sender }) ERR_RESEARCHER_NOT_FOUND)))
    
    (asserts! (verify-researcher-credentials tx-sender) ERR_INSUFFICIENT_VERIFICATION)
    (asserts! (validate-dataset-metadata title description data-hash) ERR_DATASET_NOT_FOUND)
    (asserts! (> data-size u0) ERR_INVALID_STATUS)
    
    (map-set research-datasets { dataset-id: dataset-id }
      {
        title: title,
        owner: tx-sender,
        institution-id: (get institution-id researcher-data),
        description: description,
        keywords: keywords,
        data-hash: data-hash,
        data-size: data-size,
        file-format: file-format,
        license-type: license-type,
        status: STATUS_DRAFT,
        created-date: stacks-block-height,
        last-modified: stacks-block-height,
        access-count: u0,
        citation-count: u0,
        embargo-until: none,
        public: public
      }
    )
    
    ;; Update researcher profile
    (map-set researcher-profiles { researcher-id: tx-sender }
      {
        name: (get name researcher-data),
        institution-id: (get institution-id researcher-data),
        orcid: (get orcid researcher-data),
        specialization: (get specialization researcher-data),
        verification-status: (get verification-status researcher-data),
        reputation-score: (get reputation-score researcher-data),
        total-datasets: (+ (get total-datasets researcher-data) u1),
        total-citations: (get total-citations researcher-data),
        registration-date: (get registration-date researcher-data),
        last-activity: stacks-block-height,
        active: (get active researcher-data)
      }
    )
    
    (var-set next-dataset-id (+ dataset-id u1))
    (var-set total-datasets (+ (var-get total-datasets) u1))
    
    (ok {
      dataset-id: dataset-id,
      status: STATUS_DRAFT,
      created-date: stacks-block-height
    })
  )
)

;; Grant data access permission
(define-public (grant-access (dataset-id uint) (researcher principal) (permission-level uint) (purpose (string-ascii 200)) (conditions (string-ascii 300)) (expiry-date (optional uint)))
  (let ((dataset-data (unwrap! (map-get? research-datasets { dataset-id: dataset-id }) ERR_DATASET_NOT_FOUND))
        (permission-id (var-get next-permission-id)))
    
    (asserts! (is-eq tx-sender (get owner dataset-data)) ERR_UNAUTHORIZED)
    (asserts! (verify-researcher-credentials researcher) ERR_RESEARCHER_NOT_FOUND)
    (asserts! (<= permission-level ACCESS_ADMIN) ERR_INVALID_PERMISSIONS)
    
    (map-set data-permissions { permission-id: permission-id }
      {
        dataset-id: dataset-id,
        researcher: researcher,
        permission-level: permission-level,
        granted-by: tx-sender,
        granted-date: stacks-block-height,
        expiry-date: expiry-date,
        purpose: purpose,
        conditions: conditions,
        active: true
      }
    )
    
    (var-set next-permission-id (+ permission-id u1))
    (ok permission-id)
  )
)

;; Access dataset (log usage)
(define-public (access-dataset (dataset-id uint) (access-type (string-ascii 20)) (purpose (string-ascii 200)))
  (let ((dataset-data (unwrap! (map-get? research-datasets { dataset-id: dataset-id }) ERR_DATASET_NOT_FOUND))
        (usage-id (var-get next-usage-id)))
    
    (asserts! (check-access-permission dataset-id tx-sender ACCESS_READ) ERR_ACCESS_DENIED)
    
    ;; Log usage
    (map-set usage-records { usage-id: usage-id }
      {
        dataset-id: dataset-id,
        user: tx-sender,
        access-type: access-type,
        access-date: stacks-block-height,
        ip-hash: "anonymous",  ;; In production would hash actual IP
        purpose: purpose,
        duration: u0,
        data-downloaded: u0
      }
    )
    
    ;; Update dataset access count
    (map-set research-datasets { dataset-id: dataset-id }
      {
        title: (get title dataset-data),
        owner: (get owner dataset-data),
        institution-id: (get institution-id dataset-data),
        description: (get description dataset-data),
        keywords: (get keywords dataset-data),
        data-hash: (get data-hash dataset-data),
        data-size: (get data-size dataset-data),
        file-format: (get file-format dataset-data),
        license-type: (get license-type dataset-data),
        status: (get status dataset-data),
        created-date: (get created-date dataset-data),
        last-modified: (get last-modified dataset-data),
        access-count: (+ (get access-count dataset-data) u1),
        citation-count: (get citation-count dataset-data),
        embargo-until: (get embargo-until dataset-data),
        public: (get public dataset-data)
      }
    )
    
    ;; Update researcher reputation
    (update-researcher-reputation tx-sender "data-access" u1)
    
    (var-set next-usage-id (+ usage-id u1))
    (var-set total-data-shared (+ (var-get total-data-shared) u1))
    
    (ok {
      access-granted: true,
      usage-id: usage-id,
      access-date: stacks-block-height
    })
  )
)

;; Record citation
(define-public (record-citation (dataset-id uint) (citing-publication (string-ascii 200)) (authors (string-ascii 300)) (journal (string-ascii 100)) (doi (string-ascii 100)) (citation-type (string-ascii 50)))
  (let ((dataset-data (unwrap! (map-get? research-datasets { dataset-id: dataset-id }) ERR_DATASET_NOT_FOUND))
        (citation-id (var-get next-citation-id))
        (impact-score (calculate-citation-impact citation-type journal)))
    
    (asserts! (> (len citing-publication) u10) ERR_INVALID_CITATION)
    (asserts! (> (len authors) u5) ERR_INVALID_CITATION)
    
    ;; Record citation
    (map-set citation-records { citation-id: citation-id }
      {
        dataset-id: dataset-id,
        citing-publication: citing-publication,
        authors: authors,
        publication-date: stacks-block-height,
        journal: journal,
        doi: doi,
        citation-type: citation-type,
        verified: false  ;; Requires verification
      }
    )
    
    ;; Update dataset citation count
    (map-set research-datasets { dataset-id: dataset-id }
      {
        title: (get title dataset-data),
        owner: (get owner dataset-data),
        institution-id: (get institution-id dataset-data),
        description: (get description dataset-data),
        keywords: (get keywords dataset-data),
        data-hash: (get data-hash dataset-data),
        data-size: (get data-size dataset-data),
        file-format: (get file-format dataset-data),
        license-type: (get license-type dataset-data),
        status: (get status dataset-data),
        created-date: (get created-date dataset-data),
        last-modified: (get last-modified dataset-data),
        access-count: (get access-count dataset-data),
        citation-count: (+ (get citation-count dataset-data) u1),
        embargo-until: (get embargo-until dataset-data),
        public: (get public dataset-data)
      }
    )
    
    ;; Update owner's reputation
    (update-researcher-reputation (get owner dataset-data) "citation-received" impact-score)
    
    (var-set next-citation-id (+ citation-id u1))
    
    (ok {
      citation-id: citation-id,
      impact-score: impact-score,
      verification-required: true
    })
  )
)

;; Create research collaboration
(define-public (create-collaboration (title (string-ascii 200)) (lead-institution uint) (participating-institutions (list 10 uint)) (end-date (optional uint)) (agreement-hash (string-ascii 100)) (budget uint))
  (let ((collaboration-id (var-get next-collaboration-id)))
    (asserts! (verify-researcher-credentials tx-sender) ERR_INSUFFICIENT_VERIFICATION)
    (asserts! (is-some (map-get? research-institutions { institution-id: lead-institution })) ERR_INSTITUTION_NOT_FOUND)
    (asserts! (> (len title) u10) ERR_COLLABORATION_NOT_FOUND)
    
    (map-set research-collaborations { collaboration-id: collaboration-id }
      {
        title: title,
        lead-institution: lead-institution,
        participating-institutions: participating-institutions,
        lead-researcher: tx-sender,
        start-date: stacks-block-height,
        end-date: end-date,
        status: "active",
        shared-datasets: (list),
        agreement-hash: agreement-hash,
        budget: budget
      }
    )
    
    (var-set next-collaboration-id (+ collaboration-id u1))
    (ok collaboration-id)
  )
)

;; Read-only functions

;; Get research institution
(define-read-only (get-institution (institution-id uint))
  (map-get? research-institutions { institution-id: institution-id })
)

;; Get researcher profile
(define-read-only (get-researcher (researcher-id principal))
  (map-get? researcher-profiles { researcher-id: researcher-id })
)

;; Get dataset details
(define-read-only (get-dataset (dataset-id uint))
  (map-get? research-datasets { dataset-id: dataset-id })
)

;; Get data permission
(define-read-only (get-permission (permission-id uint))
  (map-get? data-permissions { permission-id: permission-id })
)

;; Get usage record
(define-read-only (get-usage-record (usage-id uint))
  (map-get? usage-records { usage-id: usage-id })
)

;; Get citation record
(define-read-only (get-citation (citation-id uint))
  (map-get? citation-records { citation-id: citation-id })
)

;; Get collaboration details
(define-read-only (get-collaboration (collaboration-id uint))
  (map-get? research-collaborations { collaboration-id: collaboration-id })
)

;; Get system statistics
(define-read-only (get-system-stats)
  {
    total-institutions: (- (var-get next-institution-id) u1),
    total-researchers: (var-get total-researchers),
    total-datasets: (var-get total-datasets),
    total-data-shared: (var-get total-data-shared),
    total-citations: (- (var-get next-citation-id) u1),
    total-collaborations: (- (var-get next-collaboration-id) u1)
  }
)

;; Get researcher impact summary
(define-read-only (get-researcher-impact (researcher-id principal))
  (match (map-get? researcher-profiles { researcher-id: researcher-id })
    researcher-data
      (some {
        reputation-score: (get reputation-score researcher-data),
        total-datasets: (get total-datasets researcher-data),
        total-citations: (get total-citations researcher-data),
        h-index: (if (> (get total-citations researcher-data) u0)
                    (/ (get total-citations researcher-data) (get total-datasets researcher-data))
                    u0),
        specialization: (get specialization researcher-data),
        verification-status: (get verification-status researcher-data)
      })
    none
  )
)

