<p align="center">
  <img src="docs/art/codefactory.svg" width="100%" alt="CodeBrief defines project rules, CodeSpec plans specifications and work tickets, CodeWriter implements changes, and CodeReview checks the result.">
</p>

# CodeFactory

CodeFactory provides four independently installable coding capabilities. Each can be installed as an agent or a standalone skill for any supported host. No CodeFactory runtime or model API is required.

| Component | Role | Documentation |
| --- | --- | --- |
| `codebrief` | Interview developers and write project-specific `INSTRUCTIONS.md`. | [CodeBrief](components/codebrief/README.md) |
| `codespec` | Agree on specifications and small, testable work tickets. | [CodeSpec](components/codespec/README.md) |
| `codewriter` | Implement, test, and document changes under project rules. | [CodeWriter](components/codewriter/README.md) |
| `codereview` | Review one pull request or merge request by URL or number. | [CodeReview](components/codereview/README.md) |

## Install

OpenCode installers can preview and confirm permissions for all four agents.
See [agent permissions](docs/agent-permissions.md) for project preferences,
role choices, global scope, reinstall behavior, and approval limits.

Specify a supported host (`opencode`, `claude`, `cursor`, `copilot`, `codex`, or `prompt`), the installation format, and the scope:

```bash
./install.sh codewriter --agent opencode --global
./install.sh codewriter --agent claude --format skill --local /path/to/project
./install.sh codebrief --agent codex --format skill --global
./install.sh codespec --agent opencode --format both --local .
./install.sh codereview --agent copilot --format skill --local .
./install.sh all --agent opencode --format both --local .
./install.sh all --agent codex --format both --local /path/to/project
```

- `--format skill`: install a reusable skill without creating an agent definition.
- `--format agent`: install the host-specific agent definition (default; preserves existing commands).
- `--format both`: install both where the host supports separate agent definitions.
- `--global`: install for the current user (default); `--local DIR`: install into an existing project.
- `--yes`: replace existing generated files without prompting. Without it, confirm replacements.

Select one component, a comma-separated set, or `all`. Component installers also support `--format`. Re-run the installer after updating CodeFactory.

The OpenCode CodeSpec agent installer offers optional
[read-only GitHub issue access](components/codespec/README.md#check-github-issues-in-opencode).

**Host differences:** Cursor uses its skill as the agent invocation surface rather than a separate agent definition. `prompt` produces portable prompt text, not a host-specific agent. Codex standalone skills use `.agents/skills` and Codex agent configurations use `.codex/agents`. Skill installation does not change tool permissions.

## Workflow

In a Codex desktop project chat, use `$codefactory` after a full Codex
installation with `--format both`. Describe the change and answer questions in
the same chat. CodeFactory reuses confirmed project rules, agrees on any missing
requirements, and starts CodeWriter after you authorize implementation. It can
also hand off a requested independent review when a supported target is available.

Run CodeBrief to create project instructions. Use CodeSpec to agree on behavior,
save a plan, and prepare work tickets. Use CodeWriter to implement under those
rules, then invoke CodeReview independently. Each component also works on its
own. CodeSpec offers CodeBrief when guidance is missing but lets the user
continue with confirmed guidance and visible gaps. CodeWriter recommends
CodeBrief when the project's instructions lack its marker.

## Verify

```bash
bash tests/test_install.sh
bash components/codebrief/tests/test_install.sh
bash components/codewriter/tests/test_skill.sh
bash components/codewriter/tests/test_install.sh
bash components/codereview/tests/test_install.sh
bash components/codespec/tests/test_skill.sh
bash components/codespec/tests/test_install.sh
```

Tests use temporary directories and do not modify the user's agent configuration.

## Releases

See [VERSIONS.md](VERSIONS.md) for the version policy and planned initial release.

See [CONTRIBUTING.md](CONTRIBUTING.md) for development workflow. MIT License; see [LICENSE](LICENSE).
