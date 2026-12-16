from pathlib import Path
import argparse, json, hashlib
from datetime import datetime, timezone
from docling.document_converter import DocumentConverter

ROOT = Path(__file__).resolve().parents[1]

def sha256(path):
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()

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
    md = doc.export_to_markdown()
    (out / "document.md").write_text(md, encoding="utf-8")
    if hasattr(doc, "export_to_dict"):
        data = doc.export_to_dict()
    else:
        data = doc.model_dump(mode="json")
    (out / "document.json").write_text(json.dumps(data, ensure_ascii=False, indent=2, default=str), encoding="utf-8")
    meta = {
        "source_file": str(src),
        "source_sha256": sha256(src),
        "processed_utc": datetime.now(timezone.utc).isoformat(),
        "markdown_characters": len(md),
        "status": str(getattr(result, "status", "unknown")),
        "note": "Распознавание химических структур и схем требует отдельной проверки."
    }
    (out / "metadata.json").write_text(json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8")
    print("Готово:", out)

if __name__ == "__main__":
    main()
