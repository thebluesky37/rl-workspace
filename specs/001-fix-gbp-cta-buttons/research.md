# Research: Fix Google Business Profile Call-to-Action Publishing

## R1. Root cause of `publish_validation_failed`

- **Decision**: The failure is the connector's Google Business Profile option check rejecting a
  lowercase call-to-action type.
- **Evidence**:
  - Staging worker log: `Provider=google Capability=gbp State=Failed
    ErrorCode=publish_validation_failed ErrorType=SocialProviderException`, attempt 1.
  - In the connector, the only `SocialProviderException(PublishValidationFailed)` for the `gbp`
    capability is `RequireValidOptions` in
    `RL.Connector.Infrastructure/Providers/Google/GoogleSocialProvider.Publish.cs`. The other
    throw sites belong to other providers or to the API (`SocialJobService`), not the worker.
  - `ValidCallToAction` compares against `BOOK, ORDER, SHOP, LEARN_MORE, SIGN_UP, CALL` with a
    case-sensitive `Contains`.
  - The web app's `GmbActionType` enum (`rocket-level-frontend/src/constants/app.enums.ts`)
    sends `book, order, shop, learn_more, sign_up, call`. The backend copies `GmbActionType`
    unchanged into `SocialCommandCallToAction.ActionType`.
  - Existing backend tests used uppercase values (`"LEARN_MORE"`, `"CALL"`), so they never
    exercised what the web app actually sends.
- **Why text-only posts succeed**: the backend sends no Google Business Profile options for a
  Standard post with no button and no category, and the connector sends a post with no media
  and no options down the plain text path, which skips `RequireValidOptions`.
- **To confirm on staging**: content 742 has a button other than "None". If it does not, stop
  and re-investigate before implementing.

## R2. Where to fix

- **Decision**: Normalise in the backend; keep the connector strict.
- **Rationale**: The connector contract documents Google's values and the connector should not
  accept loosely typed input (workspace constitution II, connector Principle III). Normalising
  at the producer also covers every stored row, including Social v1 migrated content, without
  a migration.
- **Alternatives rejected**:
  - Case-insensitive check in the connector: loosens a published contract and needs a connector
    deploy; the backend would still send non-contract values.
  - Uppercase the frontend enum: does not fix rows already stored or scheduled, and needs a
    frontend deploy plus a data migration.
  - Data migration to uppercase stored values: unnecessary once mapping normalises, and the web
    app would keep writing lowercase values.

## R3. One normalisation point for command and validator

- **Decision**: Normalise inside `SocialV2CommandMapping.BusinessLocationOptions`, using a new
  `SocialV2GoogleBusinessButtons` helper. The validator already reads options through
  `SocialV2CommandMapping.Options`, so it checks exactly what will be sent.
- **Rules**: trim; null, empty or `None` in any case means no button; otherwise uppercase
  invariant. Unknown values are kept (uppercased) so the validator can reject them by name.

## R4. "Call Now" link rule

- **Decision**: The validator exempts `CALL` after normalisation, so `call`, `Call` and `CALL`
  all need no link. The other five types still need an absolute https link.
- **Evidence**: `SocialV2PublishValidator.CheckBusinessLocation` uses the pattern
  `ActionType: not "CALL"`, which is case-sensitive.

## R5. Offer and Photo/Video posts

- **Decision**: Send no button for OFFER (unchanged) and for PHOTO_VIDEO (new), and skip button
  validation for both.
- **Rationale**: Google ignores buttons on offers, and Photo/Video posts are created through the
  location media API, which has no button. Today a stale stored button on a Photo/Video post is
  still sent and validated by the connector, so it could block the post (spec edge case).
- **Alternative rejected**: keep sending it and rely on normalisation. A stale but valid button
  would then pass, but an invalid one would still block a post where the button has no effect.

## R6. Error for unknown values

- **Decision**: Add rule `call_to_action_not_supported` to `publish_validation_failed` for
  Google Business Profile.
- **Rationale**: Follows the existing `{platform, rule}` shape. The web app's
  `features/social-v2/apis/error-message.ts` renders any rule by replacing `_` and `:` with
  spaces, giving "Google Business Profile: call to action not supported" with no frontend
  change.

## R7. Scheduled posts

- **Decision**: No extra work.
- **Evidence**: `SocialV2ContentService.DispatchScheduled` calls `Publish`, which runs
  `ValidateTargets` and `SocialV2CommandMapping.Apply` when the schedule fires. Posts scheduled
  before the fix are mapped with the new code. "Call Now" posts could not be scheduled before
  the fix, because the validator rejected them at schedule time.

## R8. Branch

- **Decision**: `003-social-publishing-all-platforms`, per the user (2026-12-11) and
  `docs/decisions.md`.
- **Finding**: the branch is 152 commits behind staging and 0 ahead; the touched lines are
  identical on both, so there is no conflict risk.
