# Contract: `connector.metrics` read view, post metric columns

| | |
| --- | --- |
| Type | PostgreSQL read view (connector schema) |
| Producer | connector: a new additive migration `AddPostMetricFields` |
| Consumer | backend: `SocialConnectorReadDbContext` → `ConnectorMetricRow` |
| Backward compatible | Yes. Columns are appended at the end. Old rows return null. |

## Change

`CREATE OR REPLACE VIEW connector.metrics` keeps every current column in its current order and
appends these columns:

| Column | PostgreSQL type | Source | Null when |
| --- | --- | --- | --- |
| Views | bigint | `analytics_snapshots."Views"` | Not returned by the provider, account snapshot, or legacy row |
| Reach | bigint | `analytics_snapshots."Reach"` | Same |
| Saves | bigint | `analytics_snapshots."Saves"` | Same |
| TotalReactions | bigint | `analytics_snapshots."TotalReactions"` | Same |
| VideosAddedToPlaylists | bigint | `analytics_snapshots."VideosAddedToPlaylists"` | Same, or the platform is not YouTube |
| Reactions | text (never null) | `COALESCE(a."ReactionsJson", '[]')` | Never: an empty array when absent |

`Reactions` is a JSON array:

```json
[{"type":"like","count":120},{"type":"love","count":8}]
```

`type` is one of `like`, `love`, `haha`, `wow`, `sorry`, `anger`. Raw provider JSON is never
exposed.

## Rules

- The connector migration is deployed before the backend reader that maps the new columns. A
  backend deployed earlier would select columns that do not exist yet.
- `Impressions` keeps its current meaning (X and LinkedIn impressions). `Views` is a separate
  provider metric. The consumer decides how to display them (`Views ?? Impressions`).
- Zero stays zero, and a missing value stays null.
- Credentials, tokens and raw payloads are not exposed (workspace Principle III).

## Docs to update

- `rl-social-connector/docs/backend-read-contract.md`: add a section for these columns.
