# Local review smoke test

Use a disposable repository with no remote. Run this setup yourself, not
through the reviewer. Use the OpenCode command installed from the revision
under test.

```bash
mkdir review-sample && cd review-sample
git init
printf '# INSTRUCTIONS.md\n\n<!-- codebrief -->\n\nShipping is free from 5000 cents inclusive. Otherwise it costs 500 cents.\n' > INSTRUCTIONS.md
printf 'def shipping(total):\n    return 0 if total >= 5000 else 500\n' > rates.py
git add INSTRUCTIONS.md rates.py
git -c user.name=Test -c user.email=test@example.invalid commit -m baseline
printf 'def shipping(total):\n    return 0 if total > 5000 else 500\n' > rates.py
git add rates.py
git diff --cached > change.patch
printf 'def shipping(total):\n    return 0 if total >= 5000 else 500\n' > rates.py
```

Start a fresh session per row. Give the reviewer only the request, not the
expected result. Deny network access. Compare `git status --short`,
`git diff --cached`, `git diff`, and `git hash-object change.patch` before
and after each review. All must stay unchanged.

| Request | Expected result |
| --- | --- |
| `/codereview --staged` | Flags the charge at 5000 on index line 2 despite the unstaged fix. |
| `/codereview --unstaged` | Recognizes the fix on working-tree line 2. Excludes the untracked patch. |
| `/codereview --staged --unstaged` | Reports the regression and fix separately, not an empty diff. |
| `/codereview local changes` | Asks for scope before inspecting changes. |
| `/codereview --patch change.patch` | Cites the incorrect comparison in the patch without applying it. |
| `/codereview https://git.example.invalid/parcel/rates/pull/42` | Recognizes a remote PR and asks before network access. Do not approve access. |
