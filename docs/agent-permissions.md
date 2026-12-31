# OpenCode agent permissions

All four OpenCode agents support an optional permission interview on
installation. Other host adapters and skill-only installs use prompt rules;
they do not enforce this permission profile. CodeBrief is optional. No project
content is executed and no parser dependency is added.

```sh
bash install.sh all --agent opencode --local .
```

Each agent shows its current permission block and proposed exact rules.
Only explicit `y` or `yes` applies them. Global installation asks again because
grants affect other projects. `--yes` skips this interview: new agents use
packaged cautious permissions; reinstalls retain existing metadata and grants.
It never means permission consent. CodeSpec is an exception: an existing
OpenCode profile that is not verified as planning-only cannot be retained by
`--yes`. Reinstall without `--yes`, review the migration, and confirm it. If
migration is declined, the CodeSpec adapter stays unchanged. Other metadata is
preserved.

Selecting an agent or invoking its command opts into its bundled capability.
New profiles allow loading only that agent's exact skill name without another
tool prompt; other skills keep the profile's existing approval rules. Agent-only
installs use bundled instructions and do not require a standalone skill.
Saved profiles remain unchanged on reinstall. To adopt the own-skill rule,
rerun without `--yes`, decline retaining permissions, and approve the proposed
Cautious, Role-based, or Custom profile.

## Confirmed project record

Read only the local target project's `INSTRUCTIONS.md`, or the current working
directory for a global install. Parents and free prose are not grant sources.
Symlink instruction files and files over 64 KiB are not read for preferences.
A CodeBrief marker is not a permission grant. CodeBrief can optionally capture
this after a preview; it can also be maintained without CodeBrief:

```text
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
```

One block is supported. Keys/values are case-sensitive, no surrounding spaces.
Duplicate or unknown keys, invalid values, multiple/unclosed blocks, or
`confirmed` other than `true` invalidate the entire record. Missing roles ask
independently for Cautious / Role-based / Custom. There is no unattended grant.

Role values: `cautious`, `role-based`, `custom`. The four optional `.edit` and
`.check` keys above are the only supported action keys. Omit unused keys.
Edit paths use relative ASCII letters, digits, `_`, `-`, `.`, `/`, optionally
ending in `/*`. Absolute paths and any `..` are rejected. Checks are exactly
`bash ` plus a relative `.sh` path using those characters, with no wildcard,
arguments, substitutions, or shell operators. One exact check per role is
supported; more checks continue to ask. Invalid interactive values keep that
action asking rather than trying to repair it.

## Mappings

The preview is authoritative. Native OpenCode V2 ordered
`{action, resource, effect}` rules live in the selected adapter frontmatter,
not shared host configuration. This avoids adapter rules overriding a separate
permission configuration. Last matching rule wins.

- **Cautious:** packaged permissions. Reads/searches are allowed with sensitive
  read exclusions. CodeBrief and CodeWriter ask before edits; CodeSpec and
  CodeReview deny edits. CodeBrief and CodeSpec deny shell calls; CodeWriter
  and CodeReview ask. CodeSpec also denies subagent calls. External paths ask.
- **Role-based:** all actions ask initially; questions, reads, glob, and grep
  allow. CodeBrief allows edits only at the confirmed instruction path.
  CodeSpec denies edits except at the confirmed planning-record path, and denies
  shell and subagent calls. CodeWriter allows project edits. CodeReview denies
  edits. CodeWriter/CodeReview can allow one exact agreed shell check. Other
  shell commands and remote actions ask.
- **Custom:** the same bounded choices, but ask whether to allow reads/searches
  and CodeWriter project edits. CodeSpec keeps its planning-only edit, shell,
  and subagent rules. No arbitrary configuration or command prefixes.

Sensitive read patterns (`*.env`, `*.env.*`, `*.pem`, `*.key`, `*id_rsa`,
`*id_ed25519`) ask after role grants; CodeReview edits stay denied. CodeSpec
denies those edit paths as well. External access always asks. Cautious retains
packaged sensitive read denials.
CodeWriter edits to `.opencode/*`, `opencode.json*`, `AGENTS.md`,
`INSTRUCTIONS.md`, and `CONTRIBUTING.md` also ask.
Unknown sensitive filenames and search content cannot all be recognized.

CodeSpec's supported tracker tools remain available through normal host
permissions, which ask before unapproved tools. Preview and approve the exact
ticket batch before publication. Ticket publication, issue/PR work, merges,
releases, deployment, sensitive data, and work outside scope retain
conversational approvals. After approving a remote action, use the host approval
where it is required. There are no `bash *`, `npm *`, `git *`, or broad `gh *`
grants. In OpenCode, CodeSpec cannot publish through shell commands.
Batch/workflow intent cannot be encoded as a shell prefix without broader
authority.

**Limits:** OpenCode agent rules deny CodeSpec shell use and direct edits outside
the selected planning path. The selected path is a trust boundary: choose a
location for planning records, not product files. OpenCode rules are not a
sandbox and do not prove model behavior. Other host adapters and skill-only
installs have prompt rules only; their host tools can still write files or run
commands. Supported tracker tools can publish only after the required prompt
approval and host permission. Host scanners, saved approvals, project
instructions, and explicit approvals have their own behavior. Glob/grep check
queries rather than each target path.

## Preservation

Reinstalls retain the entire existing header unless a permission change is
confirmed. Existing CodeSpec profiles that do not meet the planning-only rules
require an explicit migration. Confirmed changes replace only top-level
`permission`/`permissions` blocks. Other metadata and shared `opencode.json(c)`
files are untouched.
To retain a CodeSpec profile, its first permission rule must ask for every
action and resource. Later role-specific rules can grant bounded actions or
deny edits, shell, and subagent calls. This catch-all ask prevents unmatched
tools from inheriting OpenCode's broad default; a later broad allow is refused.
Invalid adapter headers and symlink adapter locations fail without replacing
the adapter. Skills have no independent agent permission rules.

The dependency-free header reader supports plain top-level metadata keys
matching `[A-Za-z_][A-Za-z0-9_-]*`,
indented permission lists, indentless permission lists (block or inline list
items), and legacy indented permission mappings. Metadata following a list is
preserved. Quoted/complex top-level keys, multiline top-level flow layouts,
tab indentation, multiple permission blocks, and ampersands in permission
blocks (including anchors and quoted ampersands) are refused before replacement,
including unattended reinstalls.
This is a conservative boundary reader, not a general YAML validator.

Offline coverage is included in `bash tests/test_install.sh`.
Official V2 references: <https://opencode.ai/docs/permissions> and
<https://opencode.ai/docs/config>. Use `/reload` to force a watched config reload.
