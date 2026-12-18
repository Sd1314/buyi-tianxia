"""Bind a fresh Godot Web PCK to the exact previously exported engine files."""
import gzip
import hashlib
import json
import re
import shutil
import sys
from pathlib import Path

base, dest, shell = map(Path, sys.argv[1:])
pack = dest / "index.pck"
assert pack.read_bytes()[:4] == b"GDPC", "Not a Godot resource pack"
old_html = (base / "index.html").read_text()
match = re.search(r"^const config=(\{.*\});$", old_html, re.M)
assert match, "A matching Godot web shell is required"
config = json.loads(match[1])
assert config["executable"] == "index" and not config["gdextensionLibs"]
assert config["fileSizes"]["index.pck"] == (base / "index.pck").stat().st_size
module = gzip.decompress((base / "index.wasm.gz").read_bytes())
assert module[:4] == b"\0asm" and len(module) == config["fileSizes"]["index.wasm"]
config["fileSizes"]["index.pck"] = pack.stat().st_size
for filename in (
    "index.wasm.gz", "index.js", "index.png", "index.audio.position.worklet.js",
    "index.audio.worklet.js", "Godot-COPYRIGHT.txt", "Godot-LICENSE.txt", "Font-OFL.txt",
):
    shutil.copyfile(base / filename, dest / filename)
out = shell.read_text()
build = hashlib.sha256(pack.read_bytes()).hexdigest()[:16]
for placeholder, replacement in {
    "$GODOT_CONFIG": json.dumps(config, ensure_ascii=False, separators=(",", ":")),
    "$GODOT_COMPRESSED": "true",
    "$GODOT_URL": "index.js",
    "$GODOT_HEAD_INCLUDE": "",
}.items():
    out = out.replace(placeholder, replacement)
out = out.replace('name="buyi-build" content="local"', f'name="buyi-build" content="{build}"')
assert "$GODOT_" not in out and build in out
(dest / "index.html").write_text(out)
