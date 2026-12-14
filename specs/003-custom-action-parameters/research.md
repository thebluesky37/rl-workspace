# Research: Custom Action Parameters and Variable Values

Findings are from reading code on `staging` on 2026-12-13. Nothing was run.

## R1. What already exists

- **Decision**: Verify and close gaps; do not rebuild the parameter editor.
- **Rationale**: Frontend rows, variable binding, five-level nesting and GHL editing are on `staging` (PR 1068). The worker validates the schema and fills `{{name}}` constants. The backend stores parameters as given.
- **Alternatives**: Rebuild from the tickets. Rejected: duplicates merged work.

## R2. Missing variable value

- **Decision**: Send an empty string; never fail, never send the placeholder (user, 2026-12-13).
- **Current**: `custom_action.py` `_fixed_arguments` raises and returns `missing_call_context`.
- **Kept**: GHL contact safety guards (`missing_call_context` for campaign calls without a contact).

## R3. Bound fields inside an object the model omits

- **Decision**: Create the parent object when it contains bound fields.
- **Rationale**: `_fixed_arguments` only recurses when the object is already in the body, so a nested bound field is silently not sent. A required description field in a created object still fails validation, which is correct.

## R4. Secrets and the settings cache

- **Decision (user, 2026-12-13)**: One `for-worker` endpoint. Secret values travel encrypted; the worker decrypts just before sending a request.
- **Rationale**: The payload is written to Redis by the backend pre-warm (`agent:settings:{id}`) and by the worker, so it must hold ciphertext only.
- **Alternatives**: A separate uncached secrets endpoint (extra call); plaintext in the payload (secrets readable in Redis).

## R5. Secret encryption

- **Decision**: New key `RAA_VARIABLE_SECRET_KEY` (base64, 32 random bytes), shared by the AI agent service and the worker. AES-256-GCM. Stored and transported form: `v1:` + base64(12-byte nonce, ciphertext, 16-byte tag).
- **Rationale**: `APP_ENCRYPTION_KEY` protects other data and stays in the backend. GCM detects tampering; the existing `IEncryptionService` (AES-CBC, no tag) does not. The backend never needs to decrypt.
- **Consequences**: The worker needs the `cryptography` package as a declared dependency. Changing the key makes saved secrets unreadable until re-entered; the `v1` prefix allows later rotation.

## R6. Where a secret may be used

- **Decision (proposed, not confirmed by user)**: Variable parameters in a JSON body, and `{{name}}` in custom action header values. Never in prompts, greeting, SMS, email, transfer or Zoho templates, or query strings.
- **Rationale**: API keys usually travel in headers. Today header values are sent literally.
- **Protection**: The worker removes secret values from action results before the model or logs see them.
- **Accepted limit**: Anyone who can edit an action can point it at their own server and receive the secret.

## R7. Value precedence

- **Decision (proposed, not confirmed)**: non-empty test value, then non-empty call value, then saved value. Secrets always come from the saved value.
- **Rationale**: Test values already arrive in `ghl_data`, so they override naturally. An empty contact field should not erase a saved value.

## R8. When a changed value applies

- **Decision**: Text and Secret values apply after the agent is published (or the cache expires).
- **Rationale**: Settings are cached by published version; editing a variable does not change it.

## R9. Value limits and type change

- **Decision**: Text up to 200 characters (the worker caps call values at 200), Secret up to 2000. Changing type requires a new value in the same save, so an old secret is never revealed.

## R10. Defects found while reading

| Defect | Where | Fix |
|--------|-------|-----|
| Saving a GHL connection replaces action parameters with defaults | `GHLService.AgentConnection.cs` (`parametersToSave`) | Order: incoming, existing action, default. Same for `ExecuteSilently` |
| Renaming a variable leaves `{{old}}` in action bindings, which would now send empty | `RaaAgentVariableService.UpdateAsync` | Rewrite bindings in the agent's actions |
| Header names likely returned with a lower-case first letter (not yet reproduced) | Newtonsoft camel-case resolver on `Headers` | Reproduce with a test, then keep dictionary keys |
| Duplicating an agent would drop values | `RaaAgentService` duplicate | Copy value and type |
| Worker logs variable names and values | `agent_config.py` | Log names only |

## R11. Access control

- **Finding**: `RL.AIAgent` has no per-client ownership check; any signed-in user can read or change agents, actions and variables by id.
- **Decision**: Add an ownership check to the variable endpoints this feature changes. Agent and action endpoints are a separate, pre-existing issue to raise with the team.
