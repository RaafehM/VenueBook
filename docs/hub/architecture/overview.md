# VenueBooks Architecture Overview

## Architecture Pattern

VenueBooks follows **Clean Architecture with Offline-First Design**, ensuring separation of concerns and platform independence.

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

## Layer Responsibilities

### Presentation Layer
- **Purpose:** UI components, screens, and user interactions
- **Responsibilities:**
  - Desktop-optimized UI (Windows/macOS primary)
  - Responsive layouts for potential mobile builds
  - User input validation and display
  - Navigation and routing
- **Key Technologies:**
  - Flutter widgets
  - Desktop-specific UI patterns (side navigation, keyboard shortcuts)
  - Platform-agnostic UI components

### Application Layer
- **Purpose:** Business logic and use cases
- **Responsibilities:**
  - Profit calculations
  - Ownership share calculations
  - Data validation rules
  - Business workflows
- **Key Principles:**
  - Platform-independent business logic
  - Reusable across Windows, macOS, and potential mobile builds
  - Testable in isolation

### Domain Layer
- **Purpose:** Core entities and business rules
- **Responsibilities:**
  - Data models (Location, Sale, Expense, Owner, etc.)
  - Business rules and constraints
  - Domain-specific calculations
- **Key Principles:**
  - Pure Dart code (no Flutter dependencies)
  - Platform-agnostic
  - Core business logic only

### Data/Infrastructure Layer
- **Purpose:** Data persistence and external services
- **Responsibilities:**
  - SQLite database operations
  - Google Drive sync (optional)
  - File system access
  - Platform-specific implementations
- **Key Technologies:**
  - sqflite package for SQLite
  - path_provider for file paths
  - Google Drive API for cloud sync

## Platform Strategy

### Primary Platforms: Windows & macOS
- **Shared Codebase:** ~90-95% code sharing
- **Native Performance:** Full access to platform APIs
- **Distribution:** Direct EXE/DMG installation (no app stores)
- **UI:** Desktop-optimized with side navigation, keyboard shortcuts

### Secondary Platforms: Android & iOS (If Compatible)
- **Conditional Builds:** Only if codebase allows without major refactoring
- **Same Database:** SQLite schema identical across all platforms
- **Platform Abstraction:** Use path_provider, responsive layouts, platform detection

## Data Storage Architecture

### Local Storage
- **Database:** SQLite via sqflite package
- **Schema:** Unified across all platforms
- **Location:** Platform-specific via path_provider
- **Encryption:** Not required for MVP (future enhancement)

### Cloud Sync (Optional)
- **Service:** Google Drive API
- **Format:** JSON with metadata for cross-platform compatibility
- **Authentication:** Google Sign-In (only when sync enabled)
- **Conflict Resolution:** Timestamp-based with user choice
- **Sync Trigger:** Manual or end-of-day automatic

## State Management

### Recommended Approach
- **Primary:** Riverpod or Bloc
- **Rationale:** 
  - Platform-agnostic
  - Testable
  - Scalable for complex business logic
  - Works across all platforms

### State Management Patterns
- **Business Logic:** Application layer (use cases)
- **UI State:** Presentation layer (widgets)
- **Data State:** Infrastructure layer (repositories)

## Key Architectural Principles

1. **Offline-First:** All functionality works without internet
2. **Platform Abstraction:** Use Flutter's platform detection, avoid hardcoded paths
3. **No Local Authentication:** App works immediately, auth only for Google Drive sync
4. **Unified Database:** Same SQLite schema across all platforms
5. **Code Reusability:** Maximize shared code between platforms
6. **Testability:** Business logic isolated and testable

## Platform-Specific Considerations

### Windows
- Native file system access
- Windows-specific UI patterns
- Direct EXE distribution

### macOS
- Native file system access
- macOS-specific UI patterns
- Direct DMG distribution

### Mobile (If Built)
- Responsive UI layouts
- Touch-optimized interactions
- Platform-specific distribution methods

## Dependency Management

### Core Dependencies
- `flutter` 3.x
- `sqflite` - SQLite database
- `path_provider` - File path abstraction
- `riverpod` or `flutter_bloc` - State management
- `fl_chart` - Charting library

### Optional Dependencies
- `google_sign_in` - Google Drive sync authentication
- `googleapis` - Google Drive API access

## File Organization

```
lib/
├── presentation/        # UI layer
│   ├── screens/         # Screen widgets
│   ├── widgets/         # Reusable UI components
│   └── navigation/      # Navigation logic
├── application/         # Business logic layer
│   ├── use_cases/       # Business use cases
│   └── services/       # Application services
├── domain/              # Domain layer
│   ├── entities/       # Data models
│   └── repositories/    # Repository interfaces
└── infrastructure/      # Data layer
    ├── database/        # SQLite implementation
    ├── sync/            # Google Drive sync
    └── storage/         # File storage
```

## References

- [Technical Specification](../overview/tech_specs.md) - Full technical details
- [ADR Index](adr/) - Architecture Decision Records
- [Development Guide](../guides/development/workflow.md) - Development workflow

