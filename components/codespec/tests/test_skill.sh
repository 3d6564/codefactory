#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROMPT="$ROOT/prompt/codespec.md"
assert_contains() {
    grep -qF -- "$2" "$1" || { echo "FAIL: $1 lacks: $2" >&2; exit 1; }
}

# These checks protect written contracts, not model behavior.
for contract in \
    'Support new projects and changes to existing projects.' \
    'Use the host'\''s question tool when available.' \
    'first nonblank line after the top-level title.' \
    'Has CodeBrief been used for this project?' \
    'Let the user continue without it' \
    'Do not assume chat history will persist.' \
    'code, instruction,' \
    'ticket changes since the recorded checkpoint.' \
    'Ask about' \
    'conflicts before changing approved scope.' \
    'Define contracts, not code recipes' \
    'small, independently testable deliverable' \
    'Check for cycles and missing' \
    '**Acceptance criteria:** observable pass/fail conditions' \
    '**Dependencies and work order:** draft IDs or tracker links' \
    'Do not require GitHub' \
    'Offer board organization as an option, not a prerequisite.' \
    'Do not treat plan approval as publication approval.' \
    'Scope changes need new approval.' \
    'recheck the affected remote items for conflicting changes.' \
    'Reconcile actual remote state before retrying' \
    'A saved draft does not replace a required published issue.' \
    'Do not start CodeWriter or delegate implementation without a user request.'; do
    assert_contains "$PROMPT" "$contract"
done

assert_contains "$ROOT/README.md" 'to-spec/SKILL.md'
assert_contains "$ROOT/README.md" 'to-tickets/SKILL.md'
assert_contains "$ROOT/README.md" 'CodeSpec uses original text'
assert_contains "$ROOT/packaging/opencode/agent-frontmatter.md" 'task: deny'
assert_contains "$ROOT/packaging/opencode/agent-frontmatter.md" 'edit: ask'
assert_contains "$ROOT/packaging/opencode/command.md" 'Do not implement product changes.'
echo "CodeSpec prompt checks passed."
