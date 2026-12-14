# Feature Specification: Displayed Caller ID on Transfer Call

**Feature Branch**: `005-transfer-caller-id`

**Created**: 2026-12-14

**Status**: Implemented and pushed on `005-transfer-caller-id` (2026-12-14); not merged, no real test call yet

**Input**: User description: "RLV2-4132 https://rocketlevel.atlassian.net/browse/RLV2-4132"

**Ticket**: [RLV2-4132](https://rocketlevel.atlassian.net/browse/RLV2-4132) (epic RLV2-4135, fix version 26.11.16.10, sprint 114)

> As Admin, I want to have the Display Caller ID settings on the Transfer Call action so that the
> original caller number can be displayed to the transferee.

**Design**: <https://zpl.io/kKrprdM>

## Current State (checked 2026-12-14)

This story overlaps User Story 6 and FR-018 of
[004-custom-action-response-mapping](../004-custom-action-response-mapping/spec.md). This
specification narrows that story to the ticket and records what still has to happen.

| Where | State |
|---|---|
| Feature branch `003-custom-action-parameters` (web app, backend, worker) | Choice is shown, saved and applied during the call. Not merged into `staging`. |
| `staging`, web app | A second, separate version of the field was added on 2026-12-14. It stores the choice under a different name and format than the feature branch, and merging the two conflicts. |
| `staging`, backend | Does not keep the choice, so what the admin selects is lost on save. |
| `staging`, worker | Does not read the choice. It already tries to show the caller's number on every transfer. |

The story is complete only when one version of the setting works from the screen to the call.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Set the Displayed Caller ID (Priority: P1)

An admin adds or edits a Transfer Call action, sees the **Displayed Caller ID** section, picks
**User's Number** or **AI Agent's Number**, saves, and finds the same choice when reopening it.

**Why this priority**: This is what the ticket asks for, and today the choice does not survive on
`staging`.

**Independent Test**: Create a Transfer Call action, save each choice in turn, reload and reopen.

**Acceptance Scenarios**:

1. **Given** a new Transfer Call action, **When** the form opens, **Then** Displayed Caller ID is
   shown as in the design and **User's Number** is selected.
2. **Given** either Warm Transfer or Cold Transfer, **When** the admin switches between them,
   **Then** the section stays visible and the choice is kept.
3. **Given** AI Agent's Number is saved, **When** the action is reopened after a page reload,
   **Then** AI Agent's Number is selected.
4. **Given** an action saved before this feature, **When** it is opened, **Then** User's Number is
   selected.

---

### User Story 2 - The transferee sees the chosen number (Priority: P1)

The person receiving a transferred call sees the number the admin chose.

**Why this priority**: A setting that is saved but has no effect on calls misleads the admin.

**Independent Test**: For each choice and each transfer type, transfer a test call to a test
number and check the number displayed.

**Acceptance Scenarios**:

1. **Given** User's Number, **When** a phone call is transferred (warm or cold), **Then** the
   transferee sees the original caller's number.
2. **Given** AI Agent's Number, **When** a call is transferred (warm or cold), **Then** the
   transferee sees the agent's phone number.
3. **Given** User's Number and a phone carrier that refuses to present it, **When** a call is
   transferred, **Then** the transfer still completes and shows the default outbound number.
4. **Given** an action saved before this feature, **When** a call is transferred, **Then** the
   number shown is the same as before.

### Edge Cases

- The call has no caller number to present (web or test call, withheld number): the transfer
  goes ahead with the default outbound number.
- The agent has no phone number and AI Agent's Number is chosen: the transfer goes ahead with the
  default outbound number.
- The transferee does not answer or is busy: existing transfer failure behaviour is unchanged.
- An agent is duplicated: the copied action keeps the choice.
- An action holds a choice saved by the `staging` web app version: it was never kept by the
  backend, so it is treated as not set (User's Number).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The Transfer Call form in RAA 2.0 MUST show a **Displayed Caller ID** section with
  two exclusive choices, **User's Number** and **AI Agent's Number**, matching the design.
- **FR-002**: **User's Number** MUST carry an information hint saying the transferee sees the
  original caller's number.
- **FR-003**: **User's Number** MUST be selected by default, for new actions and for actions that
  have no saved choice.
- **FR-004**: The section MUST appear for both Warm Transfer and Cold Transfer.
- **FR-005**: The choice MUST be saved with the action and returned unchanged when the action is
  reopened.
- **FR-006**: There MUST be exactly one stored form of the choice, shared by the web app, backend
  and worker.
- **FR-007**: During a transfer the system MUST present the number matching the choice.
- **FR-008**: When the chosen number cannot be presented, the transfer MUST still go ahead.
- **FR-009**: Actions created before this feature MUST behave as they did before.

### Key Entities

- **Transfer Call action**: destination number, transfer type, announcement, extra instructions,
  and now the displayed caller ID choice (User's Number or AI Agent's Number).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of saved choices are shown unchanged after reloading and reopening the action.
- **SC-002**: In test transfers covering both choices and both transfer types (4 combinations),
  the transferee sees the expected number in every case where the carrier allows it.
- **SC-003**: No transfer fails only because the chosen number could not be presented.
- **SC-004**: Existing actions that nobody edits show the same number to the transferee as before.

## Affected Systems *(mandatory)*

- **RocketLevel web app**: Displayed Caller ID on the RAA 2.0 Transfer Call form; the two
  competing versions become one.
- **Backend**: keeps the choice with the action and passes it to the agent.
- **AI Agent Worker**: applies the choice to warm and cold transfers.
- **Not affected**: Social Connector, AI Dashboard, and the Rocket AI Agents 1.0 Transfer Call
  form, which already has its own caller ID setting.

## Assumptions

- The stored form already implemented on `003-custom-action-parameters` (spec 004) wins over the
  version added to `staging`, because backend, worker and web app there already agree on it.
- "Original caller number" in the ticket is the design's **User's Number**.
- For User's Number on a cold transfer, the carrier must allow the caller's number to be passed
  on; this is existing telephony configuration.
- Choosing AI Agent's Number on a cold transfer keeps the call on the platform until it ends,
  which may add call cost.

## Dependencies

- The feature reaches `staging` with branch `003-custom-action-parameters`, which also carries
  the other stories of spec 004, unless the caller ID part is split out.
- Thach Nguyen (web app change on `staging`) and Son Huynh (asked in the ticket to do the
  backend) need to know the backend work already exists, to avoid building it twice.
