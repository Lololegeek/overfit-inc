#!/usr/bin/env python3
"""Contrôle le site assemblé avant publication : aucun repère oublié, aucun fichier manquant.

Usage : check_site.py <dossier du site>
"""

import re
import sys
from html.parser import HTMLParser
from pathlib import Path

GAME_FILES = ("index.html", "index.js", "index.wasm", "index.pck")
EXTERNAL = ("http://", "https://", "#", "data:", "mailto:")


class Links(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.urls: list[str] = []
        self.ids: set[str] = set()

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        for name, value in attrs:
            if name in ("href", "src", "srcset", "poster") and value:
                self.urls.append(value)
            elif name == "id" and value:
                self.ids.add(value)


def missing_files(root: Path) -> list[str]:
    links = Links()
    links.feed((root / "index.html").read_text(encoding="utf-8"))
    missing = [url for url in links.urls if url.startswith("#") and url[1:] not in links.ids]
    targets = [(root, url) for url in links.urls]
    for css in root.glob("css/*.css"):
        targets += [(css.parent, url) for url in re.findall(r'url\("([^"]+)"\)', css.read_text(encoding="utf-8"))]
    for script in root.glob("js/*.js"):
        targets += [(script.parent, url) for url in re.findall(r'from "([^"]+)"', script.read_text(encoding="utf-8"))]
    for folder, url in targets:
        if url.startswith(EXTERNAL):
            continue
        path = folder / url
        if not (path / "index.html" if url.endswith("/") else path).is_file():
            missing.append(url)
    return missing


def main() -> None:
    root = Path(sys.argv[1])
    problems = [f"fichier manquant : {url}" for url in missing_files(root)]
    problems += [f"jeu incomplet : jouer/{name}" for name in GAME_FILES if not (root / "jouer" / name).is_file()]
    problems += [f"repère oublié : {mark}" for mark in re.findall(r"\{\{\w+\}\}", (root / "index.html").read_text(encoding="utf-8"))]
    if problems:
        sys.exit("\n".join(problems))
    print("Site complet : page d'accueil et jeu en place.")


if __name__ == "__main__":
    main()
