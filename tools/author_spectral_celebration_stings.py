#!/usr/bin/env python3
"""W19-10a original stings for the Spectral League's celebrations (Claude, 2026-12-12);
no samples or third-party music. The Royal set's renderer (tools/
author_royal_celebration_stings.py) with a haunted manor's voices:
- "glass": a glass harmonica, pure tones with a soft attack and a slow tremolo;
- "celesta": a small icy bell, bright and quick to fade;
- "choir": a soft wordless voice, a few partials with a slow swell and vibrato;
- "wind": a breath of filtered noise that swells and falls (a draught in the hall);
- "toll": a deep struck bell (the manor's clock).
Same lengths as the House, Neon, Salvage and Royal stings and about their loudness.

Rebuild: python3 tools/author_spectral_celebration_stings.py
"""
import hashlib
import json
import math
from pathlib import Path
import random
import struct
import wave

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/ui/alley_screen/spectral"
RATE = 44100
PEAK = 16422  # -6 dBFS
TARGET_RMS_DBFS = -20.5
# Partials of a bell, as ratios of the fundamental, with their decay rates (1/s).
CELESTA = [(1.0, 6.0), (2.0, 9.0), (3.0, 14.0), (4.1, 20.0)]
TOLL = [(0.5, 1.5), (1.0, 2.2), (1.19, 3.0), (1.5, 3.5), (2.0, 4.5), (2.74, 6.0)]

# (length s, [(onset s, frequency Hz, length s, voice)])
SCORES = {
    # A breath of wind, then a rising glass arpeggio (A minor, E, A, C, E) over a celesta.
    "strike": (0.85, [(0.00, 0.0, .3, "wind"), (0.10, 440.00, .5, "glass"), (0.20, 659.25, .45, "glass"),
                      (0.30, 880.00, .4, "glass"), (0.40, 1046.5, .4, "glass"), (0.44, 1318.5, .4, "celesta")]),
    # Two celesta notes a fifth apart, the second echoed softer.
    "spare": (0.65, [(0.00, 1174.66, .3, "celesta"), (0.14, 1760.0, .3, "celesta"), (0.30, 1760.0, .3, "celesta_echo"),
                     (0.05, 587.33, .5, "glass")]),
    # The clock's toll, then a choir chord that swells from A minor to A major, with wind.
    "boss_defeated": (1.25, [(0.00, 110.0, 1.0, "toll"), (0.05, 0.0, .5, "wind"),
                             (0.30, 220.00, .4, "choir"), (0.30, 261.63, .4, "choir"), (0.30, 329.63, .4, "choir"),
                             (0.68, 220.00, .5, "choir"), (0.68, 277.18, .5, "choir"), (0.68, 329.63, .5, "choir"),
                             (0.70, 1318.5, .4, "celesta")]),
}


def voice(kind, frequency, t, note_len, rng, state):
    if kind in ("celesta", "celesta_echo"):
        gain = 0.3 if kind == "celesta" else 0.14
        return sum(math.sin(math.tau * frequency * ratio * t) * math.exp(-t * decay) / ratio for ratio, decay in CELESTA) * gain
    if kind == "toll":
        return sum(math.sin(math.tau * frequency * ratio * t) * math.exp(-t * decay) / (1 + ratio) for ratio, decay in TOLL) * 0.55
    if kind == "glass":
        attack = min(1.0, t / 0.06)
        release = 1.0 if t < note_len else math.exp(-(t - note_len) * 10.0)
        tremolo = 1.0 + 0.2 * math.sin(math.tau * 5.5 * t)
        tone = math.sin(math.tau * frequency * t) + 0.25 * math.sin(math.tau * frequency * 2.0 * t)
        return attack * release * tremolo * tone * 0.16
    if kind == "choir":
        attack = min(1.0, t / 0.12)
        release = 1.0 if t < note_len else math.exp(-(t - note_len) * 8.0)
        vibrato = 1.0 + 0.006 * math.sin(math.tau * 5.0 * t)
        tone = sum(math.sin(math.tau * frequency * k * vibrato * t) * w for k, w in [(1, 1.0), (2, 0.5), (3, 0.3), (4, 0.12)])
        return attack * release * tone * 0.1
    if kind == "wind":
        if t >= note_len + 0.2:
            return 0.0
        # A one-pole low-pass over white noise, swelling then fading.
        state["wind"] = state.get("wind", 0.0) * 0.96 + rng.uniform(-1, 1) * 0.04
        swell = math.sin(math.pi * min(1.0, t / (note_len + 0.2)))
        return state["wind"] * swell * 2.2
    return 0.0


def render(event, length, notes):
    rng = random.Random("roguewood.w19-10a." + event)
    samples = [0.0] * round(length * RATE)
    for onset, frequency, note_len, kind in notes:
        state = {}
        start = round(onset * RATE)
        end = min(len(samples), start + round((note_len + 0.25) * RATE))
        for i in range(start, end):
            t = (i - start) / RATE
            samples[i] += voice(kind, frequency, t, note_len, rng, state)
    for i in range(len(samples)):
        samples[i] *= min(1.0, (len(samples) - 1 - i) / (RATE * .06))  # no click at the end
    # The Royal set's gentle soft clip (tanh): near the House set's loudness (about
    # -20 dBFS RMS) under the same -6 dBFS peak.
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
    return {"id": "sound.celebration.spectral." + event, "path": str(path.relative_to(ROOT)),
            "seconds": length, "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            "peak_dbfs": round(20 * math.log10(PEAK * gain / 32768), 2),
            "rms_dbfs": round(20 * math.log10(rms * gain), 2)}


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    print(json.dumps([render(event, *score) for event, score in SCORES.items()], indent=2))
