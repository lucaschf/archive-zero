"""Synthesizes the Hauler fight sound effects (deterministic, seeded).

Writes the takes to art/source/audio/sfx/ and copies them to assets/audio/sfx/:
  container_crash.wav  a steel container hitting the ground: low boom, sheet-metal ring, rattle
  mech_slam.wav        the Hauler's arms hitting the ground: sub thump and gravel burst
  mech_step.wav        one heavy footstep with a hydraulic hiss
  armor_ricochet.wav   a round glancing off thick armour
  core_hit.wav         the mechanical arm on the exposed core: clang plus an electric crackle
  mech_power_down.wav  the Hauler shutting down: a falling whine and a last thud

Run: .venv/Scripts/python tools/boss_sfx.py
"""

from __future__ import annotations

import numpy as np

from pickup_sfx import RATE, band, clack, place, rng, write


def env(n: int, attack: float, decay: float) -> np.ndarray:
    t = np.arange(n) / RATE
    a = np.minimum(1.0, t / max(attack, 1e-4))
    return a * np.exp(-t * decay)


def thump(length: float, f0: float, f1: float, decay: float) -> np.ndarray:
    """Low sine with a falling pitch: the body of a heavy impact."""
    n = int(length * RATE)
    t = np.arange(n) / RATE
    freq = f1 + (f0 - f1) * np.exp(-t * 18)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    return np.sin(phase) * env(n, 0.002, decay)


def noise(length: float, low: float, high: float, attack: float, decay: float) -> np.ndarray:
    n = int(length * RATE)
    return band(rng.uniform(-1, 1, n), low, high) * env(n, attack, decay)


def container_crash() -> np.ndarray:
    out = np.zeros(int(1.4 * RATE))
    place(out, thump(1.0, 110, 38, 5), 0.0, 1.0)
    place(out, noise(0.6, 200, 3000, 0.002, 9), 0.0, 0.8)
    place(out, clack(1.2, 210, 4.5), 0.005, 0.55)  # sheet metal ringing
    place(out, clack(0.9, 330, 6), 0.02, 0.35)
    for k in range(7):  # loose bits rattling down
        place(out, clack(0.06, rng.uniform(1800, 3200), 90), 0.18 + k * 0.07 + rng.uniform(0, 0.03), 0.2)
    return out


def mech_slam() -> np.ndarray:
    out = np.zeros(int(0.9 * RATE))
    place(out, thump(0.8, 90, 30, 6), 0.0, 1.0)
    place(out, noise(0.5, 120, 1800, 0.001, 10), 0.0, 0.9)
    for k in range(9):  # gravel
        place(out, noise(0.05, 2000, 7000, 0.001, 80), 0.03 + k * 0.035 + rng.uniform(0, 0.02), 0.25)
    return out


def mech_step() -> np.ndarray:
    out = np.zeros(int(0.5 * RATE))
    place(out, thump(0.4, 75, 40, 12), 0.0, 1.0)
    place(out, clack(0.25, 140, 14), 0.0, 0.3)
    place(out, noise(0.3, 3000, 9000, 0.05, 8), 0.06, 0.18)  # hydraulic hiss
    return out


def armor_ricochet() -> np.ndarray:
    out = np.zeros(int(0.45 * RATE))
    place(out, clack(0.4, 2300, 14), 0.0, 1.0)
    n = int(0.3 * RATE)
    t = np.arange(n) / RATE
    whine = np.sin(2 * np.pi * np.cumsum(3800 - 2600 * t / t[-1]) / RATE) * env(n, 0.005, 9)
    place(out, whine, 0.01, 0.35)
    return out


def core_hit() -> np.ndarray:
    out = np.zeros(int(0.8 * RATE))
    place(out, clack(0.7, 420, 7), 0.0, 1.0)
    place(out, thump(0.4, 140, 60, 10), 0.0, 0.7)
    for k in range(14):  # crackle
        place(out, noise(0.015, 2500, 12000, 0.0005, 200), 0.02 + k * 0.03 + rng.uniform(0, 0.02), 0.5)
    n = int(0.5 * RATE)
    t = np.arange(n) / RATE
    buzz = np.sign(np.sin(2 * np.pi * 120 * t)) * env(n, 0.01, 6)
    place(out, band(buzz, 100, 3000), 0.03, 0.3)
    return out


def mech_power_down() -> np.ndarray:
    out = np.zeros(int(2.2 * RATE))
    n = int(1.6 * RATE)
    t = np.arange(n) / RATE
    freq = 520 * np.exp(-t * 1.6) + 40
    whine = (np.sin(2 * np.pi * np.cumsum(freq) / RATE) + 0.4 * np.sin(4 * np.pi * np.cumsum(freq) / RATE))
    whine *= np.minimum(1.0, t / 0.05) * np.exp(-t * 1.2)
    place(out, whine, 0.0, 0.5)
    place(out, thump(0.8, 80, 30, 5), 1.45, 1.0)
    place(out, noise(0.6, 150, 2500, 0.002, 7), 1.45, 0.7)
    return out


if __name__ == "__main__":
    write("container_crash", container_crash(), 0.8)
    write("mech_slam", mech_slam(), 0.8)
    write("mech_step", mech_step(), 0.6)
    write("armor_ricochet", armor_ricochet(), 0.5)
    write("core_hit", core_hit(), 0.8)
    write("mech_power_down", mech_power_down(), 0.7)
