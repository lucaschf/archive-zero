"""Synthesizes the pickup sound effects (deterministic, seeded).

Writes the takes to art/source/audio/sfx/ and copies them to assets/audio/sfx/:
  ammo_pickup.wav    metal clack of a magazine, the rattle of rounds and a second clack
  medkit_pickup.wav  case latch, a rustle of gauze and a soft rising two-note chime

Run: .venv/Scripts/python tools/pickup_sfx.py
"""

from __future__ import annotations

import shutil
import wave
from pathlib import Path

import numpy as np

RATE = 44100
ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "art" / "source" / "audio" / "sfx"
TARGET = ROOT / "assets" / "audio" / "sfx"
rng = np.random.default_rng(2031)


def band(noise: np.ndarray, low: float, high: float) -> np.ndarray:
    spec = np.fft.rfft(noise)
    freqs = np.fft.rfftfreq(noise.size, 1.0 / RATE)
    spec[(freqs < low) | (freqs > high)] = 0.0
    out = np.fft.irfft(spec, noise.size)
    return out / (np.abs(out).max() + 1e-9)


def clack(length: float, base: float, decay: float) -> np.ndarray:
    """Metal-on-metal hit: inharmonic partials plus a noise transient."""
    n = int(length * RATE)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    for ratio, amp in ((1.0, 1.0), (2.76, 0.6), (5.4, 0.35), (8.93, 0.2)):
        out += np.sin(2 * np.pi * base * ratio * t + rng.uniform(0, 6.28)) * amp * np.exp(-t * decay * (1 + ratio * 0.3))
    out += band(rng.uniform(-1, 1, n), 1500, 9000) * np.exp(-t * 400) * 1.2
    return out


def place(out: np.ndarray, x: np.ndarray, at: float, gain: float) -> None:
    i = int(at * RATE)
    end = min(out.size, i + x.size)
    out[i:end] += x[: end - i] * gain


def ammo_pickup() -> np.ndarray:
    out = np.zeros(int(0.42 * RATE))
    place(out, clack(0.12, 1900, 60), 0.0, 1.0)
    for k in range(5):  # rounds shifting in the magazine
        place(out, clack(0.04, rng.uniform(3200, 4200), 160), 0.06 + k * 0.022 + rng.uniform(0, 0.008), 0.35)
    place(out, clack(0.2, 1500, 35), 0.2, 0.9)  # seated
    return out


def medkit_pickup() -> np.ndarray:
    n = int(0.75 * RATE)
    out = np.zeros(n)
    place(out, clack(0.06, 2600, 120), 0.0, 0.7)  # latch
    m = int(0.18 * RATE)
    tm = np.arange(m) / RATE
    rustle = band(rng.uniform(-1, 1, m), 2000, 7000) * np.sin(np.pi * tm / tm[-1]) ** 2
    place(out, rustle, 0.04, 0.35)
    for at, freq in ((0.16, 659.25), (0.3, 987.77)):  # E5 -> B5, soft bell
        k = int(0.42 * RATE)
        t = np.arange(k) / RATE
        tone = (np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(2 * np.pi * freq * 2 * t)) * np.exp(-t * 7)
        tone[: int(0.006 * RATE)] *= np.linspace(0, 1, int(0.006 * RATE))
        place(out, tone, at, 0.55)
    return out


def write(name: str, x: np.ndarray, peak: float) -> None:
    x = x / (np.abs(x).max() + 1e-9) * peak
    tail = int(0.01 * RATE)
    x[-tail:] *= np.linspace(1, 0, tail)
    SOURCE.mkdir(parents=True, exist_ok=True)
    path = SOURCE / f"{name}.wav"
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    shutil.copy(path, TARGET / path.name)
    print(f"{path.relative_to(ROOT)}  {x.size / RATE:.2f}s")


if __name__ == "__main__":
    write("ammo_pickup", ammo_pickup(), 0.7)
    write("medkit_pickup", medkit_pickup(), 0.6)
