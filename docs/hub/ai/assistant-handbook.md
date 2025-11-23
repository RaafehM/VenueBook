# AI Assistant Handbook

**Required reading for all AI coding agents working on VenueBooks.**

This handbook provides guidance on how AI assistants should approach tasks, what documentation to consult, and how to ensure consistency with project standards.

**For Cursor AI agents specifically:** Also read [Cursor Instructions](cursor-instructions.md) for Cursor-specific guidance.

## Before Starting Any Task

### 1. Read Relevant Documentation

**Always consult these documents based on your task:**

#### Architecture & Design Tasks
- [Architecture Overview](../architecture/overview.md) - System architecture and patterns
- [Technical Specification](../overview/tech_specs.md) - Complete technical requirements
- [ADR Index](../architecture/adr/) - Architecture decision records

#### Development Tasks
- [Code Style Guide](../guides/development/code-style.md) - Coding standards
- [Development Workflow](../guides/development/workflow.md) - Git workflow and process
- [Development Environment](../guides/development/environment.md) - Setup requirements

#### Testing Tasks
- [Unit Testing Guide](../reference/unit-testing.md) - Testing requirements and patterns
- [Technical Specification - Section 10](../overview/tech_specs.md#10-testing-requirements) - Testing requirements

#### Planning Tasks
- [Master Plan](../development/master-plan.md) - Overall project phases
- [Phase Plans](../development/) - Detailed phase breakdowns
- [Technical Specification - Section 9](../overview/tech_specs.md#9-development-phases) - Development phases

### 2. Check Current Phase Plan

**Before starting work, check the relevant phase plan:**
- `docs/hub/development/phase-1-mvp.md` - MVP tasks
- `docs/hub/development/phase-2-enhanced.md` - Enhanced features
- `docs/hub/development/phase-3-cloud-polish.md` - Cloud and polish
- `docs/hub/development/phase-4-future.md` - Future roadmap

**Update progress as you work:**
- Mark tasks as `[x]` when completed
- Mark tasks as `[ ]` when in progress
- Add notes about blockers or issues

## Task-Based Documentation Lookup

### When Working on Database Code
1. Read [Technical Specification - Section 4](../overview/tech_specs.md#4-data-models) - Database schema
2. Read [Architecture Overview - Data Layer](../architecture/overview.md#data-storage-architecture)
3. Follow [Code Style Guide - Database Patterns](../guides/development/code-style.md#database-access-patterns)
4. Write tests per [Unit Testing Guide - Integration Tests](../reference/unit-testing.md#integration-testing)

### When Working on Business Logic
1. Read [Technical Specification - Section 4.3](../overview/tech_specs.md#43-calculated-fields) - Calculation formulas
2. Read [Architecture Overview - Application Layer](../architecture/overview.md#application-layer)
3. Follow [Code Style Guide - Use Case Pattern](../guides/development/code-style.md#use-case-pattern)
4. Write tests per [Unit Testing Guide - Unit Testing](../reference/unit-testing.md#unit-testing)

### When Working on UI Components
1. Read [Technical Specification - Section 6](../overview/tech_specs.md#6-user-interface--experience) - UI requirements
2. Read [Architecture Overview - Presentation Layer](../architecture/overview.md#presentation-layer)
3. Follow [Code Style Guide - Platform Abstraction](../guides/development/code-style.md#platform-abstraction-patterns)
4. Write widget tests per [Unit Testing Guide - Widget Testing](../reference/unit-testing.md#widget-testing)

### When Working on Platform-Specific Code
1. Read [Technical Specification - Section 3.1](../overview/tech_specs.md#31-technology-stack) - Platform priorities
2. Read [Architecture Overview - Platform Strategy](../architecture/overview.md#platform-strategy)
3. **CRITICAL:** Always use platform abstraction (path_provider, responsive layouts)
4. Test on both Windows and macOS

### When Working on Sync/Backup
1. Read [Technical Specification - Section 5.9.4](../overview/tech_specs.md#594-cloud-sync-google-drive---optional) - Sync requirements
2. Read [Technical Specification - Section 5.9.1](../overview/tech_specs.md#591-backup) - Backup format (JSON with metadata)
3. Follow conflict resolution strategy from tech specs
4. Test sync operations per [Unit Testing Guide](../reference/unit-testing.md)

## Mandatory Requirements

### Research and Understanding First
- **Research and understand things rather than implementing or fabricating solutions**
- **When in doubt, ask rather than assume and continue**
- Read documentation thoroughly before coding
- Understand the problem fully before solving it
- Don't make assumptions about requirements or behavior

### Git Workflow
- **CRITICAL:** All feature branches MUST be created from the `develop` branch, never from `main` or other feature branches.
- Follow branch naming: `feature/phase-X-description`
- Update phase plans as you complete tasks (only mark complete after tests pass)

### Testing Principles (MANDATORY)
1. **Test Correctness, Not Implementation**
   - Test that functions produce correct outputs
   - Don't test internal method calls or implementation details
   - Example: Test `calculateProfit(5000, 1200)` returns `3800`, not that it calls `subtract()` internally

2. **Test Contracts, Not Internals**
   - Test public interfaces and expected behavior
   - Don't test private methods or internal state
   - Example: Test that `createLocation()` validates ownership shares, not how it stores data

3. **Use Independent Validators**
   - Use separate validation logic in tests
   - Don't reuse the same logic being tested
   - Example: Use known expected values, not the same calculation function

4. **Tests Should Survive Refactoring**
   - Focus on behavior and outcomes
   - Don't test implementation details that change
   - Example: Test "location is created successfully" not "database.insert() is called"

5. **Complete Tasks with Testing (MANDATORY)**
   - Every task MUST end with unit tests written for the work completed
   - After writing tests, run the full test suite: `flutter test`
   - Fix any bugs or issues found before marking task complete
   - Only mark tasks as `[x]` in phase plans after tests pass

**Reference:** [Unit Testing Guide - Core Testing Principles](../reference/unit-testing.md#core-testing-principles)

## Code Style Enforcement

### Must Follow

1. **Platform Abstraction**
   - ✅ Use `path_provider` for file paths
   - ✅ Use responsive layouts (no hardcoded sizes)
   - ✅ Use Flutter's platform detection
   - ❌ No hardcoded Windows/macOS paths
   - ❌ No desktop-only dependencies in shared code

2. **Architecture Layers**
   - ✅ Business logic in `application/` layer
   - ✅ Data access in `infrastructure/` layer
   - ✅ Entities in `domain/` layer
   - ✅ UI in `presentation/` layer
   - ❌ Don't mix layers

3. **Naming Conventions**
   - ✅ Files: `snake_case.dart`
   - ✅ Classes: `PascalCase`
   - ✅ Functions/Variables: `camelCase`
   - ✅ Constants: `UPPER_SNAKE_CASE` or `lowerCamelCase`

4. **Testing Requirements**
   - ✅ 80%+ code coverage
   - ✅ Unit tests for all business logic
   - ✅ Integration tests for database operations
   - ✅ Widget tests for UI components

## Key Technical Requirements

### From Technical Specification

1. **No Local Authentication**
   - App works immediately without PIN/password
   - Google Sign-In only for optional Drive sync
   - Reference: [Tech Specs Section 5.1](../overview/tech_specs.md#51-authentication--security)

2. **Location Required**
   - All sales must have location
   - All expenses must have location
   - Reference: [Tech Specs Section 4.1](../overview/tech_specs.md#41-database-schema)

3. **Missed Day Notifications**
   - In-app notifications (no system notifications)
   - Shows which entry type is missing (sales/expenses/both)
   - Default 5 days, customizable 1-90 days
   - Reference: [Tech Specs Section 5.8](../overview/tech_specs.md#58-in-app-notifications)

4. **Profit Calculation Order**
   - Period Profit = Sales - Expenses
   - Profit After Withdrawals = Period Profit - Withdrawals
   - Owner Share = (Profit After Withdrawals × Share %) per location
   - Reference: [Tech Specs Section 4.3](../overview/tech_specs.md#43-calculated-fields)

5. **Sync Format**
   - JSON with metadata for cross-platform compatibility
   - Conflict detection via timestamps
   - User choice for conflict resolution
   - Reference: [Tech Specs Section 5.9.4](../overview/tech_specs.md#594-cloud-sync-google-drive---optional)

## Progress Tracking

### Update Phase Plans

**When completing tasks, update the relevant phase plan file:**

```markdown
## Feature: Location Management

- [x] Create location entity
- [x] Create location repository interface
- [x] Implement SQLite location repository
- [ ] Create location use cases
- [ ] Build location UI screens
- [ ] Write tests
```

**Location:** `docs/hub/development/phase-*.md`

### Commit Messages

Follow [Development Workflow](../guides/development/workflow.md#commit-message-format):
- `feat:` New feature
- `fix:` Bug fix
- `docs:` Documentation
- `test:` Tests
- `refactor:` Refactoring
- `chore:` Maintenance

## Problem-Solving Principles

### Fix Root Causes, Not Symptoms
- **Investigate thoroughly when issues arise**
- **Find the underlying cause of problems**
- **Don't apply quick patches or workarounds**

**Examples:**
- ❌ **BAD:** Test failing? Change the expected value to make it pass
- ✅ **GOOD:** Test failing? Investigate why, find the bug, fix it properly

- ❌ **BAD:** Command not working? Try an alternative command
- ✅ **GOOD:** Command not working? Check if it's installed, ask if it can be installed

- ❌ **BAD:** Code not working? Implement a workaround
- ✅ **GOOD:** Code not working? Understand why, research the issue, fix the root cause

### Research Before Implementing
- **Research and understand things rather than implementing or fabricating solutions**
- **When in doubt, ask rather than assume and continue**
- Read documentation thoroughly
- Understand requirements fully
- Don't make assumptions

## Common Mistakes to Avoid

1. **❌ Creating Feature Branches from Wrong Base**
   ```bash
   # BAD
   git checkout main
   git checkout -b feature/new-feature
   
   # GOOD
   git checkout develop
   git pull origin develop
   git checkout -b feature/new-feature
   ```

2. **❌ Testing Implementation Instead of Correctness**
   ```dart
   // BAD - Tests implementation
   verify(calculator.subtract(5000, 1200)).called(1);
   
   // GOOD - Tests correctness
   expect(calculator.calculateProfit(5000, 1200), 3800.0);
   ```

3. **❌ Hardcoded Platform Paths**
   ```dart
   // BAD
   final path = '/Users/username/data.db';
   
   // GOOD
   final dir = await getApplicationDocumentsDirectory();
   final path = join(dir.path, 'data.db');
   ```

2. **❌ Platform-Specific Code in Business Logic**
   ```dart
   // BAD
   if (Platform.isWindows) {
     // business logic
   }
   
   // GOOD - in infrastructure layer only
   ```

3. **❌ Skipping Tests**
   - Always write tests for business logic
   - Test calculations for accuracy
   - Test validations

4. **❌ Ignoring Architecture Layers**
   - Don't put business logic in UI
   - Don't put data access in domain layer
   - Follow Clean Architecture

5. **❌ Forgetting Platform Abstraction**
   - Always use path_provider
   - Always use responsive layouts
   - Test on both Windows and macOS

6. **❌ Not Updating Phase Plans**
   - Update phase plans as you complete tasks
   - Mark tasks as `[x]` only after tests pass
   - Document blockers and issues

7. **❌ Applying Quick Patches Instead of Fixing Root Causes**
   - Don't change test expectations to make tests pass
   - Don't try alternative commands without checking if original is installed
   - Investigate thoroughly and fix the underlying problem

8. **❌ Assuming Requirements Instead of Asking for Clarification**
   - Don't assume what requirements mean
   - Ask for clarification when uncertain
   - Research documentation first, then ask if unclear

9. **❌ Implementing Without Researching and Understanding First**
   - Don't fabricate solutions without understanding the problem
   - Research and understand before implementing
   - Read documentation thoroughly

10. **❌ Completing Tasks Without Running Full Test Suite**
    - Every task must end with unit tests written
    - Must run full test suite: `flutter test`
    - Must fix all issues before marking task complete

## Documentation Updates

### When to Update Documentation

1. **Adding New Features**
   - Update relevant phase plan
   - Update architecture docs if architecture changes
   - Update code style guide if new patterns emerge

2. **Making Architecture Decisions**
   - Create ADR in `docs/hub/architecture/adr/`
   - Update architecture overview if needed

3. **Changing Requirements**
   - Update technical specification
   - Update phase plans
   - Notify team

## Quick Reference

### Essential Links

- [Technical Specification](../overview/tech_specs.md) - Complete requirements
- [Architecture Overview](../architecture/overview.md) - System design
- [Code Style Guide](../guides/development/code-style.md) - Coding standards
- [Unit Testing Guide](../reference/unit-testing.md) - Testing requirements and principles
- [Master Plan](../development/master-plan.md) - Project phases
- [Development Workflow](../guides/development/workflow.md) - Git and process
- [Cursor Instructions](cursor-instructions.md) - Cursor-specific instructions

### Phase Plans

- [Phase 1: MVP](../development/phase-1-mvp.md)
- [Phase 2: Enhanced Features](../development/phase-2-enhanced.md)
- [Phase 3: Cloud & Polish](../development/phase-3-cloud-polish.md)
- [Phase 4: Future](../development/phase-4-future.md)

## Questions?

If requirements are unclear:
1. Check [Technical Specification](../overview/tech_specs.md)
2. Check [Architecture Overview](../architecture/overview.md)
3. Check relevant phase plan
4. Check ADRs for architectural decisions
5. Ask for clarification if still unclear

## Remember

- **Desktop-First:** Windows and macOS are primary platforms
- **Platform Abstraction:** Always use platform-agnostic approaches
- **No Local Auth:** App works immediately, auth only for sync
- **Test Everything:** 80%+ coverage, especially business logic
- **Update Plans:** Track progress in phase plans
- **Follow Architecture:** Clean Architecture layers must be respected

