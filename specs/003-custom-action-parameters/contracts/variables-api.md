# Contract: Variable API (frontend and backend)

Base: `/aiagent/api/v1/RaaAgentVariable` (authenticated; caller must own the agent).

## Requests

`POST /`: `{ "raaAgentId": 1, "name": "company_branch_name", "description": "...", "value": "Atlanta Downtown", "valueType": "text" }`

`PUT /{id}`: `{ "name": "...", "description": "...", "value": "...", "valueType": "secret" }`

- `value`, `valueType` optional. Omitted `valueType` means unchanged (create: `text`).
- `value` omitted or null: unchanged. `""`: cleared. Old clients therefore keep values.
- 400: value too long, unknown type, type changed without `value`, duplicate name.
- 403 or 404: agent not owned by caller.

## Response (GET, GET by agent, POST, PUT)

`{ "id", "raaAgentId", "name", "description", "isGHL", "createdDate", "createdBy", "updatedDate", "valueType", "hasValue", "value" }`

- `value` is always null for `secret`.
- A named view model replaces the returned entity (drops `aiAgent`; confirm no screen reads it).
- Agent detail responses carry `valueType` and `hasValue` and no `value` (changed after code review: agent endpoints check no client access).
