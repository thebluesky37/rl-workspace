# Data Model: Social v2 Post Engagement Metrics

Read [research.md](research.md) first. All schema changes are additive. Released migrations
and existing columns are not modified.

## Connector (PostgreSQL, `rl-social-connector`)

### AnalyticsSnapshot (`analytics_snapshots`): extended

The existing columns stay unchanged: Id, JobId, ClientId, AccountId, NativePostId, Operation,
Provider, CollectedAt, NextRefreshAt, Followers, Likes, Comments, Shares, Impressions and
AccountMetricsJson.

New nullable columns, filled only for `Operation = PostAnalytics`:

| Column | Type | Meaning |
| --- | --- | --- |
| Views | bigint null | Provider "views" or media views. Not the same as Impressions. |
| Reach | bigint null | Unique accounts or members reached. |
| Saves | bigint null | Saves or bookmarks (Instagram `saved`). |
| TotalReactions | bigint null | All reaction types together. Null when the provider has no separate value. |
| VideosAddedToPlaylists | bigint null | YouTube only. |
| UnavailableReason | text null | Why every metric is missing even though the job succeeded, for example `not_public_yet` (TikTok moderation). Null otherwise. Not exposed in the backend view. |
| ReactionsJson | text null | Normalized `[{"type":"like","count":12}]`. Types: like, love, haha, wow, sorry, anger. Never raw provider JSON. |

Validation rules:

- A metric the provider did not return is null, never 0. A zero the provider returned stays 0.
- A negative value the provider returned is stored as it is (LinkedIn `likeCount`).
- `ReactionsJson` types come from a fixed list. Duplicate types are rejected before saving
  (`invalid_provider_response`).
- Snapshot identity is `(ClientId, AccountId, Operation, NativePostId)`. `NativePostId` is
  always the ID stored at publish or import time, even when the adapter resolved a different
  provider ID (TikTok `publish_id`).

### SocialDataResult (domain, in memory): extended

Adds `Views`, `Reach`, `Saves`, `TotalReactions`, `VideosAddedToPlaylists`,
`Reactions: IReadOnlyList<ReactionCount>` and `UnavailableReason: string?`. The last one is
used for `not_public_yet`.

`ReactionCount` is a new domain record with `Type` (string) and `Count` (long).

### WorkerSchedule (`worker_schedules`): no schema change

State transitions for `Operation = PostAnalytics`:

```text
Active ──queue (age < MaxAgeDays)──▶ Active (NextRunAt = now + interval for the post's age)
Active ──post age ≥ MaxAgeDays───────▶ Retired (Paused, ErrorCode null, RequiredAction None)
Active ──job Failed post_not_found───▶ Retired (Paused, ErrorCode post_not_found, RequiredAction None)
Active ──consent missing─────────────▶ Paused (analytics_consent_required, Reconnect) ──reconnect──▶ Active
Active ──flag off / unsupported──────▶ Paused (operation_not_supported, Review)
Active ──transient failure───────────▶ job RetryScheduled (AutomaticRetry); schedule unchanged
```

The interval tier comes from `ImportedPost.PublishedAt`, looked up through a named repository
method. When the post row is missing, the 360-minute interval is used.

### ImportedPost: no change

Publishing already upserts the post with `PublishedAt` when it succeeds. Discovery still
reads the newest `PostAnalyticsRecentPosts` rows per account.

### Configuration (`WorkerOptions`, provider options)

| Setting | Default | Validation |
| --- | --- | --- |
| Workers__PostAnalyticsFreshHours | 48 | 1–168 |
| Workers__PostAnalyticsFreshMinutes | 60 | 15–1440 |
| Workers__PostAnalyticsActiveDays | 30 | greater than FreshHours/24, at most MaxAgeDays |
| Workers__PostAnalyticsMinutes | 360 (existing) | 5–10080 |
| Workers__PostAnalyticsSettledMinutes | 1440 | 60–10080 |
| Workers__PostAnalyticsMaxAgeDays | 90 | 1–730 |
| Providers__Instagram__PostAnalyticsEnabled | false | bool |
| Providers__Facebook__PostAnalyticsEnabled | false | bool |
| Providers__TikTok__PostAnalyticsEnabled | false | bool |
| Providers__Google__YouTubePostAnalyticsEnabled | false | bool |
| Providers__LinkedIn__PostAnalyticsEnabled | false | bool |

## Backend (`rocket-level-backend`), read-only mapping

### ConnectorMetricRow (`RL.DB/ConnectorRead/ConnectorReadModels.cs`): extended

Adds `Views`, `Reach`, `Saves`, `TotalReactions` and `VideosAddedToPlaylists` (all `long?`),
plus `Reactions: IReadOnlyList<ConnectorReactionCount>`, mapped from `ReactionsJson`. These
map to the new view columns. There is no backend MySQL migration.

### SocialPlatformContentModel (response): mapping change only

| Field | v2 source after this change |
| --- | --- |
| ImpressionsCount | `Views ?? Impressions` |
| LikeCount | `Likes` |
| TotalReactions | `TotalReactions ?? Likes` |
| CommentsCount | `Comments` |
| SharesCount | `Shares` |
| Saved | `Saves` |
| MetricAvailability | Unchanged: available, stale or unavailable |

### Dashboard post rows (`SocialV2AnalyticsQuery`)

Add `TotalReactions` and `Saves` beside the existing `Views`, `Likes`, `Comments` and
`Shares`. `Views` becomes `Views ?? Impressions`. Engagement stays Likes + Comments + Shares,
so existing dashboard numbers keep their meaning.
