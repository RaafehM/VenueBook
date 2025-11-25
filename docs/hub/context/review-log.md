## Review Log & Stage Gates

### 2025-11-23 — Phase 1: Location Management foundations
- Branch: `feature/phase-1-clean-architecture` (created from `dev`)
- Scope delivered: Domain entities for locations & ownership shares plus repository contract
- Status: ✅ Tests written (`flutter test`) and passing
- Next up: Implement SQLite repository + location use cases before moving to UI

### 2025-11-23 — Phase 1: SQLite location repository
- Branch: `feature/phase-1-sqlite-location-repo` (from `dev`)
- Scope delivered: SQLite-backed repository implementation with integration tests and plan updates
- Status: ✅ Tests written (`flutter test`) and passing
- Next up: Application-layer location use cases

### 2025-11-24 — Phase 1: Location use cases
- Branch: `feature/phase-1-location-use-cases` (from `dev`)
- Scope delivered: Create/Update/Delete/Get/Validation use cases with UUID generation, shared result wrapper, and unit tests
- Status: ✅ Tests written (`flutter test`) and passing
- Next up: Build location management UI screens

### 2025-11-24 — Phase 1: Location management UI
- Branch: `feature/phase-1-location-ui` (from `dev`)
- Scope delivered: Riverpod-backed location controller, SQLite wiring, responsive location list/detail UI, dialogs for add/edit, and widget tests
- Status: ✅ Tests written (`flutter test`) and passing
- Next up: Continue with sales entry flows

### 2025-11-24 — Phase 1: Sales domain groundwork
- Branch: `feature/phase-1-sales-domain` (from `dev`)
- Scope delivered: Sale entity with validations, sale repository interface, and domain unit tests
- Status: ✅ Tests written (`flutter test`) and passing
- Next up: Implement SQLite sale repository + application use cases

### 2025-11-24 — Phase 1: SQLite sale repository
- Branch: `feature/phase-1-sales-repo` (from `dev`)
- Scope delivered: SQLite-backed sale repository with date/location queries, schema updates, and integration tests
- Status: ✅ Tests written (`flutter test`) and passing
- Next up: Sales application use cases & UI

### 2025-11-24 — Phase 1: Sales UI & use cases
- Branch: `feature/phase-1-sales-ui` (from `dev`)
- Scope delivered: Sale creation/update/delete use cases, Riverpod controller, quick entry form, history list, and widget coverage
- Status: ✅ Tests written (`flutter test`) and passing
- Next up: Begin expenses feature stack

### 2025-11-24 — Phase 1: Expense management stack
- Branch: `feature/phase-1-expenses` (from `dev`)
- Scope delivered: Expense entities, repositories, default types, application use cases, Riverpod controller, expense entry/history UI, and automated tests
- Status: ✅ Tests written (`flutter test`) and passing
- Next up: Account owner management & withdrawals feature

### 2025-11-24 — Phase 1: Account owners & withdrawals
- Branch: `feature/phase-1-account-owners` (from `dev`)
- Scope delivered: Account owner & withdrawal domain entities, repository contracts + SQLite implementations, application use cases/validation, Riverpod controllers, combined owners & withdrawals UI with summaries/filters, and full unit/integration/widget test coverage
- Status: ✅ Tests written (`flutter test`) and passing
- Next up: Begin dashboard summary feature

### 2025-11-24 — Phase 1: Local SQLite database foundation
- Branch: `feature/phase-1-local-database` (from `dev`)
- Scope delivered: Expanded `AppDatabase` helper with missed-day/app-settings/backup/attachment tables, added required indexes & migrations, plus new infrastructure tests verifying schema creation and upgrades
- Status: ✅ Tests written (`flutter test`) and passing
- Next up: In-app missed day notification pipeline (detection service, entity, repository, and UI)

### 2025-11-24 — Phase 1: Missed day notification pipeline
- Branch: `feature/phase-1-missed-day-notifications` (from `dev`)
- Scope delivered: Domain entity + SQLite repository for missed day alerts, Riverpod-wired detection service that scans the past 5 days, dashboard notification panel with navigation + dismiss actions, and unit/integration/widget coverage.
- Status: ✅ Tests written (`flutter test`) and passing
- Next up: Basic backup/restore service implementation

### 2025-11-24 — Phase 1: Local backup & restore
- Branch: `feature/phase-1-backup-restore` (from `dev`)
- Scope delivered: Domain backup entity/repository contracts, SQLite metadata repository, JSON backup service with device metadata, Riverpod-backed backup use cases/controller, settings screen with backup management UI, and unit/integration/widget tests covering create/delete/restore flows.
- Status: ✅ Tests written (`flutter test`) and passing
- Next up: Notification settings for missed days before optional sync work

### 2025-11-24 — Phase 1: Reactive dashboard + theme settings
- Branch: `feature/phase-1-reactive-dashboard` (from `develop`)
- Scope delivered: shared data refresh bus for dashboard/sales/expenses/withdrawals, inclusive date filters, sortable history lists, in-place quick entry dialogs from the dashboard, persistent light/dark theme toggle stored in `app_settings`, and new user-story/widget tests validating weekly profit calculations and UI flows.
- Status: ✅ Tests written (`flutter test`) and passing
- Next up: Continue toward notification settings & future sync work

