## Summary

Describe the change and why it is needed.

## Acceptance evidence

Use the approved issue or spec. Keep each criterion's ID or original wording
and list every criterion once. Use Pass only for evidence that demonstrates
the whole criterion, Fail for a demonstrated failure, or Not verified for
insufficient evidence or a skipped or unavailable check. For partial evidence
without a demonstrated failure, name the covered portion and remaining gap.

| Criterion | Status | Evidence or reason |
| --- | --- | --- |

Give an exact command and result, a test name and run link, or an authorized
manual check. Reuse a check only when it directly demonstrates each behavior;
a green unrelated check never establishes Pass. If no approved criteria are
available, replace the table with "No approved acceptance criteria are available."
Keep the check summary below in either case.

## Validation

- [ ] `bash tests/test_install.sh`
- [ ] `bash components/codebrief/tests/test_install.sh`
- [ ] `bash components/codereview/tests/test_install.sh`
- [ ] Additional validation is listed below, or is not required.

## Review Notes

List risks, host-specific install paths, and anything left out of scope.

- [ ] The change stays within the intended concern.
- [ ] Setup, command, or adapter changes have documentation.
- [ ] No credentials or local configuration are included.
