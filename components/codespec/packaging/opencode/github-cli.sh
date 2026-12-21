#!/usr/bin/env bash
set -euo pipefail

target="$1"
directory="$2"
root="$directory/.opencode"
if [[ "$target" == global ]]; then
    root="$HOME/.config/opencode"
fi

printf 'Install or update CodeSpec GitHub tools in %s using your existing gh login? [y/N] ' "$root" >&2
read -r answer || exit 0
[[ "$answer" == y || "$answer" == yes ]] || exit 0

if ! command -v gh >/dev/null; then
    echo 'CodeSpec is installed. Install GitHub CLI and rerun setup to add GitHub access.' >&2
    exit 1
fi
if ! gh auth status --hostname github.com >/dev/null 2>&1; then
    echo 'CodeSpec is installed. Run gh auth login --hostname github.com and rerun setup.' >&2
    exit 1
fi

publisher="$root/plugins/codefactory-codespec-github/index.js"
source_file="$(dirname -- "$0")/issue-publisher.js"
if [[ -L "$root" || -L "$root/plugins" || -L "${publisher%/*}" || -L "$publisher" ]]; then
    echo 'CodeSpec is installed. Remove the symlink from the GitHub tool path and rerun setup.' >&2
    exit 1
fi
mkdir -p -- "${publisher%/*}"
temp="$(mktemp "${publisher%/*}/.codefactory-install.XXXXXX")"
trap 'rm -f -- "$temp"' EXIT
cp -- "$source_file" "$temp"
mv -fT -- "$temp" "$publisher"
echo 'CodeSpec GitHub tools installed. Select CodeSpec in OpenCode to use your gh login.'
