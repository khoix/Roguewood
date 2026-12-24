#!/usr/bin/env python3
"""CHA-CHING (Claude, 2026-12-24; owner: "Is there supposed to be a special sound on
purchase? Like a cash register cha-ching? If not, we need one."): the Pro Shop's cash
register. Original and procedural, no recordings or samples.

Rebuild: python3 tools/author_shop_sounds.py
Mono signed 16-bit PCM, 22.05 kHz (as the foley), peaks at -6.4 dBFS as the item
sounds; deterministic (a seeded noise source).

shop_purchase.wav (0.95 s): "cha", then "ching".
  cha    (0 to 0.16 s) the key goes down with a clack, the ratchet clicks over and the
         drawer slides out on a rush of air;
  ching  (from CHING, 0.16 s) the brass bell, struck twice in quick succession and left
         to ring, with a few coins settling in the drawer.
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
SECONDS = 0.95
CHING = 0.16
# A small bell's inharmonic partials: ratio, level, decay per second.
BELL = ((1.0, 1.0, 5.0), (1.004, 0.4, 4.6), (2.02, 0.45, 7.5), (2.76, 0.4, 12.0), (4.07, 0.18, 20.0))


def bell(u, f):
    if u < 0: return 0.0
    ring = sum(level * math.sin(math.tau * f * ratio * u) * math.exp(-u * decay) for ratio, level, decay in BELL)
    return ring * min(1.0, u / 0.0008)


def register():
    rng = random.Random("roguewood.cha-ching")
    coins = [(CHING + 0.1 + 0.055 * i + rng.uniform(0.0, 0.03), rng.uniform(4300, 7600), 0.13 * 0.8 ** i) for i in range(6)]
    clicks = (0.045, 0.075, 0.105, 0.135)  # the ratchet
    out = []
    low = 0.0
    for i in range(round(SECONDS * RATE)):
        t = i / RATE
        n = rng.uniform(-1, 1)
        low = low * 0.6 + n * 0.4
        air = n - low  # the bright half of the noise
        # The key's clack: a short knock of wood and steel.
        v = (0.9 * math.sin(math.tau * 310 * t) + 0.6 * math.sin(math.tau * 1170 * t)) * math.exp(-t * 75.0) + 0.6 * low * math.exp(-t * 120.0)
        for at in clicks:
            if t >= at:
                u = t - at
                v += (1.2 * air + 0.4 * math.sin(math.tau * 2600 * u)) * math.exp(-u * 170.0)
        if t < CHING + 0.05:  # the drawer
            v += 0.65 * air * math.sin(math.pi * t / (CHING + 0.05)) ** 2
        if t >= CHING:  # it meets its stop as the bell is struck
            u = t - CHING
            v += 0.45 * math.sin(math.tau * 165 * u) * math.exp(-u * 45.0)
        v += 0.62 * bell(t - CHING, 2093.0) + 0.5 * bell(t - CHING - 0.075, 2637.0)
        for at, f, level in coins:
            if t >= at:
                u = t - at
                v += level * (math.sin(math.tau * f * u) + 0.5 * math.sin(math.tau * f * 1.41 * u)) * math.exp(-u * 42.0)
        out.append(v)
    return out


SOUNDS = {"shop_purchase": register}


def write(name, samples):
    fade = round(0.12 * RATE)  # the bell's tail eases out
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
