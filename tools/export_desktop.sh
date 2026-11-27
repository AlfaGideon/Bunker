#!/usr/bin/env bash
# Build shareable Windows and Linux archives from the current sources.
#
# Requires Godot 4.x with desktop export templates installed
# (Editor -> Manage Export Templates...). Path to the editor can be overridden:
#   GODOT=/path/to/godot bash tools/export_desktop.sh
set -euo pipefail
cd "$(dirname "$0")/.."

GODOT="${GODOT:-godot}"
if ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "Не найден Godot ($GODOT). Укажите путь: GODOT=/путь/к/godot bash tools/export_desktop.sh" >&2
	exit 1
fi

rm -rf builds/windows builds/linux
mkdir -p builds/windows builds/linux
"$GODOT" --headless --path . --export-release "Windows Desktop" builds/windows/Bunker.exe
"$GODOT" --headless --path . --export-release "Linux" builds/linux/Bunker.x86_64
chmod +x builds/linux/Bunker.x86_64

python3 - <<'PY'
import hashlib
import pathlib
import zipfile

builds = pathlib.Path('builds')
for folder, archive in (('windows', 'bunker-windows.zip'), ('linux', 'bunker-linux.zip')):
    source = builds / folder
    files = sorted(path for path in source.iterdir() if path.is_file())
    if not files:
        raise SystemExit(f'{source} пуст: экспорт не удался')
    target = builds / archive
    with zipfile.ZipFile(target, 'w', zipfile.ZIP_DEFLATED) as bundle:
        for item in files:
            bundle.write(item, item.name)
    print(f'{target}: {target.stat().st_size} байт')
    for item in files:
        digest = hashlib.sha256(item.read_bytes()).hexdigest()
        print(f'  {digest}  {item.name}')
PY
