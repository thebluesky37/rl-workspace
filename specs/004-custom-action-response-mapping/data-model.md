# Data Model

No database migration. All changes are keys inside the existing action JSON.

## Custom action data

| Field | Type | Rules |
|-------|------|-------|
| `url` | string | May hold `{{name}}` in path and query only; no Secret variable |
| `method` | string | Unchanged |
| `headers` | map | May hold `{{name}}`; `X-Use-Secret: "1"` means "use system's header" |
| `parameters` | JSON schema | Unchanged from spec 003 |
| `executeSilently` | bool | Unchanged |
| `responseMappings` (new) | list, optional | At most 50 entries |

### Response mapping entry

| Field | Type | Rules |
|-------|------|-------|
| `field` | string, required | Path such as `data.ticket.id`; 1 to 200 characters |
| `variable` | string, required | Name of a variable of the same agent; used once per action |

Variable rename rewrites `url`, `headers`, `parameters` and `responseMappings[].variable`.
A variable used by any of these counts as "in use" and cannot be deleted.

## Read-only response field

`isIntegrationManaged` (bool) on an action returned by the backend. Never stored, ignored on input.

## Transfer call data

| Field | Type | Rules |
|-------|------|-------|
| `displayedCallerId` (new) | `"user"` or `"agent"`, optional | Absent means `"user"` |

## In-call state (worker, memory only)

- Call variables: a mapped Text value replaces the current value.
- Runtime secrets: mapped values for Secret variables; override the saved secret; never logged.

Value conversion: string as is; number and boolean as JSON text; object and list as compact JSON;
null as empty. Cut to 200 characters for Text and 2000 for Secret. A missing path or a failed
request changes nothing.
