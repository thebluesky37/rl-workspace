# Feature Specification: RAA 2.0 Custom Action Redesign and Response Mapping

**Feature Branch**: `003-custom-action-parameters` (shared with spec 003, user decision 2026-12-13)

**Created**: 2026-12-13

**Status**: Draft

**Input**: User description: "RAA 2.0 custom action modal UI changes from 21 Zeplin screens: headers editor, parameters section, response mapping with Test Request, saving returned values to agent variables, GHL integration-managed actions versus manually created actions, and the Transfer Call Displayed Caller ID option."

**Builds on**: `specs/003-custom-action-parameters` (parameter rows, types, variable binding, nesting, variable values). That work is implemented on branch `003-custom-action-parameters` and is not yet released.

## Designs

| Area | Screens |
|------|---------|
| New modal and Response Mapping tab | https://zpl.io/q16WB44, https://zpl.io/0PZgz0m |
| Headers | https://zpl.io/wy06d1K, https://zpl.io/jplMYl6, https://zpl.io/RmNzwPe, https://zpl.io/zwY6xn4 |
| Request Parameters | https://zpl.io/30ze6Dy, https://zpl.io/1MZN65m, https://zpl.io/0PZq6jl, https://zpl.io/o0kM9Dv, https://zpl.io/xnB6KXX, https://zpl.io/kKrGZz8 |
| Test Request and response mapping errors | https://zpl.io/kKrXynq, https://zpl.io/AOGlKEe |
| Integration-managed (GHL) actions | https://zpl.io/wy04px7, https://zpl.io/RmN1D7r, https://zpl.io/zwYN9X8, https://zpl.io/AOGB6QO, https://zpl.io/ggGzXp9, https://zpl.io/dRAXrBE |
| Transfer Call Displayed Caller ID | https://zpl.io/kKrprdM |

## What changes compared with today

| Area | Today | Design |
|------|-------|--------|
| Layout | Parameters shown as one section under Headers | Two tabs: **Request Parameters** and **Response Mapping** |
| Headers | Name and value rows, plain typing | Same rows, type `{` in a value to insert a variable, and a **Use system's header** checkbox |
| API endpoint | Plain typing | Type `{` to insert a variable |
| Request Parameters | Rows, Type, Detail, Required, five levels | Same behaviour (built in spec 003); visual alignment only |
| Response Mapping | Does not exist | Test Request, list of response fields, map each to an agent variable |
| GHL actions | Editable like other actions, no notice | "Managed by external integration" notice; only descriptions and response mapping editable |
| Transfer Call | No caller ID choice in RAA 2.0 | **Displayed Caller ID**: User's Number or AI Agent's Number |

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Save values from the response into variables (Priority: P1)

An admin tells the agent which pieces of the external system's answer to keep, and which variable receives each. Later in the same call the agent can say them or send them in another action.

**Why this priority**: It is the only new capability for actions. Without it an action's answer cannot feed a later step, such as using a ticket number or a contact ID.

**Independent Test**: Map one field of a disposable test endpoint's answer to a variable, run a test call that uses the action and then asks for the value, and confirm the agent has it.

**Acceptance Scenarios**:

1. **Given** the Response Mapping tab with no rows and no tested fields, **When** it is opened, **Then** it shows "No response fields detected" and explains that the admin can run Test Request or add rows by hand.
2. **Given** a row, **When** the admin fills it, **Then** they can choose or type a Response Field and choose an agent variable under Map to Agent Variable.
3. **Given** a row with an empty Response Field or no variable, **When** the admin saves, **Then** saving is blocked and the row shows, for example, "The Response Field is required."
4. **Given** a saved mapping, **When** the action succeeds during a call and the answer contains the field, **Then** the variable takes that value for the rest of the call.
5. **Given** a saved mapping, **When** the action fails or the answer lacks the field, **Then** the variable keeps its previous value and the call continues.
6. **Given** a mapping into a Secret Text variable, **When** the value arrives, **Then** it is never given to the AI model or written to logs, and later actions can send it.

---

### User Story 2 - Test the request and pick fields from the real answer (Priority: P1)

An admin runs the action once from the modal, sees whether it worked, and picks response fields from a list in place of typing paths.

**Why this priority**: Typing field paths from memory is the main source of wrong mappings.

**Independent Test**: Configure an action against a disposable test endpoint with a nested answer, select Test Request, and confirm every field can be chosen.

**Acceptance Scenarios**:

1. **Given** a configured action, **When** the admin selects Test Request, **Then** a progress state shows until the request finishes.
2. **Given** a successful answer, **When** it arrives, **Then** "Request completed successfully!" is shown and the returned fields, including nested ones, are available in Response Field.
3. **Given** a failed request (address unreachable, error status, timeout or an answer that is not structured data), **When** it finishes, **Then** an error title and message explain what happened and existing mappings are unchanged.
4. **Given** an action whose headers, address or parameters use variables, **When** the admin tests, **Then** the saved values are used and secret values are never shown in the browser.
5. **Given** an action that has not been saved, **When** the admin tests, **Then** the current form content is tested without saving it.

---

### User Story 3 - Insert variables into the address and headers (Priority: P2)

An admin types `{` in the address or in a header value and picks a variable, for example `.../contacts/{{contact_id}}` or `Bearer {{access_token}}`.

**Why this priority**: Makes response mapping usable for the common two-step flow (get a token or ID, then use it).

**Independent Test**: Put a variable in the address and in a header, run the action, and confirm the external system receives the values.

**Acceptance Scenarios**:

1. **Given** the address or a header value, **When** the admin types `{`, **Then** a searchable list of global, dynamic and agent variables appears.
2. **Given** a chosen variable, **When** it is inserted, **Then** the placeholder appears at the cursor and the rest of the text is unchanged.
3. **Given** a saved action with placeholders, **When** it runs, **Then** each placeholder is replaced with the current value and is never sent literally.
4. **Given** a Secret Text variable in the address, **When** the admin saves, **Then** saving is blocked, because addresses are recorded by external systems.

---

### User Story 4 - Use the system's header (Priority: P2)

An admin ticks **Use system's header** to set up an action that calls RocketLevel without typing any header or key. Ticked means the action carries the header `X-Use-Secret` with value `1`; the system then authenticates the request when it runs.

**Why this priority**: Makes RocketLevel actions much quicker to set up.

**Independent Test**: Tick the box on an action pointing at a RocketLevel address, run it, and confirm it is accepted without any typed credential.

**Acceptance Scenarios**:

1. **Given** the Headers section, **When** the admin ticks Use system's header and saves, **Then** the action's headers contain `X-Use-Secret: 1` and no credential is shown.
2. **Given** the box is ticked, **When** the admin looks at Headers, **Then** the header rows and Add Header stay available, so more headers can be added.
3. **Given** typed header rows, **When** the admin ticks the box and then unticks it before saving, **Then** the rows are unchanged.
4. **Given** an action whose headers already contain `X-Use-Secret: 1`, **When** it is opened, **Then** the box is ticked and that header is shown only as the box.
5. **Given** the box is ticked and a new or changed address is not one of this agent's GHL action endpoints, **When** the admin saves, **Then** saving is refused and the reason is shown.
6. **Given** the box is ticked and the address is not one of this agent's GHL action endpoints, **When** the admin tests, **Then** no request is sent and the reason is shown.
7. **Given** an existing action with `X-Use-Secret: 1` and other headers, **When** the admin saves and the box stays ticked, **Then** the other headers are kept.
8. **Given** any custom action, manual or integration-managed, **When** it is opened, **Then** Use system's header is shown.
9. **Given** a new custom action, **When** the form opens, **Then** the box is unticked.
10. **Given** an integration-managed action, which already carries `X-Use-Secret: 1`, **When** it is opened, **Then** the box is shown ticked and locked.

---

### User Story 5 - Recognise integration-managed actions (Priority: P2)

An admin opening an action that the GHL connection created sees that it is managed by the integration, and which parts they cannot change.

**Why this priority**: Prevents admins from breaking the connection by editing what the integration depends on.

**Independent Test**: Open each GHL action, confirm the notice and the locked parts, save, and confirm behaviour is unchanged.

**Acceptance Scenarios**:

1. **Given** an action created by an integration, **When** it is opened, **Then** the notice "Managed by external integration" and "This action was automatically created by an external integration. System-managed settings cannot be modified." is shown.
2. **Given** that action, **When** the admin looks at it, **Then** name, address, method, headers, and each parameter's name, type, Detail choice, Required flag and nesting are locked, and parameters cannot be added or removed.
3. **Given** that action, **When** the admin changes the action description, a parameter description or the response mapping and saves, **Then** the change is kept, also after the GHL connection is saved again.
4. **Given** an action the admin created, **When** it is opened, **Then** no notice is shown and nothing is locked.
5. **Given** an integration-managed action, **When** it is opened, **Then** neither Send Test Payload nor Test Request is offered, and response fields are typed by hand.

---

### User Story 6 - Choose the caller ID shown on transfer (Priority: P3)

An admin chooses whether the person receiving a transfer sees the caller's number or the AI agent's number.

**Why this priority**: Independent of custom actions; useful for teams that screen calls by number.

**Independent Test**: Configure each choice, transfer a test call to a test number, and check the number displayed.

**Acceptance Scenarios**:

1. **Given** a Transfer Call action, **When** it is opened, **Then** Displayed Caller ID offers **User's Number** and **AI Agent's Number** for warm and cold transfers.
2. **Given** AI Agent's Number, **When** a call is transferred, **Then** the receiving person sees the agent's number.
3. **Given** User's Number and a carrier that cannot present it, **When** a call is transferred, **Then** the transfer still happens with the agent's number.
4. **Given** an action saved before this change, **When** it runs, **Then** the number shown is the same as before.

---

### User Story 7 - Existing actions keep working (Priority: P1)

Actions created before this change run as before and open safely in the new layout.

**Why this priority**: Live agents depend on them.

**Independent Test**: Compare requests sent by a set of existing actions before and after release, then open and save each without changes and compare again.

**Acceptance Scenarios**:

1. **Given** an action with no response mapping, **When** it runs, **Then** the request sent and what the agent hears back are the same as before.
2. **Given** an existing header or address containing braces that are not a variable, **When** the action runs, **Then** the text is sent unchanged.
3. **Given** an existing action, **When** it is opened and saved without changes, **Then** its behaviour does not change.

### Edge Cases

- Two rows map different fields into the same variable: saving is blocked.
- A mapped variable is later deleted: the row shows it as unavailable and blocks saving.
- Deleting a variable that a mapping, address or header uses follows the same "in use" rule as prompts.
- Renaming a variable keeps mappings and placeholders pointing at it.
- The answer field is a list or an object: it is saved as its structured text.
- The answer field is empty or null: the variable becomes empty.
- A very large value is shortened to the variable's maximum length for its type.
- The answer is very large or very deeply nested: the field list is limited and says so.
- A tested address points to an internal or private network: the test is refused.
- Test Request changes data in the external system (it is a real request); the screen says so before the first run.
- GET and DELETE actions show Response Mapping but no Request Parameters (unchanged rule for parameters).

## Requirements *(mandatory)*

### Functional Requirements

**Layout**

- **FR-001**: The custom action modal MUST present Request Parameters and Response Mapping as two tabs under Headers, with Cancel, Send Test Payload and Add Action or Save Changes in the footer. Integration-managed actions offer neither Send Test Payload nor Test Request, because a test would change real CRM data.
- **FR-002**: Request Parameters MUST keep the behaviour delivered by spec 003 (types, Description or Variable detail, Required, nesting to five levels, validation) and match the new layout.

**Address and headers**

- **FR-003**: Admins MUST be able to insert global, dynamic and agent variables into the address and header values by typing `{`.
- **FR-004**: At run time every inserted placeholder MUST be replaced with the variable's current value; a variable with no value is replaced with empty text.
- **FR-005**: Secret Text variables MUST be allowed in header values and MUST NOT be allowed in the address. Variables in the address MUST only be allowed in the path and query, never in the scheme or host.
- **FR-006**: Brace text that existed before this change and does not name a variable MUST be sent unchanged.
- **FR-007**: The modal MUST offer Use system's header on every custom action, including integration-managed ones, unticked by default for new actions and reflecting the stored headers for existing ones. When the admin ticks the box, the action carries `X-Use-Secret: 1` beside any typed headers, and Add Header stays available; when unticked, the action does not carry that header. System credentials MUST NEVER be shown to the admin or sent to an address that is not a trusted RocketLevel address. A new or changed address with the box ticked, and every test, MUST be one of the same agent's GHL action endpoints.

**Test Request**

- **FR-008**: Test Request MUST send the current form content and MUST work for any external system the live agent can reach, whatever browser restrictions that system has.
- **FR-009**: Test Request MUST refuse internal and private network destinations (the only exception is an allowed system-header destination), limit waiting time and answer size, and be available only to users who may manage the agent.
- **FR-010**: Test Request MUST NOT return secret values to the browser, and the answer body MUST NOT be stored or logged.

**Response Mapping**

- **FR-011**: Admins MUST be able to add and remove mapping rows of Response Field and agent variable, choosing the field from a tested answer or typing it.
- **FR-012**: Saving MUST be blocked for an empty field, a missing or unavailable variable, or a variable mapped twice.
- **FR-013**: After a successful action the agent MUST set each mapped variable for the rest of that call only; saved variable values MUST NOT change.
- **FR-014**: A mapped value MUST take precedence over test, call and saved values from the moment it is received.
- **FR-015**: Mapped values for Secret Text variables MUST be hidden from the AI model and redacted in logs wherever the value appears, including elsewhere in the same answer and in later actions' answers.
- **FR-016**: Mapping MUST survive saving, reading, publishing, version history and duplicating the agent.

**Integration-managed actions**

- **FR-017**: Actions created by an integration MUST show the managed notice. Name, address, method, headers and the parameter structure (name, type, Detail choice, Required, nesting, adding and removing) MUST be locked, both in the screen and on the server. Action description, parameter descriptions and response mapping MUST stay editable and MUST survive reconnecting the integration.

**Transfer Call**

- **FR-018**: Transfer Call MUST offer Displayed Caller ID with User's Number and AI Agent's Number, applied to warm and cold transfers, keeping current behaviour for existing actions.

**Compatibility**

- **FR-019**: Existing actions MUST run unchanged without a data conversion step.
- **FR-020**: This feature MUST NOT widen who can view or change an agent's actions.
- **FR-021**: Checks on an existing action (system header destination, mapped variables, integration locks) MUST use the agent the stored action belongs to, never an agent named by the request. The type of an integration-managed action MUST NOT change.

### Key Entities

- **Custom action**: gains response mappings and a "use system's header" setting; knows whether an integration manages it.
- **Response mapping**: one response field location and the agent variable that receives it.
- **Variable**: unchanged from spec 003; its value during a call can now also come from an action's answer.
- **Transfer Call action**: gains the displayed caller ID choice.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: An admin can test an action and map three response fields in under 2 minutes without typing a field path.
- **SC-002**: For a test set of flat, nested and list answers, 100% of mapped variables receive the returned values.
- **SC-003**: A two-step flow (first action returns an ID or token, second action uses it) succeeds in a test call without the caller repeating anything.
- **SC-004**: 100% of sampled existing actions send the same request after release as before.
- **SC-005**: No secret value appears in the browser, the AI model input or logs in any scenario.
- **SC-006**: On test transfers, the number displayed matches the chosen option for every carrier path that supports it.

## Affected Systems *(mandatory)*

- **RocketLevel web app**: new modal layout, variable insertion, system header option, Test Request, Response Mapping, integration notice and locks, caller ID choice.
- **RocketLevel platform (AI agent service)**: stores mappings and settings, runs Test Request, enforces integration locks.
- **AI Agent Worker**: substitutes variables, saves mapped values during the call, applies the caller ID choice.
- **Not affected**: Social Connector, AI Dashboard.

## Assumptions

- While the box is ticked the design shows no header rows, so typed rows are not saved when the admin ticks it.
- Spec 003 let admins change the whole parameter list of GHL actions; this feature narrows that to descriptions. Edits already made to GHL parameters are kept as they are.
- The speak-after-action switch on integration-managed actions stays editable.
- The parameter editor from spec 003 already covers the designed behaviour for Request Parameters; only layout differences remain.
- Send Test Payload looks and behaves as today but is now sent by the platform, not the browser, so it can use variables and the system header. It does not fill response fields.
- The "Speak after action completed" and "Execute silently" switches are not visible in any of the designs; they are kept unchanged.
- Mapped values last for one call. Writing them back to the CRM or showing them in post-call reports is out of scope.
- A mapping into a Secret Text variable is allowed because it keeps a returned token away from the AI model.
- Cold and warm transfers today already try to show the caller's number, so User's Number is the default for existing actions.
- New layouts apply to RAA 2.0 only; RAA 1.0 is unchanged.
- The open ownership check on action endpoints (spec 003 decision) still applies. Test Request MUST NOT be released without it, because it sends requests using an agent's secrets.
- Known issue, unchanged by this feature: a duplicated agent's GHL actions still point at the original agent's endpoints, even when the copy belongs to another client. It needs its own fix.
- The designs contain no Jira stories for Headers, Response Mapping, integration notice or Caller ID; epic RLV2-4134 covers parameters and variables only.
