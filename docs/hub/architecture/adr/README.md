# Architecture Decision Records (ADR)

This directory contains Architecture Decision Records (ADRs) documenting significant architectural decisions made during the VenueBooks project.

## What is an ADR?

An Architecture Decision Record is a document that captures an important architectural decision made along with its context and consequences. ADRs help maintain a record of why certain decisions were made, making it easier for future developers (and AI assistants) to understand the reasoning behind the architecture.

## ADR Format

Each ADR should follow this structure:

```markdown
# ADR-XXX: [Short Title]

## Status
[Proposed | Accepted | Deprecated | Superseded]

## Context
[Describe the issue motivating this decision]

## Decision
[Describe the change that is being proposed or has been agreed]

## Consequences
[Describe the resulting context, after applying the decision]

## Alternatives Considered
[Describe alternative options that were considered]
```

## ADR Index

| ADR | Title | Status | Date |
|-----|-------|--------|------|
| ADR-001 | Flutter for Cross-Platform Development | Accepted | 2025-11-23 |
| ADR-002 | Desktop-First Approach (Windows/macOS Primary) | Accepted | 2025-11-23 |
| ADR-003 | SQLite as Unified Database | Accepted | 2025-11-23 |
| ADR-004 | JSON with Metadata for Sync/Backup | Accepted | 2025-11-23 |
| ADR-005 | No Local Authentication (Auth Only for Sync) | Accepted | 2025-11-23 |

## Creating a New ADR

1. Create a new file: `ADR-XXX-title.md` where XXX is the next sequential number
2. Use the template above
3. Update this README with the new ADR entry
4. Set status to "Proposed" initially
5. Update status to "Accepted" after review and approval

## ADR Lifecycle

- **Proposed:** Decision is being discussed
- **Accepted:** Decision has been approved and implemented
- **Deprecated:** Decision is no longer relevant
- **Superseded:** Decision has been replaced by a newer ADR

