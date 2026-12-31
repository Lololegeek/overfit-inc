#!/usr/bin/env python3
"""Remplit les {{REPÈRES}} de la page d'accueil : version, liens et tailles des builds.

Usage : render_site.py <index.html> <version> <dossier des builds>
Un build absent (l'APK est facultatif) renvoie vers la liste des versions.
"""

import sys
from pathlib import Path

RELEASES = "https://github.com/Lololegeek/overfit-inc/releases"
BUILDS = {"WINDOWS": "OverfitInc-v{version}-windows.zip", "ANDROID": "OverfitInc-v{version}-android.apk"}


def build_values(name: str, file: Path, version: str) -> dict[str, str]:
    if not file.is_file():
        return {f"LIEN_{name}": f"{RELEASES}/latest", f"TAILLE_{name}": "sur la page des versions"}
    megabytes = round(file.stat().st_size / 1_000_000)
    return {
        f"LIEN_{name}": f"{RELEASES}/download/v{version}/{file.name}",
        f"TAILLE_{name}": f"{megabytes}&nbsp;Mo",
    }


def main() -> None:
    page, version, dist = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3])
    values = {"VERSION": version, "LIEN_VERSIONS": f"{RELEASES}/latest"}
    for name, pattern in BUILDS.items():
        values |= build_values(name, dist / pattern.format(version=version), version)
    html = page.read_text(encoding="utf-8")
    for key, value in values.items():
        html = html.replace("{{" + key + "}}", value)
    page.write_text(html, encoding="utf-8")


if __name__ == "__main__":
    main()
