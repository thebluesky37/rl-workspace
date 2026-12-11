# Implementation Plan: [FEATURE]

**Branch**: `[###-feature-name]` | **Date**: [DATE] | **Spec**: [link]

**Input**: Feature specification from `/specs/[###-feature-name]/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command. See `.specify/templates/plan-template.md` for the execution workflow.

## Summary

[Extract from feature spec: primary requirement + technical approach from research]

## Technical Context

<!--
  ACTION REQUIRED: Fill one block per affected repository. Delete blocks for repositories
  this feature does not change. Read each repository's AGENTS.md / CLAUDE.md first.
-->

### [repo key, e.g. connector] — `/Users/thanhnguyen/[repository]`

**Language/Version**: [e.g. .NET 10, .NET 8, Python 3.11, TypeScript 5.9]

**Primary Dependencies**: [e.g. EF Core, FastAPI, LiveKit Agents, React 18]

**Storage**: [e.g. connector PostgreSQL, backend MySQL, dashboard PostgreSQL, or N/A]

**Testing**: [exact commands from the workspace CLAUDE.md]

**Constraints**: [performance, rate limits, provider limits or NEEDS CLARIFICATION]

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### Workspace constitution (`.specify/memory/constitution.md`, Principles I-VI)

[One line per principle: PASS, or VIOLATION with a Complexity Tracking entry]

### Repository rules

| Repository | Rules source | Rules that apply to this feature | Status |
|------------|--------------|----------------------------------|--------|
| [connector] | `rl-social-connector/.specify/memory/constitution.md`, `AGENTS.md` | [e.g. ViewModels + OpenAPI docs, additive migration] | [PASS] |

## Project Structure

### Documentation (this feature)

```text
specs/[###-feature]/
├── plan.md              # This file (/speckit-plan command output)
├── research.md          # Phase 0 output (/speckit-plan command)
├── data-model.md        # Phase 1 output (/speckit-plan command)
├── quickstart.md        # Phase 1 output (/speckit-plan command)
├── contracts/           # Phase 1 output (/speckit-plan command)
└── tasks.md             # Phase 2 output (/speckit-tasks command - NOT created by /speckit-plan)
```

## Affected Repositories

<!--
  ACTION REQUIRED: One row per repository this feature changes. Remove unused rows.
  Paths are absolute. The branch is the spec directory name, created from origin/staging.
-->

| Key | Repository | Projects / folders changed | Branch | Tests to run |
|-----|------------|----------------------------|--------|--------------|
| backend | `/Users/thanhnguyen/rocket-level-backend` | [e.g. RL.Social, RL.DB] | `[###-feature-name]` | [dotnet test RL.Social.Test] |
| frontend | `/Users/thanhnguyen/rocket-level-frontend` | [e.g. src/features/social] | `[###-feature-name]` | [yarn typecheck && yarn test && yarn build] |
| connector | `/Users/thanhnguyen/rl-social-connector` | [e.g. RL.Connector, RL.Connector.Infrastructure] | `[###-feature-name]` | [dotnet test RL.Connector.slnx -c Release; dotnet format --verify-no-changes] |
| worker | `/Users/thanhnguyen/rl-ai-agent-worker` | [e.g. framework/livekit/actions] | `[###-feature-name]` | [uv run pytest] |
| dashboard | `/Users/thanhnguyen/rl-ai-agent-dashboard-be` | [e.g. backend/rldashboard/api] | `[###-feature-name]` | [cd backend && uv run pytest] |

### Source code per repository

```text
# One tree per affected repository, with real paths. Mark new files with (new).
/Users/thanhnguyen/[repository]/
└── [path]
```

## Cross-Repository Contracts

<!--
  List every interface between repositories that this feature adds or changes.
  Each one needs a file in contracts/. Remove this section only if the feature
  touches a single repository.
-->

| Contract | Producer | Consumer(s) | Type | File | Backward compatible? |
|----------|----------|-------------|------|------|----------------------|
| [e.g. publish command v2] | [backend] | [connector] | [RabbitMQ message / HTTP API / read view / shared fixture / agent config field] | `contracts/[name].md` | [Yes / No: see Deploy Order] |

## Deploy Order

[Order in which the repositories must be deployed so every running version keeps working,
for example: 1. connector migration and consumer, 2. backend producer, 3. frontend UI.
State any feature flag or configuration needed. New deploy environment variables are listed
by name only, with the allowlist and validation change.]

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| [e.g., 4th project] | [current need] | [why 3 projects insufficient] |
| [e.g., Repository pattern] | [specific problem] | [why direct DB access insufficient] |
