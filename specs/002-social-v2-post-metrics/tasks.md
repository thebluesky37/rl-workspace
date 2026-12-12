---

description: "Task list for Social v2 post engagement metrics"
---

# Tasks: Social v2 Post Engagement Metrics

**Input**: Design documents from `/specs/002-social-v2-post-metrics/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/](contracts/), [quickstart.md](quickstart.md)

**Tests**: The spec does not ask for TDD. Test tasks are still included because the workspace
constitution (Principle V) and the connector constitution (VII) require tests for every changed
behaviour, and [quickstart.md](quickstart.md) lists the expected coverage. Inside each story,
write the test tasks before the implementation tasks.

**Organization**: Tasks are grouped by user story. Shared schema, read mapping and cadence work
is in the Foundational phase.

## Format: `[ID] [P?] [Story] [repo] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1–US5)
- **[repo]**: `[connector]`, `[backend]` or `[frontend]`. A task changes exactly one repository.
- Every file path is absolute.

## Cross-Repository Rules

- The connector (producer) lands before the backend, and the backend before the frontend
  (plan Deploy Order).
- Each repository's work ends with a verification task that runs its tests and formatters.
- API changes update OpenAPI metadata and docs in the same repository.
- There is no backend EF migration in this feature. The only migration is in the connector.
- No task commits or pushes. Commits happen only when the user asks.
- Never publish or revoke real social content. Adapter tests use fake HTTP handlers.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create the feature branches.

- [X] T001 [connector] Ask the user how to handle the uncommitted `AGENTS.md` and `specs/` changes in /Users/thanhnguyen/rl-social-connector. Then `git fetch origin` and create branch `002-social-v2-post-metrics` from `origin/staging`, after checking that no branch with that name exists.
- [X] T002 [P] [backend] In /Users/thanhnguyen/rocket-level-backend, `git fetch origin` and create branch `002-social-v2-post-metrics` from `origin/staging`, after checking that no branch with that name exists and that the working tree is clean.
- [X] T003 [P] [frontend] In /Users/thanhnguyen/rocket-level-frontend, `git fetch origin` and create branch `002-social-v2-post-metrics` from `origin/staging`, after checking that no branch with that name exists and that the working tree is clean.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Store and expose the richer post metrics, refresh posts by age, and add the
per-provider flags. All stories depend on this phase.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

### Connector: domain, storage and read view (contract producer)

- [X] T004 [P] [connector] Create `ReactionCount` with `Type` (string; allowed values like, love, haha, wow, sorry, anger) and `Count` (long), with braces on their own lines, in /Users/thanhnguyen/rl-social-connector/RL.Connector.Domain/ReactionCount.cs.
- [X] T005 [P] [connector] Add nullable `Views`, `Reach`, `Saves`, `TotalReactions`, `VideosAddedToPlaylists` (long?), `ReactionsJson` (string?) and `UnavailableReason` (string?) to /Users/thanhnguyen/rl-social-connector/RL.Connector.Domain/AnalyticsSnapshot.cs, following the existing property style.
- [X] T006 [P] [connector] Extend `SocialDataResult` in /Users/thanhnguyen/rl-social-connector/RL.Connector.Domain/Providers/ISocialDataProvider.cs:
  - add `Views`, `Reach`, `Saves`, `TotalReactions` and `VideosAddedToPlaylists` (long?);
  - add `Reactions` (`IReadOnlyList<ReactionCount>`, default empty);
  - add `UnavailableReason` (string?; used for `not_public_yet`).
- [X] T007 [connector] Add the additive migration `AddPostMetricFields` under /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Migrations/:
  - **Up**: add the seven nullable `analytics_snapshots` columns from T005 (`UnavailableReason` is not added to the view). Then `CREATE OR REPLACE VIEW connector.metrics` with every column from `20261203043031_ExtendAnalyticsReadContract.cs` in the same order, followed by `"Views"`, `"Reach"`, `"Saves"`, `"TotalReactions"`, `"VideosAddedToPlaylists"` and `COALESCE(a."ReactionsJson", '[]') AS "Reactions"`.
  - **Down**: restore the previous view definition and then drop the columns.
  - Update `ConnectorDbContextModelSnapshot.cs`.
  - Do not edit released migrations. Ask the user before running `dotnet ef migrations add`. (Depends on T005.)
- [X] T008 [connector] In `SaveResultAsync` in /Users/thanhnguyen/rl-social-connector/RL.Connector/Services/Impl/SocialJobProcessor.cs:
  - copy the new `SocialDataResult` fields, including `UnavailableReason`, into the `AnalyticsSnapshot`;
  - serialize `Reactions` to `ReactionsJson` only when it is non-empty;
  - before saving, reject unknown or duplicate reaction types with `SocialProviderException(ProviderErrorCodes.InvalidProviderResponse)`.

  (Depends on T004–T006.)
- [X] T009 [connector] In /Users/thanhnguyen/rl-social-connector/RL.Connector/ViewModels/PostMetricsViewModel.cs, add `Saves` (long?). Then fill the fields in `PostsAsync` in /Users/thanhnguyen/rl-social-connector/RL.Connector/Services/Impl/SocialAnalyticsService.cs:
  - set `Views`, `UniqueReach`, `TotalReactions`, `VideosAddedToPlaylists` and `Saves` from the snapshot;
  - set `Reactions` from `ReactionsJson`;
  - give each one an availability entry instead of the hardcoded unavailable entries;
  - when the snapshot has an `UnavailableReason`, use it as the `UnavailableReason` of every metric that is missing.

  (Depends on T005.)
- [X] T010 [P] [connector] Extend /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/BackendReadViewsTests.cs and /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/AnalyticsReadContractTests.cs. On the disposable PostgreSQL database, check that:
  - `connector.metrics` keeps the old columns in their old order and appends the new ones;
  - `Reactions` is `[]` for old rows;
  - zero stays zero and missing values stay null.

  (Depends on T007.)

### Connector: age-based refresh

- [X] T011 [connector] Add `PostAnalyticsFreshHours` (48), `PostAnalyticsFreshMinutes` (60), `PostAnalyticsActiveDays` (30), `PostAnalyticsSettledMinutes` (1440) and `PostAnalyticsMaxAgeDays` (90) to /Users/thanhnguyen/rl-social-connector/RL.Connector/Configuration/WorkerOptions.cs.
  - Extend `Validate()` with the ranges in data-model.md.
  - Add `PostAnalyticsIntervalMinutes(TimeSpan postAge)`, which returns null when the post is past `PostAnalyticsMaxAgeDays`.
- [X] T012 [connector] Add the named method `FindAsync(string clientId, Guid accountId, string nativePostId, CancellationToken ct)`, using LINQ only:
  - interface in /Users/thanhnguyen/rl-social-connector/RL.Connector.Domain/Persistence/IImportedSocialPostRepository.cs;
  - implementation in /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Repositories/ImportedSocialPostRepository.cs.
- [X] T013 [connector] In `QueueDueAsync` in /Users/thanhnguyen/rl-social-connector/RL.Connector/Services/Impl/WorkerScheduleService.cs, handle `PostAnalytics` schedules by post age:
  - Look up the post with T012.
  - If it is older than `PostAnalyticsMaxAgeDays`, call `Retire(schedule)` and log through the existing "schedule retired" structured log.
  - Otherwise set `NextRunAt` with `NextDue` and the age-based interval. When the post row is missing, use `PostAnalyticsMinutes`.

  (Depends on T011, T012.)
- [X] T014 [P] [connector] Add cases to /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/WorkerScheduleTests.cs for posts aged 1 hour, 3 days, 40 days and 100 days. Expect next runs at +60, +360 and +1440 minutes, and the 100-day schedule retired with no job created. Add `WorkerOptions.Validate` cases for out-of-range values. (Depends on T013.)

### Connector: per-provider flags and deploy allowlist

- [X] T015 [P] [connector] Add `PostAnalyticsEnabled` (bool, default false) to /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Instagram/InstagramOptions.cs.
- [X] T016 [P] [connector] Add `PostAnalyticsEnabled` (bool, default false) to /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Facebook/FacebookOptions.cs.
- [X] T017 [P] [connector] Add `PostAnalyticsEnabled` (bool, default false) to /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/TikTok/TikTokOptions.cs.
- [X] T018 [P] [connector] Add `YouTubePostAnalyticsEnabled` (bool, default false) to the Google options class that holds `YouTubeEnabled` in /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Google/GoogleOAuthClient.cs.
- [X] T019 [P] [connector] Add `PostAnalyticsEnabled` (bool, default false) to /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/LinkedIn/LinkedInOptions.cs.
- [X] T020 [connector] Add these names to the explicit allowlist in /Users/thanhnguyen/rl-social-connector/ecsDeploy. Do not forward any other variables.
  - `Providers__Instagram__PostAnalyticsEnabled`
  - `Providers__Facebook__PostAnalyticsEnabled`
  - `Providers__TikTok__PostAnalyticsEnabled`
  - `Providers__Google__YouTubePostAnalyticsEnabled`
  - `Providers__LinkedIn__PostAnalyticsEnabled`
  - `Workers__PostAnalyticsFreshHours`
  - `Workers__PostAnalyticsFreshMinutes`
  - `Workers__PostAnalyticsActiveDays`
  - `Workers__PostAnalyticsSettledMinutes`
  - `Workers__PostAnalyticsMaxAgeDays`
- [X] T021 [connector] Add allowlist tests for the T020 names to /Users/thanhnguyen/rl-social-connector/tools/connector/test_deploy.py. (Depends on T020.)
- [X] T022 [connector] Document every T020 variable (default, validation, API and worker parity) in /Users/thanhnguyen/rl-social-connector/ENVIRONMENT.md.
- [X] T023 [connector] Verify the connector: run `dotnet test RL.Connector.slnx --configuration Release`, `dotnet format RL.Connector.slnx --verify-no-changes` and `python3 -m unittest discover -s tools/connector -p 'test_*.py'` in /Users/thanhnguyen/rl-social-connector. With every flag off, X post metrics must behave as before.

### Backend: read mapping (contract consumer)

- [X] T024 [backend] In /Users/thanhnguyen/rocket-level-backend/RL.DB/ConnectorRead/ConnectorReadModels.cs:
  - add `Views`, `Reach`, `Saves`, `TotalReactions` and `VideosAddedToPlaylists` (long?) and `Reactions` (`IReadOnlyList<ConnectorReactionCount>`) to `ConnectorMetricRow`;
  - add the named class `ConnectorReactionCount` (Type, Count).
- [X] T025 [backend] In /Users/thanhnguyen/rocket-level-backend/RL.DB/ConnectorRead/SocialConnectorReadDbContext.cs, map the `Reactions` text column to `ConnectorReactionCount` with a JSON value converter, the same way `Series` is mapped. (Depends on T024.)
- [X] T026 [backend] Change the post metric mapping in `SocialV2ContentService` in /Users/thanhnguyen/rocket-level-backend/RL.Social/Services/V2/SocialV2ContentService.cs (near line 184):
  - `ImpressionsCount = metric?.Views ?? metric?.Impressions`
  - `TotalReactions = metric?.TotalReactions ?? metric?.Likes`
  - `Saved` from `metric?.Saves`: widen `SocialPlatformContentModel.Saved` to `long?` if needed and keep the JSON name.

  Keep the v1 legacy branch unchanged. (Depends on T024.)
- [X] T027 [backend] In /Users/thanhnguyen/rocket-level-backend/RL.DB/ConnectorRead/SocialV2AnalyticsQuery.cs:
  - add `TotalReactions` and `Saves` to `SocialPostMetrics`;
  - fill `Views` with `Views ?? Impressions` in `PostReport`;
  - keep `Engagement` as Likes + Comments + Shares.

  (Depends on T024.)
- [X] T028 [P] [backend] Extend /Users/thanhnguyen/rocket-level-backend/RL.Agents.Test/Services/SocialConnectorReadMappingTests.cs so it expects the new metrics view columns and the `Reactions` conversion. (Depends on T025.)
- [X] T029 [P] [backend] Add mapping cases to /Users/thanhnguyen/rocket-level-backend/RL.Social.Test/ConnectorAnalyticsMappingTests.cs and /Users/thanhnguyen/rocket-level-backend/RL.Social.Test/SocialV2DashboardContractTests.cs:
  - `impressionsCount = Views ?? Impressions`;
  - `totalReactions = TotalReactions ?? Likes`;
  - `saved = Saves`;
  - dashboard rows include `totalReactions` and `saves`, and engagement is unchanged.

  (Depends on T026, T027.)
- [X] T030 [backend] Verify the backend: run `dotnet test RL.Social.Test`, `dotnet test RL.Agents.Test` and `dotnet test RL.Auth.Test` in /Users/thanhnguyen/rocket-level-backend.

### Frontend: mapper (consumer)

- [X] T031 [frontend] In the top-posts mapper in /Users/thanhnguyen/rocket-level-frontend/src/features/social-v2/apis/v2-mappers.ts, map `totalReactions: post.totalReactions ?? post.likes ?? 0`.
- [X] T032 [frontend] Add a case to /Users/thanhnguyen/rocket-level-frontend/tests/social-v2.test.cjs: `totalReactions` is used when present, and the mapper falls back to `likes`. Then run `yarn typecheck && yarn test:social-v2 && yarn build && yarn format:check` in /Users/thanhnguyen/rocket-level-frontend. (Depends on T031.)

**Checkpoint**: The richer snapshot fields flow from the connector view through the backend to
the frontend, and age-based refresh is active. X behaves as before, and all new flags are off.

---

## Phase 3: User Story 1 - See engagement on Instagram and Facebook posts (Priority: P1) 🎯 MVP

**Goal**: Instagram business and Facebook page posts show likes, comments, shares, views and
saves (Instagram), plus reaction totals and breakdown (Facebook).

**Independent Test**: Turn on `Providers__Instagram__PostAnalyticsEnabled` and
`Providers__Facebook__PostAnalyticsEnabled` against fake HTTP handlers. Publish a post to each,
run one collection, and confirm that the connector post query and the backend content details
show the mapped values instead of "unavailable".

### Tests for User Story 1

- [X] T033 [P] [US1] [connector] Add PostAnalytics cases to /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/InstagramProviderTests.cs:
  - feed or reel insights payload maps views, reach, likes, comments, shares, saved and total reactions;
  - album media falls back to `like_count`/`comments_count`;
  - an empty metric data set gives null, not 0;
  - not-found media gives `post_not_found`;
  - no `PostAnalytics` in `OperationsFor` when the flag is off;
  - the request never asks for `impressions`;
  - no token or body appears in logs (use `CapturingLogger`).
- [X] T034 [P] [US1] [connector] Add PostAnalytics cases to /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/FacebookProviderTests.cs:
  - a feed post maps shares, the reactions total, the comments total (`filter(stream)`), `post_media_view` to views, `post_total_media_view_unique` to reach, and `post_reactions_by_type_total` to the reaction breakdown (like/love/wow/haha/sorry/anger);
  - a video ID (`metadata.type = video`) reads the video node;
  - the Page token is never persisted or logged;
  - throttling codes 80001, 32, 4, 17 and 613 map to `rate_limited` with a retry-after;
  - `post_impressions*` is never requested.

### Implementation for User Story 1

- [X] T035 [P] [US1] [connector] Create the named response DTOs (classes, no generated `ToString` that prints values) in /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Instagram/InstagramMediaInsightsResponse.cs and /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Instagram/InstagramMediaCountsResponse.cs.
- [X] T036 [US1] [connector] Implement `PostAnalytics` in /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Instagram/InstagramSocialProvider.Data.cs:
  - Add the operation to `OperationsFor("business")` only when `PostAnalyticsEnabled`.
  - `HasOperationScopes` requires `instagram_business_manage_insights`.
  - Call `GET {graph}/{media-id}/insights?metric=views,reach,likes,comments,shares,saved,total_interactions`. For album media, fall back to `?fields=like_count,comments_count`.
  - Map the fields per research.md R3.
  - Map the Graph not-found error to `SocialProviderException(ConnectorErrorCodes.PostNotFound, 404)`.

  (Depends on T015, T035.)
- [X] T037 [P] [US1] [connector] Create the named DTOs in /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Facebook/FacebookPostMetricsResponse.cs, /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Facebook/FacebookPostInsightsResponse.cs and /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Facebook/FacebookObjectMetadataResponse.cs.
- [X] T038 [US1] [connector] Implement `PostAnalytics` in /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Facebook/FacebookSocialProvider.Data.cs:
  - Add the operation to `OperationsFor("pages")` only when `PostAnalyticsEnabled`.
  - `HasOperationScopes` requires `pages_read_engagement` and `read_insights`.
  - Get a Page token with the existing `PageAccessTokenAsync` and keep it in memory only.
  - Check the object type with `?metadata=1&fields=id`.
  - Post fields: `shares,reactions.summary(total_count).limit(0),comments.summary(total_count).filter(stream).limit(0)`.
  - Insights: `post_media_view,post_total_media_view_unique,post_reactions_by_type_total`. Set `Likes` from the `like` entry of the breakdown.
  - For a video, read the video node's reaction/comment summaries. Leave views null until the metric name is verified (research.md R4).
  - Map throttling codes per R4, and not-found to `post_not_found`.

  (Depends on T016, T037.)
- [X] T039 [US1] [connector] Update /Users/thanhnguyen/rl-social-connector/docs/instagram-provider.md and /Users/thanhnguyen/rl-social-connector/docs/facebook-provider.md. Replace "Post analytics remains unsupported" with the implemented metrics, scopes, the flag name, limits (48-hour lag, 2-year retention, albums, hidden counts, video views gap) and the official source URLs from research.md.
- [X] T040 [US1] [connector] Run the connector verification commands from T023 in /Users/thanhnguyen/rl-social-connector.

**Checkpoint**: Instagram and Facebook post metrics work end to end behind their flags.

---

## Phase 4: User Story 2 - Refresh metrics on demand for every supported platform (Priority: P1)

**Goal**: The backend metrics refresh queues collection for every connected profile whose
connection advertises `PostAnalytics`, and lists only the others as unsupported.

**Independent Test**: With a stubbed catalog where Instagram advertises `PostAnalytics` and GBP
does not, and with X, Instagram and GBP connected, `Collect` queues `CollectPostMetrics` for the
X and Instagram posts only, and `unsupportedPlatforms = ["google_business_profile"]`.

### Tests for User Story 2

- [X] T041 [P] [US2] [connector] Add a test to /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/ProviderTests.cs: `GET /connector/v1/providers` lists `PostAnalytics` in the capability's `dataOperations`, and its required scopes in `analyticsScopes`, only when the provider flag is on and the adapter implements it. It is never listed for `linkedin/profile` or `google/gbp`.
- [X] T042 [P] [US2] [backend] Add refresh tests to /Users/thanhnguyen/rocket-level-backend/RL.Social.Test/SocialV2Tests.cs, or a new `SocialV2MetricsRefreshTests.cs` in the same folder:
  - queues commands only for profiles whose catalog capability advertises `PostAnalytics`;
  - an idempotent repeat of the same request key creates no duplicate commands;
  - when the catalog call fails, only X is refreshed and the error goes through Dev Console capture.

### Implementation for User Story 2

- [X] T043 [US2] [connector] Update the `[EndpointDescription]` texts that say "PostAnalytics and ImportPosts remain X-only" in /Users/thanhnguyen/rl-social-connector/RL.Connector/Controllers/V1/SyncRunsController.cs, and the post-analytics section in /Users/thanhnguyen/rl-social-connector/docs/workers.md. Describe support per capability behind the flags. Change nothing about ImportPosts.
- [X] T044 [P] [US2] [backend] Create the named models `ConnectorProviderCatalogModel` and `ConnectorProviderCapabilityModel` (provider ID, capability ID, `DataOperations`, `AnalyticsScopes`) in /Users/thanhnguyen/rocket-level-backend/RL.Social/Services/V2/ConnectorProviderCatalogModel.cs.
- [X] T045 [US2] [backend] Add `GetProviderCatalogAsync(CancellationToken ct)` to /Users/thanhnguyen/rocket-level-backend/RL.Social/Services/V2/ConnectorProfileClient.cs:
  - call `GET /connector/v1/providers` through the existing `IServiceHttpClient`;
  - cache the result in `IMemoryCache` for 5 minutes;
  - on failure, log with `_logger.LogError(ex, "Connector provider catalog read failed {ClientId}", clientId)` and return null;
  - never log bodies or tokens.

  (Depends on T044.)
- [X] T046 [US2] [backend] Replace the hardcoded `x.Platform == "x"` filter in `Collect` in /Users/thanhnguyen/rocket-level-backend/RL.Social/Controllers/V2/ContentController.cs (near line 131):
  - a profile qualifies when its `(Provider, Capability)` from `profile_accounts` lists `PostAnalytics` in the catalog, with only X qualifying when the catalog is null;
  - `unsupportedPlatforms` lists the connected platforms that do not qualify;
  - keep the 150-post limit and the idempotency key format.

  (Depends on T045.)
- [X] T047 [US2] [backend] Update the metrics-refresh notes in /Users/thanhnguyen/rocket-level-backend/RL.Social/SocialV2Dashboard.md and /Users/thanhnguyen/rocket-level-backend/RL.Social/SocialV2Publishing.md: catalog-driven platforms, the new post metric fields and the `Views ?? Impressions` display rule.
- [X] T048 [US2] [backend] Run `dotnet test RL.Social.Test` in /Users/thanhnguyen/rocket-level-backend. Connector changes from T041 and T043 are verified by T054 and T074.

**Checkpoint**: Manual refresh works for every platform whose flag is on.

---

## Phase 5: User Story 3 - Reconnect prompt when post metrics need more consent (Priority: P2)

**Goal**: A connection without the permission post metrics need gets a clear reconnect reason,
the provider is not called, publishing is unaffected, and collection resumes after reconnect.

**Independent Test**: Use an Instagram connection without `instagram_business_manage_insights`
(and later a TikTok connection without `video.list`). The scheduled run makes no HTTP call, the
schedule pauses with `analytics_consent_required`/Reconnect, and the post query shows the
reconnect reason. Publishing still succeeds. After a reconnect with the scope, the next run
collects metrics.

### Tests for User Story 3

- [X] T049 [P] [US3] [connector] Add a test to /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/WorkerScheduleTests.cs: a PostAnalytics schedule whose grant lacks the scope pauses with `analytics_consent_required`/`Reconnect`, the fake provider records zero calls, and a reconnect that grants the scope makes the schedule run again.
- [X] T050 [P] [US3] [connector] Add a test to /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/PublishScopeTests.cs: publishing still succeeds for a connection without post-metrics scopes.

### Implementation for User Story 3

- [X] T051 [US3] [connector] Check whether reconnecting resumes paused `PostAnalytics` schedules the same way it resumes `AccountAnalytics`. Find the resume path in /Users/thanhnguyen/rl-social-connector/RL.Connector/Services/Impl/ (search for `RequiredAction` resets on reconnect). If `PostAnalytics` is not covered, extend that path so it resumes schedules paused with `analytics_consent_required` for the reconnected account.
- [X] T052 [US3] [connector] In `PostsAsync` in /Users/thanhnguyen/rl-social-connector/RL.Connector/Services/Impl/SocialAnalyticsService.cs, return a per-item `SocialOperationErrorViewModel` with `analytics_consent_required` and `RequiresReconnect = true` when the connection lacks post-metrics scopes. Keep any existing snapshot readable, and update the matching OpenAPI description.
- [X] T053 [US3] [connector] Document the reconnect behaviour for post metrics (which providers need new scopes: TikTok `video.list`, YouTube `yt-analytics.readonly` for shares and playlist additions) in /Users/thanhnguyen/rl-social-connector/docs/account-analytics.md, and replace its sentence "post analytics/import remain X-only".
- [X] T054 [US3] [connector] Run the connector verification commands from T023 in /Users/thanhnguyen/rl-social-connector.

**Checkpoint**: Missing consent is shown to customers and recovers after reconnect.

---

## Phase 6: User Story 4 - TikTok, YouTube and LinkedIn page metrics (Priority: P2)

**Goal**: TikTok, YouTube and LinkedIn company page posts show engagement. LinkedIn personal
profiles and GBP stay unsupported.

**Independent Test**: For each provider separately, turn on its flag with a fake HTTP handler,
publish a test post, run one collection, and confirm the mapped values. Check that
`linkedin/profile` and `google/gbp` never advertise `PostAnalytics`.

### Tests for User Story 4

- [X] T055 [P] [US4] [connector] Add PostAnalytics cases to /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/TikTokProviderTests.cs:
  - video query maps `like_count`, `comment_count`, `share_count` and `view_count`;
  - an ID absent from `data.videos` gives `post_not_found`;
  - a non-numeric `publish_id` calls status fetch first; when `publicaly_available_post_id` is present, the query uses it, but the snapshot keeps the stored `NativePostId`; without it, the result is null metrics with `UnavailableReason = not_public_yet`;
  - HTTP 429 gives `rate_limited`;
  - without `video.list`, `analytics_consent_required` and no call.
- [X] T056 [P] [US4] [connector] Add PostAnalytics cases to /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/YouTubeProviderTests.cs:
  - `videos.list?part=statistics` string counts are parsed, and missing counts are null;
  - empty `items` gives `post_not_found`;
  - with `yt-analytics.readonly`, `reports.query` fills shares and `videosAddedToPlaylists`;
  - without it, core counts are still stored and those two are reported as reconnect required.
- [X] T057 [P] [US4] [connector] Add PostAnalytics cases to /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/LinkedInProviderTests.cs:
  - `urn:li:share` uses `shares=List(...)`, and `urn:li:ugcPost` uses `ugcPosts=List(...)`;
  - `totalShareStatistics` maps likes, comments, shares, impressions, reach and total reactions;
  - an omitted element gives zeros;
  - a negative `likeCount` is stored as returned;
  - the configured `Linkedin-Version` header is sent;
  - `profile` never advertises PostAnalytics.

### Implementation for User Story 4

- [X] T058 [P] [US4] [connector] Create the named DTOs /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/TikTok/TikTokVideoQueryResponse.cs and /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/TikTok/TikTokVideoQueryRequest.cs.
- [X] T059 [US4] [connector] Implement TikTok `PostAnalytics`:
  - In /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/TikTok/TikTokSocialProvider.Data.cs:
    - add the operation to `OperationsFor("profile")` when `PostAnalyticsEnabled`;
    - `AnalyticsScopes` adds `video.list`, and `HasOperationScopes(PostAnalytics)` requires it;
    - use `POST /v2/video/query/?fields=id,like_count,comment_count,share_count,view_count` with one ID;
    - for a non-numeric native ID, resolve it first through `/v2/post/publish/status/fetch/` per research.md R5.
  - In /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/TikTok/TikTokSocialProvider.cs, add `video.list` to `ConsentScopes` when the flag is on.

  (Depends on T017, T058.)
- [X] T060 [P] [US4] [connector] Create the named DTOs /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Google/YouTubeVideoStatisticsResponse.cs and /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Google/YouTubeAnalyticsReportResponse.cs.
- [X] T061 [US4] [connector] Implement YouTube `PostAnalytics`:
  - In /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Google/GoogleSocialProvider.Data.cs, `OperationsFor("youtube")` adds `PostAnalytics` when `YouTubeEnabled && YouTubePostAnalyticsEnabled`.
  - In /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Google/YouTubeClient.cs, add:
    - the statistics call (`videos.list`, `part=statistics`, existing `youtube.readonly` scope);
    - the optional analytics call (`youtubeanalytics.googleapis.com/v2/reports`, `ids=channel==MINE`, `metrics=shares,videosAddedToPlaylists`, `dimensions=video`, `filters=video=={id}`), made only when the grant has the analytics scope.
  - Add the `yt-analytics.readonly` scope constant in /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/Google/GoogleRequests.cs, and add it to YouTube consent when the flag is on.

  (Depends on T018, T060.)
- [X] T062 [P] [US4] [connector] Create the named DTO /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/LinkedIn/LinkedInShareStatisticsResponse.cs (elements, `totalShareStatistics`).
- [X] T063 [US4] [connector] Implement LinkedIn pages `PostAnalytics` in /Users/thanhnguyen/rl-social-connector/RL.Connector.Infrastructure/Providers/LinkedIn/LinkedInSocialProvider.Data.cs:
  - `OperationsFor("pages")` adds it when `PostAnalyticsEnabled`, never for `profile`;
  - `HasOperationScopes` requires `rw_organization_admin`;
  - `GET /rest/organizationalEntityShareStatistics?q=organizationalEntity&organizationalEntity=...` with `shares=List(...)` or `ugcPosts=List(...)`, depending on the URN type;
  - map the fields per research.md R7.

  (Depends on T019, T062.)
- [X] T064 [US4] [connector] Update /Users/thanhnguyen/rl-social-connector/docs/tiktok-provider.md, /Users/thanhnguyen/rl-social-connector/docs/youtube-provider.md and /Users/thanhnguyen/rl-social-connector/docs/linkedin-provider.md with the implemented metrics, scopes, flags, limits and official sources from research.md:
  - TikTok: the `publish_id` and `not_public_yet` behaviour and the 600 requests per minute limit.
  - YouTube: the shared 10,000 units per day quota and the optional analytics scope.
  - LinkedIn: 12 months of organic data only, no reaction breakdown, and personal profile unsupported.
- [X] T065 [US4] [connector] Run the connector verification commands from T023 in /Users/thanhnguyen/rl-social-connector.

**Checkpoint**: All five platforms collect metrics behind their own flags.

---

## Phase 7: User Story 5 - Stop collecting for deleted posts (Priority: P3)

**Goal**: A post the provider reports as not found is collected at most once more. Its schedule
is retired without needing attention, and its last snapshot stays readable. Temporary errors
keep retrying.

**Independent Test**: A fake provider answers `post_not_found` for one post. Over two scan
cycles the provider is called once, the schedule is paused with `ErrorCode=post_not_found` and
`RequiredAction=None`, and the post query still returns the last snapshot.

### Tests for User Story 5

- [X] T066 [P] [US5] [connector] Add tests to /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/WorkerScheduleTests.cs:
  - `post_not_found` retires the schedule with no further provider calls, and the schedule does not count as needing attention;
  - a `rate_limited` or 5xx failure keeps the schedule and retries with back-off;
  - the last snapshot is still returned by `PostsAsync`.

### Implementation for User Story 5

- [X] T067 [US5] [connector] In /Users/thanhnguyen/rl-social-connector/RL.Connector/Services/Impl/WorkerFailureActions.cs, map `"Failed"` with `ConnectorErrorCodes.PostNotFound` to `"None"`.
- [X] T068 [US5] [connector] In `QueueDueAsync` in /Users/thanhnguyen/rl-social-connector/RL.Connector/Services/Impl/WorkerScheduleService.cs, retire a schedule whose previous job failed with `post_not_found`: paused, `ErrorCode = post_not_found`, `RequiredAction = None`. Log it with the existing structured "schedule retired" message, without provider payloads. In `PostsAsync` in /Users/thanhnguyen/rl-social-connector/RL.Connector/Services/Impl/SocialAnalyticsService.cs, look up the post's schedule with the existing `WorkerSchedules.FindAsync`; when it was retired with `post_not_found`, report `post_not_found` as the unavailable reason and keep returning the last snapshot. (Depends on T067.)
- [X] T069 [US5] [connector] Document the deleted-post retirement and the age retirement (90 days by default) in /Users/thanhnguyen/rl-social-connector/docs/workers.md.
- [X] T070 [US5] [connector] Run the connector verification commands from T023 in /Users/thanhnguyen/rl-social-connector.

**Checkpoint**: Deleted posts stop using provider quota.

---

## Phase 8: Polish & Cross-Cutting Concerns

**Purpose**: Docs, contracts and full validation.

- [X] T071 [P] [connector] Add the post metric columns section from [contracts/metrics-read-view.md](contracts/metrics-read-view.md) to /Users/thanhnguyen/rl-social-connector/docs/backend-read-contract.md, including the migration-before-backend deploy rule.
- [X] T072 [P] [connector] Update /Users/thanhnguyen/rl-social-connector/docs/add-provider.md: how a new adapter adds `PostAnalytics` (flag, `HasOperationScopes`, named DTOs, null versus zero, `post_not_found`).
- [X] T073 [connector] Make sure `DocumentationTests.cs` in /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/ passes after the doc and OpenAPI changes, and refresh the bundled API docs that it checks.
- [X] T074 [connector] Run the full verification in /Users/thanhnguyen/rl-social-connector: `dotnet test RL.Connector.slnx --configuration Release`, `dotnet format RL.Connector.slnx --verify-no-changes` and `python3 -m unittest discover -s tools/connector -p 'test_*.py'`.
- [X] T075 [backend] Run the full verification in /Users/thanhnguyen/rocket-level-backend: `dotnet test RL.Social.Test`, `dotnet test RL.Agents.Test` and `dotnet test RL.Auth.Test`.
- [X] T076 [frontend] Run the full verification in /Users/thanhnguyen/rocket-level-frontend: `yarn typecheck && yarn test:social-v2 && yarn build && yarn format:check`.
- [X] T077 Walk through the automated sections 1–3 of /Users/thanhnguyen/rl-workspace/specs/002-social-v2-post-metrics/quickstart.md. Record which **Verify live** items in research.md remain for the staging smoke test (section 4), and do not enable any flag in production.
- [X] T078 Add a row for spec 002 to /Users/thanhnguyen/rl-workspace/docs/spec-history.md, and add the decisions "per-provider PostAnalyticsEnabled flags, rollout order, totals not increases" with the date to /Users/thanhnguyen/rl-workspace/docs/decisions.md.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: no dependencies. T001 needs the user's answer first.
- **Foundational (Phase 2)**: depends on Setup. The connector work (T004–T023) comes before the
  backend (T024–T030), and the backend before the frontend (T031–T032). This phase blocks every
  user story.
- **US1 (Phase 3)**: depends on Foundational.
- **US2 (Phase 4)**: depends on Foundational. It has real platforms to refresh only after US1
  or US4, but it can be built and tested with a stubbed catalog.
- **US3 (Phase 5)**: depends on Foundational. Its test uses the Instagram adapter (US1);
  the TikTok part applies once US4 is done.
- **US4 (Phase 6)**: depends on Foundational. It is independent of US1–US3.
- **US5 (Phase 7)**: depends on Foundational. Adapters from US1 and US4 raise `post_not_found`;
  US5 makes the schedule act on it.
- **Polish (Phase 8)**: depends on the stories being delivered.

### Within Each Story

Tests first, then DTOs, then the adapter or service, then docs, then the verification task.
Inside the connector, the provider flags (T015–T019) must exist before their adapters.

### Parallel Opportunities

- Setup: T002 and T003.
- Foundational: T004, T005 and T006 together; T015–T019 together; T028 and T029 after their
  dependencies.
- US1: T033 and T034 (tests), and T035 and T037 (DTOs). The Instagram chain (T036) and the
  Facebook chain (T038) touch different files and can run side by side.
- US4: the three provider chains (TikTok T055/T058/T059, YouTube T056/T060/T061, LinkedIn
  T057/T062/T063) are fully parallel.
- US1, US4 and US5 can be worked on in parallel after Foundational. They touch different
  adapter files, except that US5 and Foundational T013 share `WorkerScheduleService.cs`, so do
  them one after the other.

---

## Parallel Example: User Story 4

```bash
# Tests for all three providers together:
Task: "[US4] TikTok PostAnalytics tests in /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/TikTokProviderTests.cs"
Task: "[US4] YouTube PostAnalytics tests in /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/YouTubeProviderTests.cs"
Task: "[US4] LinkedIn PostAnalytics tests in /Users/thanhnguyen/rl-social-connector/RL.Connector.Test/LinkedInProviderTests.cs"

# DTOs together:
Task: "[US4] TikTokVideoQueryResponse.cs / TikTokVideoQueryRequest.cs"
Task: "[US4] YouTubeVideoStatisticsResponse.cs / YouTubeAnalyticsReportResponse.cs"
Task: "[US4] LinkedInShareStatisticsResponse.cs"
```

---

## Implementation Strategy

### MVP First (Foundational + User Story 1)

1. Phase 1: Setup (branches).
2. Phase 2: Foundational. Deploy the connector migration and code with every flag off, then the
   backend, then the frontend. Behaviour is unchanged.
3. Phase 3: US1 (Instagram and Facebook).
4. **Stop and validate**: run the quickstart sections 1–3, then the staging smoke test for
   Instagram with an internal test account.
5. Turn on `Providers__Instagram__PostAnalyticsEnabled`. Watch it for 48 hours, then turn on
   Facebook.

### Incremental Delivery

1. Foundational, then US1. This is the MVP: Instagram and Facebook numbers on posts.
2. US2: the refresh button works for those platforms.
3. US5: deleted posts stop wasting quota. This is cheap, so ship it early.
4. US3: reconnect prompts. Needed before TikTok and YouTube.
5. US4: TikTok, then YouTube (after the quota check), then LinkedIn pages, one flag at a time.

---

## Notes

- A task changes exactly one repository. There is no backend EF migration.
- The connector migration (T007) is the only schema change. Ask the user before running
  `dotnet ef migrations add`.
- No task commits or pushes. Commit per repository only when the user asks, with author and
  committer `Thanh Nguyen <Thanh.Nguyen@rocketlevel.com>` and a `feat:`/`docs:`/`test:` prefix.
- Never publish or revoke real social content. Live checks use internal test accounts on
  staging only.
