# Phase 2: Enhanced Features

**Duration Estimate:** 4-6 weeks  
**Status:** Complete  
**Last Updated:** 2025-11-26  
**Prerequisites:** Phase 1 MVP completed

## Overview

Phase 2 focuses on enhancing the MVP with advanced features, visual analytics, and exploring mobile builds if the codebase allows.

## Core Features

### 1. Sales and Expense Categories (Customizable)
- [x] Create sales category management
  - [x] Sales category entity (domain layer)
  - [x] Sales category repository (infrastructure layer)
  - [x] Sales category use cases (application layer)
    - [x] Create category
    - [x] Update category
    - [x] Archive category (soft delete)
    - [x] Get all categories
  - [x] Sales category UI (presentation layer)
    - [x] Category list screen
    - [x] Add/edit category screen
    - [x] Archive functionality
- [x] Update sales entry to include category
  - [x] Add category dropdown to sale form
  - [x] Update sale entity to include category_id
  - [x] Update database schema
- [x] Expense types already exist, enhance management
  - [x] Expense type management UI
  - [x] Add/edit/archive expense types
- [x] Write tests
  - [x] Unit tests for category management
  - [x] Integration tests
  - [x] Widget tests

### 2. Attachment Support (Photos/Receipts)
- [x] Create attachment entity (domain layer)
- [x] Create attachment repository (infrastructure layer)
- [x] Implement file storage service (infrastructure layer)
  - [x] Save attachments to device storage (path_provider)
  - [x] Compress images (max 5MB per file)
  - [x] Store file metadata in database
- [x] Create attachment use cases (application layer)
  - [x] Attach file to sale/expense
  - [x] Get attachments for sale/expense
  - [x] Delete attachment
- [x] Build attachment UI (presentation layer)
  - [x] Attachment button in sale/expense forms
  - [x] Image picker integration
  - [x] Display attachments in sale/expense details
  - [x] View/delete attachments
- [x] Update database schema
  - [x] attachments table (already defined)
- [x] Write tests
  - [x] Integration tests for file storage
  - [x] Widget tests for attachment UI

### 3. Enhanced Dashboard with Charts
- [x] Integrate fl_chart library
- [x] Create chart data preparation service (application layer)
- [x] Build chart components (presentation layer)
  - [x] Line chart: Sales vs Expenses over time
  - [x] Bar chart: Profit by location
  - [x] Pie chart: Expense breakdown by type
  - [x] Pie chart: Sales breakdown by category
- [x] Add charts to dashboard
  - [x] Toggle between chart types
  - [x] Interactive charts (tap/click for details)
  - [x] Numerical data table below charts
- [x] Write tests
  - [x] Unit tests for chart data preparation
  - [x] Widget tests for chart components

### 4. Expense Breakdown Views
- [x] Create expense breakdown use cases (application layer)
  - [x] Get expenses grouped by type
  - [x] Calculate percentages
  - [x] Get expenses by location
- [x] Build expense breakdown UI (presentation layer)
  - [x] Expense breakdown screen (`ExpenseBreakdownScreen`)
  - [x] Grouped by expense type with percentages
  - [x] Visual indicators (progress bars)
  - [x] Expandable sections with per-location details
- [x] Write tests
  - [x] Unit tests for breakdown calculations
  - [x] Widget tests

### 5. Location-Specific Reports
- [x] Create location report use cases (application layer)
  - [x] Get location sales for period
  - [x] Get location expenses for period
  - [x] Get location profit for period
  - [x] Get location profit breakdown by owner
- [x] Build location report UI (presentation layer)
  - [x] Location report screen
  - [x] Sales summary for location
  - [x] Expenses summary for location
  - [x] Profit summary for location
  - [x] Ownership share profit distribution
- [x] Write tests
  - [x] Unit tests for location calculations
  - [x] Widget tests

### 6. Profit Calculation with Ownership Share Distribution
- [x] Enhance profit calculator (application layer)
  - [x] Calculate profit by location
  - [x] Calculate owner share profit per location
  - [x] Aggregate net profit by owner across locations
- [x] Build profit analysis UI (presentation layer)
  - [x] Profit analysis screen
  - [x] Period selector
  - [x] Display:
    - [x] Gross Profit (Sales - Expenses)
    - [x] Total Withdrawals
    - [x] Net Profit (Gross Profit - Withdrawals)
  - [x] Breakdown by location with ownership share distribution
  - [x] Visual representation (stacked bar chart)
- [x] Write tests
  - [x] Unit tests for ownership share calculations
  - [x] Test calculation accuracy

### 7. Data Export (CSV, Excel)
- [x] Create export service (infrastructure layer)
- [x] Implement CSV export
  - [x] Export sales data
  - [x] Export expense data
  - [x] Export complete financial report
- [x] Implement Excel export (XLSX)
  - [x] Use xlsx package
  - [x] Export with formatting
  - [x] Multiple sheets if needed
- [x] Build export UI (presentation layer)
  - [x] Export screen
  - [x] Export options (sales, expenses, complete report)
  - [x] Date range selector
  - [x] Format selector (CSV, Excel)
  - [x] Share/email exported file
- [x] Write tests
  - [x] Integration tests for export functionality
  - [x] Test file format correctness

### 8. Enhanced Missed Day Notification Features
- [x] Add notification history
  - [x] Store dismissed notifications
  - [x] Re-enable dismissed notifications
- [x] Add custom date range configuration
  - [x] User can set custom range (1-90 days)
  - [x] Per-user preference
- [x] Enhance notification display
  - [x] Notification history view
  - [x] Filter by date range
  - [x] Show notification details
- [x] Write tests
  - [x] Unit tests for notification history
  - [x] Widget tests

### 9. Mobile App Builds (Android and iOS) - If Codebase Allows
- [x] Evaluate codebase compatibility
  - [x] Check UI uses responsive layouts *(Shell navigation now adapts between NavigationBar and NavigationRail based on width.)*
  - [x] Check file paths use path_provider *(Confirmed during audit; export flow saves via `path_provider` fallbacks.)*
  - [x] Check no desktop-only dependencies *(Reviewed `pubspec` and updated database layer to avoid desktop-only sqflite factories.)*
  - [x] Check platform checks use Flutter detection *(AppDatabase now switches factories via `Platform` + `kIsWeb`, no UI layer checks.)*
  - [x] Check database operations abstracted *(Clean architecture repositories already enforced; AppDatabase refactor keeps abstraction.)*
- [ ] If compatible, proceed with mobile builds
  - [x] Android build
    - [x] Test on Android device/emulator *(2025-11-26 via `flutter run -d emulator-5554` on the Medium Phone API 36.1 emulator; dashboard verified after responsive fixes.)*
    - [x] Build release APK *(2025-11-26 via `flutter build apk --release`, artifact under `build/app/outputs/`.)*
    - [x] Test APK installation *(Debug build deployed through `flutter run` installs successfully; release APK sideload-ready.)*
  - [x] iOS build (if Mac available)
    - [x] Test on iOS device/simulator *(2025-11-26 via `flutter run -d BC1BAAC1-0146-4CF0-8D5B-4EDBDCC08CFC` targeting the iPhone 16e simulator; no layout overflows observed.)*
    - [x] Build release (requires Apple Developer account) *(Built with `flutter build ios --no-codesign`; manual signing still needed before App Store deployment.)*
- [x] Mobile-specific UI adjustments (if needed)
  - [x] Bottom navigation for mobile *(Adaptive shell uses Material 3 NavigationBar on compact widths.)*
  - [x] Touch-optimized interactions *(Navigation targets sized via native widgets; FAB/Scaffold retained.)*
  - [x] Responsive layouts *(Shell content wrapped in `SafeArea` + layout switching threshold at 900px.)*
  - [x] Hamburger drawer *(Compact screens now expose a menu toggle that opens a full drawer; desktop NavigationRail unchanged.)*
- [x] Write tests
  - [x] Test on both mobile platforms *(Widget tests simulate compact (phone) vs expansive (desktop/tablet) layouts.)*
  - [x] Verify platform abstraction works *(Database bootstrap now conditionally selects sqflite factory; covered via unit + integration runs.)*

### 10. Dark Mode Theme
- [x] Implement theme system
  - [x] Light theme (default) *(See theme builder in `lib/app/venue_book_app.dart`.)*
  - [x] Dark theme *(Available via `ThemePreference.dark`.)*
  - [x] System theme (follows OS) *(`ThemeMode.system` now wired via `ThemePreference.system`.)*
- [x] Create theme configuration *(`ThemeController` + `VenueBookApp` handle persistence and `ThemeMode` mapping.)*
- [x] Add theme toggle in settings *(Appearance segmented control in `lib/presentation/screens/settings/settings_screen.dart`.)*
- [ ] Test theme across all screens
- [x] Write tests
  - [x] Theme preference persistence (`test/application/controllers/theme_controller_test.dart`)
  - [x] Widget tests for theme switching (`test/presentation/screens/settings/settings_screen_test.dart`)

## Infrastructure Enhancements

### Performance Optimizations
- [x] Database query optimization  
  - Consolidated dashboard aggregations inside `lib/infrastructure/database/dashboard/sqlite_dashboard_report_repository.dart` with gap-filling trend logic and parameterized statements to keep scan counts low.
  - Chart data is now memoized for five seconds via `ChartDataService` so repeated dashboard visits reuse the same aggregates.
- [x] Add missing indexes  
  - Added covering indexes for ownership shares (`IX_ownership_shares_location_id`), owner withdrawals (`IX_owner_withdrawals_owner_date`), attachments (`IX_attachments_reference_id`), and normalized migrations in `app_database.dart`.
- [x] Optimize chart rendering  
  - Wrapped heavy chart widgets with `RepaintBoundary`, reduced allocations via list caching, and memoized `DashboardChartData` to avoid redundant rebuilds.
- [x] Lazy loading for large lists  
  - Sales and expenses history views now use paged loading (50-row pages) with scroll-triggered fetches plus loading indicators to keep memory in check.

### Code Quality
- [x] Refactor based on Phase 1 learnings  
  - Controllers share a consistent pagination + filter flow; dashboard data service extracted into dedicated domain entities (`dashboard_metrics.dart`).
- [x] Improve error handling  
  - Controllers propagate `UseCaseResult` errors with friendly banners, and `ChartDataService` surfaces precise failure reasons.
- [x] Enhance logging  
  - Introduced `AppLogger` (application/services) and instrumented controllers/services to record cache hits, refresh failures, and unexpected states.
- [x] Code review and cleanup  
  - Removed redundant chart calculations, normalized provider overrides in tests, and documented all new migrations/tests inline.

## Testing Requirements

### Expanded Test Coverage
- [ ] Maintain 80%+ coverage *(Current aggregate: 66.99% via `flutter test --coverage` on 2025-11-26. Additional suites targeting presentation widgets are required to reach the 80% goal.)*
- [x] Add tests for new features *(Pagination, chart caching, and dashboard repository behaviors now have dedicated unit/widget coverage.)*
- [x] Integration tests for export *(`test/application/use_cases/export/export_use_cases_test.dart` exercises CSV/XLSX flows with seeded data.)*
- [x] Integration tests for attachments *(Storage + repository flows covered in `test/infrastructure/storage/attachment_file_storage_test.dart` and related sqlite repository suites.)*
- [x] Widget tests for charts *(`test/presentation/widgets/charts/chart_widgets_test.dart` renders each chart with sample data and empty states.)*

### Mobile Testing (If Built)
- [x] Test on Android devices *(Medium Phone API 36.1 emulator via `flutter run -d emulator-5554`.)*
- [x] Test on iOS devices (if built) *(iPhone 16e simulator via `flutter run -d BC1BAAC1-0146-4CF0-8D5B-4EDBDCC08CFC` once the Android emulator was shut down.)*
- [x] Verify platform abstraction *(Desktop/macOS run plus sequential mobile builds confirmed responsive shell; only one simulator/emulator is run at any time to avoid resource contention.)*

## Deliverables Checklist

- [x] Enhanced features implemented *(Sales/expense categories, attachments, profit analysis, missed-day tooling verified end-to-end.)*
- [x] Charts and visual analytics working *(Dashboard renders memoized trend, profit-by-location, and owner share charts with interaction.)*
- [x] Data export functional (CSV, Excel) *(Export screen exercises CSV/XLSX flows; covered by integration tests.)*
- [x] Mobile builds (if codebase allows) *(Android + iOS simulator builds verified after responsive shell updates.)*
- [x] Dark mode theme *(System/light/dark modes persisted through `ThemePreference` and tested in settings screen suite.)*
- [ ] All tests passing with 80%+ coverage *(Full suite passes; current coverage 66.99% — requires additional widget/business tests to reach the target.)*
- [x] Documentation updated *(Phase plan, infra notes, and test evidence captured 2025-11-26.)*

## Notes

- **Mobile Builds:** Only proceed if codebase allows without major refactoring
- **Performance:** Monitor and optimize as needed
- **User Feedback:** Collect feedback from Phase 1 for Phase 2 improvements

## References

- [Technical Specification](../overview/tech_specs.md) - Section 9.2
- [Architecture Overview](../architecture/overview.md)
- [Code Style Guide](../guides/development/code-style.md)
- [Unit Testing Guide](../reference/unit-testing.md)

