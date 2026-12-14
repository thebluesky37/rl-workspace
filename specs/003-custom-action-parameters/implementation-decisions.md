# Implementation decisions (2026-12-13)

Taken during implementation and code review without asking first. Change any of them if needed.

| Decision | Reason |
|----------|--------|
| Agent detail responses carry no variable `value`, only `valueType` and `hasValue` | Agent endpoints check no client access; the variable endpoints do |
| Duplicating an agent copies values only if the user can access the source client | Otherwise secrets could be moved to an agent outside that client |
| The "Call Context (from GHL)" prompt block holds call data only | Saved values are not GHL data and the block says not to read them aloud; they still fill `{{name}}` placeholders |
| The model is told an object is required when it holds a bound field and other required fields | The worker always sends that object, which would otherwise fail validation |
| GHL action list returns the stored parameters | A client that sends the list back must not reset edits |
| A secret replacement cannot be left blank | It reported success and kept the old secret |
| Deploy files take `RAA_VARIABLE_SECRET_KEY` by substitution | Same style as the other secrets |
