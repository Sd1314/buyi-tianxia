#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
dest="${1:-out/web}"
mkdir -p "$dest"
godot --headless --path . --editor --import --quit
godot --headless --path . --export-release Web "$dest/index.html"
python3 - "$dest" <<'PY'
import gzip, pathlib, sys
p=pathlib.Path(sys.argv[1]); raw=p/'index.wasm'; html=p/'index.html'
if raw.stat().st_size >= 20*1024*1024:
    data=raw.read_bytes(); (p/'index.wasm.gz').write_bytes(gzip.compress(data,compresslevel=6,mtime=0))
    raw.unlink()
    html.write_text(html.read_text().replace('$GODOT_COMPRESSED','true'))
else: html.write_text(html.read_text().replace('$GODOT_COMPRESSED','false'))
PY
