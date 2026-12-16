# OrganicChemReviewer — развёртывание на Windows 10

Комплект: OpenCode Desktop + локальный llama.cpp/Gemma + Python/Docling/RDKit. **n8n не используется.**

## 0. Подготовка
Нужны OpenCode Desktop, `llama-server.exe` из вашей сборки llama.cpp на диске D:, файл модели Gemma 4 12B GGUF и Python 3.11 x64.

Распакуйте архив в `D:\OrganicChemReviewer`. Не распаковывайте внутрь каталога llama.cpp.

## 1. Укажите пути к llama.cpp и модели
Откройте `D:\OrganicChemReviewer\config\settings.json` в Блокноте и измените:
- `llama_server` — полный путь к `llama-server.exe`;
- `model` — полный путь к GGUF-файлу Gemma;
- `mmproj` — полный путь к vision projector, если он у вас есть; пока можно оставить пустым.

В JSON обратные слеши записываются как `\\`. Пример: `D:\\llama.cpp\\build\\bin\\llama-server.exe`.

## 2. Установка Python-зависимостей
Откройте PowerShell:
```powershell
Set-Location D:\OrganicChemReviewer
powershell -ExecutionPolicy Bypass -File .\scripts\install_python.ps1
```
Скрипт создаст `.venv` и установит Docling, RDKit, PyYAML, requests. Установка Docling может быть большой. При первом использовании Docling может скачать локальные модели; после загрузки конвертация выполняется на компьютере.

## 3. Запуск llama.cpp
В PowerShell:
```powershell
Set-Location D:\OrganicChemReviewer
powershell -ExecutionPolicy Bypass -File .\scripts\start_llama.ps1
```
Оставьте это окно открытым. Сервер слушает `127.0.0.1:8080` только на локальном компьютере.

Во втором окне PowerShell проверьте:
```powershell
Invoke-RestMethod http://127.0.0.1:8080/v1/models
```
Если CUDA out of memory — уменьшите `n_gpu_layers` в `config\settings.json` (например, 40, затем 30). Если ваша сборка не распознаёт `--flash-attn` или `--cache-type-k`, удалите соответствующий параметр из `scripts\start_llama.ps1`. Параметры 8192 контекста и 99 GPU layers — стартовые, не гарантия полного размещения в 11 ГБ VRAM.

## 4. Проверка Python
```powershell
Set-Location D:\OrganicChemReviewer
.\.venv\Scripts\Activate.ps1
python .\scripts\check_environment.py
```
Docling, RDKit и локальный API должны определиться.

## 5. Открытие проекта в OpenCode Desktop
1. Запустите OpenCode Desktop из меню «Пуск».
2. Выберите Open Folder / Open Project.
3. Укажите именно `D:\OrganicChemReviewer`.
4. Проектная конфигурация — `opencode.json` в корне; агенты — `.opencode\agents`.
5. Выберите модель `local-gemma/gemma4-12b` (название в интерфейсе: Gemma 4 12B (local)).
6. Если модель не появилась, проверьте API `/v1/models` и перезапустите OpenCode Desktop.

Для первого теста попросите: «Объясни роль AlCl3 в ацилировании Фриделя—Крафтса. Работай только локальной моделью; не используй интернет». Затем попросите перечислить доступных специализированных агентов.

Если OpenCode Desktop не показывает локальную модель, сообщите точную версию OpenCode и скриншот списка моделей. Не подключайте облачных провайдеров для этого теста.

## 6. Обработка тестового PDF/DOCX через Docling
Положите копию тестового файла в `manuscripts\input`. Выполните:
```powershell
Set-Location D:\OrganicChemReviewer
.\.venv\Scripts\Activate.ps1
python .\scripts\ingest_manuscript.py ".\manuscripts\input\test.pdf"
```
Замените `test.pdf` фактическим именем. Результат появится в `workspace\extracted\<имя-файла>\`: `document.md`, `document.json`, `metadata.json`. Исходный файл не меняется.

## 7. Важные ограничения и конфиденциальность
- Это стартовый комплект инфраструктуры, не законченный автоматический рецензент.
- Неопубликованные структуры, реакции, спектры, выходы и методики остаются локально.
- `sanitized.md` не гарантирует обезличивание новых научных результатов.
- Запреты инструментов OpenCode не являются полноценной песочницей Windows.
- Не помещайте рукописи в синхронизируемые облачные папки, если это не соответствует вашим требованиям.
- Не открывайте порт llama.cpp наружу и не меняйте host с `127.0.0.1` на `0.0.0.0`.
- Следующий этап после проверки запуска: извлечение рисунков/спектров, инвентаризация соединений и реакций, затем химические валидаторы и полноценные отчёты.
