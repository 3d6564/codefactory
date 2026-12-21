# Versions

CodeFactory uses semantic versioning for source snapshots. Tags use the form
`vMAJOR.MINOR.PATCH` and are annotated. Create a tag only from merged `main`.
Create the matching GitHub Release from that tag.

Users install a version from a trusted checkout with `./install.sh`. The
installer does not download CodeFactory or report its version. Update this file
with each version and release date before creating its tag.

## Releases

### v0.3.0 — 2026-12-21

- CodeSpec for OpenCode can use your existing `gh` login to read GitHub
  files, issues, and pull requests, and to create issues after you approve
  the exact draft. General shell access stays blocked. The tools require
  neither an MCP connector nor a separate token.
- To upgrade from the interim MCP setup, reinstall CodeSpec in the same scope
  and opt into the GitHub CLI tools. Remove the old
  `codefactory-github-issues` entry from `mcp.servers`. See the
  [CodeSpec setup guide](components/codespec/README.md#use-github-in-opencode).
- Enforce CodeSpec's planning-only permissions and add an offline issue-sizing
  scaffold. Live automated triage stays disabled.
- Add a guided CodeFactory workflow for Codex desktop.
- CodeWriter now chooses the first solution that meets the requirements and
  can hand off work to CodeReview.
- CodeReview now supports staged changes, unstaged changes, and patch files.
  Add manual review scenarios and record pilot results.

### v0.2.0 — 2026-12-04

- Add CodeSpec, a separately installable capability that turns ideas into
  agreed specifications and small, testable work tickets, with saved
  multi-session plans, tracker-independent drafts, approved batch publishing,
  and a CodeWriter handoff.
- Add confirmed OpenCode permission profiles (Cautious, Role-based, Custom) for
  all four agents. The installer reads an optional confirmed preference record
  in `INSTRUCTIONS.md`, previews exact rules, asks again for global scope, and
  retains existing permissions on reinstall. `--yes` never grants broader
  permissions.
- Let CodeReview finish with no recommendations and allow CodeWriter to use
  the question tool.
- Add CodeSpec to the CodeFactory banner and extend offline checks.

### v0.1.1 — 2026-11-18

- Fix CodeWriter's CodeBrief confirmation workflow: read scoped project
  instructions directly, distinguish failed checks from absent markers, and
  carry prior confirmation into context-compaction summaries.
- Add the CodeWriter README banner and name its stage in the CodeFactory
  banner.
- Extend offline checks for the confirmation contract, installed prompt copies,
  and README artwork.

### v0.1.0 — 2026-11-13

- Initial release of CodeBrief, CodeWriter, and CodeReview as independently
  installable capabilities, with agent and standalone skill formats for the
  supported hosts.
