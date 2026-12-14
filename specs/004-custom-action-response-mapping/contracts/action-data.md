# Contract: action data (backend to frontend and worker)

Producer: backend. Consumers: frontend (`/raaagentaction`), worker (`for-worker/{agentId}`).

```json
{
  "url": "https://api.example.com/contacts/{{contact_id}}",
  "method": "POST",
  "headers": { "Authorization": "Bearer {{access_token}}" },
  "parameters": { "type": "object", "properties": {} },
  "executeSilently": false,
  "responseMappings": [
    { "field": "data.ticket.id", "variable": "ticket_id" }
  ]
}
```

Transfer call adds `"displayedCallerId": "user" | "agent"`.

Compatible: all keys are optional. An old worker ignores them. An old backend drops them on
save, so the backend deploys first.
