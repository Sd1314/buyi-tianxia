"""Rebuild the Simplified Chinese game UI subset from an installed OFL Noto Sans CJK collection.
Usage: python3 art/fonts/build_font.py /path/NotoSansCJK-Regular.ttc
"""
from pathlib import Path
from fontTools import subset
from fontTools.ttLib import TTFont
import sys
dest = Path(__file__).resolve().parent / "ui.otf"
font = TTFont(sys.argv[1], fontNumber=2)
chars = {c for i in range(0xa1,0xf8) for j in range(0xa1,0xff) for c in bytes([i,j]).decode("gb2312",errors="ignore")}
for text_file in dest.parents[2].rglob("*"):
    if ".godot" not in text_file.parts and text_file.suffix in {".json",".gd",".md"}:
        chars.update(text_file.read_text(errors="ignore"))
chars.update(chr(i) for i in range(32,127));chars.update('·—★◆▲△▶◀→✓●○／「」『』【】〔〕…')
config=subset.Options()
config.layout_features=['*']
config.name_IDs=['*']
ss=subset.Subsetter(options=config); ss.populate(text=''.join(sorted(chars))); ss.subset(font)
for record in font['name'].names:
    if record.nameID in [1,3,4,6,16,21]:
        naming={1:"BuYi Han UI",3:"BuYi Han UI OFL subset 1",4:"BuYi Han UI Regular",6:"BuYiHanUI-Regular",16:"BuYi Han UI",21:"BuYi Han UI"}
        record.string=naming[record.nameID].encode(record.getEncoding(),errors="replace")
font.save(dest)
