#!/usr/bin/env python3
"""ASTRA-WORLD-3 (Claude, 2026-12-21; owner: "Maybe animate a dart hitting the dart
board, including the sound, when the player achieves the target."): the dart's
sound for Around The World. Original and procedural, no recordings or samples.

Rebuild: python3 tools/author_world_sounds.py
Mono signed 16-bit PCM, 22.05 kHz (as the foley), peaks at -6.4 dBFS as the item
sounds; a short hit, so its RMS sits lower; deterministic (a seeded noise source).

world_dart.wav (0.62 s): a short airy whoosh as the dart flies (0 to 0.24 s), then
at IMPACT (0.24 s) the hit: a sharp tick of the steel point, a dull sisal thud and
a low wooden knock, and the barrel's quick wobble ringing out.
The board's flight animation lands at the same IMPACT (world_board.gd FLIGHT).
"""
import hashlib
import json
import math
from pathlib import Path
import random
import struct
import wave

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/audio"
RATE = 22050
PEAK = 15500  # about -6.4 dBFS, the ceiling
RMS = 10 ** (-21 / 20) * 32768
IMPACT = 0.24


def dart():
    rng = random.Random("roguewood.astra-world-3.dart")
    out = []
    low = band = 0.0
    for i in range(round(0.62 * RATE)):
        t = i / RATE
        n = rng.uniform(-1, 1)
        # A band of noise for the air: a one-pole high-pass of a low-passed source,
        # swelling as the dart nears and cut at the hit.
        low = low * 0.55 + n * 0.45
        band = low - band * 0.6
        v = 0.0
        if t < IMPACT:
            swell = (t / IMPACT) ** 2.2
            v += 0.6 * band * swell
        else:
            u = t - IMPACT
            v += 0.4 * n * math.exp(-u * 900.0)  # the point's tick
            v += 0.6 * low * math.exp(-u * 70.0)  # the sisal thud
            v += (0.75 * math.sin(math.tau * 180.0 * u) + 0.3 * math.sin(math.tau * 491.0 * u)) * math.exp(-u * 38.0)  # the knock
            wobble = 0.5 + 0.5 * math.sin(math.tau * 22.0 * u)
            v += 0.16 * wobble * math.sin(math.tau * 1320.0 * u) * math.exp(-u * 9.0)  # the barrel rings
        out.append(v)
    return out


SOUNDS = {"world_dart": dart}


def write(name, samples):
    fade = round(0.01 * RATE)
    for i in range(fade):
        samples[-1 - i] *= i / fade
    rms_now = math.sqrt(sum(x * x for x in samples) / len(samples))
    gain = min(RMS / rms_now, PEAK / max(abs(x) for x in samples))
    pcm = b"".join(struct.pack("<h", round(x * gain)) for x in samples)
    path = OUT / (name + ".wav")
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(pcm)
    values = [x * gain for x in samples]
    rms = math.sqrt(sum(v * v for v in values) / len(values)) / 32768
    return {"path": str(path.relative_to(ROOT)), "ms": round(len(samples) / RATE * 1000),
            "rms_dbfs": round(20 * math.log10(rms), 1), "peak_dbfs": round(20 * math.log10(max(abs(v) for v in values) / 32768), 1), "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}


if __name__ == "__main__":
    print(json.dumps([write(name, make()) for name, make in SOUNDS.items()], indent=2))
