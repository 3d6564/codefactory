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

# Remove only whitespace around a YAML field value.
opencode_trim_space() {
    local value="$1" LC_ALL=C
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"
    printf '%s' "$value"
}

# Select or remove one permission block in supported mapping-style frontmatter.
# Plain top-level keys delimit blocks; indentless sequence items do not.
# Reject ambiguous layouts before changing an adapter; this is not a YAML parser.
opencode_permission_block() {
    local mode="$1" file="$2"
    awk -v mode="$mode" '
        function refuse() {bad=1; exit 1}
        $0 == "---" {if (started) exit; started=1; next}
        /^[ ]*\t/ {refuse()}
        /^[A-Za-z_][A-Za-z0-9_-]*[ ]*:/ {
            key=$0
            sub(/[ ]*:.*/, "", key)
            permission=(key == "permission" || key == "permissions")
            if (permission && ++blocks > 1) refuse()
            have_key=1
        }
        /^[^ #]/ && !/^[A-Za-z_][A-Za-z0-9_-]*[ ]*:/ {
            if (!/^-([ ]|$)/ || !have_key) refuse()
        }
        # Removing an anchor could leave aliases in unrelated metadata dangling.
        # Reject even quoted ampersands rather than interpret YAML quoting.
        permission && !/^[ ]*#/ && /&/ {refuse()}
        mode == "show" && permission {print}
        mode == "keep" && !permission {print}
        END {if (bad) exit 1}
    ' "$file"
}

# Recognize only CodeSpec profiles whose first rule asks for unmatched actions,
# which deny product edits and shell calls, with at most one planning exception.
opencode_codespec_policy_safe() {
    local file="$1" block line rule action resource effect action_quoted
    local edit_denied=0 edit_allow=0 shell_denied=0 subagent_denied=0 planning_path=""
    local permission_rules=0 catch_all_ask=0
    local LC_ALL=C

    block="$(opencode_permission_block show "$file")" || return 1
    while IFS= read -r line; do
        [[ "$line" == permissions: ]] && continue
        [[ -z "$line" ]] && continue
        if [[ "$line" == '  # codefactory-codespec-planning-path: '* ]]; then
            (( edit_allow == 0 )) || return 1
            planning_path="${line#'  # codefactory-codespec-planning-path: '}"
            opencode_safe_path "$planning_path" || return 1
            continue
        fi
        [[ "$line" == '  - {action: '* && "$line" == *'}' ]] || return 1
        ((permission_rules+=1))
        rule="${line#'  - {action: '}"
        rule="${rule%\}}"
        IFS=',' read -r action resource effect <<< "$rule"
        action="$(opencode_trim_space "$action")"
        action_quoted=0
        if [[ "$action" == \"*\" ]]; then
            action="${action:1:${#action}-2}"
            action_quoted=1
        elif [[ "$action" == *\"* ]]; then
            return 1
        fi
        resource="$(opencode_trim_space "$resource")"
        [[ "$resource" == resource:* ]] || return 1
        resource="$(opencode_trim_space "${resource#resource:}")"
        [[ "$resource" == \"*\" ]] || return 1
        resource="${resource:1:${#resource}-2}"
        [[ "$resource" != *'"'* ]] || return 1
        effect="$(opencode_trim_space "$effect")"
        [[ "$effect" == effect:* ]] || return 1
        effect="$(opencode_trim_space "${effect#effect:}")"
        [[ "$effect" =~ ^(allow|deny|ask)$ ]] || return 1

        case "$action" in
            '*')
                [[ "$permission_rules" == 1 && "$catch_all_ask" == 0 \
                    && "$action_quoted" == 1 && "$resource" == '*' && "$effect" == ask ]] || return 1
                catch_all_ask=1
                (( ! edit_denied && ! shell_denied && ! subagent_denied )) || return 1 ;;
            edit)
                if [[ "$resource" == '*' && "$effect" == deny ]]; then
                    edit_denied=1
                elif [[ "$effect" == allow ]]; then
                    (( edit_denied && edit_allow == 0 )) || return 1
                    opencode_safe_path "$resource" || return 1
                    [[ "$planning_path" == "$resource" ]] || return 1
                    edit_allow=1
                elif [[ "$effect" != deny ]]; then
                    return 1
                fi ;;
            shell)
                [[ "$resource" == '*' && "$effect" == deny ]] || return 1
                shell_denied=1 ;;
            subagent)
                [[ "$resource" == '*' && "$effect" == deny ]] || return 1
                subagent_denied=1 ;;
            skill)
                [[ "$resource" == codespec && "$effect" == allow ]] || return 1 ;;
            question|read|glob|grep|external_directory)
                ;;
            *)
                return 1 ;;
        esac
    done <<< "$block"

    (( catch_all_ask && edit_denied && shell_denied && subagent_denied )) || return 1
    if ((edit_allow)); then
        [[ "$planning_path" != "" ]]
    else
        [[ "$planning_path" == "" ]]
    fi
}

# Compose an OpenCode adapter without changing host configuration files.
# Arguments: name, packaged header, installed adapter, prompt, project, scope, yes.
opencode_compose() {
    local name="$1" packaged="$2" dest="$3" prompt="$4" project="$5" scope="$6" yes="$7" LC_ALL=C
    local header rules prefs choice="" answer="" line key value inside=0 seen=0 invalid=0 migration_required=0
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
    else
        cat "$packaged" > "$header"
    fi
    if ! opencode_permission_block validate "$header"; then
        echo "Unsupported adapter YAML layout: $dest. Leave it unchanged; use plain top-level keys and one permission block without ampersands or tab indentation." >&2
        rm -f "$header" "$rules" "$prefs"; return 1
    fi
    if [[ -f "$dest" ]]; then
        echo "Current $name adapter permissions:" >&2
        opencode_permission_block show "$header" >&2
        if [[ "$name" == codespec ]] && ! opencode_codespec_policy_safe "$header"; then
            if [[ "$yes" == 1 ]]; then
                echo "CodeSpec permissions are not verified as planning-only. Rerun without --yes to review and approve a permission migration; the adapter was not changed." >&2
                rm -f "$header" "$rules" "$prefs"; return 1
            fi
            echo "This saved CodeSpec profile does not enforce the planning-only boundary." >&2
            read -rp "Replace it with planning-only permissions? [y/N] " answer || answer=""
            if [[ "$answer" != y && "$answer" != yes ]]; then
                echo "CodeSpec permission migration was not approved; the adapter was not changed." >&2
                rm -f "$header" "$rules" "$prefs"; return 1
            fi
            migration_required=1
        elif [[ "$yes" == 1 ]]; then
            choice=retain
        elif [[ "$name" != codespec || "$migration_required" == 0 ]]; then
            read -rp "Retain $name permissions? [Y/n] " answer || answer=""
            [[ "$answer" == n || "$answer" == no ]] || choice=retain
        fi
    else
        echo "Current $name: no installed adapter; cautious packaged permissions:" >&2
        opencode_permission_block show "$header" >&2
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
            printf '  - {action: skill, resource: "%s", effect: allow}\n' "$name" >> "$rules"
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
                codebrief)
                    value="${values[$name.edit]:-}"
                    if [[ -z "$value" ]]; then
                        read -rp "Approved instruction/planning path (relative, optional trailing /*; blank keeps edit approval): " value || value=""
                    fi
                    if [[ -n "$value" ]] && ! opencode_safe_path "$value"; then
                        echo "Invalid path; edits still require approval." >&2; value=""
                    fi ;;
                codespec)
                    value="${values[codespec.edit]:-}"
                    if [[ -z "$value" ]]; then
                        read -rp "Approved planning-record path (relative, optional trailing /*; blank denies all edits): " value || value=""
                    fi
                    if [[ -n "$value" ]] && ! opencode_safe_path "$value"; then
                        echo "Invalid path; CodeSpec edits remain denied." >&2; value=""
                    fi
                    if [[ -n "$value" ]]; then
                        printf '  # codefactory-codespec-planning-path: %s\n' "$value" >> "$rules"
                    fi
                    printf '%s\n' \
                        '  - {action: edit, resource: "*", effect: deny}' \
                        '  - {action: subagent, resource: "*", effect: deny}' \
                        '  - {action: shell, resource: "*", effect: deny}' >> "$rules" ;;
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
                    if [[ "$name" == codespec && "$key" == edit ]]; then
                        printf '  - {action: %s, resource: "%s", effect: deny}\n' "$key" "$value" >> "$rules"
                    else
                        printf '  - {action: %s, resource: "%s", effect: ask}\n' "$key" "$value" >> "$rules"
                    fi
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
            opencode_permission_block show "$packaged" > "$rules" || {
                rm -f "$header" "$rules" "$prefs"; return 1;
            }
        fi
        echo "Proposed exact $name permissions ($scope):" >&2
        cat "$rules" >&2
        if [[ "$name" == codespec ]]; then
            echo "CodeSpec shell and subagent calls are denied. Direct edits are denied except the selected planning path. Other hosts and skill installs do not enforce these OpenCode rules." >&2
        else
            echo "Approval rules still apply. Shell checks run project code; inspect it first. Tool rules cannot enforce intent, approved batches, or distinguish every sensitive path." >&2
        fi
        read -rp "Apply these exact $name permissions? [y/N] " answer || answer=""
        if [[ "$answer" == y || "$answer" == yes ]]; then
            if [[ "$scope" == global ]]; then
                read -rp "Global grants affect OTHER PROJECTS. Apply globally too? [y/N] " answer || answer=""
            fi
            if [[ "$answer" == y || "$answer" == yes ]]; then
                # Replace only top-level permission keys; preserve other metadata.
                opencode_permission_block keep "$header" > "$prefs" || {
                    rm -f "$header" "$rules" "$prefs"; return 1;
                }
                { echo '---'; cat "$prefs"; cat "$rules"; echo '---'; } > "$header"
            elif ((migration_required)); then
                echo "CodeSpec permission migration was not approved; the adapter was not changed." >&2
                rm -f "$header" "$rules" "$prefs"; return 1
            fi
        elif ((migration_required)); then
            echo "CodeSpec permission migration was not approved; the adapter was not changed." >&2
            rm -f "$header" "$rules" "$prefs"; return 1
        fi
    fi
    { cat "$header"; echo; cat "$prompt"; }
    rm -f "$header" "$rules" "$prefs"
}
