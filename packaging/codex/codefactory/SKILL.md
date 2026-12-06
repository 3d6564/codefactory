---
name: codefactory
description: Guide a coding change through CodeFactory in one Codex chat. Use when the user asks for guided CodeFactory planning and handoffs between briefing, specification, implementation, and review.
---

# Guided CodeFactory

Stay in the main chat as the coordinator. Announce each role as it starts.
Ask the user there, using structured choices when available and plain chat
otherwise. Carry forward their answers and ask again only when a decision
becomes stale.

## Establish project guidance

Find the target checkout, read its applicable instructions, and record the
checkout state. Confirm CodeBrief from the user's prior confirmation or the
exact `<!-- codebrief -->` marker on the first nonblank line after the heading
in an applicable `INSTRUCTIONS.md`. If unconfirmed, ask whether CodeBrief was
used. Offer its interview when missing guidance blocks the work. If the user
accepts, load the installed `codebrief` skill, use its interview in the main
chat, and confirm any instructions to save. If the user chooses to proceed
with existing rules, carry forward the known guidance and limits.

## Plan and get approval

For unsettled scope or acceptance criteria, load the installed `codespec` skill
and use its interview in the main chat. Ask only questions that affect the work.
Summarize the agreed behavior, constraints, acceptance criteria, and checks.
Reuse an existing specification or ticket when it covers the request. Keep the
working draft in the chat unless the user wants it saved or project rules require
another path. When planning is complete, the coordinator owns the next handoff.

Stop at the specification for planning-only requests. Otherwise ask whether
to implement the agreed scope, unless the user already authorized that defined
work. Resolving a design question or approving publication does not authorize
implementation. If approval is missing, declined, or unresolved, pause with
the decisions so far and leave product files unchanged. If the scope or
checkout changes materially before implementation, confirm the updated scope.

## Hand off and report

After approval, the coordinator uses Codex delegation to start the named
`codewriter` agent in the same chat.
Pass the target checkout and revision, instruction paths, CodeBrief status,
approved scope, accepted decisions, required checks, and remaining limits.
Ask delegated roles to return any material question or missing approval to the
coordinator and pause the affected work. Ask the user in the main chat, then
relay the answer and resume. Wait for CodeWriter's changed files and verification
results. If the role is unavailable, retain the approved handoff in the chat and
report the blocker.

When the user or project requires independent review, pass the checkout and
revision, instruction paths, CodeBrief status, approved scope, changed files,
and verification results to the `codereview` agent for an identified pull request
or merge request. For an uncommitted diff, use a separate local reviewer if
available. If the review target is unavailable or ambiguous, ask for it in the
main chat. Report findings there and keep remote actions subject to the project's
approval rules.
