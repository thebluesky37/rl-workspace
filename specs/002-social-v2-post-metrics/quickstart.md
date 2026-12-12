# Quickstart: validate Social v2 post engagement metrics

These steps check that the feature works from start to finish without touching real customer
content. Tests use provider fakes and disposable localhost databases only (workspace
Principle V). Never publish or revoke real posts.

## Prerequisites

- Each repository is on branch `002-social-v2-post-metrics`, created from `origin/staging`.
- A disposable connector PostgreSQL:
  `docker compose -f /Users/thanhnguyen/rl-social-connector/tools/RL.Connector.Spike/compose.yml up -d postgres`,
  with `CONNECTOR_TEST_POSTGRES` set.

## 1. Connector automated checks

```bash
cd /Users/thanhnguyen/rl-social-connector
dotnet test RL.Connector.slnx --configuration Release
dotnet format RL.Connector.slnx --verify-no-changes
python3 -m unittest discover -s tools/connector -p 'test_*.py'
```

Expected new coverage:

| Scenario | Expected |
| --- | --- |
| Each adapter (Instagram, Facebook post, Facebook video, TikTok, YouTube, LinkedIn pages) with a fake HTTP handler returning documented sample payloads | The snapshot holds the mapped values from [data-model.md](data-model.md). Missing metrics are null, not 0. |
| Instagram album media | Insights are skipped, and `like_count`/`comments_count` are used |
| TikTok native ID is a `publish_id` and the status has no public ID | The job succeeds with null metrics and the reason `not_public_yet`. The schedule stays active. |
| Provider says not found (TikTok ID absent, YouTube empty `items`, Graph not-found) | Job fails with `post_not_found`. The schedule is retired with RequiredAction `None`. The next scan makes no provider call. |
| Grant without the needed scope (TikTok without `video.list`) | No HTTP call. The result is `analytics_consent_required` with a Reconnect action. |
| Provider flag off | `GET /connector/v1/providers` leaves out `PostAnalytics` for that capability. Discovery creates no schedule. |
| Post ages of 1 hour, 3 days, 40 days and 100 days | Next run in 60, 360 and 1440 minutes; the 100-day post's schedule is retired |
| Migration on the disposable database | The new `analytics_snapshots` columns exist. `connector.metrics` has the old columns in the same order, followed by the new ones. |
| `ecsDeploy` allowlist test | The five `...PostAnalyticsEnabled` variables are forwarded. Other variables are not. |

## 2. Backend automated checks

```bash
cd /Users/thanhnguyen/rocket-level-backend
dotnet test RL.Social.Test
dotnet test RL.Agents.Test
dotnet test RL.Auth.Test
```

Expected new coverage:

- `ConnectorMetricRow` maps `Views`, `Reach`, `Saves`, `TotalReactions`,
  `VideosAddedToPlaylists` and `Reactions` (see `SocialConnectorReadMappingTests`).
- The content response maps `impressionsCount = Views ?? Impressions`,
  `totalReactions = TotalReactions ?? Likes` and `saved = Saves`.
- With a stubbed catalog where Instagram advertises `PostAnalytics` and GBP does not, a
  metrics refresh with X, Instagram and GBP connected queues commands for X and Instagram
  only, and `unsupportedPlatforms = ["google_business_profile"]`.
- When the catalog call fails, the refresh falls back to X only and records the failure in
  the Dev Console.
- Dashboard post rows include `totalReactions` and `saves`. `engagement` is unchanged.

## 3. Frontend checks

```bash
cd /Users/thanhnguyen/rocket-level-frontend
yarn typecheck && yarn test:social-v2 && yarn build && yarn format:check
```

Expected: the top-posts mapper uses `totalReactions` when it is present and falls back to
`likes`.

## 4. Staging smoke test (per provider, after its flag is enabled)

Use only an internal test client and accounts the team owns.

1. Turn on `Providers__<Name>__PostAnalyticsEnabled=true` on the connector API and worker.
   Check that `GET /connector/v1/providers` lists `PostAnalytics` for the capability.
2. Publish a test post from the v2 editor to the test account.
3. Within 2 hours (SC-002), open the content. Metrics show `available` with a `collectedAt`
   timestamp.
4. Compare the numbers with the platform's own UI. They should match within the platform's
   reporting delay (SC-003).
5. Delete the post on the platform. After the next run, the schedule is retired (worker log
   `Social schedule evaluated ... ErrorCode=post_not_found`), and the last numbers are still
   visible.
6. Work through the **Verify live** items in [research.md](research.md) for that provider and
   record the outcome in the provider doc.

## Rollout

Enable the providers one at a time, in this order: Instagram, Facebook, TikTok (after
customers reconnect), YouTube (after the quota check), then LinkedIn pages. Watch worker logs
for `rate_limited` and paused schedules for 48 hours before enabling the next one.
