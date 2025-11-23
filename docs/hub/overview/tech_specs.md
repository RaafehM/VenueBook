# VenueBooks - Technical Specification Document

## Document Information
- **Product Name:** VenueBooks
- **Version:** 1.0
- **Date:** November 23, 2025
- **Target Users:** Small business owners managing multiple venues (1-2 concurrent users)
- **Platform:** Cross-platform (Primary: Windows Desktop + macOS; Secondary: Android + iOS - if codebase allows)

---

## 1. Executive Summary

VenueBooks is an offline-first financial management application designed for small business owners managing multiple venues (cafes, clubs, etc.). The app enables daily tracking of sales and expenses, ownership share management, profit calculation, and comprehensive financial reporting. The application works standalone without requiring internet connectivity, with optional cloud sync for multi-device access.

---

## 2. Core Objectives

- Provide a simple, intuitive interface for daily financial data entry
- Track multiple business locations with individual ownership structures
- Calculate profits considering ownership shares and withdrawals
- Generate comprehensive financial reports with visual analytics
- Ensure data privacy and security with offline-first architecture
- Support cross-platform usage (desktop-first, with mobile compatibility if possible)

---

## 3. Technical Architecture

### 3.1 Technology Stack

**Primary Platforms: Windows Desktop + macOS (Laptop-First Approach)**
**Secondary Platforms: Android + iOS (If Codebase Compatibility Allows)**

#### **Primary: Windows Desktop (Flutter Native)**
- **Frontend:** Flutter 3.x
- **Local Database:** SQLite (via sqflite package)
- **State Management:** Riverpod or Bloc
- **Cloud Sync:** Google Drive API (optional, opt-in)
- **Authentication:** Google Sign-In (only for Google Drive sync binding)
- **Notifications:** In-app notification system (no system notifications)
- **Charts:** fl_chart
- **File Storage:** Native file system access
- **Distribution:** Direct EXE installation (no Microsoft Store required)
- **Priority:** Primary platform

**Advantages:**
- Native Windows performance
- Full file system and device API access
- Direct EXE distribution (no fees or store approval)
- Strong offline support with SQLite
- Keyboard shortcuts and desktop-optimized UI
- Works fully offline without authentication

#### **Primary: macOS (Flutter Native)**
- **Frontend:** Flutter 3.x (same codebase as Windows)
- **Local Database:** SQLite (via sqflite package)
- **State Management:** Riverpod or Bloc (shared with Windows)
- **Cloud Sync:** Google Drive API (optional, opt-in)
- **Authentication:** Google Sign-In (only for Google Drive sync binding)
- **Notifications:** In-app notification system (no system notifications)
- **Charts:** fl_chart
- **File Storage:** Native file system access
- **Distribution:** Direct DMG installation (no Mac App Store required)
- **Priority:** Primary platform

**Advantages:**
- Native macOS performance
- Full file system and device API access
- Direct DMG distribution (no fees or store approval)
- Strong offline support with SQLite
- Keyboard shortcuts and desktop-optimized UI
- Works fully offline without authentication

#### **Secondary: Android (Flutter Native) - If Compatible**
- **Frontend:** Flutter 3.x (same codebase)
- **Local Database:** SQLite (via sqflite package)
- **Distribution:** Direct APK installation (no app store required)
- **Priority:** Secondary platform (build if codebase allows without major changes)

#### **Secondary: iOS (Flutter Native) - If Compatible**
- **Frontend:** Flutter 3.x (same codebase)
- **Local Database:** SQLite (via sqflite package)
- **Distribution:** Requires Apple Developer account ($99/year) or TestFlight
- **Priority:** Secondary platform (build if codebase allows without major changes)

**Note on Mobile Compatibility:**
- Code should be written with platform abstraction in mind
- Aim for maximum code reuse across desktop and mobile
- Mobile builds should be attempted if the codebase structure allows without significant refactoring
- If mobile compatibility requires major architectural changes, focus on desktop platforms only

**Mobile Build Feasibility Criteria:**
Code should be structured to allow mobile builds if the following criteria are met:
- ✅ UI uses responsive layouts (not hardcoded desktop window sizes)
- ✅ File paths use path_provider package (not hardcoded paths)
- ✅ No desktop-only package dependencies
- ✅ Platform checks use Flutter's platform detection (kIsWeb, Platform.isWindows, etc.)
- ✅ Database operations abstracted (same SQLite schema works on all platforms)
- ✅ State management is platform-agnostic

If these criteria are met, mobile builds (Android/iOS) can be attempted. If major refactoring is required, focus on desktop platforms only.

**Shared Codebase Benefits:**
- ~90-95% code sharing between Windows and macOS (primary platforms)
- Same business logic, UI components, and state management
- Unified development and maintenance
- Consistent user experience across desktop platforms
- Potential for mobile builds if code structure allows

### 3.2 Architecture Pattern

**Clean Architecture with Offline-First Design**

```
┌─────────────────────────────────────┐
│        Presentation Layer           │
│    (UI Components & Screens)        │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│       Application Layer             │
│   (Business Logic & Use Cases)      │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│          Domain Layer               │
│    (Entities & Business Rules)      │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│      Data/Infrastructure Layer      │
│  ┌────────────┐    ┌─────────────┐ │
│  │   SQLite   │    │ Google Drive│ │
│  │  Database  │    │  Sync (Opt) │ │
│  │  (Local)   │    │             │ │
│  └────────────┘    └─────────────┘ │
└─────────────────────────────────────┘
```

### 3.3 Data Storage Strategy

**All Platforms:**
- **Primary Storage:** Local SQLite database (via sqflite package)
- **Backup/Sync Storage:** Google Drive (encrypted JSON or SQLite file) - optional, opt-in

**Sync Strategy:**
- App operates fully offline with local SQLite database
- No authentication required for local app usage
- Google Drive sync is optional and opt-in
- User must authenticate with Google account only when enabling Drive sync
- Sync to Google Drive triggered manually or on app close (if enabled)
- Last-write-wins conflict resolution (since single user)
- Version control with timestamp-based backups
- Encrypted file storage in Google Drive app folder (when sync is enabled)

**Data Abstraction:**
- Unified SQLite database across all platforms (Windows, macOS, Android, iOS)
- Same data models and business logic across all platforms
- Platform-specific file path handling abstracted via path_provider
- Consistent database schema and operations across platforms

---

## 4. Data Models

### 4.1 Database Schema

#### **Table: locations**
```sql
CREATE TABLE locations (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT 1
);
```

#### **Table: ownership_shares**
```sql
CREATE TABLE ownership_shares (
    id TEXT PRIMARY KEY,
    location_id TEXT NOT NULL,
    owner_name TEXT NOT NULL,
    share_percentage REAL NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (location_id) REFERENCES locations(id) ON DELETE CASCADE,
    CHECK (share_percentage >= 0 AND share_percentage <= 100)
);
```

#### **Table: account_owners**
```sql
CREATE TABLE account_owners (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT 1
);
```

#### **Table: sales_categories**
```sql
CREATE TABLE sales_categories (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT 1
);
```

#### **Table: expense_types**
```sql
CREATE TABLE expense_types (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT 1
);

-- Pre-populate with: Salary, Utility, Rent, Supplies, Maintenance, Marketing, Other
```

#### **Table: sales**
```sql
CREATE TABLE sales (
    id TEXT PRIMARY KEY,
    location_id TEXT NOT NULL,
    amount REAL NOT NULL,
    category_id TEXT,
    notes TEXT,
    transaction_date DATE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (location_id) REFERENCES locations(id),
    FOREIGN KEY (category_id) REFERENCES sales_categories(id),
    CHECK (amount >= 0)
);
```

#### **Table: expenses**
```sql
CREATE TABLE expenses (
    id TEXT PRIMARY KEY,
    location_id TEXT NOT NULL,
    amount REAL NOT NULL,
    expense_type_id TEXT NOT NULL,
    description TEXT NOT NULL,
    transaction_date DATE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (location_id) REFERENCES locations(id),
    FOREIGN KEY (expense_type_id) REFERENCES expense_types(id),
    CHECK (amount >= 0)
);
```

#### **Table: owner_withdrawals**
```sql
CREATE TABLE owner_withdrawals (
    id TEXT PRIMARY KEY,
    account_owner_id TEXT NOT NULL,
    amount REAL NOT NULL,
    purpose TEXT NOT NULL,
    withdrawal_date DATE NOT NULL,
    deduct_by_shares BOOLEAN DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (account_owner_id) REFERENCES account_owners(id),
    CHECK (amount >= 0)
);
```

#### **Table: attachments**
```sql
CREATE TABLE attachments (
    id TEXT PRIMARY KEY,
    reference_type TEXT NOT NULL,
    reference_id TEXT NOT NULL,
    file_path TEXT NOT NULL,
    file_name TEXT NOT NULL,
    file_size INTEGER,
    mime_type TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
-- reference_type: 'sale' or 'expense'
-- reference_id: ID of the sale or expense record
```

#### **Table: missed_day_notifications**
```sql
CREATE TABLE missed_day_notifications (
    id TEXT PRIMARY KEY,
    missed_date DATE NOT NULL UNIQUE,
    is_dismissed BOOLEAN DEFAULT 0,
    dismissed_at DATETIME,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Tracks days where no sales or expenses were entered
-- Notification shown in-app when user opens app and missed days are detected
```

#### **Table: app_settings**
```sql
CREATE TABLE app_settings (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Store: default_currency, sync_enabled, last_sync_time, google_account_email
```

#### **Table: backups**
```sql
CREATE TABLE backups (
    id TEXT PRIMARY KEY,
    backup_path TEXT NOT NULL,
    backup_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    file_size INTEGER,
    backup_type TEXT DEFAULT 'manual'
);
-- backup_type: 'manual', 'auto', 'cloud'
```

### 4.2 Entity Relationships

```
locations (1) ──────< (Many) ownership_shares
locations (1) ──────< (Many) sales
locations (1) ──────< (Many) expenses
account_owners (1) ─< (Many) owner_withdrawals
sales_categories (1) < (Many) sales [optional]
expense_types (1) ──< (Many) expenses
sales/expenses (1) ─< (Many) attachments
```

### 4.3 Calculated Fields (Not Stored, Computed on Query)

- **Daily Profit:** SUM(sales) - SUM(expenses) for a date
- **Period Profit:** SUM(daily_profit) for date range
- **Profit After Withdrawals:** Period Profit - SUM(owner_withdrawals)
- **Owner Share Profit:** (Location profit × owner share percentage / 100)
- **Net Profit by Owner:** SUM(owner_share_profit) across all locations

**Calculation Order:**
1. Calculate Period Profit (Total Sales - Total Expenses) for selected period
2. Subtract Total Withdrawals → Profit After Withdrawals
3. Calculate Owner Share Profit from Profit After Withdrawals (per location)
4. Net Profit by Owner = SUM(Owner Share Profit × Share %) across all locations

**Note:** Withdrawals are deducted from overall profit BEFORE calculating owner share distributions.

---

## 5. Feature Specifications

### 5.1 Authentication & Security

#### **5.1.1 Initial Setup**
- App launches without any authentication required
- User can start using the app immediately
- No PIN, password, or biometric authentication needed for local usage

#### **5.1.2 Google Drive Sync (Optional)**
- User can optionally enable Google Drive sync in Settings
- When enabling sync, user authenticates with Google account via Google Sign-In
- Google account is only used for Drive sync functionality
- User can disable sync at any time
- App continues to work fully offline even if sync is disabled

#### **5.1.3 Data Security**
- Local SQLite database (unencrypted by default for MVP)
- Cloud backup files can be encrypted before upload to Google Drive (future enhancement)
- Secure storage of Google account tokens (when sync enabled)
- Note: Database encryption (SQLCipher) is deferred to future phases

### 5.2 Location Management

#### **5.2.1 Add Location**
**Screen:** Location Setup Form
- Input: Location name (required, max 100 characters)
- Input: Description (optional, max 500 characters)
- Dynamic fields for ownership shares:
  - Owner name (text input)
  - Share percentage (number input, 0-100)
  - Add/Remove owner buttons
- Validation: Total ownership shares must equal 100%
- Action: Save location and ownership records

#### **5.2.2 View/Edit Locations**
**Screen:** Location List
- Display all active locations as cards
- Show location name and total ownership structure
- Actions: Edit, Archive (soft delete), View details
- Search/filter locations

#### **5.2.3 Location Details**
**Screen:** Location Detail View
- Display location information
- Show ownership breakdown with visual chart (pie chart)
- Quick stats: Total sales, expenses, profit for current month
- Navigation to location-specific reports

### 5.3 Sales Entry

#### **5.3.1 Add Sale**
**Screen:** Quick Sale Entry Form
- Date selector (default: today, can backdate)
- Amount input (number, required, AED currency)
- Location dropdown (required, searchable)
- Category dropdown (optional, customizable list)
- Notes field (optional, multiline, max 500 characters)
- Attachment button (optional, photos/receipts)
- Submit button

**Validations:**
- Amount must be positive
- Location must be selected
- Date cannot be in future

#### **5.3.2 View/Edit Sales**
**Screen:** Sales History List
- Sortable table/list view
- Columns: Date, Location, Category, Amount, Notes (truncated)
- Filters: Date range, Location, Category
- Search by notes
- Actions per row: Edit, Delete (with confirmation)
- Total sum displayed at bottom

### 5.4 Expense Entry

#### **5.4.1 Add Expense**
**Screen:** Quick Expense Entry Form
- Date selector (default: today, can backdate)
- Amount input (number, required, AED currency)
- Expense type dropdown (required, customizable: Salary, Utility, Rent, Supplies, Maintenance, Marketing, Other)
- Location dropdown (optional, searchable)
- Description field (required, multiline, max 500 characters)
- Attachment button (optional, photos/receipts)
- Submit button

**Validations:**
- Amount must be positive
- Expense type must be selected
- Description required

#### **5.4.2 View/Edit Expenses**
**Screen:** Expense History List
- Sortable table/list view
- Columns: Date, Type, Location, Amount, Description (truncated)
- Filters: Date range, Location, Expense Type
- Search by description
- Actions per row: Edit, Delete (with confirmation)
- Total sum displayed at bottom
- Group by expense type option with expandable sections

### 5.5 Account Owner Management

#### **5.5.1 Add Account Owner**
**Screen:** Account Owner Setup
- Input: Owner name (required, max 100 characters)
- List of existing account owners with active/inactive status
- Actions: Add, Edit, Archive

**Note:** Account owners are independent entities from location ownership shares. They represent individuals/entities who can withdraw money from the overall business profit, regardless of their ownership percentage in any specific location. This is purely a ledger system to track who withdrew money, how much, and for what purpose. Account owners do not need to have ownership shares in any location to make withdrawals.

#### **5.5.2 Record Withdrawal**
**Screen:** Owner Withdrawal Form
- Account owner dropdown (required)
- Amount input (number, required, AED currency)
- Purpose field (required, multiline, max 500 characters)
- Date selector (default: today, can backdate)
- Deduction mode selector:
  - Option 1: Deduct from overall profit before owner share calculation (default, current implementation)
  - Option 2: Deduct based on ownership shares (future enhancement - requires clarification before implementation)
- Submit button

**Validations:**
- Amount must be positive
- Owner must be selected
- Purpose required

#### **5.5.3 View Withdrawals**
**Screen:** Withdrawal History
- List view of all withdrawals
- Columns: Date, Owner, Amount, Purpose
- Filters: Date range, Owner
- Actions: Edit, Delete (with confirmation)
- Total withdrawn per owner displayed
- Option to view "Adjusted Profit" calculation

### 5.6 Dashboard & Summary

#### **5.6.1 Main Dashboard**
**Screen:** Dashboard Home
- Date range selector (default: Current month)
  - Quick filters: Today, Week, Month, Quarter, Year, Custom Range
- Summary cards:
  - **Total Sales:** Large display with trend indicator
  - **Total Expenses:** Large display with trend indicator (expandable for breakdown)
  - **Net Profit:** Prominent display (Sales - Expenses)
  - **Profit After Withdrawals:** Secondary calculation (toggle view)
- Quick action buttons: Add Sale, Add Expense
- Recent transactions preview (last 5)

**Expense Breakdown (Expandable):**
- Grouped by expense type
- Show percentage of total expenses
- Visual indicator (progress bars or small charts)

#### **5.6.2 Visual Analytics**
**Screen:** Reports & Charts
- Period selector (same as dashboard)
- Chart types (user can toggle):
  - Line chart: Sales vs Expenses over time
  - Bar chart: Profit by location
  - Pie chart: Expense breakdown by type
  - Pie chart: Sales breakdown by category (if categories used)
  - Bar chart: Daily/Weekly/Monthly comparison
- Always include numerical data table below charts
- Export button for data

#### **5.6.3 Profit Calculator**
**Screen:** Profit Analysis
- Period selector
- Display:
  - Gross Profit (Sales - Expenses)
  - Total Withdrawals
  - Net Profit (Gross Profit - Withdrawals)
- If "deduct by shares" withdrawals exist, show adjusted calculation
- Breakdown by location with ownership share profit distribution
- Visual representation (stacked bar chart)

### 5.7 Category & Type Management

#### **5.7.1 Sales Categories**
**Screen:** Manage Sales Categories
- List of existing categories
- Add new category (text input)
- Actions: Edit name, Archive (soft delete)
- Default: No pre-populated categories

#### **5.7.2 Expense Types**
**Screen:** Manage Expense Types
- List of existing types
- Add new type (text input)
- Actions: Edit name, Archive (soft delete)
- Pre-populated: Salary, Utility, Rent, Supplies, Maintenance, Marketing, Other

### 5.8 In-App Notifications

#### **5.8.1 Missed Day Detection**
- App automatically checks for days with missing sales or expense entries
- When app is opened, checks past days (default: last 5 days, customizable in Settings: 1-90 days)
- Identifies days where either sales OR expenses are missing (not both required)
- Determines which specific entry type is missing (sales, expenses, or both)
- Creates notification entries for missed days with details of what's missing

#### **5.8.2 In-App Notification Display**
**Screen:** Notification Box/Bar (visible on Dashboard or as dismissable banner)
- Shows notification when missed days are detected
- Display format: "You missed [sales/expenses/both] for [X] day(s): [list of dates with details]"
- Example: "You missed expenses for 2 day(s): November 20, 2025 (no expenses), November 22, 2025 (no expenses)"
- Example: "You missed both sales and expenses for 1 day(s): November 21, 2025"
- Shows specific missing entry type for each date
- Clicking notification can navigate to quick entry screen for that date
- Notification appears each time app opens until dismissed or entries are added

#### **5.8.3 Notification Management**
- **Dismiss/Silence:** User can dismiss individual missed day notifications
- **Dismiss All:** Option to dismiss all current missed day notifications
- **Auto-Clear:** Notification automatically clears when user adds entries for that missed day
- **Settings:** Option to enable/disable missed day notifications in Settings
- **Notification History:** Dismissed notifications are stored but can be re-enabled if needed
- **Visual Indicator:** Notification badge or icon on Dashboard when missed days exist

### 5.9 Data Management

#### **5.9.1 Backup**
**Manual Backup:**
- Screen: Settings > Backup & Restore
- Action: "Create Backup"
- Process:
  - Export format: JSON with metadata (recommended for cross-platform compatibility and Excel conversion)
  - JSON structure includes:
    - Metadata: version, export_date, device_id, total_records
    - Data: all tables as JSON arrays with full record details
    - Timestamps: created_at, updated_at for each record (enables conflict detection)
  - Alternative: SQLite database file (faster, but platform-specific)
  - Save to device storage
  - Optionally upload to Google Drive
- Display last backup date/time

**Auto Backup:**
- Scheduled nightly (3 AM) or on app close
- Keep last 10 local backups
- Rotate old backups automatically
- Upload to Google Drive if sync enabled
- Uses JSON format for cross-platform compatibility

#### **5.9.2 Restore**
**Screen:** Settings > Backup & Restore
- Action: "Restore from Backup"
- Source options:
  - Local device storage
  - Google Drive
- Select backup file/date
- Confirmation dialog (overwrites current data)
- Process:
  - Parse JSON backup file (or SQLite if using database format)
  - Restore database from backup
  - Verify data integrity
  - Confirm restoration success

#### **5.9.3 Data Export**
**Screen:** Reports > Export
- Export formats: CSV, Excel (XLSX), PDF
- Export options:
  - Sales data
  - Expense data
  - Complete financial report
  - Custom date range
- Email or share exported file

#### **5.9.4 Cloud Sync (Google Drive) - Optional**
**Setup:**
- Settings > Cloud Sync
- User can enable/disable sync toggle
- When enabling sync for the first time:
  - Google Sign-In authentication required
  - Grant app access to Google Drive app folder
  - User authenticates with Google account
- App works fully without sync - no authentication required for local usage

**Sync Format:**
- Uses JSON with metadata format for cross-platform compatibility
- JSON structure enables easy Excel conversion and conflict detection
- Each record includes: id, data fields, created_at, updated_at, last_synced_at, device_id
- JSON format allows for:
  - Easy conversion to Excel using standard libraries
  - Conflict detection via timestamp comparison
  - Human-readable format for debugging
  - Single file containing all data with metadata

**Sync Process:**
- Only active if user has opted in and authenticated
- **Initial Sync:** When first linking Google Drive, cloud version becomes the source of truth
- **Daily Sync:** Automatic sync at end of day (if enabled)
- **Manual Sync:** Manual sync button available anytime
- **Conflict Detection:**
  - Compares updated_at timestamps between local and cloud versions
  - If local record was modified after last sync → conflict detected
  - User is notified of conflicts with option to:
    - Keep local version (overwrite cloud)
    - Keep cloud version (overwrite local)
    - Review and resolve manually
- **New Entries:** New entries from either source are appended (no conflict)
- Sync status indicator (synced, syncing, error, conflict detected, disabled)
- Last sync timestamp displayed
- User can disable sync at any time (app continues to work offline)

### 5.10 Settings & Preferences

#### **5.10.1 General Settings**
- Currency: AED (Dubai Dirham) - display only for MVP
- Date format: DD/MM/YYYY or MM/DD/YYYY
- Default dashboard period: Month, Week, Custom
- Theme: Light, Dark, System

#### **5.10.2 Security Settings**
- Enable/disable Google Drive sync
- Manage Google account binding
- Optional: Enable database encryption
- Optional: Set encryption passphrase

#### **5.10.3 Notification Settings**
- Enable/disable missed day notifications
- Configure missed day check range (default: 5 days, customizable: 1-90 days)
- Show/hide notification badge on Dashboard
- Show/hide specific entry type in notifications (sales, expenses, or both)
- Option to automatically dismiss notifications older than X days
- Clear all dismissed notifications
- Re-enable dismissed notifications if needed

#### **5.10.4 Data Settings**
- Data retention period: 10 years (display only for MVP)
- Cloud sync settings
- Backup preferences
- Clear cache
- Delete all data (with confirmation)

#### **5.10.5 About**
- App version
- Privacy policy
- Terms of service
- Contact support
- Rate the app

---

## 6. User Interface & Experience

### 6.1 Design Principles

- **Simplicity:** Clean, uncluttered interfaces focused on core tasks
- **Speed:** Quick entry forms with minimal taps/clicks
- **Clarity:** Clear visual hierarchy and labeling
- **Consistency:** Uniform design language across all screens
- **Accessibility:** Minimum font size 14pt, high contrast, screen reader support

### 6.2 Navigation Structure

```
Main Navigation (Bottom/Side Bar)
├── Dashboard (Home)
├── Quick Entry
│   ├── Add Sale
│   └── Add Expense
├── History
│   ├── Sales
│   ├── Expenses
│   └── Withdrawals
├── Reports & Analytics
├── Management
│   ├── Locations
│   ├── Account Owners
│   ├── Categories
│   └── Expense Types
└── Settings
```

### 6.3 Screen Wireframe Requirements

#### **Desktop (Primary - Windows & macOS)**
- Side navigation panel (desktop-optimized)
- Multi-column layouts where appropriate
- Keyboard shortcuts for power users
- Hover states and tooltips
- Resizable panels for charts/tables
- Mouse and keyboard interactions
- Window resizing support
- Menu bars and context menus

#### **Mobile (Secondary - If Codebase Allows)**
- Bottom navigation bar (5 items max) - if mobile build is created
- Single-column layouts - if mobile build is created
- FAB (Floating Action Button) for quick add - if mobile build is created
- Touch gestures for common actions - if mobile build is created
- Pull-to-refresh on list screens - if mobile build is created
- **Note:** Mobile UI considerations are secondary; primary focus is desktop experience

### 6.4 Key UI Components

#### **Forms**
- Floating labels or top-aligned labels
- Clear validation messages inline
- Auto-focus on first input field
- Submit button always visible (sticky footer on mobile if mobile build is created)
- Cancel/Back button clearly visible

#### **Lists/Tables**
- Alternating row colors for readability
- Sortable column headers
- Pagination or infinite scroll (100 items per page)
- Empty state messages with action prompts
- Loading skeletons during data fetch

#### **Charts**
- Interactive (tap/click for details)
- Legend always visible
- Responsive to screen size
- Option to view underlying data
- Export chart as image option

#### **Date Pickers**
- Calendar view
- Quick select options (Today, Yesterday, This Week, etc.)
- Clear date button
- Keyboard input support

---

## 7. Technical Requirements

### 7.1 Performance

- App launch time: < 2 seconds
- Database query response: < 500ms for standard queries
- UI interactions: 60 FPS (smooth animations)
- Local backup creation: < 10 seconds for 10 years of data
- Cloud sync: < 30 seconds for typical dataset

### 7.2 Storage

- Database size estimation:
  - ~10 entries/day × 365 days × 10 years = ~36,500 records
  - Average record size: ~1KB
  - Total: ~36MB + attachments
- Support up to 10GB local storage
- Attachments compressed and optimized (max 5MB per file)

### 7.3 Compatibility

**Primary Platforms:**
- **Windows:** Windows 10+ (direct EXE installation, no Microsoft Store required)
- **macOS:** 10.14+ (direct DMG installation, no Mac App Store required)

**Secondary Platforms (If Codebase Allows):**
- **Android:** 7.0+ (API level 24+, direct APK installation, no app store required)
- **iOS:** 13.0+ (requires Apple Developer account $99/year for distribution, or TestFlight)

**Note:** 
- Primary focus is desktop platforms (Windows and macOS)
- Mobile builds (Android and iOS) should be attempted if the codebase structure allows without major refactoring
- All platforms use the same SQLite database structure for consistency
- No authentication required for local app usage

### 7.4 Offline Functionality

- Full app functionality without internet
- Queue cloud sync operations when offline
- Auto-retry sync when connection restored
- Visual indicator of offline/online status

### 7.5 Error Handling

- Graceful error messages (user-friendly language)
- Automatic error logging (local)
- Retry mechanisms for failed operations
- Data integrity checks on critical operations
- Rollback capability for failed transactions

---

## 8. Security & Privacy

### 8.1 Data Security

- Local database encryption (SQLCipher or AES-256)
- Secure credential storage (Keychain/KeyStore)
- Secure Google account token storage (when Drive sync enabled)
- Secure file handling for attachments

### 8.2 Privacy

- No telemetry/analytics (fully private)
- No third-party tracking
- Data stored locally by default
- User controls cloud sync (opt-in)
- Google Drive access limited to app folder only

### 8.3 Compliance

- GDPR-friendly (user data control)
- No data retention beyond user's control
- Complete data deletion option
- Export user data on request

---

## 9. Development Phases

### 9.1 Phase 1: MVP (Minimum Viable Product)

**Duration Estimate:** 8-12 weeks

**Core Features:**
1. Location management with ownership shares
2. Sales entry and history
3. Expense entry and history
4. Account owner management and withdrawals
5. Basic dashboard with summary cards
6. Date range filtering
7. Simple profit calculations
8. Local SQLite database (works offline, no authentication required)
9. In-app missed day notifications (shows if entries were missed for past days)
10. Basic backup/restore (local only)
11. Optional Google Drive sync (opt-in, requires Google account authentication)

**Platform Priority:**
- **Primary Focus:** Windows desktop app and macOS desktop app
- **Secondary:** Android and iOS builds (if codebase compatibility allows)
- MVP must be functional on Windows and macOS
- Code should be written with platform abstraction to allow mobile builds if possible
- Mobile builds are bonus features if they can be built without major code changes

**Deliverables:**
- Functional Windows desktop app (native Flutter, EXE)
- Functional macOS desktop app (native Flutter, DMG)
- Basic UI with essential screens (desktop-optimized)
- Local data storage (SQLite on all platforms)
- No authentication required for local usage
- Optional Google Drive sync functionality

### 9.2 Phase 2: Enhanced Features

**Duration Estimate:** 4-6 weeks

**Additional Features:**
1. Sales and expense categories (customizable)
2. Attachment support (photos/receipts)
3. Enhanced dashboard with charts
4. Expense breakdown views
5. Location-specific reports
6. Profit calculation with ownership share distribution
7. Data export (CSV, Excel)
8. Enhanced missed day notification features (notification history, custom date ranges)
9. Mobile app builds (Android and iOS) if codebase allows
10. Dark mode theme

**Deliverables:**
- Cross-platform apps (mobile + desktop)
- Advanced reporting
- Visual analytics
- Enhanced UX

### 9.3 Phase 3: Cloud & Polish

**Duration Estimate:** 3-4 weeks

**Additional Features:**
1. Google Drive sync
2. Auto-backup scheduling
3. Comparison reports (period over period)
4. Advanced filters and search
5. Data import capability
6. PDF report generation
7. Performance optimizations
8. Comprehensive settings panel
9. User onboarding tutorial
10. Help documentation

**Deliverables:**
- Cloud-synced app
- Professional reports
- Complete feature set
- Production-ready application

### 9.4 Post-MVP Features (Future Roadmap)

**Phase 4: Advanced Features (3-6 months post-launch)**
- Recurring expense templates
- Multi-currency support
- Employee/staff access with permissions
- Advanced profit allocation (deduct by shares for withdrawals)
- Budget planning and forecasting
- Tax calculation helpers
- Integration with accounting software
- Multiple business support (switching between accounts)
- Advanced data analytics and insights
- Automated report scheduling (email)

---

## 10. Testing Requirements

### 10.1 Unit Testing

- Test all business logic functions
- Database operations (CRUD)
- Calculation accuracy (profit, shares, etc.)
- Data validation rules
- Target: 80%+ code coverage

### 10.2 Integration Testing

- Database integrity checks
- Cloud sync operations
- Backup and restore processes
- File attachment handling
- Cross-platform data compatibility

### 10.3 UI/UX Testing

- All user workflows
- Form validation and error states
- Navigation flow
- Responsive design across screen sizes
- Accessibility compliance (WCAG 2.1 Level AA)

### 10.4 Performance Testing

- Database query optimization
- App launch and navigation speed
- Memory usage under load
- Large dataset handling (10 years of data)
- Resource usage (CPU, memory) on desktop platforms

### 10.5 Security Testing

- Authentication mechanisms
- Data encryption verification
- Secure credential storage
- Google Drive authentication (when sync enabled)
- SQL injection prevention

### 10.6 User Acceptance Testing (UAT)

- Real user testing with sample data
- Feedback collection
- Usability assessment
- Bug identification and prioritization

---

## 11. Deployment Strategy

### 11.1 Primary Platform Distribution

**Windows Desktop (Primary):**
- **Method:** Direct EXE installation
- **Process:**
  1. Build Windows release: `flutter build windows --release`
  2. Package as installer (optional) or distribute EXE directly
  3. User downloads and runs EXE installer/executable
  4. No Microsoft Store submission required
- **Requirements:** No developer account or fees required
- **Updates:** Manual distribution (new EXE file) or in-app update checker
- **Advantages:** Free, immediate distribution, no store review, full native performance
- **Priority:** Primary platform

**macOS Desktop (Primary):**
- **Method:** Direct DMG installation
- **Process:**
  1. Build macOS release: `flutter build macos --release`
  2. Package as DMG file
  3. User downloads and mounts DMG, drags app to Applications
  4. May require user to allow unsigned app in Security settings (if not code-signed)
  5. No Mac App Store submission required
- **Requirements:** No developer account or fees required (code signing optional)
- **Updates:** Manual distribution (new DMG file) or in-app update checker
- **Advantages:** Free, immediate distribution, no store review, full native performance
- **Priority:** Primary platform

**Limitations:**
- Windows EXE requires manual updates (no automatic update mechanism)
- macOS DMG requires manual updates (no automatic update mechanism)

### 11.2 Secondary Platform Distribution (If Codebase Allows)

**Android (Secondary - If Compatible):**
- **Method:** Direct APK installation (sideloading)
- **Process:**
  1. Build release APK: `flutter build apk --release`
  2. Distribute APK file directly (email, USB, download link)
  3. User enables "Install from Unknown Sources" (one-time)
  4. User installs APK directly
- **Requirements:** No developer account or fees required
- **Priority:** Secondary platform (build if codebase allows without major changes)
- **Note:** Should work if code is written with platform abstraction

**iOS (Secondary - If Compatible):**
- **Method:** Native iOS app distribution
- **Process:**
  1. Build iOS release: `flutter build ios --release`
  2. Requires Apple Developer account ($99/year) for distribution
  3. Options: TestFlight, App Store, or ad-hoc distribution
- **Requirements:** Apple Developer account required ($99/year)
- **Priority:** Secondary platform (build if codebase allows without major changes)
- **Note:** Requires Mac + Xcode for building, but code should be compatible if written with platform abstraction

### 11.3 Version Management

- Semantic versioning (MAJOR.MINOR.PATCH)
- Release notes for each update
- **Windows:** Manual update notifications (in-app prompt to download new EXE)
- **macOS:** Manual update notifications (in-app prompt to download new DMG)
- **Android/iOS:** Manual distribution (if built)
- Backward compatibility for data migration
- Shared version numbering across platforms
- Primary focus on Windows and macOS version management
---

## 12. Success Metrics

### 12.1 Technical Metrics

- Crash-free rate: > 99.5%
- App startup time: < 2 seconds
- Average query response: < 500ms
- Sync success rate: > 98%

### 12.2 User Engagement Metrics

- Daily active usage rate
- Average entries per day
- Feature adoption rate
- Backup/restore usage
- Report generation frequency

### 12.3 Quality Metrics

- User-reported bugs per release
- Average time to fix critical bugs
- User satisfaction rating (if feedback collected)

---

## 13. Maintenance & Support

### 13.1 Regular Maintenance

- Monthly dependency updates
- Quarterly security audits
- Performance monitoring and optimization
- Database cleanup and optimization

### 13.2 Support Channels

- In-app help documentation
- FAQ section
- Email support
- Bug report functionality

### 13.3 Update Cadence

- Critical bug fixes: Hotfix within 24-48 hours
- Minor updates: Monthly
- Major updates: Quarterly

---

## 14. Known Limitations & Constraints

1. **Single User Access:** Current design supports single user; multi-user requires architecture changes
2. **Currency:** MVP supports single currency (AED); multi-currency requires exchange rate handling
3. **Sync Conflicts:** Last-write-wins may cause data loss in rare simultaneous edit scenarios
4. **Attachment Size:** Limited to 5MB per file to manage storage
5. **Data Retention:** 10-year limit to manage database size and performance
6. **Offline Reports:** Complex reports may require significant local processing time
7. **Mobile Builds:** Android and iOS builds are conditional - they will only be created if the codebase structure allows without major refactoring. Primary focus is desktop (Windows and macOS).
8. **Authentication:** No local authentication required - app works immediately. Google account authentication is only needed when enabling optional Google Drive sync.

---

## 15. Future Enhancements (Roadmap Ideas)

1. **AI-Powered Insights:** Suggest cost-cutting opportunities, predict cash flow
2. **Receipt OCR:** Automatically extract data from receipt photos
3. **Integrations:** Connect with banks for automatic transaction import
4. **Collaboration:** Share reports with accountants or partners
5. **Mobile Features (If Mobile Builds Are Created):** Voice entry for sales/expenses, mobile-optimized workflows
6. **Advanced Analytics:** Trend analysis, anomaly detection, forecasting
7. **White-Label Option:** Allow customization for different business types

---

## 16. Appendices

### Appendix A: Sample Data for Testing

**Location Example:**
- Name: "Café Downtown"
- Ownership: Owner A (60%), Investor B (25%), Investor C (15%)

**Sample Sales:**
- Date: 2025-11-23
- Location: Café Downtown
- Amount: 5,000 AED
- Category: Food & Beverages
- Notes: "Saturday evening rush"

**Sample Expense:**
- Date: 2025-11-23
- Location: Café Downtown
- Amount: 1,200 AED
- Type: Salary
- Description: "Weekly staff payment"

**Sample Withdrawal:**
- Owner: Owner A
- Amount: 10,000 AED
- Purpose: "Personal expenses"
- Date: 2025-11-20

### Appendix B: Glossary

- **Location:** A business venue (cafe, club, etc.) managed by the user
- **Ownership Share:** Percentage of ownership in a location
- **Account Owner:** Business owner who can withdraw funds
- **Withdrawal:** Money taken by an account owner from business profits
- **Gross Profit:** Sales minus Expenses
- **Net Profit:** Gross Profit minus Withdrawals
- **Deduct by Shares:** Allocate withdrawals based on ownership percentages

### Appendix C: API Endpoints (for Cloud Sync)

If implementing a custom backend instead of Google Drive:

```
POST   /auth/login
POST   /auth/logout
GET    /sync/status
POST   /sync/upload
GET    /sync/download
POST   /backup/create
GET    /backup/list
GET    /backup/:id/download
DELETE /backup/:id
```

### Appendix D: Database Indexes (Performance Optimization)

```sql
-- Indexes for common queries
CREATE INDEX idx_sales_location_date ON sales(location_id, transaction_date);
CREATE INDEX idx_sales_date ON sales(transaction_date);
CREATE INDEX idx_expenses_location_date ON expenses(location_id, transaction_date);
CREATE INDEX idx_expenses_date ON expenses(transaction_date);
CREATE INDEX idx_expenses_type ON expenses(expense_type_id);
CREATE INDEX idx_withdrawals_owner ON owner_withdrawals(account_owner_id);
CREATE INDEX idx_withdrawals_date ON owner_withdrawals(withdrawal_date);
CREATE INDEX idx_attachments_reference ON attachments(reference_type, reference_id);
```

---

## 17. Document Revision History

| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2025-11-23 | Initial | Complete technical specification based on requirements |

---

## 18. Sign-Off

**Product Owner:** _____________________  Date: __________

**Technical Lead:** _____________________  Date: __________

**Developer:** _____________________  Date: __________

---

## Contact Information

For questions or clarifications regarding this specification, contact:
- **Email:** [Your Email]
- **Project Repository:** [To be created]
- **Documentation:** [To be created]

---

*End of Technical Specification Document*