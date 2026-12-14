# Contract: test a custom action

Producer: backend. Consumer: frontend.

`POST /api/v1/raaagentaction/test-request` (signed in; caller must have access to the agent)

Request (current form content, saved or not). `raaAgentId` is the agent whose access is checked,
whose variables are used and whose endpoints the system header may reach:

```json
{
  "raaAgentId": 12,
  "url": "https://api.example.com/contacts/{{contact_id}}",
  "method": "POST",
  "headers": { "Authorization": "Bearer {{access_token}}" },
  "body": { "first_name": "string" }
}
```

The backend replaces placeholders with saved variable values (empty when none), decrypting
secrets for this request only. `body` is the sample payload built by the form; bound fields are
filled the same way. For GET and DELETE it becomes query values, and Secret variables are refused.

Response `200` whenever the request was attempted:

```json
{
  "success": true,
  "statusCode": 200,
  "errorCode": null,
  "fields": ["data", "data.ticket", "data.ticket.id"],
  "truncated": false
}
```

`errorCode`: `http_error`, `timeout`, `unreachable`, `not_structured`, `response_too_large`,
`action_failed` (body has `success: false` or `error`). The response never contains body values,
headers or secrets.

Errors: `400` with `invalid_url`, `invalid_header`, `blocked_destination`, `untrusted_secret_destination`,
`secret_in_url_not_allowed`, `secret_in_query_not_allowed`; `403` without agent access.
