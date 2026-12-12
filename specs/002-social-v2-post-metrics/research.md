# Research: Social v2 Post Engagement Metrics

**Feature**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md) | **Date**: 2026-12-11

Provider facts below come from official documentation fetched on 2026-12-11 (sources at the
end of each section). Items marked **Verify live** were not stated in the docs; check them
with a test account before enabling the provider flag.

## R1. Reuse the existing v2 pipeline

**Decision**: Do not build a new sync path. Each provider gets a `PostAnalytics` branch on
its `ISocialDataProvider` adapter. The pieces that already exist stay as they are:

- `WorkerScheduleService` creates one schedule per post.
- `SocialJobProcessor` runs the job.
- `AnalyticsSnapshot` stores the result.
- The `connector.metrics` view exposes it to the backend.
- The backend `CollectPostMetrics` command triggers a manual refresh.

**Rationale**: X already runs end to end on this path. Schedules, leases, retries,
tenant/slot/revision binding and snapshot reads are tested, and the controllers do not
depend on any provider (connector AGENTS.md).

**Alternatives considered**:

- Port the v1 Hangfire job and RabbitMQ fan-out. Rejected: it duplicates the durable worker
  and bypasses connector credential handling.
- Use a third-party aggregator again. Rejected: v2 exists to replace Ayrshare.

## R2. Totals, not increases

**Decision**: Each snapshot stores the provider's total for the post at collection time.
There is no v1-style increase table. The dashboard keeps showing the latest totals of posts
published in the period. "Gained in period" questions are answered later from the difference
between two snapshots, if anyone asks for them.

**Rationale**: Provider APIs return totals. Increase rows lose information when a value goes
down: v1 dropped negative changes, and LinkedIn documents that `likeCount` can go negative.
The v2 dashboard already uses totals (`SocialV2AnalyticsQuery.PostReport`).

**Alternative considered**: Port `PlatformContentAnalytics` increase rows. Rejected: it
duplicates data and handles lower values incorrectly.

## R3. Instagram business (Instagram Login)

**Decision**: Make one call:
`GET graph.instagram.com/{version}/{media-id}/insights?metric=views,reach,likes,comments,shares,saved,total_interactions`.

- **Albums (carousels)**: Instagram returns no insights for album media. Fall back to
  `GET /{media-id}?fields=like_count,comments_count`.
- **Missing metrics**: an empty data set means the metric is unavailable. Store null, never 0.
- **Field mapping**: Views←views, Reach←reach, Likes←likes, Comments←comments,
  Shares←shares, Saves←saved, TotalReactions←likes.
- **Hidden counts**: when the owner hides like counts, the fields are not returned. Store null
  and report the reason "not returned by provider".

**Scope**: `instagram_business_manage_insights`, which account analytics already requests. No
new consent is needed. Connections without it get `analytics_consent_required`.

**Limits**: data can lag up to 48 hours and is kept for 2 years. `impressions` is deprecated
for media created after 2024-07-02, so it is not requested. **Verify live**: the error code
for deleted media (expected Graph error 100 with subcode 33) and how it maps to
`post_not_found`.

**Sources**:

- https://developers.facebook.com/documentation/instagram-platform/reference/instagram-media/insights
- https://developers.facebook.com/docs/instagram-platform/reference/instagram-media

## R4. Facebook pages

**Decision**: Use the Page access token the adapter already obtains on the server for
account analytics. The token is never persisted.

- **Feed and photo posts** (`{page}_{post}` IDs):
  `GET /{post-id}?fields=shares,reactions.summary(total_count).limit(0),comments.summary(total_count).filter(stream).limit(0)`.
  Insights:
  `GET /{post-id}/insights?metric=post_media_view,post_total_media_view_unique,post_reactions_by_type_total`.
- **Field mapping**: Views←post_media_view, Reach←post_total_media_view_unique,
  TotalReactions←reactions total_count, Reactions←post_reactions_by_type_total,
  Likes←the `like` entry of that breakdown, Comments←comments total_count,
  Shares←shares.count (missing means null).
- **Video and Reel posts**: v2 publishing stores the **video ID** for these, not a page post
  ID. The adapter first asks the object type with `GET /{id}?metadata=1&fields=id`. For type
  `video` it reads the video node's reactions/comments summaries and the video insights views
  metric. **Verify live** before enabling the flag: the exact video insights metric name for
  Reels and normal videos. If it cannot be confirmed, store views as null for video posts and
  record the gap in `docs/facebook-provider.md`.

**Scopes**: `pages_read_engagement` and `read_insights` (already requested for account
analytics). The Page task must include ANALYZE.

**Deprecated, never requested**: `post_impressions*` (2025-11-15) and
`post_impressions_unique*` (2025-06-15). Their replacements are `post_media_view` and
`post_total_media_view_unique`.

**Limits**: insights cover 2 years and most update every 24 hours. Page-token calls use
Business Use Case limits (`X-Business-Use-Case-Usage`). Throttling codes 80001, 32, 4, 17 and
613 map to `rate_limited`, with retry-after set to `estimated_time_to_regain_access`. The docs
list no not-found code. **Verify live**: the error for a deleted post (expected 100 with
subcode 33).

**Sources**:

- https://developers.facebook.com/docs/graph-api/reference/pagepost/
- https://developers.facebook.com/docs/graph-api/reference/insights/
- https://developers.facebook.com/docs/platforminsights/page/deprecated-metrics
- https://developers.facebook.com/docs/graph-api/reference/object/reactions/
- https://developers.facebook.com/docs/graph-api/reference/object/comments/
- https://developers.facebook.com/docs/graph-api/overview/rate-limiting

## R5. TikTok profile

**Decision**: Call
`POST https://open.tiktokapis.com/v2/video/query/?fields=id,like_count,comment_count,share_count,view_count`
with `{"filters":{"video_ids":[id]}}`.

- **Field mapping**: Likes←like_count, Comments←comment_count, Shares←share_count,
  Views←view_count, TotalReactions←like_count.
- **Missing video**: if the requested ID is absent from `data.videos`, the result is
  `post_not_found`.

**Scope**: `video.list` is new. It is added to the consent scopes, and `HasOperationScopes`
requires it for `PostAnalytics`. Existing connections need to reconnect.

**Publish ID case**: when TikTok moderation is still pending, v2 publishing stores the
`publish_id`, not a video ID (`TikTokSocialProvider.Publish.cs`, `Completed`). For a
non-numeric native ID, the adapter first calls
`POST /v2/post/publish/status/fetch/` (scope `video.publish`, already granted when publishing
is allowed; limit 30 requests per minute per token).

- If `publicaly_available_post_id` (spelled this way by TikTok) has a value, query metrics
  with it.
- Otherwise return the unavailable reason `not_public_yet` and keep the schedule.

The snapshot keeps the stored native ID, so the backend still matches it to the publication
target.

**Limits**: 600 requests per minute; HTTP 429 `rate_limit_exceeded` maps to `rate_limited`.
At most 20 IDs per request (the batching option is in R10).

**Verify live**:

- whether a deleted or private ID is silently left out of the response or returns an error;
- whether `publicaly_available_post_id` equals the video query ID.

**Sources**:

- https://developers.tiktok.com/doc/tiktok-api-v2-video-query
- https://developers.tiktok.com/doc/tiktok-api-v2-video-object
- https://developers.tiktok.com/doc/tiktok-api-scopes
- https://developers.tiktok.com/doc/tiktok-api-v2-rate-limit
- https://developers.tiktok.com/doc/content-posting-api-reference-get-video-status

## R6. YouTube

**Decision**:

- **Core counts**: call `videos.list?part=statistics&id={id}`. It costs 1 quota unit and
  uses the existing `youtube.readonly` scope. Mapping: Views←viewCount, Likes←likeCount,
  Comments←commentCount, TotalReactions←likeCount. The values are strings, so parse them, and
  treat a missing value as null.
- **Deleted videos**: a video that cannot be accessed is left out of `items`, which means
  `post_not_found`.
- **Shares and playlist additions**: call the YouTube Analytics `reports.query` with
  `ids=channel==MINE`, `metrics=shares,videosAddedToPlaylists`, `dimensions=video` and
  `filters=video=={id}`. The date range runs from the publish date to today. This runs only
  when the grant contains `yt-analytics.readonly`, which is added to new YouTube consent.
  Older grants still get core counts, and these two metrics are reported with the reason
  "reconnect required".

**Rationale**: the Data API does not return shares or playlist additions. Requiring the
Analytics scope for every metric would block core counts for every existing connection.

**Risk**: the Data API has a shared project quota of 10,000 units per day across all
customers. Cadence and the post cap keep usage bounded (R9). Request a quota increase before
broad rollout. Adding a scope can trigger Google OAuth re-verification.

**Sources**:

- https://developers.google.com/youtube/v3/docs/videos/list
- https://developers.google.com/youtube/v3/docs/videos#statistics
- https://developers.google.com/youtube/v3/determine_quota_cost
- https://developers.google.com/youtube/analytics/metrics
- https://developers.google.com/youtube/analytics/reference/reports/query

## R7. LinkedIn pages

**Decision**: Call
`GET /rest/organizationalEntityShareStatistics?q=organizationalEntity&organizationalEntity=urn:li:organization:{id}`
with `shares=List(urn)` for `urn:li:share` posts or `ugcPosts=List(urn)` for `urn:li:ugcPost`
posts.

- **Headers**: the configured `Linkedin-Version` (it must not be 202601, which is sunset on
  2027-01-15) and `X-Restli-Protocol-Version: 2.0.0`.
- **Field mapping**: Likes←likeCount, Comments←commentCount, Shares←shareCount,
  Impressions←impressionCount, Reach←uniqueImpressionsCount, TotalReactions←likeCount (all
  reaction types are included in `likeCount`).
- **Missing element**: a share with no activity is left out of the response, so it is
  recorded as zero (documented behaviour). A negative `likeCount` is stored as returned.

**Scope**: `rw_organization_admin` (already requested for page analytics) and the
ADMINISTRATOR role. There is no reaction breakdown, because socialMetadata is not documented
for this access.

**Limits**: organic data only, and only for the last 12 months. Posts older than 12 months are
retired (the cadence retires them at 90 days anyway). **Verify live**: the ID type returned
by `/rest/posts` (`x-restli-id`) for posts v2 published.

**LinkedIn personal profile**: `memberCreatorPostAnalytics` needs `r_member_postAnalytics`,
and the docs do not state whether it is available. It is out of scope and not advertised
(FR-002).

**Sources**:

- https://learn.microsoft.com/en-us/linkedin/marketing/community-management/organizations/share-statistics
- https://learn.microsoft.com/en-us/linkedin/marketing/community-management/shares/network-update-social-actions
- https://learn.microsoft.com/en-us/linkedin/marketing/community-management/members/post-statistics

## R8. Google Business and X

**Google Business**: local posts have no per-post engagement API, and v1 skipped them too.
They are not advertised.

**X**: unchanged (`public_metrics`). Impressions keep their current meaning.

## R9. Refresh cadence

**Decision**: The next run time is based on how old the post is. The publish date comes from
`ImportedPost.PublishedAt`, looked up when the schedule is queued.

| Post age | Interval |
| --- | --- |
| Under 48 hours | 60 minutes |
| 48 hours to 30 days | 360 minutes |
| 30 to 90 days | 1440 minutes |
| Over 90 days | Schedule retired |

New `WorkerOptions` settings (environment variables `Workers__...`):

- `PostAnalyticsFreshHours` (48)
- `PostAnalyticsFreshMinutes` (60)
- `PostAnalyticsActiveDays` (30)
- `PostAnalyticsMinutes` (existing, 360)
- `PostAnalyticsSettledMinutes` (1440)
- `PostAnalyticsMaxAgeDays` (90)

`PostAnalyticsRecentPosts` (100) still caps how many posts are discovered per account.

**Load estimate**: an account posting once a day makes about 2×24 + 28×4 + 60×1 ≈ 220 calls
per day. That is far below the TikTok, Meta and LinkedIn limits. It is significant for the
shared YouTube quota, so the YouTube rollout must check the quota first.

**Alternative considered**: a flat 6-hour interval, the same as v1. Rejected: SC-002 needs
first numbers within 2 hours.

## R10. One job per post (no batching for now)

**Decision**: Keep one worker job per post. TikTok (20 IDs), YouTube (50) and LinkedIn
(lists) could batch, but batching would mean a multi-post job type and a new snapshot fan-out
path.

**Rationale**: this reuses the existing schedule/lease/retry model unchanged, and call
volumes (R9) fit inside provider limits. Batching is recorded as a follow-up for when YouTube
quota becomes the limit.

## R11. Lifecycle: deleted posts, missing consent, flag off

- **Deleted post**: the adapter throws `SocialProviderException(post_not_found, 404)`.
  `WorkerFailureActions.For("Failed", "post_not_found")` returns `"None"`, and the schedule is
  retired (paused, no action required, not counted as needing attention). Snapshots remain.
- **Missing consent**: `HasOperationScopes(PostAnalytics, grantedScopes)` false leads to the
  existing `analytics_consent_required`, Reconnect action. No provider call is made.
  **Verify in code during implementation**: that a reconnect resumes paused PostAnalytics
  schedules the same way it resumes AccountAnalytics.
- **Flag off**: the adapter's `OperationsFor` leaves out `PostAnalytics`, so discovery
  creates no schedules. Existing schedules pause with `operation_not_supported` on their next
  queue. Snapshots stay readable.
- **TikTok not public yet**: the result is "unavailable" with the reason `not_public_yet`.
  The job succeeds with null metrics, so the schedule stays.

## R12. Per-provider rollout flag

**Decision**: Add `PostAnalyticsEnabled` (default `false`) to each adapter's options:

- `Providers__Instagram__PostAnalyticsEnabled`
- `Providers__Facebook__PostAnalyticsEnabled`
- `Providers__TikTok__PostAnalyticsEnabled`
- `Providers__Google__YouTubePostAnalyticsEnabled`
- `Providers__LinkedIn__PostAnalyticsEnabled`

`OperationsFor` includes `PostAnalytics` only when the flag is on. X keeps current behaviour.
The new variables are added to the `ecsDeploy` explicit allowlist and to
`tools/connector/test_deploy.py`.

**Rationale**: `SocialEnabled` would also switch off publishing. The publishing rollout already
uses `AllowPublishing` per provider in the same way.

## R13. How the backend learns which platforms support post metrics

**Decision**: The backend calls the existing connector `GET /connector/v1/providers` through
`ConnectorProfileClient` and caches the result for 5 minutes. A profile supports post metrics
when its provider's `capabilities[]` entry for the profile's Capability lists `PostAnalytics`
in `dataOperations`. This uses the `Provider` and `Capability` columns that `profile_accounts`
already has.

**Alternative considered**: add a support column to the `profile_accounts` view. Rejected:
the flags are connector configuration, not database state, so a view cannot see them.

## R14. Storing richer metrics

**Decision**: Add nullable columns to `analytics_snapshots` in a new additive migration:

- `Views`, `Reach`, `Saves`, `TotalReactions` and `VideosAddedToPlaylists` (bigint);
- `ReactionsJson` (text): a normalized `[{type, count}]` list, never the upstream payload.

`CREATE OR REPLACE VIEW connector.metrics` appends the same columns at the end. PostgreSQL
allows appended columns, so existing readers keep working.

Views and Impressions stay separate (account-analytics doc: "Views and reach are not relabeled
as impressions"). The backend shows `Views ?? Impressions` in its single views/impressions
field.

**Alternative considered**: a single `PostMetricsJson` column. Rejected: scalar columns keep
the dashboard sums typed and need no JSON parsing in backend queries.
