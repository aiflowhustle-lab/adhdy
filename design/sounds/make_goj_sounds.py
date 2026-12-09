"""Goj's small sounds for big moments (sine only, gentle attacks, long soft tails; keep them quiet).
Writes into adhdy/Goj/Sounds/. Run from the repo root: python3 design/sounds/make_goj_sounds.py

moment.wav     a big moment screen opens: four soft notes going up (C5 E5 G5 C6)
gift_open.wav  the gift opens: three small high notes, like a sparkle
outfit_on.wav  Goj puts something on: one soft rising "pop"
"""
import math, struct, wave

RATE = 44100

def note(freq, seconds, glide=1.0, attack=0.012, overtone=0.12):
    n = int(RATE * seconds)
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        phase += 2 * math.pi * freq * (1 + (glide - 1) * t) / RATE
        env = min(1.0, i / (RATE * attack)) * math.exp(-4.2 * t)       # quick soft rise, long fade
        out.append(env * (math.sin(phase) + overtone * math.sin(2 * phase)))
    return out

def mix(parts, total):
    """parts: (start seconds, samples, gain)."""
    buf = [0.0] * int(RATE * total)
    for start, samples, gain in parts:
        o = int(RATE * start)
        for i, s in enumerate(samples):
            if o + i < len(buf): buf[o + i] += gain * s
    peak = max(abs(s) for s in buf) or 1
    return [0.8 * s / peak for s in buf]

def write(name, samples):
    fade = int(RATE * 0.02)
    for i in range(fade): samples[-1 - i] *= i / fade
    with wave.open("adhdy/Goj/Sounds/" + name, "w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))

C5, E5, G5, C6, E6, G6, C7 = 523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0, 2093.0

write("moment.wav", mix([(0.00, note(C5, 0.50), 1.0), (0.10, note(E5, 0.50), 0.9),
                         (0.20, note(G5, 0.55), 0.9), (0.32, note(C6, 0.80), 0.8)], 1.15))
write("gift_open.wav", mix([(0.00, note(G6, 0.22, overtone=0.05), 0.8), (0.07, note(C7, 0.24, overtone=0.05), 0.6),
                            (0.15, note(E6, 0.45, overtone=0.05), 0.9)], 0.62))
write("outfit_on.wav", mix([(0.00, note(440.0, 0.16, glide=1.5, attack=0.008), 1.0)], 0.18))
