# RocketLevel workspace

This folder is the single place to plan and build features that touch any RocketLevel (RL)
repository. It contains Spec Kit (`.specify/`, `.claude/skills/speckit-*`) and the feature
specs (`specs/NNN-name/`). It contains no product code. All code lives in the sibling
repositories listed below, and you edit them by absolute path.

Respond in English. Write code comments, documentation, commit messages and pull request
descriptions in English.

## Read first

- `docs/decisions.md`: product and process decisions the user already made. Do not re-ask them.
  Add new decisions there, with the date, when the user makes them.
- `docs/glossary.md`: RocketLevel terms and where they live in code. Use these names in
  specs. Entries marked "(confirm)" are unverified; ask the user before relying on them.
- `docs/spec-history.md`: index of earlier specs stored in the connector and worker
  repositories. Read the related ones before writing a spec in the same area, and add a row
  when a workspace spec is completed.
- At session start a hook prints each repository's branch and uncommitted files. Check that
  output before planning or editing; switch branches only after confirming with the user if a
  repository has uncommitted changes.

## Workspace tooling

- `.claude/hooks/repo-status.sh` (SessionStart): repository state summary.
- `.claude/hooks/guard-bash.sh` (PreToolUse on Bash): denies pushing this workspace, adding a
  remote to it and dropping databases; asks before `dotnet ef migrations add/remove`,
  `dotnet ef database update`, `alembic downgrade` and `docker compose down -v`.
- `.specify/templates/overrides/`: workspace versions of the spec, plan and tasks templates
  with Affected Systems, Affected Repositories, Cross-Repository Contracts, Deploy Order and
  repository-tagged tasks. Edit these, not the base templates, which `specify` upgrades
  replace.

## Repositories

| Repository | Path | What it is | Stack |
| --- | --- | --- | --- |
| Backend | `/Users/thanhnguyen/rocket-level-backend` | Main RocketLevel platform API. Several services behind an Ocelot API gateway. | .NET 8, EF Core (Pomelo MySQL), Hangfire, RabbitMQ |
| Frontend | `/Users/thanhnguyen/rocket-level-frontend` | RocketLevel web app (customer and admin UI). | React 18, Vite 7, TypeScript 5.9, Ant Design 4, Recoil, Axios, Yarn Classic |
| Social Connector | `/Users/thanhnguyen/rl-social-connector` | Social account connection, publishing, analytics and imports for Social v2. Replaces Ayrshare. | .NET 10, EF Core (Npgsql PostgreSQL), RabbitMQ, separate worker host |
| AI Agent Worker | `/Users/thanhnguyen/rl-ai-agent-worker` | Real-time voice and text AI agent (RAA). Handles SIP calls through STT, LLM and TTS, and runs configured actions. | Python, LiveKit Agents, uv, pytest |
| AI Dashboard Backend | `/Users/thanhnguyen/rl-ai-agent-dashboard-be` | RLDashboard: conversational SQL analytics assistant embedded in the RL app. | Python 3.11, FastAPI, SQLAlchemy 2 (asyncpg), Alembic, PostgreSQL 16, LangGraph, AWS Cognito |

`/Users/thanhnguyen/rl-ai-agent-be` is an older AI agent backend (last commit August 2026).
Do not change it unless the user names it.

All repositories are hosted on Bitbucket (`bitbucket.org/rocketlevel/<repo>`) and deploy to
AWS ECS through `bitbucket-pipelines.yml` and `ecsDeploy/`. There is no Bitbucket CLI or token
on this machine: push the branch and give the user the pull request link to open.

### Backend (`rocket-level-backend`)

- Solution: `RocketLevel.sln`. Services, each its own container: `RL.Auth` (+
  `RL.Auth.Application`), `RL.Social`, `RL.AIAgent`, `RL.Notification`, `RL.Birdeye`,
  `RL.CallRail`, `RL.GA`, `RL.GravityForm`, `RL.GoHighLevelSDK`, `RL.ServiceAuthorized`,
  `RL.NodeServer`. Shared code: `RL.Common`, `RL.Infrastructure`, `RL.DB`, `RL.DB.Entities`,
  `RL.DB.Infrastructure`, `RL.DB.Persistence`.
- `ApiGateWay/gateways.json` routes `/auth`, `/social`, `/notification`, `/birdeye`,
  `/callrail`, `/gglanalytics` and `/gravityform` to the services.
- Main database is MySQL. EF migrations live in `RL.DB/Migrations/<yyyyMM>/`.
- Rules (read `AGENTS.md` and `CLAUDE.md` in the repo before changing it):
  - Never run `dotnet ef migrations add` unless the user explicitly asks. When asked, run it
    inside `RL.DB`: `dotnet ef migrations add <Name> --output-dir "Migrations/<yyyyMM>"`.
  - New or changed API handlers, background jobs, sync flows and exception handling must use
    the Dev Console error capture described in `RL.Auth/DevConsole.md#adding-error-logging`.
    Background jobs use `BackgroundJobLogScope`; log with
    `_logger.LogError(ex, "Stable template {Field}", value)`. No per-feature log tables.
  - Queue consumers follow `RL.Common/Services/RabbitMQRetry.md` (three attempts, delayed
    retry, confirmed transfer before ACK, durable DLQ).
  - Never log credentials, tokens, cookies, raw bodies or queue payloads.
- Social v2 backend docs: `RL.Social/SocialV2Publishing.md`, `SocialV2Dashboard.md`,
  `ProfileSnapshots.md`, `SocialV1Migration.md`. AI agent runtime: `RL.AIAgent/AgentRuntime.md`.
- Tests: `RL.Auth.Test`, `RL.Social.Test`, `RL.Agents.Test`, `RL.GA.Test`, `RL.Birdeye.Test`,
  `RL.Commont.Test`. Run the projects relevant to the change with `dotnet test`.
- CI builds on `develop` and `staging`.

### Frontend (`rocket-level-frontend`)

- Node 22.12+, Yarn Classic 1.22.22. Commit `yarn.lock`; never use npm to install.
- Source in `src/` (`apis`, `components`, `features`, `pages`, `states`, `services`, `hooks`,
  `routing.tsx`). Auth configuration in `src/aws-config.js`.
- Environment files: `.env.local`, `.env.development`, `.env.staging`, `.env.production`.
  Run with `yarn start:local` (port 3000).
- Rules (read `AGENTS.md`): use the shared HTTP client `src/apis/http-client.tsx` and the
  Dev Console helpers in `src/utils/dev-console.ts`. Do not add global listeners or report
  the same failure twice. Unexpected caught non-HTTP errors call
  `reportBrowserError({ kind: "App", message, stackTrace })` once. Never report tokens,
  cookies, headers or bodies.
- Checks: `yarn typecheck`, `yarn test` (or a single suite such as `yarn test:social-v2`),
  `yarn build`, `yarn format:check`.
- The frontend has no release pull requests; feature work merges to `staging`.

### Social Connector (`rl-social-connector`)

- Solution: `RL.Connector.slnx`. Projects: `RL.Connector` (API), `RL.Connector.Domain`,
  `RL.Connector.Infrastructure`, `RL.Connector.Workers` (durable job host),
  `RL.Connector.Test`.
- Read `AGENTS.md`, `.specify/memory/constitution.md`, `docs/architecture.md` and
  `docs/add-provider.md` before changing it. Provider docs: `docs/<provider>-provider.md`.
  Configuration: `ENVIRONMENT.md`.
- Key rules (full list in its `AGENTS.md` and constitution):
  - Services use named repository methods through `IRepository` / `IUnitOfWork`; no
    DbContext, IQueryable or raw SQL outside repositories; LINQ only, never `FromSql` or
    `ExecuteSql`. One repository file per entity, injected into UnitOfWork through DI.
  - Every API request and response is a named `...ViewModel` in `RL.Connector/ViewModels`,
    one per file. Any API change updates OpenAPI metadata and the bundled API docs in the
    same change.
  - Providers are `ISocialProvider` (and `ISocialPublisher`) adapters registered through DI.
    Controllers stay provider-neutral. Advertise only implemented capabilities.
  - Preserve tenant membership checks, browser-bound single-use OAuth state, encrypted
    credentials, row locks and revision checks. Never trust client-supplied ownership.
  - Released migrations are immutable; schema changes are additive. Never reset the
    connector database or the backend database.
  - New deploy environment variables go into the explicit allowlist with validation.
  - Format: four-space indentation, braces on their own lines, one statement per line.
    Run `dotnet format RL.Connector.slnx`.
- Tests: `dotnet test RL.Connector.slnx --configuration Release`,
  `dotnet format RL.Connector.slnx --verify-no-changes`,
  `python3 -m unittest discover -s tools/connector -p 'test_*.py'`. PostgreSQL tests use only a
  disposable localhost database (`CONNECTOR_TEST_POSTGRES`), started with
  `docker compose -f tools/RL.Connector.Spike/compose.yml up -d postgres`.
- Never publish or revoke real social content or accounts, and never deploy infrastructure, as
  part of development or tests.
- Its existing specs (001 to 006) stay in `rl-social-connector/specs/`. Read them for history;
  new specs go in this workspace.

### AI Agent Worker (`rl-ai-agent-worker`)

- Entry point `main_dynamic.py` (`entrypoint(ctx: JobContext)`); group mode `main_group.py`.
  Layers: `framework/`, `domain/`, `application/`, `interfaces/`. Fetches agent configuration
  from the RocketLevel API (backend `RL.AIAgent`).
- Read its `CLAUDE.md`, `.specify/memory/constitution.md` and `ARCHITECTURE.md` before
  changing it. Key rules:
  - A new LLM action updates all registration points together: class extending `BaseAction`
    or `BaseHTTPAction` in `framework/livekit/actions/<name>_action.py`,
    `RaaAgentActionType` value and `DEFAULT_ACTION_DESCRIPTIONS` entry in `base_action.py`,
    `_TYPE_MAP` in `registry.py`, export in `actions/__init__.py`, and
    `docs/actions/<name>_action.md`.
  - Constants go in `framework/config/constants.py`. Agent-level settings are injected by
    `_inject_*` functions in `framework/services/agent_config_parser.py`.
  - Logging uses `extra={}` (no f-strings in messages); truncate logged HTTP bodies to 2000
    characters; log before and after every HTTP call.
  - Action results: `{"error": "snake_case_code", ...}` or `{"status": "success", "<key>": ...}`.
    Use `except Exception:` with `self.logger.exception(...)`; never a bare `except:`.
- Tests: `uv run pytest`. Use the `action-unit-testing` and `livekit-agents` skills when they
  apply.
- Its existing specs (001 to 008) stay in `rl-ai-agent-worker/specs/`.

### AI Dashboard Backend (`rl-ai-agent-dashboard-be`)

- Code in `backend/rldashboard` (`api`, `services`, `repositories`, `models`, `settings`).
  Migrations with Alembic in `backend/alembic`. The analytics assistant prompt is
  `dynamic_dashboard_instructions.md`.
- Docs: `backend/docs/architecture.md`, `running-locally.md`, `testing.md`, `deployment.md`.
- Run with `docker compose up` (API on port 7378). Tests: `cd backend && uv run pytest`.
- Authentication uses AWS Cognito embed tokens; it is embedded in the frontend, so
  `ALLOWED_ORIGINS` and `ALLOWED_FRAME_ANCESTORS` matter for cross-repo changes.

## How the systems connect

- Browser to backend: the frontend calls the backend through the API gateway
  (`/auth/...`, `/social/...` and so on).
- Backend and Social Connector: the backend sends commands and profile snapshots to the
  connector over RabbitMQ (inbox and transactional outbox). The backend reads connector data
  through read-only views in the connector `connector` schema
  (`rl-social-connector/docs/backend-read-contract.md`). The backend mirrors the connector
  publishing catalog through a shared fixture. Social v2 changes therefore usually touch
  connector, backend and frontend together.
- Backend and AI Agent Worker: the worker reads agent configuration from the backend
  RocketLevel API (`RL_API_URL`) and calls the notification API for SMS, email and webhook
  actions. A new action type needs matching backend and frontend configuration support.
- Frontend and AI Dashboard: the frontend embeds RLDashboard and passes a Cognito token.
- Media for publishing is a public S3 URL from backend `Media.Url`.

## Spec Kit workflow in this workspace

Use `/speckit-specify`, then optionally `/speckit-clarify`, then `/speckit-plan`,
`/speckit-tasks`, optionally `/speckit-analyze`, and `/speckit-implement`.

- Specs, plans and tasks are written in this workspace under `specs/NNN-short-name/`. The
  workspace is a local git repository on `main` with no remote, used only to version specs.
  Spec Kit's git extension is not installed, so it does not create branches here; the active
  feature is recorded in `.specify/feature.json`. Do not create feature branches in the
  workspace; commit specs on `main` when the user asks. Never add a remote to the workspace
  or push it to Bitbucket or anywhere else; it stays local only.
- `/speckit-specify`: before writing, read the code and docs in each repository the feature
  touches. List the affected repositories in the spec. Keep the spec about behaviour, not code.
- `/speckit-plan`: the plan must have an "Affected repositories" section naming each repository,
  its absolute path, the projects or folders changed, and which repository rules apply. The
  Constitution Check covers this workspace constitution plus each affected repository's
  constitution or `AGENTS.md` / `CLAUDE.md`. Put contracts between repositories (HTTP,
  RabbitMQ messages, read views, shared fixtures) in `contracts/`.
- `/speckit-tasks`: start each task description with its repository in brackets, for example
  `[connector]`, `[backend]`, `[frontend]`, `[worker]`, `[dashboard]`, and use absolute file
  paths. Order tasks so producers of a contract land before consumers.
- `/speckit-implement`: edit the sibling repositories directly by absolute path. Run each
  touched repository's own tests and formatters (listed above) before marking its tasks done.
  Update each repository's docs and API documentation when its contract changes.
- After `/speckit-implement`, always run the `code-review` skill automatically, once per
  repository the feature changed (feature branch diff against `origin/staging`). Fix the real
  problems it reports, then rerun that repository's tests and formatters before reporting the
  feature as done. `.specify/extensions.yml` registers this as a mandatory `after_implement`
  hook. Never use the max or ultra review levels unless the user asks.

## Git rules for the code repositories

- Never commit or push unless the user asks.
- Default working branch is `staging`; `master` is production; releases use
  `release/<version>` branches.
- A new spec feature gets a branch named after its spec directory (for example
  `007-some-feature`) in each repository it changes, created from an up-to-date
  `origin/staging`. Check that no branch with that name already exists. Do not create extra
  `fix/...` branches for a feature that already has a branch.
- Release pull requests: when the user asks, cut `<feature-branch>-release` from the named
  `origin/release/<version>` branch and cherry-pick only the feature commits. Never merge a
  feature branch into a release branch, because staging is far ahead of release. The frontend
  gets no release pull request.
- Commit author and committer must be `Thanh Nguyen <Thanh.Nguyen@rocketlevel.com>` in every
  repository. Pass it explicitly if the repository config differs.
- Commit subjects start with a Conventional Commits type: `feat:`, `fix:`, `docs:`, `test:`,
  `refactor:`, `chore:`, `perf:` or `ci:`, with an optional scope such as `fix(linkedin):`.
  Commit separately in each repository.

## Safety

- Never reset, drop or recreate any shared database (backend MySQL, connector PostgreSQL,
  dashboard PostgreSQL). Database tests use disposable localhost databases only.
- Never put secrets in code, logs, docs, specs, fixtures or snapshots. Do not copy values from
  `.env*` files into specs; refer to variable names only.
- Never publish or revoke real social content, place real calls, send real SMS or email, or
  deploy infrastructure while developing or testing.
- Use official provider documentation for third-party APIs and record sources in the spec or
  research notes.
