# Feature Specification: Social v2 Post Engagement Metrics

**Feature Branch**: `002-social-v2-post-metrics`

**Created**: 2026-12-11

**Status**: Draft

**Input**: User description: "Sync per-post engagement metrics (likes, comments, shares, views,
reactions, saves) for Social v2 across all supported platforms, reaching parity with Social v1."

## Background

Social v1 collects engagement numbers for published posts every 6 hours through a third-party
aggregator (Ayrshare). It covers Facebook, Instagram, TikTok, YouTube, LinkedIn and X. It skips
Google Business posts, which have no per-post engagement data.

Social v2 already has the full pipeline for collecting, storing and showing per-post engagement:
schedules, stored snapshots, the read view the backend uses, post cards, the dashboard and a
manual refresh. Only X is wired in today. For every other platform, post cards show "no data",
and the refresh action reports the platform as unsupported. Customers who move from v1 to v2
therefore lose engagement numbers on most of their posts.

This feature connects the remaining platforms to the existing v2 pipeline, makes the stored
numbers richer, and makes the collection schedule suit the age of each post.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See engagement on Instagram and Facebook posts (Priority: P1)

A customer publishes a post to their Instagram business account or Facebook page through
Social v2. Within one collection cycle, the post card and the content details show its likes,
comments, shares and views. Instagram posts also show saves. Facebook posts also show the
reaction breakdown (like, love, haha, wow, sad, angry) and the total number of reactions.

**Why this priority**: Instagram and Facebook carry most v1 customer content. Their account
analytics consent already covers most of what post metrics need, so the most customers get
value with the fewest reconnects.

**Independent Test**: Connect a test Instagram business account and a test Facebook page,
publish a post to each, run one collection, and confirm that the content details response and
the post card show values from the provider instead of "unavailable".

**Acceptance Scenarios**:

1. **Given** a connected Instagram business account with analytics consent and a post
   published through v2, **When** the scheduled collection runs, **Then** the post shows
   likes, comments, shares, views and saves, together with the time they were collected.
2. **Given** a connected Facebook page with analytics consent and a published post, **When**
   the scheduled collection runs, **Then** the post shows comments, shares, views, total
   reactions and the per-type reaction breakdown.
3. **Given** a post whose numbers are older than the platform's refresh interval, **When** the
   customer opens the content, **Then** the numbers are labelled "stale" with the time they
   were collected.

---

### User Story 2 - Refresh metrics on demand for every supported platform (Priority: P1)

A customer clicks the metrics refresh action. Collection is queued for every connected profile
whose platform supports post metrics, not only X. The response names only the platforms that
really cannot provide post metrics.

**Why this priority**: The refresh endpoint currently allows X only, so the action does nothing
useful for most customers even once the adapters exist.

**Independent Test**: With X, Instagram and Google Business connected, call the refresh
action. Collection is accepted for X and Instagram posts, and Google Business is listed as
unsupported.

**Acceptance Scenarios**:

1. **Given** profiles connected on several platforms, **When** the customer requests a
   refresh, **Then** collection is accepted for every profile whose connection advertises post
   metrics, and every other platform is listed as unsupported.
2. **Given** the same refresh request is sent twice with the same request key, **When** the
   second request arrives, **Then** no duplicate collection work is created.

---

### User Story 3 - Reconnect prompt when post metrics need more consent (Priority: P2)

A customer's connection was made before post metrics existed and lacks the needed provider
permission, for example on TikTok or YouTube. Instead of failing silently, the profile shows
that it must be reconnected to collect post metrics. Publishing keeps working while the profile
is in this state.

**Why this priority**: TikTok and YouTube need consent that existing connections do not have.
Without a clear prompt, customers would see empty numbers forever.

**Independent Test**: Use a TikTok connection without the video statistics permission, trigger
a collection, and confirm that the result is "reconnect required for analytics", that no
provider call is made, and that publishing is unaffected.

**Acceptance Scenarios**:

1. **Given** a connection without the permission post metrics need, **When** collection is
   due, **Then** no provider call is made, the post shows the reconnect-required reason, and
   publishing still works.
2. **Given** the customer reconnects and grants the permission, **When** the next collection
   runs, **Then** metrics appear.

---

### User Story 4 - TikTok, YouTube and LinkedIn page metrics (Priority: P2)

Customers who publish to TikTok, YouTube or a LinkedIn company page see likes, comments, shares
and views on those posts. YouTube also shows how often a video was added to playlists.

**Why this priority**: These platforms complete parity with v1. They depend on new consent or,
for LinkedIn pages, on provider app approval, so they ship after Stories 1-3.

**Independent Test**: For each platform separately, publish a test post, run one collection and
confirm that the numbers appear. Each platform can be enabled on its own.

**Acceptance Scenarios**:

1. **Given** a connected TikTok profile with the needed consent, **When** collection runs,
   **Then** likes, comments, shares and views appear on its videos.
2. **Given** a connected YouTube channel with the needed consent, **When** collection runs,
   **Then** likes, comments, views and playlist additions appear on its videos.
3. **Given** a connected LinkedIn company page and approved provider access, **When**
   collection runs, **Then** reactions, comments, shares and impressions appear on its posts.
4. **Given** a LinkedIn personal profile or a Google Business location, **When** the customer
   views its posts, **Then** metrics are shown as not supported, and no collection is
   scheduled for those posts.

---

### User Story 5 - Stop collecting for deleted posts (Priority: P3)

A customer deletes a post directly on the platform. The next collection finds that the post is
gone. Collection for that post stops, and its last known numbers stay visible with a
"post not found" reason.

**Why this priority**: Repeated calls for deleted posts waste the provider rate limit, which
delays metrics for live posts. This matches v1, which marks such posts as not found.

**Independent Test**: Use a provider fake that answers "not found" for one post, run two
collection cycles, and confirm that the provider is called only once for that post.

**Acceptance Scenarios**:

1. **Given** a post that the provider reports as not found, **When** collection runs,
   **Then** its collection schedule is retired and the last snapshot remains readable.
2. **Given** a provider error that may be temporary, such as rate limiting or a server
   error, **When** collection runs, **Then** the schedule is kept and retried later with
   back-off.

---

### Edge Cases

- **Provider omits a metric** (for example, the post is too old for insights, or the media
  type does not support saves). That metric is marked unavailable with the reason "not
  returned by provider", and the other metrics are still stored.
- **Selected account changes** to a different account in the same profile slot. Snapshots
  collected for the old account are not shown for the new account. Existing slot and revision
  checks apply.
- **Connection disconnected or needs relink**. Collection pauses, and the last known numbers
  stay visible as stale.
- **Provider rate limit reached**. Collection follows the provider's retry-after hint, and a
  burst of due posts does not exceed the provider's limits.
- **A metric goes down** (for example, a like is removed). The newest value is stored as it
  is. Snapshots hold totals, not increases, so lower values need no special handling.
- **Post migrated from v1**. It keeps showing its v1 numbers marked as historical until a v2
  snapshot exists for the same platform post.
- **Facebook video or Reel post**: views can stay unavailable until the provider's video views
  metric is confirmed. Reactions and comments are still shown.
- **Platform feature flag turned off**. No new collection is scheduled for that platform, and
  existing snapshots remain readable.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The system MUST collect per-post engagement metrics for posts on Instagram
  business accounts, Facebook pages, TikTok profiles, YouTube channels and LinkedIn company
  pages, in addition to X.
- **FR-002**: The system MUST NOT advertise or schedule post metrics for LinkedIn personal
  profiles or Google Business locations unless the provider gives approved access for them.
- **FR-003**: For each collected post, the system MUST store, where the provider returns
  them: likes, comments, shares, views or impressions, saves, unique reach, the total number
  of reactions, the per-type reaction breakdown and playlist additions.
- **FR-004**: Each stored metric MUST be the platform's total for that post at collection
  time. Increases between collections are not stored.
- **FR-005**: Each metric shown to the customer MUST have an availability status: available,
  stale, unavailable with a reason, or historical for numbers migrated from v1.
- **FR-006**: Collection MUST cover posts published through Social v2 and imported posts on
  the selected account, limited to the newest configured number of posts per account. Today
  only X imports posts, so for the other platforms this means posts published through v2.
- **FR-007**: How often a post is refreshed MUST depend on its age. The default is hourly for
  the first 48 hours, every 6 hours until day 30, daily until day 90, and no automatic
  refresh after day 90. All of these values MUST be configurable.
- **FR-008**: When the provider reports a post as not found, the system MUST stop collecting
  for that post and keep its last snapshot readable.
- **FR-009**: When a connection lacks the permission post metrics need, the system MUST NOT
  call the provider. It MUST report "reconnect required for analytics" for that profile and
  leave publishing unaffected.
- **FR-010**: The manual refresh action MUST queue collection for every connected profile
  whose connection advertises post metrics, and MUST list only the other platforms as
  unsupported.
- **FR-011**: The content details response, post cards and the dashboard MUST show total
  reactions and saves from the collected values. Total reactions MUST NOT be copied from likes
  when the platform provides a separate value.
- **FR-012**: Each platform's post metrics MUST be switchable on and off independently
  through configuration alone, with no code change. The rollout order is Instagram, Facebook, TikTok, YouTube, then
  LinkedIn pages.
- **FR-013**: Only server-verified post ownership MAY be used. Metrics MUST be collected only
  for posts that belong to the tenant's selected account.
- **FR-014**: Provider responses, tokens and raw payloads MUST NOT appear in logs, stored
  error messages or API responses.
- **FR-015**: The provider capabilities list, the public API documentation and the provider
  documentation MUST state, for each platform, which post metrics are supported, the
  permissions they need and their known limits.
- **FR-016**: Collection MUST respect each provider's rate limits and retry-after hints.

### Key Entities

- **Post metric snapshot**: The engagement totals of one platform post at one point in time.
  It belongs to a tenant, an account and a platform post ID. It holds the collection time, the
  next refresh time, the core counts (likes, comments, shares, views or impressions) and the
  extra platform-specific metrics (saves, reach, reaction breakdown, playlist additions).
- **Post collection schedule**: Records which post on which account is collected next and
  when. It can be retired when the post is not found or too old.
- **Post metric availability**: The status of each metric for a post, with a reason when
  unavailable: not supported, not returned by provider, reconnect required, or post not
  found.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: For each enabled platform, at least 95% of posts published in the last 30 days
  on healthy connections show engagement numbers no older than their refresh interval.
- **SC-002**: A newly published post on an enabled platform shows its first numbers within
  2 hours of publishing.
- **SC-003**: For a sample of at least 20 posts per platform, the numbers match what the
  platform shows natively, within the platform's own reporting delay.
- **SC-004**: Posts the provider reports as not found get at most one more provider call.
- **SC-005**: Collection causes no rate-limit lockouts that block publishing on any platform
  during the rollout.
- **SC-006**: After all platforms are enabled, no customer whose content was migrated from v1
  has fewer platforms with engagement numbers than they had in v1, except LinkedIn personal
  profiles without approved provider access.

## Assumptions

- Affected repositories are rl-social-connector, which collects and stores metrics, and
  rocket-level-backend, which handles refresh, content and dashboard mapping. The frontend
  changes only if the reaction breakdown or saves need new display elements. Fields it already
  shows (likes, comments, shares, views, saves) are filled without frontend work.
- Snapshot totals stay the storage model. The v1 table of increases is not recreated. The
  dashboard keeps reporting the latest totals of posts published in the selected period.
- Facebook and Instagram post metrics are expected to need few or no new permissions beyond
  those already requested for account analytics. TikTok and YouTube need new permissions, so
  existing customers must reconnect. LinkedIn company pages need provider app approval before
  they can be enabled.
- Exact provider endpoints, metric names, permissions and limits are confirmed from official
  provider documentation during planning and recorded in research notes. Nothing is assumed
  from the v1 aggregator's field names.
- The default limit on posts per account (100) and the age-based cadence are starting values.
  They are tuned after rollout using provider rate-limit observations.
- Storage changes are additive. Released migrations are not modified, and no database is reset.
- Tests use provider fakes and disposable local databases. No real posts are published or
  revoked.
