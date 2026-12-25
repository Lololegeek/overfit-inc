"""Synthétise les sons du jeu (aucun enregistrement extérieur, donc aucune
licence à suivre) dans assets/audio/ : ambiance de rue, feu qui crépite,
boucle du DJ du squat, klaxon, moteur, cri de chute, choc au sol, alarme de voiture et envol de pigeons,
plus les retours du jeu : clics et fenêtres du PC, notification, encaissement,
objectif, trophée, erreur, appli débloquée, pas du joueur et souffle des serveurs,
l'établi (pièces, vis, pâte thermique, mise sous tension), et les gens qu'on
embête (gifle, pouet).

    python tools/make_sounds.py

Le résultat est déterministe (graine fixe) : relancer le script redonne les
mêmes fichiers.
"""

from __future__ import annotations

import wave
from pathlib import Path

import numpy as np
from scipy import signal

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
rng = np.random.default_rng(42)


def seconds(duration: float) -> np.ndarray:
    return np.arange(int(duration * RATE)) / RATE


def lowpass(data: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    sos = signal.butter(order, cutoff, "low", fs=RATE, output="sos")
    return signal.sosfilt(sos, data)


def highpass(data: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    sos = signal.butter(order, cutoff, "high", fs=RATE, output="sos")
    return signal.sosfilt(sos, data)


def bandpass(data: np.ndarray, low: float, high: float, order: int = 2) -> np.ndarray:
    sos = signal.butter(order, [low, high], "band", fs=RATE, output="sos")
    return signal.sosfilt(sos, data)


def brown(count: int) -> np.ndarray:
    data = np.cumsum(rng.standard_normal(count))
    data = highpass(data, 15.0)
    return data / (np.max(np.abs(data)) + 1e-9)


def make_loop(data: np.ndarray, fade: float = 0.5) -> np.ndarray:
    """Fond la fin dans le début : la boucle ne claque pas."""
    count = int(fade * RATE)
    head, body, tail = data[:count], data[count:-count], data[-count:]
    ramp = np.linspace(0.0, 1.0, count)
    return np.concatenate([body, tail * (1.0 - ramp) + head * ramp])


def normalize(data: np.ndarray, peak: float = 0.85) -> np.ndarray:
    return data * (peak / (np.max(np.abs(data)) + 1e-9))


def envelope(count: int, attack: float, release: float) -> np.ndarray:
    env = np.ones(count)
    a, r = int(attack * RATE), int(release * RATE)
    if a > 0:
        env[:a] = np.linspace(0.0, 1.0, a)
    if r > 0:
        env[-r:] *= np.linspace(1.0, 0.0, r) ** 2
    return env


def write(name: str, data: np.ndarray) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(data, -1.0, 1.0)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((pcm * 32767).astype("<i2").tobytes())
    print(f"{name}.wav {len(data) / RATE:.1f} s")


def city() -> np.ndarray:
    """Rumeur de ville : grondement lointain, voitures qui passent, oiseaux."""
    duration = 24.0
    t = seconds(duration)
    rumble = lowpass(brown(len(t)), 220.0) * 0.55
    hiss = bandpass(rng.standard_normal(len(t)), 300.0, 2500.0) * 0.025
    out = rumble + hiss
    for start in rng.uniform(0.5, duration - 4.0, 7):
        length = rng.uniform(2.5, 4.0)
        count = int(length * RATE)
        idx = int(start * RATE)
        car = bandpass(rng.standard_normal(count), 120.0, rng.uniform(900.0, 1600.0))
        swell = np.hanning(count) ** 2 * rng.uniform(0.15, 0.32)
        out[idx:idx + count] += car * swell
    for start in rng.uniform(0.5, duration - 1.0, 9):
        idx = int(start * RATE)
        for chirp in range(rng.integers(2, 5)):
            length = rng.uniform(0.06, 0.12)
            tt = seconds(length)
            base = rng.uniform(2800.0, 4200.0)
            tone = np.sin(2 * np.pi * (base + 900.0 * np.sin(np.pi * tt / length)) * tt)
            tone *= np.hanning(len(tt)) * 0.05
            at = idx + int(chirp * 0.16 * RATE)
            out[at:at + len(tt)] += tone[: len(out) - at]
    return normalize(make_loop(out), 0.7)


def fire() -> np.ndarray:
    """Feu de bidon : souffle sourd et crépitements secs."""
    duration = 8.0
    t = seconds(duration)
    roar = lowpass(brown(len(t)), 400.0) * 0.45
    roar *= 0.8 + 0.2 * np.sin(2 * np.pi * 0.4 * t)
    crackle = np.zeros(len(t))
    for idx in rng.integers(0, len(t) - 400, 260):
        size = rng.integers(40, 300)
        pop = rng.standard_normal(size) * np.exp(-np.linspace(0.0, 7.0, size))
        crackle[idx:idx + size] += pop * rng.uniform(0.1, 0.9)
    crackle = highpass(crackle, 1200.0)
    return normalize(make_loop(roar + crackle * 0.5, 0.3), 0.8)


def dj() -> np.ndarray:
    """Boucle électro bricolée du DJ : grosse caisse, charleston, basse, accords."""
    bpm = 118.0
    beat = 60.0 / bpm
    bars = 4
    t = seconds(beat * 4 * bars)
    out = np.zeros(len(t))

    def put(at: float, sound: np.ndarray) -> None:
        idx = int(at * RATE)
        end = min(len(out), idx + len(sound))
        out[idx:end] += sound[: end - idx]

    kick_t = seconds(0.35)
    kick = np.sin(2 * np.pi * (45.0 + 110.0 * np.exp(-kick_t * 25.0)) * kick_t) * np.exp(-kick_t * 9.0)
    hat = highpass(rng.standard_normal(int(0.05 * RATE)), 6000.0) * np.exp(-np.linspace(0, 8, int(0.05 * RATE)))
    clap = bandpass(rng.standard_normal(int(0.18 * RATE)), 900.0, 3500.0) * np.exp(-np.linspace(0, 6, int(0.18 * RATE)))
    bass_notes = [55.0, 55.0, 65.4, 49.0]
    chords = [[220.0, 261.6, 329.6], [220.0, 261.6, 329.6], [261.6, 329.6, 392.0], [196.0, 246.9, 293.7]]
    for bar in range(bars):
        for step in range(16):
            at = (bar * 16 + step) * beat / 4.0
            if step % 4 == 0:
                put(at, kick * 0.9)
            if step % 4 == 2:
                put(at, hat * 0.35)
            if step in (4, 12):
                put(at, clap * 0.45)
            if step % 2 == 1:
                nt = seconds(beat / 4.0)
                freq = bass_notes[bar] * (2.0 if step in (7, 15) else 1.0)
                saw = signal.sawtooth(2 * np.pi * freq * nt)
                put(at, lowpass(saw, 500.0) * envelope(len(nt), 0.005, 0.05) * 0.35)
        ct = seconds(beat * 0.5)
        stab = sum(signal.square(2 * np.pi * f * ct, 0.3) for f in chords[bar])
        stab = lowpass(stab, 1800.0) * envelope(len(ct), 0.01, 0.2) * 0.08
        put(bar * 4 * beat + beat * 1.5, stab)
        put(bar * 4 * beat + beat * 3.5, stab)
    return normalize(out, 0.8)


def horn() -> np.ndarray:
    """Klaxon deux tons de petite voiture."""
    t = seconds(0.55)
    tone = signal.square(2 * np.pi * 400.0 * t, 0.5) + signal.square(2 * np.pi * 500.0 * t, 0.5)
    tone = bandpass(tone, 300.0, 3000.0)
    return normalize(tone * envelope(len(t), 0.01, 0.06), 0.8)


def engine() -> np.ndarray:
    """Ralenti de moteur en boucle ; le jeu monte la hauteur avec la vitesse."""
    duration = 2.0
    t = seconds(duration)
    firing = 32.0
    wobble = 1.0 + 0.02 * np.sin(2 * np.pi * 3.0 * t)
    phase = 2 * np.pi * np.cumsum(firing * wobble) / RATE
    body = signal.sawtooth(phase) * 0.6 + np.sin(phase * 2.0) * 0.3 + signal.square(phase * 0.5, 0.2) * 0.2
    body = lowpass(body, 700.0)
    rattle = lowpass(rng.standard_normal(len(t)), 1500.0) * 0.08 * (0.5 + 0.5 * np.sin(phase) ** 2)
    return normalize(make_loop(body + rattle, 0.25), 0.75)


def scream() -> np.ndarray:
    """« Aaaah » de dessin animé : voix synthétique (formants du « a ») qui descend."""
    duration = 1.4
    t = seconds(duration)
    pitch = 520.0 * np.exp(-t * 0.55) + 40.0 * np.sin(2 * np.pi * 6.0 * t)
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    glottal = signal.sawtooth(phase) + 0.15 * rng.standard_normal(len(t))
    voice = (bandpass(glottal, 700.0, 1000.0) * 1.0 + bandpass(glottal, 1100.0, 1400.0) * 0.6
             + bandpass(glottal, 2500.0, 3000.0) * 0.25)
    return normalize(voice * envelope(len(t), 0.05, 0.45), 0.85)


def thud() -> np.ndarray:
    """Choc d'un corps sur le trottoir (avec un petit « crac »)."""
    t = seconds(0.6)
    body = np.sin(2 * np.pi * (60.0 + 80.0 * np.exp(-t * 30.0)) * t) * np.exp(-t * 10.0)
    dust = lowpass(rng.standard_normal(len(t)), 1200.0) * np.exp(-t * 14.0) * 0.5
    crack = highpass(rng.standard_normal(len(t)), 2500.0) * np.exp(-t * 60.0) * 0.4
    return normalize(body + dust + crack, 0.9)


def car_alarm() -> np.ndarray:
    """Alarme de voiture : sirène qui monte et descend, puis bips."""
    t = seconds(2.6)
    sweep = 900.0 + 500.0 * signal.sawtooth(2 * np.pi * 2.5 * t, 0.5)
    phase = 2 * np.pi * np.cumsum(sweep) / RATE
    tone = signal.square(phase, 0.5) * 0.6
    beeps = signal.square(2 * np.pi * 7.0 * t, 0.5) > 0
    tone[t > 1.6] *= beeps[t > 1.6]
    tone = bandpass(tone, 400.0, 4000.0)
    return normalize(tone * envelope(len(t), 0.01, 0.1), 0.75)


def wings() -> np.ndarray:
    """Envol de pigeons : battements d'ailes de plus en plus lointains."""
    duration = 1.6
    out = np.zeros(int(duration * RATE))
    local = np.random.default_rng(7)
    at = 0.0
    gain = 1.0
    while at < duration - 0.1:
        size = int(0.05 * RATE)
        flap = bandpass(local.standard_normal(size), 300.0, 2500.0) * np.hanning(size) * gain
        idx = int(at * RATE)
        out[idx:idx + size] += flap[: len(out) - idx]
        at += local.uniform(0.06, 0.1)
        gain *= 0.93
    return normalize(out, 0.8)


# --- Retours du jeu (interface et joueur) : chaque son a son propre tirage
# aléatoire, pour ne pas changer les sons plus haut.

def bell(t: np.ndarray, freq: float, decay: float) -> np.ndarray:
    """Note de cloche douce : fondamentale, un peu d'octave et une partielle inharmonique."""
    return (np.sin(2 * np.pi * freq * t) + 0.25 * np.sin(2 * np.pi * 2 * freq * t)
            + 0.08 * np.sin(2 * np.pi * 2.76 * freq * t)) * np.exp(-t * decay)


def place(out: np.ndarray, part: np.ndarray, at: float) -> None:
    start = int(at * RATE)
    end = min(len(out), start + len(part))
    out[start:end] += part[: end - start]


def ui_click() -> np.ndarray:
    """Clic d'interface : un petit « tic » sec."""
    t = seconds(0.05)
    local = np.random.default_rng(101)
    tick = np.sin(2 * np.pi * 1800.0 * t) * np.exp(-t * 160.0)
    noise = highpass(local.standard_normal(len(t)), 3000.0) * np.exp(-t * 300.0) * 0.3
    return normalize(tick + noise, 0.5)


def glide(start: float, end: float, duration: float) -> np.ndarray:
    t = seconds(duration)
    freq = start * (end / start) ** (t / duration)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    return np.sin(phase) * envelope(len(t), 0.005, duration * 0.6)


def ui_open() -> np.ndarray:
    """Fenêtre qui s'ouvre : « pop » qui monte."""
    return normalize(glide(420.0, 980.0, 0.09), 0.5)


def ui_close() -> np.ndarray:
    """Fenêtre qui se ferme : « pop » qui descend."""
    return normalize(glide(900.0, 380.0, 0.09), 0.45)


def notify() -> np.ndarray:
    """Notification : deux notes de cloche."""
    out = np.zeros(int(0.6 * RATE))
    place(out, bell(seconds(0.45), 880.0, 9.0), 0.0)
    place(out, bell(seconds(0.5), 1318.5, 8.0), 0.09)
    return normalize(out, 0.55)


def cash() -> np.ndarray:
    """Encaissement : deux pièces qui tintent et le tiroir-caisse."""
    t = seconds(0.4)
    local = np.random.default_rng(103)
    coin = (np.sin(2 * np.pi * 2093.0 * t) + 0.6 * np.sin(2 * np.pi * 3135.0 * t)
            + 0.3 * np.sin(2 * np.pi * 4410.0 * t)) * np.exp(-t * 14.0)
    out = np.zeros(int(0.7 * RATE))
    drawer = bandpass(local.standard_normal(int(0.08 * RATE)), 600.0, 3500.0) * np.hanning(int(0.08 * RATE)) * 0.5
    place(out, drawer, 0.0)
    place(out, coin * 0.8, 0.05)
    place(out, coin * 0.6, 0.16)
    return normalize(out, 0.55)


def goal() -> np.ndarray:
    """Objectif atteint : arpège montant do-mi-sol-do."""
    out = np.zeros(int(1.0 * RATE))
    for index, freq in enumerate([523.25, 659.25, 783.99, 1046.5]):
        place(out, bell(seconds(0.6), freq, 6.0) * (0.8 + 0.1 * index), index * 0.09)
    return normalize(out, 0.6)


def trophy() -> np.ndarray:
    """Trophée : arpège plus haut et scintillement."""
    out = np.zeros(int(1.3 * RATE))
    local = np.random.default_rng(107)
    for index, freq in enumerate([783.99, 987.77, 1174.66, 1567.98, 1975.53]):
        place(out, bell(seconds(0.7), freq, 5.0), index * 0.07)
    sparkle = highpass(local.standard_normal(int(1.0 * RATE)), 6000.0)
    sparkle *= (local.random(len(sparkle)) > 0.995) * 6.0
    place(out, lowpass(sparkle, 9000.0) * np.exp(-seconds(1.0) * 3.0) * 0.4, 0.25)
    return normalize(out, 0.6)


def error() -> np.ndarray:
    """Erreur : deux notes graves et courtes, pas agressives."""
    out = np.zeros(int(0.32 * RATE))
    for at in (0.0, 0.14):
        t = seconds(0.12)
        tone = lowpass(signal.square(2 * np.pi * 196.0 * t, 0.5), 1200.0) * envelope(len(t), 0.005, 0.05)
        place(out, tone, at)
    return normalize(out, 0.45)


def unlock() -> np.ndarray:
    """Appli débloquée : souffle qui monte et deux notes claires."""
    local = np.random.default_rng(109)
    out = np.zeros(int(0.9 * RATE))
    size = int(0.35 * RATE)
    swell = bandpass(local.standard_normal(size), 800.0, 5000.0) * np.linspace(0.0, 1.0, size) ** 2 * 0.35
    place(out, swell, 0.0)
    place(out, bell(seconds(0.55), 1046.5, 7.0), 0.3)
    place(out, bell(seconds(0.55), 1567.98, 7.0), 0.4)
    return normalize(out, 0.55)


def step(seed: int) -> np.ndarray:
    """Pas sur du béton : talon sourd puis frottement de semelle."""
    local = np.random.default_rng(seed)
    t = seconds(0.16)
    heel = lowpass(local.standard_normal(len(t)), 500.0 + local.uniform(-80, 80)) * np.exp(-t * 55.0)
    scuff = bandpass(local.standard_normal(len(t)), 1500.0, 5000.0) * np.exp(-t * 30.0) * 0.18
    return normalize(heel + scuff, 0.5)


def hum() -> np.ndarray:
    """Souffle de serveurs : ventilateurs et ronflement électrique, en boucle."""
    local = np.random.default_rng(113)
    t = seconds(4.5)
    mains = sum(np.sin(2 * np.pi * 100.0 * k * t) / k for k in (1, 2, 3)) * 0.12
    fans = bandpass(local.standard_normal(len(t)), 200.0, 1800.0) * 0.7
    whine = np.sin(2 * np.pi * 2400.0 * t) * 0.015
    return normalize(make_loop(mains + fans + whine, 0.5), 0.5)


# --- Établi : pièces, vis, pâte thermique et mise sous tension -----------------

def part_pick() -> np.ndarray:
    """Pièce prise en main : léger frottement."""
    local = np.random.default_rng(301)
    t = seconds(0.12)
    return normalize(bandpass(local.standard_normal(len(t)), 900.0, 4200.0) * np.hanning(len(t)), 0.4)


def clack(seed: int, pitch: float, body: float) -> np.ndarray:
    """Plastique et métal qui s'emboîtent : choc sec puis petite résonance."""
    local = np.random.default_rng(seed)
    t = seconds(0.18)
    hit = highpass(local.standard_normal(len(t)), 1500.0) * np.exp(-t * 170.0)
    ring = (np.sin(2 * np.pi * pitch * t) + 0.5 * np.sin(2 * np.pi * pitch * 2.31 * t)) * np.exp(-t * 60.0) * 0.5
    low = np.sin(2 * np.pi * body * t) * np.exp(-t * 45.0) * 0.8
    return hit + ring + low


def part_snap() -> np.ndarray:
    """Pièce en place : double « clac »."""
    out = np.zeros(int(0.3 * RATE))
    place(out, clack(302, 1250.0, 170.0) * 0.7, 0.0)
    place(out, clack(303, 1650.0, 210.0), 0.055)
    return normalize(out, 0.6)


def part_click() -> np.ndarray:
    """Point de fixation terminé : clic net."""
    return normalize(clack(304, 2300.0, 320.0)[: int(0.1 * RATE)], 0.5)


def part_press() -> np.ndarray:
    """Pièce qu'on enfonce : grincement de connecteur."""
    local = np.random.default_rng(305)
    t = seconds(0.45)
    grain = bandpass(local.standard_normal(len(t)), 500.0, 2600.0)
    grain *= 0.4 + 0.6 * (signal.sawtooth(2 * np.pi * 34.0 * t) > 0)
    return normalize(grain * envelope(len(t), 0.05, 0.15), 0.45)


def screw() -> np.ndarray:
    """Tournevis à cliquet : une rafale de petits crans."""
    out = np.zeros(int(0.6 * RATE))
    local = np.random.default_rng(306)
    for index in range(13):
        t = seconds(0.02)
        tick = bandpass(local.standard_normal(len(t)), 1800.0, 6000.0) * np.exp(-t * 260.0)
        place(out, tick * (0.7 + 0.3 * local.random()), 0.02 + index * 0.042)
    return normalize(out, 0.5)


def paste() -> np.ndarray:
    """Seringue de pâte thermique : bruit humide, un peu gênant."""
    local = np.random.default_rng(307)
    t = seconds(0.7)
    wobble = 500.0 + 350.0 * np.sin(2 * np.pi * 9.0 * t) * np.sin(2 * np.pi * 2.3 * t)
    wet = np.sin(2 * np.pi * np.cumsum(wobble) / RATE) * 0.3
    wet += bandpass(local.standard_normal(len(t)), 300.0, 1600.0) * 0.6
    gate = 0.35 + 0.65 * np.abs(np.sin(2 * np.pi * 6.0 * t + np.sin(2 * np.pi * 1.7 * t) * 2.0))
    return normalize(wet * gate * envelope(len(t), 0.05, 0.2), 0.45)


def pc_on() -> np.ndarray:
    """La machine démarre : relais, « bip » du BIOS, ventilateurs qui montent."""
    local = np.random.default_rng(308)
    out = np.zeros(int(2.2 * RATE))
    place(out, clack(309, 700.0, 110.0) * 0.5, 0.0)
    t = seconds(2.1)
    spin = np.clip(t / 1.2, 0.0, 1.0)
    fans = bandpass(local.standard_normal(len(t)), 220.0, 1900.0) * spin ** 2 * 0.35
    fans += np.sin(2 * np.pi * np.cumsum(60.0 + 160.0 * spin) / RATE) * spin * 0.12
    place(out, fans * envelope(len(t), 0.05, 0.7), 0.05)
    beep = seconds(0.14)
    place(out, np.sin(2 * np.pi * 1046.5 * beep) * envelope(len(beep), 0.004, 0.03) * 0.45, 0.55)
    return normalize(out, 0.6)


def pc_fail() -> np.ndarray:
    """L'essai rate : claquement électrique, grésillement et silence gêné."""
    local = np.random.default_rng(310)
    out = np.zeros(int(1.1 * RATE))
    place(out, highpass(local.standard_normal(int(0.03 * RATE)), 900.0) * 1.2, 0.0)
    t = seconds(0.5)
    buzz = signal.square(2 * np.pi * 100.0 * t) * bandpass(local.standard_normal(len(t)), 1200.0, 7000.0)
    place(out, buzz * (local.random(len(t)) > 0.35) * np.exp(-t * 6.0) * 0.6, 0.03)
    place(out, glide(520.0, 70.0, 0.5) * 0.35, 0.3)
    return normalize(out, 0.55)


def slap() -> np.ndarray:
    """Gifle de dessin animé : claquement sec et petit écho mat."""
    local = np.random.default_rng(401)
    t = seconds(0.35)
    noise = local.standard_normal(len(t))
    crack = bandpass(noise, 900.0, 6000.0) * np.exp(-t * 55.0)
    skin = lowpass(noise, 500.0) * np.exp(-t * 28.0) * 1.4
    out = crack + skin
    place(out, crack[: int(0.1 * RATE)] * 0.3, 0.07)
    return normalize(out, 0.9)


def boop() -> np.ndarray:
    """« Pouet » : deux petites notes rondes, comme un nez de clown poli."""
    out = np.zeros(int(0.32 * RATE))
    for at, start, end, gain in [(0.0, 420.0, 560.0, 1.0), (0.13, 560.0, 330.0, 0.8)]:
        t = seconds(0.15)
        phase = 2 * np.pi * np.cumsum(np.linspace(start, end, len(t))) / RATE
        tone = np.sin(phase) + 0.35 * np.sin(2 * phase) + 0.2 * np.sin(3 * phase)
        place(out, tone * envelope(len(t), 0.008, 0.06) * gain, at)
    return normalize(out, 0.6)


if __name__ == "__main__":
    for sound_name, maker in [("city_loop", city), ("fire_loop", fire), ("dj_loop", dj), ("horn", horn),
                              ("engine_loop", engine), ("scream", scream), ("thud", thud), ("car_alarm", car_alarm),
                              ("wings", wings), ("ui_click", ui_click), ("ui_open", ui_open),
                              ("ui_close", ui_close), ("notify", notify), ("cash", cash), ("goal", goal),
                              ("trophy", trophy), ("error", error), ("unlock", unlock),
                              ("step_a", lambda: step(201)), ("step_b", lambda: step(202)),
                              ("step_c", lambda: step(203)), ("hum_loop", hum),
                              ("part_pick", part_pick), ("part_snap", part_snap), ("part_click", part_click),
                              ("part_press", part_press), ("screw", screw), ("paste", paste),
                              ("pc_on", pc_on), ("pc_fail", pc_fail),
                              ("slap", slap), ("boop", boop)]:
        write(sound_name, maker())
