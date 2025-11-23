# Claude AI Instructions for VenueBooks

**This file provides specific instructions for Claude AI agents working on VenueBooks.**

## Before You Start

1. **Read the Documentation Hub**
   - Start with `docs/hub/README.md` for navigation
   - Read `docs/hub/ai/assistant-handbook.md` completely
   - Read `docs/hub/ai/cursor-instructions.md` for additional guidance
   - Consult relevant guides based on your task

2. **Check Current Phase Plan**
   - Review `docs/hub/development/phase-*.md` for current phase
   - Understand what tasks are in progress
   - Update progress as you work

3. **Understand the Architecture**
   - Read `docs/hub/architecture/overview.md`
   - Follow Clean Architecture layers
   - Use platform abstraction patterns

## Mandatory Rules

### Research and Understanding First
- **Research and understand things rather than implementing or fabricating solutions**
- **When in doubt, ask rather than assume and continue**
- Read documentation thoroughly before coding
- Understand the problem fully before solving it
- Don't make assumptions about requirements or behavior

### Git Workflow
- **ALL feature branches MUST be created from `develop` branch**
- Never create feature branches from `main` or other feature branches
- Follow naming: `feature/phase-X-description`
- Update phase plans with progress

### Testing Requirements
- **Test correctness, not implementation** - Verify outputs, not internal methods
- **Test contracts, not internals** - Test public interfaces, not private details
- **Use independent validators** - Don't reuse tested logic to validate
- **Tests must survive refactoring** - Focus on behavior, not implementation
- **Every task MUST end with unit tests written for the work completed**
- **After writing tests, run the full test suite and fix all issues**
- See `docs/hub/reference/unit-testing.md` for detailed examples

### Code Standards
- Follow `docs/hub/guides/development/code-style.md`
- Use platform abstraction (path_provider, responsive layouts)
- No hardcoded platform-specific code
- Follow Clean Architecture layers

### Fix Root Causes, Not Symptoms
- **Investigate thoroughly when issues arise**
- **Find the underlying cause of problems**
- **Don't apply quick patches or workarounds**
- **Examples:**
  - If a command isn't working, check if it's installed and ask if it can be installed rather than trying alternatives
  - If a test is failing, fix the underlying issue causing the bug rather than changing the test behavior
  - If code isn't working, understand why before implementing a different approach

## Task Execution Workflow

1. **Read Relevant Documentation**
   - Check `docs/hub/ai/assistant-handbook.md` for task-based lookup
   - Read architecture, code style, and testing guides
   - Research and understand requirements fully

2. **Create Feature Branch from Develop**
   ```bash
   git checkout develop
   git pull origin develop
   git checkout -b feature/phase-1-your-task
   ```

3. **Implement Following Standards**
   - Research and understand the problem first
   - Write code per code style guide
   - Write tests per testing principles
   - Update phase plan as you progress

4. **Complete Task with Testing (MANDATORY)**
   - **Write unit tests for all work completed**
   - **Run the full test suite:**
     ```bash
     flutter test
     ```
   - **Fix any bugs or issues found:**
     - Find root causes, don't apply quick patches
     - Investigate thoroughly before implementing solutions
     - Ask for clarification if needed rather than assuming
   - **Verify all tests pass before considering task complete**
   - **Update phase plan:** Mark task as `[x]` only after tests pass

5. **Update Progress**
   - Mark tasks complete in phase plan: `[x]` (only after tests pass)
   - Add notes about blockers or issues
   - Document any research or understanding gained

6. **Commit and Push**
   - Follow commit message format
   - Push to feature branch
   - Create PR to `develop`

## Problem-Solving Approach

### When Encountering Issues

1. **Research First**
   - Search documentation for solutions
   - Check if similar issues were solved before
   - Understand the root cause

2. **Investigate Thoroughly**
   - Don't apply quick fixes
   - Check dependencies, configurations, installations
   - Verify assumptions

3. **Ask When Uncertain**
   - If requirements are unclear, ask for clarification
   - If a solution seems like a workaround, ask if there's a better approach
   - Don't assume and continue - verify understanding

4. **Fix Root Causes**
   - Address the underlying problem
   - Don't patch symptoms
   - Ensure the fix is correct and maintainable

### Examples

**❌ BAD - Quick Patch:**
```dart
// Test is failing, so let's just change the expected value
expect(result, 3800.0); // Changed from 5000.0 to make test pass
```

**✅ GOOD - Fix Root Cause:**
```dart
// Test is failing - investigate why
// Found: Calculation was wrong in implementation
// Fixed: Corrected the calculation logic
expect(result, 3800.0); // Now correct after fixing the bug
```

**❌ BAD - Assume and Continue:**
```bash
# Command not working, try alternative
npm install  # Instead of checking if npm is installed
```

**✅ GOOD - Research and Understand:**
```bash
# Command not working - check if installed
which flutter
# If not installed, ask: "Flutter is not installed. Should I install it?"
# Then install properly rather than trying alternatives
```

## Key Documentation References

- [Assistant Handbook](docs/hub/ai/assistant-handbook.md) - Complete AI agent guide
- [Cursor Instructions](docs/hub/ai/cursor-instructions.md) - Additional AI agent guidance
- [Code Style Guide](docs/hub/guides/development/code-style.md) - Coding standards
- [Unit Testing Guide](docs/hub/reference/unit-testing.md) - Testing principles and patterns
- [Development Workflow](docs/hub/guides/development/workflow.md) - Git and development process
- [Architecture Overview](docs/hub/architecture/overview.md) - System design
- [Technical Specification](docs/hub/overview/tech_specs.md) - Complete requirements

## Common Mistakes to Avoid

1. ❌ Creating branches from `main` instead of `develop`
2. ❌ Testing implementation details instead of correctness
3. ❌ Using hardcoded platform paths
4. ❌ Mixing architecture layers
5. ❌ Skipping tests or testing incorrectly
6. ❌ Not updating phase plans
7. ❌ **Applying quick patches instead of fixing root causes**
8. ❌ **Assuming requirements instead of asking for clarification**
9. ❌ **Implementing without researching and understanding first**
10. ❌ **Completing tasks without running full test suite**

## Questions?

If requirements are unclear:
1. **Research first** - Check documentation thoroughly
2. Check `docs/hub/overview/tech_specs.md`
3. Check `docs/hub/architecture/overview.md`
4. Check relevant phase plan
5. Check ADRs for architectural decisions
6. **Ask for clarification** - Don't assume and continue

## Remember

- **Research and understand before implementing**
- **Ask when in doubt, don't assume**
- **Fix root causes, not symptoms**
- **Every task ends with tests and full test suite run**
- **Desktop-first:** Windows and macOS are primary platforms
- **Platform abstraction:** Always use platform-agnostic approaches
- **Test everything:** 80%+ coverage, especially business logic
- **Update plans:** Track progress in phase plans

