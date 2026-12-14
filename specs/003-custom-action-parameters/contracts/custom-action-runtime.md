# Contract: How the worker builds a custom action request

| Input | Behaviour |
|-------|-----------|
| Parameter with `const: "{{name}}"` | Hidden from the model; always sent; empty string if no value |
| Such a parameter inside an omitted object | Object is created and the field sent |
| `name` is a secret | Decrypted from `secret_variables` while building the request |
| `name` is not secret | Filled from `template_variables` |
| `{{name}}` in a header value, `name` is a known variable | Substituted (proposed, R6) |
| Secret bound in a GET or DELETE action | Not sent; returns `secret_in_query_not_allowed` |
| Secret value found in the response | Redacted before the model or logs |
| Description parameter | Unchanged: validated, required ones must be supplied |
| Literal `const`, GHL contact guards | Unchanged |

Secret names are blanked in instructions and greeting, excluded from `actionVariables` and from after-call variable extraction.
