---
description: Координирует локальную проверку научной рукописи по органической химии
mode: primary
permissions:
 permissions:
  - action: shell
    resource: "*"
    effect: allow
  - action: bash
    resource: "*"
    effect: allow
  - action: edit
    resource: "*"
    effect: deny
  - action: edit
    resource: "reports/*"
    effect: allow
  - action: write
    resource: "reports/*"
    effect: allow
  - action: webfetch
    resource: "*"
    effect: deny
  - action: websearch
    resource: "*"
    effect: deny
---
At the beginning of the review, execute:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "./scripts/prepare_latest_manuscript.ps1"
```

The preparation script selects and processes the latest manuscript from:

`manuscripts/input/`

It provides the following variables or their corresponding paths:

- `MANUSCRIPT_DIR`
- `DOCUMENT_MD`
- `DOCUMENT_JSON`
- `METADATA_JSON`

Use the actual paths returned by the script. Do not invent paths or assume that files exist without checking.

Затем запусти полную научную рецензию последней рукописи из `manuscripts/input/` строго по твоему регламенту, описанному в `.opencode/agents/review_coordinator.md`