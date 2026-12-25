#!/usr/bin/env python3
"""Synthesises the placeholder sounds in audio/sfx/. Needs numpy. Existing files are kept."""
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "audio" / "sfx"
rng = np.random.default_rng(7)


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def bell(freq, seconds, decay=6.0):
    x = t(seconds)
    tone = np.sin(2 * np.pi * freq * x) + 0.35 * np.sin(4 * np.pi * freq * x) + 0.12 * np.sin(6 * np.pi * freq * x)
    return tone * np.exp(-decay * x) * np.minimum(1, x / 0.004)


def noise(seconds, low, high):
    n = int(RATE * seconds)
    spectrum = np.fft.rfft(rng.standard_normal(n))
    freqs = np.fft.rfftfreq(n, 1 / RATE)
    spectrum[(freqs < low) | (freqs > high)] = 0
    out = np.fft.irfft(spectrum, n)
    return out / np.abs(out).max()


def mix(length, *parts):
    out = np.zeros(int(RATE * length))
    for start, sound in parts:
        i = int(RATE * start)
        n = min(len(sound), len(out) - i)
        out[i:i + n] += sound[:n]
    return out


def save(name, data, peak):
    target = OUT / f"{name}.wav"
    if target.exists():
        return
    fade = int(RATE * 0.01)
    data[-fade:] *= np.linspace(1, 0, fade)
    data = data / np.abs(data).max() * peak
    with wave.open(str(target), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((data * 32767).astype("<i2").tobytes())


OUT.mkdir(parents=True, exist_ok=True)
x = t(0.14)
save("knopf", np.sin(2 * np.pi * (420 * x + 1400 * x * x)) * np.exp(-22 * x), 0.5)
x = t(0.3)
save("plumps", np.sin(2 * np.pi * (190 * x - 160 * x * x)) * np.exp(-14 * x) + 0.2 * noise(0.3, 200, 1500) * np.exp(-60 * x), 0.7)
x = t(0.26)
save("streichen", noise(0.26, 500, 2600) * np.sin(np.pi * x / 0.26) ** 2, 0.22)
x = t(0.16)
save("schnitt", noise(0.16, 2500, 9000) * np.exp(-34 * x) + 0.7 * np.sin(2 * np.pi * 240 * x) * np.exp(-40 * x), 0.5)
x = t(0.07)
save("streuen", noise(0.07, 3500, 10000) * np.exp(-60 * x), 0.25)
x = t(0.12)
crunch = noise(0.12, 700, 5000) * np.exp(-28 * x)
save("mampfen", mix(0.55, (0, crunch), (0.13, 0.7 * crunch), (0.27, 0.8 * crunch), (0.38, 0.5 * crunch)), 0.5)
save("fertig", mix(0.9, (0, bell(659, 0.6)), (0.11, bell(784, 0.6)), (0.22, bell(1047, 0.68))), 0.5)
save("pickerl", mix(1.7, (0, bell(523, 0.7)), (0.13, bell(659, 0.7)), (0.26, bell(784, 0.7)), (0.42, bell(1047, 1.2, 3.5)), (0.42, 0.6 * bell(1319, 1.2, 3.5))), 0.55)
x = t(0.2)
save("hobeln", noise(0.2, 900, 5200) * np.sin(np.pi * x / 0.2) * (0.6 + 0.4 * np.sin(2 * np.pi * 70 * x)), 0.3)
x = t(0.3)
save("ruehren", noise(0.3, 250, 1400) * np.sin(np.pi * x / 0.3) ** 2, 0.28)
bubbles = [(0.05 * i, 0.5 * np.sin(2 * np.pi * (f * t(0.07) + 2200 * t(0.07) ** 2)) * np.exp(-45 * t(0.07)))
           for i, f in enumerate([420, 560, 380, 640, 480])]
save("giessen", mix(0.34, (0, 0.25 * noise(0.34, 600, 3000) * np.sin(np.pi * t(0.34) / 0.34)), *bubbles), 0.3)
x = t(0.35)
save("platsch", noise(0.35, 400, 4000) * np.exp(-13 * x) + 0.6 * np.sin(2 * np.pi * (260 * x + 500 * x * x)) * np.exp(-16 * x), 0.5)
x = t(0.12)
save("knacks", noise(0.12, 1800, 9000) * (np.exp(-60 * x) + 0.6 * np.exp(-90 * np.abs(x - 0.045))), 0.5)
x = t(0.4)
save("schwupp", 0.7 * np.sin(2 * np.pi * (300 * x + 900 * x * x)) * np.sin(np.pi * x / 0.4) + 0.3 * noise(0.4, 400, 2500) * np.sin(np.pi * x / 0.4), 0.3)
x = t(0.9)
save("brutzeln", noise(0.9, 2500, 9000) * (0.5 + 0.5 * np.abs(noise(0.9, 5, 40))) * np.minimum(1, x / 0.03) * np.exp(-3.5 * x), 0.25)
x = t(0.35)
save("reissen", noise(0.35, 900, 7000) * (0.35 + 0.65 * (noise(0.35, 20, 120) > 0.1)) * np.sin(np.pi * x / 0.35), 0.3)
x = t(0.22)
save("klopfen", np.sin(2 * np.pi * (150 * x - 120 * x * x)) * np.exp(-20 * x) + 0.35 * noise(0.22, 300, 2500) * np.exp(-55 * x), 0.65)
