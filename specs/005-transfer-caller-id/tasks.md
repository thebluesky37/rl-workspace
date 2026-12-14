# Tasks: Displayed Caller ID on Transfer Call

Branch `005-transfer-caller-id` from `origin/staging` in each repository. Ported from the caller ID
part of spec 004 (branch `003-custom-action-parameters`). Contract:
[contracts/action-data.md](contracts/action-data.md).

- [x] T001 [backend] Keep `DisplayedCallerId` on the transfer call data model, with a test
- [x] T002 [worker] Apply the choice to cold and warm transfers, with tests
- [x] T003 [frontend] Replace `showTransfereeAsCaller` with `displayedCallerId`
- [x] T004 [backend] [worker] Update repository docs
- [x] T006 [worker] Dial again with the default caller ID when the agent's number is refused (SIP 403)
- [x] T007 [frontend] User's Number hint set to "The receiving party will see this number as the caller ID"
  (user's wording; replaces the hint text described in FR-002)
- [ ] T005 Test calls on a real number: both choices, warm and cold (manual)

Deploy order: backend, then worker, then frontend.
