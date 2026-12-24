"""Textures partagées des décors (assets/textures/props/) à partir de Poly Haven (CC0).

    python tools/polyhaven_fetch.py texture <id>     (d'abord)
    python art/blender/studio/textures.py

Le tissu, le cuir et le carton sont ramenés à un gris clair : la couleur vient des
sommets du modèle ou de la teinte de la pose. Marbre et carton sont calculés ici.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
CACHE = ROOT / "art" / "_downloads" / "textures"
OUT = ROOT / "assets" / "textures" / "props"
SIZE = 512
## nom → (id Poly Haven, clarté visée, saturation gardée)
SCANS = {"oak": ("oak_veneer_01", 0.62, 1.0), 
         "planks": ("old_planks_02", 0.4, 0.8), "fabric": ("scuba_suede", 0.86, 0.0),
         "leather": ("leather_white", 0.86, 0.0), "rust": ("rusty_metal_04", 0.3, 0.9),
         "concrete": ("concrete_wall_008", 0.8, 0.35)}


def save(name: str, kind: str, data: np.ndarray, quality: int = 86) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(data, 0, 1) * 255).astype(np.uint8)).save(OUT / f"{name}_{kind}.jpg", quality=quality)


def scan(name: str, source: str, light: float, saturation: float) -> None:
    color = np.asarray(Image.open(CACHE / source / "diffuse.jpg").convert("RGB").resize((SIZE, SIZE), Image.LANCZOS)) / 255.0
    grey = color.mean(axis=2, keepdims=True)
    color = grey + (color - grey) * saturation
    save(name, "color", color * (light / color.mean()))
    normal = Image.open(CACHE / source / "normal.jpg").convert("RGB").resize((SIZE, SIZE), Image.LANCZOS)
    save(name, "normal", np.asarray(normal) / 255.0, 90)


def noise(cells: int, seed: int) -> np.ndarray:
    """Bruit de valeurs qui se répète sans couture."""
    grid = np.random.default_rng(seed).random((cells, cells))
    t = np.arange(SIZE) * cells / SIZE
    i = t.astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    j = (i + 1) % cells
    a = grid[np.ix_(i, i)] * (1 - f) + grid[np.ix_(i, j)] * f
    b = grid[np.ix_(j, i)] * (1 - f) + grid[np.ix_(j, j)] * f
    return a * (1 - f[:, None]) + b * f[:, None]


def fractal(cells: int, octaves: int, seed: int) -> np.ndarray:
    total = sum(noise(cells * 2 ** k, seed + k) / 2 ** k for k in range(octaves))
    return total / sum(1 / 2 ** k for k in range(octaves))


def normal_from(height: np.ndarray, strength: float) -> np.ndarray:
    dx = (np.roll(height, 1, 1) - np.roll(height, -1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.stack([dx, dy, np.ones_like(dx)], 2)
    return n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5


def marble() -> None:
    cloud = fractal(4, 6, 11)
    veins = 1 - np.abs(fractal(3, 6, 41) - 0.5) * 2
    thin = np.clip((veins - 0.955) / 0.045, 0, 1) ** 1.5
    fine = np.clip((1 - np.abs(fractal(5, 6, 77) - 0.5) * 2 - 0.97) / 0.03, 0, 1) * 0.45
    base = 0.9 + 0.08 * (cloud - 0.5)
    dark = np.clip(thin * (0.35 + 0.65 * cloud) + fine * cloud, 0, 1)[..., None]
    color = base[..., None] * (1 - dark) + np.array([0.45, 0.44, 0.45]) * dark
    save("marble", "color", color)
    save("marble", "normal", np.broadcast_to([0.5, 0.5, 1.0], (SIZE, SIZE, 3)), 70)


def cardboard() -> None:
    fibres = noise(256, 5) * 0.5 + fractal(6, 5, 9) * 0.5
    flutes = np.sin(np.arange(SIZE) * 2 * np.pi * 64 / SIZE)[None, :] * np.ones((SIZE, 1))
    save("cardboard", "color", np.repeat((0.86 + 0.13 * (fibres - 0.5) + 0.012 * flutes)[..., None], 3, 2))
    save("cardboard", "normal", normal_from(fibres * 0.5 + flutes * 0.12, 0.8), 88)


def wear() -> None:
    """Usure fine des plastiques et des métaux : traces de doigts, micro-rayures et
    poussière dans la rugosité, grain dans la normale."""
    rng = np.random.default_rng(3)
    smudge = fractal(5, 5, 21)
    scratch = np.zeros((SIZE, SIZE))
    for _ in range(260):
        x, y, angle, length = rng.random() * SIZE, rng.random() * SIZE, rng.random() * np.pi, rng.integers(12, 90)
        t = np.arange(length)
        scratch[(y + t * np.sin(angle)).astype(int) % SIZE, (x + t * np.cos(angle)).astype(int) % SIZE] += rng.random() * 0.5
    rough = 0.72 + 0.26 * (smudge - 0.5) + 0.1 * (noise(256, 8) - 0.5) + 0.18 * scratch
    save("wear", "rough", np.repeat(rough[..., None], 3, 2), 85)
    save("wear", "color", np.repeat((0.975 + 0.022 * (fractal(4, 6, 60) - 0.5) - 0.035 * scratch)[..., None], 3, 2), 85)
    save("grain", "normal", normal_from(noise(256, 31) * 0.6 + noise(128, 32) * 0.4, 0.35), 88)


if __name__ == "__main__":
    for key, values in SCANS.items():
        scan(key, *values)
    marble()
    cardboard()
    wear()
