#!/usr/bin/env bash
# Accept only literal relative paths with an optional final subtree wildcard.
opencode_safe_path() {
    local LC_ALL=C
    [[ "$1" =~ ^[a-zA-Z0-9_/-][a-zA-Z0-9_./-]*(/\*)?$ && "$1" != /* && "$1" != *..* ]]
}

# Accept one exact project script, never interpreter flags or shell syntax.
opencode_safe_check() {
    local LC_ALL=C
    [[ "$1" =~ ^bash\ [a-zA-Z0-9_][a-zA-Z0-9_./-]*\.sh$ && "$1" != *..* ]]
}

# Compose an OpenCode adapter without changing host configuration files.
# Arguments: name, packaged header, installed adapter, prompt, project, scope, yes.
opencode_compose() {
    local name="$1" packaged="$2" dest="$3" prompt="$4" project="$5" scope="$6" yes="$7" LC_ALL=C
    local header rules prefs choice="" answer="" line key value inside=0 seen=0 invalid=0
    local -A values=()
    if [[ -L "$dest" || -L "$(dirname "$dest")" || -L "$(dirname "$(dirname "$dest")")" ]]; then
        echo "Symlink adapter location refused: $dest" >&2; return 1
    fi
    header="$(mktemp)"; rules="$(mktemp)"; prefs="$(mktemp)"
    # Existing metadata belongs to the user. Reinstall updates only the prompt.
    if [[ -f "$dest" ]]; then
        awk 'NR == 1 && $0 != "---" {exit 1} {print} NR > 1 && $0 == "---" {done=1; exit} END {if (!done) exit 1}' "$dest" > "$header" || {
            echo "Invalid adapter header: $dest. Leave it unchanged and repair it first." >&2
            rm -f "$header" "$rules" "$prefs"; return 1;
        }
        echo "Current $name adapter permissions:" >&2
        awk '/^permission[s]?:/ {p=1} p && /^[^ #]/ && !/^permission[s]?:/ {exit} p {print}' "$header" >&2
        if [[ "$yes" == 1 ]]; then
            choice=retain
        else
            read -rp "Retain $name permissions? [Y/n] " answer || answer=""
            [[ "$answer" == n || "$answer" == no ]] || choice=retain
        fi
    else
        cat "$packaged" > "$header"
        echo "Current $name: no installed adapter; cautious packaged permissions:" >&2
        awk '/^permission[s]?:/ {p=1} p && /^[^ #]/ && !/^permission[s]?:/ {exit} p {print}' "$header" >&2
    fi
    if [[ "$choice" != retain && "$yes" != 1 ]]; then
        # This deliberately is not a shell, YAML, JSON, or prose parser.
        if [[ -f "$project/INSTRUCTIONS.md" && ! -L "$project/INSTRUCTIONS.md" ]] && [[ "$(wc -c < "$project/INSTRUCTIONS.md")" -le 65536 ]]; then
            while IFS= read -r line || [[ -n "$line" ]]; do
                if [[ "$line" == '<!-- codefactory-permissions:v1' ]]; then
                    ((seen+=1)); inside=1; continue
                fi
                if ((inside)); then
                    if [[ "$line" == '-->' ]]; then inside=0; continue; fi
                    if [[ ! "$line" =~ ^([a-z][a-z.-]*)=(.+)$ ]]; then invalid=1; continue; fi
                    key="${BASH_REMATCH[1]}"; value="${BASH_REMATCH[2]}"
                    [[ -z "${values[$key]+x}" ]] || invalid=1
                    values["$key"]="$value"
                    case "$key" in
                        confirmed) [[ "$value" == true ]] || invalid=1 ;;
                        codebrief|codespec|codewriter|codereview)
                            case "$value" in cautious|role-based|custom) ;; *) invalid=1 ;; esac ;;
                        codebrief.edit|codespec.edit)
                            opencode_safe_path "$value" || invalid=1 ;;
                        codewriter.check|codereview.check)
                            opencode_safe_check "$value" || invalid=1 ;;
                        *) invalid=1 ;;
                    esac
                fi
            done < "$project/INSTRUCTIONS.md"
            if ((seen == 1 && inside == 0 && invalid == 0)) && [[ "${values[confirmed]:-}" == true ]]; then
                choice="${values[$name]:-}"
            elif ((seen)); then
                echo "Invalid or unconfirmed permission record; no grants inferred." >&2
                values=()
            fi
        fi
        if [[ -z "$choice" ]]; then
            read -rp "$name permissions: Cautious / Role-based / Custom [Cautious]: " choice || choice=""
            case "$choice" in
                role-based|Role-based) choice=role-based ;;
                custom|Custom) choice=custom ;;
                *) choice=cautious ;;
            esac
        fi
        echo "Selected $name preference: $choice" >&2
        if [[ "$choice" != cautious ]]; then
            # Each allow is bounded by a fixed action or a validated relative path.
            printf '%s\n' 'permissions:' \
                '  - {action: "*", resource: "*", effect: ask}' \
                '  - {action: question, resource: "*", effect: allow}' \
                '  - {action: read, resource: "*", effect: allow}' \
                '  - {action: glob, resource: "*", effect: allow}' \
                '  - {action: grep, resource: "*", effect: allow}' > "$rules"
            if [[ "$choice" == custom ]]; then
                read -rp "Allow project reads/searches without prompts? [y/N] " answer || answer=""
                if [[ "$answer" != y && "$answer" != yes ]]; then
                    printf '%s\n' '  - {action: read, resource: "*", effect: ask}' \
                        '  - {action: glob, resource: "*", effect: ask}' \
                        '  - {action: grep, resource: "*", effect: ask}' >> "$rules"
                fi
            fi
            value=""
            case "$name" in
                codebrief|codespec)
                    value="${values[$name.edit]:-}"
                    if [[ -z "$value" ]]; then
                        read -rp "Approved instruction/planning path (relative, optional trailing /*; blank keeps edit approval): " value || value=""
                    fi
                    if [[ -n "$value" ]] && ! opencode_safe_path "$value"; then
                        echo "Invalid path; edits still require approval." >&2; value=""
                    fi ;;
                codewriter)
                    if [[ "$choice" == role-based ]]; then value="*"
                    else
                        read -rp "Allow project edits without tool prompts? [y/N] " answer || answer=""
                        [[ "$answer" != y && "$answer" != yes ]] || value="*"
                    fi ;;
                codereview)
                    printf '%s\n' '  - {action: edit, resource: "*", effect: deny}' >> "$rules" ;;
            esac
            [[ -z "$value" ]] || printf '  - {action: edit, resource: "%s", effect: allow}\n' "$value" >> "$rules"
            if [[ "$name" == codewriter || "$name" == codereview ]]; then
                value="${values[$name.check]:-}"
                if [[ -z "$value" ]]; then
                    read -rp "Agreed exact check (bash relative/path.sh; blank keeps shell approval): " value || value=""
                fi
                if [[ -n "$value" ]]; then
                    if opencode_safe_check "$value"; then
                        printf '  - {action: shell, resource: "%s", effect: allow}\n' "$value" >> "$rules"
                    else echo "Invalid check; shell still requires approval." >&2; fi
                fi
            fi
            # Keep these last: earlier grants must not open sensitive/external data.
            for key in read edit; do
                [[ "$key" != edit || "$name" != codereview ]] || continue
                for value in '*.env' '*.env.*' '*.pem' '*.key' '*id_rsa' '*id_ed25519' '.git/*'; do
                    printf '  - {action: %s, resource: "%s", effect: ask}\n' "$key" "$value" >> "$rules"
                done
            done
            if [[ "$name" == codewriter ]]; then
                for value in '.opencode/*' 'opencode.json*' 'AGENTS.md' 'INSTRUCTIONS.md' 'CONTRIBUTING.md'; do
                    printf '  - {action: edit, resource: "%s", effect: ask}\n' "$value" >> "$rules"
                done
            fi
            printf '%s\n' '  - {action: external_directory, resource: "*", effect: ask}' >> "$rules"
        else
            # Cautious restores the packaged permission block, not other metadata.
            awk '/^permission[s]?:/ {p=1} p && /^[^ #]/ && !/^permission[s]?:/ {exit} p {print}' "$packaged" > "$rules"
        fi
        echo "Proposed exact $name permissions ($scope):" >&2
        cat "$rules" >&2
        echo "Approval rules still apply. Shell checks run project code; inspect it first. Tool rules cannot enforce intent, approved batches, or distinguish every sensitive path." >&2
        read -rp "Apply these exact $name permissions? [y/N] " answer || answer=""
        if [[ "$answer" == y || "$answer" == yes ]]; then
            if [[ "$scope" == global ]]; then
                read -rp "Global grants affect OTHER PROJECTS. Apply globally too? [y/N] " answer || answer=""
            fi
            if [[ "$answer" == y || "$answer" == yes ]]; then
                # Replace only top-level permission keys; preserve other metadata.
                awk '/^permission[s]?:/ {skip=1; next} skip && /^[^ #]/ {skip=0} !skip && $0 != "---" {print}' "$header" > "$prefs"
                { echo '---'; cat "$prefs"; cat "$rules"; echo '---'; } > "$header"
            fi
        fi
    fi
    { cat "$header"; echo; cat "$prompt"; }
    rm -f "$header" "$rules" "$prefs"
}
