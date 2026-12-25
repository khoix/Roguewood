#!/usr/bin/env python3
"""W21-14 original stings for the Nature League's celebrations (Claude, 2026-12-25); no
samples or third-party music. The Foundry set's renderer (tools/
author_foundry_celebration_stings.py) with the wood's own voices:
- "log": a hollow log struck low, its pitch settling over a soft thump;
- "bar": a wooden bar (a marimba's tuned partials), warm and short;
- "chirp": a small bird's note, a whistle that sweeps up and quivers;
- "leaves": a gust through dry leaves, noise in little uneven crackles;
- "horn": a woodland horn, round, with a slow bloom.
Same lengths as the other Leagues' stings and about their loudness.

Rebuild: python3 tools/author_nature_celebration_stings.py
"""
import hashlib
import json
import math
from pathlib import Path
import random
import struct
import wave

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/ui/alley_screen/nature"
RATE = 44100
PEAK = 16422  # -6 dBFS
TARGET_RMS_DBFS = -20.5
# A wooden bar's partials, tuned as a marimba's (1, 4, about 10), and their decays (1/s).
BAR = [(1.0, 7.0), (4.0, 16.0), (9.9, 34.0)]

# (length s, [(onset s, frequency Hz, length s, voice)])
SCORES = {
    # The log is struck, wooden bars run up a G major chord, and two birds answer over leaves.
    "strike": (0.85, [(0.00, 98.0, .3, "log"), (0.02, 0.0, .3, "leaves"), (0.04, 392.0, .4, "bar"), (0.12, 493.88, .4, "bar"),
                      (0.20, 587.33, .4, "bar"), (0.28, 783.99, .5, "bar"), (0.42, 2349.3, .09, "chirp"), (0.54, 2793.8, .12, "chirp")]),
    # A woodpecker's knock-knock on two bars, then one small chirp.
    "spare": (0.65, [(0.00, 523.25, .3, "bar"), (0.09, 523.25, .3, "bar"), (0.20, 783.99, .4, "bar"), (0.36, 2637.0, .11, "chirp")]),
    # A deep log, then the horn's call rises a fifth to C major with the bars; the birds take off.
    "boss_defeated": (1.25, [(0.00, 65.41, .4, "log"), (0.00, 261.63, .22, "horn"), (0.02, 523.25, .4, "bar"),
                             (0.26, 392.0, .7, "horn"), (0.26, 523.25, .7, "horn"), (0.26, 659.25, .7, "horn"),
                             (0.26, 98.0, .3, "log"), (0.28, 783.99, .5, "bar"), (0.40, 1046.5, .5, "bar"), (0.55, 0.0, .45, "leaves"),
                             (0.62, 2093.0, .08, "chirp"), (0.72, 2637.0, .08, "chirp"), (0.83, 3136.0, .12, "chirp")]),
}


def voice(kind, frequency, t, note_len, rng, state):
    if kind == "bar":
        tap = rng.uniform(-1, 1) * math.exp(-t * 500.0) * 0.12
        return sum(math.sin(math.tau * frequency * ratio * t) * math.exp(-t * decay) / ratio for ratio, decay in BAR) * 0.42 + tap
    if kind == "log":
        # The pitch settles by a quarter over the first tenth of a second; an octave and a
        # bit above it rings the hollow.
        phase = state.get("phase", 0.0) + math.tau * frequency * (1.25 - 0.25 * min(1.0, t / 0.1)) / RATE
        state["phase"] = phase
        state["low"] = state.get("low", 0.0) * 0.92 + rng.uniform(-1, 1) * 0.08
        hollow = math.sin(phase * 2.3) * 0.45 * math.exp(-t * 22.0)
        return (math.sin(phase) * 0.8 + hollow + state["low"] * 1.4 * math.exp(-t * 40.0)) * math.exp(-t * 10.0)
    if kind == "chirp":
        if t >= note_len:
            return 0.0
        u = t / note_len
        sweep = 0.86 + 0.2 * math.sin(math.pi * 0.62 * u) + 0.012 * math.sin(math.tau * 45.0 * t)
        phase = state.get("phase", 0.0) + math.tau * frequency * sweep / RATE
        state["phase"] = phase
        return math.sin(phase) * math.sin(math.pi * u) ** 0.7 * 0.17
    if kind == "leaves":
        if t >= note_len + 0.2:
            return 0.0
        noise = rng.uniform(-1, 1)
        state["low"] = state.get("low", 0.0) * 0.6 + noise * 0.4
        # Each leaf's crackle: now and then a grain, dying in a few milliseconds.
        state["grain"] = state.get("grain", 0.0) * 0.994 + (rng.random() if rng.random() < 0.0035 else 0.0)
        swell = math.sin(math.pi * min(1.0, t / (note_len + 0.2)))
        return (noise - state["low"]) * swell * (0.05 + 0.16 * min(1.0, state["grain"]))
    if kind == "horn":
        attack = min(1.0, t / 0.045)
        release = 1.0 if t < note_len else math.exp(-(t - note_len) * 14.0)
        phase = state.get("phase", 0.0) + math.tau * frequency * (1.0 - 0.015 * math.exp(-t * 25.0)) / RATE
        state["phase"] = phase
        bloom = 0.5 + 0.5 * min(1.0, t / 0.2)  # the upper partials open after the note does
        tone = math.sin(phase) + bloom * (0.5 * math.sin(2 * phase) + 0.25 * math.sin(3 * phase) + 0.1 * math.sin(4 * phase))
        return attack * release * tone * 0.12
    return 0.0


def render(event, length, notes):
    rng = random.Random("roguewood.w21-14." + event)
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
    return {"id": "sound.celebration.nature." + event, "path": str(path.relative_to(ROOT)),
            "seconds": length, "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            "peak_dbfs": round(20 * math.log10(PEAK * gain / 32768), 2),
            "rms_dbfs": round(20 * math.log10(rms * gain), 2)}


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    print(json.dumps([render(event, *score) for event, score in SCORES.items()], indent=2))
