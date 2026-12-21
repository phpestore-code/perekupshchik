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
