"""Il suono delle due prove animate, coi tempi di times.py e anima.gd."""
import sys, wave, numpy as np
from times import spin, speed, keys, RATE as TR
R = 44100; rng = np.random.default_rng(7); LEN = 44.5
T = lambda s: np.arange(int(s * R)) / R
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def band(x, lo, hi):
    f = np.fft.rfftfreq(len(x), 1 / R); g = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4); return np.fft.irfft(np.fft.rfft(x) * g, len(x))
nz = lambda s: rng.uniform(-1, 1, int(s * R))
class Mix:
    def __init__(s): s.dry = np.zeros((int(LEN * R), 2)); s.wet = np.zeros((int(LEN * R), 2))
    def add(s, x, at, gain=1.0, pan=0.0, wet=.35):
        i = int(at * R); n = min(len(x), len(s.dry) - i)
        if n <= 0 or i < 0: return
        y = x[:n, None] * gain * np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)]); s.dry[i:i + n] += y; s.wet[i:i + n] += y * wet
    def save(s, path):
        n = int(2.6 * R); ir = rng.normal(0, 1, (n, 2)) * np.exp(-np.arange(n) / R / .55)[:, None]; ir[:, 0] = band(ir[:, 0], 200, 4200); ir[:, 1] = band(ir[:, 1], 200, 4200); ir /= np.sqrt((ir ** 2).sum(0)); m = len(s.dry) + n; k = 1 << int(np.ceil(np.log2(m)))
        rev = np.stack([np.fft.irfft(np.fft.rfft(s.wet[:, c], k) * np.fft.rfft(ir[:, c], k), k)[:len(s.dry)] for c in (0, 1)], 1); out = s.dry + rev; out = np.tanh(out / (np.percentile(np.abs(out), 99.9) * 1.25)) * .9; out[-int(1.2 * R):] *= np.linspace(1, 0, int(1.2 * R))[:, None]
        w = wave.open(path, "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((out * 32767).astype("<i2").tobytes()); w.close(); print(path, "rms", round(20 * np.log10(np.sqrt((out ** 2).mean())), 1))
def clack(f=900, s=.10, hard=.5):       # porcellana o legno
    t = T(s * 3); return (sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t / (s * d)) for r, a, d in ((1, 1, .30), (2.31, .6, .16), (4.17, .35, .08))) + hard * band(nz(s * 3), 900, 7000) * np.exp(-t / .006)) * np.minimum(t / .0006, 1)
def thud(f=70, s=.5): t = T(s); return np.sin(2 * np.pi * np.cumsum(f * (1 + 1.6 * np.exp(-t / .03))) / R) * np.exp(-t / (s * .28)) + .35 * band(nz(s), 60, 700) * np.exp(-t / .05)
def whoosh(s, lo=200, hi=1800): t = T(s); x = t / s; return band(nz(s), lo, hi) * np.sin(np.pi * x) ** 2
def creak(s=.35, f=120): t = T(s); p = np.cumsum(f * (1 + .5 * np.sin(2 * np.pi * 2.2 * t + rng.uniform(0, 6)))) / R; return band(((p % 1) < .06).astype(float) - .06, 250, 2600) * np.sin(np.pi * t / s) ** .7
def voice(m, s, vowel="a", att=.12, rel=.4, seed=0):
    r = np.random.default_rng(seed + int(m * 7)); t = T(s + rel); F = dict(a=((720, 90, 1), (1150, 110, .5), (2600, 160, .18)), u=((320, 60, 1), (800, 90, .28), (2300, 160, .05)), o=((480, 80, 1), (880, 90, .5), (2500, 160, .1)))[vowel]; out = np.zeros(len(t))
    for c in (-9, 4, 11):
        f = hz(m + c / 100 + r.normal(0, .05)) * (1 + .006 * np.sin(2 * np.pi * r.uniform(4.6, 5.6) * t + r.uniform(0, 6)) + .003 * np.sin(2 * np.pi * r.uniform(.4, .9) * t)); p = 2 * np.pi * np.cumsum(f) / R; f0 = hz(m)
        for k in range(1, int(5200 / f0) + 1):
            a = sum(g * np.exp(-((k * f0 - q) / (b * 1.6)) ** 2) for q, b, g in F) + .015 / k; out += a * np.sin(k * p + r.uniform(0, 6))
    return out * np.minimum(t / att, 1) ** 1.3 * np.clip((s + rel - t) / rel, 0, 1) ** 1.5 / 3 + band(r.uniform(-1, 1, len(t)), 500, 3000) * .012 * np.minimum(t / att, 1) * np.clip((s + rel - t) / rel, 0, 1)
def wind(m, gain, end=LEN): t = T(end); x = band(nz(end), 90, 520) * (.6 + .4 * np.sin(2 * np.pi * .11 * t)) * np.minimum(t / 1.5, 1); m.add(x, 0, gain, -.3, .2); m.add(np.roll(x, 9000), 0, gain, .3, .2)

def giostra():
    m = Mix(); wind(m, .30)
    # un valzer in re minore: la musica segue il giro. Se la giostra gira al contrario, anche lei.
    TUNE = [74, None, 77, None, 76, 74, 73, None, 76, None, 69, None, 74, None, 81, None, 79, 77, 76, None, None, None, 69, 70, 72, None, 75, None, 74, 72, 70, None, 74, None, 67, None, 69, None, 73, None, 76, 79, 74, None, None, None, None, None]
    BASS = [(50, 57, 65), (45, 57, 61), (50, 57, 65), (45, 57, 64), (48, 57, 63), (43, 58, 62), (45, 55, 61), (50, 57, 62)]
    def box(f, s=1.9): t = T(s); return (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 3.01 * t) * np.exp(-t / .25) + .25 * np.sin(2 * np.pi * f * 6.2 * t) * np.exp(-t / .08)) * np.exp(-t / .55) * np.minimum(t / .001, 1)
    def reed(f, s=.34): t = T(s); return sum(np.sin(2 * np.pi * f * d * k * t) / k ** 1.1 for k in range(1, 8) for d in (.997, 1.004)) * np.minimum(t / .02, 1) * np.clip((s - t) / .12, 0, 1) * .22
    ph = (spin - spin[0]) * 12 / (2 * np.pi) * 2     # in mezzi battiti
    for i in range(1, int(LEN * TR)):
        if i >= len(ph): break
        a, b = np.floor(ph[i - 1]), np.floor(ph[i])
        if a == b or abs(speed[i]) < .02 or i / TR > 41: continue
        n = int(b if b > a else a) ; at = i / TR; v = abs(speed[i]); back = speed[i] < 0; bend = np.clip(v / .55, .02, 1) ** .16 * (1 + .003 * np.sin(at * 5)); step = n % 48; far = .8 if 5.6 < at < 22 else 1.0
        if TUNE[step] is not None:
            x = box(hz(TUNE[step]) * bend) + .35 * box(hz(TUNE[step] + 12.06) * bend)
            if back: x = (x[:int(.45 * R)] * np.linspace(1, 0, int(.45 * R)) ** .3)[::-1]
            m.add(x, max(at - (.4 if back else 0), 0), .30 * far * (.75 if v > 2 else 1), .15, .5)
        if step % 2 == 0:
            c = BASS[step // 6]; q = (step // 2) % 3; L = np.clip(.32 / max(v, .3) * .62, .07, .5)
            for note in ((c[0],) if q == 0 else c[1:]): m.add(reed(hz(note) * bend, L) * (1.5 if q == 0 else .8), at, .20 * far, -.2, .3)
    for i in range(3):                              # i passi: due gruppi di zampe
        for d in (.44, .89):
            for k in range(5): m.add(clack(rng.uniform(210, 330), .16, .5), 6.3 + i + d + rng.uniform(0, .07), .30, rng.uniform(-.6, .6), .3)
            m.add(thud(95, .4), 6.3 + i + d, .5)
        m.add(creak(.7, 60), 6.3 + i + .05, .5, .1)
    for t0, t1, g in ((10.9, 12.05, 1), (12.6, 14.3, .6)):
        for k, a in enumerate(np.arange(t0, t1, .35)):
            for d in (0, .07, .16): m.add(clack(rng.uniform(240, 380), .15, .5), a + d, .30 * g, -.4, .3)
    m.add(whoosh(.5, 200, 1500), 11.75, .5, -.3); m.add(thud(75, .8), 12.12, 1.1, -.3); m.add(clack(420, .2), 12.12, .6, -.3)
    for i, a in enumerate((16.2, 17.0, 17.8)):
        t = T(1.8); f = hz((81, 84, 88)[i]); m.add(sum(g * np.sin(2 * np.pi * f * r * t) * np.exp(-t / d) for r, g, d in ((1, 1, .6), (2.76, .5, .3), (5.4, .25, .12))) + .6 * np.concatenate([clack(1500, .05), np.zeros(len(t))])[:len(t)], a, .34, (-.4, 0, .4)[i], .6)
    for a in np.arange(18.6, 20.7, .33): m.add(whoosh(.42, 150, 1100), a, .55, np.sin(a * 9) * .7)
    m.add(thud(62, 1.0), 19.35, 1.2); [m.add(thud(85, .5), 19.35 + .12 * k, .6, k * .3 - .3) for k in range(1, 3)]; m.add(thud(70, .7), 21.75, .8, -.1)
    m.add(creak(1.6, 34), 22.4, .5, .5)
    m.add(clack(180, .5, .8), 26.70, 1.0); m.add(thud(52, 1.2), 26.70, .9); m.add(creak(.5, 45), 26.45, .8)
    for i in range(8): m.add(creak(.20, 150), 26.75 + .05 * ((i * 5) % 8), .75, i / 4 - 1)
    for i in range(8): m.add(clack(rng.uniform(300, 460), .15, .9), 28.0 + rng.uniform(0, .02), .55, i / 4 - 1)
    m.add(thud(44, 1.8), 28.02, 1.5); t = T(6.4); dr = sum(np.sin(2 * np.pi * f * t + k) for k, f in enumerate((36.7, 55.2, 73.6, 77.9))) * np.minimum(t / 2.5, 1) * np.clip((6.4 - t) / 1.5, 0, 1); m.add(dr, 28.2, .17)
    for a in np.arange(29.0, 34.2, .27): m.add(whoosh(.36, 150, 1000), a, .5 * min(1, (a - 28.6)), np.sin(a * 11) * .8)
    m.add(creak(1.5, 28), 38.8, .7); m.add(creak(1.2, 22), 40.1, .6)
    for i in range(8): m.add(creak(.4, 95), 39.2 + .15 * ((i * 5) % 8), .5, i / 4 - 1)
    m.add(thud(60, .8), 40.6, .5); t = T(2); m.add(box(hz(69) * .93), 41.6, .22, .1, .7)
    m.save("s_giostra.wav")

def coro():
    m = Mix(); wind(m, .42)
    def all_snap(at, n=30, g=.20, spread=.03):
        for k in range(n): m.add(clack(rng.uniform(1100, 1900), .05, .4), at + rng.uniform(0, spread), g, rng.uniform(-.9, .9), .45)
        m.add(thud(90, .3), at, .35)
    for a in np.arange(.8, 6.0, 2.1): m.add(whoosh(1.6, 120, 700), a, .30, .3)
    m.add(voice(50, 4.6, "u", 1.6, 1.0), .8, .10, -.2, .6)
    all_snap(6.95); m.add(clack(1450, .07, .6), 7.80, .62, -.1, .7)          # quella in ritardo
    all_snap(9.45, 30, .15)
    for at, notes, v, pan in ((10.4, (45, 52), "o", -.4), (11.2, (57, 60, 63.0), "o", .1), (12.0, (69, 72.0, 75, 76), "a", .4)):
        for k, n in enumerate(notes): m.add(voice(n, 13.1 - at, v, .06, .35, k), at, .34 if n < 60 else .26, pan + rng.uniform(-.2, .2), .7)
        m.add(thud(66, .7), at + .05, .9); all_snap(at, 10, .10, .02)
    all_snap(13.6, 24, .12)
    m.add(whoosh(1.9, 90, 700), 14.5, .8, .1); m.add(whoosh(1.4, 100, 900), 18.7, .6, .1)
    for k in range(26):                          # bisbigli, vicinissimi
        s = rng.uniform(.07, .20); at = 15.9 + 2.6 * k / 26 + rng.uniform(-.05, .05); f = rng.uniform(1500, 4200); t = T(s); m.add(band(nz(s), f * .7, f * 1.4) * np.sin(np.pi * t / s), at, .40 * min(1, .3 + (at - 15.9)), rng.choice([-.85, .85]) * rng.uniform(.6, 1), .15)
    m.add(thud(72, .8), 18.5, 1.1); all_snap(20.0, 24, .12)
    m.add(whoosh(.9, 80, 900), 21.55, .9); m.add(thud(58, .9), 22.1, .8)
    for w in np.sort(rng.random(111)): m.add(clack(rng.uniform(1200, 2300), .035, .3), 22.95 + 2.5 * w, .085, rng.uniform(-.9, .9), .5)
    for k, n in enumerate((38, 45, 50)): m.add(voice(n, 5.6, "u", 2.6, 1.2, k), 23.4, .13, k * .3 - .3, .7)
    for d in np.sort(np.sqrt(rng.random(100))): m.add(clack(rng.uniform(900, 1700), .06, .5), 26.02 + .46 * d, .17, rng.uniform(-.9, .9), .5)
    m.add(thud(40, 2.0), 26.05, 1.4)
    for k, n in enumerate((50, 57, 62, 65, 68)): m.add(voice(n, 2.6, "a", .5, .9, 20 + k), 26.1, .17, k * .35 - .7, .8)
    all_snap(28.7, 14, .14, .12); all_snap(29.6, 22, .16, .3)
    for k, n in enumerate((38, 45, 57, 58, 63, 69, 70, 75, 76, 81)): m.add(voice(n, 1.95, "a", .05, .35, 40 + k), 29.72, .30, k * .2 - .9, .8)
    m.add(thud(38, 2.2), 29.72, 1.6); all_snap(32.0, 20, .13, .3); all_snap(32.85, 16, .15, .25)
    for w in np.sort(rng.random(110)): m.add(clack(rng.uniform(1000, 1900), .06, .5), 34.6 + 2.6 * w ** .7, .22, rng.uniform(-.8, .8), .6)
    m.add(voice(62, 1.3, "u", .5, .5, 3), 37.75, .07, 0, .8)
    m.add(clack(1450, .10, .6), 39.32, .85, 0, .9)
    for k in range(111):
        at = 40.35 + .03 * rng.random() + np.sqrt(rng.uniform(.02, 1) * 3.6 / 1.9)
        for b, g in ((0, .24), (.32, .11), (.45, .05)): m.add(clack(rng.uniform(800, 2100), .08, .6), at + b * rng.uniform(.9, 1.1), g, rng.uniform(-.9, .9), .45)
    m.save("s_coro.wav")
dict(giostra=giostra, coro=coro)[sys.argv[1]]()
