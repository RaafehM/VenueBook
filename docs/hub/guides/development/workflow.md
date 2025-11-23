# Developer Workflow

This guide outlines the development workflow, Git practices, and development process for VenueBooks.

## Git Workflow

### Branch Strategy

- **main:** Production-ready code (protected)
- **develop:** Integration branch for features (base branch for all feature work)
- **feature/***: Feature development branches (MUST be created from `develop`)
- **bugfix/***: Bug fix branches (MUST be created from `develop`)
- **hotfix/***: Critical production fixes (created from `main`)

**CRITICAL RULE:** All feature and bugfix branches MUST be created from the `develop` branch, never from `main` or other feature branches.

### Branch Naming Convention

```
feature/phase-1-location-management
feature/phase-1-sales-entry
bugfix/missed-day-notification
hotfix/database-crash
```

### Workflow Process

1. **Start New Feature**
   ```bash
   git checkout develop
   git pull origin develop
   git checkout -b feature/phase-1-location-management
   ```
   
   **IMPORTANT:** All feature branches MUST be created from the `develop` branch, not from `main` or other feature branches.

2. **Make Changes**
   - Write code following [Code Style Guide](code-style.md)
   - Write tests following [Unit Testing Guide](../reference/unit-testing.md) principles:
     - Test correctness, not implementation
     - Test contracts, not internals
     - Use independent validators
     - Tests should survive refactoring
   - Target 80%+ coverage (100% for business logic)
   - Update documentation if needed

3. **Complete Task with Testing (MANDATORY)**
   - **Every task MUST end with unit tests written for the work completed**
   - **After writing tests, run the full test suite:**
     ```bash
     flutter test
     ```
   - **Fix any bugs or issues found:**
     - Find root causes, don't apply quick patches
     - Example: If a command isn't working, check if it's installed and ask if it can be installed rather than trying alternatives
     - Example: If a test is failing, fix the underlying issue causing the bug rather than changing the test behavior
     - Investigate thoroughly before implementing solutions
   - **Verify all tests pass before considering task complete**
   - **Update phase plan:** Mark task as `[x]` only after tests pass

4. **Commit Changes**
   ```bash
   git add .
   git commit -m "feat: add location management with ownership shares"
   ```
   
   **Commit Message Format:**
   - `feat:` New feature
   - `fix:` Bug fix
   - `docs:` Documentation changes
   - `test:` Test additions/changes
   - `refactor:` Code refactoring
   - `chore:` Maintenance tasks

5. **Push and Create PR**
   ```bash
   git push origin feature/phase-1-location-management
   ```
   - Create Pull Request to `develop`
   - Request code review
   - Address review comments

6. **Merge to Develop**
   - After approval, merge PR
   - Delete feature branch

## Code Review Process

### Review Checklist

- [ ] Code follows [Code Style Guide](code-style.md)
- [ ] Tests written and passing
- [ ] No hardcoded platform-specific paths
- [ ] Platform abstraction used (path_provider, etc.)
- [ ] Documentation updated if needed
- [ ] Follows architecture patterns from [Architecture Overview](../../architecture/overview.md)

### Review Focus Areas

1. **Platform Independence**
   - No hardcoded file paths
   - Uses path_provider
   - Responsive UI layouts

2. **Architecture Adherence**
   - Clean Architecture layers respected
   - Business logic in application layer
   - Data access in infrastructure layer

3. **Testing**
   - Unit tests for business logic
   - Integration tests for database operations
   - Test coverage meets 80%+ target

## Testing Workflow

### Before Committing

1. **Run Unit Tests**
   ```bash
   flutter test
   ```

2. **Check Test Coverage**
   ```bash
   flutter test --coverage
   # Review coverage report
   ```

3. **Run Integration Tests** (if applicable)
   ```bash
   flutter test integration_test/
   ```

### Test Requirements

- All business logic must have unit tests
- Database operations must have integration tests
- Calculation functions must have accuracy tests
- Target: 80%+ code coverage

## Build and Deployment Process

### Development Builds

```bash
# Windows
flutter run -d windows

# macOS
flutter run -d macos
```

### Release Builds

**Windows:**
```bash
flutter build windows --release
# Output: build/windows/runner/Release/venuebook.exe
```

**macOS:**
```bash
flutter build macos --release
# Output: build/macos/Build/Products/Release/venuebook.app
```

### Distribution

1. **Windows EXE**
   - Package EXE file
   - Optional: Create installer
   - Distribute directly (no Microsoft Store)

2. **macOS DMG**
   - Create DMG from .app bundle
   - Code sign (optional)
   - Distribute directly (no Mac App Store)

## Development Phases

### Phase 1: MVP
- Focus: Windows and macOS desktop apps
- Features: Core functionality per [Master Plan](../../development/master-plan.md)
- Testing: Unit and integration tests

### Phase 2: Enhanced Features
- Focus: Advanced features, mobile exploration
- Features: Charts, categories, attachments
- Testing: Expanded test coverage

### Phase 3: Cloud & Polish
- Focus: Google Drive sync, production readiness
- Features: Sync, polish, documentation
- Testing: End-to-end testing

## Progress Tracking

### Update Phase Plans

When completing tasks, update the relevant phase plan:

```markdown
- [x] Task completed
- [ ] Task in progress
- [ ] Task not started
```

Location: `docs/hub/development/phase-*.md`

## Daily Workflow

1. **Morning**
   - Pull latest from `develop`
   - Review current phase plan
   - Check for assigned tasks

2. **Development**
   - Work on assigned feature/task
   - Write tests as you code
   - Commit frequently with clear messages

3. **Before End of Day**
   - Run all tests
   - Update phase plan with progress
   - Push changes and create PR if ready

## Best Practices

1. **Research and Understand First**
   - **Research and understand things rather than implementing or fabricating solutions**
   - When in doubt, ask rather than assume and continue
   - Read documentation thoroughly before coding
   - Understand the problem fully before solving it

2. **Fix Root Causes, Not Symptoms**
   - Investigate thoroughly when issues arise
   - Find the underlying cause of problems
   - Don't apply quick patches or workarounds
   - Example: If a command fails, check if it's installed and ask to install it rather than trying alternatives
   - Example: If a test fails, fix the bug causing the failure, don't change the test to pass

3. **Complete Tasks with Testing**
   - Every task must end with unit tests written
   - Run full test suite before marking task complete
   - Fix all issues found before moving on
   - Verify tests pass before committing

4. **Small, Focused Commits**
   - One logical change per commit
   - Clear commit messages

5. **Test-Driven Development**
   - Write tests before or alongside code
   - Ensure tests pass before committing

6. **Platform Abstraction**
   - Always use platform-agnostic approaches
   - Test on both Windows and macOS

7. **Documentation**
   - Update docs when adding features
   - Keep architecture docs current

8. **Code Review**
   - Request reviews early for complex changes
   - Address feedback promptly

## References

- [Code Style Guide](code-style.md) - Coding standards
- [Unit Testing Guide](../reference/unit-testing.md) - Testing requirements and principles
- [Architecture Overview](../architecture/overview.md) - System architecture
- [Master Plan](../development/master-plan.md) - Overall project plan

## Important Reminders

- **Feature branches MUST be created from `develop` branch**
- **Follow testing principles:** Test correctness, contracts, use independent validators, ensure tests survive refactoring
- **Every task MUST end with unit tests and running full test suite**
- **Fix root causes, not symptoms** - Investigate thoroughly, don't apply quick patches
- **Research and understand before implementing** - Ask when in doubt, don't assume
- **Update phase plans** as you complete tasks (only mark complete after tests pass)

