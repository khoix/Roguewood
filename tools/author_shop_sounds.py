#!/usr/bin/env python3
"""CHA-CHING (Claude, 2026-12-24; owner: "Is there supposed to be a special sound on
purchase? Like a cash register cha-ching? If not, we need one."): the Pro Shop's cash
register. Retuned the same day (owner: "slightly shorter with less treble and more
bass"). Original and procedural, no recordings or samples.

Rebuild: python3 tools/author_shop_sounds.py
Mono signed 16-bit PCM, 22.05 kHz (as the foley), peaks at -6.4 dBFS as the item
sounds; deterministic (a seeded noise source).

shop_purchase.wav (0.75 s): "cha", then "ching".
  cha    (0 to 0.14 s) the key goes down with a clack, the ratchet clicks over and the
         drawer slides out on a rush of air;
  ching  (from CHING, 0.14 s) the drawer thumps against its stop and a deep brass bell is
         struck twice in quick succession, with a few coins settling.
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
SECONDS = 0.75
CHING = 0.14
# A small bell's inharmonic partials: ratio, level, decay per second.
BELL = ((0.5, 0.35, 9.0), (1.0, 1.0, 6.5), (1.005, 0.35, 6.0), (2.02, 0.4, 10.0), (2.76, 0.2, 17.0), (4.07, 0.06, 28.0))


def bell(u, f):
    if u < 0: return 0.0
    ring = sum(level * math.sin(math.tau * f * ratio * u) * math.exp(-u * decay) for ratio, level, decay in BELL)
    return ring * min(1.0, u / 0.0008)


def register():
    rng = random.Random("roguewood.cha-ching")
    coins = [(CHING + 0.1 + 0.055 * i + rng.uniform(0.0, 0.03), rng.uniform(2600, 4200), 0.08 * 0.8 ** i) for i in range(4)]
    clicks = (0.045, 0.075, 0.105)  # the ratchet
    out = []
    low = dark = 0.0
    for i in range(round(SECONDS * RATE)):
        t = i / RATE
        n = rng.uniform(-1, 1)
        low = low * 0.6 + n * 0.4
        dark = dark * 0.75 + (n - low) * 0.25
        air = 4.0 * dark  # the noise with its deepest and its brightest parts taken off
        # The key's clack: a short knock of wood and steel.
        v = (1.1 * math.sin(math.tau * 240 * t) + 0.4 * math.sin(math.tau * 760 * t)) * math.exp(-t * 75.0) + 0.6 * low * math.exp(-t * 120.0)
        for at in clicks:
            if t >= at:
                u = t - at
                v += (1.2 * air + 0.4 * math.sin(math.tau * 1300 * u)) * math.exp(-u * 170.0)
        if t < CHING + 0.05:  # the drawer
            v += 0.65 * air * math.sin(math.pi * t / (CHING + 0.05)) ** 2
        if t >= CHING:  # it meets its stop as the bell is struck
            u = t - CHING
            v += (0.9 * math.sin(math.tau * 130 * u) + 0.6 * math.sin(math.tau * 260 * u)) * math.exp(-u * 20.0)
        v += 0.62 * bell(t - CHING, 1568.0) + 0.5 * bell(t - CHING - 0.07, 1975.5)
        for at, f, level in coins:
            if t >= at:
                u = t - at
                v += level * (math.sin(math.tau * f * u) + 0.5 * math.sin(math.tau * f * 1.41 * u)) * math.exp(-u * 42.0)
        out.append(v)
    return out


SOUNDS = {"shop_purchase": register}


def write(name, samples):
    fade = round(0.1 * RATE)  # the bell's tail eases out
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
