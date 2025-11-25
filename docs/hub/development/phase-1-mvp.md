- **Google Drive env vars:** Desktop builds must supply
  `GOOGLE_DRIVE_CLIENT_ID` and `GOOGLE_DRIVE_CLIENT_SECRET` so the in-app
  consent flow can launch correctly.
# Phase 1: MVP (Minimum Viable Product)

**Duration Estimate:** 8-12 weeks  
**Status:** In Progress  
**Last Updated:** 2025-11-24

## Overview

Phase 1 focuses on delivering core functionality for Windows and macOS desktop applications. The MVP must be fully functional on both primary platforms with all essential features working offline.

## Platform Priority

- **Primary Focus:** Windows desktop app and macOS desktop app
- **Secondary:** Android and iOS builds (if codebase compatibility allows)
- **Requirement:** MVP must be functional on Windows and macOS
- **Code Strategy:** Written with platform abstraction to allow mobile builds if possible

## Core Features

### 1. Location Management with Ownership Shares
- [x] Create location entity (domain layer)
- [x] Create ownership share entity (domain layer)
- [x] Create location repository interface (domain layer)
- [x] Implement SQLite location repository (infrastructure layer)
- [x] Create location use cases (application layer)
  - [x] Create location use case
  - [x] Update location use case
  - [x] Delete location use case (soft delete/archive)
  - [x] Get locations use case
  - [x] Validate ownership shares (must total 100%)
- [x] Build location management UI (presentation layer)
  - [x] Location list screen
  - [x] Add location screen with ownership shares form
  - [x] Edit location screen
  - [x] Location details screen with ownership breakdown
- [ ] Write tests
  - [x] Unit tests for use cases
  - [x] Integration tests for repository
  - [x] Widget tests for UI

### 2. Sales Entry and History
- [x] Create sale entity (domain layer)
- [x] Create sale repository interface (domain layer)
- [x] Implement SQLite sale repository (infrastructure layer)
- [x] Create sale use cases (application layer)
  - [x] Create sale use case
  - [x] Update sale use case
  - [x] Delete sale use case
  - [x] Get sales by date range use case
  - [x] Get sales by location use case
  - [x] Validate sale (amount positive, location required, date not future)
- [x] Build sales UI (presentation layer)
  - [x] Quick sale entry form
    - [x] Date selector (default today, can backdate)
    - [x] Amount input (AED currency)
    - [x] Location dropdown (required, searchable)
    - [x] Notes field (optional, max 500 chars)
    - [x] Submit button
  - [x] Sales history list screen
    - [x] Sortable list
    - [x] Filters (date range, location)
    - [x] Search by notes
    - [x] Edit/Delete actions
    - [x] Total sum display
- [x] Write tests
  - [x] Unit tests for use cases and validations
  - [x] Integration tests for repository
  - [x] Widget tests for forms

### 3. Expense Entry and History
- [x] Create expense entity (domain layer)
- [x] Create expense type entity (domain layer)
- [x] Create expense repository interface (domain layer)
- [x] Implement SQLite expense repository (infrastructure layer)
- [x] Pre-populate expense types (Salary, Utility, Rent, Supplies, Maintenance, Marketing, Other)
- [x] Create expense use cases (application layer)
  - [x] Create expense use case
  - [x] Update expense use case
  - [x] Delete expense use case
  - [x] Get expenses by date range use case
  - [x] Get expenses by location use case
  - [x] Get expenses by type use case
  - [x] Validate expense (amount positive, type required, location required, description required)
- [x] Build expense UI (presentation layer)
  - [x] Quick expense entry form
    - [x] Date selector (default today, can backdate)
    - [x] Amount input (AED currency)
    - [x] Expense type dropdown (required)
    - [x] Location dropdown (required, searchable)
    - [x] Description field (required, max 500 chars)
    - [x] Submit button
  - [x] Expense history list screen
    - [x] Sortable table/list
    - [x] Filters (date range, location, expense type)
    - [x] Search by description
    - [ ] Group by expense type option
    - [x] Edit/Delete actions
    - [x] Total sum display
- [x] Write tests
  - [x] Unit tests for use cases and validations
  - [x] Integration tests for repository
  - [x] Widget tests for forms

### 4. Account Owner Management and Withdrawals
- [x] Create account owner entity (domain layer)
- [x] Create owner withdrawal entity (domain layer)
- [x] Create account owner repository interface (domain layer)
- [x] Create withdrawal repository interface (domain layer)
- [x] Implement SQLite repositories (infrastructure layer)
- [x] Create use cases (application layer)
  - [x] Create account owner use case
  - [x] Create withdrawal use case
  - [x] Get withdrawals by owner use case
  - [x] Get withdrawals by date range use case
  - [x] Validate withdrawal (amount positive, owner required, purpose required)
- [x] Build account owner UI (presentation layer)
  - [x] Account owner list screen
  - [x] Add account owner screen
  - [x] Owner withdrawal form
    - [x] Account owner dropdown (required)
    - [x] Amount input (AED currency)
    - [x] Purpose field (required, max 500 chars)
    - [x] Date selector (default today, can backdate)
    - [x] Submit button
  - [x] Withdrawal history screen
    - [x] List view with filters
    - [x] Total withdrawn per owner
- [x] Write tests
  - [x] Unit tests for use cases
  - [x] Integration tests for repositories
  - [x] Widget tests for UI

### 5. Basic Dashboard with Summary Cards
- [x] Create dashboard use cases (application layer)
  - [x] Get total sales for period use case
  - [x] Get total expenses for period use case
  - [x] Get net profit for period use case
  - [x] Get profit after withdrawals use case
  - [x] Get recent transactions use case
- [x] Build dashboard UI (presentation layer)
  - [x] Date range selector (default: current month)
    - [x] Quick filters: Today, Week, Month, Quarter, Year, Custom Range
  - [x] Summary cards
    - [x] Total Sales (large display)
    - [x] Total Expenses (large display, expandable breakdown)
    - [x] Net Profit (prominent display)
    - [x] Profit After Withdrawals (secondary, toggle view)
  - [x] Expense breakdown (expandable)
    - [x] Grouped by expense type
    - [x] Percentage of total expenses
    - [x] Visual indicators
  - [x] Quick action buttons (Add Sale, Add Expense)
  - [x] Recent transactions preview (last 5)
- [x] Write tests
  - [x] Unit tests for calculations
  - [x] Widget tests for dashboard

### 6. Date Range Filtering
- [x] Implement date range filtering in use cases
- [x] Add date range picker component
- [x] Integrate date filtering across all screens
- [x] Write tests for date range logic

### 7. Simple Profit Calculations
- [x] Implement profit calculator service (application layer)
  - [x] Daily profit calculation: SUM(sales) - SUM(expenses) for a date
  - [x] Period profit calculation: SUM(daily_profit) for date range
  - [x] Profit after withdrawals: Period Profit - SUM(withdrawals)
  - [x] Owner share profit: Location profit × (owner share % / 100)
  - [x] Net profit by owner: SUM(owner_share_profit) across locations
- [x] Ensure calculation order is correct:
  1. Calculate Period Profit (Sales - Expenses)
  2. Subtract Total Withdrawals → Profit After Withdrawals
  3. Calculate Owner Share Profit from Profit After Withdrawals
- [x] Write comprehensive tests
  - [x] Test all calculation formulas
  - [x] Test edge cases (zero values, negative profits)
  - [x] Test calculation accuracy

### 8. Local SQLite Database
- [x] Set up database helper (infrastructure layer)
- [x] Create all database tables (see tech specs section 4.1)
  - [x] locations
  - [x] ownership_shares
  - [x] account_owners
  - [x] sales_categories
  - [x] expense_types
  - [x] sales
  - [x] expenses
  - [x] owner_withdrawals
  - [x] missed_day_notifications
  - [x] app_settings
  - [x] backups
- [x] Create database indexes for performance
- [x] Implement database migrations
- [x] Test database operations
  - [x] CRUD operations for all entities
  - [x] Foreign key constraints
  - [x] Data integrity

### 9. In-App Missed Day Notifications
- [x] Create missed day detection service (application layer)
  - [x] Check for missing sales or expenses (not both required)
  - [x] Determine which entry type is missing (sales, expenses, or both)
  - [x] Default check: last 5 days (customizable 1-90 days)
- [x] Create missed day notification entity (domain layer)
- [x] Implement notification repository (infrastructure layer)
- [x] Build notification UI (presentation layer)
  - [x] Notification box/bar on dashboard
  - [x] Display format: "You missed [sales/expenses/both] for [X] day(s): [dates with details]"
  - [x] Click to navigate to entry screen for that date
  - [x] Dismiss individual notifications
  - [x] Dismiss all notifications
  - [x] Auto-clear when entries added
- [x] Add notification settings
  - [x] Enable/disable notifications
  - [x] Configure check range (1-90 days)
  - [x] Show/hide entry types in notifications
- [x] Write tests
  - [x] Unit tests for detection logic
  - [x] Integration tests for notification storage
  - [x] Widget tests for notification UI

### 10. Basic Backup/Restore (Local Only)
- [x] Create backup service (infrastructure layer)
- [x] Implement JSON export format with metadata
  - [x] Metadata: version, export_date, device_id, total_records
  - [x] Data: all tables as JSON arrays
  - [x] Timestamps: created_at, updated_at for each record
- [x] Implement backup creation
  - [x] Export to JSON file
  - [x] Save to device storage (path_provider)
  - [x] Display last backup date/time
- [x] Implement restore functionality
  - [x] Parse JSON backup file
  - [x] Restore database from backup
  - [x] Verify data integrity
  - [x] Confirmation dialog (overwrites current data)
- [x] Write tests
  - [x] Integration tests for backup/restore
  - [x] Test JSON format compatibility

### 11. Optional Google Drive Sync
- [x] Set up Google Drive API integration
- [x] Implement Google Sign-In authentication
  - [x] Only required when enabling sync
  - [x] Store credentials securely
- [x] Implement sync service (infrastructure layer)
  - [x] JSON with metadata format
  - [x] Initial sync: cloud version becomes source of truth
  - [ ] Daily sync: automatic at end of day (if enabled)
  - [x] Manual sync: button available anytime
  - [x] Conflict detection: timestamp comparison
  - [x] Conflict resolution: user choice (keep local, keep cloud, manual)
  - [x] New entries: appended from either source
- [x] Build sync UI (presentation layer)
  - [x] Settings > Cloud Sync screen
  - [x] Enable/disable sync toggle
  - [x] Google Sign-In button
  - [x] Sync status indicator
  - [x] Last sync timestamp
  - [x] Manual sync button
  - [x] Conflict resolution UI
- [x] Write tests
  - [x] Integration tests for sync operations
  - [x] Test conflict detection and resolution

## Infrastructure Setup

### Project Structure
- [x] Set up Flutter project structure
- [x] Create Clean Architecture layers
  - [x] presentation/
  - [x] application/
  - [x] domain/
  - [x] infrastructure/
- [x] Set up state management (Riverpod or Bloc)
- [x] Configure path_provider for file paths

### Database Setup
- [x] Initialize SQLite database
- [x] Create all tables with proper schema
- [x] Set up database migrations
- [x] Create indexes for performance

### Platform Configuration
- [ ] Configure Windows build
- [x] Configure macOS build
- [ ] Test builds on both platforms
- [x] Ensure platform abstraction throughout

## Testing Requirements

### Unit Testing
- [ ] 80%+ code coverage
- [ ] All business logic functions tested
- [ ] All calculation functions tested for accuracy
- [ ] All validation rules tested

### Integration Testing
- [x] Database operations (CRUD) tested
- [x] Backup/restore operations tested
- [ ] Sync operations tested (if implemented)

### Widget Testing
- [ ] Key UI components tested
- [ ] Form validations tested
- [ ] Navigation flow tested

## Deliverables Checklist

- [ ] Functional Windows desktop app (native Flutter, EXE)
- [x] Functional macOS desktop app (native Flutter, DMG)
- [ ] Basic UI with essential screens (desktop-optimized)
- [x] Local data storage (SQLite on all platforms)
- [x] No authentication required for local usage
- [x] Optional Google Drive sync functionality (if time permits)
- [ ] All tests passing with 80%+ coverage
- [x] Documentation updated

## Notes

- 2025-11-23: Review log file not yet present; add entry when available.
- 2025-11-24: Dashboard, sales, and expense screens now auto-refresh after
  mutations; date filters respect inclusive ranges; light/dark theme toggle added
  to settings with local persistence.
- **Location Required:** All sales and expenses must have location assigned
- **No Local Auth:** App works immediately, no PIN/password needed
- **Platform Abstraction:** Code must use path_provider, responsive layouts
- **Mobile Exploration:** If time permits and codebase allows, attempt Android/iOS builds

## References

- [Technical Specification](../overview/tech_specs.md) - Section 9.1
- [Architecture Overview](../architecture/overview.md)
- [Code Style Guide](../guides/development/code-style.md)
- [Unit Testing Guide](../reference/unit-testing.md)

