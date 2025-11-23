# Documentation Hub

Welcome to the single source of truth for VenueBook. Every guide, plan, review, and reference lives under `docs/hub/`. Use this index to navigate whether you are a human contributor or an AI coding agent.

## How to Use This Hub

- **Start with overview** if you need the mission, product positioning, or current status.
- **Review the context** section before making roadmap or strategy decisions.
- **Follow the guides** for environment setup, workflows, and coding style.
- **Consult operations** for deployment, security, and troubleshooting runbooks.
- **Dive into architecture** for system design and ADRs.
- **Check references** for API specs, roadmap, and quality rules.
- **AI assistants** must read `ai/assistant-handbook.md` before working in the repo.

## Directory Map

| Path | Audience | Description |
|------|----------|-------------|
| `overview/` | Everyone | High-level project positioning and elevator pitch. |
| `context/` | PMs, AI | Project plans and review logs. |
| `development/` | PMs, Developers, AI | **Project phase plans and progress tracking. All plans should be documented here as markdown files and updated as progress is made.** |
| `guides/` | Developers | Day-to-day workflows, environment setup, coding style, user guides. |
| `architecture/` | Engineers | Architecture overview plus ADR history. |
| `reference/` | Everyone | Roadmap, API reference, unit-testing rules, other canonical docs. |
| `ai/` | AI Assistants | Responsibilities, tone, and process for autonomous agents. **Includes review log requirements.** |

## Quick Links

### ⚠️ AI Agents: Start Here
- **[Review Log & Stage Gates](context/review-log.md)** - **CHECK THIS FIRST** before starting any work
- [Assistant Handbook](ai/assistant-handbook.md) - Required reading for all AI agents
- [Cursor Instructions](ai/cursor-instructions.md) - Specific instructions for Cursor AI agents
- [Claude Instructions](../CLAUDE.md) - Specific instructions for Claude AI agents (root level)

### Planning & Strategy
- [Master Plan](development/master-plan.md) - Overall project phases and roadmap
- [Phase 1: MVP](development/phase-1-mvp.md) - Minimum Viable Product plan
- [Phase 2: Enhanced Features](development/phase-2-enhanced.md) - Enhanced features plan
- [Phase 3: Cloud & Polish](development/phase-3-cloud-polish.md) - Cloud sync and polish plan
- [Phase 4: Future](development/phase-4-future.md) - Future roadmap items
- [Project Plan](context/project-plan.md)

### Development
- [Development Environment](guides/development/environment.md) - Flutter setup and configuration
- [Developer Workflow](guides/development/workflow.md) - Git workflow and development process
- [Code Style Guide](guides/development/code-style.md) - Coding standards and conventions
- [Unit Testing Guide](reference/unit-testing.md) - Testing requirements and patterns

### Architecture
- [Architecture Overview](architecture/overview.md)
- [ADR Index](architecture/adr/)

> **Reminder:** If you add or modify documentation, keep it inside `docs/hub/` and update this index so humans and AI agents can find it quickly.
