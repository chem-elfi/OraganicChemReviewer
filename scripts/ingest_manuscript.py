from pathlib import Path
import argparse, json, hashlib, re
from datetime import datetime, timezone
from docling.document_converter import DocumentConverter

ROOT = Path(__file__).resolve().parents[1]


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def clean_margin_line_numbers(md: str) -> tuple[str, int]:
    """Удаляет только вертикальные блоки нумерации строк на полях рукописи (минимум 5 чисел подряд с шагом 1..2)."""
    lines = md.splitlines()
    n = len(lines)
    to_remove = set()

    i = 0
    while i < n:
        s = lines[i].strip()
        if re.fullmatch(r"\d{1,3}", s):
            run_indices = [i]
            prev_val = int(s)
            j = i + 1
            while j < n:
                sj = lines[j].strip()
                if sj == "":
                    j += 1
                    continue
                if re.fullmatch(r"\d{1,3}", sj):
                    val = int(sj)
                    if 1 <= (val - prev_val) <= 2:
                        run_indices.append(j)
                        prev_val = val
                        j += 1
                        continue
                break

            if len(run_indices) >= 5:
                to_remove.update(run_indices)
                i = j
                continue
        i += 1

    cleaned_lines = [line for idx, line in enumerate(lines) if idx not in to_remove]
    cleaned_md = re.sub(r"\n{3,}", "\n\n", "\n".join(cleaned_lines))
    return cleaned_md, len(to_remove)



def analyze_markdown_structure(md: str) -> dict:
    lines = md.splitlines()
    total_lines = len(lines)
    headings = []
    exp_start = None
    ref_start = None
    conc_start = None

    top_level_pattern = re.compile(
        r"^(\d+\.?\s*)?(abstract|introduction|results(?:\s+and\s+discussion)?|discussion|experimental(?:\s+section)?|methods?|conclusions?|acknowledgements?|references|bibliography|supporting\s+information)$",
        re.IGNORECASE,
    )

    for idx, line in enumerate(lines, start=1):
        stripped = line.strip()
        if not stripped:
            continue

        m_hash = re.match(r"^(#{1,4})\s+(.+)$", stripped)
        m_bold = re.match(r"^\*\*([^*]{2,80})\*\*\.?$", stripped)

        title = None
        level = 3
        if m_hash:
            level = len(m_hash.group(1))
            title = m_hash.group(2).strip().rstrip(".")
        elif m_bold:
            candidate = m_bold.group(1).strip().rstrip(".")
            if len(candidate.split()) <= 8 and not candidate.endswith((",", ";", ":")):
                title = candidate
                level = 2 if top_level_pattern.match(candidate) else 3

        if title:
            headings.append({"line": idx, "level": level, "title": title})
            low = title.lower()
            if exp_start is None and re.search(r"\bexperimental\b", low):
                exp_start = idx
            elif ref_start is None and re.search(r"\b(references|bibliography)\b", low):
                ref_start = idx
            elif conc_start is None and re.search(r"\bconclusions?\b", low):
                conc_start = idx

    body_end = (ref_start - 1) if ref_start else total_lines

    def next_heading_after(start_line: int | None, fallback_end: int) -> int | None:
        if start_line is None:
            return None
        for h in headings:
            if h["line"] > start_line and h["level"] <= 2:
                return h["line"] - 1
        return fallback_end

    exp_end = next_heading_after(exp_start, body_end)
    conc_end = next_heading_after(conc_start, body_end)

    ref_count = 0
    if ref_start is not None:
        for line in lines[ref_start:total_lines]:
            if re.match(r"^\s*(\[\d+\]|\(\d+\)|\d+\.)\s+\S", line):
                ref_count += 1

    image_placeholders = sum(
        1 for line in lines if re.match(r"^\s*(<!--\s*image\s*-->|image)\s*$", line, re.IGNORECASE)
    )
    table_separators = sum(1 for line in lines if re.match(r"^\s*\|[\s:-]+\|\s*$", line))

    return {
        "total_lines": total_lines,
        "sections": {
            "main_text": [1, body_end],
            "experimental": [exp_start, exp_end] if exp_start else None,
            "conclusions": [conc_start, conc_end] if conc_start else None,
            "references": [ref_start, total_lines] if ref_start else None,
        },
        "counts": {
            "references_entries": ref_count,
            "image_placeholders": image_placeholders,
            "markdown_tables": table_separators,
        },
        "headings": headings,
    }


def main():
    p = argparse.ArgumentParser(description="Локальная конвертация PDF/DOCX через Docling")
    p.add_argument("file", help="Путь к исходному PDF или DOCX")
    a = p.parse_args()
    src = Path(a.file).expanduser().resolve()
    if not src.is_file():
        raise FileNotFoundError(src)

    out = ROOT / "workspace" / "extracted" / src.stem
    out.mkdir(parents=True, exist_ok=True)
    print("Конвертация:", src)

    result = DocumentConverter().convert(str(src))
    doc = result.document
    raw_md = doc.export_to_markdown()
    md, removed_line_nums = clean_margin_line_numbers(raw_md)
    (out / "document.md").write_text(md, encoding="utf-8")

    if hasattr(doc, "export_to_dict"):
        data = doc.export_to_dict()
    else:
        data = doc.model_dump(mode="json")
    (out / "document.json").write_text(
        json.dumps(data, ensure_ascii=False, indent=2, default=str), encoding="utf-8"
    )

    structure_info = analyze_markdown_structure(md)
    structure_info["counts"]["removed_margin_line_numbers"] = removed_line_nums

    meta = {
        "source_file": str(src),
        "source_sha256": sha256(src),
        "processed_utc": datetime.now(timezone.utc).isoformat(),
        "markdown_characters": len(md),
        "status": str(getattr(result, "status", "unknown")),
        "note": "Распознавание химических структур и схем требует отдельной проверки.",
        **structure_info,
    }
    (out / "metadata.json").write_text(
        json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    print(f"Готово: {out} (удалено номеров строк полей: {removed_line_nums})")


if __name__ == "__main__":
    main()
