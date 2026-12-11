# Implementation Plan: Fix Google Business Profile Call-to-Action Publishing

**Branch**: `003-social-publishing-all-platforms` (backend) | **Date**: 2026-12-11 |
**Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/001-fix-gbp-cta-buttons/spec.md`

## Summary

Google Business Profile posts with an "Add A Button" call-to-action fail because the web app
stores button types in lowercase Social v1 form (`learn_more`, `call`, …), the backend forwards
them unchanged, and the Social Connector accepts only Google's uppercase values. Separately,
the backend asks for a link on "Call Now" because it compares `"CALL"` case-sensitively.

The fix is confined to the backend. One small helper normalises the stored button type to
Google's value once, in `SocialV2CommandMapping`, which feeds both the publish command and the
publish validator. The validator then checks the normalised value against Google's six types,
exempts `CALL` from the link rule, and reports unknown values as a new per-platform rule. Offer
and Photo/Video posts stop carrying a button, because Google has no button on either. No
schema change, no data migration and no connector or frontend change.

## Technical Context

### backend — `/Users/thanhnguyen/rocket-level-backend`

**Language/Version**: C# on .NET 8

**Primary Dependencies**: ASP.NET Core, EF Core (Pomelo MySQL); xUnit for tests

**Storage**: backend MySQL (`Sv2PlatformContent.GmbActionType`, string, unchanged)

**Testing**: `dotnet test RL.Social.Test/RL.Social.Test.csproj --filter "FullyQualifiedName~SocialV2CommandMappingTests|FullyQualifiedName~SocialV2PublishValidatorTests|FullyQualifiedName~SocialV2PublishRulesContractTests"`,
then the whole `RL.Social.Test` project.

**Constraints**: the connector contract (`SocialCommand` v2 `callToAction.actionType`) stays
Google's uppercase values; the publishing rules fixture must keep matching the connector.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### Workspace constitution (`.specify/memory/constitution.md`, Principles I-VI)

- **I. Repository rules govern code**: PASS. Only the backend changes; its rules are listed below.
- **II. Explicit cross-repository contracts**: PASS. The backend-to-connector value set is
  written in [contracts/gbp-call-to-action.md](contracts/gbp-call-to-action.md). The contract
  does not change; the backend starts honouring it. The connector is the consumer and needs no
  deploy.
- **III. Security and tenant isolation**: PASS. No access, credential or logging change.
- **IV. Safe data evolution**: PASS. No migration; stored values are converted when read.
- **V. Safe verification**: PASS. Unit tests only; staging checks use the test location and
  content the user owns (client 51). No production publishing.
- **VI. Honest documentation**: PASS. `RL.Social/SocialV2Publishing.md` gains the new rule and
  the normalisation note in the same change.

### Repository rules

| Repository | Rules source | Rules that apply to this feature | Status |
|------------|--------------|----------------------------------|--------|
| backend | `rocket-level-backend/AGENTS.md`, `CLAUDE.md` | No EF migration (none needed). Dev Console logging only for new handlers or jobs (none added). Never log credentials or bodies (no logging added). | PASS |
| backend (Social v2) | `RL.Social/SocialV2Publishing.md` | Rules in `SocialV2PublishRules` must equal the connector fixture (unchanged). Validation errors are `{platform, rule}` (new rule follows this shape). | PASS |
| workspace | `CLAUDE.md`, `docs/decisions.md` | Social v2 publishing fixes go on `003-social-publishing-all-platforms`; commit identity and `fix:` prefix; commit only when asked. | PASS |

Post-design re-check: PASS (no violations; Complexity Tracking not needed).

## Project Structure

### Documentation (this feature)

```text
specs/001-fix-gbp-cta-buttons/
├── plan.md              # This file
├── research.md          # Phase 0: root cause confirmation and decisions
├── data-model.md        # Phase 1: button value mapping, no schema change
├── quickstart.md        # Phase 1: how to verify locally and on staging
├── contracts/
│   └── gbp-call-to-action.md
└── tasks.md             # Phase 2 (/speckit-tasks)
```

## Affected Repositories

| Key | Repository | Projects / folders changed | Branch | Tests to run |
|-----|------------|----------------------------|--------|--------------|
| backend | `/Users/thanhnguyen/rocket-level-backend` | `RL.Social/Services/V2`, `RL.Social.Test`, `RL.Social/SocialV2Publishing.md` | `003-social-publishing-all-platforms` | `dotnet test RL.Social.Test/RL.Social.Test.csproj` |

Not changed: `rl-social-connector` (contract consumer, already correct),
`rocket-level-frontend` (keeps sending lowercase values; the backend accepts any case).

### Source code per repository

```text
/Users/thanhnguyen/rocket-level-backend/
├── RL.Social/Services/V2/
│   ├── SocialV2GoogleBusinessButtons.cs   (new) Google button types, Normalize(), IsKnown()
│   ├── SocialV2CommandMapping.cs          BusinessLocationOptions: normalise; no button on OFFER or PHOTO_VIDEO
│   └── SocialV2PublishValidator.cs        CheckBusinessLocation: unknown type rule; CALL exempt from link
├── RL.Social/SocialV2Publishing.md        document normalisation and the new rule
└── RL.Social.Test/
    ├── SocialV2CommandMappingTests.cs     every web-app value maps to Google's value
    └── SocialV2PublishValidatorTests.cs   Call Now without link passes; unknown value rejected; Photo/Video ignores stale button
```

### Branch preparation

`origin/003-social-publishing-all-platforms` (2c70ce17c) is 152 commits behind `origin/staging`
and 0 ahead, so it is fully merged into staging. The lines this fix touches are identical on
both branches (staging only differs in GBP event time conversion and a legacy read-only
readiness blocker), so the fix applies cleanly and merges back into staging without conflict.
Switch the local backend checkout from `staging` to `003-social-publishing-all-platforms` and
confirm it equals `origin/003-social-publishing-all-platforms` before editing.

## Cross-Repository Contracts

| Contract | Producer | Consumer(s) | Type | File | Backward compatible? |
|----------|----------|-------------|------|------|----------------------|
| GBP `callToAction.actionType` in `SocialCommand` v2 publish | backend | connector | RabbitMQ message field | `contracts/gbp-call-to-action.md` | Yes: contract unchanged; backend starts sending the documented values |
| `publish_validation_failed` rule `call_to_action_not_supported` | backend | frontend | HTTP 422 `errors[{platform, rule}]` | `contracts/gbp-call-to-action.md` | Yes: additive rule; the web app already renders any rule text |

## Deploy Order

Backend only. No connector or frontend deploy, no environment variable and no migration. After
the backend reaches staging (merge `003-social-publishing-all-platforms` into `staging`),
republish content 742 and run the quickstart checks. Posts already scheduled pick up the fix
automatically, because the backend builds the connector command when a schedule fires.

## Complexity Tracking

Not needed: no constitution violations.
