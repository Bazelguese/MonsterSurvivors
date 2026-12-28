import sys, wave, numpy as np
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
