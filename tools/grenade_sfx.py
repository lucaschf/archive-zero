"""Synthesizes the grenade sound effects (deterministic, seeded).

Writes the takes to art/source/audio/sfx/ and copies them to assets/audio/sfx/:
  grenade_pin.wav        the pin pulled and the lever cocked: two small metal clicks
  grenade_throw.wav      the arm swinging: a short airy whoosh
  grenade_bounce.wav     the grenade hitting concrete: a dull clink
  grenade_explosion.wav  the blast: sub boom, crack, shrapnel and falling debris
  grenade_pickup.wav     a pouch of grenades picked up: cloth rustle and a metal knock

Run: .venv/Scripts/python tools/grenade_sfx.py
"""

from __future__ import annotations

import numpy as np

from boss_sfx import env, noise, thump
from pickup_sfx import RATE, clack, place, rng, write


def grenade_pin() -> np.ndarray:
    out = np.zeros(int(0.35 * RATE))
    place(out, clack(0.06, 3400, 70), 0.0, 0.8)
    place(out, noise(0.05, 4000, 10000, 0.001, 60), 0.0, 0.3)  # ring sliding out
    place(out, clack(0.08, 2100, 50), 0.16, 1.0)  # lever spring
    return out


def grenade_throw() -> np.ndarray:
    n = int(0.32 * RATE)
    t = np.arange(n) / RATE
    swell = np.sin(np.pi * t / t[-1]) ** 2
    whoosh = noise(0.32, 300, 2200, 0.001, 0.0) * swell
    return whoosh


def grenade_bounce() -> np.ndarray:
    out = np.zeros(int(0.3 * RATE))
    place(out, clack(0.2, 1250, 28), 0.0, 1.0)
    place(out, thump(0.12, 220, 120, 40), 0.0, 0.6)
    place(out, noise(0.05, 1500, 6000, 0.001, 90), 0.0, 0.4)  # grit
    return out


def grenade_explosion() -> np.ndarray:
    out = np.zeros(int(2.0 * RATE))
    place(out, thump(1.6, 95, 28, 3.2), 0.0, 1.0)
    place(out, noise(0.12, 800, 12000, 0.0005, 30), 0.0, 1.0)  # crack
    place(out, noise(1.4, 80, 1400, 0.004, 3.5), 0.0, 0.9)  # rumble
    for k in range(18):  # shrapnel and debris falling back
        at = 0.08 + k * 0.06 + rng.uniform(0, 0.05)
        place(out, clack(0.05, rng.uniform(1500, 4200), 110), at, 0.35 * np.exp(-k / 12))
        place(out, noise(0.04, 2500, 8000, 0.001, 120), at, 0.15)
    return out


def grenade_pickup() -> np.ndarray:
    out = np.zeros(int(0.4 * RATE))
    n = int(0.18 * RATE)
    place(out, noise(0.18, 1500, 6000, 0.01, 18) * env(n, 0.01, 0.0), 0.0, 0.4)  # pouch
    place(out, clack(0.15, 900, 30), 0.08, 0.9)
    place(out, clack(0.12, 1350, 35), 0.13, 0.6)
    return out


if __name__ == "__main__":
    write("grenade_pin", grenade_pin(), 0.5)
    write("grenade_throw", grenade_throw(), 0.45)
    write("grenade_bounce", grenade_bounce(), 0.6)
    write("grenade_explosion", grenade_explosion(), 0.9)
    write("grenade_pickup", grenade_pickup(), 0.6)
