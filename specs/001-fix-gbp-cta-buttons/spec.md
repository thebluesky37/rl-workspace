# Feature Specification: Fix Google Business Profile Call-to-Action Publishing

**Feature Branch**: `003-social-publishing-all-platforms` in `rocket-level-backend` (existing
Social v2 publishing branch, chosen by the user on 2026-12-11)

**Created**: 2026-12-11

**Status**: Draft

**Input**: User description: "Fix Google Business Profile posts that fail to publish when a
call-to-action button is selected. In Social v2, a Google Business Profile post fails with 'The
post does not meet the Google Business Profile requirements' whenever the user picks any 'Add A
Button' option other than 'None'. It was reported on staging as 'posts with an image fail', but
the image is not the cause. Evidence: staging client 51, content 742; connector worker log
ErrorCode=publish_validation_failed on attempt 1. Suspected root cause: the button type is
stored and sent in lowercase (Social v1 format) while the connector accepts only Google's
uppercase values; separately, 'Call Now' is wrongly rejected as needing a link."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Publish a post with a link button (Priority: P1)

A social media manager creates a Google Business Profile Update post, with or without images,
chooses a button such as "Learn More" or "Book", enters the https link, and publishes or
schedules it. The post appears on the business's Google profile with the button.

**Why this priority**: This is the reported failure. Today every post with one of these five
buttons fails, so customers cannot use buttons at all on Google Business Profile in Social v2.

**Independent Test**: On staging, publish an Update post with one image and the "Learn More"
button to the test location; the post publishes and shows the button.

**Acceptance Scenarios**:

1. **Given** an Update post with text, one image and the "Learn More" button with an https
   link, **When** the user publishes it, **Then** it publishes successfully with the button.
2. **Given** a text-only Update post with the "Book" button and an https link, **When** the user
   publishes it, **Then** it publishes successfully with the button.
3. **Given** an Event post with a title, valid dates and the "Sign Up" button with an https
   link, **When** the user publishes it, **Then** it publishes successfully with the button.
4. **Given** any of the buttons Book, Order Online, Buy, Learn More or Sign Up, **When** a post
   using it is published, **Then** it publishes successfully.

---

### User Story 2 - Publish a post with the "Call Now" button (Priority: P1)

A social media manager chooses "Call Now", which has no link field, and publishes the post.
The post appears with a call button that uses the business's phone number.

**Why this priority**: "Call Now" fails earlier than the other buttons, at save or schedule
time, so it is blocked by a separate defect and must be fixed together with Story 1.

**Independent Test**: On staging, publish an Update post with one image and "Call Now" and no
link; the post publishes with a call button.

**Acceptance Scenarios**:

1. **Given** an Update post with "Call Now" and no link, **When** the user saves, schedules or
   publishes it, **Then** it is accepted and publishes successfully.
2. **Given** an Event post with "Call Now" and no link, **When** the user publishes it,
   **Then** it publishes successfully.

---

### User Story 3 - Existing posts publish without editing (Priority: P2)

Posts that users already saved as drafts or scheduled before the fix, with a button selected,
publish correctly at their scheduled time or when republished, without anyone editing them.

**Why this priority**: Scheduled posts would otherwise keep failing silently after the release;
users should not have to find and re-save them.

**Independent Test**: Republish staging content 742 after the fix without editing it; it
publishes successfully.

**Acceptance Scenarios**:

1. **Given** a post saved before the fix with a button selected, **When** it is published after
   the fix without changes, **Then** it publishes successfully with the button.
2. **Given** a post scheduled before the fix with a button selected, **When** its scheduled
   time arrives after the fix, **Then** it publishes successfully with the button.

---

### User Story 4 - Clear error for an unsupported button value (Priority: P3)

If a post carries a button value that Google does not support (for example from old or
corrupted data), the user is told at save or schedule time which platform has a problem,
instead of the post failing later during publishing.

**Why this priority**: The editor only offers valid buttons, so this protects against bad data
rather than a normal user path.

**Independent Test**: Submit a Google Business Profile post with an unknown button value; it is
rejected immediately with a validation error naming Google Business Profile.

**Acceptance Scenarios**:

1. **Given** a post whose button value is not one of the supported buttons, **When** the user
   saves, schedules or publishes it, **Then** the request is rejected with a validation error
   for Google Business Profile, and no publishing attempt is made.

### Edge Cases

- "None" selected: the post publishes without a button, exactly as today.
- Offer posts: no button is sent, as today, even if a button value is stored.
- Photo/Video posts: they add photos to the Photos tab and have no button; a stored button
  value must not stop them from publishing.
- A link button with an empty or non-https link is still rejected at save time, as today.
- Button values that differ only in letter case (for example "learn_more", "LEARN_MORE",
  "Learn_More") are treated as the same button.
- A post with a button that targets several platforms: only the Google Business Profile part is
  affected; other platforms publish independently, as today.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The system MUST publish Google Business Profile Update and Event posts that use
  any of the six buttons (Book, Order Online, Buy, Learn More, Sign Up, Call Now), with or
  without images.
- **FR-002**: The system MUST recognise each button regardless of the letter case in which it
  was stored.
- **FR-003**: The system MUST NOT require a link for "Call Now", and MUST continue to require
  an https link for the other five buttons.
- **FR-004**: The system MUST reject, at save, schedule and publish time, a Google Business
  Profile post whose button value is not one of the six supported buttons or "None", with a
  validation error that names the platform.
- **FR-005**: Posts saved or scheduled before the fix MUST publish correctly without a data
  migration and without user edits.
- **FR-006**: Behaviour for "None", Offer posts, Photo/Video posts and all other platforms MUST
  remain unchanged.
- **FR-007**: The publishing contract between RocketLevel and the Social Connector MUST keep
  using Google's official button values; the Social Connector's validation MUST NOT be
  loosened.

### Key Entities *(include if feature involves data)*

- **Google Business Profile post options**: the post type (Update, Event, Offer, Photo/Video),
  the selected button and its link, stored per platform on a Social v2 post.
- **Button type**: one of None, Book, Order Online, Buy, Learn More, Sign Up, Call Now. Older
  records store these in the lowercase Social v1 form.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of Google Business Profile posts using any of the six buttons publish
  successfully on staging (one test post per button, Update type, at least one with an image).
- **SC-002**: Staging content 742 publishes successfully when republished without edits.
- **SC-003**: Zero Google Business Profile publishing attempts fail with "does not meet the
  requirements" because of the button after release.
- **SC-004**: A post with an unsupported button value is rejected before any publishing attempt
  in 100% of cases, with an error naming Google Business Profile.
- **SC-005**: Posts with "None", Offer posts and Photo/Video posts behave exactly as before
  (no regressions in existing automated checks).

## Affected Systems *(mandatory)*

- **RocketLevel backend (Social v2)**: accepts every button in any letter case, stops treating
  "Call Now" as needing a link, rejects unknown button values with a clear validation error,
  and sends Google's official button values to the Social Connector.
- **Not affected**: Social Connector (keeps its strict contract), RocketLevel web app (sends
  the same values as today), AI agents, dashboards, other social platforms.

## Assumptions

- The root cause in the Input is correct; the plan confirms it with a test that reproduces
  `publish_validation_failed` for a lowercase button value before the fix.
- Content 742 on staging has a button other than "None" selected; if it does not, the plan
  must re-open the investigation before implementing.
- No frontend change is needed; changing the web app's stored values to uppercase is out of
  scope unless the plan finds a reason.
- No database migration is needed, because existing values are converted when a post is
  published, not rewritten in storage.
- Out of scope: media validation, photo categories, event and offer date rules, and every
  platform other than Google Business Profile.
