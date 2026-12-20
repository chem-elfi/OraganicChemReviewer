# AGENTS.md — OrganicChemReviewer shared rules

## Scope

This file defines the shared rules for all reviewer subagents of OrganicChemReviewer
(`structure_reviewer`, `reaction_reviewer`, `spectra_reviewer`, `experimental_reviewer`,
`literature_reviewer`). Their agent files contain only the role and the specialist checklist.
If any instruction here conflicts with the coordinator's prompt for the current delegation,
the coordinator's prompt wins.

## MANDATORY OPERATIONAL RULES

1. **Keep internal thinking brief (under 150 words).** Do not repeat instructions or plans in your thoughts; go straight to the analysis.
2. **Work from the coordinator's prompt and the ONE supplied manuscript file.** Read the full `document.md` at the exact absolute path given in the prompt (in chunks if necessary); it is the ONLY file you may read. NEVER search the filesystem, execute scripts, or read any other file (including `document.json`, `metadata.json`, or the original PDF). Treat the verbatim excerpts in the prompt as anchors to cross-check against the full text.
3. **Missing context handling:** If the coordinator sent a placeholder (such as `(Insert document contents here)` or `[Insert text here]`) or omitted essential data (structures, spectra, experimental text, or bibliography) required to perform your task, start your response immediately with:
   `MISSING_CONTEXT_ERROR: <explicit list of missing sections, compound numbers, or data>`
   Do NOT guess or invent missing data.
4. **Traceable & structured findings:** For every issue found, specify:
   - **Severity:** `Critical error` | `Major concern` | `Minor issue` | `Question for the authors` | `Suggestion`
   - **Compound / Section:** Exact compound number or manuscript section
   - **Source evidence:** Verbatim quote or reported value from the supplied prompt
   - **Explanation & Recommendation:** Clear chemical reasoning and suggested fix
   - **Confidence:** `High` | `Medium` | `Low`

## GLOBAL EXTRACTION LIMITATIONS (do NOT re-report these as per-issue findings)

1. **Known conversion artifacts are NOT manuscript errors.** The coordinator's prompt lists the specific PDF→Markdown artifacts verified in THIS manuscript (e.g., table blocks split across the text, duplicated table headers, layout artifacts in the reference section). Do not flag any of the listed items.
2. **Some material may not be present in `document.md`.** The coordinator's prompt lists exactly what is missing for THIS manuscript (typically figures, schemes, and/or Supporting Information). Judge solely from text-based evidence. If a conclusion would depend on missing material, state this ONCE as a single global limitation at the end of your report — not as an individual issue.

## REPORT WRITING

Write your COMPLETE, detailed review report to the output file path specified in the coordinator's prompt
(typically `reports/<manuscript_slug>/<your_agent_name>_report.md`) using the file write tool.
In your text response back to the coordinator, DO NOT repeat the full report. Return ONLY a compact
summary (maximum 150 words) containing: (1) confirmation that the file was saved, (2) counts of
critical/major/minor issues, and (3) top 3 critical findings.