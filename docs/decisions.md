# Decisions

Product and process decisions the user has made that are not obvious from the code. Read this
before specifying work in the same area. Do not re-ask questions answered here. Add new
decisions with their date when the user makes them.

## Git and release process

- **Commit identity (2026-11-03, 2026-11-26).** Every commit in every RocketLevel repository
  has author and committer `Thanh Nguyen <Thanh.Nguyen@rocketlevel.com>`. The machine's
  global git identity is a different person and must never appear on commits. Before
  committing, check `git config --local user.email` and set it if missing.
- **Commit prefixes (2026-11-28).** Every subject starts with `feat:`, `fix:`, `docs:`,
  `test:`, `refactor:`, `chore:`, `perf:` or `ci:`. Do not rewrite pushed commits to add one.
- **One branch per spec (2026-12-08, 2026-12-09).** A new spec gets a branch named after its
  spec folder in each repository it changes, created from `origin/staging`. Fixes for an
  existing feature stay on that feature's branch; do not create extra `fix/...` branches.
  Social v2 publishing (spec 003) uses `003-social-publishing-all-platforms` in connector and
  backend and `003-social-v2-create-publish` in the frontend.
- **Release pull requests (2026-11-30, 2026-12-09).** When the user asks, create
  `<feature-branch>-release` from the named `origin/release/<version>` branch and
  cherry-pick only the feature commits. Never merge the feature branch, because staging is far
  ahead of release. The frontend gets no release pull request. There is no Bitbucket CLI or
  token here, so the user opens pull requests from the printed links.
- **Workspace repository (2026-12-11).** `rl-workspace` is a local git repository only. Never
  add a remote or push it.

## Social v2 publishing (RLV2-4028)

- **Platforms.** Publishing must support Facebook, Instagram, TikTok, Google Business Profile,
  LinkedIn, X and YouTube.
- **Approvals (2026-11-17).** The user confirmed all provider approvals exist: Meta App Review,
  LinkedIn Community Management, TikTok Content Posting audit and Google OAuth verification.
  No private-only or `SELF_ONLY` fallback is needed.
- **Media source (2026-11-17).** Backend `Media.Url` is a public S3 URL
  (`https://{bucket}.s3.amazonaws.com/{key}`). No presigned URLs.
- **Scope of spec 003 (2026-11-26).** All remaining publishing is one feature: media
  pipeline, Instagram, TikTok and YouTube, plus full Ayrshare v1 option parity (Reels, X
  threads, long posts and long video, GBP Event/Offer/CTA, YouTube title, tags, category,
  playlist, visibility and made-for-kids, LinkedIn thumbnail). Instagram Stories are out of
  scope because v1 had no field for them.
- **Media transfer (2026-11-26).** Hybrid: pass the public S3 URL to Facebook, Instagram and
  Google Business Profile. The connector streams S3 bytes and uploads them for X, LinkedIn,
  TikTok (`FILE_UPLOAD`, because `PULL_FROM_URL` needs domain verification) and YouTube. The
  connector enforces an S3 host allowlist and size limits.
- **TikTok privacy (2026-11-26).** Keep v1 behaviour: post as PUBLIC with interactions on
  unless the creator disabled them; fail clearly if the account cannot post publicly; no new
  editor fields. The user accepted the TikTok audit risk.
- **YouTube slot.** YouTube had no connector adapter and no `SocialType` slot, so it needs a new
  slot type, a migration and a read-view migration.
- **Social v1 data migration (spec 005, RLV2-4033, 2026-12-08)** has its own backend branch
  `005-social-v1-data-migration`, created from `staging`.

## Social v2 post metrics (spec 002, 2026-12-11)

- **Delegated decisions (2026-12-11).** The user asked Claude to run the Spec Kit flow end to
  end and decide on its own. Every delegated decision and its reason is in
  `specs/002-social-v2-post-metrics/implementation-decisions.md`; review there before changing them.
- **Rollout.** Per-provider `PostAnalyticsEnabled` flags (Google: `YouTubePostAnalyticsEnabled`),
  off by default in `appsettings.json`. On 2026-12-12 the user chose to turn all five on together
  in `appsettings.Staging.json` and `appsettings.Production.json` instead of one at a time (D37).
- **Totals, not increases.** Snapshots store provider totals; there is no v1-style increase table.
- **Code review after implement (2026-12-11).** The user asked that the `code-review` skill always
  runs after `/speckit-implement`. It is a mandatory `after_implement` hook in
  `.specify/extensions.yml` and a rule in `CLAUDE.md`.

## Custom action parameters and variable values (spec 003-custom-action-parameters, 2026-12-13)

- **Missing value.** A variable-bound parameter is always sent, empty if there is no value. No Required toggle.
- **Variable value.** Optional when creating a variable.
- **Variable secrets (2026-12-13).** One `for-worker` API; secrets are sent encrypted with a dedicated key `RAA_VARIABLE_SECRET_KEY` shared by the AI agent service and the worker.
- **AI agent ownership checks (2026-12-13).** Spec 003 adds them to variable endpoints only. The user will fix agent and action endpoints later, knowing that another client's user could read header keys or redirect a Secret Text.
- **Variable value is a starting value (2026-12-13).** The agent does not update it during a call; Variable fields send the saved or call value. Fields that follow the caller use Description.
- **Spec 003 branches (2026-12-13).** All repositories branch from `staging`, not `master` as the RLV2-4130 comment says.
- **Agents without a client (2026-12-13).** For the new variable ownership check, any signed-in user may access variables of an agent with no client.

## Worker logs variable values (2026-12-13)

Decided by the user: the worker logs call and Text variable values, including contact data, to debug and trace issues. Secret values are never logged.

Same day, extended: custom action request headers and bodies are logged too. Only secret variables are redacted, plus credentials typed directly into a header.

## Use system's header (spec 004-custom-action-response-mapping, 2026-12-13)

Decided by the user: ticking Use system's header means the custom action carries the header `X-Use-Secret: 1`. It exists so admins can set up RocketLevel actions more quickly.

## Integration-managed actions (spec 004-custom-action-response-mapping, 2026-12-13)

Decided by the user: on actions created by the GHL integration, name, address, method, headers and parameter structure are locked. Action description, parameter descriptions and response mapping stay editable. This narrows spec 003, which allowed editing all GHL parameters.

## Spec 004 scope decisions (2026-12-13)

Decided by the user:

- With Use system's header ticked, an action may only reach the same agent's own GHL action endpoints.
- Use system's header is shown on all custom actions, including GHL ones, and is off by default.
- Spec 004 code goes on the existing branch `003-custom-action-parameters`; no new branch.
