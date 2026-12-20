#!/usr/bin/env bash
set -euo pipefail

# Use OpenCode's config writer to preserve settings outside this server entry.
target="$1"
directory="$2"
server=codefactory-github-issues
url=https://api.githubcopilot.com/mcp/x/issues/readonly
args=(mcp add "$server" --url "$url" --header 'Authorization=Bearer {env:CODESPEC_GITHUB_TOKEN}')
if [[ "$target" == global ]]; then
    args+=(--global)
    scope="global settings (all projects)"
else
    scope="project settings for $directory"
fi

printf 'GitHub read-only Issues connector: %s\n' "$url" >&2
printf 'Add or replace "%s" in OpenCode %s? [y/N] ' "$server" "$scope" >&2
read -r answer || exit 0
[[ "$answer" == y || "$answer" == yes ]] || exit 0

if ! command -v opencode >/dev/null; then
    echo 'CodeSpec is installed. Install the OpenCode V2 CLI and rerun setup to add GitHub issue access.' >&2
    exit 1
fi

if ! (cd "$directory" && opencode "${args[@]}"); then
    echo 'CodeSpec is installed. OpenCode could not add the GitHub connector. Check the error above and rerun setup.' >&2
    exit 1
fi

printf 'Set CODESPEC_GITHUB_TOKEN in the OpenCode service environment, then check "%s" in /mcps.\n' "$server"
