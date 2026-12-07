"""Synthesizes the Chore Wheel's sounds (no samples, no third-party code).
wheel_tick.wav: a soft wooden tick for each slice that passes the pointer.
wheel_land.wav: a small, bright three-note chime when the wheel lands.
Run: python3 make_wheel_sounds.py <output folder>"""
import math, random, struct, sys, wave

RATE = 48000

def write(path, samples):
    peak = max(abs(s) for s in samples) or 1
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(s / peak * 0.9 * 32767)) for s in samples))

def tick():
    random.seed(7)
    n = int(RATE * 0.045)
    out, lp = [], 0.0
    for i in range(n):
        t = i / RATE
        noise = random.uniform(-1, 1)
        lp += 0.35 * (noise - lp)                      # soften the click
        click = lp * math.exp(-t * 900)
        body = math.sin(2 * math.pi * 1750 * t) * math.exp(-t * 160) * 0.55   # little wooden "tok"
        low = math.sin(2 * math.pi * 620 * t) * math.exp(-t * 120) * 0.35
        out.append(click * 0.6 + body + low)
    return out

def land():
    notes = [(0.00, 1046.5), (0.09, 1318.5), (0.18, 1568.0)]   # C6 E6 G6
    n = int(RATE * 0.9)
    out = [0.0] * n
    for start, f in notes:
        s0 = int(start * RATE)
        for i in range(n - s0):
            t = i / RATE
            env = min(1.0, t / 0.004) * math.exp(-t * 5.5)
            v = (math.sin(2 * math.pi * f * t) + 0.35 * math.sin(2 * math.pi * 2 * f * t) * math.exp(-t * 9)
                 + 0.12 * math.sin(2 * math.pi * 3 * f * t) * math.exp(-t * 14))
            out[s0 + i] += v * env * (0.8 if f < 1500 else 1.0)
    return out

if __name__ == "__main__":
    d = sys.argv[1] if len(sys.argv) > 1 else "."
    write(f"{d}/wheel_tick.wav", tick())
    write(f"{d}/wheel_land.wav", land())
