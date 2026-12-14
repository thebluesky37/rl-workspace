# Research: Custom Action Redesign and Response Mapping

Checked against branch `003-custom-action-parameters` on 2026-12-13.

## Findings

| Fact | Where |
|------|-------|
| Action settings are one JSON document per action; the typed model drops unknown keys on save | backend `RL.DB/Models/Raa/RaaAgentActionModel.cs` |
| The worker substitutes variables in bound parameters (`{x}` and `{{x}}`) and headers (`{{x}}` only), not in the URL | worker `framework/livekit/actions/custom_action.py` |
| `X-Use-Secret: 1` makes the worker add the platform secret, only when the URL origin equals `RL_API_URL`; any path on that origin is accepted | same file |
| Action results, including the whole response body, go back to the AI model | same file, `_handle_response` |
| Send Test Payload is a request made by the browser | frontend custom action form |
| Re-saving a GHL connection overwrites the action description and builds new action data from URL, method, headers, parameters and the silent flag | backend `GHLService.AgentConnection.cs` |
| Variable rename rewrites bindings in `Headers` and `Parameters` only | backend `RaaAgentVariableService.cs` |
| Cold transfer uses SIP REFER (receiver sees the caller); warm transfer presents the caller through the Twilio call token | worker `transfer_action.py` |
| Agent access check exists on variable endpoints only | backend `RaaAgentVariableService.EnsureCanAccessAgentAsync` |

## Decisions

### D1. Placeholders are written `{{name}}`
- **Decision**: Typing `{` in the URL or a header value opens the variable list; choosing inserts `{{name}}`.
- **Rationale**: Matches bound parameters and headers today. Single braces in existing text stay literal (FR-006).
- **Alternatives**: `{name}` as drawn in the design: rewrites existing literal braces and needs a second rule for headers.

### D2. URL placeholders only in path and query
- **Decision**: No placeholders in scheme or host. Values are percent-encoded; a value of `.` or `..` is refused. Secret variables are refused anywhere in the URL.
- **Rationale**: Call data must not be able to redirect a request or add path segments. URLs are logged by receivers.

### D3. System header stays a plain header
- **Decision**: The checkbox reads and writes `X-Use-Secret: 1` in `headers`. No new field.
- **Rationale**: User definition (2026-12-13); existing actions and the worker already use it.
- **Display**: shown on every custom action, unticked for new ones. An existing action shows what its headers hold, so GHL actions show it ticked and locked.

### D4. System header destinations are limited when an action is saved or tested
- **Decision**: With the box ticked, a new or changed URL, and every Test Request, must be an action endpoint of this agent: `/aiagent/api/v2/ghl-exe-action/{agentId}/...` on `RL_API_URL`. The list of allowed path prefixes is one constant in the backend. For an existing action the agent ID comes from the stored action, never from the request. The header name is matched ignoring case, with value `1` or `true`, as the worker does. Unchanged existing actions are not revalidated; worker behaviour is unchanged.
- **Rationale**: The platform secret is accepted by every internal endpoint. Without a path limit, any agent admin could tick the box and read another client's data, now with a test button that reports the result (constitution III).
- **Alternatives**: any path on the RocketLevel origin (today's runtime rule): rejected.
- **Confirmed by the user (2026-12-13)**: only the agent's own GHL action endpoints.

### D5. Test runs in the backend
- **Decision**: New endpoint sends the request server side for both Test Request and Send Test Payload. It checks agent access, allows `http`/`https`, rejects loopback, private, link-local and metadata addresses at connect time (exception: only a request that passes the D4 system header rule, not the whole RocketLevel origin), follows no redirects, times out after 10 s (same as the worker), reads at most 1 MB, and returns status and field paths only.
- **Rationale**: Browsers block cross-origin calls and must never hold secrets. One code path for both buttons.
- **Alternatives**: browser request (fails on CORS, cannot use secrets); run through the worker (needs a live agent session).
- **Managed actions**: the screen offers no test, since it would write real CRM data.

### D6. Response field paths
- **Decision**: Dot-separated keys from the response body, numbers for list items, for example `data.tickets.0.id`. Keys containing dots are not offered. Field list limited to depth 5 and 200 entries.
- **Alternatives**: JSONPath: more power than the design needs and a new dependency in two repositories.

### D7. Mapped values live in the call only
- **Decision**: After a successful response the worker sets the variable in memory. Text targets update the call variables. Secret targets go to a separate in-memory secret store and the mapped field is replaced by `[redacted]` in the result and logs, by value, so the same token elsewhere in this answer or in later answers is hidden too.
- **Rationale**: FR-013 to FR-015. Later custom actions read the same variables. The AI model learns Text values from the action result.
- **Limit**: SMS, email and transfer templates are filled when the call starts, so they do not see mapped values through `{{name}}`; the AI model can still use the value it received.

### D8. Integration-managed actions
- **Decision**: The backend decides: URL contains `/ghl-exe-action/` and the name matches the integration's `*_custom_rl_<number>` pattern. The action response carries `isIntegrationManaged`. Updates may change only description, parameter descriptions, response mappings and the silent flag; the action type cannot change. GHL connection save keeps the stored description and mappings.
- **Rationale**: One rule on the server; the screen follows it.

### D9. Displayed caller ID
- **Decision**: Transfer data gains `displayedCallerId`: `user` (default when absent) or `agent`. For `agent`, cold transfer dials out without REFER and warm transfer ignores the call token; both use the agent's phone number, falling back to the trunk default when the trunk refuses it.
- **Rationale**: Absent keeps today's behaviour (FR-018).
- **Cost note**: a cold transfer with the agent's number keeps the call on the platform for its whole length.

## Known issues (not changed here)

- A duplicated agent's GHL actions keep the original agent ID in their URL.

## Open items

- Ownership checks on action create, update and delete are still deferred (spec 003 decision). The new test endpoint checks access itself.
