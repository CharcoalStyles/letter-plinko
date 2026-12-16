# Generates the game's sound effects into a folder: python3 tools/sfx/make_sfx.py assets/sounds
import math, random, struct, wave, sys
SR = 22050
out = sys.argv[1]
def write(name, samples):
    peak = max(1e-9, max(abs(x) for x in samples))
    g = 0.8 / peak if peak > 0.8 else 1.0
    with wave.open(f"{out}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, x * g)) * 32767)) for x in samples))
def env(t, a, d):  # attack, exponential decay
    return (t / a if t < a else math.exp(-(t - a) / d))
def tone(f, dur, a=0.004, d=0.08, harm=((1, 1.0), (2, 0.35), (3, 0.12)), vol=1.0):
    n = int(dur * SR)
    return [vol * env(i / SR, a, d) * sum(amp * math.sin(2 * math.pi * f * k * i / SR) for k, amp in harm) for i in range(n)]
def mix(*parts):
    n = max(len(p) for off, p in parts for _ in [0]) if False else max(int(off * SR) + len(p) for off, p in parts)
    s = [0.0] * n
    for off, p in parts:
        o = int(off * SR)
        for i, x in enumerate(p):
            s[o + i] += x
    return s
# pegs: marimba-ish, C major pentatonic rising
scale = [0, 2, 4, 7, 9]
for i in range(12):
    semis = scale[i % 5] + 12 * (i // 5)
    f = 523.25 * 2 ** (semis / 12)
    write(f"peg{i}", tone(f, 0.35, d=0.09, harm=((1, 1.0), (4, 0.2), (2, 0.15)), vol=0.6))
# fire: falling sine thump plus a little noise
n = int(0.18 * SR)
write("fire", [0.9 * env(i / SR, 0.002, 0.05) * math.sin(2 * math.pi * (180 - 400 * i / SR) * i / SR) + 0.15 * env(i / SR, 0.001, 0.01) * random.uniform(-1, 1) for i in range(n)])
write("tap", tone(1320, 0.07, a=0.001, d=0.015, harm=((1, 1.0), (2, 0.3)), vol=0.5))
write("untap", tone(880, 0.07, a=0.001, d=0.015, harm=((1, 1.0), (2, 0.3)), vol=0.45))
write("word", mix((0, tone(659.25, 0.5, d=0.12)), (0.07, tone(783.99, 0.5, d=0.12)), (0.14, tone(1046.5, 0.6, d=0.18))))
n = int(0.22 * SR)
write("invalid", [0.5 * env(i / SR, 0.003, 0.08) * (1 if math.sin(2 * math.pi * 110 * i / SR) > 0 else -1) * 0.6 + 0.3 * env(i / SR, 0.003, 0.08) * math.sin(2 * math.pi * 104 * i / SR) for i in range(n)])
clicks = [(k * 0.035, [env(i / SR, 0.0005, 0.006) * random.uniform(-1, 1) * 0.5 for i in range(int(0.03 * SR))]) for k in range(6)]
write("shuffle", mix(*clicks))
write("round", mix((0, tone(523.25, 0.4, d=0.1)), (0.11, tone(659.25, 0.4, d=0.1)), (0.22, tone(783.99, 0.4, d=0.1)), (0.33, tone(1046.5, 0.9, d=0.3)), (0.33, tone(1318.5, 0.9, d=0.3, vol=0.5))))
write("button", tone(660, 0.05, a=0.001, d=0.012, harm=((1, 1.0),), vol=0.35))
