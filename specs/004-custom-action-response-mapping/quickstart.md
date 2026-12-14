# Quickstart: validate spec 004

Use a disposable agent and a disposable public test endpoint that echoes what it receives. Do
not call real customer systems.

## Environment

Run end to end locally: a disposable local MySQL with all migrations applied, `RL.AIAgent` on
https://localhost:7052, the frontend with its default `.env` (which points there), and the worker
pointed at the same backend. `RL_API_URL`, `RL_API_SECRET` and `RAA_VARIABLE_SECRET_KEY` are set
locally with throwaway values. Staging does not have this code. Test calls need LiveKit access;
if it is not available, record scenarios 1, 2, 4 and 7 as not run.

## Automated checks

| Repository | Command |
|------------|---------|
| backend | `dotnet test RL.Agents.Test` |
| worker | `uv run pytest` |
| frontend | `corepack yarn typecheck && corepack yarn test && corepack yarn build` |

## Scenarios

1. **Response mapping**: map `data.id` to a variable, run a test call that uses the action, then
   a second action that sends the variable. The second request holds the returned value.
2. **Secret target**: map a token to a Secret variable and send it in a header. The receiver gets
   it; transcript and logs do not.
3. **Test Request**: success lists fields; a 500, a timeout and a text answer each show an error;
   a private address is refused.
4. **Placeholders**: variable in URL and header reaches the receiver; literal `{x}` in an old
   header is unchanged; a Secret variable in the URL is refused on save.
5. **System header**: tick, save, reopen (box ticked, no rows); a non-allowed URL is refused.
6. **GHL action**: notice shown; only descriptions, mappings and the silent switch change;
   re-save the GHL connection and the edits remain.
7. **Caller ID**: transfer a test call to a test number with each choice, warm and cold.
8. **Regression**: requests of existing actions are identical before and after.
