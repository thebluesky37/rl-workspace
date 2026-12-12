# Contract: backend v2 post metric fields for the frontend

| | |
| --- | --- |
| Type | HTTP API (backend `/social/v2/...` to frontend) |
| Producer | backend `RL.Social` |
| Consumer | frontend `src/features/social-v2` |
| Backward compatible | Yes. Fields are only added or filled. |

## Content details / post cards (`SocialPlatformContentModel`)

The fields stay the same. Their v2 sources change:

| JSON field | Before | After |
| --- | --- | --- |
| `impressionsCount` | `Impressions` | `Views ?? Impressions` |
| `totalReactions` | `Likes` | `TotalReactions ?? Likes` |
| `saved` | always null for v2 | `Saves` |
| `metricAvailability` | unchanged | unchanged (`available`, `stale`, `unavailable`) |

## Dashboard post rows (`SocialPostMetrics`)

The fields `views`, `likes`, `comments`, `shares` and `engagement` keep their names.
`views` becomes `Views ?? Impressions`.

Added fields:

| JSON field | Type | Meaning |
| --- | --- | --- |
| `totalReactions` | number or null | All reaction types together |
| `saves` | number or null | Saves |

`engagement` stays `likes + comments + shares`.

## Metrics refresh response

The shape is unchanged: `operations`, `postLimit` and `unsupportedPlatforms`.
`unsupportedPlatforms` now lists only platforms whose connection does not advertise
`PostAnalytics` (see [provider-catalog-post-analytics.md](provider-catalog-post-analytics.md)),
instead of every platform except X.

## Frontend change

`src/features/social-v2/apis/v2-mappers.ts` maps `totalReactions: post.totalReactions ?? post.likes ?? 0`.
No new UI elements are needed. The existing likes, comments, shares, views and reactions
displays get real values.
