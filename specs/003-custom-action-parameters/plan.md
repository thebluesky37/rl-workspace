# Implementation Plan: RAA 2.0 Parameters for Custom Actions

**Branch**: `003-custom-action-parameters` | **Date**: 2026-12-13 | **Spec**: [spec.md](spec.md)

## Summary

The parameter editor already exists on `staging`. The work is: variable values with a Secret type (RLV2-4159), always-send for variable fields, and fixes for defects found while reading ([research.md](research.md), R10). Secrets travel encrypted in the existing `for-worker` payload, under a new shared key.

## Technical Context

### backend: `/Users/thanhnguyen/rocket-level-backend`

**Language/Version**: .NET 8 | **Dependencies**: EF Core (Pomelo), Newtonsoft.Json, `System.Security.Cryptography.AesGcm` | **Storage**: MySQL | **Testing**: `dotnet test RL.Agents.Test`
**Constraints**: no migration without the user's request; secrets never logged or cached.

### frontend: `/Users/thanhnguyen/rocket-level-frontend`

**Language/Version**: TypeScript 5.9, React 18, Ant Design 4 | **Testing**: `yarn typecheck`, `node --test tests/custom-action-parameters.test.cjs`, `yarn test`, `yarn build`, `yarn format:check`

### worker: `/Users/thanhnguyen/rl-ai-agent-worker`

**Language/Version**: Python, LiveKit Agents, uv | **Testing**: `uv run pytest`
**Dependencies added**: `cryptography`. **Constraints**: plaintext secrets exist only while a request is being built.

## Constitution Check

### Workspace constitution

| Principle | Status |
|-----------|--------|
| I. Repository rules | PASS |
| II. Explicit contracts | PASS: three files in `contracts/` |
| III. Security and tenant isolation | VIOLATION accepted by the user: see Complexity Tracking. Variable endpoints get a check |
| IV. Safe data evolution | PASS: additive; migration only on request |
| V. Safe verification | PASS: local capture server, no real calls |
| VI. Honest documentation | PASS: update `RL.AIAgent/AgentRuntime.md`, `docs/actions/custom_action.md` |

### Repository rules

| Repository | Rules source | Rules that apply | Status |
|------------|--------------|------------------|--------|
| backend | `AGENTS.md`, `CLAUDE.md` | Dev Console error capture, no secrets in logs, migrations on request | PASS |
| frontend | `AGENTS.md` | Shared HTTP client, no bodies in error reports | PASS |
| worker | constitution, `CLAUDE.md` | Constants file, structured logging, result shapes | PASS |

Re-checked after design: unchanged.

## Project Structure

Documents: `plan.md`, `research.md`, `data-model.md`, `quickstart.md`, `contracts/`.

## Affected Repositories

| Key | Projects / folders changed | Branch | Tests |
|-----|----------------------------|--------|-------|
| backend | `RL.DB.Entities`, `RL.DB`, `RL.AIAgent`, `RL.Agents.Test`, `ecsDeploy` | `003-custom-action-parameters` | above |
| frontend | `src/components/views/raa/agents/setup/form/variables`, `src/models`, `src/apis`, `src/languages`, `tests` | same | above |
| worker | `framework/config`, `framework/services`, `framework/livekit`, `main_dynamic.py`, `main_group.py`, `tests` | same | above |

### Source code per repository

```text
rocket-level-backend/
├── RL.DB.Entities/RAA2/RaaAgentVariable.cs
├── RL.AIAgent/Controllers/V1/{RaaAgentVariableController,RaaAgentController}.cs
├── RL.AIAgent/Models/Raa/{RaaAgentVariableRequest,RaaAgentVariableModel}.cs
└── RL.AIAgent/Services/Impl/{RaaAgentVariableService,RaaAgentService,RaaAgentService_Helper,GHLService.AgentConnection}.cs

rl-ai-agent-worker/framework/
├── config/{agent_config.py,constants.py}
├── services/{agent_runtime_services,agent_config_parser,call_lifecycle_webhook}.py
└── livekit/{dynamic_agent.py,actions/custom_action.py}

rocket-level-frontend/src/components/views/raa/agents/setup/form/variables/
├── create/index.tsx
└── index.tsx
```

Branches start from an up-to-date `origin/staging` (workspace rule). The RLV2-4130 comment asks for `master`; the user confirmed `staging` on 2026-12-13 because the existing work is only there.

## Cross-Repository Contracts

| Contract | Producer | Consumer | File | Backward compatible? |
|----------|----------|----------|------|----------------------|
| Variable API | backend | frontend | [variables-api.md](contracts/variables-api.md) | Yes |
| Agent configuration | backend | worker | [for-worker.md](contracts/for-worker.md) | Yes, additive |
| Action request rules | admin configuration | worker | [custom-action-runtime.md](contracts/custom-action-runtime.md) | Changes missing-value behaviour |

## Deploy Order

1. Backend: migration, then API. Set `RAA_VARIABLE_SECRET_KEY` for the AI agent service first.
2. Worker, with `ecsDeploy` carrying the same `RAA_VARIABLE_SECRET_KEY` value as the backend in each environment.
3. Frontend: Value field. Secrets cannot be created before this step, so no earlier step exposes one.

## Complexity Tracking

| Violation | Why accepted | Follow-up |
|-----------|--------------|-----------|
| Principle III: agent and action endpoints do not check ownership, so another client's user could read header keys or redirect a bound secret | User decision, 2026-12-13: fix later | Separate ticket; not yet created |
