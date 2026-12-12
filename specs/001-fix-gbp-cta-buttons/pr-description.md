## Fix Google Business Profile posts with a button failing to publish

### Why we need this

On staging, Google Business Profile (GBP) posts fail with "The post does not meet the Google
Business Profile requirements" whenever the user picks any **Add A Button** option other than
"None" (Book, Order Online, Buy, Learn More, Sign Up, Call Now). It was first reported as "posts
with an image fail", but the image is not the cause: a text-only post with a button fails the
same way, and an image post with "None" publishes.

Evidence: client 51, content 742. Connector worker log:
`Social job attempt ended. Provider=google Capability=gbp State=Failed ErrorCode=publish_validation_failed` on attempt 1,
so the connector rejected the post before calling Google.

### Root cause

- The web app stores button types in the Social v1 (Ayrshare) lowercase form: `book`, `order`,
  `shop`, `learn_more`, `sign_up`, `call`.
- The backend copied `GmbActionType` into the connector command unchanged.
- The connector accepts only Google's values (`BOOK`, `ORDER`, `SHOP`, `LEARN_MORE`, `SIGN_UP`,
  `CALL`), compared case-sensitively, so it failed every post with a button.
- Separately, `SocialV2PublishValidator` asked for a link on Call Now because it compared
  `"CALL"` case-sensitively, so "Call Now" was rejected at save time with
  `call_to_action_url_required`.
- Text-only posts with "None" never hit this check, which is why they still published.
- Existing tests used uppercase values, so they never exercised what the web app sends.

### What changes

- New `SocialV2GoogleBusinessButtons` converts the stored type to Google's value (trimmed,
  case-insensitive; blank or `None` means no button).
- `SocialV2CommandMapping` uses it, so the connector receives Google's values. Call Now is sent
  without a link. Offer posts (unchanged) and Photo/Video posts (new) send no button, because
  Google has no button on either.
- `SocialV2PublishValidator` reads the same normalised value: Call Now needs no link, the other
  five buttons still need an https link, and any unknown type is rejected up front with the new
  rule `call_to_action_not_supported` instead of failing later in the connector.
- `RL.Social/SocialV2Publishing.md` documents the behaviour.

### What does not change

- No migration and no rewrite of stored values. Posts already saved or scheduled publish
  correctly, because the command is built when the schedule fires.
- No connector or web app change; the connector contract stays Google's uppercase values.
- No change for "None", for other platforms, or for media, category, event or offer rules.

### Tests

- 24 new cases in `SocialV2CommandMappingTests` and `SocialV2PublishValidatorTests` covering every
  value the web app sends, mixed case, None/blank, Call Now without a link, Photo/Video, Offer
  and unknown values. The new mapping tests failed before the fix, reproducing the staging bug.
- Targeted run: 71/71 pass, including `SocialV2PublishRulesContractTests`.
- Full `RL.Social.Test`: 367/368 pass. The one failure,
  `MediaServiceTest.UploadFromGGDriver_Success`, fails identically without this change (it calls
  Google Drive with a hard-coded token) and is unrelated.

### Verify on staging after merge

1. Republish content 742 without editing it: published.
2. Text-only Update post with "Learn More" and an https link: published with the button.
3. Update post with an image and "Call Now", no link: accepted and published.
4. Update post with an image and "None": published (regression check).
5. Event post with "Sign Up" and an https link: published with the button.
6. Offer post: published, no button (regression check).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
