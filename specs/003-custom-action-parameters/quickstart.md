# Quickstart: Validate the Feature

Use disposable local data and a local request-capture server. No real calls, messages or CRM writes.

## Automated checks

```bash
cd /Users/thanhnguyen/rocket-level-backend && dotnet test RL.Agents.Test
cd /Users/thanhnguyen/rl-ai-agent-worker && uv run pytest
cd /Users/thanhnguyen/rocket-level-frontend && yarn typecheck && node --test tests/custom-action-parameters.test.cjs && yarn test && yarn build
```

## Scenarios

| # | Do | Expect |
|---|----|--------|
| 1 | Save an action with every type and a nested object; read it back and fetch `for-worker` | Identical parameters and header names |
| 2 | Run it in a text test chat | Captured body matches names, types, nesting |
| 3 | Bind a variable with no value, also inside an object | Field sent as `""` |
| 4 | Give the variable a Text value, publish, run | Saved value sent and spoken |
| 5 | Same with a test value | Test value wins |
| 6 | Create a Secret, bind it, run | Target receives it; absent from prompt, logs and browser responses; Redis holds only `v1:` ciphertext |
| 7 | Edit a variable with the current frontend (no `value` sent) | Value kept |
| 8 | Edit a GHL action, save the GHL connection again | Edit remains |
| 9 | Rename a bound variable | Binding follows |
| 10 | Request another client's variable | Refused |
| 11 | Run pre-change actions before and after | Same requests (RLV2-4131) |

## Before release: actions that send variables

A variable without a value is now sent as an empty string instead of stopping the
request. Review the custom actions that use `{{name}}` constants before release.
This query only reads. Run it yourself against the environment you want to check.

```sql
SELECT a.id, a.raaagentid, g.clientid, a.name
FROM raaagentactions a
JOIN raaagents g ON g.id = a.raaagentid
WHERE a.isdeleted = 0
  AND g.isdeleted = 0
  AND a.type = 10
  AND a.json LIKE '%"const":"{%'
ORDER BY g.clientid, a.raaagentid, a.id;
```
