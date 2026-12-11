# Data Model: Fix Google Business Profile Call-to-Action Publishing

No schema change and no migration.

## Sv2PlatformContent (backend MySQL, existing)

| Field | Type | Use in this feature |
|-------|------|---------------------|
| `Platform` | `PlatformEnum` | Only `GMB` rows are affected |
| `GmbPostType` | `GmbPostType?` | STANDARD (Update), PHOTO_VIDEO, EVENT, OFFER; null means STANDARD |
| `GmbActionType` | `string?` | Stored button type; written by the web app in lowercase, may be null or `None` |
| `GmbActionUrl` | `string?` | Link for every button except Call Now |

## Button type normalisation

Applied when building the connector command and when validating. Stored values are not
rewritten.

| Web app label | Stored value | Sent to connector | Link required |
|---------------|--------------|-------------------|---------------|
| None | `None`, null or empty | no button | no |
| Book | `book` | `BOOK` | https |
| Order Online | `order` | `ORDER` | https |
| Buy | `shop` | `SHOP` | https |
| Learn More | `learn_more` | `LEARN_MORE` | https |
| Sign Up | `sign_up` | `SIGN_UP` | https |
| Call Now | `call` | `CALL` | no |
| anything else | e.g. `visit` | rejected before sending: `call_to_action_not_supported` | n/a |

Matching is case-insensitive and ignores surrounding white space.

## Button by post type

| Post type | Button sent | Button validated |
|-----------|-------------|------------------|
| STANDARD (Update) | yes | yes |
| EVENT | yes | yes |
| OFFER | no (unchanged) | no |
| PHOTO_VIDEO | no (new) | no |

A STANDARD post with no button and no category still sends no Google Business Profile options
at all (unchanged).
