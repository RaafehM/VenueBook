# VenueBooks Master Plan

**Last Updated:** 2025-11-23  
**Status:** Planning Phase

## Overview

This master plan outlines all development phases for VenueBooks, a desktop-first financial management application for small business owners managing multiple venues.

## Project Phases

### Phase 1: MVP (Minimum Viable Product)
- **Duration:** 8-12 weeks
- **Status:** Not Started
- **Focus:** Core functionality for Windows and macOS desktop apps
- **Details:** [Phase 1 Plan](phase-1-mvp.md)

### Phase 2: Enhanced Features
- **Duration:** 4-6 weeks
- **Status:** Not Started
- **Focus:** Advanced features, charts, mobile exploration
- **Details:** [Phase 2 Plan](phase-2-enhanced.md)

### Phase 3: Cloud & Polish
- **Duration:** 3-4 weeks
- **Status:** Not Started
- **Focus:** Google Drive sync, production readiness
- **Details:** [Phase 3 Plan](phase-3-cloud-polish.md)

### Phase 4: Future Features
- **Duration:** 3-6 months post-launch
- **Status:** Future
- **Focus:** Advanced features and enhancements
- **Details:** [Phase 4 Plan](phase-4-future.md)

## Overall Timeline

- **Phase 1:** 8-12 weeks
- **Phase 2:** 4-6 weeks
- **Phase 3:** 3-4 weeks
- **Total MVP to Production:** 15-22 weeks (approximately 4-6 months)

## Platform Strategy

### Primary Platforms (Required)
- ✅ Windows Desktop (EXE distribution)
- ✅ macOS Desktop (DMG distribution)

### Secondary Platforms (Conditional)
- ⚠️ Android (if codebase allows)
- ⚠️ iOS (if codebase allows)

**Note:** Mobile builds are only attempted if the codebase structure allows without major refactoring.

## Key Principles

1. **Desktop-First:** Windows and macOS are primary platforms
2. **Platform Abstraction:** Code written to allow mobile builds if feasible
3. **No Local Authentication:** App works immediately, auth only for Google Drive sync
4. **Offline-First:** Full functionality without internet
5. **Test Coverage:** 80%+ code coverage required

## Progress Tracking

Each phase plan includes detailed task lists with progress indicators:
- `[ ]` - Not started
- `[x]` - Completed
- `[~]` - In progress

## References

- [Technical Specification](../overview/tech_specs.md) - Complete requirements
- [Architecture Overview](../architecture/overview.md) - System design
- [Phase 1: MVP](phase-1-mvp.md) - Detailed MVP plan
- [Phase 2: Enhanced Features](phase-2-enhanced.md) - Enhanced features plan
- [Phase 3: Cloud & Polish](phase-3-cloud-polish.md) - Cloud and polish plan
- [Phase 4: Future](phase-4-future.md) - Future roadmap

