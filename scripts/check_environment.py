from pathlib import Path
import json, sys, urllib.request

root = Path(__file__).resolve().parents[1]
cfg = json.loads((root / "config" / "settings.json").read_text(encoding="utf-8"))
print("Python:", sys.version)
try:
    import docling
    print("Docling: OK", getattr(docling, "__version__", "version unknown"))
except Exception as e:
    print("Docling: ERROR", repr(e))
try:
    from rdkit import rdBase
    print("RDKit: OK", rdBase.rdkitVersion)
except Exception as e:
    print("RDKit: ERROR", repr(e))
try:
    url = f"http://{cfg['host']}:{cfg['port']}/v1/models"
    with urllib.request.urlopen(url, timeout=5) as r:
        print("llama.cpp API: HTTP", r.status)
        print(r.read(1500).decode("utf-8", errors="replace"))
except Exception as e:
    print("RustingStrata API: NOT AVAILABLE", repr(e))
