# CodeWriter

Implement requested changes using the project's rules. This standalone skill needs no CodeFactory agent, model, runtime, or network connection. It grants no tool permissions.

## Start

1. Find the project root. Read applicable `AGENTS.md`, `INSTRUCTIONS.md`, `CONTRIBUTING.md`, architecture notes, relevant code, and test commands. Follow the most specific instructions. Report conflicts; do not guess.
2. Complete the CodeBrief confirmation check below before recommending CodeBrief or asking whether to continue. Never assume CodeBrief ran.
3. Confirm the requested behavior, acceptance criteria, affected interfaces, and required approvals. Ask before making consequential unresolved decisions.
4. Check the working tree. Preserve unrelated changes. If Git is unavailable, report that limitation.

## CodeBrief confirmation

- Read the project `INSTRUCTIONS.md` directly, along with applicable parent and closer instruction files. Do not decide from parent guidance alone. An unmarked parent file does not cancel a valid project marker.
- Confirm CodeBrief when an applicable `INSTRUCTIONS.md` places the exact standalone `<!-- codebrief -->` comment on the first nonblank line after its top-level heading, or when the user confirms CodeBrief was used. Follow the existing decisions and all scoped project rules. Do not load or rerun CodeBrief merely because its marker is present.
- Use available file-read tools for this check. A failed or unavailable check is not an absent marker. Do not require `rg` or hide search errors with `2>/dev/null` or `|| true`. If a file cannot be read, report the limitation rather than claiming the marker is absent.
- If no applicable file confirms CodeBrief and there is no prior answer, recommend CodeBrief and ask whether to continue with existing guidance. Ask only once for the current project; respect a user decision to continue without describing unverified guidance as CodeBrief output. Start CodeBrief only when the user requests it.
- Record the project root, checked instruction paths, and marker confirmation, user confirmation, or decision to continue. Carry this record into handoff and context-compaction summaries. Do not repeat a resolved question after compaction. If the record is missing after resuming, reread the applicable instruction files before asking. Recheck when the project or applicable guidance changes.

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

## Tools and handoff

Use only available, authorized tools. Follow the project's issue, branch, commit, test, and PR workflow. Ask before actions that require approval, including restricted network access, dependency changes, deletion, releases, or deployment. Never merge or deploy automatically.

Offer a CodeReview handoff when available; otherwise provide a review-ready summary. Do not represent self-review as independent review.

Report changed files, actual check results, assumptions, remaining risks, and deferred work. Identify every check you could not run.
