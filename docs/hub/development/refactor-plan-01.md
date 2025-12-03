# Time Period Refactoring and UI Improvements

**Created:** 2025-01-27  
**Status:** In Progress  
**Branch:** `feature/time-period-refactoring-ui-improvements` (created from `dev`)

## Overview

This plan implements comprehensive changes to time period handling, notifications UI, dashboard components, location reports, profit analysis, and owner/shareholder management. All changes will be implemented in a feature branch created from `dev`.

## Branch Strategy

- **Branch Name:** `feature/time-period-refactoring-ui-improvements`
- **Base Branch:** `dev` (must be created from `dev`, not `main`)

## Task Breakdown

### Task 1: Refactor Time Period Calculations to Calendar-Based

**Goal:** Change all time period calculations from rolling periods (e.g., "last 30 days") to calendar-based periods (e.g., "current month", "current week", "current quarter", "current year").

**Files to Modify:**
- `lib/presentation/screens/dashboard/dashboard_controller.dart` - Update `_rangeForPreset()` method
- `lib/presentation/screens/profit_analysis/profit_analysis_controller.dart` - Update `_rangeForPreset()` method
- `lib/presentation/screens/location_report/location_report_controller.dart` - Update initial range to current month
- `lib/presentation/screens/sales/sales_controller.dart` - Update initial filter range
- `lib/presentation/screens/expenses/expenses_controller.dart` - Update initial filter range
- `lib/presentation/screens/account_owners/owner_withdrawal_controller.dart` - Update initial filter range
- `lib/presentation/screens/expense_breakdown/expense_breakdown_controller.dart` - Update initial filter range
- `lib/presentation/screens/export/export_controller.dart` - Update initial date range
- `lib/presentation/screens/account_owners/account_owner_management_screen.dart` - Update date range calculations
- `lib/presentation/screens/account_owners/owner_details_screen.dart` - Update date range calculations

**Checklist:**
- [x] Create utility functions for calendar-based period calculations:
  - [x] `startOfCurrentWeek()` - Returns Monday of current week
  - [x] `endOfCurrentWeek()` - Returns Sunday of current week
  - [x] `startOfCurrentMonth()` - Returns first day of current month
  - [x] `endOfCurrentMonth()` - Returns last day of current month
  - [x] `startOfCurrentQuarter()` - Returns first day of current quarter
  - [x] `endOfCurrentQuarter()` - Returns last day of current quarter
  - [x] `startOfCurrentYear()` - Returns January 1 of current year
  - [x] `endOfCurrentYear()` - Returns December 31 of current year
- [x] Update dashboard `_rangeForPreset()` to use calendar periods:
  - [x] Week: Monday to Sunday of current week
  - [x] Month: First to last day of current month
  - [x] Quarter: First to last day of current quarter
  - [x] Year: January 1 to December 31 of current year
- [x] Update profit analysis `_rangeForPreset()` with same calendar logic
- [x] Update location report initial state to use current month (first day to last day)
- [x] Update all other controllers to use calendar-based initial ranges
- [x] Remove all `subtract(Duration(days: X))` patterns for period calculations
- [x] Write unit tests for calendar period utility functions
- [x] Write integration tests for dashboard with calendar periods
- [x] Write integration tests for profit analysis with calendar periods
- [x] Run full test suite and fix any failures

### Task 2: Update Notifications UI and Functionality

**Goal:** Rename "Notification History" to "Notifications", remove history range picker, show only notifications within default lookback range, and add dismiss functionality to each notification.

**Files to Modify:**
- `lib/presentation/screens/dashboard/widgets/missed_day_history_dialog.dart` - Rename title, remove range picker, add dismiss buttons
- `lib/application/controllers/missed_day_notification_history_controller.dart` - Update to use lookback days instead of history range
- `lib/application/providers/missed_day_notification_providers.dart` - Update initial range calculation
- `lib/domain/repositories/missed_day_notification_repository.dart` - Add dismiss method if not present
- `lib/infrastructure/database/sqlite_missed_day_notification_repository.dart` - Implement dismiss method
- `lib/application/services/missed_day_detection_service.dart` - Add dismiss notification method

**Checklist:**
- [x] Rename dialog title from "Notification history" to "Notifications"
- [x] Remove `_RangePicker` widget and range selection functionality
- [x] Update `MissedDayNotificationHistoryController` to use `lookbackDays` from settings instead of `historyRangeDays`
- [x] Update initial range calculation in provider to use lookback days (default 5 days)
- [x] Add dismiss button (cross/tick icon) to each notification in the list
- [x] Implement `dismissNotification()` method in controller
- [x] Add `dismiss()` method to repository interface
- [x] Implement `dismiss()` in SQLite repository (update `isDismissed` and `dismissedAt`)
- [x] Add dismiss method to detection service
- [x] Filter out dismissed notifications from default view (or show them separately)
- [x] Update UI to show dismiss button only for non-dismissed notifications
- [x] Ensure dismissed notifications don't appear in dashboard notification prompts
- [x] Write unit tests for dismiss functionality
- [x] Write integration tests for notification dismissal
- [x] Run full test suite and fix any failures

### Task 3: Remove Missed Entry Reminders from Dashboard

**Goal:** Remove the `NotificationInboxPrompt` component from both dashboard overview and details tabs.

**Files to Modify:**
- `lib/presentation/screens/dashboard/dashboard_screen.dart` - Remove notification prompts
- `lib/presentation/screens/dashboard/widgets/notification_widgets.dart` - May need updates if used elsewhere

**Checklist:**
- [ ] Remove `NotificationInboxPrompt` from dashboard overview tab (around line 134-142)
- [ ] Remove `NotificationInboxPrompt` from dashboard details tab (around line 190-198)
- [ ] Remove unused imports if `NotificationInboxPrompt` is not used elsewhere
- [ ] Verify notifications are still accessible via other navigation (if applicable)
- [ ] Run full test suite and fix any failures

### Task 4: Update Location Reports for Current Month and All Locations Aggregation

**Goal:** Set default filter to current month (calendar month), and implement "All Locations" option that shows aggregate data for all locations.

**Files to Modify:**
- `lib/presentation/screens/location_report/location_report_controller.dart` - Update initial state and add aggregation logic
- `lib/application/use_cases/reports/location_report_use_case.dart` - Add support for all locations aggregation
- `lib/presentation/screens/location_report/location_report_screen.dart` - Update UI for "All Locations" message

**Checklist:**
- [ ] Update `LocationReportState.initial()` to use current month (first day to last day) instead of rolling 30 days
- [ ] Update `_refreshForSelection()` to handle `null` locationId for "All Locations"
- [ ] Create new use case method or extend existing to support all locations aggregation:
  - [ ] Aggregate sales across all locations
  - [ ] Aggregate expenses across all locations
  - [ ] Calculate total profit
  - [ ] Show combined statistics
- [ ] Update UI to show appropriate message when "All Locations" is selected and no location is chosen
- [ ] Update UI to display aggregate report when "All Locations" is selected
- [ ] Ensure filter still works with "All Locations" option
- [ ] Write unit tests for all locations aggregation
- [ ] Write integration tests for location reports with all locations
- [ ] Run full test suite and fix any failures

### Task 5: Refactor Profit Analysis Page

**Goal:** Remove ownership distribution chart, remove shareholder breakdown (old version), update details pane with collapsible locations, change default filter to current month, and update shareholder breakdown to show owner profit and profit after withdrawals.

**Files to Modify:**
- `lib/presentation/screens/profit_analysis/profit_analysis_screen.dart` - Remove chart, update UI structure
- `lib/presentation/screens/profit_analysis/profit_analysis_controller.dart` - Update initial range, add withdrawal calculations
- `lib/application/services/profit_calculator_service.dart` - Add withdrawal deduction per owner
- `lib/presentation/widgets/charts/owner_share_stacked_bar_chart.dart` - May be removed if unused

**Checklist:**
- [ ] Remove "Ownership Distribution" chart card from overview tab (lines 97-114)
- [ ] Remove old "Shareholder Breakdown" card from overview tab (if different from new one)
- [ ] Update details pane to show locations as collapsible sections:
  - [ ] Use `ExpansionTile` or similar for each location
  - [ ] Show location name and total profit in header
  - [ ] Show detailed breakdown when expanded
- [ ] Show total profit on the side (summary card or sidebar)
- [ ] Update initial range in controller to use current month (calendar month)
- [ ] Update shareholder breakdown calculation:
  - [ ] Calculate owner profit based on share percentage across all locations
  - [ ] Fetch withdrawals for each owner within the time period
  - [ ] Calculate profit after withdrawals (owner profit - owner withdrawals)
  - [ ] Display both values in shareholder breakdown
- [ ] Update `_buildOwnerRows()` to include withdrawal information
- [ ] Update UI to display owner profit and profit after withdrawals
- [ ] Write unit tests for withdrawal deduction per owner
- [ ] Write integration tests for profit analysis with withdrawals
- [ ] Run full test suite and fix any failures

### Task 6: Restructure Owner/Shareholder Relationship

**Goal:** Change location creation to select shareholders from existing owners instead of text input, bind owners as shareholders, and ensure withdrawals are only by owners.

**Files to Modify:**
- `lib/presentation/screens/locations/widgets/location_form_dialog.dart` - Replace text input with owner dropdown
- `lib/application/use_cases/location/location_use_cases.dart` - Update validation and mapping logic
- `lib/domain/entities/ownership_share.dart` - Ensure accountOwnerId is required
- `lib/presentation/screens/account_owners/account_owner_management_screen.dart` - Verify owner management
- `lib/application/use_cases/owner_withdrawal/owner_withdrawal_use_cases.dart` - Ensure validation requires accountOwnerId

**Checklist:**
- [ ] Update location form dialog:
  - [ ] Replace `TextEditingController` for owner name with owner selection dropdown
  - [ ] Fetch list of active owners from repository
  - [ ] Display owner dropdown instead of text field
  - [ ] Store `accountOwnerId` when owner is selected
  - [ ] Update `_ShareRow` to use owner selection
- [ ] Update location use cases:
  - [ ] Modify `_validateShares()` to ensure `accountOwnerId` is present
  - [ ] Update `_mapShares()` to use `accountOwnerId` from selected owner
  - [ ] Ensure owner name is populated from selected owner entity
- [ ] Update `OwnershipShare` entity validation:
  - [ ] Make `accountOwnerId` required (not nullable)
  - [ ] Ensure owner name matches selected owner
- [ ] Update database schema if needed:
  - [ ] Ensure `accountOwnerId` column exists and is not null
  - [ ] Add migration if schema change is needed
- [ ] Update withdrawal validation:
  - [ ] Ensure withdrawals can only be created for existing owners
  - [ ] Verify `accountOwnerId` is required in withdrawal creation
- [ ] Update profit calculations to use `accountOwnerId` for owner matching
- [ ] Write unit tests for location creation with owner selection
- [ ] Write unit tests for ownership share validation with accountOwnerId
- [ ] Write integration tests for location creation flow
- [ ] Write tests to ensure withdrawals require valid owner
- [ ] Run full test suite and fix any failures

### Task 7: Update Owner Profit Calculations with Withdrawals

**Goal:** Calculate owner profit per month based on share percentage across all locations, and show profit after deducting withdrawals made during the period.

**Files to Modify:**
- `lib/application/services/profit_calculator_service.dart` - Add withdrawal calculations per owner
- `lib/presentation/screens/profit_analysis/profit_analysis_controller.dart` - Update owner profit display
- `lib/domain/repositories/owner_withdrawal_repository.dart` - May need method to fetch withdrawals by owner and date range

**Checklist:**
- [ ] Add method to fetch withdrawals by owner and date range in withdrawal repository
- [ ] Update profit calculator service:
  - [ ] Calculate owner profit share across all locations for the period
  - [ ] Fetch withdrawals for each owner within the period
  - [ ] Calculate profit after withdrawals (owner profit - owner withdrawals)
  - [ ] Return both values in owner profit data structure
- [ ] Update profit analysis controller to display:
  - [ ] Owner profit (based on share percentage)
  - [ ] Owner withdrawals (for the period)
  - [ ] Profit after withdrawals
- [ ] Update UI components to show all three values clearly
- [ ] Write unit tests for owner profit calculation with withdrawals
- [ ] Write integration tests for profit analysis with owner withdrawals
- [ ] Run full test suite and fix any failures

### Task 8: Database Migration (if needed)

**Goal:** Ensure database schema supports all changes, especially making `accountOwnerId` required in ownership_shares table.

**Files to Modify:**
- `lib/infrastructure/database/app_database.dart` - Update schema and add migration
- `lib/infrastructure/database/migrations/` - Create new migration file if needed

**Checklist:**
- [ ] Review current database schema for `ownership_shares` table
- [ ] If `accountOwnerId` is nullable, create migration to:
  - [ ] Make `accountOwnerId` NOT NULL
  - [ ] Handle existing data (may need to create owners for existing shares)
- [ ] Test migration on sample database
- [ ] Write migration tests
- [ ] Run full test suite and fix any failures

### Task 9: Testing and Validation

**Goal:** Ensure all changes work correctly together and all tests pass.

**Checklist:**
- [ ] Run full test suite: `flutter test`
- [ ] Fix any test failures
- [ ] Test time period calculations manually:
  - [ ] Verify month shows current calendar month
  - [ ] Verify week shows Monday-Sunday of current week
  - [ ] Verify quarter shows current calendar quarter
  - [ ] Verify year shows current calendar year
- [ ] Test notifications:
  - [ ] Verify notifications show within lookback range (default 5 days)
  - [ ] Verify dismiss functionality works
  - [ ] Verify dismissed notifications don't appear in dashboard
- [ ] Test location reports:
  - [ ] Verify default is current month
  - [ ] Verify "All Locations" shows aggregate data
- [ ] Test profit analysis:
  - [ ] Verify default is current month
  - [ ] Verify locations are collapsible
  - [ ] Verify shareholder breakdown shows profit and profit after withdrawals
- [ ] Test owner/shareholder relationship:
  - [ ] Verify location creation uses owner dropdown
  - [ ] Verify withdrawals require valid owner
  - [ ] Verify profit calculations use accountOwnerId
- [ ] Test on both Windows and macOS platforms
- [ ] Update any affected documentation

## Implementation Notes

1. **Calendar Period Calculations:** All period calculations should use calendar boundaries, not rolling periods. For example:
   - Month: January 1-31, not "last 30 days from today"
   - Week: Monday-Sunday of current week, not "last 7 days"
   - Quarter: Q1 (Jan-Mar), Q2 (Apr-Jun), etc.
   - Year: January 1 - December 31 of current year

2. **Notifications Default Range:** Use `lookbackDays` setting (default 5 days) to determine which notifications to show, not `historyRangeDays`.

3. **Owner/Shareholder Binding:** When creating a location, shareholders must be selected from existing owners. The `accountOwnerId` field in `OwnershipShare` should be required and used for all profit calculations.

4. **Withdrawal Deduction:** Withdrawals are deducted per owner from their individual profit share, not from the total profit before distribution.

5. **Testing Requirements:** All tasks must end with unit tests and integration tests. Run the full test suite after each major change.

## Files Summary

**Modified Files (estimated):**
- ~25-30 files across presentation, application, domain, and infrastructure layers
- New utility functions for calendar period calculations
- Database migration (if schema changes needed)

**New Files (if needed):**
- Migration file for database schema updates
- Utility file for calendar period calculations (if shared across controllers)

## Dependencies

- No new external dependencies required
- All changes use existing Flutter/Dart packages

## Risk Assessment

- **Medium Risk:** Owner/shareholder restructuring requires database migration and data validation
- **Low Risk:** Time period refactoring is mostly calculation changes
- **Low Risk:** UI changes are straightforward component updates

## Success Criteria

- All time periods use calendar boundaries
- Notifications show within lookback range with dismiss functionality
- Dashboard no longer shows missed entry reminders
- Location reports default to current month and support "All Locations"
- Profit analysis shows collapsible locations and owner profit after withdrawals
- Location creation requires selecting owners from existing owners list
- All tests pass with 80%+ coverage
- App works correctly on Windows and macOS

