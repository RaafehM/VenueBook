# Phase 1: MVP (Minimum Viable Product)

**Duration Estimate:** 8-12 weeks  
**Status:** Not Started  
**Last Updated:** 2025-11-23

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
- [ ] Create sale use cases (application layer)
  - [ ] Create sale use case
  - [ ] Update sale use case
  - [ ] Delete sale use case
  - [ ] Get sales by date range use case
  - [ ] Get sales by location use case
  - [ ] Validate sale (amount positive, location required, date not future)
- [ ] Build sales UI (presentation layer)
  - [ ] Quick sale entry form
    - [ ] Date selector (default today, can backdate)
    - [ ] Amount input (AED currency)
    - [ ] Location dropdown (required, searchable)
    - [ ] Notes field (optional, max 500 chars)
    - [ ] Submit button
  - [ ] Sales history list screen
    - [ ] Sortable table/list
    - [ ] Filters (date range, location)
    - [ ] Search by notes
    - [ ] Edit/Delete actions
    - [ ] Total sum display
- [ ] Write tests
  - [ ] Unit tests for use cases and validations
  - [x] Integration tests for repository
  - [ ] Widget tests for forms

### 3. Expense Entry and History
- [ ] Create expense entity (domain layer)
- [ ] Create expense type entity (domain layer)
- [ ] Create expense repository interface (domain layer)
- [ ] Implement SQLite expense repository (infrastructure layer)
- [ ] Pre-populate expense types (Salary, Utility, Rent, Supplies, Maintenance, Marketing, Other)
- [ ] Create expense use cases (application layer)
  - [ ] Create expense use case
  - [ ] Update expense use case
  - [ ] Delete expense use case
  - [ ] Get expenses by date range use case
  - [ ] Get expenses by location use case
  - [ ] Get expenses by type use case
  - [ ] Validate expense (amount positive, type required, location required, description required)
- [ ] Build expense UI (presentation layer)
  - [ ] Quick expense entry form
    - [ ] Date selector (default today, can backdate)
    - [ ] Amount input (AED currency)
    - [ ] Expense type dropdown (required)
    - [ ] Location dropdown (required, searchable)
    - [ ] Description field (required, max 500 chars)
    - [ ] Submit button
  - [ ] Expense history list screen
    - [ ] Sortable table/list
    - [ ] Filters (date range, location, expense type)
    - [ ] Search by description
    - [ ] Group by expense type option
    - [ ] Edit/Delete actions
    - [ ] Total sum display
- [ ] Write tests
  - [ ] Unit tests for use cases and validations
  - [ ] Integration tests for repository
  - [ ] Widget tests for forms

### 4. Account Owner Management and Withdrawals
- [ ] Create account owner entity (domain layer)
- [ ] Create owner withdrawal entity (domain layer)
- [ ] Create account owner repository interface (domain layer)
- [ ] Create withdrawal repository interface (domain layer)
- [ ] Implement SQLite repositories (infrastructure layer)
- [ ] Create use cases (application layer)
  - [ ] Create account owner use case
  - [ ] Create withdrawal use case
  - [ ] Get withdrawals by owner use case
  - [ ] Get withdrawals by date range use case
  - [ ] Validate withdrawal (amount positive, owner required, purpose required)
- [ ] Build account owner UI (presentation layer)
  - [ ] Account owner list screen
  - [ ] Add account owner screen
  - [ ] Owner withdrawal form
    - [ ] Account owner dropdown (required)
    - [ ] Amount input (AED currency)
    - [ ] Purpose field (required, max 500 chars)
    - [ ] Date selector (default today, can backdate)
    - [ ] Submit button
  - [ ] Withdrawal history screen
    - [ ] List view with filters
    - [ ] Total withdrawn per owner
- [ ] Write tests
  - [ ] Unit tests for use cases
  - [ ] Integration tests for repositories
  - [ ] Widget tests for UI

### 5. Basic Dashboard with Summary Cards
- [ ] Create dashboard use cases (application layer)
  - [ ] Get total sales for period use case
  - [ ] Get total expenses for period use case
  - [ ] Get net profit for period use case
  - [ ] Get profit after withdrawals use case
  - [ ] Get recent transactions use case
- [ ] Build dashboard UI (presentation layer)
  - [ ] Date range selector (default: current month)
    - [ ] Quick filters: Today, Week, Month, Quarter, Year, Custom Range
  - [ ] Summary cards
    - [ ] Total Sales (large display)
    - [ ] Total Expenses (large display, expandable breakdown)
    - [ ] Net Profit (prominent display)
    - [ ] Profit After Withdrawals (secondary, toggle view)
  - [ ] Expense breakdown (expandable)
    - [ ] Grouped by expense type
    - [ ] Percentage of total expenses
    - [ ] Visual indicators
  - [ ] Quick action buttons (Add Sale, Add Expense)
  - [ ] Recent transactions preview (last 5)
- [ ] Write tests
  - [ ] Unit tests for calculations
  - [ ] Widget tests for dashboard

### 6. Date Range Filtering
- [ ] Implement date range filtering in use cases
- [ ] Add date range picker component
- [ ] Integrate date filtering across all screens
- [ ] Write tests for date range logic

### 7. Simple Profit Calculations
- [ ] Implement profit calculator service (application layer)
  - [ ] Daily profit calculation: SUM(sales) - SUM(expenses) for a date
  - [ ] Period profit calculation: SUM(daily_profit) for date range
  - [ ] Profit after withdrawals: Period Profit - SUM(withdrawals)
  - [ ] Owner share profit: Location profit × (owner share % / 100)
  - [ ] Net profit by owner: SUM(owner_share_profit) across locations
- [ ] Ensure calculation order is correct:
  1. Calculate Period Profit (Sales - Expenses)
  2. Subtract Total Withdrawals → Profit After Withdrawals
  3. Calculate Owner Share Profit from Profit After Withdrawals
- [ ] Write comprehensive tests
  - [ ] Test all calculation formulas
  - [ ] Test edge cases (zero values, negative profits)
  - [ ] Test calculation accuracy

### 8. Local SQLite Database
- [ ] Set up database helper (infrastructure layer)
- [ ] Create all database tables (see tech specs section 4.1)
  - [ ] locations
  - [ ] ownership_shares
  - [ ] account_owners
  - [ ] sales_categories
  - [ ] expense_types
  - [ ] sales
  - [ ] expenses
  - [ ] owner_withdrawals
  - [ ] missed_day_notifications
  - [ ] app_settings
  - [ ] backups
- [ ] Create database indexes for performance
- [ ] Implement database migrations
- [ ] Test database operations
  - [ ] CRUD operations for all entities
  - [ ] Foreign key constraints
  - [ ] Data integrity

### 9. In-App Missed Day Notifications
- [ ] Create missed day detection service (application layer)
  - [ ] Check for missing sales or expenses (not both required)
  - [ ] Determine which entry type is missing (sales, expenses, or both)
  - [ ] Default check: last 5 days (customizable 1-90 days)
- [ ] Create missed day notification entity (domain layer)
- [ ] Implement notification repository (infrastructure layer)
- [ ] Build notification UI (presentation layer)
  - [ ] Notification box/bar on dashboard
  - [ ] Display format: "You missed [sales/expenses/both] for [X] day(s): [dates with details]"
  - [ ] Click to navigate to entry screen for that date
  - [ ] Dismiss individual notifications
  - [ ] Dismiss all notifications
  - [ ] Auto-clear when entries added
- [ ] Add notification settings
  - [ ] Enable/disable notifications
  - [ ] Configure check range (1-90 days)
  - [ ] Show/hide entry types in notifications
- [ ] Write tests
  - [ ] Unit tests for detection logic
  - [ ] Integration tests for notification storage
  - [ ] Widget tests for notification UI

### 10. Basic Backup/Restore (Local Only)
- [ ] Create backup service (infrastructure layer)
- [ ] Implement JSON export format with metadata
  - [ ] Metadata: version, export_date, device_id, total_records
  - [ ] Data: all tables as JSON arrays
  - [ ] Timestamps: created_at, updated_at for each record
- [ ] Implement backup creation
  - [ ] Export to JSON file
  - [ ] Save to device storage (path_provider)
  - [ ] Display last backup date/time
- [ ] Implement restore functionality
  - [ ] Parse JSON backup file
  - [ ] Restore database from backup
  - [ ] Verify data integrity
  - [ ] Confirmation dialog (overwrites current data)
- [ ] Write tests
  - [ ] Integration tests for backup/restore
  - [ ] Test JSON format compatibility

### 11. Optional Google Drive Sync
- [ ] Set up Google Drive API integration
- [ ] Implement Google Sign-In authentication
  - [ ] Only required when enabling sync
  - [ ] Store credentials securely
- [ ] Implement sync service (infrastructure layer)
  - [ ] JSON with metadata format
  - [ ] Initial sync: cloud version becomes source of truth
  - [ ] Daily sync: automatic at end of day (if enabled)
  - [ ] Manual sync: button available anytime
  - [ ] Conflict detection: timestamp comparison
  - [ ] Conflict resolution: user choice (keep local, keep cloud, manual)
  - [ ] New entries: appended from either source
- [ ] Build sync UI (presentation layer)
  - [ ] Settings > Cloud Sync screen
  - [ ] Enable/disable sync toggle
  - [ ] Google Sign-In button
  - [ ] Sync status indicator
  - [ ] Last sync timestamp
  - [ ] Manual sync button
  - [ ] Conflict resolution UI
- [ ] Write tests
  - [ ] Integration tests for sync operations
  - [ ] Test conflict detection and resolution

## Infrastructure Setup

### Project Structure
- [x] Set up Flutter project structure
- [ ] Create Clean Architecture layers
  - [ ] presentation/
  - [ ] application/
  - [ ] domain/
  - [ ] infrastructure/
- [ ] Set up state management (Riverpod or Bloc)
- [ ] Configure path_provider for file paths

### Database Setup
- [ ] Initialize SQLite database
- [ ] Create all tables with proper schema
- [ ] Set up database migrations
- [ ] Create indexes for performance

### Platform Configuration
- [ ] Configure Windows build
- [ ] Configure macOS build
- [ ] Test builds on both platforms
- [ ] Ensure platform abstraction throughout

## Testing Requirements

### Unit Testing
- [ ] 80%+ code coverage
- [ ] All business logic functions tested
- [ ] All calculation functions tested for accuracy
- [ ] All validation rules tested

### Integration Testing
- [ ] Database operations (CRUD) tested
- [ ] Backup/restore operations tested
- [ ] Sync operations tested (if implemented)

### Widget Testing
- [ ] Key UI components tested
- [ ] Form validations tested
- [ ] Navigation flow tested

## Deliverables Checklist

- [ ] Functional Windows desktop app (native Flutter, EXE)
- [ ] Functional macOS desktop app (native Flutter, DMG)
- [ ] Basic UI with essential screens (desktop-optimized)
- [ ] Local data storage (SQLite on all platforms)
- [ ] No authentication required for local usage
- [ ] Optional Google Drive sync functionality (if time permits)
- [ ] All tests passing with 80%+ coverage
- [ ] Documentation updated

## Notes

- 2025-11-23: Review log file not yet present; add entry when available.
- **Location Required:** All sales and expenses must have location assigned
- **No Local Auth:** App works immediately, no PIN/password needed
- **Platform Abstraction:** Code must use path_provider, responsive layouts
- **Mobile Exploration:** If time permits and codebase allows, attempt Android/iOS builds

## References

- [Technical Specification](../overview/tech_specs.md) - Section 9.1
- [Architecture Overview](../architecture/overview.md)
- [Code Style Guide](../guides/development/code-style.md)
- [Unit Testing Guide](../reference/unit-testing.md)

