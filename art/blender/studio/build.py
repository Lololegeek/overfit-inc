"""Fabrique les modèles de l'atelier.

    python art/blender/studio/build.py [-j N] [nom ...]     (module `bpy` de PyPI)

Chaque fonction décorée par `@model(dossier)` dans les fichiers voisins produit
`assets/models/<dossier>/<nom>.glb`. Sans nom, tout est refait. `-j` répartit le
travail entre plusieurs processus.
"""

from __future__ import annotations

import importlib
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import registry  # noqa: E402
from kit import ROOT, Model  # noqa: E402

FILES = sorted(p.stem for p in HERE.glob("make_*.py"))


def main() -> None:
    args = sys.argv[1:]
    jobs = 1
    if args[:1] == ["-j"]:
        jobs = int(args[1])
        args = args[2:]
    for name in FILES:
        importlib.import_module(name)
    names = args or list(registry.MODELS)
    unknown = [n for n in names if n not in registry.MODELS]
    if unknown:
        raise SystemExit("modèles inconnus : %s" % ", ".join(unknown))
    if jobs > 1:
        chunks = [names[i::jobs] for i in range(jobs)]
        running = [subprocess.Popen([sys.executable, __file__, *chunk]) for chunk in chunks if chunk]
        raise SystemExit(max(p.wait() for p in running))
    for name in names:
        folder, make = registry.MODELS[name]
        model = Model(name)
        make(model)
        print(model.export(ROOT / "assets" / "models" / folder), flush=True)


main()
