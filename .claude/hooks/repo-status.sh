#!/usr/bin/env bash
# SessionStart hook: print the git state of every RocketLevel repository so Claude knows
# which branch each one is on before it plans or edits anything. Uses cached remote refs
# only (no fetch), so it is fast and needs no network or credentials.

set -u

WORKSPACE="${CLAUDE_PROJECT_DIR:-/Users/thanhnguyen/rl-workspace}"

REPOS=(
    "backend:/Users/thanhnguyen/rocket-level-backend"
    "frontend:/Users/thanhnguyen/rocket-level-frontend"
    "connector:/Users/thanhnguyen/rl-social-connector"
    "worker:/Users/thanhnguyen/rl-ai-agent-worker"
    "dashboard:/Users/thanhnguyen/rl-ai-agent-dashboard-be"
)

describe_upstream() {
    local path="$1"
    local counts
    if ! git -C "$path" rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1; then
        echo "no upstream"
        return
    fi
    counts=$(git -C "$path" rev-list --left-right --count '@{u}...HEAD' 2>/dev/null)
    local behind="${counts%%[[:space:]]*}"
    local ahead="${counts##*[[:space:]]}"
    echo "ahead ${ahead}, behind ${behind} (cached refs)"
}

echo "RocketLevel repository state at session start:"

for entry in "${REPOS[@]}"; do
    key="${entry%%:*}"
    path="${entry#*:}"
    if [ ! -d "$path/.git" ]; then
        echo "- ${key}: missing at ${path}"
        continue
    fi
    branch=$(git -C "$path" branch --show-current 2>/dev/null)
    branch="${branch:-detached HEAD}"
    changed=$(git -C "$path" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
    upstream=$(describe_upstream "$path")
    echo "- ${key} (${path}): branch ${branch}; ${upstream}; ${changed} uncommitted file(s)"
done

feature_file="${WORKSPACE}/.specify/feature.json"
if [ -f "$feature_file" ]; then
    feature=$(jq -r '.feature_directory // empty' "$feature_file" 2>/dev/null)
    echo "Active Spec Kit feature: ${feature:-none}"
else
    echo "Active Spec Kit feature: none"
fi

echo "Uncommitted files may be the user's own work in progress: do not discard or commit them without asking."
