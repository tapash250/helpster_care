# HELPSTER CARE — Unified Engineering Constitution & Master Architecture Blueprint (v2.0.0)

> **Project:** Helpster Care (Unified Humanitarian Patient Case Management + Multi-Tenant Document, Billing & Clinical AI Suite)
> **Version:** 2.0.0 (Merged Master Edition)
> **Status:** Authoritative
> **Owner:** Dr. Tapash Paul
> **Applies To:** ChatGPT, Claude Code, Gemini CLI, Cursor AI, Cline, Roo Code, GitHub Copilot, Codex, Windsurf, and any future AI coding assistant.

---

## 1. Executive Synthesis & Conflict Resolution

This document merges the unique strengths of five prior Helpster Care and Invoker artifacts into a single, contradiction-free engineering contract:

1. **`AGENTS.md` (v1.0.0):** Enterprise Clean Architecture constitution, RBAC + ReBAC + RLS security model, 17 AI slash commands, RPO/RTO disaster recovery, performance budgets, and pre-merge checklists.
2. **Flutter/Supabase Repo Scaffold (`260a1a1c-...tar`):** Pinned Flutter 3.35+ / Riverpod 3 / Drift / PowerSync / Supabase stack, scoped `powersync/sync_rules.yaml`, 5 ADRs, GitHub Actions CI, `CODEOWNERS`, and English/Bangla `.arb` localization.
3. **Native Android Prototype (`helpster-care-prototype-debug.apk`):** Proven 7-role RBAC/ReBAC UX, hospital-scoped Staff Chat (1:1 + Group), all 10 interactive AI Clinical Copilot modules, custom tactile widgets (`BedGridView`, `StripedCapsuleChartView`, `GlowingThemeToggleView`), Google OAuth + bilingual EN/BN switching, and persistent SQLite offline mutation queue.
4. **Master AI SaaS Prompt (`Heloster Care App Prompt.docx`):** Multi-tenant SaaS architecture (100+ tenants), structured JSON AI tool-calling, voice-to-tool commands, Bangladesh-aligned AI Prescription Generator, OpenRouter multi-model routing, customizable JSON/CSS templates, usage quotas, and multi-format + bulk ZIP export.
5. **Invoker Full-Stack PWA (`invoker_pwa.tar.gz.tar`):** Working multi-company/branch switching, Bangladesh payment rails (**Cash with change calculation, bKash, Nagad, Card**), offline client-side PDF generation with **embedded QR codes**, auto-numbering, live preview, SES-ready email logging, cloud storage usage tracking, and installable PWA / real-time sync fallback.

### Architectural Conflict Resolution Matrix

Where the five source files previously conflicted, the following binding decisions govern v2.0.0:

| Conflict Area | Previous Divergence | Unified v2.0.0 Binding Decision |
| :--- | :--- | :--- |
| **Local Offline Database** | PowerSync + Drift (`AGENTS.md` / scaffold) vs. Isar NoSQL (`Prompt.docx`) vs. raw SQLite (APK) vs. IndexedDB (PWA) | **PowerSync + Drift (SQLite)** on Mobile/Desktop, with PowerSync Web (SQLite WASM/OPFS) or IndexedDB fallback on Web PWA. **Isar is retired.** |
| **Authoritative Backend DB** | Supabase PostgreSQL (`AGENTS.md` / `Prompt.docx`) vs. Cloudflare D1 SQLite (Invoker PWA) | **Supabase PostgreSQL** is the single source of truth with strict RLS. Cloudflare D1 is retired; R2/Supabase Storage rules unify under private Supabase Storage buckets with signed URLs. |
| **Client Framework** | Flutter (`AGENTS.md` / scaffold / `Prompt.docx`) vs. Native Java (APK) vs. Vanilla JS PWA (Invoker) | **Flutter 3.35+ / Dart 3.9+** targeting Android, iOS, and Web PWA (with Service Worker + `manifest.webmanifest` for installability). Native APK and Vanilla PWA serve as UX/feature reference implementations. |
| **Tenancy Scope** | Single-org multi-hospital (`AGENTS.md`) vs. 100+ multi-tenant SaaS (`Prompt.docx` / Invoker) | **Hierarchical Multi-Tenancy:** `Tenant (Charity / Organization)` → `Hospital / Company` → `Branch / Department / Ward / Bed`. |
| **AI Execution & Keys** | Direct OpenRouter calls (`Prompt.docx`) vs. Edge Function security (`AGENTS.md`) | **Supabase Edge Function AI Proxy** calling OpenRouter (supporting org-level or encrypted BYOK keys, never exposing secrets in client code). |

---

## 2. Engineering Philosophy & Non-Negotiable Rules

### Priority Hierarchy

Every engineering decision must strictly obey this descending priority order:

1. Patient Safety
2. Data Integrity
3. Security
4. Privacy
5. Reliability
6. Maintainability
7. Scalability
8. Accessibility
9. Performance
10. Developer Convenience

### Ten Non-Negotiable Rules

- Never bypass Supabase Row-Level Security (RLS), even for administrators.
- Never expose Protected Health Information (PHI) in logs, crash reports, analytics, console output, or public URLs.
- Never hardcode secrets, API keys, or OpenRouter tokens in client code or Git.
- Never trust client validation—always revalidate in Edge Functions and PostgreSQL constraints.
- Never call Supabase, SQL, or external HTTP APIs directly from Flutter Widgets.
- Never let AI auto-modify clinical records or finalize prescriptions without mandatory licensed clinician verification.
- Never commit failing tests or merge with Dart analyzer warnings.
- Never disable immutable audit logging.
- Never skip code review or ignore offline synchronization conflicts.
- Never use public storage buckets for medical records or generated patient documents.

### Development Lifecycle

Every feature follows this strict sequence (never start with UI; always start with the domain model):

1. Requirements → 2. Architecture & ADR → 3. Database Schema & RLS → 4. PowerSync Sync Rules → 5. Edge Functions → 6. Repository & Datasources → 7. Riverpod Controllers → 8. Material 3 UI & Tactile Widgets → 9. Unit/Widget/Integration Tests → 10. Documentation & Review → 11. Deployment.

---

## 3. Unified Technology Stack

### Frontend (Android, iOS, Web PWA)

- **Core:** Flutter 3.35+, Dart 3.9+, Material 3 (exclusive; no Material 2 mixing).
- **State & Navigation:** Riverpod 3 (`flutter_riverpod`, `riverpod_annotation`, `hooks_riverpod`) and `go_router` exclusively (no Bloc, GetX, Provider, or `Navigator.push`).
- **Models & Local Sync:** `freezed`, `json_serializable`, `drift`, `powersync`, `sqlite3_flutter_libs`, `flutter_secure_storage`.
- **Charts, Media & Voice:** `syncfusion_flutter_charts`, `camera`, `image_picker`, `file_picker`, `flutter_svg`, `cached_network_image`, `speech_to_text`.
- **Offline Document & QR Export:** `pdf` (DavBfr) for offline client-side print-ready PDFs, `qr_flutter` for embedded verification QR codes, `docx_template` / `archive` for DOCX & bulk ZIP export, canvas raster export for PNG/JPG.
- **Web PWA Parity:** `manifest.webmanifest`, installable icons (192px / 512px), Service Worker caching shell assets, and offline mutation queue persistence.

### Backend & AI Infrastructure

- **Platform:** Supabase (Auth with Email + Google OAuth + Biometric re-auth, PostgreSQL, Private Storage, Realtime, Edge Functions, Scheduled Cron Jobs, Database Triggers).
- **Offline Sync Engine:** PowerSync Server (plus Realtime / SSE fallback for live dashboard counters, approvals, and staff chat).
- **AI Gateway:** Supabase Edge Function proxy → **OpenRouter API** with tiered model routing:
  - *Primary Clinical & Complex Reasoning:* `meta-llama/llama-3.1-70b-instruct` (or upgraded equivalent).
  - *Backup / Multimodal / Fast Reasoning:* `google/gemini-flash-1.5` (or current Gemini Flash tier).
  - *Lightweight Structured JSON Tasks:* `mistralai/mixtral-8x7b-instruct`.
- **Transactional Email:** SES / Resend-ready Supabase Edge Function with full `email_logs` audit trail.
- **CI/CD & Governance:** GitHub Actions (`.github/workflows/ci.yaml`), `CODEOWNERS`, Semantic Versioning (`MAJOR.MINOR.PATCH`), Docker, TypeScript, SQL.

---

## 4. Clean Architecture & 18-Module Feature-First Structure

Dependencies always point downward:

`Presentation (Widgets/Screens)` → `Controller (Riverpod Notifier)` → `Repository` → `Local Datasource (Drift/PowerSync)` + `Remote Datasource (Supabase/Edge Functions)` → `PostgreSQL (Source of Truth)`.

### Complete 18-Module Directory Map

```text
lib/
├── app/
│   ├── app.dart
│   ├── router/app_router.dart          # GoRouter + Auth/RBAC guards
│   ├── theme/                          # app_theme, color_scheme, typography, spacing, radius, animations, theme_extensions
│   └── localization/                   # l10n.yaml, app_en.arb, app_bn.arb
├── core/                               # config, constants, environment, exceptions, logging, network, security, utils
├── shared/                             # models, providers, repositories, services, widgets (tactile & common UI)
└── features/
    ├── authentication/                 # Email, Google OAuth, Biometric, multi-device sessions, logout-all
    ├── dashboard/                      # Independent KPI widgets, 7-day charts, tenant/hospital switcher, activity feed
    ├── patients/                       # Registration, PAT-YYYY-NNNNNN IDs, search, case pipeline
    ├── patient_timeline/               # Append-only operational history (separate from compliance audit)
    ├── treatments/                     # Conservative & surgical treatments, OT schedules, follow-ups
    ├── hospitals/                      # Partner hospitals, branches, departments, wards, interactive Bed Map
    ├── doctors/                        # Clinician profiles, specialties, hospital/patient assignments
    ├── approvals/                      # Multi-stage charity approval desk with separation of duties
    ├── documents/                      # Medical document vault (prescriptions, labs, CT/MRI/X-Ray, bills, consent)
    ├── document_studio/                # [Merged] AI & Manual Invoice, Report, Certificate, Prescription generator + QR PDF/DOCX/ZIP
    ├── payments/                       # [Merged] Cash (with change calc), bKash, Nagad, Card, paid/due auto-sync, receipts
    ├── staff_chat/                     # [Merged] Hospital-scoped 1:1 DMs, +Group channels, staff directory, unread badges
    ├── ai_copilot/                     # [Merged] 10 Clinical AI modules + JSON tool-calling + Voice commands + OCR gate
    ├── notifications/                  # Critical, warning, info, approval, follow-up & export alerts
    ├── reports/                        # Patient, hospital, treatment, disease, expense & donor reports (PDF/Excel/CSV)
    ├── analytics/                      # Materialized-view trends, occupancy, LOS, approval velocity, AI quota stats
    ├── audit/                          # Immutable compliance audit trail (old/new values, actor, device, IP, Edge Function)
    └── settings/                       # Tenant/company branding, templates, theme toggle, language (EN/BN), offline sync controls
```

Every feature folder maintains the standard Clean Architecture subfolders: `controllers/`, `datasources/local/`, `datasources/remote/`, `models/`, `providers/`, `repositories/`, `routes/`, `screens/`, `services/`, `states/`, `validators/`, `widgets/`, and `README.md`.

### Protected Files

Modifications require explicit architectural justification and an ADR: `pubspec.yaml`, `analysis_options.yaml`, `AGENTS.md`, `README.md`, `supabase/config.toml`, `powersync/sync_rules.yaml`, database migrations, RLS policies, theme tokens, and router guards.

---

## 5. Security, Multi-Tenancy, RBAC + ReBAC + RLS

### Defense-in-Depth Authorization Chain

Every operation must pass all layers:
`Flutter PermissionGate` → `Controller Validation` → `Repository Check` → `Edge Function JWT & Permission Check` → `Supabase RLS Helper Functions` → `PostgreSQL Constraints`.

### Hierarchical Multi-Tenancy & Role Matrix

- **Tenant & Organization Switching:** Users may belong to multiple tenants/companies/hospitals via `memberships` / `user_hospital_assignments` and switch active context via a top-bar switcher without logging out.
- **7-Role RBAC Hierarchy** (permissions stored in DB as `module.action`, never hardcoded or baked into stale JWTs):

| Role | Scope (ReBAC / RLS) | Primary Capabilities |
| :--- | :--- | :--- |
| **Super Admin** | Global (all tenants & hospitals) | Full system governance, cross-hospital visibility, cross-hospital staff channels, hospital/tenant creation, final approvals, destructive deletes. |
| **Admin** | Assigned tenant / hospital(s) | Approvals/rejections (separation of duties), bed & facility management, team invitations & role changes, company branding, financial/payment oversight. |
| **Case Manager** | Assigned hospital & patients | Case coordination, intake review, document collection, follow-up tracking, staff chat, AI clinical summaries. |
| **Field Officer** | Assigned hospital & outreach | Rapid offline patient registration, field intake, photo/document capture, follow-up reminders. |
| **Doctor** | Assigned hospital & patients | Diagnosis, conservative/surgical treatments, OT notes, AI prescription review & final sign-off, OCR verification. |
| **Volunteer** | Assigned hospital & patients | Basic intake support, logistics, document uploads, assigned patient chat. |
| **Compliance Auditor** | Assigned scope (Read-Only) | Read-only access to cases, immutable audit logs, fraud/anomaly scans, and compliance exports. |

### Authentication & Session Security

- **Auth Methods:** Email/password, **Google OAuth** (tenant & hospital bound), optional **Biometric Re-authentication**, and planned MFA.
- **Sessions:** Short-lived JWT access tokens (`sub`, `email`, `role_version`, `session_id` only—no permissions in JWT) + tracked refresh sessions supporting **multi-device session listing**, single-device logout, and **logout-all-devices**.
- **Storage Security:** Private buckets (`patients`, `avatars`, `hospital_documents`, `reports`, `exports`, `system`) using immutable UUID paths (`Storage/{tenant_id}/{module}/{uuid}`), MIME/size/checksum validation, client-side image compression + thumbnailing, and temporary signed URLs only.

---

## 6. Unified Feature Modules & Domain Specifications

### A. Clinical Case Management & Hospital Operations (from `AGENTS.md` + APK)

- **Patient Lifecycle (Enforced by Edge Functions):** `Registration` → `Document Collection` → `Case Review` → `Medical Review` → `Approval` → `Hospital Assignment` → `Admission` → `Treatment (Conservative / Surgical)` → `Follow-up` → `Discharge` → `Case Closure`.
- **Patient IDs:** Backend-generated, immutable, sequential (`PAT-2026-000001`). Never generated in Flutter.
- **Interactive Hospital & Bed Management:** Hospitals contain branches, departments, wards, operating theatres, and beds (`Available`, `Occupied`, `Reserved`, `Cleaning`, `Maintenance`). ICU and Reserved beds enforce lock guards against accidental reassignment; OT schedules enforce strict double-booking prevention.
- **Approval Desk:** Separation of duties verified—only authorized `ADMIN` or `SUPER_ADMIN` roles can approve or reject cases, emitting an activity timeline entry, push/realtime notification, and immutable audit log inside a single PostgreSQL transaction.

### B. Document Studio & Customizable Template Engine (from `Prompt.docx` + Invoker PWA)

- **Four Document Modules** (each supporting **AI Mode** and **Manual Mode**):
  1. **Invoices** (`INV-`): Auto-numbering, line items (JSONB), automatic subtotal/tax/discount/total, due dates, payment status (`paid`/`due`/`partial`). Templates: *Classic, Modern, Minimalist*.
  2. **Reports** (`RPT-`): Date-range metrics, clinical/operational summaries. Templates: *Formal, Scientific, Stylish*.
  3. **Certificates** (`CRT-`): Medical, fitness, discharge, or charity grant certificates. Templates: *Elegant, Bold, Modern*.
  4. **Medical Prescriptions** (`RX-`): Clinician-reviewed prescriptions with structured clinical sections. Templates: *Doctor Classic, Modern Medical, Pediatric*.
- **Template Engine:** Stored as `layout_json` (JSONB) + `css`/theme tokens, customizable per tenant/hospital (colors, fonts, official logos, watermarks, header/footer, table formatting) with **real-time live preview** as fields update.
- **Offline Export & Bulk ZIP:** Client-side offline generation of print-ready **PDFs with embedded verification QR codes**, plus **DOCX**, **PNG/JPG**, **TXT**, and server/client **Bulk ZIP Export** (`bulk_export_jobs`) with real-time completion notifications.

### C. Bangladesh-Ready Payments & Email Module (from Invoker PWA)

- **Payment Methods:** **Cash** (with automatic change calculation from tendered amount), **bKash**, **Nagad**, and **Card** (extensible to live gateway webhooks).
- **Automated Reconciliation:** Recording a payment automatically updates linked invoice status (`paid` / `due`), logs an immutable audit entry, updates dashboard revenue/due KPIs, and queues offline if disconnected.
- **Transactional Email:** Send invoices, certificates, or reports directly via Edge Function (SES/Resend-ready) with persistent `email_logs` tracking delivery status.

### D. Hospital-Scoped Staff Chat (from APK)

- **Isolation:** Strictly scoped by `hospital_key` / `tenant_id` via RLS; Super Admins have explicit cross-hospital staff channels.
- **Capabilities:** 1:1 Direct Messaging from the same-hospital staff directory, `+ Group` channel creation, optional patient case reference attachment (within authorized scope), unread message counters, and real-time sync (with offline message queueing).

### E. Unified 10-Module AI Clinical Copilot, Tool-Calling & Voice Pipeline (from APK + `Prompt.docx`)

All AI features act strictly as **non-diagnostic decision support**, enforce hospital-level RLS isolation (AI cannot read or commit notes for patients outside the user's authorized scope), and log every call in `ai_requests_log` (model, tokens, latency, prompt type) against per-tenant monthly quotas (`ai_quota_monthly`).

#### The 10 Official Helpster AI Modules

1. **AI Patient Summary:** Concise clinical & funding summary of an authorized case.
2. **Medical OCR & Entity Extraction:** Pipeline (`Upload → Compression → OCR → Medical Entity Extraction → Mandatory Clinician Verification Gate → Record Update`).
3. **Clinical Timeline Summary:** Condenses chronological operational events into a handover brief.
4. **Diagnosis Assistance:** Differential suggestions for clinician review.
5. **Treatment Recommendation Support:** Evidence-based treatment & Bangladesh standard guideline references.
6. **Follow-up Prediction:** Identifies high no-show risk and recommends Field Officer SMS/call reminders.
7. **Duplicate Patient Integrity Scan:** Flags potential duplicate beneficiary records within authorized scope.
8. **Fraud & Compliance Anomaly Scan:** Audits claim spikes, rapid approval anomalies, and separation-of-duties gaps.
9. **Charity Donor & Grant Matching:** Matches eligible patient cases to active donor funds/grants.
10. **7-Day Operational & Bed Forecast:** Predicts bed occupancy, ICU pressure, and OT capacity over 7 days.

#### Bangladesh-Aligned AI Prescription Prompt Contract

- Temperature locked at **0.2–0.3** for clinical precision.
- Follows **Bangladesh standard treatment guidelines** using **generic drug names**.
- Outputs structured JSON: `probable_diagnosis`, `differential_diagnosis`, `investigation_plan`, `treatment_plan`, `red_flags`, `follow_up_advice`.
- Always editable in-app; finalization and export restricted to licensed doctors.

#### Structured JSON AI Tool-Calling & Voice Command Pipeline

Flow: `Voice/Text Input (speech_to_text)` → `Edge Function (OpenRouter)` → `Validated Tool JSON` → `Frontend AI Controller` → `UI Navigation / Form Fill / Export` → `Audit Log`.

Approved internal tool registry (AI may **never** call external APIs or mutate the database directly):
- `open_page(page)` — Navigate to `dashboard`, `patients`, `approvals`, `hospitals`, `chat`, `invoices`, `reports`, `certificates`, `prescriptions`, `payments`, `settings`.
- `fill_invoice_form(client_name, client_address, items, tax, discount, due_date)`
- `generate_invoice(template, export_format)`
- `fill_report_form(report_type, start_date, end_date, metrics)`
- `generate_certificate(recipient_name, title, issuer, date, template, export_format)`
- `generate_prescription(patient_name, age, symptoms, diagnosis)`
- `export_document(document_id, format)`
- `run_ai_module(module_id, patient_id?)`

Every AI tool response strictly conforms to:
```json
{
  "intent": "fill_invoice_form",
  "tool": "fill_invoice_form",
  "parameters": {}
}
```

---

## 7. Canonical Database Schema & PowerSync Contract

Every business table enforces: `id UUID PRIMARY KEY`, `tenant_id UUID NOT NULL`, `created_at TIMESTAMPTZ`, `updated_at TIMESTAMPTZ`, `created_by UUID`, `updated_by UUID`, soft-delete columns (`is_deleted`, `deleted_at`, `deleted_by`) on clinical/financial records, explicit foreign keys, indexes on `(tenant_id, created_at, status, patient_id, hospital_id)`, and full `SELECT`/`INSERT`/`UPDATE`/`DELETE` RLS policies using composable helper functions (`current_user_tenant()`, `has_permission()`, `can_access_hospital()`, `can_access_patient()`).

### Unified Table Domains

| Domain | Tables |
| :--- | :--- |
| **Tenancy & Identity** | `tenants`, `users`, `user_settings`, `roles`, `permissions`, `role_permissions`, `user_roles`, `memberships`, `sessions` |
| **Organization & Capacity** | `hospitals`, `branches`, `departments`, `wards`, `beds`, `operating_theatres`, `user_hospital_assignments` |
| **Patients & Cases** | `patients`, `cases`, `patient_assignments`, `patient_contacts`, `patient_addresses`, `patient_guardians`, `patient_history`, `patient_notes`, `patient_status_history` |
| **Clinical Care** | `treatments`, `conservative_treatments`, `surgical_treatments`, `surgeries`, `ot_schedules`, `followups`, `diagnoses`, `prescriptions` |
| **Document Studio** | `documents`, `document_categories`, `document_versions`, `invoices`, `reports`, `certificates`, `templates`, `bulk_export_jobs`, `storage_metadata` |
| **Payments & Comms** | `payments`, `email_logs`, `notifications`, `notification_templates`, `push_notifications` |
| **Staff Chat** | `chat_threads`, `chat_messages` |
| **Workflow & Audit** | `approvals`, `approval_history`, `workflow_states`, `workflow_transitions`, `audit_logs`, `activity_timeline`, `system_events` |
| **AI & Analytics** | `ai_requests_log`, `usage_tracking`, `dashboard_cache`, `analytics_daily`, `analytics_monthly` |

### PowerSync & Offline Queue Rules

- **Scoped Buckets (`powersync/sync_rules.yaml`):**
  - `global_reference`: `roles`, `permissions`, `document_categories`, `workflow_states`.
  - `user_identity`: User's own `memberships`, `user_roles`, `user_hospital_assignments`, `patient_assignments`, `user_settings`.
  - `assigned_patients`: Scoped clinical records (`patients`, `treatments`, `ot_schedules`, `followups`, `approvals`, `activity_timeline`, document **metadata only**).
  - `tenant_operations`: Scoped `hospitals`, `beds`, `invoices`, `payments`, `templates`, `chat_threads`, `chat_messages`, and `notifications`.
- **Binary Exclusion:** Large medical scans and generated PDFs/DOCX files are never auto-synced via PowerSync; they download on demand via signed Storage URLs and cache locally.
- **Persistent Offline Queue:** Offline writes (patient registration, treatment notes, approvals if permitted, document drafts, payments, chat messages) persist across app restarts and auto-replay on reconnect.
- **Conflict Resolution:** Business-specific merge preferred; otherwise server wins. Every conflict is logged and surfaced to the user—never silently discarded.

---

## 8. Unified UI/UX Design Language & Signature Components

- **Design Tokens:** Material 3 only; semantic colors via `ThemeExtension` (never `Colors.red`); centralized `AppSpacing`, `AppRadius`, `AppAnimation` (150–300 ms, respecting reduced-motion settings).
- **Navigation Shell:**
  - *Mobile:* Adaptive Bottom Navigation (`Dashboard`, `Patients`, center `Helpster AI / Menu` action button, `Documents / Studio`, `Chat / More`) + expandable drawer for Hospitals, Approvals, Payments, Reports, Team, Storage, and Settings.
  - *Tablet / Web:* Persistent collapsible Side Navigation Rail + always-visible **Global Search** (Patients, IDs, National ID, Invoices, Reports, Certificates, Prescriptions, Hospitals, Doctors) strictly filtered by RLS.
- **Signature Tactile Components (Carried Forward from APK & PWA):**
  - `BedGridView`: Interactive ward/bed grid with color-coded status and ICU/Reserved lock protection.
  - `StripedCapsuleChartView` & `StripedProgressBarView`: High-clarity monthly outcomes and occupancy bars.
  - `HospitalPavilionBannerView`: Partner hospital header card with live bed/ICU metrics.
  - `GlowingThemeToggleView` & `GlowingPressOverlayView`: Hardware-accelerated Light/Dark theme switch and tactile feedback.
  - **Live Document Preview & Confetti Confirmation:** Real-time preview pane on all document forms with celebratory confirmation upon generation/payment.
- **Mandatory 6 Screen States:** Every screen must implement `Loading` (skeleton/shimmer), `Empty`, `Offline` (visible sync banner), `Permission Denied`, `Error` (actionable retry, no raw stack traces), and `Success`.
- **Accessibility & Localization:** WCAG ≥4.5:1 contrast, ≥48dp touch targets, screen-reader semantics, keyboard navigation on Web/Desktop, and full **English (`app_en.arb`) + Bangla (`app_bn.arb`)** localization with live switching.

---

## 9. Quality, Testing, Operations & AI Command System

### Quality & Performance Budgets

| Metric | Target |
| :--- | :--- |
| Cold Start | < 3 seconds |
| Navigation Transition | < 300 ms |
| Dashboard Load | < 2 seconds (materialized views / cache) |
| Global Search | < 500 ms (local Drift/PowerSync + indexed PG) |
| Offline Interaction Response | Instant |
| Unit Test Coverage | ≥ 85% overall / ≥ 95% critical modules (auth, RLS, approvals, payments) |
| Analyzer Warnings | 0 (warnings treated as errors) |
| Crash-Free Sessions / API Success | ≥ 99.9% |
| Offline Sync Success | ≥ 99% |
| Disaster Recovery | **RPO ≤ 15 minutes** / **RTO ≤ 2 hours** (verified quarterly) |

### AI Slash Command System

AI coding assistants operating in this repository recognize and enforce:
`/architect`, `/implement`, `/review`, `/security`, `/optimize`, `/refactor`, `/test`, `/docs`, `/migration`, `/rls`, `/edge`, `/powersync`, `/flutter`, `/backend`, `/fullstack`, `/bugfix`, `/explain`.

Any command that violates the Non-Negotiable Rules (e.g., bypassing RLS, putting SQL in widgets, hardcoding OpenRouter keys, or skipping clinician verification on AI prescriptions/OCR) must be refused with a compliant alternative.

### Phased Consolidation Roadmap

1. **Phase 1 — Foundation (Scaffold + Schema):** Start from the `260a1a1c` Flutter/PowerSync scaffold; deploy unified PostgreSQL migrations, 7-role RBAC/ReBAC RLS policies, `powersync/sync_rules.yaml`, and Auth (Email + Google OAuth + Tenant/Hospital Switcher).
2. **Phase 2 — Clinical Core & APK UX Parity:** Implement Patients, Approvals (separation of duties), Treatments/OT, Hospitals + interactive `BedGridView`, `Staff Chat`, and English/Bangla localization.
3. **Phase 3 — Invoker Document Studio & Payments:** Port offline client-side QR-coded PDF generation, customizable JSON/CSS templates, Invoices/Reports/Certificates/Prescriptions (Manual Mode), Bulk ZIP export, **Cash/bKash/Nagad/Card** payments, and SES email logging.
4. **Phase 4 — Unified AI Copilot & Voice:** Deploy the Supabase Edge Function OpenRouter proxy, structured JSON tool-calling controller, `speech_to_text` voice pipeline, Bangladesh-aligned AI Prescription Generator, and all 10 hospital-scoped Helpster AI modules with mandatory human verification gates.
