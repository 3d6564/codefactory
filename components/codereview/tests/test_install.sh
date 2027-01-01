#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

fail() { echo "FAIL: $1" >&2; exit 1; }
assert_file() { [[ -f "$1" ]] || fail "missing file $1"; }
assert_contains() { grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }

assert_marker_contract() {
    local placement='comment on the first nonblank line after the top-level title'
    local file normalized

    for file in "$PROJECT_DIR/prompt/codereview.md" \
        "$PROJECT_DIR/AGENTS.md" "$PROJECT_DIR/README.md"; do
        normalized="$(tr '\r\n\t' '   ' < "$file" | tr -s ' ')"
        [[ "$normalized" == *"$placement"* ]] \
            || fail "$file does not define the Codebrief marker placement"
    done
}

assert_no_code_changes_contract() {
    local rule='Never edit target repository files'
    local file normalized

    for file in "$PROJECT_DIR/prompt/codereview.md" \
        "$PROJECT_DIR/AGENTS.md" "$PROJECT_DIR/README.md"; do
        normalized="$(tr '\r\n\t' '   ' < "$file" | tr -s ' ')"
        [[ "$normalized" == *"$rule"* ]] \
            || fail "$file does not prohibit target repository edits"
    done
}

assert_merge_contract() {
    local completion_rule='after completing the review'
    local request_rule='receiving an explicit user request to merge it'
    local file normalized

    for file in "$PROJECT_DIR/prompt/codereview.md" \
        "$PROJECT_DIR/AGENTS.md" "$PROJECT_DIR/README.md"; do
        normalized="$(tr '\r\n\t' '   ' < "$file" | tr -s ' ')"
        [[ "$normalized" == *"$completion_rule"* ]] \
            || fail "$file does not require review completion before merge"
        [[ "$normalized" == *"$request_rule"* ]] \
            || fail "$file does not require an explicit user request to merge"
    done
}

# Check the review instructions, not a model's compliance with them (#65).
assert_acceptance_evidence_contract() {
    local evidence rule
    evidence="$(sed -n '/^## Acceptance evidence$/,/^## Remote Changes$/p' \
        "$PROJECT_DIR/prompt/codereview.md" | tr '\n' ' ' | tr -s ' ')"
    for rule in \
        "Use approved ticket/spec criteria, not the author's checklist, as the source." \
        'Preserve IDs or wording and assess every criterion, including omitted ones,' \
        'against the selected changes, evidence, and permitted checks.' \
        'independent checks of high-risk or weakly supported claims' \
        'and unrelated green CI are not proof.' \
        'Keep normal code review and findings first,' \
        'Criterion | Status | Evidence or reason' \
        '**Pass:** Evidence demonstrates the whole criterion; cite it.' \
        '**Fail:** Evidence demonstrates a failure; cite the change or check.' \
        '**Not verified:** Evidence is missing, inaccessible, or partial, or a check was denied/unavailable.' \
        'Explain the gap and any portion already established.' \
        'Flag unsupported claims. Distinguish static inspection from executed checks.' \
        'If the spec or CodeWriter evidence section is missing, identify that limitation and continue normal review' \
        'do not invent criteria.' \
        'Keep local scope and existing permissions:' \
        'or automatic merge authority are granted by this evidence assessment.'
    do
        [[ "$evidence" == *"$rule"* ]] || fail "missing acceptance evidence rule: $rule"
    done
    for scenario in 104 105; do
        assert_file "$PROJECT_DIR/tests/manual/scenarios/$scenario.md"
        assert_contains "$PROJECT_DIR/tests/manual/expected-results.md" "| $scenario"
        assert_contains "$PROJECT_DIR/tests/manual/results-template.md" "| $scenario"
    done
}

assert_file "$PROJECT_DIR/prompt/codereview.md"
assert_file "$PROJECT_DIR/packaging/opencode/agent-frontmatter.md"
assert_file "$PROJECT_DIR/packaging/opencode/command.md"
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'For a more independent review'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'Has Codebrief been used'
assert_marker_contract
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'Use these choices in this'
assert_contains "$PROJECT_DIR/prompt/codereview.md" '**Yes (Recommended)**, **No**, and **I don'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'GitHub, GitLab, and other'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'provider URL or a positive'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'Do not block a local review'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'Follow-up Verification'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'Fixed**, **Not fixed**, or **Cannot check'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'Network approval does not authorize review-comment resolution'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'Do not resolve unrelated, outdated, informational, or duplicate review'
assert_contains "$PROJECT_DIR/prompt/codereview.md" '## Local Review'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'staged changes'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'unstaged changes'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'supplied patch file'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'git diff --cached'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'git diff'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'When staged and unstaged'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'changes both exist'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'honor the requested scope'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'Do not apply the patch'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'network access'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'patch locations'
assert_contains "$PROJECT_DIR/prompt/codereview.md" 'checks skipped'
assert_contains "$PROJECT_DIR/README.md" '/codereview --staged'
assert_contains "$PROJECT_DIR/README.md" '/codereview --unstaged'
assert_contains "$PROJECT_DIR/README.md" '/codereview --patch'
assert_no_code_changes_contract
assert_merge_contract
assert_acceptance_evidence_contract
for file in "$PROJECT_DIR/prompt/codereview.md" \
    "$PROJECT_DIR/AGENTS.md" "$PROJECT_DIR/README.md"; do
    assert_contains "$file" 'No immediate recommendations'
    assert_contains "$file" 'Do not invent findings, test risks, style notes, or filler suggestions'
done

if bash "$PROJECT_DIR/install.sh" --local >/dev/null 2>&1; then
    fail "--local without a path should fail"
fi

if bash "$PROJECT_DIR/install.sh" --global --yes >/dev/null 2>&1; then
    fail "--yes without --agent should fail"
fi

if bash "$PROJECT_DIR/install.sh" --agent unknown --global --yes >/dev/null 2>&1; then
    fail "unknown --agent should fail"
fi

mkdir -p "$TEMP_DIR/home" "$TEMP_DIR/project"

HOME="$TEMP_DIR/home" bash "$PROJECT_DIR/install.sh" --agent opencode --global --yes >/dev/null
assert_file "$TEMP_DIR/home/.config/opencode/agents/codereview.md"
assert_file "$TEMP_DIR/home/.config/opencode/commands/codereview.md"
assert_contains "$TEMP_DIR/home/.config/opencode/agents/codereview.md" 'action: "*", resource: "*", effect: deny'

bash "$PROJECT_DIR/install.sh" --agent claude --local "$TEMP_DIR/project" --yes >/dev/null
assert_file "$TEMP_DIR/project/.claude/agents/codereview.md"
assert_file "$TEMP_DIR/project/.claude/skills/codereview/SKILL.md"

bash "$PROJECT_DIR/install.sh" --agent cursor --local "$TEMP_DIR/project" --yes >/dev/null
assert_file "$TEMP_DIR/project/.cursor/skills/codereview/SKILL.md"

bash "$PROJECT_DIR/install.sh" --agent copilot --local "$TEMP_DIR/project" --yes >/dev/null
assert_file "$TEMP_DIR/project/.github/agents/codereview.agent.md"

HOME="$TEMP_DIR/home" bash "$PROJECT_DIR/install.sh" --agent codex --global --yes >/dev/null
assert_file "$TEMP_DIR/home/.codex/agents/codereview.toml"
assert_contains "$TEMP_DIR/home/.codex/agents/codereview.toml" 'sandbox_mode = "read-only"'

HOME="$TEMP_DIR/home" bash "$PROJECT_DIR/install.sh" --agent prompt --global --yes >/dev/null
assert_file "$TEMP_DIR/home/.config/codefactory/codereview.md"

bash "$PROJECT_DIR/install.sh" --agent opencode --local "$TEMP_DIR/project" --yes >/dev/null
assert_file "$TEMP_DIR/project/.opencode/agents/codereview.md"
assert_file "$TEMP_DIR/project/.opencode/commands/codereview.md"
assert_contains "$TEMP_DIR/project/.opencode/agents/codereview.md" "For a more independent review"
assert_contains "$TEMP_DIR/project/.opencode/agents/codereview.md" "Has Codebrief been used"
for root in "$TEMP_DIR/project/.opencode" "$TEMP_DIR/home/.config/opencode"; do
    command_file="$root/commands/codereview.md"
    agent_file="$root/agents/codereview.md"
    for input in '$ARGUMENTS' '--staged' '--unstaged' '--patch <path>' \
        'provider URL' 'unambiguous item number' 'no PR, remote, or network'; do
        assert_contains "$command_file" "$input"
    done
    assert_contains "$agent_file" 'git show :<path>'
    assert_contains "$agent_file" 'not the working tree'
    assert_contains "$agent_file" 'compare the index with the working tree'
    assert_contains "$agent_file" 'Do not apply the patch'
    assert_contains "$agent_file" 'Ask before network access'
done

for installed in \
    "$TEMP_DIR/project/.opencode/agents/codereview.md" \
    "$TEMP_DIR/project/.claude/agents/codereview.md" \
    "$TEMP_DIR/project/.claude/skills/codereview/SKILL.md" \
    "$TEMP_DIR/project/.cursor/skills/codereview/SKILL.md" \
    "$TEMP_DIR/project/.github/agents/codereview.agent.md" \
    "$TEMP_DIR/home/.codex/agents/codereview.toml" \
    "$TEMP_DIR/home/.config/codefactory/codereview.md"
do
    assert_contains "$installed" '## Acceptance evidence'
    assert_contains "$installed" 'Criterion | Status | Evidence or reason'
done

mkdir -p "$TEMP_DIR/refusal-home/.config/opencode/agents"
printf 'old agent\n' > "$TEMP_DIR/refusal-home/.config/opencode/agents/codereview.md"
if printf 'n\n' | HOME="$TEMP_DIR/refusal-home" \
    bash "$PROJECT_DIR/install.sh" --agent opencode --global >/dev/null 2>&1; then
    fail "declining replacement should return a failure"
fi
[[ ! -e "$TEMP_DIR/refusal-home/.config/opencode/commands/codereview.md" ]] \
    || fail "declined install should not create a command"

mkdir -p "$TEMP_DIR/conflict-home/.config/opencode/agent"
printf 'competing agent\n' > "$TEMP_DIR/conflict-home/.config/opencode/agent/codereview.md"
if HOME="$TEMP_DIR/conflict-home" \
    bash "$PROJECT_DIR/install.sh" --agent opencode --global --yes >/dev/null 2>&1; then
    fail "alternate agent path should block installation"
fi

echo "Codefactory installer checks passed."
