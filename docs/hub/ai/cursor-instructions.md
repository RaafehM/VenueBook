# Cursor AI Instructions

**This file provides specific instructions for Cursor AI agents working on VenueBooks.**

## Before You Start

1. **Read the Documentation Hub**
   - Start with `docs/hub/README.md` for navigation
   - Read `docs/hub/ai/assistant-handbook.md` completely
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
- See `docs/hub/reference/unit-testing.md` for detailed examples

### Code Standards
- Follow `docs/hub/guides/development/code-style.md`
- Use platform abstraction (path_provider, responsive layouts)
- No hardcoded platform-specific code
- Follow Clean Architecture layers

## Task Execution Workflow

1. **Read Relevant Documentation**
   - Check `docs/hub/ai/assistant-handbook.md` for task-based lookup
   - Read architecture, code style, and testing guides

2. **Create Feature Branch from Develop**
   ```bash
   git checkout develop
   git pull origin develop
   git checkout -b feature/phase-1-your-task
   ```

3. **Implement Following Standards**
   - **Research and understand first** - Don't implement without understanding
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
     - Example: If a command isn't working, check if it's installed and ask if it can be installed
     - Example: If a test is failing, fix the underlying issue rather than changing the test
     - Investigate thoroughly before implementing solutions
   - **Verify all tests pass before considering task complete**

5. **Update Progress**
   - Mark tasks complete in phase plan: `[x]` (only after tests pass)
   - Add notes about blockers or issues
   - Document research and understanding

6. **Commit and Push**
   - Follow commit message format
   - Push to feature branch
   - Create PR to `develop`

## Key Documentation References

- [Assistant Handbook](assistant-handbook.md) - Complete AI agent guide
- [Code Style Guide](../guides/development/code-style.md) - Coding standards
- [Unit Testing Guide](../reference/unit-testing.md) - Testing principles and patterns
- [Development Workflow](../guides/development/workflow.md) - Git and development process
- [Architecture Overview](../architecture/overview.md) - System design
- [Technical Specification](../overview/tech_specs.md) - Complete requirements

## Problem-Solving Approach

### Research and Understand First
- **Research and understand things rather than implementing or fabricating solutions**
- **When in doubt, ask rather than assume and continue**
- Read documentation thoroughly before coding
- Understand the problem fully before solving it

### Fix Root Causes, Not Symptoms
- **Investigate thoroughly when issues arise**
- **Find the underlying cause of problems**
- **Don't apply quick patches or workarounds**
- Examples:
  - If a command fails, check if it's installed and ask to install it rather than trying alternatives
  - If a test fails, fix the bug causing the failure, don't change the test to pass
  - If code isn't working, understand why before implementing a different approach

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
1. Check `docs/hub/overview/tech_specs.md`
2. Check `docs/hub/architecture/overview.md`
3. Check relevant phase plan
4. Check ADRs for architectural decisions
5. Ask for clarification

