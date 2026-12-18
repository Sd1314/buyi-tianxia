"""Check the export, report objective build facts; never report this as graphical QA."""
import gzip, hashlib, json, re, sys
from pathlib import Path
p=Path(sys.argv[1])
r=(p/'index.html').read_text()
w=p/'index.wasm'
raw=w.read_bytes() if w.exists() else gzip.decompress((p/'index.wasm.gz').read_bytes())
assert raw[:4]==b'\0asm', 'not a WebAssembly module'
assert (p/'index.pck').read_bytes()[:4]==b'GDPC', 'not a real Godot resource pack'
assert 'DecompressionStream' in r and '$GODOT_' not in r
print('web',p)
for f in sorted(p.iterdir()):
 if f.is_file(): print(f.name, f.stat().st_size, hashlib.sha256(f.read_bytes()).hexdigest())
