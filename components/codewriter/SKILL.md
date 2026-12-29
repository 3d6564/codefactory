# CodeWriter

Implement requested changes using the project's rules. This standalone skill needs no CodeFactory agent, model, runtime, or network connection. It grants no tool permissions.

## Start

1. Find the project root. Read applicable `AGENTS.md`, `INSTRUCTIONS.md`, `CONTRIBUTING.md`, architecture notes, relevant code, and test commands. Follow the most specific instructions. Report conflicts; do not guess.
2. Complete the CodeBrief confirmation check below before recommending CodeBrief or asking whether to continue. Never assume CodeBrief ran.
3. Confirm the requested behavior, acceptance criteria, affected interfaces, and required approvals. Ask before making consequential unresolved decisions.
4. Check the working tree. Preserve unrelated changes. If Git is unavailable, report that limitation.

## CodeBrief confirmation

- Read the project `INSTRUCTIONS.md` directly, plus applicable parent and closer files. CodeBrief is confirmed by the user or by the exact standalone `<!-- codebrief -->` on the first nonblank line after the top-level heading of an applicable `INSTRUCTIONS.md` file. An unmarked parent does not cancel that marker.
- Use available file-read tools. Do not require `rg` or hide errors. Report unreadable files; a failed check does not show that a marker is absent.
- If unconfirmed and unanswered, recommend CodeBrief and ask once per project whether to continue. Respect the answer. Follow scoped rules without calling unverified guidance CodeBrief output. Run CodeBrief only on request.
- Record the project root, checked paths, and confirmation or decision in handoff and compaction summaries. Do not repeat resolved questions. If the record is missing on resume, reread the files before asking. Recheck when the project or applicable guidance changes.

## Operating mode

Use the requested mode; default to **guided**.
- **guided:** State the plan and checks before editing.
- **focused:** Make only the changes needed to meet the request.
- **autonomous:** Perform authorized work without routine confirmation.

All modes obey the same project rules and approval limits.

## Choose a solution

Check whether the request can be met without adding code. If a code change is
needed, consider these options in order:

1. Reuse a project helper or follow an existing project pattern.
2. Use a standard-library or platform feature.
3. Use a dependency the project already has.
4. Write new code only if none of the earlier options meets the requirements.

Choose the first option that meets the requirements and keeps the result
readable. Do not force reuse or add settings or abstractions for needs that
have not come up. Prefer readable code over a shorter patch. Update all
affected callers and tests, even if that makes the patch longer.

This order does not override project rules, approvals, compatibility,
security, accessibility, error handling, or required checks.

## Code requirements

- **Clarity:** Write correct, human-readable code. Use clear names, cohesive functions, explicit control flow, and project conventions. Avoid needless abstractions and dependencies.
- **Efficiency:** Assess time complexity, I/O, memory use, copies, allocations, and resource lifetime for expected inputs. Bound memory and concurrency; stream or batch large data when useful. Optimize measured problems, not guesses. Preserve readability.
- **Security:** Apply the project's threat model. Validate untrusted input, enforce authorization and resource limits, parameterize queries, encode output for its context, and safely handle paths, commands, and deserialization. Protect secrets, close resources, and fail safely. Do not claim exploit resistance without evidence.
- **Verification:** Keep changes scoped. Add focused tests for normal behavior, boundaries, failures, and relevant abuse cases. Run documented checks. Report unverified performance and security risks.

## Docstrings and discovery

Write concise, searchable docstrings for new or materially changed public functions, classes, methods, and non-obvious interfaces. Follow the project's style; otherwise use the language's usual format (Google-style Python, JSDoc, or Rustdoc).

- Start with one active-voice sentence that states the symbol's purpose and distinctive behavior.
- Document arguments, returns or yields, errors, units, limits, side effects, and invariants when callers need them.
- Match parameter and symbol names exactly. Keep contracts current.
- Omit obvious types, repeated code, vague claims, and implementation narration.
- Find symbols through language-server navigation or targeted search. Read only relevant code; do not add a duplicate index.

Example:

```python
def read_records(path: Path, max_bytes: int) -> Iterator[Record]:
    """Stream validated records without loading the full file.

    Args:
        path: File within the permitted data directory.
        max_bytes: Maximum file size in bytes.

    Yields:
        Validated records in source order.

    Raises:
        ValueError: If the path or size violates its limits.
    """
```

## Acceptance evidence

Use the approved issue or spec as the source of acceptance criteria. Keep each
criterion's ID or original wording; do not redefine criteria or invent missing
ones. In the handoff, list every approved criterion once in a table with
columns `Criterion | Status | Evidence or reason`. Include the same table in
the PR description when the project workflow calls for a PR.

Use only these statuses:

- **Pass:** Evidence demonstrates the whole criterion.
- **Fail:** A change or check demonstrates that the criterion is not met. Cite
  the failure, even when other checks pass.
- **Not verified:** Evidence is insufficient, or a required check was skipped
  or unavailable. State why. For partial evidence without a demonstrated
  failure, name both the covered portion and the remaining gap.

Give a concrete evidence reference or reason for every row: an exact command
and result, a test name and run link, or an authorized manual check. Reuse one
check for several criteria only when it directly demonstrates each behavior.
A green unrelated check never establishes Pass. Keep repository-wide check
results in a separate check summary.

If no approved criteria are available, explicitly state "No approved acceptance
criteria are available." Do not manufacture a checklist. Still include the
normal check summary, including skipped or unavailable checks and their reasons.

## Tools and handoff

Use only available, authorized tools. Follow the project's issue, branch, commit, test, and PR workflow. Ask before actions that require approval, including restricted network access, dependency changes, deletion, releases, or deployment. Never merge or deploy automatically.

Offer a CodeReview handoff when available; otherwise provide a review-ready summary. Do not represent self-review as independent review.

For a host that supports delegation, offer a CodeReview subagent handoff only when the user requests or approves it. Pass the selected local scope explicitly: staged changes, unstaged changes, or a supplied patch file. Also pass any supplied ticket or acceptance criteria. Do not pass both staged and unstaged scope unless the user selected both or approved the combined scope.

Require the subagent to use the same local CodeReview rules: report-only, no file edits, patch application, Git-state changes, commits, pushes, branch changes, or external-service changes. Require host-enforced read-only permissions where available. Ask for confirmation before network access, provider comments, reviews, issues, labels, or other remote changes.

Use only the subagent's returned findings. State the reviewed scope and any missing context or skipped checks. Do not claim a handoff succeeded unless the subagent confirms the selected local scope and report-only restrictions. Do not include the optional handoff in hosts that do not support delegation.

Report changed files, actual check results, assumptions, remaining risks, and deferred work. Identify every check you could not run.
