#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMP="$(mktemp -d)"
trap 'rm -rf "$TEMP"' EXIT
source "$ROOT/components/opencode-permissions.sh"
fail() { echo "FAIL permissions: $*" >&2; exit 1; }
contains() { grep -qF -- "$2" "$1" || fail "$1 missing $2"; }
absent() { if grep -qF -- "$2" "$1"; then fail "$1 contains $2"; fi; }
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
    absent "$TEMP/result" 'action: shell, resource: "bash tests/test_install.sh", effect: allow'
    absent "$TEMP/result" 'action: edit, resource: "*", effect: allow'
    printf 'n\n' | compose
    absent "$TEMP/result" 'action: shell, resource: "bash tests/test_install.sh", effect: allow'
    printf 'y\n' | compose
    contains "$TEMP/log" 'Proposed exact'
    contains "$TEMP/result" 'action: external_directory, resource: "*", effect: ask'
    absent "$TEMP/result" 'permission:'
    case "$name" in
        codebrief) contains "$TEMP/result" 'action: edit, resource: "INSTRUCTIONS.md", effect: allow' ;;
        codespec) contains "$TEMP/result" 'action: edit, resource: "docs/plans/*", effect: allow' ;;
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
    contains "$TEMP/result" 'action: read, resource: "*", effect: ask'
    absent "$TEMP/result" 'action: edit, resource: "*", effect: allow'
    absent "$TEMP/result" 'action: shell, resource: "bash tests/test_install.sh", effect: allow'
    compose </dev/null
    absent "$TEMP/result" 'action: edit, resource: "*", effect: allow'
    absent "$TEMP/result" 'action: shell, resource: "bash tests/test_install.sh", effect: allow'
    # Unrelated header fields survive an explicitly confirmed permission update.
    { echo '---'; echo 'model: test/keep'; echo 'permissions:'; echo '  - {action: "*", resource: "*", effect: ask}'; echo '---'; } > "$TEMP/installed"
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
