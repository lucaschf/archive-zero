"""Synthesizes the game's music (deterministic).

intro_theme: a short, calm chiptune loop for the opening illustration.

Square-wave lead with a soft echo, triangle bass arpeggio, a quiet noise hi-hat.
A minor, 16 bars at 96 bpm (40 s), written so the last bar leads back into the first.
The track is rendered twice and the second pass kept, so echo tails wrap and the loop
is seamless.

act1_ambient: a distant, sparse loop for Act I gameplay, meant to sit very low in the
mix: a slow minor pad, wind, a low drone and, now and then, a few notes of the intro
theme far away in a long echo. 64 s.

Writes art/source/audio/music/<track>.wav and copies them to assets/audio/music/.
Run: .venv/Scripts/python tools/music_synth.py
"""

from __future__ import annotations

import shutil
import wave
from pathlib import Path

import numpy as np

RATE = 22050
BPM = 96
BEAT = 60.0 / BPM
ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "art" / "source" / "audio" / "music"
TARGET = ROOT / "assets" / "audio" / "music"
rng = np.random.default_rng(1985)

NOTES = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}

# One string per bar, four quarter-note slots: a note, "-" to hold, "." for rest.
MELODY = [
    "A4 - C5 E5", "F5 - E5 C5", "E5 - D5 C5", "D5 - - .",
    "A4 - C5 E5", "A5 - G5 F5", "F5 E5 D5 F5", "E5 - - .",
    "C6 - B5 A5", "A5 - G5 F5", "G5 - E5 C5", "D5 - B4 D5",
    "E5 - A5 -", "C6 - A5 F5", "D5 F5 A5 G5", "E5 - G#4 B4",
]
# Bass root per bar; the arpeggio is root, fifth, octave, fifth in eighth notes.
CHORDS = ["A2", "F2", "C3", "G2", "A2", "F2", "D2", "E2"] * 2


def freq(name: str) -> float:
    pitch, octave = name[:-1], int(name[-1])
    midi = 12 * (octave + 1) + NOTES[pitch]
    return 440.0 * 2 ** ((midi - 69) / 12)


def envelope(n: int, attack: float, release: float, sustain: float = 0.7) -> np.ndarray:
    a, r = max(1, int(attack * RATE)), max(1, int(release * RATE))
    env = np.full(n, sustain)
    env[: min(a, n)] = np.linspace(0, 1, min(a, n))
    decay = min(int(0.08 * RATE), n - a) if n > a else 0
    if decay > 0:
        env[a : a + decay] = np.linspace(1, sustain, decay)
    env[-min(r, n) :] *= np.linspace(1, 0, min(r, n))
    return env


def square(f: float, n: int, duty: float = 0.25) -> np.ndarray:
    phase = (np.arange(n) * f / RATE) % 1.0
    return np.where(phase < duty, 1.0, -1.0)


def triangle(f: float, n: int) -> np.ndarray:
    phase = (np.arange(n) * f / RATE) % 1.0
    return 4 * np.abs(phase - 0.5) - 1


def render_pass() -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    bars = len(MELODY)
    total = int(bars * 4 * BEAT * RATE)
    lead = np.zeros(total)
    bass = np.zeros(total)
    hats = np.zeros(total)
    # Lead: notes hold through "-" slots.
    events: list[tuple[int, int, str]] = []
    for b, bar in enumerate(MELODY):
        for s, token in enumerate(bar.split()):
            slot = b * 4 + s
            if token == "-":
                if events:
                    start, length, note = events[-1]
                    events[-1] = (start, length + 1, note)
            elif token == ".":
                events.append((slot, 0, ""))
            else:
                events.append((slot, 1, token))
    for slot, length, note in events:
        if not note:
            continue
        start, n = int(slot * BEAT * RATE), int(length * BEAT * RATE)
        lead[start : start + n] += square(freq(note), n) * envelope(n, 0.01, 0.12)
    # Bass arpeggio in eighth notes.
    eighth = BEAT / 2
    for b, root in enumerate(CHORDS):
        f0 = freq(root)
        for i, ratio in enumerate([1.0, 1.5, 2.0, 1.5] * 2):
            start, n = int((b * 4 * BEAT + i * eighth) * RATE), int(eighth * RATE)
            bass[start : start + n] += triangle(f0 * ratio, n) * envelope(n, 0.005, 0.05, 0.8)
    # Soft closed hat on the off-beats.
    hat_n = int(0.04 * RATE)
    for k in range(bars * 4):
        start = int((k + 0.5) * BEAT * RATE)
        hats[start : start + hat_n] += rng.uniform(-1, 1, hat_n) * np.exp(-np.linspace(0, 8, hat_n))
    return lead, bass, hats


def echo(x: np.ndarray) -> np.ndarray:
    """Dotted-eighth echo with three repeats."""
    delay = int(0.75 * BEAT * RATE)
    out = x.copy()
    for k in range(1, 4):
        out[delay * k :] += x[: -delay * k] * (0.35**k)
    return out


def low_pass(x: np.ndarray, k: float = 0.35) -> np.ndarray:
    """One-pole low-pass to take the edge off the square wave."""
    out = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += k * (v - acc)
        out[i] = acc
    return out


def write(name: str, out: np.ndarray, peak: float) -> None:
    out = out / (np.abs(out).max() + 1e-9) * peak
    SOURCE.mkdir(parents=True, exist_ok=True)
    TARGET.mkdir(parents=True, exist_ok=True)
    path = SOURCE / f"{name}.wav"
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((out * 32767).astype("<i2").tobytes())
    shutil.copy(path, TARGET / path.name)
    print(f"{path.relative_to(ROOT)}  {out.size / RATE:.1f}s")


def intro_theme() -> np.ndarray:
    lead, bass, hats = render_pass()
    # Render two loops back to back and keep the second: the echo and the filter state
    # spill over from the end of the first, so the loop point is seamless.
    mix = echo(np.tile(lead, 2)) * 0.32 + np.tile(bass, 2) * 0.42 + np.tile(hats, 2) * 0.05
    return low_pass(mix)[lead.size :]


# Act I ambient: one chord every 8 s, a motif fragment on some of them.
AMBIENT_CHORDS = [
    ["A2", "E3", "C4"], ["F2", "C3", "A3"], ["E2", "B2", "G3"], ["D2", "A2", "F3"],
    ["A2", "E3", "C4"], ["F2", "C3", "A3"], ["D2", "A2", "F3"], ["E2", "B2", "G#3"],
]
AMBIENT_MOTIFS = {0: ["A4", "C5", "E5"], 3: ["D5", "C5"], 5: ["A5", "G5", "F5"], 7: ["E5", "B4"]}
CHORD_TIME = 8.0


def act1_ambient() -> np.ndarray:
    n = int(len(AMBIENT_CHORDS) * CHORD_TIME * RATE)
    pad = np.zeros(n)
    motif = np.zeros(n)
    seg = int(CHORD_TIME * RATE)
    # Pads overlap their neighbours so chords melt into each other.
    for i, chord in enumerate(AMBIENT_CHORDS):
        start = i * seg
        length = int(seg * 1.4)
        t = np.arange(length) / RATE
        env = np.sin(np.pi * np.clip(t / (length / RATE), 0, 1)) ** 1.5
        voice = sum(triangle(freq(note), length) + 0.6 * triangle(freq(note) * 1.004, length) for note in chord)
        idx = (start + np.arange(length)) % n  # wraps, so the loop point is seamless
        np.add.at(pad, idx, voice * env)
        for k, note in enumerate(AMBIENT_MOTIFS.get(i, [])):
            m_len = int(1.6 * RATE)
            m_start = start + int((2.0 + k * 1.2) * RATE)
            m = square(freq(note), m_len, 0.125) * envelope(m_len, 0.03, 1.2, 0.5)
            np.add.at(motif, (m_start + np.arange(m_len)) % n, m)
    drone = triangle(freq("A1"), n) * (0.8 + 0.2 * np.sin(np.linspace(0, 2 * np.pi * 4, n)))
    wind = rng.uniform(-1, 1, n)
    wind_gain = 0.5 + 0.5 * np.sin(np.linspace(0, 2 * np.pi * 3, n) + 1.0)
    # Far away: long echo on the motif, all of it rendered twice so tails wrap.
    delay = int(0.9 * RATE)
    m2 = np.tile(motif, 2)
    spaced = m2.copy()
    for k in range(1, 6):
        spaced[delay * k :] += m2[: -delay * k] * (0.5**k)
    spaced = low_pass(spaced, 0.12)[n:]
    pad = low_pass(np.tile(pad, 2), 0.05)[n:]
    wind = low_pass(low_pass(np.tile(wind, 2), 0.02), 0.02)[n:] * wind_gain
    drone = low_pass(np.tile(drone, 2), 0.05)[n:]
    def norm(x: np.ndarray) -> np.ndarray:
        return x / (np.abs(x).max() + 1e-9)
    return norm(pad) * 0.45 + norm(drone) * 0.25 + norm(wind) * 0.18 + norm(spaced) * 0.22


def main() -> None:
    write("intro_theme", intro_theme(), 0.8)
    write("act1_ambient", act1_ambient(), 0.8)


if __name__ == "__main__":
    main()
