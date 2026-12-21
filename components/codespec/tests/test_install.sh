#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT
fail() { echo "FAIL: $1" >&2; exit 1; }
assert_file() { [[ -f "$1" ]] || fail "missing file $1"; }
assert_contains() { grep -qF -- "$2" "$1" || fail "$1 lacks: $2"; }
assert_prompt_copy() {
    local lines
    lines="$(wc -l < "$ROOT/prompt/codespec.md")"
    tail -n "$lines" "$1" > "$TEMP_DIR/prompt-copy"
    cmp -s "$ROOT/prompt/codespec.md" "$TEMP_DIR/prompt-copy" || fail "prompt copy differs: $1"
}

# Exercise every host, format, and scope without touching real agent settings.
for scope in local global; do
    for host in opencode prompt claude cursor copilot codex; do
        for format in skill agent both; do
            dir="$TEMP_DIR/$scope-$host-$format"
            mkdir -p "$dir"
            args=(--agent "$host" --format "$format" --yes)
            if [[ "$scope" == local ]]; then args+=(--local "$dir")
            else args+=(--global); fi
            HOME="$dir" bash "$ROOT/install.sh" "${args[@]}"
            root="$dir"
            case "$host" in
                opencode) root="$dir/.opencode"; [[ "$scope" == global ]] && root="$dir/.config/opencode" ;;
                claude) root="$dir/.claude" ;;
                cursor) root="$dir/.cursor" ;;
                copilot) root="$dir/.github"; [[ "$scope" == global ]] && root="$dir/.copilot" ;;
                codex) root="$dir/.agents" ;;
                prompt) root="$dir/.codefactory"; [[ "$scope" == global ]] && root="$dir/.config/codefactory" ;;
            esac
            skill="$root/skills/codespec/SKILL.md"
            if [[ "$format" != agent || "$host" == cursor ]]; then
                assert_file "$skill"
                assert_prompt_copy "$skill"
                if [[ "$host" != prompt ]]; then
                    assert_contains "$skill" 'name: codespec'
                    assert_contains "$skill" 'description: Plan a specification'
                fi
            else
                [[ ! -e "$skill" ]] || fail "agent-only install created a skill"
            fi
            case "$host" in
                opencode) agent="$root/agents/codespec.md" ;;
                claude) agent="$root/agents/codespec.md" ;;
                copilot) agent="$root/agents/codespec.agent.md" ;;
                codex) agent="$dir/.codex/agents/codespec.toml" ;;
                cursor) agent="$skill" ;;
                prompt) agent="$root/codespec.md" ;;
            esac
            if [[ "$format" != skill || "$host" == cursor ]]; then
                assert_file "$agent"
                assert_contains "$agent" '# CodeSpec'
                if [[ "$host" != codex ]]; then assert_prompt_copy "$agent"; fi
                if [[ "$host" == opencode ]]; then
                    assert_file "$root/commands/codespec.md"
                    assert_contains "$agent" 'action: "*", resource: "*", effect: ask'
                    assert_contains "$agent" 'action: edit, resource: "*", effect: deny'
                    assert_contains "$agent" 'action: shell, resource: "*", effect: deny'
                    assert_contains "$agent" 'action: subagent, resource: "*", effect: deny'
                elif [[ "$host" == codex ]]; then
                    assert_contains "$agent" 'sandbox_mode = "workspace-write"'
                    # The generated TOML adds one blank line and its closing delimiter.
                    head -n -2 "$agent" > "$TEMP_DIR/codex-body"
                    assert_prompt_copy "$TEMP_DIR/codex-body"
                elif [[ "$host" == prompt ]]; then
                    cmp -s "$ROOT/prompt/codespec.md" "$agent" || fail "portable prompt differs"
                fi
            else
                [[ ! -e "$agent" ]] || fail "skill-only install created an agent"
            fi
            # Identical installs do not ask to replace files.
            repeat=()
            for arg in "${args[@]}"; do
                [[ "$arg" == --yes ]] || repeat+=("$arg")
            done
            HOME="$dir" bash "$ROOT/install.sh" "${repeat[@]}" </dev/null
        done
    done
done

# Only an explicit opt-in checks GitHub authentication and installs the tools.
mkdir -p "$TEMP_DIR/bin" "$TEMP_DIR/github-home" "$TEMP_DIR/github-project"
cat > "$TEMP_DIR/bin/gh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" >> "$GH_CALLS"
exit "${GH_EXIT_STATUS:-0}"
EOF
chmod +x "$TEMP_DIR/bin/gh"
(
    export HOME="$TEMP_DIR/github-home" PATH="$TEMP_DIR/bin:$PATH"
    export GH_CALLS="$TEMP_DIR/gh-calls"
    project="$TEMP_DIR/github-project"
    args=(--agent opencode --local "$project")
    printf '%s\n' '{"mcp":{"servers":{"other":{"disabled":true}}}}' > "$project/opencode.json"
    cp "$project/opencode.json" "$TEMP_DIR/original-config"
    printf 'yes\n' | bash "$ROOT/install.sh" "${args[@]}" --yes
    printf 'yes\n' | bash "$ROOT/install.sh" "${args[@]}" --format skill
    printf '\n\n' | bash "$ROOT/install.sh" "${args[@]}"
    [[ ! -e "$GH_CALLS" ]] || fail "setup called gh without consent"
    plugin=plugins/codefactory-codespec-github/index.js
    [[ ! -e "$project/.opencode/$plugin" ]] || fail "setup installed a publisher without consent"

    printf '\nyes\n' | bash "$ROOT/install.sh" "${args[@]}" --format both > "$TEMP_DIR/github-output"
    printf '%s\n' auth status --hostname github.com > "$TEMP_DIR/expected-calls"
    diff -u "$TEMP_DIR/expected-calls" "$GH_CALLS" || fail "wrong local authentication check"
    assert_contains "$TEMP_DIR/github-output" 'CodeSpec GitHub tools installed'
    cmp "$ROOT/packaging/opencode/issue-publisher.js" "$project/.opencode/$plugin"
    cmp "$TEMP_DIR/original-config" "$project/opencode.json"

    bash "$ROOT/install.sh" --agent opencode --global --yes
    printf '\nyes\n' | bash "$ROOT/install.sh" --agent opencode --global
    printf '%s\n' auth status --hostname github.com >> "$TEMP_DIR/expected-calls"
    diff -u "$TEMP_DIR/expected-calls" "$GH_CALLS" || fail "wrong global authentication check"
    cmp "$ROOT/packaging/opencode/issue-publisher.js" "$HOME/.config/opencode/$plugin"

    if printf '\nyes\n' | GH_EXIT_STATUS=1 bash "$ROOT/install.sh" "${args[@]}" \
        > "$TEMP_DIR/github-failure" 2>&1; then
        fail "missing GitHub authentication reported success"
    fi
    assert_contains "$TEMP_DIR/github-failure" 'gh auth login --hostname github.com'
    assert_file "$project/.opencode/agents/codespec.md"
)

mkdir -p "$TEMP_DIR/refusal/.opencode/agents"
printf 'existing user text\n' > "$TEMP_DIR/refusal/.opencode/agents/codespec.md"
if printf 'n\n' | bash "$ROOT/install.sh" --agent opencode --local "$TEMP_DIR/refusal"; then
    fail "declined replacement succeeded"
fi
assert_contains "$TEMP_DIR/refusal/.opencode/agents/codespec.md" 'existing user text'
[[ ! -e "$TEMP_DIR/refusal/.opencode/commands/codespec.md" ]] || fail "decline wrote command"

mkdir -p "$TEMP_DIR/codespec-migration/.opencode/agents"
cat > "$TEMP_DIR/codespec-migration/.opencode/agents/codespec.md" <<'EOF'
---
model: test/preserve
permissions:
  - {action: "*", resource: "*", effect: ask}
  # codefactory-codespec-planning-path: docs/plans/*
  - {action: ed it, resource: "*", effect: deny}
  - {action: edit, resource: "docs/plans/*", effect: allow}
  - {action: shell, resource: "*", effect: deny}
  - {action: subagent, resource: "*", effect: deny}
---
Old CodeSpec prompt
EOF
cp "$TEMP_DIR/codespec-migration/.opencode/agents/codespec.md" "$TEMP_DIR/old-codespec"
if bash "$ROOT/install.sh" --agent opencode --local "$TEMP_DIR/codespec-migration" --yes \
    > "$TEMP_DIR/output" 2> "$TEMP_DIR/error"; then
    fail "unattended unsafe CodeSpec reinstall succeeded"
fi
cmp -s "$TEMP_DIR/old-codespec" "$TEMP_DIR/codespec-migration/.opencode/agents/codespec.md" \
    || fail "--yes changed the saved CodeSpec adapter"
printf 'y\nCautious\ny\ny\n' | bash "$ROOT/install.sh" --agent opencode \
    --local "$TEMP_DIR/codespec-migration" > "$TEMP_DIR/output" 2> "$TEMP_DIR/error"
assert_contains "$TEMP_DIR/codespec-migration/.opencode/agents/codespec.md" 'model: test/preserve'
assert_contains "$TEMP_DIR/codespec-migration/.opencode/agents/codespec.md" 'action: edit, resource: "*", effect: deny'
assert_contains "$TEMP_DIR/codespec-migration/.opencode/agents/codespec.md" 'action: shell, resource: "*", effect: deny'

mkdir -p "$TEMP_DIR/conflict/.opencode/agent"
printf 'other agent\n' > "$TEMP_DIR/conflict/.opencode/agent/codespec.md"
if bash "$ROOT/install.sh" --agent opencode --local "$TEMP_DIR/conflict" --yes; then
    fail "competing definition allowed"
fi
mkdir -p "$TEMP_DIR/symlink/.codefactory"
printf 'untouched\n' > "$TEMP_DIR/target"
ln -s "$TEMP_DIR/target" "$TEMP_DIR/symlink/.codefactory/codespec.md"
if bash "$ROOT/install.sh" --agent prompt --local "$TEMP_DIR/symlink" --yes; then
    fail "symlink allowed"
fi
assert_contains "$TEMP_DIR/target" 'untouched'

for invalid in '--agent unknown' '--agent prompt --format unknown' '--yes'; do
    read -r -a args <<< "$invalid"
    if bash "$ROOT/install.sh" "${args[@]}" </dev/null; then
        fail "invalid arguments accepted: $invalid"
    fi
done
echo "CodeSpec installer checks passed."
