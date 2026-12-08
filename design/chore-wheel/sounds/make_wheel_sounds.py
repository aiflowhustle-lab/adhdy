"""Synthesizes the Chore Wheel's sounds (no samples, no third-party code).
Both are kept soft on purpose (owner, 2026-12-07: the first version was too loud and harsh):
pure sine tones, gentle attacks, no noise and no bright overtones.
wheel_tick.wav: a muted little "tup" for each slice that passes the pointer.
wheel_land.wav: a mellow C-E-G chime, an octave lower than before, when the wheel lands.
Run: python3 make_wheel_sounds.py <output folder>"""
import math, struct, sys, wave

RATE = 48000

def write(path, samples, level):
    peak = max(abs(s) for s in samples) or 1
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(s / peak * level * 32767)) for s in samples))

def tick():
    n = int(RATE * 0.06)
    out = []
    for i in range(n):
        t = i / RATE
        env = min(1.0, t / 0.003) * math.exp(-t * 70)       # 3 ms fade in, no click
        f = 520 - 120 * min(1.0, t / 0.03)                   # tiny downward bend, like a soft tap
        out.append(math.sin(2 * math.pi * f * t) * env + 0.25 * math.sin(2 * math.pi * 260 * t) * env)
    return out

def land():
    notes = [(0.00, 523.25), (0.11, 659.25), (0.22, 783.99)]   # C5 E5 G5
    n = int(RATE * 1.1)
    out = [0.0] * n
    for start, f in notes:
        s0 = int(start * RATE)
        for i in range(n - s0):
            t = i / RATE
            env = min(1.0, t / 0.02) * math.exp(-t * 4.0)      # 20 ms swell, slow fade
            v = math.sin(2 * math.pi * f * t) + 0.12 * math.sin(2 * math.pi * 2 * f * t) * math.exp(-t * 10)
            out[s0 + i] += v * env
    return out

def scratch():
    """Lucky Paw card: a soft, short "shh" while the finger scratches. Low-passed noise only,
    so it stays dull and quiet, with a slow fade in and out (no click, no hiss)."""
    import random
    rnd = random.Random(7)
    n = int(RATE * 0.09)
    out = []; a = b = hp = 0.0
    for i in range(n):
        t = i / RATE
        x = rnd.uniform(-1, 1)
        a += 0.16 * (x - a)            # two gentle low-passes (about 1.3 kHz)
        b += 0.16 * (a - b)
        hp += 0.02 * (b - hp)          # take out the rumble
        env = min(1.0, t / 0.012) * math.exp(-t * 38)
        out.append((b - hp) * env)
    return out

if __name__ == "__main__":
    d = sys.argv[1] if len(sys.argv) > 1 else "."
    write(f"{d}/wheel_tick.wav", tick(), 0.6)
    write(f"{d}/wheel_land.wav", land(), 0.6)
    write(f"{d}/scratch_soft.wav", scratch(), 0.5)
