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

bash "$PROJECT_DIR/tests/test_permissions.sh"
echo "Codefactory dispatcher checks passed."
