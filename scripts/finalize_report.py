# -*- coding: utf-8 -*-
"""Finalize the consolidated review report (Step 9.3/9.4 of review_coordinator.md).

Applies dedup/merge decisions to the §8 issue table, sorts rows by severity,
renumbers 1..N, and validates the whole report. Deterministic; no LLM involved.

Usage:
  python scripts/finalize_report.py PATH [--manifest M.json] [--strip-tags]
                                        [--dry-run] [--check]

  --manifest   JSON with dedup decisions keyed by CURRENT (pre-run) row numbers:
                 {"delete": [int, ...],
                  "merge_replace": {"<old_no>": [section, finding, evidence, action]}}
               Cells in merge_replace replace everything except No. and Severity.
  --strip-tags Remove source tags like *(structure)* / *(reaction)* from cells.
  --dry-run    Print the result and mapping; do not write the file.
  --check      Read-only validation mode (implies dry-run, no manifest applied).
               Exit code 0 = all checks pass, 1 = failures.
"""
import argparse
import json
import re
import sys

SEV_ORDER = {
    "Critical error": 0,
    "Major concern": 1,
    "Minor issue": 2,
    "Question for the authors": 3,
    "Suggestion": 4,
}
EXPECTED_HEADER = "| No. | Severity | Section/compound | Finding | Evidence | Recommended action |"
TAG = re.compile(r"\s*\*\((?:structure|reaction|spectra|experimental|literature)\)\*")


def fail(msgs, m):
    msgs.append(m)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("path")
    ap.add_argument("--manifest")
    ap.add_argument("--strip-tags", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    errors = []

    with open(args.path, encoding="utf-8-sig") as f:
        text = f.read()
    crlf = "\r\n" in text
    lines = text.split("\n")

    # --- locate section 8 block -------------------------------------------
    idx8 = [i for i, l in enumerate(lines) if l.startswith("## 8.")]
    if len(idx8) != 1:
        sys.exit(f"FATAL: expected exactly one '## 8.' heading, found {len(idx8)}")
    i8 = idx8[0]
    nxt = next((i for i in range(i8 + 1, len(lines)) if lines[i].startswith("## ")), len(lines))

    hdr = sep = None
    rows = []  # (line_index, cells)
    others = []  # non-table lines inside the section (kept as-is)
    for i in range(i8 + 1, nxt):
        l = lines[i]
        if l.startswith("| No. |"):
            if hdr is not None:
                fail(errors, "duplicate table header in §8")
            hdr = l
        elif re.match(r"^\|[-\s|]+\|$", l) and hdr is not None and sep is None:
            sep = l
        elif l.startswith("|") and hdr and sep:
            cells = [c.strip() for c in l.strip().strip("|").split("|")]
            rows.append((i, cells))
        else:
            others.append(l)

    if hdr != EXPECTED_HEADER:
        fail(errors, f"§8 header mismatch: {hdr!r}")
    if sep is None:
        fail(errors, "§8 separator row missing")

    def cells_ok(c, where):
        if len(c) != 6:
            fail(errors, f"{where}: expected 6 cells, got {len(c)}")
            return False
        if c[1] not in SEV_ORDER:
            fail(errors, f"{where}: invalid severity {c[1]!r}")
            return False
        return True

    old_nums = []
    for _, c in rows:
        try:
            old_nums.append(int(c[0]))
        except ValueError:
            fail(errors, f"row {c[0]!r}: non-numeric No.")
    if old_nums and old_nums != list(range(1, len(old_nums) + 1)):
        fail(errors, f"pre-run numbering not 1..N contiguous: {old_nums[:5]}...")

    # --- apply manifest ----------------------------------------------------
    manifest = {}
    if args.manifest and not args.check:
        with open(args.manifest, encoding="utf-8-sig") as f:
            manifest = json.load(f)
        known = set(old_nums)
        for n in manifest.get("delete", []):
            if n not in known:
                fail(errors, f"manifest delete: unknown row {n}")
        for n in manifest.get("merge_replace", {}):
            if int(n) not in known:
                fail(errors, f"manifest merge_replace: unknown row {n}")

    delete = set(manifest.get("delete", []))
    repl = {int(k): v for k, v in manifest.get("merge_replace", {}).items()}

    kept = []  # (sev_order, orig_pos, cells, old_no)
    for pos, (_, c) in enumerate(rows):
        n = int(c[0]) if re.match(r"^\d+$", c[0]) else -1
        if n in delete:
            continue
        if n in repl:
            body = repl[n]
            if len(body) != 4:
                fail(errors, f"merge_replace row {n}: need 4 cells, got {len(body)}")
            else:
                c = [c[0], c[1]] + body
        if not cells_ok(c, f"old row {n}"):
            continue
        if args.strip_tags:
            c[2] = TAG.sub("", c[2])
        kept.append((SEV_ORDER[c[1]], pos, c, n))

    kept.sort(key=lambda t: (t[0], t[1]))  # severity, then stable original order
    new_rows, mapping = [], {}
    for k, (_, _, c, old) in enumerate(kept, start=1):
        c = list(c)
        c[0] = str(k)
        mapping[old] = k
        new_rows.append("| " + " | ".join(c) + " |")

    print("old -> new mapping:", {o: n for o, n in sorted(mapping.items()) if o != n})

    # --- splice (NEVER touch the '## 8.' heading itself) -------------------
    if not (args.check or args.dry_run):
        new_section = ["", hdr, sep] + new_rows + others
        lines[i8 + 1:nxt] = new_section
        out = "\n".join(lines)
        if crlf:
            out = out.replace("\n", "\r\n")
        with open(args.path, "w", encoding="utf-8", newline="") as f:
            f.write(out)
        print(f"WROTE {args.path}: {len(new_rows)} rows")
    else:
        for r in new_rows:
            print(r[:120])

    # --- validate ------------------------------------------------------------
    if args.check or args.dry_run:
        final_rows = new_rows if not (args.dry_run and False) else new_rows
    else:
        final_rows = new_rows

    nums = [int(r.split("|")[1]) for r in final_rows]
    if nums != list(range(1, len(final_rows) + 1)):
        fail(errors, f"final numbering not 1..N: {nums}")
    sevs = [r.split("|")[2].strip() for r in final_rows]
    if sevs != sorted(sevs, key=SEV_ORDER.get):
        fail(errors, "rows not sorted by severity")
    if any(TAG.search(r) for r in final_rows):
        fail(errors, "source tags remain in §8 rows (use --strip-tags)")

    # §11 stated counts must match actual §8 severity counts
    m = re.search(r"(\d+)\s+items?:\s*(\d+)\s+critical,\s*(\d+)\s+major,\s*(\d+)\s+minor,\s*"
                  r"(\d+)\s+questions?,\s*(\d+)\s+suggestions?", text, re.I)
    if not m:
        fail(errors, "§11 count sentence missing; expected format "
                     "'N items: a critical, b major, c minor, d questions, e suggestions'")
    else:
        actual = tuple([len(final_rows)] + [sevs.count(s) for s in
                       ("Critical error", "Major concern", "Minor issue",
                        "Question for the authors", "Suggestion")])
        stated = tuple(int(g) for g in m.groups())
        if stated != actual:
            fail(errors, f"§11 counts {stated} != actual §8 counts {actual}")

    # whole-file checks
    if not args.check and not args.dry_run:
        with open(args.path, encoding="utf-8") as f:
            text = f.read()
    heads = [int(m.group(1)) for m in re.finditer(r"^## (\d+)\.", text, re.M)]
    if heads != list(range(1, 12)):
        fail(errors, f"section headers not 1..11 unique: {heads}")
    if "*(placeholder)*" in text or "*(draft" in text:
        fail(errors, "placeholder/draft markers remain")
    refs = [(int(m.group(1)), text[max(0, m.start() - 60):m.end() + 20].splitlines()[-1][:80])
            for m in re.finditer(r"§8 issue[s]? (\d+)", text)]
    for n, ctx in refs:
        if not (1 <= n <= len(final_rows)):
            fail(errors, f"§8 issue {n} out of range 1..{len(final_rows)}: {ctx!r}")
    print(f"issue refs found: {len(refs)} (all in range)" if not any('out of range' in e for e in errors)
          else "OUT-OF-RANGE refs present")

    if errors:
        print("\nVALIDATION FAILED:")
        for e in errors:
            print(" -", e)
        sys.exit(1)
    print("ALL CHECKS PASSED")



if __name__ == "__main__":
    main()