"""Synthesizes the radio sound effects (deterministic, seeded).

Writes the takes to art/source/audio/radio/ and copies them to assets/audio/sfx/:
  radio_open.wav         squelch click and a burst of static as the channel opens
  radio_close.wav        short squelch tail as it closes
  radio_beep.wav         two-tone beep at the start of each line
  radio_static_loop.wav  seamless band-limited hiss with crackles, looped under the talk

Run: .venv/Scripts/python tools/radio_sfx.py
"""

from __future__ import annotations

import shutil
import wave
from pathlib import Path

import numpy as np

RATE = 44100
ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "art" / "source" / "audio" / "radio"
TARGET = ROOT / "assets" / "audio" / "sfx"
rng = np.random.default_rng(1977)


def band(noise: np.ndarray, low: float, high: float) -> np.ndarray:
    """Band-pass by zeroing FFT bins: a cheap way to get the thin sound of a radio."""
    spec = np.fft.rfft(noise)
    freqs = np.fft.rfftfreq(noise.size, 1.0 / RATE)
    spec[(freqs < low) | (freqs > high)] = 0.0
    out = np.fft.irfft(spec, noise.size)
    return out / (np.abs(out).max() + 1e-9)


def crackles(n: int, per_second: float) -> np.ndarray:
    out = np.zeros(n)
    for start in rng.integers(0, n - 200, int(per_second * n / RATE)):
        length = int(rng.integers(20, 160))
        out[start : start + length] += rng.uniform(-1, 1, length) * np.exp(-np.linspace(0, 6, length))
    return out


def squelch_click(n: int) -> np.ndarray:
    t = np.arange(n) / RATE
    return np.sin(2 * np.pi * 2400 * t) * np.exp(-t * 900) + rng.uniform(-1, 1, n) * np.exp(-t * 1400) * 0.6


def fade(x: np.ndarray, fade_in: float, fade_out: float) -> np.ndarray:
    x = x.copy()
    a, b = int(fade_in * RATE), int(fade_out * RATE)
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def write(name: str, x: np.ndarray, peak: float) -> None:
    x = x / (np.abs(x).max() + 1e-9) * peak
    SOURCE.mkdir(parents=True, exist_ok=True)
    path = SOURCE / f"{name}.wav"
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    shutil.copy(path, TARGET / path.name)
    print(f"{path.relative_to(ROOT)}  {x.size / RATE:.2f}s")


def radio_open() -> np.ndarray:
    n = int(0.5 * RATE)
    t = np.arange(n) / RATE
    hiss = band(rng.uniform(-1, 1, n), 500, 5000) * np.exp(-t * 7) * 0.8
    out = hiss + crackles(n, 40) * 0.5
    out[: int(0.03 * RATE)] += squelch_click(int(0.03 * RATE)) * 0.5
    return fade(out, 0.015, 0.12)


def radio_close() -> np.ndarray:
    n = int(0.3 * RATE)
    t = np.arange(n) / RATE
    out = band(rng.uniform(-1, 1, n), 700, 4500) * np.exp(-t * 14) * 0.7
    tail = int(0.22 * RATE)
    out[tail : tail + int(0.02 * RATE)] += squelch_click(int(0.02 * RATE))
    return fade(out, 0.0, 0.03)


def radio_beep() -> np.ndarray:
    half = int(0.06 * RATE)
    t = np.arange(half) / RATE
    tone = np.concatenate([np.sin(2 * np.pi * 1250 * t), np.sin(2 * np.pi * 1650 * t)])
    # A little square-ish edge and grit so it sounds like it comes through a speaker.
    tone = np.tanh(tone * 2.5) + band(rng.uniform(-1, 1, tone.size), 800, 4000) * 0.12
    return fade(tone, 0.004, 0.015)


def radio_static_loop() -> np.ndarray:
    seconds, overlap = 3.0, 0.25
    n, k = int(seconds * RATE), int(overlap * RATE)
    raw = band(rng.uniform(-1, 1, n + k), 400, 4800) * 0.6 + crackles(n + k, 12) * 0.5
    # Slow wobble in level, like a weak signal drifting.
    raw *= 0.8 + 0.2 * np.sin(np.linspace(0, 2 * np.pi * 3, n + k))
    # Seamless: crossfade the extra tail into the head.
    out = raw[:n].copy()
    ramp = np.linspace(0, 1, k)
    out[:k] = raw[:k] * ramp + raw[n : n + k] * (1 - ramp)
    return out


if __name__ == "__main__":
    TARGET.mkdir(parents=True, exist_ok=True)
    write("radio_open", radio_open(), 0.8)
    write("radio_close", radio_close(), 0.7)
    write("radio_beep", radio_beep(), 0.45)
    write("radio_static_loop", radio_static_loop(), 0.5)
