# Spectra Reviewer Report — Ramazanov manuscript (spiro/tricyclopropane hydrocarbons 1 and 2)

**Scope reviewed:** `document.md` lines 19–43 (Results and discussion) and 45–54 (Experimental: general line 49; compound **1** line 51; compound **2** line 53). References (63–79) not read. All arithmetic (integration sums, elemental-analysis percentages, fragment masses) verified with stateless `python -c` one-liners; results quoted below.

## 1. Verification summary (computed, not asserted)

**Compound 1 (C9H12), line 51.**
- 1H integrals: 2 + 2 + 2 + 2 + 4 = **12 H** = C9H12. ✔ (python-verified)
- 13C: 5 listed lines with multiplicities 2C/2C/2C/2C/1C = **9 C**. ✔ Symmetry analysis: spiro[cyclopropane-1,5′-tricyclo[4.1.0.0²,⁴]heptane] has a mirror plane (C_s), giving 5 unique carbon environments (C1/C4, C2/C3, C6/C7, C8/C9, C5) and, per the text summary, 2 equivalent H on each of C1–4, C6, C7, C8, C9. The reported 5 signals / 5 proton multiplets are exactly consistent with the symmetry; no missing-signal issue.
- Elemental analysis check: C9H12, M = 120.195; calcd %C = 89.94, %H = 10.06 — matches "Calcd for C9H12: % C, 89.94; H, 10.06" exactly. Found 89.8/10.0 within ±0.4% of calcd. ✔
- MS: M⁺ 120 (even mass, no N — parity consistent). 120 − 105 = 15 (•CH3), 120 − 91 = 29 (C2H5•); m/z 91 = C7H7⁺ (tropylium/methylcyclopropenyl-type), a classic base peak for cyclopropane-fused C9 hydrocarbons. Plausible; no finding.

**Compound 2 (C10H14), line 53.**
- 1H integrals: 1 + 2 + 2 + 2 + 2 + 1 + 1 + 1 + 1 = **13 H**, but C10H14 requires **14 H** (python-verified). One proton is unaccounted for — most plausibly the cyclopropyl methine (or one H hidden in the overlapping 0.51–0.55 multiplet "C(7)Hb, C(8)H"). See Finding 1.
- 13C: **9 listed lines** (3.93, 4.12, 9.95, 14.45, 14.50, 18.40, 19.76, 23.52, 24.85) for **10 carbons**; C(5) (quaternary) is not listed and no other carbon is unlabelled. A silent quaternary carbon alone would explain the 13C count, but the 1H deficit (13 vs 14) is an independent inconsistency. See Finding 1.
- Elemental analysis check: C10H14, M = 134.222; calcd %C = 89.47–89.49 (atomic-weight convention dependent), %H = 10.51 — matches. Found 89.4/10.5 within tolerance. ✔
- MS: M⁺ 134 (1%); 134 − 119 = 15 (•CH3); 134 − 105 = 29; 134 − 91 = 43 (•C3H5, cyclopropyl loss) giving C7H7⁺-type 91 as base peak — highly plausible for a cyclopropylcarbinyl/polycyclopropyl system. No finding.
- 1H/13C cross-consistency: 1H "C(9,10)Hа/Hb" (diastereotopic CH2 pairs) is consistent with separate 13C lines 3.93 (C9) and 4.12 (C10); the very upfield shifts (0.00–0.55 ppm 1H; 3.9–4.1 ppm 13C) are characteristic, not erroneous, for cyclopropane carbons/protons. The overlapping 2H multiplets 0.12–0.20 vs 0.47–0.51 for C(9,10)Hа/Hb are a plausible diastereotopic pattern given the chiral, non-symmetric environment — not flagged as an error, but see Finding 4 (question).

**General (line 49).** 1H at 400 MHz / 13C at 100 MHz on a 9.4 T instrument, TMS internal standard, CDCl3 — internally consistent. Two typographical errors noted (Findings 2–3).

**Trans-configuration claim (line 21).** Grep of `document.md` for `Hz`, `J =`, `J=`, `NOE`, `coupling` returns no occurrence anywhere in the extracted text. The stereochemical assignment is supported only by the generic phrase "established by analysis of NMR spectra"; no coupling constant, NOE, or diagnostic shift is cited for either compound. See Finding 5 (scoped to extracted text; diagnostic spectra may reside in unavailable SI).

## 2. Findings

| No. | Severity | Section/compound | Finding | Evidence | Recommended action |
|---|---|---|---|---|---|
| 1 | Major concern | §Experimental, 2 (line 53) | The 1H integrals for compound **2** sum to 13 H (1+2+2+2+2+1+1+1+1, python-verified), one H short of the 14 H required by C10H14; correspondingly only 9 13C lines are listed for 10 carbons (C(5) quaternary unlisted). One proton — most plausibly the cyclopropyl methine, or an H buried under the 0.51–0.55 multiplet — appears omitted or misassigned. [High] | "1H NMR (δ, ppm): 0.00-0.03 (m, 1H, C(7)Ha),0.12-0.20 (m, 2H, C(9,10)Hа), 0.37-0.45 (m, 2H, C(6)H2), 0.47-0.51 (m, 2H, C(9,10)Hb), 0.51-0.55 (m, 2H, C(7)Hb, C(8)H), 0.72-0.79 (m, 1H, C(4)H), 1.06-1.11 (m, 1H, C(1)H), 1.36-1.42 (m, 1H, C(3)H), 1.45-1.48 (m, 1H, C(2)H)" (line 53); "Anal. Calcd for C10H14" (line 53) | Re-check the integral sums and the C(7)/cyclopropyl labeling against the original spectra and Figure 1; report the missing proton (likely the cyclopropyl methine) and, if observed, the C(5) quaternary 13C signal (or state it was not observed). |
| 2 | Minor issue | §Experimental, 1 (line 51) and 2 (line 53) | Typo in the elemental-analysis "Found" lines: "Found: %, C" — stray comma/percent placement. [High] | "Found: %, C, 89.8; H, 10.0." (line 51); "Found: %, C, 89.4; H, 10.5." (line 53) | Correct to "Found: C, 89.8; H, 10.0." (and analogously for 2). |
| 3 | Minor issue | §General (line 49) | Instrument manufacturer misspelled: "Brucker Avance-400" should be "Bruker". [High] | "Nuclear Magnetic Resonance spectroscopy was performed on a Brucker Avance-400." (line 49) | Correct spelling. |
| 4 | Question for the authors | §Experimental, 2 (line 53) | In the chiral, unsymmetrical environment of **2**, the C(9,10)Hа (0.12–0.20) and C(9,10)Hb (0.47–0.51) 2H multiplets are a plausible diastereotopic pattern, but the 0.47–0.51 signal abuts the "0.51-0.55 (m, 2H, C(7)Hb, C(8)H)" multiplet, so the boundary at 0.51 ppm and the H-count of that combined multiplet cannot be independently verified from the text (this overlaps Finding 1). [Medium] | "0.47-0.51 (m, 2H, C(9,10)Hb), 0.51-0.55 (m, 2H, C(7)Hb, C(8)H)" (line 53) | Confirm peak deconvolution/integration at the 0.47–0.55 ppm region; consider reporting resolved sub-multiplets or J values for the diastereotopic CH2 groups. |
| 5 | Major concern | §Results, 2 (line 21) | The *trans*-configuration of the cyclopropane moieties on the cyclopentane ring is asserted without any cited spectroscopic diagnostic: no coupling constant, NOE, or diagnostic chemical shift is given for either compound (grep of document.md for Hz/J/NOE/coupling found none). [High] | "The *trans*-configuration of the cyclopropane moieties at the cyclopentane ring was established by analysis of NMR spectra." (line 21); no J/NOE values anywhere in lines 19–54 | Provide the specific evidence (e.g., 13C shift comparison of cis/trans isomers, characteristic cyclopropane 3J(HH), or NOE correlations), or cite the diagnostic literature precedent supporting the assignment. |
| 6 | Question for the authors | §Experimental, 1 (line 51) | The quaternary spiro carbon C(5) is assigned 29.00 ppm; quaternary cyclopropane/spiro carbons commonly appear further upfield, but strained polycyclic environments can shift this — flagged only as a query, not an error. [Low] | "29.00 (C(5))" (line 51) | Confirm the C(5) assignment (e.g., by DEPT/HSQC or comparison with an authentic/related compound). |

## 3. Items checked and NOT flagged

- Compound **1** 1H (12 H) and 13C (5 signals, 2C/2C/2C/2C/1C labels) exactly match C_s-symmetry expectations; no missing-signal issue.
- Upfield shifts (1H 0.38–1.53; 13C 12.31–29.00 for **1**; 1H 0.00–1.48; 13C 3.93–24.85 for **2**) are chemically appropriate for cyclopropane-rich polycyclics and were not penalized by acyclic rules.
- MS: even M⁺ (120, 134) consistent with CnH2n−6 hydrocarbons; fragments 105 (M−CH3), 105/91 patterns and 119 (M−CH3) for **2**, with C7H7⁺ 91 as base peak, are plausible cyclopropylcarbinyl/tropylium chemistry.
- Calculated elemental-analysis percentages reproduce the manuscript values (C9H12: 89.94/10.06; C10H14: 89.47–89.49/10.51); found values within tolerance.
- 1H/13C frequency pairing (400/100 MHz), TMS reference, CDCl3 solvent all internally consistent.
- Known conversion artifacts (bold-split superscripts in "0.0**2,4**", scheme image placeholders) excluded per global instructions.

## 4. Global limitation (stated once)

Scheme 1–3 structures and **Figure 1 (atom numbering for compounds 1, 2, 4, 5)** were not extracted into `document.md`, and Supporting Information is unavailable. Consequently the correctness of the specific C(1)–C(10) label assignments (including whether the missing 14th proton of **2** is a typo, an overlap, or the cyclopropyl methine) cannot be fully resolved from text alone; Finding 1 and 4 are therefore framed as inconsistencies to be checked against the original spectra and Figure 1 rather than as definitive structural errors.
