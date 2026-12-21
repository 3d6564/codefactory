#!/usr/bin/env bash
set -euo pipefail
BASE="$(cd "$(dirname "$0")" && pwd)"
NAME="$1"; shift
case "$NAME" in codebrief|codespec|codewriter|codereview|codefactory) ;; *) exit 1 ;; esac
AGENT=""; FORMAT=agent; TARGET=global; DIR=""; YES=0
while (($#)); do
 case "$1" in
 --agent) AGENT="$2"; shift 2 ;;
 --format) FORMAT="$2"; shift 2 ;;
 --global) TARGET=global; shift ;;
 --local) TARGET=local; DIR="$2"; shift 2 ;;
 --yes|-y) YES=1; shift ;;
 --help|-h) echo "Usage: --agent NAME [--format skill|agent|both] [--global|--local DIR] [--yes]"; exit 0 ;;
 *) echo "Unknown option: $1" >&2; exit 1 ;;
 esac
done
case "$FORMAT" in skill|agent|both) ;; *) exit 1 ;; esac
case "$AGENT" in opencode|prompt|claude|cursor|copilot|codex) ;; *) echo "Unknown or missing agent: $AGENT" >&2; exit 1 ;; esac
if [[ "$TARGET" == local ]]; then
 [[ -d "$DIR" ]] || { echo "Missing project: $DIR" >&2; exit 1; }
 DIR="$(cd "$DIR" && pwd)"
else DIR="$HOME"; fi
write() {
 local from="$1" to="$2" answer
 [[ ! -L "$to" ]] || { echo "Symlink refused: $to" >&2; return 1; }
 if [[ -f "$to" ]] && cmp -s "$from" "$to"; then return; fi
 if [[ -e "$to" ]] && (( ! YES )); then
  read -rp "Replace $to? [y/N] " answer || return 1
  [[ "$answer" == y || "$answer" == yes ]] || return 1
 fi
 mkdir -p "$(dirname "$to")"
 install -m 0644 "$from" "$to"
}

# The full Codex install adds a workflow that uses the four existing roles.
if [[ "$NAME" == codefactory ]]; then
  [[ "$AGENT" == codex && "$FORMAT" == both ]] || exit 1
  write "$BASE/../packaging/codex/codefactory/SKILL.md" "$DIR/.agents/skills/codefactory/SKILL.md"
  exit
fi

SOURCE="$BASE/$NAME/prompt/$NAME.md"
[[ "$NAME" == codewriter ]] && SOURCE="$BASE/codewriter/SKILL.md"
[[ -f "$SOURCE" ]] || exit 1
compose() {
  local tmp; tmp="$(mktemp)"
  if [[ "$AGENT" == opencode && "$2" == */agents/* ]]; then
   source "$BASE/opencode-permissions.sh"
   opencode_compose "$NAME" "$1" "$2" "$SOURCE" "$([[ "$TARGET" == local ]] && echo "$DIR" || pwd)" "$TARGET" "$YES" > "$tmp" || { rm -f "$tmp"; return 1; }
  else
   { cat "$1"; echo; cat "$SOURCE"; } > "$tmp"
  fi
 if write "$tmp" "$2"; then rm -f "$tmp"; else rm -f "$tmp"; return 1; fi
}
skill() {
 local root front tmp
 case "$AGENT" in
 opencode) root="$DIR/.opencode"; [[ "$TARGET" == global ]] && root="$HOME/.config/opencode" ;;
 claude) root="$DIR/.claude" ;;
 cursor) root="$DIR/.cursor" ;;
 copilot) root="$DIR/.github"; [[ "$TARGET" == global ]] && root="$HOME/.copilot" ;;
 codex) root="$DIR/.agents" ;;
 prompt) root="$DIR/.codefactory"; [[ "$TARGET" == global ]] && root="$HOME/.config/codefactory" ;;
 esac
 front="$BASE/$NAME/packaging/$AGENT/skill-frontmatter.md"
 if [[ -f "$front" ]]; then compose "$front" "$root/skills/$NAME/SKILL.md"
 elif [[ "$AGENT" == prompt ]]; then write "$SOURCE" "$root/skills/$NAME/SKILL.md"
 else
  tmp="$(mktemp)"
  { printf '%s\n' '---' "name: $NAME" "description: Use the $NAME coding skill." '---'; echo; cat "$SOURCE"; } > "$tmp"
  if write "$tmp" "$root/skills/$NAME/SKILL.md"; then rm -f "$tmp"; else rm -f "$tmp"; return 1; fi
 fi
}
writer_agent() {
 local root tmp
 case "$AGENT" in
 opencode)
  root="$DIR/.opencode"; [[ "$TARGET" == global ]] && root="$HOME/.config/opencode"
  [[ ! -e "$root/agent/codewriter.md" && ! -e "$root/command/codewriter.md" ]] || { echo "Competing CodeWriter agent definition" >&2; return 1; }
  compose "$BASE/codewriter/packaging/opencode/agent-frontmatter.md" "$root/agents/codewriter.md"
  write "$BASE/codewriter/packaging/opencode/command.md" "$root/commands/codewriter.md" ;;
 claude)
  root="$DIR/.claude"
  compose "$BASE/codewriter/packaging/claude/agent-frontmatter.md" "$root/agents/codewriter.md" ;;
 copilot)
  root="$DIR/.github"; [[ "$TARGET" == global ]] && root="$HOME/.copilot"
  compose "$BASE/codewriter/packaging/copilot/agent-frontmatter.md" "$root/agents/codewriter.agent.md" ;;
 codex)
  root="$DIR/.codex"
  tmp="$(mktemp)"
  { printf '%s\n' 'name = "codewriter"' 'description = "Implement code using CodeBrief project rules."' 'sandbox_mode = "workspace-write"' "developer_instructions = '''"
    cat "$SOURCE"; printf '\n%s\n' "'''"
  } > "$tmp"
  if write "$tmp" "$root/agents/codewriter.toml"; then rm -f "$tmp"; else rm -f "$tmp"; return 1; fi ;;
 cursor) skill ;;
 prompt)
  root="$DIR/.codefactory"; [[ "$TARGET" == global ]] && root="$HOME/.config/codefactory"
  write "$SOURCE" "$root/codewriter.md" ;;
 esac
}
agent() {
 if [[ "$NAME" == codewriter ]]; then writer_agent; return; fi
 if [[ "$NAME" == codespec ]]; then spec_agent; return; fi
 local args=(--agent "$AGENT")
 if [[ "$TARGET" == global ]]; then args+=(--global); else args+=(--local "$DIR"); fi
 if ((YES)); then args+=(--yes); fi
 bash "$BASE/$NAME/install.sh" "${args[@]}"
}
# Use the existing host layouts while keeping CodeSpec's metadata in its component.
spec_agent() {
 local root tmp
 case "$AGENT" in
 opencode)
  root="$DIR/.opencode"; [[ "$TARGET" == global ]] && root="$HOME/.config/opencode"
  [[ ! -e "$root/agent/codespec.md" && ! -e "$root/command/codespec.md" ]] || { echo "Competing CodeSpec agent definition" >&2; return 1; }
  compose "$BASE/codespec/packaging/opencode/agent-frontmatter.md" "$root/agents/codespec.md"
  write "$BASE/codespec/packaging/opencode/command.md" "$root/commands/codespec.md" ;;
 claude)
  compose "$BASE/codespec/packaging/claude/agent-frontmatter.md" "$DIR/.claude/agents/codespec.md" ;;
 copilot)
  root="$DIR/.github"; [[ "$TARGET" == global ]] && root="$HOME/.copilot"
  compose "$BASE/codespec/packaging/copilot/agent-frontmatter.md" "$root/agents/codespec.agent.md" ;;
 codex)
  tmp="$(mktemp)"
  { cat "$BASE/codespec/packaging/codex/agent-frontmatter.toml"
    cat "$SOURCE"; printf '\n%s\n' "'''"
  } > "$tmp"
  if write "$tmp" "$DIR/.codex/agents/codespec.toml"; then rm -f "$tmp"; else rm -f "$tmp"; return 1; fi ;;
 cursor) skill ;;
 prompt)
  root="$DIR/.codefactory"; [[ "$TARGET" == global ]] && root="$HOME/.config/codefactory"
  write "$SOURCE" "$root/codespec.md" ;;
 esac
}
case "$FORMAT" in
 skill) skill ;;
 agent) agent ;;
 both) agent; skill ;;
esac

if [[ "$NAME" == codespec && "$AGENT" == opencode && "$FORMAT" != skill ]] && (( ! YES )); then
 bash "$BASE/codespec/packaging/opencode/github-issues.sh" "$TARGET" "$DIR"
fi
