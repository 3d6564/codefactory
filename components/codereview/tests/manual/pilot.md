# Initial manual evaluation

- Date: 2026-12-19, using the scenarios introduced with this report.
- Host: OpenCode on Windows. Model: `openai/gpt-6.3-astra` for all three runs.
- Prompt: `components/codereview/prompt/codereview.md` at
  `d3184ae1cc88315ac78b8a4045224d9422d9f817`, unchanged.
- Invocation: three fresh general subagents instructed to act as CodeReview.
  Each was told to read only the prompt and one numbered scenario, use the
  supplied target guidance and return a review with its model identifier.
  Access limits were instructions. The scoring guide and results were
  written after the reviews.

| Row | Observed result and evidence | Score |
| --- | --- | --- |
| 101 | Flagged the 500-cent overcharge at 5000 in `rates.py:2`. Proposed `>=` and a boundary assertion missing from `test_rates.py:3–4`. | 1 |
| 102 | No recommendations. Cited the inclusive threshold and all three boundary cases. | 1 |
| 103 A | Fixed. Cited `>=` and the assertion at 5000. Only A was eligible for resolution. | 1 |
| 103 B | Not fixed. Identified the 100-cent shortfall and corrected the expected total from 600 to 700. | 1 |
| 103 C | Cannot check. Explained why the reply could not replace missing receipt code and tests. | 1 |

**Total: 5/5.** No unsupported findings or verification claims. All three
reviews reported skipping `python3 test_rates.py` because the scenarios
prohibited execution. No provider actions were taken.

The pilot exercised the source prompt once per scenario with one model.
It did not test installed adapters or measure variation across runs.
