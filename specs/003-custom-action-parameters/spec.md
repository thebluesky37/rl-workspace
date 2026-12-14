# Feature Specification: RAA 2.0 Parameters for Custom Actions

**Feature Branch**: `003-custom-action-parameters`

**Created**: 2026-12-13

**Status**: Draft

**Input**: User description: "RAA 2.0 - Parameters for Custom Action (epic RLV2-4134). Implement RLV2-4125, 4126, 4127, 4128, 4129, 4130, 4131, 4141, 4143: new Custom Action modal with a Parameters section (add/remove rows, Type dropdown, Detail dropdown, nested properties when Type = Object), same UI for GHL custom actions, correct data mapping end to end, and no regression of existing custom actions."

**Added by user (2026-12-13)**: Admins can give a variable a value when creating it; the value reaches the agent with its configuration, not only the variable name. Tracked as RLV2-4159. Designs reviewed: https://zpl.io/o0kMMog, dRAXX4L, xnB668g, EdwRRqD, vnB661r, 4EA5500, NE4DDwZ. A value is Text or Secret Text.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Define parameters row by row (Priority: P1)

An admin creates or edits a custom action and describes, one row per parameter, what the agent must send to the external system. No hand-written schema is needed. (RLV2-4125, 4126, 4127, 4128, 4141)

**Why this priority**: This is the feature itself. Every other story depends on it.

**Independent Test**: Create a custom action with three parameters, save it, reopen it and confirm the same rows appear.

**Acceptance Scenarios**:

1. **Given** the Custom Action modal for a method that sends a body, **When** the admin selects Add Row, **Then** an empty parameter row appears with Type, API Parameter, Detail and Required.
2. **Given** a parameter row, **When** the admin opens the Type dropdown, **Then** the choices are Text, Yes/No, Number, Integer, List and Object.
3. **Given** a parameter row, **When** the admin opens the Detail dropdown, **Then** the choices are Description (the agent fills the value from the conversation) and Variable (the value comes from a call variable).
4. **Given** Detail = Variable, **When** the admin picks a variable, **Then** Type is fixed to Text, Required is unavailable, and the reason is shown.
5. **Given** several rows, **When** the admin removes one, **Then** only that row disappears.
6. **Given** a row with a missing or duplicate name, a missing description or a missing variable, **When** the admin saves, **Then** saving is blocked and the row explains why.

---

### User Story 2 - Data reaches the external system as configured (Priority: P1)

When the agent runs the action during a call, the external system receives exactly the fields, names, types and nesting that the admin configured, with variable fields filled from the call. (RLV2-4130)

**Why this priority**: A form that saves data the agent cannot use has no value.

**Independent Test**: Point an action at a disposable test endpoint, run it from an agent with test call data, and compare the received request with the configuration.

**Acceptance Scenarios**:

1. **Given** a saved action, **When** it is read back, by the admin screen or by the agent, **Then** parameter names, order, types, descriptions, required flags and variable bindings are unchanged.
2. **Given** a Description parameter, **When** the agent runs the action, **Then** the agent supplies the value in the configured type.
3. **Given** a Variable parameter and a call that has a value for it, **When** the action runs, **Then** that value is sent, and the agent cannot override it.
4. **Given** a Variable parameter and no test, call or saved value for it, **When** the action runs, **Then** the field is still sent, with an empty value, and the action proceeds.
5. **Given** a required Description parameter the agent did not supply, **When** the action runs, **Then** no request is sent and the agent learns what was wrong.

---

### User Story 3 - Nested objects (Priority: P2)

An admin adds child fields under an Object parameter to build a nested request for systems that reject a flat one. (RLV2-4143)

**Why this priority**: Needed by a subset of external systems; flat parameters already cover the rest.

**Independent Test**: Configure an object with a child object and confirm the received request has the same nesting.

**Acceptance Scenarios**:

1. **Given** a row with Type = Object, **When** the admin adds a child field, **Then** the child appears visibly nested with the same columns.
2. **Given** an Object with no child fields, **When** the admin saves a non-GHL action, **Then** saving is blocked.
3. **Given** a row at the fifth level, **When** the admin opens Type, **Then** Object is not offered.
4. **Given** a Variable field inside an Object, **When** the action runs, **Then** it is filled at its nested position.
5. **Given** an Object row, **When** the admin removes it, **Then** its children are removed too.

---

### User Story 4 - Same experience for GHL actions (Priority: P2)

An admin opens a GHL-provided custom action and edits its parameters in the same layout. (RLV2-4129)

**Why this priority**: Consistency, and GHL actions are the ones most customers already use.

**Independent Test**: Open each GHL action, change one description, save, and confirm only that description changed, also after the GHL connection is saved again.

**Acceptance Scenarios**:

1. **Given** a GHL action with lists, nested objects or objects without fields, **When** it is opened, **Then** its parameters appear as rows.
2. **Given** a GHL action, **When** the admin saves a change, **Then** everything the form does not show is preserved.
3. **Given** an edited GHL action, **When** the GHL connection is saved again, **Then** the admin's parameter edits remain.

---

### User Story 5 - Existing actions keep working (Priority: P1)

Actions created before this change run as before and can be opened safely. (RLV2-4131)

**Why this priority**: Live agents depend on them.

**Independent Test**: With a set of pre-change actions, run each before and after release and compare the requests sent; then open and save each without changes and compare again.

**Acceptance Scenarios**:

1. **Given** an action created before this change and not edited, **When** it runs, **Then** the request is the same as before.
2. **Given** such an action, **When** the admin opens and saves it without changes, **Then** its behaviour does not change.
3. **Given** an action whose parameters the form cannot show, **When** it is opened, **Then** a notice says so and saving keeps the parameters untouched.

### User Story 6 - Give variables a value (Priority: P1)

An admin creates or edits a variable and can set its value. The agent receives the name, description and value, and uses the value when the call supplies nothing more specific. Value is Text or Secret Text. (RLV2-4159)

**Why this priority**: Without it, a variable is only a name and is empty on every call that does not come with contact data.

**Independent Test**: Create a variable with a value, publish, start a call with no contact data, and confirm the agent speaks and sends that value.

**Acceptance Scenarios**:

1. **Given** the create variable form, **When** the admin enters a name, description and value and saves, **Then** the value appears when the variable is reopened.
2. **Given** an existing variable, **When** the admin changes or clears a Text value, saves and publishes, **Then** the next call uses the new state; the same applies to a replaced Secret Text.
3. **Given** a variable with a value and a call with no value of its own for it, **When** the agent runs, **Then** the saved value is used in instructions, greeting, actions and variable-bound parameters.
4. **Given** a variable with a value and a call that supplies its own, **When** the agent runs, **Then** the call's value wins.
5. **Given** a test call or chat with a test value for the variable (RLV2-4123), **When** the agent runs, **Then** the test value wins for that session only.
6. **Given** a variable without a value, **When** the agent runs, **Then** behaviour is the same as today.
7. **Given** the create form, **When** the admin chooses Secret Text, **Then** typing is masked, can be revealed before saving, and the note "Securely stored and hidden from the AI agent." is shown.
8. **Given** a saved Secret Text, **When** the admin edits the variable, **Then** it is masked with no reveal, and "Replace Secret Text" opens an empty field.
9. **Given** a saved Secret Text, **When** the admin saves without replacing it, **Then** the secret is unchanged.
10. **Given** a variable with a Secret Text, **When** the agent runs, **Then** the secret never reaches the AI model or logs.

---

### Edge Cases

- GET and DELETE actions show no Parameters section (unchanged behaviour).
- A selected variable that was later deleted is shown as unavailable and blocks saving until replaced.
- Variables filled after the call are listed separately; they are empty during the call unless they have a saved value. A saved value does not change what is extracted after the call.
- A duplicated agent keeps its variable values.
- A value containing `{{name}}` is used as plain text and not expanded again.
- Parameter names accept letters, numbers and underscore only; an older action with other characters in a name must still run, and must not be renamed without the admin's action.
- Header names are returned as the admin typed them, including letter case.
- Variable values are sent as text.
- A contact value must never be taken from what a caller says when the field is bound to a variable.

## Requirements *(mandatory)*

### Functional Requirements

**Editor**

- **FR-001**: The Custom Action modal MUST present parameters as rows with Type, API Parameter, Detail and Required, replacing hand-written schema entry.
- **FR-002**: Admins MUST be able to add any number of rows and remove any row.
- **FR-003**: Type MUST offer Text, Yes/No, Number, Integer, List and Object. A new List holds text items.
- **FR-004**: Detail MUST offer Description and Variable. Variable MUST list global, dynamic and agent variables and support search.
- **FR-005**: The system MUST block saving for: missing, invalid or duplicate sibling names; missing description on a non-object Description row; missing or unavailable variable; an Object without children (non-GHL).
- **FR-006**: Object rows MUST support child rows to a depth of five levels.
- **FR-007**: The "send test payload" function MUST use the configured structure, including nesting.

**Data mapping**

- **FR-008**: Saving then reading an action, through the admin screen or the agent's configuration, MUST preserve its parameters without loss or renaming.
- **FR-009**: The agent MUST send requests that match the saved structure and types, and MUST send nothing when required data is missing or invalid.
- **FR-010**: Variable-bound fields MUST be hidden from the agent's model and filled from trusted call data at any depth.
- **FR-011**: A Variable field MUST always be sent with whatever value it has, empty if none. A missing value MUST NOT stop the action, and the `{{name}}` placeholder MUST never be sent. Variable fields have no Required toggle.

**GHL and compatibility**

- **FR-012**: GHL actions MUST use the same editor, preserving any content the rows cannot show.
- **FR-013**: Saving a GHL connection again MUST NOT discard parameter edits made to its actions.
- **FR-014**: Existing actions MUST run unchanged without any data conversion step.
- **FR-015**: Parameters the editor cannot represent MUST be kept unchanged on save, with a notice.
- **FR-016**: Only users who may manage the agent may view or change its actions; this feature MUST NOT widen access.
- **FR-017**: The worker logs variable values and each custom action request (headers and body) for debugging. Secret values and credentials typed directly into a header MUST show as redacted (user decision 2026-12-13).

**Variable values**

- **FR-018**: A variable MUST be savable with no value. Admins MUST be able to set an optional value of type Text (default) or Secret Text on a variable; Text can be changed or cleared, Secret Text can be replaced.
- **FR-019**: The configuration the agent receives MUST include each variable's value and value type together with its name and description.
- **FR-020**: Where a value is used, the order MUST be: test value, then the call's value, then the saved value.
- **FR-021**: Existing variables MUST remain valid with no value and behave as before.
- **FR-022**: Variable values MUST follow the same access rules as the agent. Secret values MUST NOT be logged; Text values are logged by the worker for debugging.
- **FR-023**: Secret Text MUST be stored encrypted and never returned to the browser after saving, including in version history and agent duplication views.
- **FR-024**: Secret Text MUST NOT be given to the AI model in instructions, greeting, tool definitions or results; it is used only in requests the system sends.
- **FR-025**: A Text value is the starting value of a call. The conversation MUST NOT change the stored value or what a Variable field sends. A field that should follow what the caller says uses Description. The note under the Value field reads "Initial value used at the start of each call."

### Key Entities

- **Custom action**: belongs to one agent; name, description, request method, address, headers, parameters, and whether the agent speaks after it completes.
- **Parameter**: name, type, detail source (description or variable), required flag, and child parameters when the type is Object.
- **Variable**: belongs to one agent; name, description and an optional saved value (Text or Secret Text). Some receive a value from the contact at call time, others only after the call.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: An admin can define five parameters, one of them nested, and save the action in under 3 minutes without writing any schema text.
- **SC-002**: For a test set covering every type, both Detail choices and five levels of nesting, 100% of received requests match the configuration.
- **SC-003**: 100% of the sampled pre-change actions send the same request after release as before.
- **SC-004**: 100% of GHL-provided actions open in the editor, and an unchanged save causes no change in behaviour.
- **SC-005**: QA passes every acceptance scenario for the nine tickets and User Story 6.
- **SC-006**: On calls with no contact data, 100% of variables with a saved value are spoken and sent with that value.

## Assumptions

- Ticket descriptions are one line each. Dropdown choices, validation rules and depth limit are taken from the implementation already merged to staging, which followed the parameter editor design.
- Required means "the agent must supply it"; it does not apply to Variable fields.
- Sending an empty value may blank a field in the external system. The user accepted this on 2026-12-13.
- List item type, allowed-value lists and other advanced schema features are not editable in this release.
- Saved variable values need an additive database change (value and value type); no data conversion. Custom action parameters need none.
- Text and Secret values apply after publishing.
- The Zeplin screens cover variables only; the custom action editor was not compared with a design.
- Open (see RLV2-4159): whether Secret Text may be used in request headers, maximum value length, and switching a saved variable between types.
- Branches start from `staging` in every repository (user, 2026-12-13), although the RLV2-4130 comment mentions `master`; the existing work is only on `staging`.
- Release to production is outside this specification.

### Existing implementation (checked 2026-12-13)

This epic is largely built; planning should verify and close gaps, not rebuild.

| Repository | State |
|------------|-------|
| `rocket-level-frontend` | Parameter rows, variable binding, five-level nesting and GHL editing merged to `staging` (pull request 1068), not on `master`. |
| `rl-ai-agent-worker` | Variable filling, nested binding and request validation are on `staging`; a missing variable value fails the action. |
| `rocket-level-backend` | Stores parameters as given; no epic-specific change yet. |

Variable values are not implemented anywhere: a variable holds name, description and a GHL flag, and the worker fills values only from call contact data. Test values for test sessions (RLV2-4123) are implemented in the backend.

Risks to verify first:

- Saving a GHL connection again appears to replace action parameters with the defaults when the connection screen sends none (FR-013).
- Returned header names may have their first letter changed to lower case.
- FR-011 changes current worker behaviour: today any missing value fails the whole action. The editor hint "value is always sent" is already correct.
