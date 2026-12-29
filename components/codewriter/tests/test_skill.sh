#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILL="$ROOT/SKILL.md"

fail() { echo "FAIL: $1" >&2; exit 1; }
[[ -f "$SKILL" ]] || fail "missing standalone skill"
[[ -f "$ROOT/AGENTS.md" ]] || fail "missing scoped agent instructions"
[[ -f "$ROOT/README.md" ]] || fail "missing README"
grep -qF 'src="docs/art/codewriter.svg"' "$ROOT/README.md" || fail "missing README banner reference"
[[ -f "$ROOT/docs/art/codewriter.svg" ]] || fail "missing Codewriter banner"
for label in 'PLAN  /  IMPLEMENT  /  VERIFY' 'CODEWRITER' 'CODE + TESTS' 'aria-labelledby="title desc"'; do
    grep -qF -- "$label" "$ROOT/docs/art/codewriter.svg" || fail "missing banner label: $label"
done
for token in '<!-- codebrief -->' 'guided' 'focused' 'autonomous' 'memory' 'authorization' 'docstring' 'tests' 'trust' 'CodeReview' 'Do not' ; do
    grep -qiF -- "$token" "$SKILL" || fail "missing contract term: $token"
done
grep -q 'def read_records' "$SKILL" || fail "missing docstring example"
# Regression contract for #38. These checks guard prompt rules, not model execution.
for rule in \
    'Read the project `INSTRUCTIONS.md` directly' \
    'exact standalone `<!-- codebrief -->` on the first nonblank line after the top-level heading of an applicable `INSTRUCTIONS.md` file.' \
    'An unmarked parent does not cancel that marker.' \
    'Run CodeBrief only on request.' \
    'a failed check does not show that a marker is absent.' \
    'Do not require `rg` or hide errors.' \
    'ask once per project whether to continue.' \
    'in handoff and compaction summaries.' \
    'Do not repeat resolved questions.' \
    'If the record is missing on resume, reread the files before asking.' \
    'Recheck when the project or applicable guidance changes.'
do
    grep -qF -- "$rule" "$SKILL" || fail "missing CodeBrief confirmation rule: $rule"
done

for rule in \
    'offer a CodeReview subagent handoff only when the user requests or approves it' \
    'Pass the selected local scope explicitly' \
    'Require the subagent to use the same local CodeReview rules' \
    'Require host-enforced read-only permissions where available' \
    'Do not include the optional handoff in hosts that do not support delegation'
do
    grep -qiF -- "$rule" "$SKILL" || fail "missing CodeReview handoff rule: $rule"
done

# Guard the solution order and its limits in the prompt, not agent behavior.
solution_rules="$(sed -n '/^## Choose a solution$/,/^## Code requirements$/p' "$SKILL")"
expected_order=$'1. Reuse a project helper or follow an existing project pattern.\n2. Use a standard-library or platform feature.\n3. Use a dependency the project already has.\n4. Write new code only if none of the earlier options meets the requirements.'
[[ "$(grep -E '^[0-9]+\. ' <<< "$solution_rules")" == "$expected_order" ]] \
    || fail "missing or incorrect solution order"
for rule in \
    'Check whether the request can be met without adding code.' \
    'Prefer readable code over a shorter patch.' \
    'affected callers and tests' \
    $'This order does not override project rules, approvals, compatibility,\nsecurity, accessibility, error handling, or required checks.'
do
    [[ "$solution_rules" == *"$rule"* ]] || fail "missing solution rule: $rule"
done
# Regression contract for #64. These checks inspect instructions and the PR
# template; they do not establish how a model will assess actual evidence.
evidence_rules="$(sed -n '/^## Acceptance evidence$/,/^## Tools and handoff$/p' "$SKILL")"
for rule in \
    'In the handoff and any required PR description, list each approved issue/spec' \
    'criterion once as `Criterion | Status | Evidence or reason`. Preserve IDs or' \
    'original wording; do not redefine or invent criteria.' \
    '**Pass:** Evidence demonstrates the whole criterion.' \
    '**Fail:** Evidence demonstrates failure, even if other checks pass.' \
    '**Not verified:** Evidence is insufficient or a check was skipped/unavailable;' \
    'explain why. For partial evidence without failure, name coverage and gaps.' \
    'Cite commands/results, test names/run links, or authorized manual checks. Reuse' \
    'evidence only when it directly demonstrates each criterion; unrelated green' \
    'checks never establish Pass. Report repository-wide checks separately.' \
    'If no approved criteria exist, say so without inventing a checklist; retain the' \
    'normal check summary, including skipped/unavailable checks and reasons.'
do
    [[ "$evidence_rules" == *"$rule"* ]] || fail "missing acceptance evidence rule: $rule"
done

pr_template="$ROOT/../../.github/pull_request_template.md"
for rule in \
    '## Acceptance evidence' \
    "Use the approved issue or spec. Keep each criterion's ID or original wording" \
    'and list every criterion once.' \
    'the whole criterion, Fail for a demonstrated failure, or Not verified for' \
    'insufficient evidence or a skipped or unavailable check.' \
    'without a demonstrated failure, name the covered portion and remaining gap.' \
    '| Criterion | Status | Evidence or reason |' \
    'a green unrelated check never establishes Pass.' \
    'available, replace the table with "No approved acceptance criteria are available."' \
    'Keep the check summary below in either case.' \
    '## Validation' \
    '- [ ] `bash tests/test_install.sh`' \
    '- [ ] `bash components/codebrief/tests/test_install.sh`' \
    '- [ ] `bash components/codereview/tests/test_install.sh`' \
    '- [ ] Additional validation is listed below, or is not required.'
do
    grep -qF -- "$rule" "$pr_template" || fail "missing PR evidence or validation rule: $rule"
done
echo "CodeWriter skill contract checks passed."
