# Tasks: RAA 2.0 Custom Action Redesign and Response Mapping

**Input**: Design documents from `/specs/004-custom-action-response-mapping/`

**Branch**: `003-custom-action-parameters` in backend, worker and frontend. No new branch.

**Tests**: included; write them before the code they cover. No task commits or pushes.

## Format: `[ID] [P?] [Story] [repo] Description`

## Phase 1: Setup

- [X] T001 [backend] Confirm /Users/thanhnguyen/rocket-level-backend is on branch `003-custom-action-parameters` (no new branch) and record a `dotnet test RL.Agents.Test` baseline, including known failures
- [X] T002 [P] [worker] Confirm /Users/thanhnguyen/rl-ai-agent-worker is on branch `003-custom-action-parameters` and record a `uv run pytest` baseline
- [X] T003 [P] [frontend] Confirm /Users/thanhnguyen/rocket-level-frontend is on branch `003-custom-action-parameters`, keep the uncommitted variable form changes, and record a `corepack yarn typecheck` and `corepack yarn test` baseline
- [ ] T004 [backend] Ask the user for the local environment in quickstart.md (disposable MySQL, `RL.AIAgent` on https://localhost:7052, LiveKit access) and record what can be run; never use a shared database

## Phase 2: Foundational (blocks all stories)

- [X] T005 [backend] Add `RaaActionResponseMapping` (`field`, `variable`), `ResponseMappings` on `RaaAction_Custom_DataModel`, `DisplayedCallerId` on `RaaAction_TransferCall_DataModel` and a response-only `IsIntegrationManaged` on `RaaAgentActionModel` (ignored on input) in /Users/thanhnguyen/rocket-level-backend/RL.DB/Models/Raa/RaaAgentActionModel.cs (data-model.md)
- [X] T006 [backend] Add tests that the new keys survive create, update, read, agent duplication, publish and version history, and that old JSON without them reads unchanged, in /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/RaaActionDataMappingTests.cs
- [X] T007 [P] [frontend] Add `responseMappings`, `displayedCallerId`, `isIntegrationManaged` and test-request types in /Users/thanhnguyen/rocket-level-frontend/src/models/raa.model.ts, and `testRequest` (`POST /raaagentaction/test-request`, contracts/test-request.md) in /Users/thanhnguyen/rocket-level-frontend/src/apis/raa.api.ts

## Phase 3: User Story 1 - Save response values into variables (P1)

**Goal**: map response fields to agent variables and use them later in the call. **Independent test**: quickstart scenarios 1 and 2.

- [X] T008 [US1] [backend] Add failing tests for mapping validation (at most 50, field 1-200 characters, variable belongs to the stored action's agent even when the request names another, used once) and variable rename rewriting `responseMappings[].variable` in /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/RaaActionResponseMappingTests.cs (new)
- [X] T009 [US1] [backend] Validate `ResponseMappings` on create and update, checking variables against the stored action's agent on update (never the request's `raaAgentId`), in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/RaaActionService.cs
- [X] T010 [US1] [backend] Rewrite `responseMappings[].variable` on variable rename in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/RaaAgentVariableService.cs
- [X] T011 [US1] [worker] Add failing tests: mapping after success only; missing path or failed request keeps the old value; value conversion and limits (data-model.md); later action sends the mapped value; Secret target is redacted by value in result and logs, including a second copy elsewhere in the answer and an echo from a later action, and is sent by a later action; mapping still applies when `executeSilently`, in /Users/thanhnguyen/rl-ai-agent-worker/tests/test_custom_action_response_mapping.py (new)
- [X] T012 [US1] [worker] Add in-memory `runtime_secrets` to the agent in /Users/thanhnguyen/rl-ai-agent-worker/framework/livekit/dynamic_agent.py and length limits and path constants in /Users/thanhnguyen/rl-ai-agent-worker/framework/config/constants.py
- [X] T013 [US1] [worker] Apply `responseMappings` after a successful response in /Users/thanhnguyen/rl-ai-agent-worker/framework/livekit/actions/custom_action.py: set `template_variables` for Text, `runtime_secrets` for Secret, redact mapped secret values wherever they appear in this and later results and logs, and let runtime secrets override saved secrets in later requests
- [X] T014 [US1] [frontend] Add failing tests for mapping helpers (load, save, required field, missing or unavailable variable, duplicate variable) in /Users/thanhnguyen/rocket-level-frontend/tests/custom-action-mapping.test.cjs (new)
- [X] T015 [US1] [frontend] Create the Response Mapping editor (empty state "No response fields detected", rows of Response Field with free text and Map to Agent Variable, Add Row, remove, inline errors such as "The Response Field is required.") in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/response-mapping.tsx (new) with helpers in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/response-mapping-model.ts (new)
- [X] T016 [US1] [frontend] Show Request Parameters and Response Mapping as tabs under Headers (GET and DELETE keep Response Mapping, no parameters; a validation error opens its tab), and load and save `responseMappings` in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/index.tsx and /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/index.scss; match https://zpl.io/q16WB44 and https://zpl.io/0PZgz0m
- [X] T017 [US1] [frontend] Count variables used by a custom action URL, header, parameter or mapping as "in use" before delete in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/variables/index.tsx

- [X] T018 [US1] [frontend] Align the Request Parameters tab with its designs (column layout, add row and add child controls, inline errors, dropdowns) without changing behaviour, in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/parameter-editor.tsx and /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/index.scss; match https://zpl.io/30ze6Dy, https://zpl.io/1MZN65m, https://zpl.io/0PZq6jl, https://zpl.io/o0kM9Dv, https://zpl.io/xnB6KXX and https://zpl.io/kKrGZz8

## Phase 4: User Story 2 - Test the request (P1)

**Goal**: run the action from the form and pick response fields. **Independent test**: quickstart scenario 3.

- [X] T019 [US2] [backend] Add failing tests for the destination guard (scheme, loopback, private, link-local, metadata, IPv6, redirect, DNS resolving to private, private `RL_API_URL` refused unless the request passes the system header rule) and the system header path rule (only `/aiagent/api/v2/ghl-exe-action/{agentId}/` of the same agent; path traversal and encoded variants refused; header name in any case with value `1` or `true`) in /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/OutboundRequestGuardTests.cs (new)
- [X] T020 [US2] [backend] Implement the guard (connect-time address check with the private-address exception only for requests that pass the system header rule, path rule as one constant) in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Helpers/OutboundRequestGuard.cs (new)
- [X] T021 [US2] [backend] Add failing tests for the test request (access check, saved values and decrypted secrets substituted, bound fields filled, GET and DELETE query, secret refused in URL or query, 10 s timeout, 1 MB limit, error codes, field paths to depth 5 and 200 entries, no body, header or secret in the response or logs) in /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/RaaActionTestRequestServiceTests.cs (new)
- [X] T022 [US2] [backend] Implement contracts/test-request.md in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/RaaActionTestRequestService.cs (new) with `IRaaActionTestRequestService` in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/IRaaActionTestRequestService.cs (new), using the guard, `RaaVariableSecretProtector`, no redirects, and `X-Api-Secret` only for allowed system header destinations
- [X] T023 [US2] [backend] Add `POST test-request` with OpenAPI metadata and Dev Console error capture to /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Controllers/V1/RaaAgentActionController.cs (the file is UTF-16; keep its encoding) and register the service and HTTP handler in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Program.cs
- [X] T024 [US2] [frontend] Add Test Request to the Response Mapping tab: progress, "Request completed successfully!", field list in Response Field with a notice when truncated, error title and message per error code, one-time notice that it is a real request, mappings untouched on failure, in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/response-mapping.tsx; match https://zpl.io/kKrXynq and https://zpl.io/AOGlKEe
- [X] T025 [US2] [frontend] Send Test Payload through the same endpoint instead of from the browser in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/index.tsx and set the footer order (Cancel, Send Test Payload, Add Action or Save Changes) in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/index.tsx

## Phase 5: User Story 7 - Existing actions keep working (P1)

**Independent test**: quickstart scenario 8.

- [X] T026 [US7] [worker] Add tests that actions without the new keys send the same URL, headers and body and return the same result as before in /Users/thanhnguyen/rl-ai-agent-worker/tests/test_custom_action.py
- [X] T027 [US7] [frontend] Add tests that loading and saving an existing action without changes keeps URL, headers (including literal braces) and parameters identical, and adds no `responseMappings`, in /Users/thanhnguyen/rocket-level-frontend/tests/custom-action-parameters.test.cjs

## Phase 6: User Story 3 - Variables in URL and headers (P2)

**Goal**: insert `{{name}}` by typing `{`. **Independent test**: quickstart scenario 4.

- [X] T028 [US3] [backend] Add failing tests (placeholder only in path or query, no Secret variable in URL, rename rewrites `url`) in /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/RaaActionResponseMappingTests.cs
- [X] T029 [US3] [backend] Validate URL placeholders in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/RaaActionService.cs and rewrite `url` on rename in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/RaaAgentVariableService.cs
- [X] T030 [US3] [worker] Add failing tests (path and query substitution, percent-encoding, `.` and `..` refused, empty value, literal `{x}` kept, Secret and host placeholders refused) in /Users/thanhnguyen/rl-ai-agent-worker/tests/test_custom_action.py
- [X] T031 [US3] [worker] Substitute URL placeholders before the trusted-origin check in /Users/thanhnguyen/rl-ai-agent-worker/framework/livekit/actions/custom_action.py
- [X] T032 [US3] [frontend] Create a single-line input that opens a searchable global, dynamic and agent variable list on `{` and inserts `{{name}}` at the cursor in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/variable-input.tsx (new), without Secret variables in URL mode
- [X] T033 [US3] [frontend] Use it for the URL and header values, keep URL validation working with placeholders, and block a Secret variable in the URL in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/index.tsx; match https://zpl.io/RmNzwPe and https://zpl.io/zwY6xn4

## Phase 7: User Story 4 - Use system's header (P2)

**Goal**: one checkbox for `X-Use-Secret: 1`. **Independent test**: quickstart scenario 5. Needs T020.

- [X] T034 [US4] [backend] Add failing tests (new or changed URL or header with `X-Use-Secret`, any case, `1` or `true`, must be an endpoint of the stored action's agent; a request naming another agent is refused; unchanged existing actions still save) in /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/RaaActionResponseMappingTests.cs
- [X] T035 [US4] [backend] Apply the guard's system header rule on create and on changed URL or header, using the stored action's agent ID on update, in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/RaaActionService.cs
- [X] T036 [US4] [frontend] Add the Use system's header checkbox to every custom action, unticked for new ones: ticked adds `X-Use-Secret: 1` beside the typed rows, header rows and Add Header stay available, existing `X-Use-Secret` rows show as ticked, in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/index.tsx with tests in /Users/thanhnguyen/rocket-level-frontend/tests/custom-action-mapping.test.cjs; match https://zpl.io/wy06d1K and https://zpl.io/jplMYl6

## Phase 8: User Story 5 - Integration-managed actions (P2)

**Goal**: lock system settings of GHL actions. **Independent test**: quickstart scenario 6.

- [X] T037 [US5] [backend] Add failing tests (managed flag rule; update rejects changes to type, name, URL, method, headers, parameter structure; accepts description, parameter descriptions, mappings and `executeSilently`) in /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/RaaActionManagedTests.cs (new)
- [X] T038 [US5] [backend] Compute `IsIntegrationManaged` and enforce the locks on update in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/RaaActionService.cs
- [X] T039 [US5] [backend] Add failing tests that saving a GHL connection again keeps the edited description, parameter descriptions and `responseMappings` in /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/GHLAgentActionSyncTests.cs
- [X] T040 [US5] [backend] Keep stored description and `ResponseMappings` in `SyncAgentActionsForConnectionAsync` and ignore incoming parameter structure changes for existing actions in /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/Services/Impl/GHLService.AgentConnection.cs
- [X] T041 [US5] [frontend] Show the "Managed by external integration" notice and lock name, URL, method, headers, system header box (shown ticked) and parameter structure (no add or remove) while description, parameter descriptions, mappings and the silent switch stay editable, with neither Send Test Payload nor Test Request offered, in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/index.tsx and /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/custom-action/parameter-editor.tsx; match https://zpl.io/wy04px7

## Phase 9: User Story 6 - Displayed caller ID (P3)

**Independent test**: quickstart scenario 7.

- [X] T042 [US6] [worker] Add failing tests (absent or `user` behaves as today; `agent` skips REFER and the call token, uses the agent's number, falls back to the trunk default) in /Users/thanhnguyen/rl-ai-agent-worker/tests/test_transfer_action.py
- [X] T043 [US6] [worker] Inject the agent phone number into transfer actions in /Users/thanhnguyen/rl-ai-agent-worker/framework/services/agent_config_parser.py and apply `displayedCallerId` for cold and warm transfers in /Users/thanhnguyen/rl-ai-agent-worker/framework/livekit/actions/transfer_action.py and /Users/thanhnguyen/rl-ai-agent-worker/framework/livekit/warm_transfer_task.py
- [X] T044 [US6] [frontend] Add Displayed Caller ID (User's Number default, AI Agent's Number) for warm and cold in /Users/thanhnguyen/rocket-level-frontend/src/components/views/raa/agents/setup/form/add-action-modal/form/transfer-call/index.tsx; match https://zpl.io/kKrprdM

## Phase 10: Polish and verification

- [X] T045 [backend] Update /Users/thanhnguyen/rocket-level-backend/RL.AIAgent/AgentRuntime.md (new keys, test request, system header rule, locks)
- [X] T046 [P] [worker] Update /Users/thanhnguyen/rl-ai-agent-worker/docs/actions/custom_action.md and /Users/thanhnguyen/rl-ai-agent-worker/docs/actions/transfer_action.md
- [X] T047 [frontend] Check that every new string from all stories is in /Users/thanhnguyen/rocket-level-frontend/src/languages/en.json and none is hard-coded (add strings as each story needs them)
- [X] T048 [backend] Run `dotnet test RL.Agents.Test` in /Users/thanhnguyen/rocket-level-backend and compare with the baseline
- [X] T049 [P] [worker] Run `uv run pytest` in /Users/thanhnguyen/rl-ai-agent-worker
- [X] T050 [P] [frontend] Run `corepack yarn typecheck`, `corepack yarn test`, `node --test tests/custom-action-*.test.cjs tests/variable-value.test.cjs`, `corepack yarn build` and Prettier on changed files in /Users/thanhnguyen/rocket-level-frontend
- [X] T051 [backend] Run the code-review skill on the branch diff against origin/staging in /Users/thanhnguyen/rocket-level-backend, /Users/thanhnguyen/rl-ai-agent-worker and /Users/thanhnguyen/rocket-level-frontend, fix real problems and rerun the tests
- [ ] T052 [frontend] Walk the quickstart scenarios with a disposable agent and endpoint and compare each screen with Zeplin; record results in /Users/thanhnguyen/rl-workspace/specs/004-custom-action-response-mapping/quickstart.md

## Dependencies

- Phase 1, then Phase 2, then the stories.
- US1 first: it creates the Response Mapping tab that US2 fills.
- US2 creates the destination guard that US4 uses.
- US3, US5 and US6 need only Phase 2; US3 and US5 edit the same form and service files as US1, so do them in order.
- US7 tests can be written right after Phase 2 and must pass at the end.
- Within a story: backend, then worker, then frontend. Deploy order: backend, worker, frontend.

## Parallel examples

- After Phase 2, US6 (transfer files only) can run beside any other story.
- In US1 the worker tasks and the frontend tasks touch separate repositories and can run together.

## Implementation strategy

MVP is US1 with US7: mappings saved, applied in calls and existing actions unchanged. Then US2,
US3, US4, US5, US6. Release together with spec 003.

## Implementation notes (2026-12-14)

- Backend tests for T008, T028, T034 and T037 are in `RaaActionCustomRulesTests.cs` (one file
  instead of the two named).
- T032 reuses the existing `AppTextareaAutocomplete` control instead of a new `variable-input.tsx`.
- T004 and T052 are open: no local environment (MySQL, AI agent service, LiveKit), so nothing was
  run end to end and no screen was compared with Zeplin.
- Code review left two items open: SMS and email templates do not receive mapped values
  (research.md D7), and action create, read, update and delete still lack an agent access check.
