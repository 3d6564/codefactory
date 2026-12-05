#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROMPT="$ROOT/prompt/codespec.md"
assert_contains() {
    grep -qF -- "$2" "$1" || { echo "FAIL: $1 lacks: $2" >&2; exit 1; }
}

# Check contract concepts across wrapped lines, not complete sentences or layout.
# These checks protect written instructions, not model behavior.
text="$(tr '\n' ' ' < "$PROMPT" | tr -s ' ')"
assert_contract() {
    [[ "$text" =~ $2 ]] || { echo "FAIL: missing $1 contract" >&2; exit 1; }
}
assert_contract 'planning boundary' 'new or existing projects.*do not implement product changes'
assert_contract 'role after switch or compaction' 'At each start or resume.*after an agent switch or compaction.*confirm the active role from the host.*Do not inherit implementation authority.*older role, request, approval, or summary'
assert_contract 'implementation handoff' 'In CodeSpec, do not edit product files, run shell commands, or start another agent.*For an implementation request, plan the work or offer a CodeWriter handoff.*ask the user to switch roles'
assert_contract 'prior approval does not transfer' 'Never treat a prior approval as permission to implement in CodeSpec'
assert_contract 'CodeBrief marker' '<!-- codebrief -->.*standalone comment.*first nonblank line after the top-level title'
assert_contract 'CodeBrief confirmation' 'explicit user confirmation.*Otherwise ask:.*CodeBrief been used'
assert_contract 'continue without CodeBrief' 'Offer CodeBrief.*without repeating its interview.*continue with confirmed guidance.*gaps'
assert_contract 'user-selected storage' 'where to save planning records.*confirm permission before writing'
assert_contract 'session export' 'chat-only.*export.*do not assume chat history persists'
assert_contract 'denied planning write' 'If the host denies a write, stop.*Do not try another path or use shell.*Provide an export'
assert_contract 'resume comparison' 'checkpoint: code revision or local state.*On resume, compare.*code, instruction, and ticket changes'
assert_contract 'resume conflicts' 'report unchecked state.*ask about conflicts before changing approved scope'
assert_contract 'short interview' "question tool.*small groups.*custom answers.*skip known answers.*Stop"
assert_contract 'observable acceptance' 'pass/fail criteria and evidence.*known project commands.*checks that need agreement'
assert_contract 'contracts over recipes' 'contracts, not code recipes.*internal choices to CodeWriter'
assert_contract 'unconfirmed scope' 'Show changes for new approval.*Never turn assumptions or unanswered questions into requirements'
assert_contract 'testable slices' 'small, independently testable deliverable.*not an isolated code layer'
assert_contract 'shared context' 'Reuse the plan fields.*link shared context instead of repeating'
assert_contract 'dependencies' 'dependency IDs or links.*cycles and missing prerequisites.*do not schedule dependent work in parallel.*blockers'
assert_contract 'draft fallback' 'do not require GitHub.*Without tools or permission.*ready-to-publish drafts.*offline'
assert_contract 'optional board' 'board organization as optional.*only on request.*verified identifiers, fields, and statuses'
assert_contract 'batch preview' 'exact publishing batch: destination.*ticket edits.*dependency links.*board changes.*metadata.*blockers'
assert_contract 'combined approval' 'Plan approval may cover this previewed batch where project rules permit.*do not ask again.*stricter per-action rules.*new approval'
assert_contract 'planning and publishing tools' 'Use only the selected planning path for local writes.*Use supported, authorized tracker tools for approved publication.*do not publish through shell commands'
assert_contract 'remote conflicts' 'recheck affected remote items.*ask about conflicts'
assert_contract 'partial failure' 'tool-confirmed IDs and URLs.*each success or failure.*partial failure, reconcile remote state before retrying.*avoid duplicates'
assert_contract 'handoff' 'CodeWriter selected tickets or draft IDs, plan location, checkpoint.*work order, blockers, required approvals'
assert_contract 'required issues' 'drafts do not replace required published issues'
assert_contract 'no implicit implementation' 'Do not invoke other capabilities without a user request.*Publication approval does not authorize implementation'
assert_contract 'no CodeWriter launch from CodeSpec' 'Do not start CodeWriter from CodeSpec.*ask the user to switch roles'

assert_contains "$ROOT/README.md" 'to-spec/SKILL.md'
assert_contains "$ROOT/README.md" 'to-tickets/SKILL.md'
assert_contains "$ROOT/README.md" 'CodeSpec uses original text'
assert_contains "$ROOT/packaging/opencode/agent-frontmatter.md" 'action: subagent, resource: "*", effect: deny'
assert_contains "$ROOT/packaging/opencode/agent-frontmatter.md" 'action: "*", resource: "*", effect: ask'
assert_contains "$ROOT/packaging/opencode/command.md" 'Do not implement product changes.'
echo "CodeSpec prompt checks passed."
