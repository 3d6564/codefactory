# CodeSpec

OpenCode installation offers confirmed Cautious, Role-based, or Custom
[agent permissions](../../docs/agent-permissions.md). Planning-path grants do
not approve remote ticket publication. `--yes` never approves broader grants.
For OpenCode plan files, choose Role-based or Custom and approve one relative
planning-record path. A fresh `--yes` install uses Cautious, which denies all
edits. Existing profiles without verified planning-only rules need an
interactive migration; `--yes` leaves them unchanged. Other hosts and skills
use prompt rules only.

CodeSpec turns ideas into agreed specifications and small, testable work
tickets. Use it for new projects or changes to existing projects. It plans
work; CodeWriter implements it.

## Install

From the repository root:

```bash
bash install.sh codespec --agent opencode --format both --global
bash components/codespec/install.sh --agent claude --format skill --local .
```

Supported hosts: `opencode`, `prompt`, `claude`, `cursor`, `copilot`, and `codex`.
Choose `--format agent` (default), `skill`, or `both`. Cursor uses a skill for
both formats. The prompt target saves portable text. No runtime, tracker SDK,
model API, or other Codefactory component is required.

OpenCode installs a `codespec` agent and `/codespec` command. Claude supports
its agent and `/codespec` skill. Other hosts use their installed skill or
custom agent. Standalone skills do not grant tool permissions.

### Use GitHub in OpenCode

When installing the OpenCode agent without `--yes`, opt in to add GitHub's
hosted read-only connector and the CodeSpec issue publishing tool. This
requires the OpenCode V2 CLI.
Use `--local .` for project settings or `--global` for all projects.
OpenCode adds or replaces the `codefactory-github-issues` server entry.
To upgrade an earlier read-only install, rerun the installer in the same
scope and approve the new setup.
`--yes` and skill-only installs skip this setup.

Create a fine-grained GitHub personal access token for the repositories you want
to access, with **Contents: Read-only**, **Pull requests: Read-only**, and
**Issues: Read and write**. Make it available to the
OpenCode service as the environment variable `CODESPEC_GITHUB_TOKEN`.
The installer writes only the environment variable reference.
In OpenCode, check `codefactory-github-issues` in `/mcps`. Once connected,
switch to CodeSpec and ask it to view a file, issue, or pull request in a named
repository. Approve the tool request when OpenCode asks.
To publish, review the exact issue drafts and approve their creation. The
publishing tool can create issues and does not edit or close them. CodeSpec
keeps shell access blocked, including `gh issue` commands.

## Planning flow

1. Read project guidance. Reuse CodeBrief output when confirmed by the marker
   or the user. Otherwise offer CodeBrief or continue with confirmed guidance
   and visible gaps.
2. Ask a short set of questions about goals, behavior, constraints, and checks.
3. Agree on the specification and split it into independently testable tickets.
4. Preview drafts and any proposed remote changes. Save drafts or publish the
   approved batch through available, authorized tools.
5. Hand selected tickets and confirmed context to CodeWriter without starting
   implementation.

CodeSpec recognizes `<!-- codebrief -->` only as a standalone comment on the
first nonblank line after the top-level title in an applicable
`INSTRUCTIONS.md`, or accepts the user's confirmation.

The project chooses where to save plans, decisions, open questions, and ticket
drafts. On resume, CodeSpec checks relevant code, instruction, and ticket
changes and asks about conflicts. Chat-only plans need an export for another
session.

Tickets describe behavior and verification, not internal code recipes.
Dependencies and unanswered questions stay visible. Board organization is
optional. CodeSpec does not require GitHub, invent tracker fields, or bypass
project approval rules. Without tracker tools or permission, it saves
ready-to-publish drafts. A partly failed publication records successes before
any retry.

Plan approval may also approve the exact publishing batch shown with it, where
project rules permit. Stricter local approvals still apply; batch changes need
new approval.

## Design references

Matt Pocock's MIT-licensed
[to-spec](https://github.com/mattpocock/skills/blob/main/skills/engineering/to-spec/SKILL.md)
and
[to-tickets](https://github.com/mattpocock/skills/blob/main/skills/engineering/to-tickets/SKILL.md)
informed the separation of specifications and ticket breakdowns, deliverable
slices, explicit blockers, and approval of the breakdown.
See the reference [license](https://github.com/mattpocock/skills/blob/main/LICENSE).
CodeSpec uses original text and combines a short interview with saved
multi-session planning.

## Verify

```bash
bash components/codespec/tests/test_skill.sh
bash components/codespec/tests/test_install.sh
bun test components/codespec/tests/issue-publisher.test.js
python3 components/codespec/tests/test_runtime.py
```

These offline checks cover prompt contracts, installer output, and publisher
behavior against mock GitHub responses. Bun is needed only for the publisher
tests. The runtime check requires the OpenCode V2 CLI, uses loopback only,
and waits for discovery after starting an isolated server. The checks do
not test live tracker access.

### Live GitHub smoke test for Codefactory maintainers

Install CodeSpec with GitHub access in a separate local test checkout. Use a
fine-grained token scoped to `3d6564/codefactory`. Confirm the connector
appears in `/mcps` and `codefactory-codespec-github` appears in the plugin list.
Run this command from the checkout with Python 3 and GitHub CLI available:

```bash
bash components/codespec/tests/test_github_live.sh
```

The script gives you an exact test draft and walks you through three reads,
a declined publication, and an approved publication in CodeSpec. It checks the
new issue against that draft before closing it. GitHub CLI performs cleanup
with your maintainer credentials; CodeSpec cannot close issues. If any step
fails, do not publish a replacement until you check whether the first attempt
created an issue.
