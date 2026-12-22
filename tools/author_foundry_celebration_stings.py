#!/usr/bin/env python3
"""W20-11 original stings for the Foundry League's celebrations (Claude, 2026-12-21);
no samples or third-party music. The Spectral set's renderer (tools/
author_spectral_celebration_stings.py) with a foundry's voices:
- "thud": a drop hammer landing, a low tone falling in pitch over a short burst of noise;
- "anvil": a struck anvil, a few inharmonic metal partials over a bright click;
- "hiss": a jet of steam, high noise that swells and dies;
- "whistle": the works' steam whistle, breathy pipe tones that bend up into pitch;
- "bell": the shift bell, a struck bell's partials.
Same lengths as the House, Neon, Salvage, Royal and Spectral stings and about their loudness.

Rebuild: python3 tools/author_foundry_celebration_stings.py
"""
import hashlib
import json
import math
from pathlib import Path
import random
import struct
import wave

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/ui/alley_screen/foundry"
RATE = 44100
PEAK = 16422  # -6 dBFS
TARGET_RMS_DBFS = -20.5
# An anvil's partials (free-bar ratios) and their decay rates (1/s).
ANVIL = [(1.0, 5.0), (2.76, 8.0), (5.40, 13.0), (8.93, 20.0)]
BELL = [(0.5, 2.0), (1.0, 2.6), (1.19, 3.4), (1.5, 4.0), (2.0, 5.0), (2.74, 6.5)]

# (length s, [(onset s, frequency Hz, length s, voice)])
SCORES = {
    # The drop hammer lands on an anvil's ring, then a quick whistle blast (D major) and steam.
    "strike": (0.85, [(0.00, 70.0, .3, "thud"), (0.02, 880.0, .6, "anvil"), (0.12, 0.0, .25, "hiss"),
                      (0.34, 587.33, .32, "whistle"), (0.34, 739.99, .32, "whistle"), (0.34, 880.0, .32, "whistle")]),
    # Two hammer taps on the anvil a fourth apart, then a breath of steam.
    "spare": (0.65, [(0.00, 1046.5, .3, "anvil_light"), (0.16, 1396.9, .35, "anvil_light"), (0.30, 0.0, .2, "hiss")]),
    # A big blow on the anvil and the shift bell, then the steam whistle's chord (A major) with steam.
    "boss_defeated": (1.25, [(0.00, 60.0, .35, "thud"), (0.02, 660.0, .8, "anvil"), (0.04, 220.0, 1.0, "bell"),
                             (0.32, 440.0, .62, "whistle"), (0.32, 554.37, .62, "whistle"), (0.32, 659.25, .62, "whistle"),
                             (0.88, 0.0, .25, "hiss")]),
}


def voice(kind, frequency, t, note_len, rng, state):
    if kind in ("anvil", "anvil_light"):
        gain = 0.32 if kind == "anvil" else 0.22
        click = rng.uniform(-1, 1) * math.exp(-t * 400.0) * 0.4
        return sum(math.sin(math.tau * frequency * ratio * t) * math.exp(-t * decay) / ratio for ratio, decay in ANVIL) * gain + click
    if kind == "bell":
        return sum(math.sin(math.tau * frequency * ratio * t) * math.exp(-t * decay) / (1 + ratio) for ratio, decay in BELL) * 0.4
    if kind == "thud":
        # A pitch falling to two thirds over the first tenth of a second, and a low noise burst.
        phase = state.get("phase", 0.0) + math.tau * frequency * (1.0 - 0.33 * min(1.0, t / 0.1)) / RATE
        state["phase"] = phase
        state["low"] = state.get("low", 0.0) * 0.9 + rng.uniform(-1, 1) * 0.1
        return (math.sin(phase) * 0.9 + state["low"] * 1.5 * math.exp(-t * 30.0)) * math.exp(-t * 9.0)
    if kind == "hiss":
        if t >= note_len + 0.2:
            return 0.0
        # White noise less a one-pole low-pass of itself: a high, airy hiss.
        noise = rng.uniform(-1, 1)
        state["low"] = state.get("low", 0.0) * 0.7 + noise * 0.3
        swell = math.sin(math.pi * min(1.0, t / (note_len + 0.2)))
        return (noise - state["low"]) * swell * 0.22
    if kind == "whistle":
        attack = min(1.0, t / 0.05)
        release = 1.0 if t < note_len else math.exp(-(t - note_len) * 12.0)
        bend = 1.0 - 0.04 * math.exp(-t * 18.0)  # a steam whistle comes up into its pitch
        phase = state.get("phase", 0.0) + math.tau * frequency * bend / RATE
        state["phase"] = phase
        tone = math.sin(phase) + 0.3 * math.sin(2 * phase) + 0.12 * math.sin(3 * phase)
        breath = rng.uniform(-1, 1) * 0.12
        return attack * release * (tone + breath) * 0.11
    return 0.0


def render(event, length, notes):
    rng = random.Random("roguewood.w20-11." + event)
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
    return {"id": "sound.celebration.foundry." + event, "path": str(path.relative_to(ROOT)),
            "seconds": length, "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            "peak_dbfs": round(20 * math.log10(PEAK * gain / 32768), 2),
            "rms_dbfs": round(20 * math.log10(rms * gain), 2)}


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    print(json.dumps([render(event, *score) for event, score in SCORES.items()], indent=2))
