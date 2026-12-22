"""Liste le catalogue Poly Haven (modèles, textures, HDRI) dans art/_out/.

Sert à choisir des assets CC0 depuis un endroit où l'API est joignable (CI).
Usage : python tools/assets/polyhaven_catalog.py
"""

from __future__ import annotations

import json
import urllib.request
from pathlib import Path

API = "https://api.polyhaven.com"
USER_AGENT = "overfit-inc-asset-pipeline"
OUT = Path(__file__).resolve().parents[2] / "art" / "_out"


def fetch_json(url: str) -> dict:
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for kind in ("models", "textures", "hdris"):
        assets = fetch_json(f"{API}/assets?type={kind}")
        lines = []
        for asset_id, info in sorted(assets.items()):
            lines.append("\t".join([
                asset_id,
                info.get("name", ""),
                ",".join(info.get("categories", [])),
                ",".join(info.get("tags", [])),
                str(info.get("polycount", "")),
                ",".join(info.get("authors", {}).keys()),
            ]))
        (OUT / f"polyhaven_{kind}.tsv").write_text("\n".join(lines), encoding="utf-8")
        print(kind, len(lines))


if __name__ == "__main__":
    main()
