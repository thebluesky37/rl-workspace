# Implementation Plan: RAA 2.0 Custom Action Redesign and Response Mapping

**Branch**: `003-custom-action-parameters` | **Date**: 2026-12-13 | **Spec**: [spec.md](spec.md)

## Summary

Add response mapping with a server-side test request, variable placeholders in the URL and
header values, a system header checkbox, locked integration-managed actions and a transfer
caller ID choice. All settings are new optional keys in the existing action JSON, so there is no
database migration. Decisions are in [research.md](research.md).

## Technical Context

### backend — `/Users/thanhnguyen/rocket-level-backend`
**Language**: .NET 8, EF Core (MySQL). **Storage**: existing action JSON. **Testing**: `dotnet test RL.Agents.Test`.
**Constraints**: test request limited to 10 s, 1 MB, no redirects, no private destinations.

### worker — `/Users/thanhnguyen/rl-ai-agent-worker`
**Language**: Python, LiveKit Agents. **Testing**: `uv run pytest`. **Constraints**: no added call delay; secrets in memory only.

### frontend — `/Users/thanhnguyen/rocket-level-frontend`
**Language**: TypeScript 5.9, React 18, Ant Design 4.24. **Testing**: `corepack yarn typecheck`, `test`, `build`.
**Constraints**: shared HTTP client; never report headers or bodies.

## Constitution Check

| Principle | Status |
|-----------|--------|
| I. Repository rules | PASS |
| II. Explicit contracts | PASS: `contracts/` |
| III. Security and tenant isolation | PASS with conditions: test endpoint checks access; SSRF guard; system header limited by path (D4). Existing action create/update/delete endpoints still lack ownership checks (accepted in spec 003, unchanged here) |
| IV. Safe data evolution | PASS: no migration |
| V. Safe verification | PASS: disposable endpoints and agents only |
| VI. Honest documentation | PASS: `AgentRuntime.md` and worker docs updated with the code |

| Repository | Rules that apply | Status |
|------------|------------------|--------|
| backend | Dev Console error capture for new handlers; no bodies or secrets in logs; no migration | PASS |
| worker | Constants in `constants.py`; `extra={}` logging; snake_case error codes; action docs | PASS |
| frontend | Shared client; Dev Console helpers; `en.json` for text | PASS |

Re-check after design: unchanged.

## Affected Repositories

| Key | Changes | Tests |
|-----|---------|-------|
| backend | `RL.DB/Models/Raa` (mapping, caller ID fields); `RL.AIAgent` controller, action service (validation, locks, managed flag), new test-request service, GHL sync, variable rename and in-use; `RL.Agents.Test` | `dotnet test RL.Agents.Test` |
| worker | `custom_action.py` (URL placeholders, response mapping, redaction), `dynamic_agent.py` (runtime secrets), `transfer_action.py`, `constants.py`, docs, tests | `uv run pytest` |
| frontend | custom action form (tabs, variable input, system header, response mapping, managed notice), transfer call form, `raa.api.ts`, `raa.model.ts`, `en.json` | typecheck, test, build |

### Source code per repository

```text
rocket-level-backend/
├── RL.DB/Models/Raa/RaaAgentActionModel.cs
└── RL.AIAgent/
    ├── Controllers/V1/RaaAgentActionController.cs
    ├── Services/Impl/RaaActionService.cs
    ├── Services/Impl/RaaActionTestRequestService.cs (new)
    ├── Services/Impl/GHLService.AgentConnection.cs
    ├── Services/Impl/RaaAgentVariableService.cs
    └── Helpers/OutboundRequestGuard.cs (new)
rl-ai-agent-worker/framework/
├── config/constants.py
├── livekit/dynamic_agent.py
└── livekit/actions/{custom_action,transfer_action}.py
rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/
├── custom-action/{index.tsx, response-mapping.tsx (new), variable-input.tsx (new)}
└── transfer-call/index.tsx
```

## Cross-Repository Contracts

| Contract | Producer | Consumers | Type | File | Compatible? |
|----------|----------|-----------|------|------|-------------|
| Action data keys | backend | frontend, worker | agent configuration | [action-data.md](contracts/action-data.md) | Yes |
| Test request | backend | frontend | HTTP API | [test-request.md](contracts/test-request.md) | Yes, new |

## Deploy Order

Specs 003 and 004 share one branch and release together: 1. backend, 2. worker, 3. frontend. No new environment variable; the
backend already has `RL_API_URL`, `RL_API_SECRET` and `RAA_VARIABLE_SECRET_KEY`.

Branches: no new branch. Spec 004 code goes on `003-custom-action-parameters` in the backend,
worker and frontend repositories (user decision 2026-12-13).

## Complexity Tracking

None.
