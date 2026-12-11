<!--
Sync Impact Report
- Version change: unversioned template -> 1.0.0 (first ratified constitution)
- Principles defined: I. Repository Rules Govern Code; II. Explicit Cross-Repository Contracts;
  III. Security and Tenant Isolation (NON-NEGOTIABLE); IV. Safe Data Evolution;
  V. Safe Verification; VI. Honest Documentation and Capabilities
- Sections defined: Workspace Structure; Development Workflow and Quality Gates; Governance
- Templates: plan, spec and tasks templates need no change; the workspace conventions for
  affected repositories and task prefixes live in CLAUDE.md
- Follow-up TODOs: none
-->

# RocketLevel Workspace Constitution

## Core Principles

### I. Repository Rules Govern Code

- Each repository's own constitution, `AGENTS.md` and `CLAUDE.md` govern code in that
  repository. This constitution adds cross-repository rules and never weakens them.
- Every plan MUST list the affected repositories and name the rules applied in each.
- The Social Connector constitution (`rl-social-connector/.specify/memory/constitution.md`)
  and the AI Agent Worker constitution (`rl-ai-agent-worker/.specify/memory/constitution.md`)
  MUST be checked whenever those repositories change.

Rationale: each codebase has its own enforced conventions; a workspace feature must not
bypass them.

### II. Explicit Cross-Repository Contracts

- Every interface between repositories (HTTP APIs, RabbitMQ messages, database read views,
  shared fixtures, agent configuration fields, embed tokens) MUST be written in the feature's
  `contracts/` folder before implementation.
- Contract changes MUST be backward compatible during rollout, or the plan MUST define the
  deploy order that keeps every running version working.
- Producers MUST land before consumers in the task order.

Rationale: repositories deploy independently; an undocumented contract breaks production
between deploys.

### III. Security and Tenant Isolation (NON-NEGOTIABLE)

- Tenant membership and ownership MUST be checked on the server. Client-supplied ownership
  MUST NEVER be trusted.
- Secrets, tokens, cookies, credentials, raw request or response bodies and queue payloads
  MUST NOT appear in logs, specs, docs, fixtures, snapshots or exception bodies.
- Credentials MUST be stored encrypted.

Rationale: RocketLevel holds customer social, telephony and analytics access.

### IV. Safe Data Evolution

- Released migrations MUST be immutable; schema changes MUST be additive.
- No change MAY reset, drop or recreate a shared database.
- Backend EF migrations are generated only when the user explicitly asks.

Rationale: production data must survive every deploy.

### V. Safe Verification

- Each touched repository's tests and formatters MUST pass before its tasks are complete.
- Database tests MUST use disposable localhost databases only.
- Development and tests MUST NOT publish or revoke real social content, place real calls,
  send real messages or deploy infrastructure.

Rationale: verification must never affect real customers.

### VI. Honest Documentation and Capabilities

- Only implemented behaviour MAY be documented or advertised.
- Third-party API behaviour MUST come from official provider documentation, with sources
  recorded in research notes.
- API changes MUST update OpenAPI metadata and repository docs in the same change.

Rationale: callers and app reviewers rely on what the documentation says.

## Workspace Structure

- This workspace holds specs only and is versioned in its own local git repository. Code lives in the sibling repositories listed in
  `CLAUDE.md` and is edited by absolute path.
- Specs, plans, research, contracts and tasks are written in English.

## Development Workflow and Quality Gates

- Every `plan.md` MUST include a Constitution Check against Principles I-VI and the rules of
  each affected repository, before research and again after design. Violations are justified
  in Complexity Tracking.
- Tasks MUST be prefixed with their repository and use absolute paths.
- Commits are made only when the user asks, per repository, with a Conventional Commits type
  prefix and the identity defined in `CLAUDE.md`.

## Governance

- This constitution governs workspace specs and cross-repository rules. A conflict with a
  repository's own rules is resolved in favour of the stricter rule.
- Amendments update this file and its Sync Impact Report. Versioning follows semantic
  versioning.

**Version**: 1.0.0 | **Ratified**: 2026-12-11 | **Last Amended**: 2026-12-11
