# ADR-0006: Unified Helpster Care v2.0.0 Consolidation

- **Status:** Accepted
- **Date:** 2026-12-30
- **Owner:** Dr. Tapash Paul
- **Supersedes / Extends:** ADR-0001 through ADR-0005

## Context

Five parallel Helpster Care and Invoker artifacts evolved with complementary capabilities and minor architectural divergences:

1. `AGENTS.md` (v1.0.0) — Enterprise Clean Architecture, RBAC + ReBAC + RLS, 17 AI slash commands, RPO/RTO disaster recovery, and quality gates.
2. Flutter/Supabase Repo Scaffold — Flutter 3.35+ / Riverpod 3 / Drift / PowerSync / Supabase stack, `powersync/sync_rules.yaml`, CI workflow, and EN/BN `.arb` localization.
3. Native Android Prototype — 7-role RBAC/ReBAC UX, hospital-scoped Staff Chat (1:1 & Group), 10 interactive AI Clinical Copilot modules, tactile custom views (`BedGridView`, `StripedCapsuleChartView`, `GlowingThemeToggleView`), and persistent offline queue.
4. Master AI SaaS Prompt — Hierarchical multi-tenancy (100+ tenants), structured JSON AI tool-calling, voice commands, Bangladesh-aligned AI Prescription Generator, OpenRouter multi-model routing, customizable JSON/CSS templates, and bulk ZIP export.
5. Invoker Full-Stack PWA — Multi-company/branch switching, Bangladesh payment rails (Cash with change calculation, bKash, Nagad, Card), offline client-side QR-coded PDF generation, live document preview, SES-ready email logs, and installable Web PWA.

## Decision

Consolidate all five artifacts into **Helpster Care v2.0.0** on a single Flutter + Supabase + PowerSync codebase:

| Conflict Area | Binding v2.0.0 Decision |
| :--- | :--- |
| Local Offline Database | **PowerSync + Drift (SQLite)** on Mobile/Desktop; PowerSync Web (SQLite WASM/OPFS) / IndexedDB fallback on Web PWA. Isar is retired. |
| Authoritative Backend DB | **Supabase PostgreSQL** with strict RLS (`TO authenticated`, `(SELECT auth.uid())`, `USING` + `WITH CHECK`). Cloudflare D1 is retired. |
| Client Framework | **Flutter 3.35+ / Dart 3.9+** targeting Android, iOS, and Web PWA (`web/manifest.webmanifest` + Service Worker). |
| Tenancy Scope | Hierarchical Multi-Tenancy: `Tenant (Charity / Organization)` -> `Hospital / Company` -> `Branch / Department / Ward / Bed`. |
| AI Execution & Keys | **Supabase Edge Function AI Proxy** (`ai-copilot-proxy`) routing to OpenRouter (server-managed or encrypted BYOK keys; zero client secrets). |
| Feature Architecture | Complete **18-module** feature-first Clean Architecture (`authentication`, `dashboard`, `patients`, `patient_timeline`, `treatments`, `hospitals`, `doctors`, `approvals`, `documents`, `document_studio`, `payments`, `staff_chat`, `ai_copilot`, `notifications`, `reports`, `analytics`, `audit`, `settings`). |

## Protected Files Modified (Explicit Justification)

Per `AGENTS.md` Protected Files policy, this ADR explicitly authorizes updates to:

1. `AGENTS.md` — Upgraded to Unified v2.0.0 Constitution.
2. `pubspec.yaml` — Added v2.0.0 offline document/QR/ZIP/voice/biometric dependencies (`pdf`, `qr_flutter`, `archive`, `speech_to_text`, `local_auth`, `printing`).
3. `supabase/migrations/20260703000001_unified_v2_schema.sql` & `20260703000002_unified_v2_rls_and_seed.sql` — Additive, reversible migrations for multi-tenancy, Document Studio, Payments, Staff Chat, AI quota/request logs, and email logs (no previously applied migrations are altered).
4. `powersync/sync_rules.yaml` — Added `tenant_operations` bucket for scoped hospitals, beds, invoices, payments, templates, staff chat threads/messages, and notifications while preserving binary exclusion.
5. `lib/app/theme/` — Added `HelpsterThemeExtension` semantic color tokens (`success`, `warning`, `danger`, `info`, `icuLock`, `aiAccent`, `glowAccent`) to eliminate hardcoded colors.
6. `lib/app/router/app_router.dart` — Added adaptive navigation shell (Bottom Nav with centered Helpster AI button on mobile + NavigationRail on tablet/web), Auth/RBAC route guards, and routes for all 18 feature modules.

## Consequences

- **Positive:** Single source of truth across mobile, web PWA, backend SQL/RLS, Edge Functions, and PowerSync; zero client-exposed AI keys; strict hospital/tenant isolation across clinical records, billing, chat, and AI.
- **Trade-offs:** Expanded schema and 18 feature modules require strict adherence to repository boundaries, Riverpod 3 providers, and automated unit/RLS verification in CI.
