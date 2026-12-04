# AGENTS.md - CodeSpec

## Purpose

CodeSpec turns ideas into agreed specifications and small work tickets.
It plans work; CodeWriter implements it.

## Rules

- Follow root `INSTRUCTIONS.md` and `CONTRIBUTING.md`.
- Keep the main prompt in `prompt/codespec.md` and adapters in `packaging/`.
- Keep CodeSpec separately installable without other components or a runtime.
- Reuse project guidance. Offer CodeBrief when its marker or confirmation is
  missing, but let the user continue with confirmed guidance and visible gaps.
- Save planning records only in a project-selected location.
- Preview remote changes and obtain the required approval before publishing.
- Do not implement product changes or start CodeWriter without a user request.
- Keep instructions in active voice and use concise, clear terms.

## Verification

Run from the repository root:

```bash
bash components/codespec/tests/test_skill.sh
bash components/codespec/tests/test_install.sh
```
