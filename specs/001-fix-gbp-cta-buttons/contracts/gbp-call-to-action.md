# Contract: Google Business Profile call-to-action

## 1. Backend to Social Connector (existing contract, unchanged)

Message: `SocialCommand` v2 publish, platform `google_business_profile`, field
`options.googleBusinessProfile.callToAction`.

```json
{
  "callToAction": {
    "actionType": "LEARN_MORE",
    "url": "https://example.com/book"
  }
}
```

- `actionType` MUST be one of `BOOK`, `ORDER`, `SHOP`, `LEARN_MORE`, `SIGN_UP`, `CALL`
  (Google `ActionType`, uppercase, exact).
- `url` MUST be an absolute https URL, except for `CALL`, where it is omitted.
- `callToAction` is omitted when there is no button, for `OFFER` posts and (new) for
  Photo/Video posts (`isPhotoVideo: true`).
- Consumer behaviour (connector, unchanged): any other `actionType` value fails the job with
  `publish_validation_failed`.

Producer change in this feature: the backend now converts stored values to this form instead of
forwarding them as stored. Source of the value set:
https://developers.google.com/my-business/reference/rest/v4/accounts.locations.localPosts#ActionType

## 2. Backend to web app (additive)

Response: HTTP 422 from save-for-publishing, schedule and publish endpoints.

```json
{
  "title": "publish_validation_failed",
  "errors": [
    { "platform": "google_business_profile", "rule": "call_to_action_not_supported" }
  ]
}
```

- New rule `call_to_action_not_supported`: the stored button type is not None and not one of
  the six types above, on an Update or Event post.
- Changed behaviour of the existing rule `call_to_action_url_required`: no longer raised for
  Call Now in any letter case.
- The web app renders rules generically ("Google Business Profile: call to action not
  supported"); no web app change is required.
