---

description: "Tasks for fixing Google Business Profile call-to-action publishing"
---

# Tasks: Fix Google Business Profile Call-to-Action Publishing

**Input**: Design documents from `specs/001-fix-gbp-cta-buttons/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/gbp-call-to-action.md,
quickstart.md

**Tests**: Requested by the spec (Acceptance: unit tests for all seven dropdown values through
validation and mapping). Write each story's tests first and confirm they fail before the fix.

**Organization**: Tasks are grouped by user story. Only the backend changes.

## Format: `[ID] [P?] [Story] [repo] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: US1 to US4 from spec.md
- **[repo]**: every task here is `[backend]` (`/Users/thanhnguyen/rocket-level-backend`)
- Paths are absolute

Shorthand used below (always expand to the full path when editing):

- `MAPPING` = `/Users/thanhnguyen/rocket-level-backend/RL.Social/Services/V2/SocialV2CommandMapping.cs`
- `VALIDATOR` = `/Users/thanhnguyen/rocket-level-backend/RL.Social/Services/V2/SocialV2PublishValidator.cs`
- `BUTTONS` = `/Users/thanhnguyen/rocket-level-backend/RL.Social/Services/V2/SocialV2GoogleBusinessButtons.cs`
- `MAPPING_TESTS` = `/Users/thanhnguyen/rocket-level-backend/RL.Social.Test/SocialV2CommandMappingTests.cs`
- `VALIDATOR_TESTS` = `/Users/thanhnguyen/rocket-level-backend/RL.Social.Test/SocialV2PublishValidatorTests.cs`
- `TEST_PROJECT` = `/Users/thanhnguyen/rocket-level-backend/RL.Social.Test/RL.Social.Test.csproj`

## Cross-Repository Rules

- No other repository changes. The connector contract (contracts/gbp-call-to-action.md §1) is
  unchanged; the backend starts sending the documented uppercase values.
- No EF migration, no new handler or background job, no logging change.
- No task commits or pushes. Commits happen only when the user asks, on
  `003-social-publishing-all-platforms`, with a `fix:` subject and the identity in
  `docs/decisions.md`.

---

## Phase 1: Setup

**Purpose**: Put the backend checkout on the right branch and confirm the starting point.

- [X] T001 [backend] In /Users/thanhnguyen/rocket-level-backend, check `git status --short` is empty (stop and ask the user if not), `git fetch origin`, `git switch 003-social-publishing-all-platforms`, and confirm `git rev-parse HEAD` equals `git rev-parse origin/003-social-publishing-all-platforms`; set `git config --local user.email` to `Thanh.Nguyen@rocketlevel.com` and `user.name` to `Thanh Nguyen` if missing
- [X] T002 [backend] Run `dotnet test TEST_PROJECT --filter "FullyQualifiedName~SocialV2CommandMappingTests|FullyQualifiedName~SocialV2PublishValidatorTests|FullyQualifiedName~SocialV2PublishRulesContractTests"` in /Users/thanhnguyen/rocket-level-backend and record the baseline (all should pass)
- [ ] T003 [backend] Ask the user to confirm that staging content 742 (client 51) has an "Add A Button" value other than "None"; if it is "None", stop and report that research.md R1 needs re-investigation

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: The single normalisation helper used by mapping and validation.

- [X] T004 [backend] Create BUTTONS: `public static class SocialV2GoogleBusinessButtons` in namespace `RL.Social.Services.V2`, with `public const string Call = "CALL";`, a private static `HashSet<string>` of Google types `BOOK, ORDER, SHOP, LEARN_MORE, SIGN_UP, CALL` (ordinal comparer), `public static string? Normalize(string? stored)` that returns null when `stored` is null, white space, or equals `"None"` ignoring case, and otherwise returns `stored.Trim().ToUpperInvariant()`, and `public static bool IsSupported(string normalized)` that returns set membership. Add a comment linking https://developers.google.com/my-business/reference/rest/v4/accounts.locations.localPosts#ActionType and noting the web app stores lowercase Social v1 values. Four-space indentation, braces on their own lines

**Checkpoint**: Helper compiles (`dotnet build /Users/thanhnguyen/rocket-level-backend/RL.Social/RL.Social.csproj`).

---

## Phase 3: User Story 1 - Publish a post with a link button (Priority: P1) 🎯 MVP

**Goal**: Book, Order Online, Buy, Learn More and Sign Up publish on Update and Event posts,
with or without images.

**Independent Test**: Mapping turns each stored web app value into Google's value; the
validator accepts each with an https link.

### Tests for User Story 1 (write first, confirm they fail)

- [X] T005 [P] [US1] [backend] In MAPPING_TESTS add `[Theory]` `GoogleBusinessButtonsAreSentAsGoogleValues` with `InlineData` pairs `("book","BOOK")`, `("order","ORDER")`, `("shop","SHOP")`, `("learn_more","LEARN_MORE")`, `("sign_up","SIGN_UP")`: build `Sv2PlatformContent { Platform = PlatformEnum.GMB, Post = "Hello", GmbPostType = GmbPostType.STANDARD, GmbActionType = stored, GmbActionUrl = "https://example.com" }`, call the file's existing `Apply` helper, and assert `Options!.GoogleBusinessProfile!.CallToAction!.ActionType == expected` and `Url == "https://example.com"`
- [X] T006 [P] [US1] [backend] In MAPPING_TESTS add `[Fact]` `GoogleBusinessEventSendsTheNormalisedButton`: an EVENT post with title, start and end (follow the existing `GoogleBusinessEventKeepsTheCallToActionAndPhotoVideoTheCategory` setup), `GmbActionType = "sign_up"` and an https URL maps to `CallToAction.ActionType == "SIGN_UP"`
- [X] T007 [P] [US1] [backend] In VALIDATOR_TESTS add `[Theory]` `GoogleBusinessLinkButtonsWithHttpsLinkArePublishable` over `"book","order","shop","learn_more","sign_up"`: a GMB STANDARD post with `Post = "Hello"`, one `Sv2ContentMedia { MediaUrl = "https://bucket.s3.amazonaws.com/a.jpg" }`, the button and `GmbActionUrl = "https://example.com"` returns no errors from `SocialV2PublishValidator.Errors`
- [X] T008 [US1] [backend] Run the US1 tests with `dotnet test TEST_PROJECT --filter "FullyQualifiedName~SocialV2CommandMappingTests|FullyQualifiedName~SocialV2PublishValidatorTests"` and confirm T005 and T006 fail with the lowercase value (this reproduces the staging bug)

### Implementation for User Story 1

- [X] T009 [US1] [backend] In MAPPING `BusinessLocationOptions`, replace the `callToAction` construction so the type comes from `SocialV2GoogleBusinessButtons.Normalize(target.GmbActionType)`: when it returns null there is no call-to-action, otherwise build `new SocialCommandCallToAction { ActionType = normalized, Url = NullIfBlank(target.GmbActionUrl) }`. Keep the early `return null` for a STANDARD post with no button and no category, and keep dropping the button for OFFER
- [X] T010 [US1] [backend] Re-run the T008 command; T005, T006 and T007 pass and the earlier GBP mapping tests (`GoogleBusinessStandardWithoutButtonSendsNoOptions`, `GoogleBusinessOfferMovesTitleAndDatesToEventAndDropsCallToAction`) still pass

**Checkpoint**: Link buttons publish; this alone fixes content 742 if it uses one of them.

---

## Phase 4: User Story 2 - Publish a post with the "Call Now" button (Priority: P1)

**Goal**: "Call Now" (stored as `call`) is accepted without a link and sent as `CALL`.

**Independent Test**: The validator returns no errors for `call` without a link on Update and
Event posts; mapping sends `CALL` with no URL.

### Tests for User Story 2 (write first, confirm they fail)

- [X] T011 [P] [US2] [backend] In VALIDATOR_TESTS add `[Theory]` `GoogleBusinessCallNowNeedsNoLink` over `GmbPostType.STANDARD` and `GmbPostType.EVENT`: GMB post with `Post = "Hello"`, `GmbActionType = "call"`, no `GmbActionUrl`; for EVENT also set `GmbTitle` and ordered `GmbStartDate`/`GmbEndDate` as in `GoogleBusinessEventNeedsTitleAndOrderedDates`; assert `Errors` is empty
- [X] T012 [P] [US2] [backend] In VALIDATOR_TESTS add `[Fact]` `GoogleBusinessLinkButtonWithoutLinkIsRejected`: STANDARD post with `GmbActionType = "learn_more"` and no URL returns a single error `{ Platform = "google_business_profile", Rule = "call_to_action_url_required" }`
- [X] T013 [P] [US2] [backend] In MAPPING_TESTS add `[Fact]` `GoogleBusinessCallNowIsSentWithoutUrl`: STANDARD post with `GmbActionType = "call"` and `GmbActionUrl = "https://ignored.example"` maps to `ActionType == "CALL"`; then change the existing `GoogleBusinessEventKeepsTheCallToActionAndPhotoVideoTheCategory` input from `"CALL"` to `"call"` and keep its `"CALL"` assertion
- [X] T014 [US2] [backend] Run the T008 command and confirm T011 fails with `call_to_action_url_required`

### Implementation for User Story 2

- [X] T015 [US2] [backend] In VALIDATOR `CheckBusinessLocation`, replace the `AddIf(... options.CallToAction is { ActionType: not "CALL" } action ...)` block with: when `options.CallToAction is { } action`, add `call_to_action_url_required` only if `SocialV2GoogleBusinessButtons.IsSupported(action.ActionType)`, `action.ActionType != SocialV2GoogleBusinessButtons.Call`, and the URL is not an absolute https URL (keep the existing `Uri.TryCreate` check). The value is already normalised by MAPPING, because `Errors` reads options through `SocialV2CommandMapping.Options`
- [X] T016 [US2] [backend] In MAPPING, send no `Url` when the normalised type is `CALL` (set `Url = null`), matching contracts/gbp-call-to-action.md §1
- [X] T017 [US2] [backend] Re-run the T008 command; all US1 and US2 tests pass

**Checkpoint**: All six buttons work for new posts.

---

## Phase 5: User Story 3 - Existing posts publish without editing (Priority: P2)

**Goal**: Rows already stored in any letter case, and Photo/Video posts with a leftover button,
publish without edits or a migration.

**Independent Test**: Mapping handles mixed-case and padded stored values and drops the button
on Photo/Video posts; the validator accepts them.

### Tests for User Story 3 (write first, confirm they fail)

- [X] T018 [P] [US3] [backend] In MAPPING_TESTS add `[Theory]` `GoogleBusinessStoredButtonsInAnyCaseAreNormalised` with `(" Learn_More ","LEARN_MORE")`, `("LEARN_MORE","LEARN_MORE")`, `("Call","CALL")`; and extend `GoogleBusinessStandardWithoutButtonSendsNoOptions` with `InlineData("none")`, `InlineData("NONE")` and `InlineData("  ")`
- [X] T019 [P] [US3] [backend] In MAPPING_TESTS add `[Fact]` `GoogleBusinessPhotoVideoDropsALeftoverButton`: PHOTO_VIDEO post with `GmbCategory = "interior"`, `GmbActionType = "learn_more"`, no URL maps to `IsPhotoVideo == true` and `CallToAction == null`
- [X] T020 [P] [US3] [backend] In VALIDATOR_TESTS add `[Fact]` `GoogleBusinessPhotoVideoIgnoresALeftoverButton`: the same post with one JPEG media returns no errors
- [X] T021 [US3] [backend] Run the T008 command and confirm T019 and T020 fail (the button is still sent and validated)

### Implementation for User Story 3

- [X] T022 [US3] [backend] In MAPPING `BusinessLocationOptions`, change `CallToAction = postType == GmbPostType.OFFER ? null : callToAction` to drop it for both `GmbPostType.OFFER` and `GmbPostType.PHOTO_VIDEO`, and update the comment: Google ignores buttons on offers and the location media API used for Photo/Video has no button
- [X] T023 [US3] [backend] Re-run the T008 command; all US1 to US3 tests pass

**Checkpoint**: Content saved or scheduled before the fix publishes. Scheduled posts need no
extra work: `SocialV2ContentService.DispatchScheduled` maps them when they fire (research.md R7).

---

## Phase 6: User Story 4 - Clear error for an unsupported button value (Priority: P3)

**Goal**: An unknown button value is rejected at save, schedule and publish time with
`call_to_action_not_supported`.

**Independent Test**: The validator returns the new rule for an unknown value on Update and
Event posts, and ignores it on Offer and Photo/Video posts.

### Tests for User Story 4 (write first, confirm they fail)

- [X] T024 [P] [US4] [backend] In VALIDATOR_TESTS add `[Theory]` `GoogleBusinessUnknownButtonIsRejected` over `"visit"` and `"LEARN-MORE"`: STANDARD post with that `GmbActionType` and an https URL returns a single error `{ Platform = "google_business_profile", Rule = "call_to_action_not_supported" }`
- [X] T025 [P] [US4] [backend] In VALIDATOR_TESTS add `[Fact]` `GoogleBusinessOfferIgnoresAnUnknownButton`: OFFER post with title, ordered dates and `GmbActionType = "visit"` returns no errors (follow `GoogleBusinessOfferWithTitleAndDatesIsPublishable`)
- [X] T026 [US4] [backend] Run the T008 command and confirm T024 fails

### Implementation for User Story 4

- [X] T027 [US4] [backend] In VALIDATOR `CheckBusinessLocation`, when `options.CallToAction is { } action` and `!SocialV2GoogleBusinessButtons.IsSupported(action.ActionType)`, add `call_to_action_not_supported` through the existing `AddIf`/`Error` helpers (and skip the URL rule for that value, as T015 already does)
- [X] T028 [US4] [backend] Re-run the T008 command; all tests in both classes pass

**Checkpoint**: All four stories pass their unit tests.

---

## Phase 7: Polish & Cross-Cutting Concerns

- [X] T029 [backend] Update /Users/thanhnguyen/rocket-level-backend/RL.Social/SocialV2Publishing.md: in the "Platform checks" bullet of the validation section, state that Google Business Profile button types are matched case-insensitively and sent as Google's values (`BOOK`, `ORDER`, `SHOP`, `LEARN_MORE`, `SIGN_UP`, `CALL`), that Call Now needs no link, that Offer and Photo/Video posts send no button, and that an unknown type is rejected with `call_to_action_not_supported`. Document only this implemented behaviour
- [X] T030 [backend] Run `dotnet test TEST_PROJECT` in /Users/thanhnguyen/rocket-level-backend; every test passes, including `SocialV2PublishRulesContractTests` (connector fixture unchanged)
- [X] T031 [backend] Run `dotnet format /Users/thanhnguyen/rocket-level-backend/RocketLevel.sln --include RL.Social/Services/V2/SocialV2GoogleBusinessButtons.cs RL.Social/Services/V2/SocialV2CommandMapping.cs RL.Social/Services/V2/SocialV2PublishValidator.cs RL.Social.Test/SocialV2CommandMappingTests.cs RL.Social.Test/SocialV2PublishValidatorTests.cs --verify-no-changes`; fix any reported formatting, touching only these files
- [X] T032 [backend] Show the user `git -C /Users/thanhnguyen/rocket-level-backend diff --stat` and the test results, and propose the commit `fix(social): send Google Business Profile buttons in Google's format`; commit only after the user agrees
- [ ] T033 After the user merges `003-social-publishing-all-platforms` into `staging` and the backend deploys, walk the user through the six staging checks in specs/001-fix-gbp-cta-buttons/quickstart.md §2 and record the results in this file

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: T001 first; T002 and T003 after T001.
- **Foundational (Phase 2)**: T004 after Setup; blocks every story.
- **US1 (Phase 3)**: after T004.
- **US2 (Phase 4)**: after T009 (T016 edits the same mapping block); T015 edits VALIDATOR.
- **US3 (Phase 5)**: after T009 (T022 edits the same mapping block).
- **US4 (Phase 6)**: after T015 (same validator block).
- **Polish (Phase 7)**: after all stories.

### Within Each User Story

- Tests first and confirmed failing, then implementation, then re-run.
- MAPPING edits (T009, T016, T022) are sequential; VALIDATOR edits (T015, T027) are
  sequential.

### Parallel Opportunities

- Test-writing tasks marked [P] within a story touch different test methods and can be written
  together: T005, T006, T007; T011, T012, T013; T018, T019, T020; T024, T025.
- T029 (docs) can be written while tests run.

## Parallel Example: User Story 1

```text
T005 mapping theory for five link buttons   (SocialV2CommandMappingTests.cs)
T006 event mapping fact                      (SocialV2CommandMappingTests.cs)
T007 validator theory with https links       (SocialV2PublishValidatorTests.cs)
```

## Implementation Strategy

### MVP First (User Story 1)

1. Phase 1 and Phase 2.
2. Phase 3 (US1). This already fixes every link button, including content 742 if it uses one.
3. Validate with the US1 tests.

### Incremental Delivery

1. US1: link buttons.
2. US2: Call Now (same release; both are P1).
3. US3: stored mixed-case values and Photo/Video leftovers.
4. US4: clear error for unknown values.
5. Polish, then one commit on `003-social-publishing-all-platforms` when the user asks.

## Notes

- All work is in one repository and two production files plus one new file, so the whole
  feature fits one commit.
- Do not change the connector or the web app. Do not rewrite stored `GmbActionType` values.

## Implementation Log (2026-12-11)

- T008: the six US1 mapping tests failed with the lowercase values before the fix, reproducing
  the staging bug.
- T014: `GoogleBusinessCallNowNeedsNoLink` already passed after T009, because the validator
  reads options through the mapping, which now sends `CALL`. Only
  `GoogleBusinessCallNowIsSentWithoutUrl` failed. T015 still moved the check onto
  `SocialV2GoogleBusinessButtons` so it does not depend on that by accident.
- T030: 367 of 368 `RL.Social.Test` tests pass. The one failure,
  `MediaServiceTest.UploadFromGGDriver_Success` (NullReferenceException; it calls Google Drive
  with a hard-coded token), fails the same way on unchanged
  `origin/003-social-publishing-all-platforms`, so it is pre-existing and unrelated.
- T031: no formatting issues except `ENDOFLINE`. The backend `.editorconfig` asks for CRLF but
  every committed file uses LF (282 such errors on unchanged files), so the new code keeps LF to
  match the repository.
- T003: still waiting for the user to confirm that content 742 has a button other than "None".
- T032: committed as backend `eb754c546` on `003-social-publishing-all-platforms` after a /simplify pass (mapping tests now share a `GoogleBusinessUpdateOptions` helper; 71/71 targeted tests pass). Not pushed.
