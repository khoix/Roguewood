#!/usr/bin/env python3
"""E22-L04 original stings for the Royal League's celebrations (Claude, 2026-12-08);
no samples or third-party music. The Salvage set's renderer (tools/
author_salvage_celebration_stings.py) with a court's voices:
- "brass": a warm trumpet-like tone that swells (the fanfares);
- "bell": a bright struck bell, a few near-harmonic partials (a palace chime);
- "timpani": a tuned low drum with a quick pitch drop;
- "roll": a snare roll of filtered noise.
Same lengths as the House, Neon and Salvage stings and about their loudness.

Rebuild: python3 tools/author_royal_celebration_stings.py
"""
import hashlib
import json
import math
from pathlib import Path
import random
import struct
import wave

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/ui/alley_screen/royal"
RATE = 44100
PEAK = 16422  # -6 dBFS
TARGET_RMS_DBFS = -20.5
# Partials of a bell, as ratios of the fundamental, with their decay rates (1/s).
BELL = [(1.0, 3.5), (2.0, 5.0), (2.4, 7.0), (3.0, 9.0), (4.2, 14.0)]

# (length s, [(onset s, frequency Hz, length s, voice)])
SCORES = {
    # A timpani hit, then a rising trumpet call (C, E, G, high C) over a bell.
    "strike": (0.85, [(0.00, 65.41, .3, "timpani"), (0.02, 1046.5, .6, "bell"),
                      (0.14, 523.25, .1, "brass"), (0.24, 659.25, .1, "brass"), (0.34, 783.99, .1, "brass"),
                      (0.44, 1046.5, .34, "brass")]),
    # A short roll, then two bells a fifth apart.
    "spare": (0.65, [(0.00, 0.0, .16, "roll"), (0.16, 783.99, .4, "bell"), (0.28, 1174.66, .35, "bell")]),
    # A roll and a timpani, then a held F major brass chord that swells, with a bell.
    "boss_defeated": (1.25, [(0.00, 0.0, .3, "roll"), (0.30, 87.31, .4, "timpani"), (0.32, 698.46, .8, "bell"),
                             (0.35, 349.23, .8, "brass"), (0.35, 440.00, .8, "brass"), (0.35, 523.25, .8, "brass"),
                             (0.35, 698.46, .8, "brass")]),
}


def voice(kind, frequency, t, note_len, rng):
    if kind == "bell":
        return sum(math.sin(math.tau * frequency * ratio * t) * math.exp(-t * decay) / ratio for ratio, decay in BELL) * 0.3
    if kind == "timpani":
        f = frequency * (1.0 + 0.5 * math.exp(-t * 25.0))
        return (math.sin(math.tau * f * t) + 0.4 * math.sin(math.tau * f * 1.5 * t)) * math.exp(-t * 5.0) * 0.4
    if kind == "brass":
        attack = min(1.0, t / 0.03)
        release = 1.0 if t < note_len else math.exp(-(t - note_len) * 16.0)
        tone = sum(math.sin(math.tau * frequency * k * t) / (k ** 0.8) for k in range(1, 8))
        vibrato = 1.0 + 0.005 * math.sin(math.tau * 6.0 * t)
        return attack * release * tone * 0.13 * vibrato
    if kind == "roll":
        hit = (t * 32.0) % 1.0
        return rng.uniform(-1, 1) * (0.4 + 0.6 * math.exp(-hit * 12.0)) * 0.22 if t < note_len else 0.0
    return 0.0


def render(event, length, notes):
    rng = random.Random("roguewood.e22-l04." + event)
    samples = [0.0] * round(length * RATE)
    for onset, frequency, note_len, kind in notes:
        start = round(onset * RATE)
        end = min(len(samples), start + round((note_len + 0.25) * RATE))
        for i in range(start, end):
            t = (i - start) / RATE
            samples[i] += voice(kind, frequency, t, note_len, rng)
    for i in range(len(samples)):
        samples[i] *= min(1.0, (len(samples) - 1 - i) / (RATE * .06))  # no click at the end
    # A gentle soft clip (tanh) brings the loudness near the House set's (about -20 dBFS
    # RMS) under the same -6 dBFS peak: the struck metal's sharp onset would otherwise set
    # the level and leave the rest quiet.
    peak = max(abs(x) for x in samples)
    drive = 0.3
    for _ in range(40):
        shaped = [math.tanh(drive * x / peak) for x in samples]
        top = max(abs(x) for x in shaped)
        rms = math.sqrt(sum(x * x for x in shaped) / len(shaped)) / top * PEAK / 32768
        if 20 * math.log10(rms) >= TARGET_RMS_DBFS:
            break
        drive *= 1.15
    gain = min(1.0, 10 ** ((TARGET_RMS_DBFS - 20 * math.log10(rms)) / 20))  # never louder than the target
    pcm = b"".join(struct.pack("<h", round(x / top * PEAK * gain)) for x in shaped)
    path = OUT / (event + ".wav")
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(pcm)
    return {"id": "sound.celebration.royal." + event, "path": str(path.relative_to(ROOT)),
            "seconds": length, "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            "peak_dbfs": round(20 * math.log10(PEAK * gain / 32768), 2)}


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    print(json.dumps([render(event, *score) for event, score in SCORES.items()], indent=2))
