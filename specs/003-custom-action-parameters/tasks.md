# Tasks: RAA 2.0 Parameters for Custom Actions

**Input**: `specs/003-custom-action-parameters/` (spec, plan, research, data-model, contracts, quickstart)

**Format**: `[ID] [P?] [Story] [repo] Description`. No task commits or pushes.

## Phase 1: Setup

All branches start from `staging` (user, 2026-12-13).

- [X] T001 [backend] Create branch `003-custom-action-parameters` from an up-to-date origin/staging in /Users/thanhnguyen/rocket-level-backend (check it does not exist; stop if uncommitted changes)
- [X] T002 [P] [worker] Create branch `003-custom-action-parameters` from origin/staging in /Users/thanhnguyen/rl-ai-agent-worker
- [X] T003 [P] [frontend] Create branch `003-custom-action-parameters` from origin/staging in /Users/thanhnguyen/rocket-level-frontend

## Phase 2: Foundational (blocks US2 secret handling and US6)

- [X] T004 [backend] Add `Value` (string?, long text) and `ValueType` (new enum `RaaAgentVariableValueType` Text=0, Secret=1, default Text) to /Users/thanhnguyen/rocket-level-backend/RL.DB.Entities/RAA2/RaaAgentVariable.cs, with any mapping needed in /Users/thanhnguyen/rocket-level-backend/RL.DB/Context/RLContext.cs
- [X] T005 [backend] Ask the user before running `dotnet ef migrations add AddRaaAgentVariableValue --output-dir "Migrations/<yyyyMM>"` in /Users/thanhnguyen/rocket-level-backend/RL.DB; confirm the migration only adds the two columns. Do not apply it to any shared database
- [X] T006 [backend] Add `RAA_VARIABLE_SECRET_KEY` to /Users/thanhnguyen/rocket-level-backend/RL.Common/Constants/EnvironmentConstants.cs and add the env entry for the AI agent service in /Users/thanhnguyen/rocket-level-backend/ecsDeploy (name and placeholder only, never a value)
- [X] T007 [backend] Create /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Helpers/RaaVariableSecretProtector.cs: AES-256-GCM, key = base64 32 bytes from `RAA_VARIABLE_SECRET_KEY`, output `v1:` + base64(12-byte nonce, ciphertext, 16-byte tag), no associated data; clear error when the key is missing or malformed; register it in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Program.cs. Test round trip and a fixed sample made with a test-only key in /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/RaaVariableSecretProtectorTests.cs
- [X] T008 [P] [worker] Add `cryptography` to /Users/thanhnguyen/rl-ai-agent-worker/pyproject.toml and /Users/thanhnguyen/rl-ai-agent-worker/requirements.txt, update uv.lock, and add `raa_variable_secret_key` (env `RAA_VARIABLE_SECRET_KEY`) to /Users/thanhnguyen/rl-ai-agent-worker/framework/config/settings.py
- [X] T009 [worker] Add the `RAA_VARIABLE_SECRET_KEY` env entry to /Users/thanhnguyen/rl-ai-agent-worker/ecsDeploy, following how `RL_API_SECRET` is declared there, and to the local env example and /Users/thanhnguyen/rl-ai-agent-worker/docker-compose.yml if they list `RL_API_SECRET` (name and placeholder only, never a value); it must hold the same value as the AI agent service in each environment
- [X] T010 [worker] Create /Users/thanhnguyen/rl-ai-agent-worker/framework/services/variable_secrets.py with `decrypt_variable_secret(value) -> str | None` for the format in /Users/thanhnguyen/rl-workspace/specs/003-custom-action-parameters/contracts/for-worker.md (None on missing key or bad data, log without values); constants in /Users/thanhnguyen/rl-ai-agent-worker/framework/config/constants.py; test in /Users/thanhnguyen/rl-ai-agent-worker/tests/test_variable_secrets.py using the same fixed sample as the backend test

## Phase 3: User Story 1 - Define parameters row by row (P1) 🎯

**Goal**: The merged editor meets RLV2-4125 to 4128 and 4141.

**Independent Test**: Create an action with three parameters, save, reopen, same rows.

- [X] T011 [US1] [frontend] Check /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/parameter-editor.tsx against US1 scenarios 1-6 and FR-001 to FR-005; fix only mismatches. Variable rows keep Required disabled and the hint "value is always sent"
- [X] T012 [US1] [frontend] Extend /Users/thanhnguyen/rocket-level-frontend/tests/custom-action-parameters.test.cjs for any US1 rule not covered (add/remove row, duplicate and invalid names, missing description or variable)

## Phase 4: User Story 2 - Data reaches the external system (P1)

**Goal**: RLV2-4130. Requests match configuration; variable fields are always sent.

**Independent Test**: Quickstart scenarios 1-3 and 9.

- [X] T013 [US2] [backend] Write /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/RaaActionDataMappingTests.cs: a custom action with headers (`X-Api-Key`, `Authorization`) and nested parameters round-trips through the request binder, `RaaActionService` and the API serializer settings with identical header names, parameter names, order and `const` values
- [X] T014 [US2] [backend] If T013 shows header names changing, keep dictionary keys for `RaaAction_Custom_DataModel.Headers` in /Users/thanhnguyen/rocket-level-backend/RL.DB/Models/Raa/RaaAgentActionModel.cs (converter on that property only, not a global serializer change) (not needed: T013 shows header names unchanged)
- [X] T015 [US2] [backend] On variable rename, also rewrite `{{old}}` to `{{new}}` in the parameter and header values of the agent's actions in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/RaaAgentVariableService.cs; add a test in /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/RaaAgentVariableServiceTests.cs
- [X] T016 [US2] [worker] In /Users/thanhnguyen/rl-ai-agent-worker/framework/livekit/actions/custom_action.py `_fixed_arguments`: a missing or blank variable becomes `""` (no `KeyError`, never the placeholder); create parent objects for bound fields the model omitted, at any depth; keep literal consts and GHL contact guards. Update /Users/thanhnguyen/rl-ai-agent-worker/tests/test_custom_action.py, including the test that expects `missing_call_context` for a missing value
- [X] T017 [US2] [worker] Update the variable binding rules in /Users/thanhnguyen/rl-ai-agent-worker/docs/actions/custom_action.md

**Checkpoint**: Parameters round-trip and reach the endpoint as configured.

## Phase 5: User Story 5 - Existing actions keep working (P1)

**Goal**: RLV2-4131.

**Independent Test**: Same requests before and after for pre-change actions.

- [X] T018 [US5] [worker] Add regression cases to /Users/thanhnguyen/rl-ai-agent-worker/tests/test_custom_action.py for pre-change shapes: list-style parameters, object schema without consts, literal const, GET with scalar params, GHL get/update contact
- [X] T019 [US5] [frontend] Add cases to /Users/thanhnguyen/rocket-level-frontend/tests/custom-action-parameters.test.cjs: open and save without changes keeps schemas the rows can and cannot represent (arrays, enums, extra keys, names with other characters)
- [X] T020 [P] [US5] [backend] Give the user a read-only query (not run against shared databases) that lists custom actions whose JSON contains `{{` constants, to review before release; put it in /Users/thanhnguyen/rl-workspace/specs/003-custom-action-parameters/quickstart.md

## Phase 6: User Story 6 - Variable values (P1, RLV2-4159)

**Goal**: Text and Secret Text values, stored, delivered and used.

**Independent Test**: Quickstart scenarios 4-7 and 10.

Depends on Phase 2 and T016.

- [X] T021 [US6] [backend] Add optional `Value`, `ValueType` ("text"/"secret") to /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Models/Raa/RaaAgentVariableRequest.cs; add `ValueType`, `HasValue`, `Value` to /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Models/Raa/RaaAgentVariableModel.cs and a `RaaAgentVariableResponse` view model per /Users/thanhnguyen/rl-workspace/specs/003-custom-action-parameters/contracts/variables-api.md
- [X] T022 [US6] [backend] In /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/RaaAgentVariableService.cs and /Users/thanhnguyen/rocket-level-backend/RL.DB/Persistence/Implementations/Raa/RaaAgentVariableRepository.cs: omitted/null value keeps, "" clears, type change requires value, limits Text 200 and Secret 2000, secrets encrypted with `RaaVariableSecretProtector`; values never logged
- [X] T023 [US6] [backend] Return the view model (never the entity) from every action in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Controllers/V1/RaaAgentVariableController.cs, `value` null for secrets; check no frontend screen reads `aiAgent` from these responses
- [X] T024 [US6] [backend] Add an ownership check to every variable endpoint in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Controllers/V1/RaaAgentVariableController.cs using `IUserRepository.CanAccessClient(cognitoUserId, agent.ClientId)`; for an agent with null `ClientId`, confirm the rule with the user before coding
- [X] T025 [US6] [backend] In /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/RaaAgentService_Helper.cs and /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/RaaAgentService.cs: `for-worker` (`GetAgentModelByIdForWorkerAsync`, also used by the Redis pre-warm) sends `valueType` and the stored value (ciphertext for secrets); every browser-facing mapping sends no secret value
- [X] T026 [US6] [backend] Copy `Value` and `ValueType` when duplicating an agent in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/RaaAgentService.cs; check GHL variable sync in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/GHLService.AgentConnection.cs does not wipe them on update
- [X] T027 [US6] [backend] Write /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/RaaAgentVariableValueTests.cs: update semantics, limits, no secret in browser models, ciphertext only in the worker model, duplicate copies values, other client refused (duplicate-agent copy has no automated test; check by hand)
- [X] T028 [US6] [backend] Update /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/AgentRuntime.md and Swagger annotations for the variable and for-worker contracts
- [X] T029 [US6] [worker] In /Users/thanhnguyen/rl-ai-agent-worker/framework/services/agent_config_parser.py: split `agentVariables` into saved Text values and secret ciphertexts and strip `value` before `_inject_action_variables`, `_inject_zoho_action_variables` and `agent_variable_defs`; exclude secret names from action variables and from `agent_variable_defs`
- [X] T030 [US6] [worker] In /Users/thanhnguyen/rl-ai-agent-worker/framework/config/agent_config.py: `template_variables` = saved Text values overlaid with non-empty call and test values; add `secret_variables` (never from metadata, never in `template_variables` or the context block); blank secret placeholders in instructions and greeting; log variable names only, never values
- [X] T031 [US6] [worker] Pass `secret_variables` through /Users/thanhnguyen/rl-ai-agent-worker/main_dynamic.py, /Users/thanhnguyen/rl-ai-agent-worker/main_group.py, /Users/thanhnguyen/rl-ai-agent-worker/framework/livekit/dynamic_agent.py and /Users/thanhnguyen/rl-ai-agent-worker/domain/value_objects/session_data.py (SessionData not changed: the action reads secrets from the agent object)
- [X] T032 [US6] [worker] In /Users/thanhnguyen/rl-ai-agent-worker/framework/livekit/actions/custom_action.py: decrypt secrets only while building the request (JSON body and `{{name}}` in header values); Text variables also substitute in headers; secret in a GET/DELETE query returns `secret_in_query_not_allowed`; redact secret values from the response before returning or logging; a failed decrypt sends ""
- [X] T033 [US6] [worker] Add tests to /Users/thanhnguyen/rl-ai-agent-worker/tests/test_agent_config.py, /Users/thanhnguyen/rl-ai-agent-worker/tests/test_agent_config_parser.py and /Users/thanhnguyen/rl-ai-agent-worker/tests/test_custom_action_secret.py: precedence, empty call value keeps saved value, secret absent from prompt, schema, logs and result, header substitution
- [X] T034 [US6] [frontend] Add `value`, `valueType`, `hasValue` to `RaaAgentVariable` and the create/update request types in /Users/thanhnguyen/rocket-level-frontend/src/models/raa.model.ts
- [X] T035 [US6] [frontend] Add the Value field to /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/variables/create/index.tsx per the designs in RLV2-4159: Text/Secret Text dropdown, placeholders and notes (Text note reads "Initial value used at the start of each call.", without the design's "It may change during the call."), masked input with reveal on create only, "Replace Secret Text" on edit, send `value` only when changed or replaced; strings in /Users/thanhnguyen/rocket-level-frontend/src/languages; keep the success toast; values never passed to error reporting
- [X] T036 [US6] [frontend] Add /Users/thanhnguyen/rocket-level-frontend/tests/variable-value.test.cjs covering the submitted payload for create, edit Text, clear, keep secret, replace secret and type change

**Checkpoint**: Saved values reach calls; secrets never readable outside the request.

## Phase 7: User Story 3 - Nested objects (P2)

**Goal**: RLV2-4143.

**Independent Test**: Object inside an object arrives with the same nesting.

Depends on T016.

- [X] T037 [US3] [worker] Add a five-level case with bound and described fields to /Users/thanhnguyen/rl-ai-agent-worker/tests/test_custom_action.py asserting the sent body
- [X] T038 [P] [US3] [frontend] Check US3 scenarios 1-5 in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/parameter-editor.tsx and /Users/thanhnguyen/rocket-level-frontend/tests/custom-action-parameters.test.cjs; fix only mismatches

## Phase 8: User Story 4 - GHL actions (P2)

**Goal**: RLV2-4129.

**Independent Test**: Edit a GHL action, save the connection again, edit remains.

- [X] T039 [US4] [backend] In /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/GHLService.AgentConnection.cs use incoming, then existing action, then default for `Parameters` and `ExecuteSilently`; add a test in /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/GHLAgentActionSyncTests.cs
- [X] T040 [P] [US4] [frontend] Add a case to /Users/thanhnguyen/rocket-level-frontend/tests/custom-action-parameters.test.cjs: each default GHL schema (create, get, update contact, opportunity, timezone) opens as rows and saves unchanged

## Phase 9: Verification and polish

- [X] T041 [backend] Run `dotnet test RL.Agents.Test` in /Users/thanhnguyen/rocket-level-backend (570 pass, 12 fail; same failures exist without this change)
- [X] T042 [P] [worker] Run `uv run pytest` in /Users/thanhnguyen/rl-ai-agent-worker
- [X] T043 [P] [frontend] Run `yarn typecheck`, `node --test tests/custom-action-parameters.test.cjs tests/variable-value.test.cjs`, `yarn test`, `yarn build`, `yarn format:check` in /Users/thanhnguyen/rocket-level-frontend (run in a clean scratch copy: local node_modules is older than yarn.lock)
- [ ] T044 [backend] Run the quickstart.md scenarios with local data, a test-only secret key and a local capture server; record results. No real calls, messages or CRM writes

## Dependencies and Order

- Phase 1, then Phase 2. US1 needs only Phase 1.
- US2 before US3, US5 and US6 (all change or depend on the binding rules in T016).
- Backend tasks of a story land before its worker tasks, then frontend (plan Deploy Order).
- The same files are edited by several stories (`custom_action.py`, `custom-action-parameters.test.cjs`, `RaaAgentService.cs`): do those in sequence.
- US4 is independent after Phase 1.

## Parallel Examples

- Setup: T002 and T003.
- Verification: the worker and frontend runs together.
- US4 backend and frontend tasks together.

## Implementation Strategy

1. **First release slice**: US2 and US5 (with US1 verification): the merged editor becomes safe to release. No migration needed.
2. **Second slice**: US6, needs the migration and the secret key.
3. **Then**: US3 and US4 checks. US4's fix is small and may join the first slice.

After implementation, run the `code-review` skill once per changed repository (workspace hook).
