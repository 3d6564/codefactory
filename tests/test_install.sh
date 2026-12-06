#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

fail() { echo "FAIL: $1" >&2; exit 1; }
assert_file() { [[ -f "$1" ]] || fail "missing file $1"; }
assert_contains() { grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }

assert_file "$PROJECT_DIR/components/codebrief/install.sh"
assert_file "$PROJECT_DIR/components/codereview/install.sh"
assert_file "$PROJECT_DIR/components/codespec/install.sh"
assert_contains "$PROJECT_DIR/README.md" 'pull request or merge request by URL or number'
assert_contains "$PROJECT_DIR/install.sh" 'pull request or merge request by URL or number'
assert_contains "$PROJECT_DIR/docs/art/codefactory.svg" '>CODEWRITER</text>'
assert_contains "$PROJECT_DIR/docs/art/codefactory.svg" '>CODESPEC</text>'
assert_contains "$PROJECT_DIR/docs/art/codefactory.svg" 'Codespec plans specifications and work tickets'
assert_contains "$PROJECT_DIR/docs/art/codefactory.svg" 'BRIEF  /  SPEC  /  BUILD  /  REVIEW  /  IMPROVE'
assert_contains "$PROJECT_DIR/README.md" 'CodeSpec plans specifications and work tickets'
if grep -qF '>WRITE CODE</text>' "$PROJECT_DIR/docs/art/codefactory.svg"; then
    fail "main banner still has an unnamed writing stage"
fi

if bash "$PROJECT_DIR/install.sh" >/dev/null 2>&1; then
    fail "missing component should fail"
fi

if bash "$PROJECT_DIR/install.sh" unknown --help >/dev/null 2>&1; then
    fail "unknown component should fail"
fi

mkdir -p "$TEMP_DIR/home" "$TEMP_DIR/project"

HOME="$TEMP_DIR/home" bash "$PROJECT_DIR/install.sh" \
    codebrief --agent prompt --global --yes >/dev/null
assert_file "$TEMP_DIR/home/.config/codebrief/codebrief.md"

bash "$PROJECT_DIR/install.sh" \
    codereview --agent prompt --local "$TEMP_DIR/project" --yes >/dev/null
assert_file "$TEMP_DIR/project/.codefactory/codereview.md"

bash "$PROJECT_DIR/install.sh" \
    codespec --agent prompt --format both --local "$TEMP_DIR/project" --yes >/dev/null
assert_file "$TEMP_DIR/project/.codefactory/codespec.md"
assert_file "$TEMP_DIR/project/.codefactory/skills/codespec/SKILL.md"

HOME="$TEMP_DIR/home" bash "$PROJECT_DIR/install.sh" \
    all --agent opencode --format both --global --yes >/dev/null
for component in codebrief codespec codewriter codereview; do
    assert_file "$TEMP_DIR/home/.config/opencode/agents/$component.md"
    assert_file "$TEMP_DIR/home/.config/opencode/skills/$component/SKILL.md"
done

mkdir -p "$TEMP_DIR/selection"
bash "$PROJECT_DIR/install.sh" \
    codespec,codewriter --agent prompt --format skill --local "$TEMP_DIR/selection" --yes >/dev/null
assert_file "$TEMP_DIR/selection/.codefactory/skills/codespec/SKILL.md"
assert_file "$TEMP_DIR/selection/.codefactory/skills/codewriter/SKILL.md"
[[ ! -e "$TEMP_DIR/selection/.codefactory/skills/codebrief" ]] || fail "unselected component installed"

mkdir -p "$TEMP_DIR/codex-project" "$TEMP_DIR/codex-skills" "$TEMP_DIR/codex-agents"
bash "$PROJECT_DIR/install.sh" \
    all --agent codex --format both --local "$TEMP_DIR/codex-project" --yes >/dev/null
assert_file "$TEMP_DIR/codex-project/.agents/skills/codefactory/SKILL.md"
cmp -s "$PROJECT_DIR/packaging/codex/codefactory/SKILL.md" \
    "$TEMP_DIR/codex-project/.agents/skills/codefactory/SKILL.md" || fail "workflow payload differs from source"
for component in codebrief codespec codewriter codereview; do
    assert_file "$TEMP_DIR/codex-project/.codex/agents/$component.toml"
    assert_file "$TEMP_DIR/codex-project/.agents/skills/$component/SKILL.md"
done
HOME="$TEMP_DIR/home" bash "$PROJECT_DIR/install.sh" \
    all --agent codex --format both --global --yes >/dev/null
cmp -s "$TEMP_DIR/codex-project/.agents/skills/codefactory/SKILL.md" \
    "$TEMP_DIR/home/.agents/skills/codefactory/SKILL.md" || fail "workflow differs by scope"
bash "$PROJECT_DIR/install.sh" \
    all --agent codex --format both --local "$TEMP_DIR/codex-project" </dev/null >/dev/null
bash "$PROJECT_DIR/install.sh" \
    all --agent codex --format skill --local "$TEMP_DIR/codex-skills" --yes >/dev/null
bash "$PROJECT_DIR/install.sh" \
    all --agent codex --format agent --local "$TEMP_DIR/codex-agents" --yes >/dev/null
bash "$PROJECT_DIR/install.sh" \
    codespec,codewriter --agent codex --format both --local "$TEMP_DIR/selection" --yes >/dev/null
for project in codex-skills codex-agents selection; do
    [[ ! -e "$TEMP_DIR/$project/.agents/skills/codefactory" ]] || fail "workflow installed for $project"
done
[[ ! -e "$TEMP_DIR/home/.config/opencode/skills/codefactory" ]] || fail "Codex workflow installed for OpenCode"

bash "$PROJECT_DIR/tests/test_permissions.sh"
echo "Codefactory dispatcher checks passed."
