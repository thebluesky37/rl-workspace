# Contract: transfer call action data

| Key | Values | When absent |
|---|---|---|
| `displayedCallerId` | `"user"` or `"agent"` | `"user"` |

- Web app sends and reads the key in the action `data`.
- Backend stores it with the action and returns it to the web app and the worker.
- Worker reads it, and takes the agent's number from the agent configuration for `"agent"`.
