<p align="center">
  <img src="docs/art/codereview.svg" width="100%" alt="Codereview examines pull-request context and repository guidance, verifies findings, and reports before remote action.">
</p>

# Codereview

OpenCode installation offers confirmed Cautious, Role-based, or Custom
[agent permissions](../../docs/agent-permissions.md). Review keeps product
edits denied and remote posting subject to approval. `--yes` never approves
broader grants.

Codereview is Codefactory's report-first pull-request and merge-request
reviewer.

Before reviewing, Codereview checks whether `<!-- codebrief -->` is a standalone
comment on the first nonblank line after the top-level title in an applicable
`INSTRUCTIONS.md`. If not, it asks whether Codebrief has been used with Yes as
the recommended first choice. A marker in that placement or a confirmed answer
makes the applicable instruction files required review context.

## Install

Choose an agent. `--agent` is required with `--yes`. Without `--yes`, an
interactive terminal can pick one.

```bash
./install.sh codereview --agent opencode --global
./install.sh codereview --agent claude --local /path/to/project
./install.sh codereview --global
```

| Agent | Global path | Local path | How to run |
| --- | --- | --- | --- |
| `opencode` | `~/.config/opencode/agents/` and `commands/` | `.opencode/agents/` and `commands/` | Select `codereview` or run `/codereview 42` |
| `prompt` | `~/.config/codefactory/codereview.md` | `.codefactory/codereview.md` | Point any agent at the prompt |
| `claude` | `~/.claude/agents/` and `skills/` | `.claude/agents/` and `.claude/skills/` | `/codereview 42` or `claude --agent codereview` |
| `cursor` | `~/.cursor/skills/` | `.cursor/skills/` | `/codereview 42` in Agent chat |
| `copilot` | `~/.copilot/agents/` | `.github/agents/` | Select the custom agent |
| `codex` | `~/.codex/agents/` | `.codex/agents/` | Ask Codex to use `codereview` |

Use `--yes` for a non-interactive install. If Codefactory files already exist,
the installer asks before replacing them unless `--yes` is set. The installer
copies files, so rerun it after changing Codefactory itself. Restart the target
agent after install.

## Use

A review with no blocking findings and no required changes is valid.
"No immediate recommendations" is an allowed outcome.
Do not invent findings, test risks, style notes, or filler suggestions to
avoid an empty review.

Run Codereview from the target repository. For a remote review, provide one
provider URL or an unambiguous pull-request or merge-request number:

```text
/codereview 42
/codereview https://gitlab.example.com/group/project/-/merge_requests/42
```

For a local review, select staged changes, unstaged changes, or a supplied patch
file explicitly:

```text
/codereview --staged
/codereview --unstaged
/codereview --patch path/to/change.patch
```

Include ticket text or acceptance criteria in the request when useful. If staged
and unstaged changes both exist, Codereview uses only the requested scope.
Staged reviews compare HEAD with the index. Unstaged reviews compare the
index with tracked files in the working tree. If you request both, Codereview
reports them separately. It asks which scope to review when the request is
unclear. Local review needs no
pull request, remote, or network access. Codereview reports the selected scope,
findings, missing context, and checks skipped because they require writes or
network access. It does not edit files, apply patches, change Git state, or
contact external services during local review.

See the [local review smoke test](tests/local-review.md) to check scope
selection with overlapping edits and an unapplied patch.

For remote reviews, Codereview detects the repository provider and supports
GitHub, GitLab, and other configured providers through available tools. It asks
before network access, performs a read-only review by default, and reports
findings with file and line references. It makes provider review-workflow
changes only when explicitly requested. Never edit target repository files,
create commits, push code, or modify branches. Codereview merges the selected
review item only after completing the review and receiving an explicit user
request to merge it.

For a follow-up review, ask Codereview to recheck prior findings. It marks each
finding Fixed, Not fixed, or Cannot check from current code and test evidence.
It then previews only Fixed review comments and asks for approval before it
resolves them.

After findings, CodeReview assesses each approved ticket/spec criterion as
Pass, Fail, or Not verified, with evidence or a reason. It checks criteria
omitted from the author's checklist and distinguishes demonstrated failures
from missing or partial evidence. Author claims and unrelated green CI are not
proof. Reviews without a spec or CodeWriter evidence section still receive a
normal review, with missing context identified. Existing local scope and
permission limits apply.


## Standalone skill and agent formats

The CodeReview review process uses one core prompt: `prompt/codereview.md`. Install that same behavior as a reusable skill, an agent, or both. A standalone skill adds no custom agent definition and grants no tool permissions.

```bash
./install.sh codereview --agent opencode --format skill --local .
./install.sh codereview --agent claude --format both --global
```

The root installer also accepts comma-separated component selections and `all`. Existing commands without `--format` retain agent installation behavior. Cursor uses its skill as the invocation surface. `prompt` exports instructions rather than a host-specific agent. See the [root installation guide](../../README.md).

## Verify

```bash
bash components/codereview/tests/test_install.sh
```

The tests use temporary directories and do not change the user's agent
configuration.

After a prompt or adapter change, run the optional
[manual review evaluation](tests/manual/README.md) to check findings and
follow-up decisions against synthetic pull requests.

## Contributing

See the repository [CONTRIBUTING.md](../../CONTRIBUTING.md).

## License

MIT License. See the repository [LICENSE](../../LICENSE).
