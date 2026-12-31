#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMP="$(mktemp -d)"
trap 'rm -rf "$TEMP"' EXIT
source "$ROOT/components/opencode-permissions.sh"
fail() { echo "FAIL permissions: $*" >&2; exit 1; }
contains() { grep -qF -- "$2" "$1" || fail "$1 missing $2"; }
absent() { if grep -qF -- "$2" "$1"; then fail "$1 contains $2"; fi; }
codespec_safe() {
    opencode_codespec_policy_safe "$1" || fail "CodeSpec policy is not planning-only: $1"
}
own_skill_only() {
    local adapter="$1" agent="$2" skill_rules
    skill_rules="$(grep 'action: skill,' "$adapter")" || fail "$agent has no own-skill rule"
    [[ "$skill_rules" == "  - {action: skill, resource: \"$agent\", effect: allow}" ]] \
        || fail "$agent must allow only its own skill"
}
loaded_rule_line() {
    local loaded_file="${4:-${LOADED_CODESPEC:-$TEMP/loaded-codespec.json}}"
    awk -v wanted_action="$1" -v wanted_resource="$2" -v wanted_effect="$3" '
        BEGIN {FS="\""}
        /"action":/ {
            rule_line=NR
            action=$4
            if (getline <= 0) next
            resource=$4
            if (getline <= 0) next
            effect=$4
            if (action == wanted_action && resource == wanted_resource && effect == wanted_effect) {
                print rule_line
                exit
            }
        }
    ' "$loaded_file"
}
loaded_rule() { [[ -n "$(loaded_rule_line "$@")" ]]; }
loaded_broad_allow_after() {
    local boundary="$1" loaded_file="${LOADED_CODESPEC:-$TEMP/loaded-codespec.json}"
    awk -v boundary="$boundary" '
        BEGIN {FS="\""}
        /"action":/ {
            rule_line=NR
            action=$4
            if (getline <= 0) next
            resource=$4
            if (getline <= 0) next
            effect=$4
            if (rule_line > boundary && action == "*" && resource == "*" && effect == "allow") {
                found=1
            }
        }
        END {exit !found}
    ' "$loaded_file"
}
inspect_agent_profile() {
    local source="$1" name="$2" project="$TEMP/$2-project" runtime_home="$TEMP/$2-home"
    local agent_id="${3:-codespec}" format="${4:-agent}"
    local agent_output="$TEMP/$2-agents.json"
    LOADED_CODESPEC="$TEMP/$2-loaded-codespec.json"
    mkdir -p "$project/.opencode/agents" "$runtime_home"
    cp "$source" "$project/.opencode/agents/$agent_id.md"
    if [[ "$format" == both ]]; then
        bash "$ROOT/install.sh" "$agent_id" --agent opencode --format skill --local "$project" --yes >/dev/null
    fi
    (
        cd "$project"
        env -u OPENCODE_CONFIG -u OPENCODE_CONFIG_DIR \
            HOME="$runtime_home" XDG_CONFIG_HOME="$runtime_home/.config" \
            XDG_DATA_HOME="$runtime_home/.local/share" XDG_CACHE_HOME="$runtime_home/.cache" \
            XDG_STATE_HOME="$runtime_home/.local/state" \
            opencode debug agents --standalone > "$agent_output"
    )
    awk -v agent_id="$agent_id" '
        /^  \{$/ {inside=1; target=0}
        inside {
            if (index($0, "\"id\": \"" agent_id "\"")) target=1
            if (target) print
            if (/^  \},?$/) {
                if (target) exit
                inside=0
            }
        }
    ' "$agent_output" > "$LOADED_CODESPEC"
}
mkdir -p "$TEMP/project"
record() {
    cat > "$TEMP/project/INSTRUCTIONS.md" <<'EOF'
# Instructions
<!-- codefactory-permissions:v1
confirmed=true
codebrief=role-based
codespec=role-based
codewriter=role-based
codereview=role-based
codebrief.edit=INSTRUCTIONS.md
codespec.edit=docs/plans/*
codewriter.check=bash tests/test_install.sh
codereview.check=bash tests/test_install.sh
-->
EOF
}
compose() {
    opencode_compose "$name" "$ROOT/components/$name/packaging/opencode/agent-frontmatter.md" \
        "$TEMP/installed" "$ROOT/README.md" "$TEMP/project" "${scope:-local}" "${yes:-0}" \
        > "$TEMP/result" 2> "$TEMP/log"
}
for name in codebrief codespec codewriter codereview; do
    record
    yes=1 compose </dev/null
    own_skill_only "$TEMP/result" "$name"
    # Saved profiles are user-owned, including profiles predating #53.
    sed '/action: skill,/d' "$TEMP/result" > "$TEMP/installed"
    yes=1 compose </dev/null
    cmp -s "$TEMP/result" "$TEMP/installed" || fail "reinstall changed saved $name permissions"
    rm "$TEMP/installed"
    absent "$TEMP/result" 'action: shell, resource: "bash tests/test_install.sh", effect: allow'
    absent "$TEMP/result" 'action: edit, resource: "*", effect: allow'
    printf 'n\n' | compose
    absent "$TEMP/result" 'action: shell, resource: "bash tests/test_install.sh", effect: allow'
    printf 'y\n' | compose
    contains "$TEMP/log" 'Proposed exact'
    own_skill_only "$TEMP/result" "$name"
    contains "$TEMP/result" 'action: external_directory, resource: "*", effect: ask'
    absent "$TEMP/result" 'permission:'
    case "$name" in
        codebrief) contains "$TEMP/result" 'action: edit, resource: "INSTRUCTIONS.md", effect: allow' ;;
        codespec)
            contains "$TEMP/result" 'action: edit, resource: "*", effect: deny'
            contains "$TEMP/result" 'action: edit, resource: "docs/plans/*", effect: allow'
            contains "$TEMP/result" 'action: shell, resource: "*", effect: deny'
            contains "$TEMP/result" 'action: subagent, resource: "*", effect: deny'
            absent "$TEMP/result" 'action: shell, resource: "*", effect: ask'
            absent "$TEMP/result" 'action: edit, resource: "*.env", effect: ask'
            codespec_safe "$TEMP/result" ;;
        codewriter) contains "$TEMP/result" 'action: edit, resource: "*", effect: allow'
            contains "$TEMP/result" 'action: edit, resource: "INSTRUCTIONS.md", effect: ask'
            contains "$TEMP/result" 'action: shell, resource: "bash tests/test_install.sh", effect: allow' ;;
        codereview) contains "$TEMP/result" 'action: edit, resource: "*", effect: deny'
            contains "$TEMP/result" 'action: shell, resource: "bash tests/test_install.sh", effect: allow' ;;
    esac
    # Retain grants and unrelated metadata during unattended reinstalls.
    cp "$TEMP/result" "$TEMP/installed"
    yes=1 compose </dev/null
    cmp -s "$TEMP/result" "$TEMP/installed" || fail "reinstall lost $name preferences"
    if [[ "$name" == codespec ]]; then codespec_safe "$TEMP/result"; fi
    printf 'y\n' | compose
    cmp -s "$TEMP/result" "$TEMP/installed" || fail "interactive retain changed $name"
    rm "$TEMP/installed"
    scope=global compose <<< $'y\nn'
    absent "$TEMP/result" 'action: edit, resource: "*", effect: allow'
    absent "$TEMP/result" 'action: shell, resource: "bash tests/test_install.sh", effect: allow'
    scope=global compose <<< $'y\ny'
    contains "$TEMP/result" 'action: read, resource: "*.env", effect: ask'
    # Fail closed for whole malformed records, including command injection.
    for bad in 'confirmed=false' 'unknown=value' 'codewriter=unsafe' \
        'codewriter.check=bash tests/test.sh;touch /tmp/no' 'codespec.edit=../escape' \
        'codewriter.check=bash -x.sh' 'codewriter.check=bash tests/*.sh' \
        'codebrief.edit=/absolute' 'confirmed=true'; do
        record
        # Insert before the end: duplicate keys also invalidate the whole block.
        sed "/^-->$/i$bad" "$TEMP/project/INSTRUCTIONS.md" > "$TEMP/record"
        cp "$TEMP/record" "$TEMP/project/INSTRUCTIONS.md"
        compose </dev/null
        contains "$TEMP/log" 'Invalid or unconfirmed'
        absent "$TEMP/result" 'action: shell, resource: "bash tests/test_install.sh", effect: allow'
    done
    record
    cat "$TEMP/project/INSTRUCTIONS.md" > "$TEMP/record"
    cat "$TEMP/record" >> "$TEMP/project/INSTRUCTIONS.md"
    compose </dev/null
    contains "$TEMP/log" 'Invalid or unconfirmed'
    record
    sed '$d' "$TEMP/project/INSTRUCTIONS.md" > "$TEMP/record"
    cp "$TEMP/record" "$TEMP/project/INSTRUCTIONS.md"
    compose </dev/null
    contains "$TEMP/log" 'Invalid or unconfirmed'
    # Missing preferences offer independent choices, without CodeBrief.
    rm "$TEMP/project/INSTRUCTIONS.md"
    if [[ "$name" == codewriter ]]; then
        compose <<< $'custom\nn\nn\n\ny'
    else
        compose <<< $'custom\nn\n\ny'
    fi
    contains "$TEMP/log" 'preference: custom'
    own_skill_only "$TEMP/result" "$name"
    contains "$TEMP/result" 'action: read, resource: "*", effect: ask'
    absent "$TEMP/result" 'action: edit, resource: "*", effect: allow'
    absent "$TEMP/result" 'action: shell, resource: "bash tests/test_install.sh", effect: allow'
    if [[ "$name" == codespec ]]; then
        contains "$TEMP/result" 'action: edit, resource: "*", effect: deny'
        contains "$TEMP/result" 'action: shell, resource: "*", effect: deny'
        codespec_safe "$TEMP/result"
    fi
    compose </dev/null
    absent "$TEMP/result" 'action: edit, resource: "*", effect: allow'
    absent "$TEMP/result" 'action: shell, resource: "bash tests/test_install.sh", effect: allow'
    # Unrelated header fields survive an explicitly confirmed permission update.
    if [[ "$name" == codespec ]]; then
        {
            echo '---'
            echo 'model: test/keep'
            opencode_permission_block show "$ROOT/components/codespec/packaging/opencode/agent-frontmatter.md"
            echo '---'
        } > "$TEMP/installed"
    else
        { echo '---'; echo 'model: test/keep'; echo 'permissions:'; echo '  - {action: "*", resource: "*", effect: ask}'; echo '---'; } > "$TEMP/installed"
    fi
    record
    compose <<< $'n\ny'
    contains "$TEMP/result" 'model: test/keep'
    rm "$TEMP/installed"
    ln -s "$TEMP/result" "$TEMP/installed"
    if compose </dev/null; then fail "symlink adapter accepted"; fi
    rm "$TEMP/installed"
    printf 'invalid header\n' > "$TEMP/installed"
    if yes=1 compose </dev/null; then fail "malformed adapter accepted"; fi
    contains "$TEMP/installed" 'invalid header'
    rm "$TEMP/installed"
    record
    mv "$TEMP/project/INSTRUCTIONS.md" "$TEMP/private-record"
    ln -s "$TEMP/private-record" "$TEMP/project/INSTRUCTIONS.md"
    compose </dev/null
    absent "$TEMP/result" 'action: read, resource: "*.env", effect: ask'
    rm "$TEMP/project/INSTRUCTIONS.md"
    # Oversized project text cannot become permission input.
    head -c 65537 /dev/zero | tr '\0' x > "$TEMP/project/INSTRUCTIONS.md"
    cat "$TEMP/private-record" >> "$TEMP/project/INSTRUCTIONS.md"
    compose </dev/null
    absent "$TEMP/result" 'action: read, resource: "*.env", effect: ask'
done

# Unsafe saved CodeSpec permissions cannot be retained by unattended reinstall
# or by declining an explicit, previewed migration.
name=codespec
record
cat > "$TEMP/installed" <<'EOF'
---
model: test/preserve
permissions:
  - {action: "*", resource: "*", effect: ask}
  - {action: question, resource: "*", effect: allow}
  - {action: read, resource: "*", effect: allow}
  - {action: edit, resource: "docs/plans/*", effect: allow}
  - {action: shell, resource: "*", effect: ask}
---
Old CodeSpec prompt
EOF
cp "$TEMP/installed" "$TEMP/old-codespec"
if yes=1 compose </dev/null; then fail "unattended CodeSpec migration accepted"; fi
cmp -s "$TEMP/installed" "$TEMP/old-codespec" || fail "--yes changed old CodeSpec permissions"
if printf 'n\n' | compose; then fail "declined CodeSpec migration accepted"; fi
cmp -s "$TEMP/installed" "$TEMP/old-codespec" || fail "declined migration changed CodeSpec adapter"
compose <<< $'y\ny'
contains "$TEMP/log" 'planning-only'
contains "$TEMP/result" 'model: test/preserve'
contains "$TEMP/result" 'action: edit, resource: "*", effect: deny'
contains "$TEMP/result" 'action: shell, resource: "*", effect: deny'
absent "$TEMP/result" 'action: shell, resource: "*", effect: ask'
codespec_safe "$TEMP/result"
sed 's|codefactory-codespec-planning-path: docs/plans/.*|codefactory-codespec-planning-path: src/*|' \
    "$TEMP/result" > "$TEMP/tampered-codespec"
if opencode_codespec_policy_safe "$TEMP/tampered-codespec"; then
    fail "mismatched CodeSpec planning-path marker was trusted"
fi

# Malformed values, missing catch-all rules, and unsafe rule ordering must not
# pass as safe saved profiles.
write_codespec_profile() {
    local edit_rule="$1" layout="${2:-first}"
    {
        cat <<EOF
---
model: test/preserve
permissions:
EOF
        if [[ "$layout" == first || "$layout" == broad-allow-late ]]; then
            echo '  - {action: "*", resource: "*", effect: ask}'
        fi
        if [[ "$layout" == minimal ]]; then
            cat <<'EOF'
  - {action: edit, resource: "*", effect: deny}
  - {action: shell, resource: "*", effect: deny}
  - {action: subagent, resource: "*", effect: deny}
EOF
        else
            cat <<EOF
  - {action: question, resource: "*", effect: allow}
  - {action: read, resource: "*", effect: allow}
  # codefactory-codespec-planning-path: docs/plans/*
  - {$edit_rule}
  - {action: edit, resource: "docs/plans/*", effect: allow}
  - {action: shell, resource: "*", effect: deny}
  - {action: subagent, resource: "*", effect: deny}
EOF
        fi
        case "$layout" in
            late) echo '  - {action: "*", resource: "*", effect: ask}' ;;
            broad-allow-late) echo '  - {action: "*", resource: "*", effect: allow}' ;;
        esac
        cat <<'EOF'
---
Old CodeSpec prompt
EOF
    } > "$TEMP/installed"
}
assert_unattended_codespec_refused() {
    local reason="$1"
    cp "$TEMP/installed" "$TEMP/unsafe-codespec"
    if opencode_codespec_policy_safe "$TEMP/installed"; then
        fail "unsafe CodeSpec permissions were treated as safe: $reason"
    fi
    if yes=1 compose </dev/null; then
        fail "--yes accepted unsafe CodeSpec permissions: $reason"
    fi
    cmp -s "$TEMP/installed" "$TEMP/unsafe-codespec" \
        || fail "--yes changed unsafe CodeSpec adapter: $reason"
}
for malformed in \
    'action: ed it, resource: "*", effect: deny' \
    'action: "ed it", resource: "*", effect: deny' \
    'action: "edit ", resource: "*", effect: deny' \
    'action: edit, resource: " * ", effect: deny' \
    'action: edit, resource: "*", effect: den y' \
    'action: "edit, resource: "*", effect: deny'; do
    write_codespec_profile "$malformed"
    assert_unattended_codespec_refused "$malformed"
done
write_codespec_profile 'action: edit, resource: "*", effect: deny' missing
assert_unattended_codespec_refused 'missing catch-all ask'
write_codespec_profile 'action: edit, resource: "*", effect: deny' late
assert_unattended_codespec_refused 'catch-all ask follows specific rules'
write_codespec_profile 'action: edit, resource: "*", effect: deny' broad-allow-late
assert_unattended_codespec_refused 'broad allow follows catch-all ask'
write_codespec_profile '' minimal
assert_unattended_codespec_refused 'minimal profile has only narrow denies'

# Confirm that only surrounding syntax whitespace is trimmed.
write_codespec_profile 'action:   edit   , resource:   "*"   , effect:   deny  '
codespec_safe "$TEMP/installed"
cp "$TEMP/installed" "$TEMP/spaced-codespec"
yes=1 compose </dev/null
cmp -s "$TEMP/installed" "$TEMP/spaced-codespec" \
    || fail "unattended reinstall changed a valid spaced CodeSpec profile"

# Inspect rules OpenCode loads, without starting a model session.
for name in codebrief codespec codewriter codereview; do
    for format in agent both; do
        install_project="$TEMP/skill-$name-$format"
        mkdir -p "$install_project"
        bash "$ROOT/install.sh" "$name" --agent opencode --format "$format" \
            --local "$install_project" --yes > "$TEMP/install-output" 2> "$TEMP/install-log"
        adapter="$install_project/.opencode/agents/$name.md"
        own_skill_only "$adapter" "$name"
        contains "$install_project/.opencode/commands/$name.md" "agent: $name"
        if [[ "$format" == agent ]]; then
            [[ ! -e "$install_project/.opencode/skills/$name/SKILL.md" ]] \
                || fail "$name agent-only install created a standalone skill"
        else
            contains "$install_project/.opencode/skills/$name/SKILL.md" "name: $name"
        fi
        if command -v opencode >/dev/null 2>&1; then
            inspect_agent_profile "$adapter" "skill-$name-$format" "$name" "$format"
            loaded_rule skill "$name" allow || fail "OpenCode did not load $name's own-skill allow"
            if loaded_rule skill '*' allow; then fail "$name allows every skill"; fi
        fi
    done
done

# CodeSpec must reject own-skill rules that could grant unrelated capabilities.
for skill_resource in '*' codewriter; do
    sed "s/resource: \"codespec\", effect: allow/resource: \"$skill_resource\", effect: allow/" \
        "$ROOT/components/codespec/packaging/opencode/agent-frontmatter.md" > "$TEMP/foreign-skill"
    if opencode_codespec_policy_safe "$TEMP/foreign-skill"; then
        fail "CodeSpec accepted a skill grant for $skill_resource"
    fi
done

if command -v opencode >/dev/null 2>&1; then
    write_codespec_profile '' minimal
    inspect_agent_profile "$TEMP/installed" missing-catchall
    loaded_rule '*' '*' allow || fail "OpenCode did not load the default broad allow"
    if loaded_rule '*' '*' ask; then
        fail "OpenCode loaded a catch-all ask for the minimal profile"
    fi
    loaded_rule edit '*' deny || fail "OpenCode did not load minimal profile's edit deny"
    loaded_rule shell '*' deny || fail "OpenCode did not load minimal profile's shell deny"
    loaded_rule subagent '*' deny || fail "OpenCode did not load minimal profile's subagent deny"

    write_codespec_profile 'action: ed it, resource: "*", effect: deny'
    inspect_agent_profile "$TEMP/installed" malformed
    loaded_rule '*' '*' ask || fail "OpenCode did not load the broad CodeSpec ask rule"
    loaded_rule 'ed it' '*' deny || fail "OpenCode did not load the malformed action name"
    if loaded_rule edit '*' deny; then
        fail "OpenCode loaded a deny for edits from the malformed action"
    fi

    inspect_agent_profile "$TEMP/result" effective
    loaded_rule edit '*' deny || fail "OpenCode did not load CodeSpec's edit deny"
    loaded_rule edit 'docs/plans/*' allow || fail "OpenCode did not load the planning-path exception"
    loaded_rule shell '*' deny || fail "OpenCode did not load CodeSpec's shell deny"
    loaded_rule subagent '*' deny || fail "OpenCode did not load CodeSpec's subagent deny"
    base_allow_line="$(loaded_rule_line '*' '*' allow)"
    agent_ask_line="$(loaded_rule_line '*' '*' ask)"
    question_allow_line="$(loaded_rule_line question '*' allow)"
    edit_deny_line="$(loaded_rule_line edit '*' deny)"
    plan_allow_line="$(loaded_rule_line edit 'docs/plans/*' allow)"
    ((base_allow_line < agent_ask_line && agent_ask_line < question_allow_line \
        && question_allow_line < edit_deny_line && edit_deny_line < plan_allow_line)) \
        || fail "OpenCode loaded CodeSpec rules in an unsafe order"
    if loaded_broad_allow_after "$agent_ask_line"; then
        fail "OpenCode loaded a broad allow after CodeSpec's catch-all ask"
    fi
    if loaded_rule shell '*' allow || loaded_rule shell '*' ask; then
        fail "OpenCode loaded a shell exception for CodeSpec"
    fi
else
    echo "OpenCode CLI unavailable; loaded-permission inspection skipped." >&2
fi
rm "$TEMP/installed"

# Permission boundaries include indentless YAML sequences, not only mappings.
# Compare the complete header to a known output rather than requiring a parser.
name=codewriter
record
compose <<< 'y'
awk '/^permissions:/ {p=1} p && $0 == "---" {exit} p {print}' "$TEMP/result" > "$TEMP/new-rules"
for layout in block inline indented legacy; do
    case "$layout" in
        block) prior=$'permissions:\n- action: edit\n  resource: "*"\n  effect: deny' ;;
        inline) prior=$'permissions:\n- {action: edit, resource: "*", effect: deny}' ;;
        indented) prior=$'permissions:\n  - action: edit\n    resource: "*"\n    effect: deny' ;;
        legacy) prior=$'permission:\n  edit:\n    "*": deny' ;;
    esac
    { printf '%s\n' '---' 'model: test/keep' "$prior" 'temperature: 0.7' '---' 'Old prompt'; } > "$TEMP/installed"
    compose <<< $'n\ny'
    { printf '%s\n' '---' 'model: test/keep' 'temperature: 0.7'; cat "$TEMP/new-rules"; echo '---'; } > "$TEMP/expected-header"
    awk '{print} NR > 1 && $0 == "---" {exit}' "$TEMP/result" > "$TEMP/actual-header"
    cmp -s "$TEMP/expected-header" "$TEMP/actual-header" || fail "$layout permission replacement corrupted the header"
    # The shared preview must include the whole old sequence, but no next key.
    while IFS= read -r line; do contains "$TEMP/log" "$line"; done <<< "$prior"
    absent "$TEMP/log" 'temperature: 0.7'
    printf '%s\n' "$prior" > "$TEMP/expected-preview"
    opencode_permission_block show "$TEMP/installed" > "$TEMP/actual-preview"
    cmp -s "$TEMP/expected-preview" "$TEMP/actual-preview" || fail "$layout preview lost permission lines"
    # Standalone installer must write the same complete, noncorrupt header.
    mkdir -p "$TEMP/yaml-project/.opencode/agents"
    cp "$TEMP/project/INSTRUCTIONS.md" "$TEMP/yaml-project/INSTRUCTIONS.md"
    cp "$TEMP/installed" "$TEMP/yaml-project/.opencode/agents/codewriter.md"
    printf 'n\ny\ny\n' | bash "$ROOT/components/codewriter/install.sh" --agent opencode \
        --local "$TEMP/yaml-project" > "$TEMP/output" 2> "$TEMP/log"
    awk '{print} NR > 1 && $0 == "---" {exit}' "$TEMP/yaml-project/.opencode/agents/codewriter.md" > "$TEMP/actual-header"
    cmp -s "$TEMP/expected-header" "$TEMP/actual-header" || fail "$layout installer corrupted the header"
done
rm "$TEMP/installed"
# Refuse ambiguous boundaries/anchors rather than editing an unsupported header.
for prior in $'"permissions":\n- {action: edit, resource: "*", effect: deny}' \
    $'permissions: &rules\n- {action: edit, resource: "*", effect: deny}\nother: *rules' \
    $'permissions:\n  - {action: edit, resource: "*", effect: deny}\npermission:\n  edit: deny' \
    $'permissions:\n\t- {action: edit, resource: "*", effect: deny}'; do
    printf '%s\n' '---' 'model: test/keep' "$prior" 'temperature: 0.7' '---' 'Old prompt' > "$TEMP/installed"
    if compose <<< $'n\ny'; then fail "unsupported YAML accepted"; fi
    contains "$TEMP/log" 'Unsupported adapter YAML layout'
    cp "$TEMP/installed" "$TEMP/yaml-project/.opencode/agents/codewriter.md"
    if bash "$ROOT/components/codewriter/install.sh" --agent opencode --local "$TEMP/yaml-project" --yes \
        > "$TEMP/output" 2> "$TEMP/log"; then fail "installer accepted unsupported YAML"; fi
    cmp -s "$TEMP/installed" "$TEMP/yaml-project/.opencode/agents/codewriter.md" || fail "refusal changed the adapter"
done
rm "$TEMP/installed"
# Exercise dispatcher and standalone installers, not only the composer.
record
mkdir -p "$TEMP/project/.opencode"
printf '{"unrelated":"keep"}\n' > "$TEMP/project/.opencode/opencode.json"
for name in codebrief codespec codewriter codereview; do
    printf 'y\n' | bash "$ROOT/components/$name/install.sh" --agent opencode \
        --local "$TEMP/project" > "$TEMP/output" 2> "$TEMP/log"
    contains "$TEMP/project/.opencode/agents/$name.md" 'action: read, resource: "*.env", effect: ask'
done
contains "$TEMP/project/.opencode/opencode.json" '{"unrelated":"keep"}'
bash "$ROOT/install.sh" all --agent opencode --local "$TEMP/project" --yes > "$TEMP/output" 2> "$TEMP/log"
for name in codebrief codespec codewriter codereview; do
    contains "$TEMP/project/.opencode/agents/$name.md" 'action: read, resource: "*.env", effect: ask'
done
echo "OpenCode permission checks passed."
