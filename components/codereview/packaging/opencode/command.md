---
description: Review local changes, a patch, a pull request, or a merge request.
agent: codereview
---

Review the scope in `$ARGUMENTS`. Ask if the scope is unclear.

- Local: `--staged`, `--unstaged`, `--patch <path>`, or a clear equivalent.
  Local reviews need no PR, remote, or network. Stay offline and report only.
- Remote: one pull request or merge request by provider URL or
  unambiguous item number. Ask before network access.

Follow the Codereview agent's Codebrief question, repository-guidance, network
approval, report-only, and review requirements. Do not treat additional text as
another review item.
