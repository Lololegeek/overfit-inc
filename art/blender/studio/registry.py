"""Liste des modèles de l'atelier : nom → (dossier, fonction)."""

from __future__ import annotations

MODELS: dict = {}


def model(folder: str, name: str = ""):
    def register(make):
        MODELS[name or make.__name__] = (folder, make)
        return make
    return register
