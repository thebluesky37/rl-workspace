# Quickstart: verify the Google Business Profile button fix

## 1. Local unit tests (backend)

```sh
cd /Users/thanhnguyen/rocket-level-backend
git switch 003-social-publishing-all-platforms
dotnet test RL.Social.Test/RL.Social.Test.csproj \
  --filter "FullyQualifiedName~SocialV2CommandMappingTests|FullyQualifiedName~SocialV2PublishValidatorTests|FullyQualifiedName~SocialV2PublishRulesContractTests"
dotnet test RL.Social.Test/RL.Social.Test.csproj
```

Expected:

- Mapping: each web app value (`book`, `order`, `shop`, `learn_more`, `sign_up`, `call`) is
  sent as its Google value; `None`, null and empty send no button; Offer and Photo/Video posts
  send no button.
- Validator: `call` with no link passes; `learn_more` with no link fails with
  `call_to_action_url_required`; `visit` fails with `call_to_action_not_supported`; a
  Photo/Video post with a stale `learn_more` button passes.
- The publishing rules contract test still passes (connector fixture unchanged).
- Before the fix, the new mapping test for `learn_more` fails, which confirms the root cause.

## 2. Staging checks (after merging 003 into staging and deploying the backend)

Use client 51 and its Google Business Profile test location only.

| # | Post | Expected |
|---|------|----------|
| 1 | Republish content 742 without editing it | Published |
| 2 | Text-only Update post, "Learn More" + https link | Published with a Learn More button |
| 3 | Update post with one JPEG, "Call Now", no link | Accepted at save and published with a Call button |
| 4 | Update post with one image, "None" | Published, no button (regression check) |
| 5 | Event post with title and dates, "Sign Up" + https link | Published with a Sign Up button |
| 6 | Offer post | Published, no button (regression check) |

If check 1 fails with the same `publish_validation_failed` while content 742 has "None"
selected, the root cause in research.md R1 is wrong: stop and re-investigate.

Connector worker logs to confirm: `Social job attempt ended. Provider=google Capability=gbp
State=Succeeded` for each check.
