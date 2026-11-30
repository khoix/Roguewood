#!/usr/bin/env python3
"""UI-A9-S original stings for the Salvage League's celebrations (Claude, 2026-11-30);
no samples or third-party music.

Rebuild: python3 tools/author_salvage_celebration_stings.py
Mono signed 16-bit PCM, 44.1 kHz, peak at most -6 dBFS, deterministic (a seeded noise source
per event). The yard's voices:
- "clang": struck metal, a few inharmonic partials (an anvil or a girder), each
  decaying at its own rate;
- "ratchet": quick clicks of filtered noise (a wrench, a crane's pawl);
- "brass": a warm sawtooth-ish chord tone that swells, for the win;
- "thud": a low sine drop (the press coming down).
Same lengths as the House and Neon stings (UI-A9-H, UI-A9-N), and about their loudness
(a soft clip lifts each to about -20 dBFS RMS under the -6 dBFS peak).
"""
import hashlib
import json
import math
from pathlib import Path
import random
import struct
import wave

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/ui/alley_screen/salvage"
RATE = 44100
PEAK = 16422  # -6 dBFS
TARGET_RMS_DBFS = -20.5
# Partials of struck steel, as ratios of the fundamental, with their decay rates (1/s).
CLANG = [(1.0, 9.0), (2.76, 12.0), (5.40, 18.0), (8.93, 26.0)]

# (length s, [(onset s, frequency Hz, length s, voice)])
SCORES = {
    # The press thuds, a big clang rings, then a short rising brass call (G, B, D, G).
    "strike": (0.85, [(0.00, 55.0, .25, "thud"), (0.02, 196.0, .7, "clang"),
                      (0.22, 392.0, .12, "brass"), (0.30, 493.88, .12, "brass"), (0.38, 587.33, .12, "brass"),
                      (0.46, 783.99, .32, "brass")]),
    # A ratchet, then two bright clangs, a fourth apart.
    "spare": (0.65, [(0.00, 0.0, .18, "ratchet"), (0.18, 523.25, .35, "clang"), (0.30, 698.46, .3, "clang")]),
    # A heavy thud and a falling clang (the rival's pile collapsing), then a held major
    # brass chord that swells (D major).
    "boss_defeated": (1.25, [(0.00, 49.0, .35, "thud"), (0.02, 146.83, .5, "clang"), (0.12, 110.0, .4, "clang"),
                             (0.35, 293.66, .8, "brass"), (0.35, 369.99, .8, "brass"), (0.35, 440.00, .8, "brass"),
                             (0.35, 587.33, .8, "brass")]),
}


def voice(kind, frequency, t, note_len, rng):
    if kind == "clang":
        return sum(math.sin(math.tau * frequency * ratio * t) * math.exp(-t * decay) for ratio, decay in CLANG) * 0.35
    if kind == "thud":
        f = frequency * (1.0 + 1.5 * math.exp(-t * 20.0))  # a pitch drop on the hit
        return math.sin(math.tau * f * t) * math.exp(-t * 8.0) * 0.45
    if kind == "brass":
        attack = min(1.0, t / 0.04)
        release = 1.0 if t < note_len else math.exp(-(t - note_len) * 18.0)
        tone = sum(math.sin(math.tau * frequency * k * t) / k for k in range(1, 7))  # sawtooth-ish
        vibrato = 1.0 + 0.004 * math.sin(math.tau * 5.5 * t)
        return attack * release * tone * 0.16 * vibrato
    if kind == "ratchet":
        click = (t * 28.0) % 1.0  # 28 clicks a second
        return rng.uniform(-1, 1) * math.exp(-click * 40.0) * 0.3 if t < note_len else 0.0
    return 0.0


def render(event, length, notes):
    rng = random.Random("roguewood.ui-a9-s." + event)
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
    return {"id": "sound.celebration.salvage." + event, "path": str(path.relative_to(ROOT)),
            "seconds": length, "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            "peak_dbfs": round(20 * math.log10(PEAK * gain / 32768), 2)}


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    print(json.dumps([render(event, *score) for event, score in SCORES.items()], indent=2))
