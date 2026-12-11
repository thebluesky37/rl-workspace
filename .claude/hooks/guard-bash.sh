#!/usr/bin/env bash
# PreToolUse hook for Bash: enforce the workspace safety rules that CLAUDE.md states.
# - deny pushing the workspace repository or adding a remote to it
# - deny commands that drop or reset databases
# - ask before EF migrations and database updates, which only run when the user asks
# Pattern matching is a safety net, not a parser; CLAUDE.md rules still apply.

set -u

WORKSPACE="${CLAUDE_PROJECT_DIR:-/Users/thanhnguyen/rl-workspace}"

input=$(cat)
command=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')
cwd=$(printf '%s' "$input" | jq -r '.cwd // empty')

if [ -z "$command" ]; then
    exit 0
fi

decide() {
    local decision="$1"
    local reason="$2"
    jq -n --arg decision "$decision" --arg reason "$reason" '{
        hookSpecificOutput: {
            hookEventName: "PreToolUse",
            permissionDecision: $decision,
            permissionDecisionReason: $reason
        }
    }'
    exit 0
}

matches() {
    printf '%s' "$command" | grep -Eiq "$1"
}

targets_workspace() {
    if matches "rl-workspace"; then
        return 0
    fi
    if [ "$cwd" = "$WORKSPACE" ] && ! matches '(^|[;&|[:space:]])cd[[:space:]]|git[[:space:]]+-C[[:space:]]'; then
        return 0
    fi
    return 1
}

if matches 'git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+(push|remote[[:space:]]+(add|set-url))' && targets_workspace; then
    decide "deny" "The rl-workspace repository is local only. Never add a remote or push it."
fi

if matches 'drop[[:space:]]+(database|schema)|dotnet[[:space:]]+ef[[:space:]]+database[[:space:]]+drop|(^|[[:space:];&|])dropdb[[:space:]]|alembic[[:space:]]+downgrade[[:space:]]+base'; then
    decide "deny" "Dropping or resetting a database is forbidden in RocketLevel repositories."
fi

if matches 'dotnet[[:space:]]+ef[[:space:]]+migrations[[:space:]]+(add|remove)'; then
    decide "ask" "EF migrations are created or removed only when the user explicitly asks. Confirm this one."
fi

if matches 'dotnet[[:space:]]+ef[[:space:]]+database[[:space:]]+update|alembic[[:space:]]+downgrade|(docker[[:space:]]+compose|docker-compose)[^;&|]*[[:space:]]down[^;&|]*[[:space:]](-v|--volumes)'; then
    decide "ask" "This changes or deletes database state. Confirm it targets a disposable local database."
fi

exit 0
