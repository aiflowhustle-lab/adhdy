"""Goj's petting sound: a soft two-note "mm-hm" (sine only, gentle attack, no bright overtones).
Writes adhdy/Goj/Sounds/pet_soft.wav. Run from the repo root: python3 design/chore-wheel/sounds/make_pet_sound.py"""
import math, struct, wave

RATE = 44100

def note(freq, seconds, glide=1.0):
    n = int(RATE * seconds)
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        f = freq * (1 + (glide - 1) * t)
        phase += 2 * math.pi * f / RATE
        attack = min(1.0, i / (RATE * 0.02))
        release = min(1.0, (n - i) / (RATE * 0.06))
        env = attack * release
        out.append(0.5 * env * (math.sin(phase) + 0.15 * math.sin(2 * phase)))
    return out

samples = note(587.33, 0.09, 1.02) + [0.0] * int(RATE * 0.025) + note(783.99, 0.14, 1.03)
with wave.open("adhdy/Goj/Sounds/pet_soft.wav", "w") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
    w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
