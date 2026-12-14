# Contract: Agent configuration (backend to worker)

## GET /aiagent/api/v1/RaaAgent/for-worker/{agentId} (extended)

Requires the `X-Api-Secret` header. Each `agentVariables[]` item gains `valueType` and `value`:

```json
{ "id": 5, "name": "company_branch_name", "description": "...", "isGHL": false,
  "valueType": "text", "value": "Atlanta Downtown" }
```

```json
{ "id": 6, "name": "testing_api_key", "description": "...", "isGHL": false,
  "valueType": "secret", "value": "v1:<base64>" }
```

- `secret` values are always ciphertext here, so the Redis cache never holds plaintext.
- Format: `v1:` + base64(nonce 12 bytes, ciphertext, tag 16 bytes), AES-256-GCM, no associated data, key `RAA_VARIABLE_SECRET_KEY`. Plaintext is UTF-8.
- Both repositories test against the same fixed sample made with a test-only key.
- If the key is missing or decryption fails, the worker treats the variable as empty and logs an error naming the variable only.
- Fields are additive; an old worker ignores them.
- Browser-facing responses never carry `secret` values, encrypted or not.
