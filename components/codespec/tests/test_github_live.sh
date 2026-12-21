#!/usr/bin/env bash
# Verify a CodeSpec-created issue and close only that test issue.
set -euo pipefail

repo=3d6564/codefactory
run_id="$(date -u +%Y%m%dT%H%M%SZ)-$$"
title="CodeSpec live smoke test $run_id"
body="Temporary issue created by CodeSpec to verify approval-gated GitHub publishing. Run: $run_id."

command -v gh >/dev/null || { echo 'Install GitHub CLI before running this check.' >&2; exit 1; }
gh auth status --hostname github.com >/dev/null 2>&1 || {
    echo 'Sign in to GitHub CLI with permission to close issues in 3d6564/codefactory.' >&2
    exit 1
}

printf '%s\n' \
    "In CodeSpec, read README.md, issue #70, and PR #71 from GitHub in $repo." \
    'Stop if any read fails or if the publishing tool is not available.' \
    'Ask CodeSpec to preview the following issue, then reject the first publication request.' \
    'Verify no issue was created. Request the same draft again and approve it once.' \
    "Repository: $repo" \
    "Title: $title" \
    "Body: $body"

read -r -p 'After the reads and rejection check pass, enter the approved issue number: ' number
[[ "$number" =~ ^[1-9][0-9]*$ ]] || { echo 'Enter a GitHub issue number.' >&2; exit 1; }

# Do not close an unrelated issue, even if the user mistypes the number.
if ! gh issue view "$number" --repo "$repo" --json title,body,state |
    python3 -c '
import json, sys
issue = json.load(sys.stdin)
sys.exit(not (
    issue["state"] == "OPEN"
    and issue["title"] == sys.argv[1]
    and issue["body"].rstrip("\r\n") == sys.argv[2]
))
' "$title" "$body"; then
    echo 'The open issue does not match this run. No issue was closed.' >&2
    exit 1
fi

gh issue close "$number" --repo "$repo" --reason completed
[[ "$(gh issue view "$number" --repo "$repo" --json state --jq .state)" == CLOSED ]]
printf 'Smoke test passed. Closed https://github.com/%s/issues/%s\n' "$repo" "$number"
