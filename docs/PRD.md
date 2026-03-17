# PRD: Paperless Scholarship Disbursement System (PMSSS)

## 1) Document Control
- **Product/Project name:** PMSSS Paperless Scholarship Disbursement System (PP-SDS)
- **Version:** v1.0
- **Owner:** Product/Program Management (PMSSS)
- **Primary stakeholders:** PMSSS Admin Authority, Finance/Accounts, Institutes, Students, Audit, Helpdesk
- **Target launch:** Phase 1 in 4–6 months (configurable)

> **Assumption:** PMSSS disburses scholarship components to **students** (maintenance/allowance) and **institutions** (tuition/fee reimbursement) via DBT (e.g., PFMS), with yearly/semester renewals and verification by institute + nodal authority.

---

## 2) Background & Problem Statement
Current scholarship processing relies on physical documents, manual verification, and offline sanction/disbursement steps, causing:
- Delays in disbursement and renewals
- High error rates (bank details, duplicates, eligibility)
- Limited transparency for students/institutes
- Heavy audit burden and weak traceability
- Inefficient reconciliation with payment systems

---

## 3) Goals & Objectives
### Primary goals
1. **End-to-end paperless processing**: application → verification → sanction → disbursement → audit trail.
2. **Faster and predictable disbursement** through workflow automation and PFMS (or equivalent) integration.
3. **Transparency & self-service tracking** for students/institutes.
4. **Improved compliance & auditability** with digital records and immutable logs.

### Non-goals (v1)
- New eligibility policy design (system implements policy; doesn’t redefine it)
- Replacing core banking rails (uses PFMS/NPCI/bank integrations)
- Full-fledged ERP for institutes

---

## 4) Success Metrics (KPIs)
- **TAT reduction:** Median time from “Claim Submitted” to “Disbursed” reduced by ≥50%
- **Paper elimination:** ≥95% applications processed without physical documents
- **Error reduction:** ≥60% reduction in rejected payments due to bank/account validation
- **Transparency:** ≥80% students can view real-time status and payment references
- **Audit readiness:** 100% transactions have complete digital trail (who/what/when)

---

## 5) Users & Personas
1. **Student Applicant**
   - Applies, uploads documents, eKYC, tracks status, submits renewal, raises grievance.
2. **Institute Nodal Officer (INO)**
   - Verifies admission/attendance, submits fee claim, confirms student details.
3. **Institute Finance Officer**
   - Confirms fee structure, bank details of institute, reconciles receipts.
4. **State/UT/Nodal Verifier**
   - Validates domicile/category/reservation/eligibility where applicable.
5. **PMSSS Admin / Sanctioning Authority**
   - Reviews, sanctions, manages budgets, exceptions.
6. **Finance Disbursement Operator**
   - Pushes batches to PFMS, handles failures/retries, reconciles.
7. **Auditor**
   - Reviews logs, sanction orders, payment proofs.
8. **Helpdesk**
   - Handles tickets, resets, escalation, communication templates.

---

## 6) Scope (v1)
### In scope
- Online application + renewal
- Digital document collection + validation
- Multi-level verification workflow (student → institute → nodal → PMSSS)
- Sanction generation + eSign (optional but recommended)
- Disbursement batching + PFMS integration
- Split disbursement (student + institute) if policy requires
- Notifications (SMS/Email/In-app)
- Dashboards, MIS reports, reconciliation reports
- Grievance/ticketing module
- Role-based access control (RBAC) + audit logs

### Out of scope
- Mobile app (web responsive included; native app can be Phase 2)
- Biometric-only flows (can integrate later)
- Institute internal accounting automation

---

## 7) Key User Journeys (High-level)
### 7.1 New Application (Student)
1. Register/Login (OTP + password; optional SSO)
2. Profile creation (personal, academic, address)
3. eKYC (Aadhaar/DigiLocker-based or alternate KYC)
4. Add bank account + validate (penny drop / PFMS validation)
5. Upload documents (admission proof, marksheets, domicile, etc.)
6. Submit application → system assigns Application ID
7. Track status and respond to queries/defects

### 7.2 Institute Verification + Claim
1. INO views pending applications mapped to institute
2. Verifies admission/seat/course details + attendance baseline
3. Raises deficiency/query or approves
4. Institute submits **fee claim** (tuition/fee components + structure)
5. Student confirms key details (optional gate before sanction)

### 7.3 Sanction + Disbursement
1. PMSSS authority reviews eligibility + budget availability
2. Generates sanction order (PDF + digitally signed)
3. Finance operator creates payment batch
4. Push to PFMS → receive ACK/UTR/status
5. Auto-update application/payment status
6. Handle failures (bank invalid, dormant, name mismatch) with retry workflow

### 7.4 Renewal
1. Student applies for renewal; prefilled data
2. Institute confirms attendance and academic performance
3. Sanction + disbursement repeats with reduced documentation

---

## 8) Functional Requirements (FR)

### 8.1 Authentication & User Management
- **FR-1:** OTP-based signup/login; optional password + MFA for admins
- **FR-2:** RBAC roles: Student, INO, Institute Finance, Nodal Verifier, Admin, Finance Ops, Auditor, Helpdesk
- **FR-3:** Institute onboarding: verified institute master data; nodal officer mapping
- **FR-4:** Account recovery + secure session management

### 8.2 Application & Profile Module
- **FR-5:** Student profile: demographics, category, domicile, academic history
- **FR-6:** Program selection: institute/course/branch/year as per PMSSS rules
- **FR-7:** Eligibility checks (rule engine): age/year, course type, institute type, cap limits, previous scholarship, duplicates
- **FR-8:** Draft-save and final submission with timestamp

### 8.3 Document Management (Paperless Core)
- **FR-9:** Upload documents (PDF/JPG/PNG), size limits, compression
- **FR-10:** Document checklist configurable by scheme/year/category
- **FR-11:** DigiLocker fetch (where possible) for marksheets/certificates
- **FR-12:** OCR-assisted extraction (optional) + manual verification
- **FR-13:** Document versioning + “deficiency” re-upload flow
- **FR-14:** Tamper-evident storage (hashing) + retention policy

### 8.4 Verification Workflow
- **FR-15:** Configurable workflow steps (Institute → Nodal → Admin)
- **FR-16:** SLA timers and escalation matrix
- **FR-17:** Query/deficiency mechanism: comments, required fixes, attachments
- **FR-18:** Bulk verification actions for institutes (with safeguards)
- **FR-19:** Conflict handling (e.g., mismatch between student and institute data)

### 8.5 Fee Claim & Components (if applicable)
- **FR-20:** Institute submits fee claim by student/semester/year with fee head breakdown
- **FR-21:** Policy-driven caps and validations (max tuition, admissible heads)
- **FR-22:** Student confirmation step (optional but recommended)
- **FR-23:** Auto-calc payable amounts (student component vs institute component)

### 8.6 Sanction & Approval
- **FR-24:** Sanction proposal queue with filters (state, institute, course, amount)
- **FR-25:** Sanction order generation (unique number, scheme year, beneficiary list)
- **FR-26:** Digital signing: eSign/DSC integration for authorized signatories
- **FR-27:** Budget controls: allocation, utilization, pending liability, alerts
- **FR-28:** Approval matrix (maker-checker) for high-value sanctions

### 8.7 Disbursement & Payment Processing
- **FR-29:** Payment batch creation (by sanction, district, institute, component)
- **FR-30:** PFMS (or equivalent) API/file integration:
  - Beneficiary validation
  - Payment initiation
  - Status pull (success/fail/pending)
- **FR-31:** Support split payments:
  - Student bank account (maintenance)
  - Institute bank account (tuition reimbursement)
- **FR-32:** Failure handling workflows:
  - Reason capture (IFSC invalid, account closed, name mismatch)
  - Correct & retry
  - Partial success handling (student paid, institute failed)
- **FR-33:** Auto store UTR/transaction reference and generate payment advice

### 8.8 Reconciliation & Accounting Support
- **FR-34:** Daily reconciliation report (initiated vs credited vs failed)
- **FR-35:** Exportable formats (CSV/PDF), sanction-wise and institute-wise
- **FR-36:** Ledger-style views for auditors and finance ops

### 8.9 Notifications & Communication
- **FR-37:** Event-based notifications: submission, deficiency, approval, sanction, payment success/failure
- **FR-38:** Templates in multiple languages (configurable)
- **FR-39:** Broadcast notices and deadlines to institutes/students

### 8.10 Grievance / Helpdesk
- **FR-40:** Ticket creation with category (payment issue, eligibility, document, institute)
- **FR-41:** SLA, assignment, escalation, internal notes
- **FR-42:** Attachments and resolution communication log

### 8.11 Dashboards & MIS
- **FR-43:** Admin dashboard: applications pipeline, pending by stage, SLA breaches
- **FR-44:** Finance dashboard: sanctioned vs paid, failure rates, retry queue
- **FR-45:** Institute dashboard: pending verifications, deficiency stats
- **FR-46:** Reports: state-wise, institute-wise, gender/category, course-wise, year-wise
- **FR-47:** Audit report pack: user actions, approvals, sanctions, payment proofs

### 8.12 Admin & Configuration
- **FR-48:** Scheme configuration per academic year:
  - Eligibility rules, document checklists, fee caps, workflow steps
- **FR-49:** Master data management:
  - Institutes, courses, states/UT, banks/IFSC, academic years
- **FR-50:** Access control management + permission reviews
- **FR-51:** Blacklist/duplicate controls (PAN/Aadhaar/bank account rules as per policy)

---

## 9) Non-Functional Requirements (NFR)
- **Security:** TLS 1.2+, encryption at rest, OWASP Top 10 controls, secure file scanning
- **Privacy:** Data minimization, consent capture, masking sensitive fields, role-based visibility
- **Compliance:** Government security guidelines (as applicable), audit logs non-editable
- **Availability:** 99.5% uptime (excluding scheduled maintenance)
- **Performance:**  
  - 95% of pages < 3 seconds on broadband  
  - Bulk upload/verification supports large institute volumes
- **Scalability:** Support peak cycles (application deadlines, sanction windows)
- **Observability:** Central logs, metrics, alerts; trace payment batch failures
- **Accessibility:** WCAG 2.1 AA (recommended)

---

## 10) Integrations
- **PFMS (or equivalent DBT platform):** beneficiary validation, payment initiation, status
- **SMS/Email gateway:** OTP + notifications
- **DigiLocker:** document fetch/verification (where applicable)
- **eSign/DSC provider:** sanction order signing
- **IFSC/bank validation service:** IFSC lookup, account verification (policy-dependent)
- **SSO (optional):** Government identity provider if mandated

---

## 11) Data Entities (High-level)
- Student (profile, identifiers, contact)
- Application (year, status, eligibility outputs)
- Documents (type, storage ref, hash, verification status)
- Institute (master, bank details, nodal users)
- Verification record (level, outcome, comments, timestamps)
- Fee claim (heads, caps, payable amounts)
- Sanction order (number, signatory, pdf, list of beneficiaries)
- Payment batch (batch id, total amount, PFMS refs)
- Payment transaction (beneficiary, component, status, UTR, failure reason)
- Grievance ticket (category, messages, SLA)

---

## 12) Permissions (Example RBAC)
- **Student:** create/submit application, upload docs, view status/payments, raise tickets
- **INO:** view mapped students, verify admission, raise queries, approve, submit claims
- **Institute Finance:** manage institute bank details (with approval), view payments, reconcile
- **Nodal Verifier:** verify eligibility attributes, recommend approve/reject
- **Admin:** configure scheme, final approve, issue sanctions
- **Finance Ops:** create batches, push to PFMS, manage retries, reconciliation
- **Auditor:** read-only access to all records + audit trail exports
- **Helpdesk:** view limited profile, manage tickets, no sanction/payment privileges

---

## 13) Risks & Mitigations
- **Incorrect bank details causing payment failures** → pre-validation + retry workflows + clear failure reasons
- **Duplicate beneficiaries** → dedupe rules (Aadhaar/bank/mobile), anomaly detection, manual review queue
- **Institute delays in verification** → SLA tracking + escalation + bulk tools + reminders
- **Integration downtime (PFMS/DigiLocker)** → queue-based async processing + retries + fallback status polling
- **Data privacy concerns** → masking, consent, strict RBAC, periodic access reviews

---

## 14) Milestones (Suggested)
1. **Discovery & policy mapping (2–3 weeks):** rules, documents, workflows, payment components
2. **MVP build (8–10 weeks):** application, documents, verification, dashboards
3. **Disbursement integration (4–6 weeks):** sanctions, batching, PFMS, reconciliation
4. **Pilot (4 weeks):** limited institutes/states, real disbursement cycle
5. **Full rollout:** scale + hardening + audit pack

---

## 15) MVP Definition (What must ship first)
- Student application + document upload + deficiency loop
- Institute verification
- Admin approval + sanction PDF generation
- Payment batch export/import OR PFMS API integration (at least one)
- Payment status tracking + notifications
- Audit logs + basic MIS
