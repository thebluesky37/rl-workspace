# Spec history

Specs written before this workspace existed live inside the repositories. Read the relevant
ones before specifying a feature in the same area: they hold earlier decisions, contracts and
provider research. New specs go in this workspace under `specs/`.

Each folder has `spec.md`, `plan.md`, `research.md`, `data-model.md`, `tasks.md` and usually
`contracts/`. "Repos touched" comes from each plan and tasks list.

## Social Connector specs

Folder: `/Users/thanhnguyen/rl-social-connector/specs/`

| Spec | Created | Repos touched | Summary |
|------|---------|---------------|---------|
| `001-twilio-provider` | 2026-11-08 | connector | Twilio provider. OAuth was dropped because Twilio OAuth apps give no phone number access. |
| `002-linkedin-oauth-provider` | 2026-11-09 | connector | LinkedIn connection through an OAuth app, kept simple for the first release. |
| `003-social-publishing-all-platforms` | 2026-11-26 | connector, backend (`RL.Social`), frontend | Social v2 publishing for all seven platforms: media pipeline, Instagram, TikTok, YouTube and Ayrshare v1 option parity. See `docs/decisions.md`. |
| `004-custom-action-dynamic-variables` | 2026-12-03 | frontend, backend (`RL.AIAgent`), worker | Row-based custom action parameter builder; each parameter filled by the AI or from a dynamic variable. Spec is stored in the connector repo but the work is in other repos. |
| `005-social-v1-data-migration` | 2026-12-08 | backend (`RL.Social`, `RL.Auth`), connector | Migrate Social v1 published, draft and scheduled posts to Social 2.0 without disrupting schedules. |
| `006-durable-profile-avatars` | 2026-12-09 | backend (`RL.Social`), connector | Copy each connected account's profile image into RocketLevel storage so avatars do not expire. |

## AI Agent Worker specs

Folder: `/Users/thanhnguyen/rl-ai-agent-worker/specs/`

| Spec | Created | Repos touched | Summary |
|------|---------|---------------|---------|
| `001-call-sentiment-webhook` | 2026-07-08 | worker | Add `user_sentiment` (positive, negative, neutral, unknown) to the end-call webhook, computed by an AI model from the conversation. |
| `002-accurate-call-end-timestamp` | 2026-07-08 | worker | Compute `end_timestamp` when the session closes, not when the webhook is sent. |
| `003-fix-missed-greeting` | 2026-07-08 | worker | Callers on Twilio SIP missed the agent's first sentence; fix greeting timing. |
| `004-backchanneling` | 2026-07-18 | worker | Voice agent backchanneling (short acknowledgements while the caller speaks). |
| `005-custom-pronunciation` | 2026-07-27 | worker, backend | Administrator-configured pronunciations delivered through the for-worker API and applied in speech. |
| `006-multi-kb-fallback` | 2026-08-07 | worker | Query knowledge bases in order until one answers; trace which one answered. |
| `007-conversation-memory` | 2026-09-27 | worker, backend | Recognise returning GHL leads and load contact fields and call history before the call starts. |
| `008-text-chat-mode` | 2026-10-05 | worker, frontend | Text-only agent sessions with no STT, TTS, audio or recording. |

## Workspace specs

New specs live in `/Users/thanhnguyen/rl-workspace/specs/`. Add a row here when a workspace
spec is completed so this file stays the single index.

| Spec | Created | Repos touched | Summary |
|------|---------|---------------|---------|
| [002-social-v2-post-metrics](../specs/002-social-v2-post-metrics/spec.md) | 2026-12-11 | connector, backend, frontend | Per-post likes, comments, shares, views, reach, saves and reactions for Instagram, Facebook, TikTok, YouTube and LinkedIn Pages behind per-provider flags; age-based refresh; deleted posts retire. Implemented on branch `002-social-v2-post-metrics` in all three repos and merged to `staging` through connector PRs #47, #49–#53, backend #1111–#1112 and frontend #1072. Decisions in `implementation-decisions.md`. |
