create type user_status as enum ('ACTIVE','SUSPENDED','DELETED');

create type application_status as enum (
  'DRAFT','SUBMITTED',
  'PENDING_INSTITUTE','DEFICIENCY_STUDENT','DEFICIENCY_INSTITUTE',
  'PENDING_NODAL','PENDING_PMSSS',
  'APPROVED','REJECTED','CANCELLED',
  'SANCTIONED','PAYMENT_IN_PROGRESS','PAID','PAYMENT_FAILED','ON_HOLD'
);

create type doc_status as enum ('UPLOADED','UNDER_REVIEW','VERIFIED','REJECTED','SUPERSEDED');
create type verification_outcome as enum ('APPROVED','REJECTED','DEFICIENT','ON_HOLD');

create type payment_component as enum ('STUDENT_MAINTENANCE','INSTITUTE_TUITION','OTHER');
create type payment_status as enum ('CREATED','SENT','ACKED','SUCCESS','FAILED','REVERSED','CANCELLED');

create type ticket_status as enum ('OPEN','IN_PROGRESS','RESOLVED','CLOSED','REJECTED');
create type notif_channel as enum ('SMS','EMAIL','IN_APP');

create table users (
  id uuid primary key default gen_random_uuid(),
  sso_subject text unique,                 -- Keycloak subject / SSO ID
  username text unique,
  full_name text not null,
  email citext,
  mobile text,
  status user_status not null default 'ACTIVE',
  last_login_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_users_mobile on users(mobile);

create table roles (
  id uuid primary key default gen_random_uuid(),
  code text unique not null,      -- STUDENT, INSTITUTE_NO, ADMIN, FINANCE_OPS, AUDITOR, HELPDESK
  name text not null
);

create table user_roles (
  user_id uuid references users(id) on delete cascade,
  role_id uuid references roles(id) on delete cascade,
  primary key (user_id, role_id)
);

create table academic_years (
  id uuid primary key default gen_random_uuid(),
  code text unique not null,        -- e.g., 2025-26
  start_date date not null,
  end_date date not null
);

create table schemes (
  id uuid primary key default gen_random_uuid(),
  code text unique not null,        -- PMSSS
  name text not null
);

create table scheme_years (
  id uuid primary key default gen_random_uuid(),
  scheme_id uuid not null references schemes(id),
  academic_year_id uuid not null references academic_years(id),
  application_open_at timestamptz,
  application_close_at timestamptz,
  is_active boolean not null default false,
  unique (scheme_id, academic_year_id)
);

create table institutes (
  id uuid primary key default gen_random_uuid(),
  institute_code text unique,
  name text not null,
  address_line1 text,
  city text,
  state_ut text,
  pincode text,
  institute_type text,             -- Govt/Private/etc (configurable)
  status text not null default 'ACTIVE',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table institute_users (
  institute_id uuid references institutes(id) on delete cascade,
  user_id uuid references users(id) on delete cascade,
  designation text,                -- Nodal Officer, Finance Officer
  is_primary boolean not null default false,
  primary key (institute_id, user_id)
);

create table courses (
  id uuid primary key default gen_random_uuid(),
  course_code text unique,
  name text not null,
  level text,                      -- UG/PG
  duration_years int
);

create table institute_courses (
  id uuid primary key default gen_random_uuid(),
  institute_id uuid not null references institutes(id),
  course_id uuid not null references courses(id),
  branch text,
  is_active boolean not null default true,
  unique (institute_id, course_id, branch)
);

create table students (
  id uuid primary key default gen_random_uuid(),
  user_id uuid unique references users(id) on delete cascade,
  dob date,
  gender text,
  category text,
  domicile_state_ut text,

  -- Do NOT store raw Aadhaar; store token/reference + hash for dedupe (policy dependent)
  aadhaar_ref text,                -- reference/token from eKYC vault/provider
  aadhaar_hash bytea,              -- SHA-256 hash of normalized Aadhaar (optional)
  pan_hash bytea,                  -- SHA-256 hash of PAN (optional)

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_students_aadhaar_hash on students(aadhaar_hash);

create table bank_accounts (
  id uuid primary key default gen_random_uuid(),
  owner_type text not null check (owner_type in ('STUDENT','INSTITUTE')),
  owner_id uuid not null,  -- references students(id) or institutes(id) by owner_type
  account_holder_name text not null,
  account_number_enc text not null, -- encrypted at app layer / KMS
  ifsc text not null,
  bank_name text,
  is_verified boolean not null default false,
  verification_ref text,           -- penny-drop / PFMS validation reference
  verified_at timestamptz,
  created_at timestamptz not null default now()
);
create index idx_bank_accounts_owner on bank_accounts(owner_type, owner_id);
create index idx_bank_accounts_ifsc on bank_accounts(ifsc);

create table applications (
  id uuid primary key default gen_random_uuid(),
  application_no bigserial unique,   -- human-friendly
  scheme_year_id uuid not null references scheme_years(id),

  student_id uuid not null references students(id),
  institute_course_id uuid not null references institute_courses(id),

  application_type text not null check (application_type in ('FRESH','RENEWAL')),
  renewal_of_application_id uuid references applications(id),

  status application_status not null default 'DRAFT',

  submitted_at timestamptz,
  current_owner_role text,          -- e.g., INSTITUTE_NO, NODAL, PMSSS
  last_action_at timestamptz,

  -- snapshot fields for audit/immutability at time of submission
  student_snapshot jsonb,           -- name, address, etc
  academic_snapshot jsonb,          -- year/sem, marks, etc
  eligibility_snapshot jsonb,       -- rule engine outputs, reasons

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  unique (scheme_year_id, student_id, application_type) deferrable initially immediate
);
create index idx_applications_status on applications(status);
create index idx_applications_scheme_year on applications(scheme_year_id);
create index idx_applications_institute_course on applications(institute_course_id);
create index idx_applications_student on applications(student_id);

create table document_types (
  id uuid primary key default gen_random_uuid(),
  scheme_year_id uuid not null references scheme_years(id),
  code text not null,                 -- DOMICILE, ADMISSION_LETTER, MARKSHEET, etc
  name text not null,
  is_required boolean not null default true,
  allowed_mime text[] not null default array['application/pdf','image/jpeg','image/png'],
  max_size_bytes int not null default 2097152,
  unique (scheme_year_id, code)
);

create table application_documents (
  id uuid primary key default gen_random_uuid(),
  application_id uuid not null references applications(id) on delete cascade,
  document_type_id uuid not null references document_types(id),
  status doc_status not null default 'UPLOADED',
  verified_by uuid references users(id),
  verified_at timestamptz,
  verification_notes text,
  created_at timestamptz not null default now(),
  unique (application_id, document_type_id)
);

create table document_files (
  id uuid primary key default gen_random_uuid(),
  application_document_id uuid not null references application_documents(id) on delete cascade,
  version_no int not null,
  storage_provider text not null default 'S3',
  storage_bucket text not null,
  storage_key text not null,          -- object key
  original_filename text not null,
  mime_type text not null,
  size_bytes bigint not null,
  sha256 bytea not null,              -- tamper evidence
  uploaded_by uuid references users(id),
  uploaded_at timestamptz not null default now(),
  is_current boolean not null default true,
  unique (application_document_id, version_no)
);
create index idx_doc_files_current on document_files(application_document_id, is_current);

create table verifications (
  id uuid primary key default gen_random_uuid(),
  application_id uuid not null references applications(id) on delete cascade,
  level text not null,                -- INSTITUTE, NODAL, PMSSS
  outcome verification_outcome not null,
  remarks text,
  decided_by uuid not null references users(id),
  decided_at timestamptz not null default now()
);
create index idx_verifications_app on verifications(application_id);
create index idx_verifications_level on verifications(level);

create table deficiencies (
  id uuid primary key default gen_random_uuid(),
  application_id uuid not null references applications(id) on delete cascade,
  raised_by uuid not null references users(id),
  raised_at timestamptz not null default now(),
  assigned_to text not null check (assigned_to in ('STUDENT','INSTITUTE')),
  due_at timestamptz,
  status text not null default 'OPEN' check (status in ('OPEN','PARTIALLY_FIXED','FIXED','CLOSED')),
  summary text
);

create table deficiency_items (
  id uuid primary key default gen_random_uuid(),
  deficiency_id uuid not null references deficiencies(id) on delete cascade,
  field_path text,                    -- e.g. "bank.ifsc" or "documents.DOMICILE"
  message text not null,
  resolved_at timestamptz
);

create table fee_claims (
  id uuid primary key default gen_random_uuid(),
  application_id uuid not null references applications(id) on delete cascade,
  term text not null,                 -- SEM1/SEM2/YEAR1 etc
  submitted_by uuid not null references users(id),
  submitted_at timestamptz not null default now(),
  status text not null default 'SUBMITTED' check (status in ('SUBMITTED','APPROVED','REJECTED')),
  total_claimed numeric(12,2) not null default 0,
  total_admissible numeric(12,2) not null default 0
);

create table fee_claim_items (
  id uuid primary key default gen_random_uuid(),
  fee_claim_id uuid not null references fee_claims(id) on delete cascade,
  fee_head text not null,             -- TUITION, HOSTEL, etc
  amount_claimed numeric(12,2) not null,
  amount_admissible numeric(12,2) not null
);
create index idx_fee_claims_app on fee_claims(application_id);

create table sanction_orders (
  id uuid primary key default gen_random_uuid(),
  sanction_no bigserial unique,
  scheme_year_id uuid not null references scheme_years(id),
  created_by uuid not null references users(id),
  created_at timestamptz not null default now(),
  approved_by uuid references users(id),
  approved_at timestamptz,
  status text not null default 'DRAFT' check (status in ('DRAFT','APPROVED','CANCELLED')),

  total_beneficiaries int not null default 0,
  total_amount numeric(14,2) not null default 0,

  signed_pdf_bucket text,
  signed_pdf_key text,
  signed_pdf_sha256 bytea
);

create table sanction_lines (
  id uuid primary key default gen_random_uuid(),
  sanction_order_id uuid not null references sanction_orders(id) on delete cascade,
  application_id uuid not null references applications(id),
  component payment_component not null,
  payee_type text not null check (payee_type in ('STUDENT','INSTITUTE')),
  payee_id uuid not null,             -- students(id) or institutes(id)
  bank_account_id uuid references bank_accounts(id),

  amount numeric(12,2) not null,
  remarks text,
  unique (sanction_order_id, application_id, component, payee_type)
);
create index idx_sanction_lines_app on sanction_lines(application_id);

create table payment_batches (
  id uuid primary key default gen_random_uuid(),
  batch_no bigserial unique,
  scheme_year_id uuid not null references scheme_years(id),
  sanction_order_id uuid references sanction_orders(id),
  created_by uuid not null references users(id),
  created_at timestamptz not null default now(),
  status payment_status not null default 'CREATED',
  total_lines int not null default 0,
  total_amount numeric(14,2) not null default 0,

  gateway text not null default 'PFMS',
  gateway_batch_ref text,             -- PFMS file name / request id
  last_synced_at timestamptz
);

create table payment_transactions (
  id uuid primary key default gen_random_uuid(),
  payment_batch_id uuid not null references payment_batches(id) on delete cascade,
  sanction_line_id uuid not null references sanction_lines(id),
  application_id uuid not null references applications(id),

  payee_type text not null check (payee_type in ('STUDENT','INSTITUTE')),
  payee_id uuid not null,
  bank_account_id uuid not null references bank_accounts(id),

  amount numeric(12,2) not null,
  status payment_status not null default 'CREATED',

  gateway text not null default 'PFMS',
  gateway_txn_ref text,               -- PFMS txn id
  utr text,                           -- bank UTR when success
  failure_code text,
  failure_reason text,

  initiated_at timestamptz,
  acked_at timestamptz,
  completed_at timestamptz
);
create index idx_pay_txn_batch on payment_transactions(payment_batch_id);
create index idx_pay_txn_status on payment_transactions(status);
create index idx_pay_txn_app on payment_transactions(application_id);

create table payment_status_history (
  id uuid primary key default gen_random_uuid(),
  payment_transaction_id uuid not null references payment_transactions(id) on delete cascade,
  old_status payment_status,
  new_status payment_status not null,
  changed_by uuid references users(id),
  changed_at timestamptz not null default now(),
  notes text,
  gateway_payload jsonb
);

create table notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references users(id) on delete cascade,
  channel notif_channel not null,
  template_code text not null,
  payload jsonb,
  status text not null default 'QUEUED' check (status in ('QUEUED','SENT','FAILED')),
  provider_ref text,
  error text,
  created_at timestamptz not null default now(),
  sent_at timestamptz
);
create index idx_notifications_user on notifications(user_id, created_at desc);

create table tickets (
  id uuid primary key default gen_random_uuid(),
  ticket_no bigserial unique,
  created_by uuid not null references users(id),
  application_id uuid references applications(id),
  category text not null,            -- PAYMENT, DOCUMENT, ELIGIBILITY, INSTITUTE, OTHER
  status ticket_status not null default 'OPEN',
  priority text not null default 'P3' check (priority in ('P1','P2','P3')),
  subject text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  assigned_to uuid references users(id)
);

create table ticket_messages (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references tickets(id) on delete cascade,
  sender_id uuid not null references users(id),
  message text not null,
  attachments jsonb,                 -- list of storage refs if needed
  sent_at timestamptz not null default now()
);
create index idx_tickets_app on tickets(application_id);

create table audit_logs (
  id uuid primary key default gen_random_uuid(),
  at timestamptz not null default now(),
  actor_user_id uuid references users(id),
  actor_role text,
  action text not null,              -- e.g., APPLICATION_SUBMITTED, DOC_VERIFIED, PAYMENT_RETRY
  entity_type text not null,         -- APPLICATION, DOCUMENT, SANCTION, PAYMENT
  entity_id uuid,
  ip inet,
  user_agent text,
  metadata jsonb
);
create index idx_audit_entity on audit_logs(entity_type, entity_id, at desc);
create index idx_audit_actor on audit_logs(actor_user_id, at desc);
