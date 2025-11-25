# Phase 2: Enhanced Features

**Duration Estimate:** 4-6 weeks  
**Status:** Not Started  
**Last Updated:** 2025-11-23  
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
- [ ] Create export service (infrastructure layer)
- [ ] Implement CSV export
  - [ ] Export sales data
  - [ ] Export expense data
  - [ ] Export complete financial report
- [ ] Implement Excel export (XLSX)
  - [ ] Use xlsx package
  - [ ] Export with formatting
  - [ ] Multiple sheets if needed
- [ ] Build export UI (presentation layer)
  - [ ] Export screen
  - [ ] Export options (sales, expenses, complete report)
  - [ ] Date range selector
  - [ ] Format selector (CSV, Excel)
  - [ ] Share/email exported file
- [ ] Write tests
  - [ ] Integration tests for export functionality
  - [ ] Test file format correctness

### 8. Enhanced Missed Day Notification Features
- [ ] Add notification history
  - [ ] Store dismissed notifications
  - [ ] Re-enable dismissed notifications
- [ ] Add custom date range configuration
  - [ ] User can set custom range (1-90 days)
  - [ ] Per-user preference
- [ ] Enhance notification display
  - [ ] Notification history view
  - [ ] Filter by date range
  - [ ] Show notification details
- [ ] Write tests
  - [ ] Unit tests for notification history
  - [ ] Widget tests

### 9. Mobile App Builds (Android and iOS) - If Codebase Allows
- [ ] Evaluate codebase compatibility
  - [ ] Check UI uses responsive layouts
  - [ ] Check file paths use path_provider
  - [ ] Check no desktop-only dependencies
  - [ ] Check platform checks use Flutter detection
  - [ ] Check database operations abstracted
- [ ] If compatible, proceed with mobile builds
  - [ ] Android build
    - [ ] Test on Android device/emulator
    - [ ] Build release APK
    - [ ] Test APK installation
  - [ ] iOS build (if Mac available)
    - [ ] Test on iOS device/simulator
    - [ ] Build release (requires Apple Developer account)
- [ ] Mobile-specific UI adjustments (if needed)
  - [ ] Bottom navigation for mobile
  - [ ] Touch-optimized interactions
  - [ ] Responsive layouts
- [ ] Write tests
  - [ ] Test on both mobile platforms
  - [ ] Verify platform abstraction works

### 10. Dark Mode Theme
- [ ] Implement theme system
  - [ ] Light theme (default)
  - [ ] Dark theme
  - [ ] System theme (follows OS)
- [ ] Create theme configuration
- [ ] Add theme toggle in settings
- [ ] Test theme across all screens
- [ ] Write tests
  - [ ] Widget tests for theme switching

## Infrastructure Enhancements

### Performance Optimizations
- [ ] Database query optimization
- [ ] Add missing indexes
- [ ] Optimize chart rendering
- [ ] Lazy loading for large lists

### Code Quality
- [ ] Refactor based on Phase 1 learnings
- [ ] Improve error handling
- [ ] Enhance logging
- [ ] Code review and cleanup

## Testing Requirements

### Expanded Test Coverage
- [ ] Maintain 80%+ coverage
- [ ] Add tests for new features
- [ ] Integration tests for export
- [ ] Integration tests for attachments
- [ ] Widget tests for charts

### Mobile Testing (If Built)
- [ ] Test on Android devices
- [ ] Test on iOS devices (if built)
- [ ] Verify platform abstraction

## Deliverables Checklist

- [ ] Enhanced features implemented
- [ ] Charts and visual analytics working
- [ ] Data export functional (CSV, Excel)
- [ ] Mobile builds (if codebase allows)
- [ ] Dark mode theme
- [ ] All tests passing with 80%+ coverage
- [ ] Documentation updated

## Notes

- **Mobile Builds:** Only proceed if codebase allows without major refactoring
- **Performance:** Monitor and optimize as needed
- **User Feedback:** Collect feedback from Phase 1 for Phase 2 improvements

## References

- [Technical Specification](../overview/tech_specs.md) - Section 9.2
- [Architecture Overview](../architecture/overview.md)
- [Code Style Guide](../guides/development/code-style.md)
- [Unit Testing Guide](../reference/unit-testing.md)

