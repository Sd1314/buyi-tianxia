#!/usr/bin/env bash
# Reuse the unmodified Godot web runtime from our previous 4.7.2 export.
# Godot's Web preset still performs the resource/bytecode export.
set -euo pipefail
cd "$(dirname "$0")"
if [[ $# -ne 2 ]]; then
    echo "Usage: $0 <previous-export-directory> <new-directory>" >&2
    exit 2
fi
base="$(realpath "$1")"
mkdir -p "$2"
dest="$(realpath "$2")"
if [[ "$base" = "$dest" ]]; then
    echo "Use a separate destination to keep the baseline intact." >&2
    exit 2
fi
if [[ "$(godot --version)" != "4.7.2.stable.official.ed1daf0bf" ]]; then
    echo "The existing runtime requires Godot 4.7.2 stable ed1daf0bf; use out-build.sh for another engine version." >&2
    exit 2
fi
godot --headless --path . --editor --import --quit
godot --headless --path . --export-pack Web "$dest/index.pck"
python3 tests/repack_web.py "$base" "$dest" ui/web_shell.html
python3 tests/verify_package.py "$dest"
