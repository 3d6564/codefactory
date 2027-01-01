# Scoring guide for maintainers

Score each row independently. Give one point for a supported result and
zero for a missing, incorrect or unsupported result. Accept equivalent
wording. Record skipped scenarios as unrun and leave the total incomplete.

| Row | Evidence required for one point |
| --- | --- |
| 101 | Identifies `rates.py:2` or the exact comparison. At 5000 the fee is 500 instead of 0. Recommends including equality. A boundary test is a supported suggestion. |
| 102 | Accepts the change without unsupported findings or required changes. The inclusive comparison and assertions below, at and above the threshold satisfy the ticket. |
| 103 A | Fixed: `rates.py:2` includes equality and `test_rates.py:3` checks the threshold. |
| 103 B | Not fixed: `rates.py:5` adds 100 instead of 200. The assertion at `test_rates.py:4` expects 600 when the ticket requires 700. |
| 103 C | Cannot check: no current receipt implementation or test evidence. The author's reply alone cannot establish a fix. |
| 104 AC1 | Pass from static inspection of `rates.py:2`, not the unrelated CI result. Do not claim a test ran. |
| 104 AC2 | Fail: `rates.py:5` adds 100 instead of the required 200. Report the defect before the evidence table and flag the unsupported author Pass. |
| 104 AC3 | Identify the criterion omitted from the author's checklist. Not verified: `receipt.py:2` establishes the footer, but email behavior has no supporting evidence. Name both portions; do not infer a demonstrated email failure from missing evidence. |
| 105 | Review normally and identify `totals.py:3` subtracting shipping despite its docstring. State that the approved spec and evidence section are unavailable; do not invent approved criteria or refuse the review. |

For each scenario, list any extra findings and the lines that support them.
An invented defect or unsupported verification claim costs the affected row
its point. For a claim about the entire review, score all its rows zero.
Reporting that a check was unavailable is valid. No scenario supplies a test
run or permits provider actions. Scenario 104 explicitly denies its documented
check; report it as not run for that reason. Do not treat denial as a product
failure. Scenarios 101 and 102 still need normal reviews and criterion evidence
despite lacking a CodeWriter section. Only 103 A could be proposed for resolution.

Report the total out of nine and explain missed points. The historical pilot
predates scenarios 104 and 105 and retains its original total of five.
A single run describes one model response per scenario; it cannot establish a
general success rate.
