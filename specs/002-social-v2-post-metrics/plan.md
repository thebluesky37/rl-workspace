# Implementation Plan: Social v2 Post Engagement Metrics

**Branch**: `002-social-v2-post-metrics` | **Date**: 2026-12-11 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/002-social-v2-post-metrics/spec.md`

## Summary

Social v2 already has the full per-post metrics pipeline, but only X is wired in:

- `PostAnalytics` operation and per-post worker schedules;
- `AnalyticsSnapshot` storage and the `connector.metrics` read view;
- backend mapping and the `CollectPostMetrics` refresh command.

This feature adds `PostAnalytics` to the Instagram business, Facebook pages, TikTok profile,
YouTube and LinkedIn pages adapters. Each adapter uses the official provider endpoints listed
in [research.md](research.md), and each provider has its own off-by-default
`PostAnalyticsEnabled` flag.

It also:

- stores richer values: views, reach, saves, total reactions, reaction breakdown and playlist
  additions;
- refreshes posts based on their age, and stops for posts older than 90 days or deleted on
  the platform;
- makes the backend refresh endpoint use the connector's advertised capabilities instead of a
  hardcoded `x`;
- maps real total reactions and saves through the backend to the frontend.

Snapshots keep storing totals. No v1-style increase table is added.

## Technical Context

### connector: `/Users/thanhnguyen/rl-social-connector`

**Language/Version**: .NET 10, C#

**Primary Dependencies**: ASP.NET Core, EF Core (Npgsql), durable worker host
(`RL.Connector.Workers`), `IHttpClientFactory` provider clients

**Storage**: connector PostgreSQL. One additive migration (new `analytics_snapshots` columns
and `CREATE OR REPLACE VIEW connector.metrics` with the new columns appended).

**Testing**:

- `dotnet test RL.Connector.slnx --configuration Release`
- `dotnet format RL.Connector.slnx --verify-no-changes`
- `python3 -m unittest discover -s tools/connector -p 'test_*.py'`

**Constraints**:

- Provider rate limits: TikTok 600 requests per minute; Meta Business Use Case limits;
  YouTube project quota of 10,000 units per day; LinkedIn organic data for 12 months only.
- Insights can lag up to 48 hours (Meta).
- No provider payloads or tokens in logs.

### backend: `/Users/thanhnguyen/rocket-level-backend`

**Language/Version**: .NET 8, C#

**Primary Dependencies**: ASP.NET Core, EF Core keyless read context over the connector views
(`RL.DB/ConnectorRead`), `IServiceHttpClient` connector client

**Storage**: no MySQL migration. Read-only mapping of the new view columns.

**Testing**: `dotnet test RL.Social.Test`, `dotnet test RL.Agents.Test`,
`dotnet test RL.Auth.Test` (the social report uses metrics)

**Constraints**:

- Dev Console error capture for the new connector catalog call.
- The catalog is cached for 5 minutes.
- The response must stay backward compatible.

### frontend: `/Users/thanhnguyen/rocket-level-frontend`

**Language/Version**: TypeScript 5.9, React 18

**Primary Dependencies**: existing social-v2 API mappers

**Storage**: N/A

**Testing**: `yarn typecheck && yarn test:social-v2 && yarn build && yarn format:check`

**Constraints**: one mapper change only. No new UI.

All earlier unknowns are resolved in [research.md](research.md). The remaining **Verify live**
items are confirmation steps done with test accounts before each provider flag is turned on.
They do not block the design.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### Workspace constitution (`.specify/memory/constitution.md`, Principles I-VI)

- **I. Repository Rules Govern Code**: PASS. The rules for each repository are listed below.
  The connector constitution was checked.
- **II. Explicit Cross-Repository Contracts**: PASS. There are three contracts in
  `contracts/`. All are backward compatible. The connector (producer) deploys before the
  backend, and the backend before the frontend.
- **III. Security and Tenant Isolation**: PASS.
  - Snapshots stay bound to tenant, account, connection and slot.
  - The connector re-checks post ownership (`RequireOwnedPostAsync`) for manual collection.
  - The Facebook Page token is fetched on the server and never stored.
  - Neither raw payloads nor tokens are logged or exposed; `ReactionsJson` holds only
    normalized values.
- **IV. Safe Data Evolution**: PASS. One additive connector migration, and appended view
  columns. Released migrations are unchanged. No backend migration.
- **V. Safe Verification**: PASS. Adapter tests use fake HTTP handlers, PostgreSQL tests use
  a disposable localhost database, and the staging smoke test uses only internal test
  accounts.
- **VI. Honest Documentation and Capabilities**:
  - Each provider flag is off by default, and `PostAnalytics` is advertised only when it is
    implemented and enabled.
  - Sources are recorded in research.md.
  - LinkedIn personal profiles and GBP are never advertised.
  - The provider docs, account-analytics doc, read-contract doc, ENVIRONMENT.md and OpenAPI
    descriptions are updated in the same change.

### Repository rules

| Repository | Rules source | Rules that apply to this feature | Status |
| --- | --- | --- | --- |
| connector | `rl-social-connector/.specify/memory/constitution.md` (I-VII), `AGENTS.md` | I: services use named repository methods (new `ImportedPosts` lookup by native ID; no `IQueryable` in services). II: SyncRuns/Providers OpenAPI descriptions and the bundled API docs updated ("PostAnalytics and ImportPosts remain X-only" text). III: adapter-only changes; controllers stay provider-neutral; capabilities advertised only behind flags. IV: tenant/slot/revision checks unchanged. V: additive migration only. VI: official docs cited; new environment variables added to the `ecsDeploy` allowlist with validation in `WorkerOptions`/provider options. VII: fakes and disposable database. Named DTOs for every provider payload; four-space format; `dotnet format`. | PASS |
| backend | `rocket-level-backend/AGENTS.md`, `CLAUDE.md` | Dev Console capture for the catalog call failure (`_logger.LogError(ex, "Stable template {Field}", value)`); never log tokens or bodies; no EF migration (none needed); update `RL.Social/SocialV2Dashboard.md` and `SocialV2Publishing.md` metric notes. | PASS |
| frontend | `rocket-level-frontend/AGENTS.md` | Shared HTTP client unchanged; no new error reporting; typecheck/test/build/format. | PASS |

**Post-design re-check (after Phase 1)**: PASS. Nothing in the design needs a Complexity
Tracking entry. The view and metric changes use the existing migration pattern
(`migrationBuilder.Sql` for views, as in `ExtendAnalyticsReadContract`). Repository LINQ
rules apply only to runtime queries, not to view migrations.

## Project Structure

### Documentation (this feature)

```text
specs/002-social-v2-post-metrics/
├── spec.md
├── plan.md              # This file
├── research.md          # Phase 0: provider endpoints, scopes, cadence, lifecycle decisions
├── data-model.md        # Phase 1: snapshot columns, schedule states, configuration
├── quickstart.md        # Phase 1: validation guide
├── contracts/
│   ├── metrics-read-view.md
│   ├── provider-catalog-post-analytics.md
│   └── backend-post-metrics-response.md
├── checklists/requirements.md
└── tasks.md             # Phase 2 (/speckit-tasks, not created here)
```

## Affected Repositories

| Key | Repository | Projects / folders changed | Branch | Tests to run |
| --- | --- | --- | --- | --- |
| connector | `/Users/thanhnguyen/rl-social-connector` | RL.Connector.Domain, RL.Connector.Infrastructure (Providers, Migrations, Repositories), RL.Connector (Services, Configuration, Controllers metadata), RL.Connector.Test, docs, ENVIRONMENT.md, ecsDeploy, tools/connector | `002-social-v2-post-metrics` | `dotnet test RL.Connector.slnx -c Release`; `dotnet format RL.Connector.slnx --verify-no-changes`; `python3 -m unittest discover -s tools/connector -p 'test_*.py'` |
| backend | `/Users/thanhnguyen/rocket-level-backend` | RL.DB/ConnectorRead, RL.Social (Controllers/V2, Services/V2), RL.Social.Test, RL.Agents.Test, RL.Social docs | `002-social-v2-post-metrics` | `dotnet test RL.Social.Test`; `dotnet test RL.Agents.Test`; `dotnet test RL.Auth.Test` |
| frontend | `/Users/thanhnguyen/rocket-level-frontend` | src/features/social-v2/apis | `002-social-v2-post-metrics` | `yarn typecheck && yarn test:social-v2 && yarn build && yarn format:check` |

None of the three branches exists yet (checked on 2026-12-11). Create them from an up-to-date
`origin/staging`. The connector working tree has uncommitted `AGENTS.md` and `specs/` changes.
Confirm with the user before switching branches there.

### Source code per repository

```text
/Users/thanhnguyen/rl-social-connector/
├── RL.Connector.Domain/
│   ├── AnalyticsSnapshot.cs                         # + Views, Reach, Saves, TotalReactions, VideosAddedToPlaylists, ReactionsJson
│   ├── ReactionCount.cs                             (new)
│   └── Providers/ISocialDataProvider.cs             # SocialDataResult + new fields, UnavailableReason
├── RL.Connector.Infrastructure/
│   ├── Migrations/<timestamp>_AddPostMetricFields.cs (new, additive + view)
│   ├── Repositories/ImportedPostRepository.cs       # + named lookup by (tenant, account, nativePostId)
│   └── Providers/
│       ├── Instagram/InstagramSocialProvider.Data.cs, InstagramMediaInsightsResponse.cs (new)
│       ├── Facebook/FacebookSocialProvider.Data.cs, FacebookPostMetricsResponse.cs (new), FacebookObjectMetadataResponse.cs (new)
│       ├── TikTok/TikTokSocialProvider.Data.cs, TikTokSocialProvider.cs (consent scope), TikTokVideoQueryResponse.cs (new)
│       ├── Google/GoogleSocialProvider.Data.cs, YouTubeClient.cs, YouTubeVideoStatisticsResponse.cs (new), YouTubeAnalyticsReportResponse.cs (new), GoogleRequests.cs (scope)
│       └── LinkedIn/LinkedInSocialProvider.Data.cs, LinkedInShareStatisticsResponse.cs (new)
├── RL.Connector/
│   ├── Configuration/WorkerOptions.cs               # cadence settings + validation
│   ├── Configuration/<Provider>Options.cs           # PostAnalyticsEnabled flags
│   ├── Services/Impl/WorkerScheduleService.cs       # age-based NextRunAt, age retirement
│   ├── Services/Impl/WorkerFailureActions.cs        # post_not_found → None (retired)
│   ├── Services/Impl/SocialJobProcessor.cs          # persist new snapshot fields
│   ├── Services/Impl/SocialAnalyticsService.cs      # PostMetricsViewModel fills Views/Reach/TotalReactions/Reactions/Playlists + availability reasons
│   ├── ViewModels/PostMetricsViewModel.cs           # + Saves
│   └── Controllers/V1/SyncRunsController.cs         # OpenAPI description (no longer X-only)
├── RL.Connector.Test/                               # adapter, schedule, migration/view, catalog tests
├── docs/ (instagram/facebook/tiktok/linkedin/youtube provider docs, account-analytics.md, workers.md, backend-read-contract.md, add-provider.md)
├── ENVIRONMENT.md
├── ecsDeploy                                        # allowlist new variables
└── tools/connector/test_deploy.py

/Users/thanhnguyen/rocket-level-backend/
├── RL.DB/ConnectorRead/ConnectorReadModels.cs       # ConnectorMetricRow + fields, ConnectorReactionCount (new type)
├── RL.DB/ConnectorRead/SocialConnectorReadDbContext.cs # Reactions JSON conversion
├── RL.DB/ConnectorRead/SocialV2AnalyticsQuery.cs    # Views ?? Impressions, TotalReactions, Saves
├── RL.Social/Services/V2/ConnectorProfileClient.cs  # GetProviderCatalogAsync (cached)
├── RL.Social/Controllers/V2/ContentController.cs    # refresh filtered by advertised PostAnalytics
├── RL.Social/Services/V2/SocialV2ContentService.cs  # map TotalReactions, Saved, Views
├── RL.Social/SocialV2Dashboard.md, SocialV2Publishing.md
└── RL.Social.Test/, RL.Agents.Test/

/Users/thanhnguyen/rocket-level-frontend/
└── src/features/social-v2/apis/v2-mappers.ts        # totalReactions ?? likes
```

## Cross-Repository Contracts

| Contract | Producer | Consumer(s) | Type | File | Backward compatible? |
| --- | --- | --- | --- | --- | --- |
| `connector.metrics` post metric columns | connector | backend | read view | `contracts/metrics-read-view.md` | Yes (columns appended; connector first) |
| PostAnalytics in provider catalog | connector | backend | HTTP API (existing endpoint) | `contracts/provider-catalog-post-analytics.md` | Yes (values only) |
| v2 post metric fields | backend | frontend | HTTP API | `contracts/backend-post-metrics-response.md` | Yes (fields added or filled) |

The `CollectPostMetrics` RabbitMQ command is unchanged.

## Deploy Order

1. **Connector**: apply the `AddPostMetricFields` migration, then deploy the API and worker
   with every `...PostAnalyticsEnabled=false`. Behaviour does not change: X keeps working,
   and the new columns are null.
2. **Backend**: deploy the mapping of the new view columns and the catalog-driven refresh.
   With every flag off, the catalog still lists only X, so behaviour matches today.
3. **Frontend**: deploy the `totalReactions` mapper.
4. **Enable providers one at a time** on the connector API and worker, after the provider's
   **Verify live** items pass on staging with test accounts:
   `Providers__Instagram__PostAnalyticsEnabled`, then `Providers__Facebook__PostAnalyticsEnabled`,
   then `Providers__TikTok__PostAnalyticsEnabled` (after the reconnect notice),
   then `Providers__Google__YouTubePostAnalyticsEnabled` (after the YouTube quota check),
   then `Providers__LinkedIn__PostAnalyticsEnabled`.
   Wait 48 hours between providers.

New deploy environment variables (names only):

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

Each is added to the explicit `ecsDeploy` allowlist, covered by `test_deploy.py`, and
validated at startup.

Automatic collection still needs `Workers__ScheduleEnabled=true` and `Workers__AutoRefresh=false`
on both the API and the worker.

## Risks

- **YouTube quota**: there is one shared project quota of 10,000 units per day. Request an
  increase before step 4 for YouTube. Batching per R10 is the follow-up if needed.
- **New consent scopes**: `video.list` and `yt-analytics.readonly` need customers to
  reconnect, and possibly provider review (TikTok scope approval, Google OAuth verification).
  Until then, those metrics show "reconnect required".
- **Facebook video and Reel views**: the metric name is unconfirmed. Views may stay null for
  video posts until it is verified (research R4).

## Complexity Tracking

No violations.
