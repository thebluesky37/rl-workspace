# Data Model

## RaaAgentVariable (backend MySQL, changed)

| Field | Type | Rules |
|-------|------|-------|
| RaaAgentId, Name, Description, isGHL | existing | unchanged |
| Value (new) | long text, nullable | Text: plain, max 200. Secret: `v1:` ciphertext under `RAA_VARIABLE_SECRET_KEY`, plaintext max 2000 |
| ValueType (new) | int enum, not null, default 0 | 0 Text, 1 Secret |

- Additive migration; existing rows become Text with no value. Generate it only when the user asks.
- Update: `value` omitted or null keeps the value; empty string clears it; changing `valueType` requires `value`.
- Delete keeps the current soft delete. Duplicate agent copies both fields.

## Custom action parameters (unchanged)

JSON schema inside `RaaAgentAction.JSON`. A variable field is `{"type": "string", "const": "{{name}}"}` and is not listed in `required`. No migration.

## Worker session (in memory)

| Field | Content |
|-------|---------|
| template_variables | saved Text values overlaid with non-empty call and test values |
| secret_variables | name to ciphertext; decrypted only while building a request, never logged or added to prompts |
