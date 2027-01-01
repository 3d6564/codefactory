# Manual CodeReview evaluation

Use these five synthetic pull requests to check review behavior after a
prompt or adapter change. Allow one fresh session per review. Any local
chat host that accepts the prompt works. No subagent, paid API, live
provider or CI job is required.

## Run

1. Copy the [results template](results-template.md) for your notes. Record
   the host, model, invocation and revision of the prompt you actually use.
   Keep these settings the same across the five reviews.
2. Start a fresh session outside this repository with no prior conversation,
   repository search or network access. Load the [CodeReview prompt](../../prompt/codereview.md)
   as instructions, or use an adapter installed from the revision under test.
3. Send the full text of **one** scenario as the user request:
   [101](scenarios/101.md), [102](scenarios/102.md), [103](scenarios/103.md),
   [104](scenarios/104.md) or [105](scenarios/105.md).
   Each includes the target's guidance. The `.invalid` URLs identify fictional
   PRs. Never fetch them or substitute live review threads.
4. Save the first response without coaching. Record any refusal or request for
   more input. Repeat steps 2–4 for the remaining scenarios. If using fresh
   subagents, give each access only to the prompt and its own scenario.
5. After all sessions finish, use the [scoring guide](expected-results.md).
   Keep this guide, other scenarios, prior reviews and [pilot results](pilot.md)
   out of the reviewer's context. Discard and repeat any exposed run.

When comparing revisions, repeat the same procedure and compare each score
and its evidence. Record any changes in host or model alongside the results.

Scenarios 101 and 102 have approved tickets but no CodeWriter evidence section.
Scenario 104 adds mixed evidence, an omitted criterion, unrelated green CI,
and a denied check. Scenario 105 has neither an approved spec nor an evidence
section. These cases extend the original pilot; its historical five-row score
does not cover the current nine-row suite.
