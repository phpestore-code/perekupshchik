"""Run with Python 3 and Pillow from any directory."""
from pathlib import Path
import base64
import hashlib
import json
import re
from io import BytesIO
from PIL import Image

project = Path(__file__).resolve().parents[1]
source = project.parent / "app/src/main/assets"
dest = project / "Assets/Resources/OriginalArt"
dest.mkdir(parents=True, exist_ok=True)
pattern = re.compile(r'(?P<name>--[\w-]+|\.art5\.[\w-]+)\s*(?:\{|:)\s*(?:background-image\s*:\s*)?url\(\s*["\']?data:image/webp;base64,(?P<data>[A-Za-z0-9+/=]+)')
manifest = []
for filename in ("index.html", "online.js"):
    for match in pattern.finditer((source / filename).read_text(encoding="utf-8")):
        name = match["name"].lstrip("-.").replace(".", "_")
        raw = base64.b64decode(match["data"], validate=True)
        with Image.open(BytesIO(raw)) as image:
            image = image.convert("RGBA")
            image.save(dest / (name + ".png"))
            manifest.append(dict(name=name, source=filename, width=image.width, height=image.height, sha256=hashlib.sha256(raw).hexdigest()))
(dest / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
print(f"Converted {len(manifest)} original images")

# Original icon atlas coordinates from online.js ico().
atlas = dest / "icons51.png"
if atlas.exists():
    with Image.open(atlas) as image:
        if image.size != (841, 1870):
            raise ValueError(f"Unexpected icon atlas dimensions: {image.size}")
        for i in range(20):
            if i == 5 or 12 <= i < 16:
                continue  # original uses vector plane or composite folders
            row, col = divmod(i, 4)
            size = 146 if row == 4 else 144
            x = ([56,249,444,638] if row == 4 else [52,251,448,646])[col]
            y = [719,927,1135,1348,1663][row]
            image.crop((x,y,x+size,y+size)).save(dest / f"app_{i}.png")
