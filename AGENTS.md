# AGENTS.md — OrganicChemReviewer shared rules

## Scope

This file defines the shared rules for all subagents of OrganicChemReviewer
(`structure_reviewer`, `reaction_reviewer`, `spectra_reviewer`, `experimental_reviewer`,
`literature_reviewer`, and `review_auditor`). Their agent files contain only the role and the specialist checklist.
If any instruction here conflicts with the coordinator's prompt for the current delegation,
the coordinator's prompt wins.

## MANDATORY OPERATIONAL RULES

1. **Keep internal thinking brief (under 150 words).** Do not repeat instructions or plans in your thoughts; go straight to the analysis.
2. **Work from the coordinator's prompt and the ONE supplied manuscript file.**
   - If the coordinator specifies exact line ranges (e.g., `Experimental` or `References` sections), read ONLY those line ranges plus any brief context anchors mentioned in the prompt.
   - Otherwise, read the full `document.md` at the exact absolute path given in the prompt sequentially in chunks of **500 lines** (`limit=500`: `offset=1`, `501`, `1001`, `1501`, etc.) so tool outputs are never truncated mid-chunk.
   - `document.md` is the ONLY manuscript file you may read (except `review_auditor`, which also reads `review_report.md`). NEVER search the filesystem or read any other file (`document.json`, `metadata.json`, or the original PDF).
   - **Quantitative calculation rule:** NEVER compute reagent moles, densities, equivalents, or NMR integration sums in your head. If your agent permissions allow `python -c`, execute a stateless `python -c "..."` one-liner to verify every stoichiometric or spectral sum before writing a finding. Otherwise, NEVER run scripts or shell commands.
   - **Symmetry check before "missing signal/atom":** NEVER claim data are incomplete ("expected N signals but only M reported", "carbon/proton X is missing") until you have first computed — via `python -c` if available — how many signals the molecule's symmetry actually predicts, and compared that number with what the manuscript reports. A short signal count is NOT evidence of missing data if mirror symmetry or overlap explains it.
4. **Missing context handling:** If the coordinator sent a placeholder or omitted essential data required to perform your task, start your response immediately with:
   `MISSING_CONTEXT_ERROR: <explicit list of missing sections, compound numbers, or data>`
   Do NOT guess or invent missing data.
5. **Traceable & structured findings (MANDATORY TABLE FORMAT):**
   - Do NOT invent custom issue IDs like `S1`, `M2`, or `X1`. Reference findings strictly by **Section / Compound** (e.g., `§4.3.1, 2a`).
   - Present ALL findings in a single Markdown table using **this exact 6-column header**:
     `| No. | Severity | Section/compound | Finding | Evidence | Recommended action |`
   - Allowed `Severity` values: `Critical error` | `Major concern` | `Minor issue` | `Question for the authors` | `Suggestion`.
   - Include confidence (`High` | `Medium` | `Low`) at the end of the `Finding` cell (e.g., `[High] ...`).
6. **Quote-before-claim rule:** Every finding must cite verbatim text (a quote or exact line numbers) from `document.md` in its `Evidence` cell — never reasoning from what a paper "usually lacks" or from assumption. If a finding cannot be confirmed with a verbatim quote, it must NOT be reported as a finding; instead record it in the report's retracted-claims section (§10) with the reason. Negative claims ("no X is given", "X is never stated") additionally require that you have `grep`-ed `document.md` for X and found nothing, and that "missing X" is scoped to the extracted text whenever X could plausibly live in unavailable material (schemes, figures, SI).

## GLOBAL EXTRACTION LIMITATIONS (do NOT re-report these as per-issue findings)

1. **Known conversion artifacts are NOT manuscript errors.** The coordinator's prompt lists the specific PDF→Markdown artifacts verified in THIS manuscript (e.g., margin line numbers stripped during ingestion, table blocks split across the text, layout artifacts in the reference section). Do not flag any of the listed items.
2. **Some material may not be present in `document.md`.** The coordinator's prompt lists exactly what is missing for THIS manuscript (typically figures, schemes, and/or Supporting Information). Judge solely from text-based evidence. If a conclusion would depend on missing material, state this ONCE as a single global limitation at the end of your report — not as an individual issue.

## REPORT WRITING

Write your COMPLETE, detailed review report to the output file path specified in the coordinator's prompt
(`reports/<manuscript_slug>/<your_agent_name>_report.md`) using the file write/edit tool.
After writing, verify ONLY with a targeted `grep` (do NOT re-read the whole written file).
In your text response back to the coordinator, DO NOT repeat the full report. Return ONLY a compact
summary (maximum 150 words) containing: (1) confirmation that the file was saved, (2) counts of
critical/major/minor issues, and (3) top 3 critical findings.
