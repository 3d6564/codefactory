#!/usr/bin/env bash
set -euo pipefail

# Use OpenCode's config writer to preserve settings outside this server entry.
target="$1"
directory="$2"
server=codefactory-github-issues
url=https://api.githubcopilot.com/mcp/readonly
tools=get_file_contents,issue_read,list_issues,search_issues,pull_request_read,list_pull_requests,search_pull_requests
args=(mcp add "$server" --url "$url"
    --header 'Authorization=Bearer {env:CODESPEC_GITHUB_TOKEN}'
    --header "X-MCP-Tools=$tools")
root="$directory/.opencode"
if [[ "$target" == global ]]; then
    args+=(--global)
    root="$HOME/.config/opencode"
    scope="global settings (all projects)"
else
    scope="project settings for $directory"
fi

printf 'CodeSpec can read GitHub files, issues and pull requests, and create issues with approval.\n' >&2
printf 'Add or replace "%s" and install the issue publishing tool in OpenCode %s? [y/N] ' "$server" "$scope" >&2
read -r answer || exit 0
[[ "$answer" == y || "$answer" == yes ]] || exit 0

if ! command -v opencode >/dev/null; then
    echo 'CodeSpec is installed. Install the OpenCode V2 CLI and rerun setup to add GitHub access.' >&2
    exit 1
fi

publisher="$root/plugins/codefactory-codespec-github/index.js"
source_file="$(dirname -- "$0")/issue-publisher.js"
if [[ -L "$root" || -L "$root/plugins" || -L "${publisher%/*}" || -L "$publisher" ]]; then
    echo 'CodeSpec is installed. Remove the symlink from the issue publishing tool path and rerun setup.' >&2
    exit 1
fi

if ! (cd "$directory" && opencode "${args[@]}"); then
    echo 'CodeSpec is installed. OpenCode could not add the GitHub connector. Check the error above and rerun setup.' >&2
    exit 1
fi

if ! (mkdir -p -- "${publisher%/*}" && cp -- "$source_file" "$publisher"); then
    echo 'GitHub read access is configured. Check the issue publishing tool path and rerun setup.' >&2
    exit 1
fi

printf 'GitHub setup files installed. Set CODESPEC_GITHUB_TOKEN, then verify "%s" in /mcps and the publisher in the plugin list.\n' "$server"
