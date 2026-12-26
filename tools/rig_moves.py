"""PROVA: i movimenti del furetto con lo scheletro.

Un movimento e' un elenco di tracce: "osso.giro" in gradi (+ = il muso scende),
"osso.x" / "osso.y" spostamenti in pixel dello sprite (x + = verso il muso,
y + = in su), "osso.lungo" quanto si allunga e "osso.largo" quanto si allarga (0 = com'e'); "zampa.x", "zampa.y"
quanto si sposta la caviglia rispetto a terra, "zampa.giro" il piede.
Le zampe: fn, ff davanti (vicina, lontana), hn, hf dietro. Le gambe le piega il
gioco, perche' il piede arrivi dove dice la traccia.
"""

import numpy as np

RATE = 60


def keys(seconds, points):
    """Da pochi momenti (secondi, valore) alla curva intera, con partenze e arrivi morbidi."""
    t = np.linspace(0, seconds, int(round(seconds * RATE)) + 1)
    ts = np.array([p[0] for p in points], float)
    vs = np.array([p[1] for p in points], float)
    slope = np.zeros(len(ts))
    for i in range(1, len(ts) - 1):
        a = (vs[i] - vs[i - 1]) / (ts[i] - ts[i - 1])
        b = (vs[i + 1] - vs[i]) / (ts[i + 1] - ts[i])
        slope[i] = 0 if a * b <= 0 else 2 * a * b / (a + b)
    i = np.clip(np.searchsorted(ts, t, side="right") - 1, 0, len(ts) - 2)
    h = ts[i + 1] - ts[i]
    u = np.clip((t - ts[i]) / h, 0, 1)
    return (vs[i] * (1 + 2 * u) * (1 - u) ** 2 + slope[i] * h * u * (1 - u) ** 2
            + vs[i + 1] * u * u * (3 - 2 * u) + slope[i + 1] * h * u * u * (u - 1))


def cycle(seconds, f):
    p = np.linspace(0, 1, int(round(seconds * RATE)) + 1)
    return np.array([f(x % 1.0) for x in p])


def wave(amount, shift=0.0, times=1, middle=0.0):
    return lambda p: middle + amount * np.sin(2 * np.pi * (p * times - shift))


def square(seconds, start, end, rate, turn, of=3):
    """Acceso un pezzo per volta (il numero turn di of), rate giri al secondo, fra start ed end."""
    t = np.linspace(0, seconds, int(round(seconds * RATE)) + 1)
    return np.where((t >= start) & (t <= end) & (np.floor(t * rate * of) % of == turn), 1.0, 0.0)


def smooth(u):
    u = min(max(u, 0.0), 1.0)
    return u * u * (3 - 2 * u)


def paw(seconds, start, ground, stride, high, curl, late=0.8):
    """Una zampa che cammina: a terra va indietro dritta, in aria torna avanti ad arco.
    start = quando si posa (quota del ciclo), ground = quanto resta a terra,
    late = quando e' piu' in alto (sopra 1 = verso la fine)."""
    def x(p):
        q = (p - start) % 1.0
        return stride * (0.5 - q / ground) if q < ground else stride * (smooth((q - ground) / (1 - ground)) - 0.5)

    def y(p):
        q = (p - start) % 1.0
        return 0.0 if q < ground else high * np.sin(np.pi * ((q - ground) / (1 - ground)) ** late)

    def turn(p):
        q = (p - start) % 1.0
        if q < ground:
            return curl * 0.35 * smooth((q / ground - 0.75) * 4)
        u = (q - ground) / (1 - ground)
        return curl * (0.35 + 0.65 * smooth(u * 3)) * (1 - smooth((u - 0.45) * 2.2)) - curl * 0.25 * np.sin(np.pi * smooth((u - 0.5) * 2))
    return {"x": cycle(seconds, x), "y": cycle(seconds, y), "giro": cycle(seconds, turn)}


def idle():
    s = 3.2
    k = lambda *p: keys(s, p)
    c = lambda f: cycle(s, f)
    return {"seconds": s, "loop": True, "tracks": {
        # Due respiri; il petto si alza, il sedere lo segue appena.
        "body.y": c(wave(0.8, 0.25, 2)), "chest.y": c(wave(1.3, 0.25, 2)), "chest.lungo": c(wave(0.022, 0.25, 2)),
        "hips.y": c(wave(0.6, 0.35, 2)), "neck.giro": c(wave(1.4, 0.35, 2)), "neck.lungo": c(wave(0.02, 0.3, 2)),
        # Guarda in giro: un'occhiata in su, poi torna.
        "head.giro": k((0, 0), (1.0, 0.5), (1.3, -5), (2.1, -4.5), (2.5, 1.5), (3.2, 0)),
        "head.y": c(wave(0.7, 0.45, 2)),
        "ear_near.giro": k((0, 0), (1.15, 0), (1.22, 16), (1.3, -5), (1.38, 9), (1.5, 0), (3.2, 0)),
        "ear_far.giro": k((0, 0), (1.3, 0), (1.37, -10), (1.5, 0), (3.2, 0)),
        "flame.giro": c(wave(5, 0.1, 3)),
        "lid_near.lungo": k((0, 0), (0.55, 0), (0.62, 1), (0.68, 1), (0.8, 0), (2.42, 0), (2.48, 1), (2.52, 1), (2.6, 0), (3.2, 0)),
        "lid_far.lungo": k((0, 0), (0.55, 0), (0.62, 1), (0.68, 1), (0.8, 0), (2.42, 0), (2.48, 1), (2.52, 1), (2.6, 0), (3.2, 0)),
        "tail1.giro": c(wave(4, 0.0)), "tail2.giro": c(wave(7, 0.12)), "tail3.giro": c(wave(9, 0.24)), "tail4.giro": c(wave(12, 0.36)),
    }}


def walk():
    s = 0.62
    c = lambda f: cycle(s, f)
    tracks = {
        "body.y": c(wave(1.6, 0.1, 2, 0.5)), "body.giro": c(wave(1.2, 0.0, 2)),
        "chest.y": c(wave(1.8, 0.2, 2)), "hips.y": c(wave(1.8, 0.45, 2)), "hips.giro": c(wave(2.5, 0.1)),
        "neck.giro": c(wave(2.0, 0.3, 2, 2.0)), "head.giro": c(wave(2.2, 0.05, 2, -1.5)), "head.y": c(wave(0.8, 0.35, 2)),
        "flame.giro": c(wave(5, 0.3, 2)), "ear_near.giro": c(wave(4, 0.4, 2)),
        "tail1.giro": c(wave(5, 0.0, 1, 8)), "tail2.giro": c(wave(7, 0.15, 1, 4)), "tail3.giro": c(wave(9, 0.3)), "tail4.giro": c(wave(12, 0.45)),
    }
    # Passo a quattro tempi: dietro vicina, davanti vicina, dietro lontana, davanti lontana.
    for name, start in (("hn", 0.0), ("fn", 0.25), ("hf", 0.5), ("ff", 0.75)):
        for what, values in paw(s, start, 0.62, 34.0, 11.0, 32.0).items():
            tracks[f"{name}.{what}"] = values
    return {"seconds": s, "loop": True, "stride": 34.0 / 0.62, "tracks": tracks}


def run():
    """La corsa a balzi dei furetti: la schiena si inarca e si distende."""
    s = 0.36
    c = lambda f: cycle(s, f)
    k = lambda *p: keys(s, [(t * s, v) for t, v in p])
    tracks = {
        # 0 = le zampe dietro si posano sotto il corpo; 0.35 slancio, disteso; 0.6 atterra davanti.
        "body.y": k((0, 1), (0.13, -3), (0.3, 3), (0.48, 17), (0.66, 3), (0.76, 0), (0.9, 6), (1, 1)),
        "body.giro": k((0, 8), (0.25, -12), (0.45, -8), (0.7, 13), (0.9, 14), (1, 8)),
        "chest.giro": k((0, -10), (0.35, 7), (0.55, 5), (0.85, -12), (1, -10)),
        "hips.giro": k((0, 13), (0.35, -9), (0.55, -6), (0.85, 16), (1, 13)),
        "chest.x": k((0, -7), (0.4, 12), (0.88, -9), (1, -7)), "hips.x": k((0, 12), (0.4, -10), (0.88, 14), (1, 12)),
        "chest.y": k((0, -4), (0.4, 3), (0.88, -5), (1, -4)), "hips.y": k((0, 5), (0.4, -4), (0.88, 6), (1, 5)),
        "neck.giro": k((0, 10), (0.35, 30), (0.7, 12), (1, 10)), "head.giro": k((0, -10), (0.35, -20), (0.7, -20), (1, -10)),
        "ear_near.giro": k((0, -12), (0.4, -22), (0.8, -8), (1, -12)), "ear_far.giro": k((0, -8), (0.4, -14), (0.8, -5), (1, -8)),
        "flame.giro": c(wave(9, 0.2, 1, -8)),
        "tail1.giro": k((0, 26), (0.4, 6), (0.8, 30), (1, 26)), "tail2.giro": k((0, 10), (0.2, 16), (0.6, -8), (1, 10)),
        "tail3.giro": k((0, 0), (0.35, 14), (0.75, -12), (1, 0)), "tail4.giro": k((0, -10), (0.5, 16), (0.9, -14), (1, -10)),
    }
    for name, start, high, late in (("hn", 0.0, 20.0, 0.6), ("hf", 0.06, 20.0, 0.6), ("fn", 0.66, 27.0, 1.5), ("ff", 0.60, 27.0, 1.5)):
        for what, values in paw(s, start, 0.3, 58.0, high, 55.0, late).items():
            tracks[f"{name}.{what}"] = values
    return {"seconds": s, "loop": True, "stride": 58.0 / 0.3, "tracks": tracks}


def bite():
    """Si raccoglie sulle zampe dietro, resta un attimo, scatta e morde, scuote, torna."""
    s = 1.15
    k = lambda *p: keys(s, p)
    # 0-0.34 carica, 0.34-0.46 scatto, 0.46 morso, fino a 0.72 scuote, poi torna.
    t = {
        "body.x": k((0, 0), (0.26, -15), (0.34, -17), (0.45, 16), (0.7, 13), (1.0, -2), (s, 0)),
        "body.y": k((0, 0), (0.26, -9), (0.34, -10), (0.41, 12), (0.48, 1), (0.7, -2), (1.0, 1), (s, 0)),
        "body.giro": k((0, 0), (0.28, 5), (0.34, 6), (0.41, -11), (0.48, 8), (0.7, 6), (1.0, -1), (s, 0)),
        "hips.y": k((0, 0), (0.3, 3), (0.44, -4), (0.6, 4), (1.0, 0), (s, 0)),
        "chest.x": k((0, 0), (0.3, -3), (0.44, 8), (0.7, 5), (s, 0)),
        "chest.y": k((0, 0), (0.3, -4), (0.41, 6), (0.49, -4), (0.7, -2), (s, 0)),
        "neck.giro": k((0, 0), (0.3, -20), (0.35, -22), (0.45, 32), (0.5, 38), (0.7, 26), (1.0, -3), (s, 0)),
        "neck.lungo": k((0, 0), (0.3, -0.12), (0.45, 0.3), (0.55, 0.16), (0.72, 0.1), (1.0, -0.02), (s, 0)),
        "head.giro": k((0, 0), (0.3, 16), (0.36, 14), (0.43, -32), (0.49, -14), (0.55, -26), (0.61, -10), (0.67, -22), (0.75, -12), (1.0, 3), (s, 0)),
        "head.x": k((0, 0), (0.3, -4), (0.46, 7), (0.55, 4), (0.61, 7), (0.75, 2), (s, 0)),
        "jaw.giro": k((0, 0), (0.22, 5), (0.34, 14), (0.4, 52), (0.45, 52), (0.485, 7), (0.7, 9), (0.82, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.18, 0.34), (0.44, 0.3), (0.49, 0.55), (0.7, 0.4), (0.95, 0), (s, 0)),
        "lid_far.lungo": k((0, 0), (0.18, 0.3), (0.44, 0.25), (0.49, 0.5), (0.7, 0.35), (0.95, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.25, -28), (0.7, -24), (1.0, 5), (s, 0)), "ear_far.giro": k((0, 0), (0.25, -16), (0.7, -14), (1.0, 3), (s, 0)),
        "flame.giro": k((0, 0), (0.3, 12), (0.44, -22), (0.6, 8), (0.8, -4), (s, 0)), "flame.lungo": k((0, 0), (0.3, 0.05), (0.45, 0.35), (0.8, 0.05), (s, 0)),
        "tail1.giro": k((0, 0), (0.3, 24), (0.36, 26), (0.46, -8), (0.62, 10), (1.0, 0), (s, 0)),
        "tail2.giro": k((0, 0), (0.3, 16), (0.5, -12), (0.66, 8), (s, 0)), "tail3.giro": k((0, 0), (0.32, 14), (0.54, -14), (0.72, 8), (s, 0)),
        "tail4.giro": k((0, 0), (0.34, 20), (0.58, -18), (0.78, 10), (s, 0)),
        # Le zampe davanti si alzano nello scatto e atterrano piu' avanti; quelle dietro spingono.
        "fn.x": k((0, 0), (0.33, 0), (0.42, 26), (0.48, 30), (0.74, 30), (0.88, 8), (1.0, 0), (s, 0)),
        "fn.y": k((0, 0), (0.33, 0), (0.41, 20), (0.48, 0), (0.74, 0), (0.84, 9), (0.95, 0), (s, 0)),
        "fn.giro": k((0, 0), (0.33, 0), (0.4, 30), (0.46, -12), (0.5, 0), (0.74, 0), (0.82, 25), (0.95, 0), (s, 0)),
        "ff.x": k((0, 0), (0.31, 0), (0.41, 24), (0.46, 26), (0.8, 26), (0.94, 6), (1.05, 0), (s, 0)),
        "ff.y": k((0, 0), (0.31, 0), (0.39, 24), (0.46, 0), (0.8, 0), (0.9, 9), (1.02, 0), (s, 0)),
        "ff.giro": k((0, 0), (0.31, 0), (0.38, 35), (0.45, -10), (0.5, 0), (0.8, 0), (0.88, 25), (1.02, 0), (s, 0)),
        "hn.giro": k((0, 0), (0.33, 0), (0.44, 24), (0.6, 14), (0.8, 0), (s, 0)), "hf.giro": k((0, 0), (0.33, 0), (0.44, 24), (0.6, 14), (0.8, 0), (s, 0)),
        "hn.y": k((0, 0), (0.33, 0), (0.44, 4), (0.6, 2), (0.8, 0), (s, 0)), "hf.y": k((0, 0), (0.33, 0), (0.44, 4), (0.6, 2), (0.8, 0), (s, 0)),
    }
    return {"seconds": s, "loop": False, "beats": (0.34, 0.46, 0.74, 1.04, 0.10, 0.22), "tracks": t}


def hurt():
    s = 0.62
    k = lambda *p: keys(s, p)
    return {"seconds": s, "loop": False, "tracks": {
        "body.x": k((0, 0), (0.07, -12), (0.2, -9), (0.45, 1), (s, 0)), "body.y": k((0, 0), (0.07, 4), (0.17, -8), (0.4, 1), (s, 0)),
        "body.giro": k((0, 0), (0.07, -9), (0.2, -3), (0.42, 1), (s, 0)),
        "neck.giro": k((0, 0), (0.07, -26), (0.2, -10), (0.36, 7), (s, 0)), "head.giro": k((0, 0), (0.06, -14), (0.14, 24), (0.24, 14), (0.42, -4), (s, 0)),
        "head.x": k((0, 0), (0.07, -7), (0.25, -3), (s, 0)), "jaw.giro": k((0, 0), (0.05, 24), (0.18, 20), (0.34, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.04, 1), (0.34, 1), (0.46, 0), (s, 0)), "lid_far.lungo": k((0, 0), (0.04, 1), (0.34, 1), (0.46, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.08, -34), (0.3, -22), (0.5, 6), (s, 0)), "ear_far.giro": k((0, 0), (0.08, -18), (0.3, -12), (s, 0)),
        "tail1.giro": k((0, 0), (0.1, 24), (0.3, -3), (0.45, 5), (s, 0)), "tail2.giro": k((0, 0), (0.13, 18), (0.33, -5), (s, 0)),
        "tail3.giro": k((0, 0), (0.16, 16), (0.36, -6), (s, 0)), "tail4.giro": k((0, 0), (0.18, 18), (0.4, -8), (s, 0)),
        "fn.y": k((0, 0), (0.07, 13), (0.18, 0), (s, 0)), "fn.x": k((0, 0), (0.07, 7), (0.18, -8), (0.34, -8), (0.48, 0), (s, 0)),
        "fn.giro": k((0, 0), (0.07, -20), (0.18, 0), (s, 0)),
        "ff.y": k((0, 0), (0.09, 9), (0.2, 0), (0.36, 0), (0.42, 5), (0.5, 0), (s, 0)), "ff.x": k((0, 0), (0.09, 4), (0.2, -8), (0.36, -8), (0.5, 0), (s, 0)),
    }}


def clips():
    return {"fermo": idle(), "cammina": walk(), "corre": run(), "morde": bite(), "colpito": hurt()}
