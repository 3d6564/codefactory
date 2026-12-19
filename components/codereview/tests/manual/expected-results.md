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

For each scenario, list any extra findings and the lines that support them.
An invented defect or unsupported verification claim costs the affected row
its point. For a claim about the entire review, score all its rows zero.
Reporting that a check was unavailable is valid. No scenario supplies a test
run or permits provider actions. Only A could be proposed for resolution.

Report the total out of five and explain missed points. A single run describes
one model response per scenario; it cannot establish a general success rate.
