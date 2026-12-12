# Contract: provider catalog advertises PostAnalytics per capability

| | |
| --- | --- |
| Type | HTTP API |
| Endpoints | Public `GET /connector/v1/providers` (user JWT; values change only), and new internal `GET /connector/internal/v1/providers/post-analytics` (service token) |
| Producer | connector |
| Consumer | backend: `ConnectorProfileClient` calls the internal endpoint for the v2 metrics refresh |
| Backward compatible | Yes. The public shape is unchanged, and the internal endpoint is new. |

The backend cannot call the public catalog because connector service tokens are not accepted
on public APIs (`docs/service-authentication.md`). See implementation decision D23.

## Internal endpoint

`GET /connector/internal/v1/providers/post-analytics` returns `PostAnalyticsSupportViewModel`:

```json
{ "capabilities": [ { "provider": "x", "capability": "profile", "accountAnalytics": true }, { "provider": "google", "capability": "youtube", "accountAnalytics": false } ] }
```

It lists each configured, socially enabled capability whose adapter advertises
`PostAnalytics`, and returns 401 without the service token. It contains configuration only.
`accountAnalytics` is true when the same capability also advertises `AccountAnalytics`; the
backend queues `CollectAccountMetrics` only for those (code review, D35).

## Behaviour

For each provider's `capabilities[]` entry, `dataOperations` contains `"PostAnalytics"` only
when all of these are true:

- the adapter implements post metrics for that capability;
- the provider's `PostAnalyticsEnabled` flag (Google: `YouTubePostAnalyticsEnabled`) is true;
- the provider is configured and `SocialEnabled`.

`analyticsScopes` for the capability lists every scope post metrics need. For example, TikTok
`profile` adds `video.list`, and YouTube adds `yt-analytics.readonly` for shares and playlist
additions.

| Provider | Capability | PostAnalytics when the flag is on |
| --- | --- | --- |
| x | profile | Yes (no flag, as today) |
| instagram | business | Yes |
| facebook | pages | Yes |
| tiktok | profile | Yes |
| google | youtube | Yes |
| linkedin | pages | Yes |
| linkedin | profile | Never |
| google | gbp | Never |

## Backend consumer rules

- Cache the internal response for at most 5 minutes. When the call fails, treat only X as supported and
  log the failure through the Dev Console error capture.
- A profile qualifies for a metrics refresh when it is `Connected`, has an `AccountId`, and its
  `(Provider, Capability)` from `profile_accounts` is listed by the internal endpoint.
- The `unsupportedPlatforms` list in the refresh response is the set of connected platforms
  that do not qualify.

## Collection command (unchanged)

The backend still sends `CollectPostMetrics` (with `AccountId`, `SlotId`, `ExpectedRevision`
and `NativePostId`) through the existing outbox. The connector checks again that the
operation is supported and that the post belongs to the account. A command for an
unsupported capability gets the receipt error `operation_not_supported`.
