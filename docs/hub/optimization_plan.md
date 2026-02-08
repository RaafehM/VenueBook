# Optimization Plan

This document outlines a strategy to improve the performance and maintainability of the VenueBook application, specifically focusing on the `ProfitCalculatorService` and database interactions.

## 1. Database Query Optimization

### Problem
Currently, the application fetches **all** raw transaction records (Sales, Expenses, Withdrawals) for a given date range into Dart memory and performs aggregation (summing, grouping) in the application layer.
- **Impact**: High memory usage for large date ranges; slow processing on the UI thread.
- **Locations**: `ProfitCalculatorService.calculate`.

### Solution
Offload aggregation to SQLite.
- Use `SUM(amount)` and `GROUP BY` clauses in SQL queries.
- Fetch only the aggregated stats needed for the summary and charts.

#### Specific Changes
- **Sales Repository**: Add `getSalesTotal(start, end)` returning `double`.
- **Sales Repository**: Add `getDailySalesTotals(start, end)` returning `List<DailyTotal>`.
- **ProfitService**: Use these optimized methods instead of `fetchByDateRange` -> `toList` -> `fold`.

## 2. Missing Indices

### Problem
Some foreign keys are used for filtering or joining but might lack explicit indices for optimal join performance.

### Solution
Ensure all filtered columns have indices.
- **[NEW]** Index on `sales(category_id)`: To speed up category-based analysis.
- **[VERIFY]** `expenses(expense_type_id)`: Already exists, but verify usage.

## 3. Compute Offloading (Isolates)

### Problem
Even with SQL optimizations, processing complex reports (like "Yearly" with daily breadowns) or exporting large logs can block the UI thread (jank).

### Solution
Move the `ProfitCalculatorService.calculate` logic into a background **Isolate** using `flutter/foundation.dart`'s `compute` function or specific Isolate spawning.
- **Impact**: Keeps the UI smooth (60fps) even during heavy calculation.

## 4. Caching Strategy

### Problem
Switching between tabs (e.g., "Month" -> "Week" -> "Month") triggers a full re-calculation every time.

### Solution
Implement a caching layer in `ProfitAnalysisController` or a dedicated `ReportCacheService`.
- **Key**: `Range_Start_End` (e.g., `2025-12-01_2025-12-31`).
- **Invalidation**: Invalidate cache only when a generic `DataRefreshEvent` (Sale/Expense added/edited) is fired.

## 5. UI Rendering

### Problem
`SingleChildScrollView` or `ListView` with complex children (Charts) can be expensive.

### Solution
- Ensure Charts (`fl_chart`) are only rebuilding when their specific data changes (use `const` widgets, specialized Riverpod providers).
- Use `RepaintBoundary` around complex charts to prevent repainting the entire screen on minor partial updates.

## 6. Implementation Task List

- [x] **Phase 1: SQL Aggregation**
  - [x] Implement `getSalesSummary` and `getExpenseSummary` in repositories.
  - [x] Refactor `ProfitCalculatorService` to use these.
- [x] **Phase 2: Logic Optimization (Replaced Background Processing)**
  - [x] Fixed N+1 query issue in `_aggregateOwnerProfitsWithWithdrawals`.
  - [x] (Skipped) Isolates deem unnecessary after SQL aggregation.
- [x] **Phase 3: Caching**
  - [x] Add `Map<String, ProfitCalculationResult> _cache` to controller.
- [x] **Phase 4: Missing Indices**
  - [x] Add index on `sales(category_id)`.
  - [x] Verify `expenses(expense_type_id)`.
- [x] **Phase 5: UI Rendering**
  - [x] Optimize chart rebuilding.
