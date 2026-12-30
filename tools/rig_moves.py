"""I movimenti del furetto con lo scheletro.

Un movimento e' un elenco di tracce: "osso.giro" in gradi (+ = il muso scende),
"osso.x" / "osso.y" spostamenti in pixel dello sprite (x + = verso il muso,
y + = in su), "osso.lungo" quanto si allunga e "osso.largo" quanto si allarga (0 = com'e'); "zampa.x", "zampa.y"
quanto si sposta la caviglia rispetto a terra, "zampa.giro" il piede.
Le zampe: fn, ff davanti (vicina, lontana), hn, hf dietro. Le gambe le piega il
gioco, perche' il piede arrivi dove dice la traccia.
"""

import numpy as np

RATE = 60
# Gli umori (rig_moods): stanco, impaurito e pronto durano; gli altri tre sono di un attimo.
MOODS = {"tired": "stanco", "scared": "teme", "ready": "pronto", "joy": "esulta", "triumph": "trionfa", "flinch": "sussulta"}
# Quale movimento per ogni momento (i nomi dei momenti li usa RigFigure).
ROLES = {"stand": "fermo", "go": "cammina", "run": "corre", "hit": "morde", "leap": "piomba", "cast": "soffia", "place": "posa",
         "call": "chiama", "help": "incita", "hurt": "colpito", "dodge": "schiva", "hop": "balza", "fall": "cade", "rise": "si_rialza", **MOODS,
         # Il passo della partita, dove si corre a 6 unita' al secondo: ogni famiglia ha il suo (galoppo, volo, nuoto, scivolata).
         "gallop": "galoppa"}


def tuned(clips, gains, stance, stride=1.0):
    """Gli stessi movimenti su un altro corpo: gains = quanto conta ogni traccia
    ("osso.canale", o "movimento:osso.canale" per uno solo), stance = di quanto
    e' spostata sempre ogni cosa perche' il mostro stia in piedi, stride = quanto e' lungo il passo."""
    for title, clip in clips.items():
        tracks = clip["tracks"]
        if clip.get("stride"):
            clip["stride"] *= stride
            for name in ("fn.x", "ff.x", "hn.x", "hf.x"):
                tracks[name] = tracks[name] * stride
        for name in list(tracks):
            tracks[name] = np.asarray(tracks[name], float) * gains.get(f"{title}:{name}", gains.get(name, 1.0))
        for name, always in stance.items():
            tracks[name] = tracks.get(name, np.zeros(2)) + always
    return clips


def keys(seconds, points):
    """Da pochi momenti (secondi, valore) alla curva intera, con partenze e arrivi morbidi."""
    t = np.linspace(0, seconds, int(round(seconds * RATE)) + 1)
    if isinstance(points, np.ndarray):
        return points  # gia' un valore per fotogramma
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


def bound():
    """Il galoppo della partita, dove si corre a 6 unita' al secondo: due voli per balzo. La schiena
    si distende nel primo e si chiude ad arco nel secondo; le zampe toccano appena e il resto della
    strada la fa in aria, cosi' i piedi non pattinano e non mulinano."""
    s = 0.27
    c = lambda f: cycle(s, f)
    k = lambda *p: keys(s, [(t * s, v) for t, v in p])
    tracks = {
        # 0-0.17 spingono le zampe dietro; 0.36 volo disteso; 0.52-0.68 atterra davanti; 0.84 raccolto.
        "body.y": k((0, 0), (0.09, -3), (0.2, 8), (0.36, 25), (0.52, 6), (0.61, -1), (0.7, 6), (0.84, 19), (0.96, 3), (1, 0)),
        "body.giro": k((0, 6), (0.16, -14), (0.34, -10), (0.54, 13), (0.7, 14), (0.86, 8), (1, 6)),
        "chest.giro": k((0, -12), (0.33, 9), (0.5, 6), (0.84, -16), (1, -12)),
        "hips.giro": k((0, 16), (0.33, -11), (0.5, -8), (0.84, 20), (1, 16)),
        "chest.x": k((0, -8), (0.35, 14), (0.84, -11), (1, -8)), "hips.x": k((0, 14), (0.35, -12), (0.84, 16), (1, 14)),
        "chest.y": k((0, -4), (0.35, 3), (0.84, -5), (1, -4)), "hips.y": k((0, 6), (0.35, -4), (0.84, 8), (1, 6)),
        "neck.giro": k((0, 12), (0.33, 28), (0.62, 12), (1, 12)), "head.giro": k((0, -12), (0.33, -18), (0.62, -22), (1, -12)),
        "ear_near.giro": k((0, -14), (0.36, -26), (0.8, -8), (1, -14)), "ear_far.giro": k((0, -10), (0.36, -16), (0.8, -5), (1, -10)),
        "flame.giro": c(wave(11, 0.2, 1, -10)), "flame.lungo": c(wave(0.08, 0.3, 1, 0.1)),
        "tail1.giro": k((0, 28), (0.36, 4), (0.8, 32), (1, 28)), "tail2.giro": k((0, 10), (0.2, 18), (0.6, -10), (1, 10)),
        "tail3.giro": k((0, 0), (0.33, 16), (0.75, -14), (1, 0)), "tail4.giro": k((0, -10), (0.5, 18), (0.9, -16), (1, -10)),
    }
    for name, start, high, late in (("hn", 0.0, 24.0, 0.6), ("hf", 0.04, 24.0, 0.6), ("fn", 0.54, 30.0, 1.4), ("ff", 0.50, 30.0, 1.4)):
        for what, values in paw(s, start, 0.17, 60.0, high, 60.0, late).items():
            tracks[f"{name}.{what}"] = values
    return {"seconds": s, "loop": True, "stride": 60.0 / 0.17, "tracks": tracks}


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


def pounce():
    """Il salto addosso al nemico. Momenti: carico, colpisce, si stacca, e' tornato.
    Quanto sale e quanta strada fa lo decide chi lo muove: qui c'e' solo il corpo."""
    s = 1.4
    k = lambda *p: keys(s, p)
    t = {
        "body.y": k((0, 0), (0.24, -13), (0.3, -14), (0.38, 4), (0.55, 3), (0.68, -1), (0.76, -5), (0.9, -3), (1.05, 2), (1.2, -7), (s, 0)),
        "body.x": k((0, 0), (0.28, -9), (0.4, 4), (0.68, 8), (0.9, 6), (1.2, 0), (s, 0)),
        "body.giro": k((0, 0), (0.28, 3), (0.38, -26), (0.5, -8), (0.62, 13), (0.7, 9), (0.9, 5), (1.05, -8), (1.2, 4), (s, 0)),
        "chest.giro": k((0, 0), (0.28, 0), (0.38, -8), (0.55, 6), (0.7, 2), (0.9, 0), (s, 0)),
        "hips.giro": k((0, 0), (0.28, 8), (0.38, -10), (0.55, 14), (0.7, 4), (0.9, 0), (s, 0)),
        "chest.x": k((0, 0), (0.28, -5), (0.4, 7), (0.55, -3), (0.68, 7), (0.9, 3), (s, 0)),
        "hips.x": k((0, 0), (0.28, 5), (0.4, -7), (0.55, 5), (0.68, -4), (0.9, 0), (s, 0)),
        "neck.giro": k((0, 0), (0.28, -16), (0.38, 14), (0.55, 4), (0.66, 19), (0.72, 23), (0.9, 15), (1.1, -2), (s, 0)),
        "neck.lungo": k((0, 0), (0.28, -0.1), (0.4, 0.1), (0.68, 0.26), (0.9, 0.06), (s, 0)),
        "head.giro": k((0, 0), (0.28, 14), (0.4, -4), (0.55, -14), (0.66, -36), (0.71, -20), (0.77, -30), (0.83, -18), (0.9, -16), (1.1, 0), (s, 0)),
        "jaw.giro": k((0, 0), (0.28, 10), (0.45, 26), (0.62, 54), (0.67, 54), (0.71, 8), (0.88, 8), (1.0, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.2, 0.34), (0.6, 0.2), (0.7, 0.55), (0.88, 0.4), (1.05, 0), (s, 0)),
        "lid_far.lungo": k((0, 0), (0.2, 0.3), (0.6, 0.15), (0.7, 0.5), (0.88, 0.35), (1.05, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.25, -26), (0.8, -24), (1.1, 6), (s, 0)), "ear_far.giro": k((0, 0), (0.25, -16), (0.8, -14), (1.1, 3), (s, 0)),
        "flame.giro": k((0, 0), (0.3, 12), (0.45, -18), (0.62, 16), (0.8, -8), (s, 0)), "flame.lungo": k((0, 0), (0.3, 0.05), (0.6, 0.35), (0.9, 0.08), (s, 0)),
        "tail1.giro": k((0, 0), (0.28, 20), (0.4, -14), (0.6, 28), (0.75, 12), (1.05, 12), (s, 0)), "tail2.giro": k((0, 0), (0.3, 14), (0.44, -12), (0.62, 16), (0.8, 2), (s, 0)),
        "tail3.giro": k((0, 0), (0.32, 12), (0.48, -14), (0.66, 14), (0.84, -4), (s, 0)), "tail4.giro": k((0, 0), (0.34, 16), (0.52, -16), (0.7, 16), (0.9, -8), (s, 0)),
    }
    # Le zampe davanti si raccolgono al petto in volo e si aprono addosso; quelle dietro spingono e seguono.
    for n, late in (("fn", 0.0), ("ff", 0.02)):
        t[f"{n}.x"] = k((0, 0), (0.29, 0), (0.4 + late, 20), (0.52 + late, 4), (0.64 + late, 30), (0.72, 24), (0.88, 18), (1.02, 8), (1.18, 0), (s, 0))
        t[f"{n}.y"] = k((0, 0), (0.29, 0), (0.38 + late, 28), (0.52 + late, 20), (0.63 + late, 36), (0.7, 14), (0.76, 6), (0.88, 6), (1.02, 14), (1.18, 0), (s, 0))
        t[f"{n}.giro"] = k((0, 0), (0.29, 0), (0.4 + late, 36), (0.52 + late, 60), (0.63 + late, -38), (0.72, -6), (0.88, 0), (1.02, 30), (1.18, 0), (s, 0))
    for n, late in (("hn", 0.0), ("hf", 0.02)):
        t[f"{n}.x"] = k((0, 0), (0.3, 0), (0.4 + late, -20), (0.54 + late, 10), (0.68, 2), (0.88, 0), (1.03, 6), (1.18, 0), (s, 0))
        t[f"{n}.y"] = k((0, 0), (0.3, 0), (0.4 + late, 4), (0.54 + late, 18), (0.68, 6), (0.78, 0), (0.88, 0), (1.03, 12), (1.18, 0), (s, 0))
        t[f"{n}.giro"] = k((0, 0), (0.3, 0), (0.38 + late, 46), (0.54 + late, 30), (0.68, 4), (0.88, 0), (1.03, 26), (1.18, 0), (s, 0))
    return {"seconds": s, "loop": False, "beats": (0.3, 0.68, 0.88, 1.18), "tracks": t}


def breathe():
    """Il tiro dalla bocca. Momenti: carico, spara, finisce di soffiare, e' tornato."""
    s = 1.15
    k = lambda *p: keys(s, p)
    shake = [(0.36 + 0.05 * i, 1.6 if i % 2 else -1.6) for i in range(6)]
    t = {
        "body.x": k((0, 0), (0.24, -8), (0.34, 5), (0.62, 3), (0.95, 0), (s, 0)), "body.y": k((0, 0), (0.24, -3), (0.34, -5), (0.62, -5), (0.95, 0), (s, 0)),
        "body.giro": k((0, 0), (0.24, -7), (0.34, 5), (0.62, 4), (0.95, 0), (s, 0)),
        "chest.y": k((0, 0), (0.24, 5), (0.34, -2), (0.62, -2), (s, 0)), "chest.lungo": k((0, 0), (0.24, 0.09), (0.36, -0.02), (0.62, 0), (s, 0)),
        "neck.giro": k((0, 0), (0.24, -24), (0.34, 20), (0.62, 16), (0.95, -2), (s, 0)), "neck.lungo": k((0, 0), (0.24, -0.08), (0.34, 0.22), (0.62, 0.12), (0.95, 0), (s, 0)),
        "head.giro": k((0, 0), (0.24, -10), (0.33, -24), *[(at, -23 + v) for at, v in shake], (0.95, 2), (s, 0)),
        "head.x": k((0, 0), (0.24, -4), (0.34, 6), (0.62, 3), (0.9, 0), (s, 0)),
        "jaw.giro": k((0, 0), (0.18, 4), (0.27, 14), (0.33, 50), (0.56, 46), (0.72, 6), (0.8, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.12, 0.75), (0.24, 0.7), (0.33, 0.35), (0.62, 0.4), (0.85, 0), (s, 0)), "lid_far.lungo": k((0, 0), (0.12, 0.7), (0.24, 0.65), (0.33, 0.3), (0.62, 0.35), (0.85, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.24, -10), (0.36, -30), (0.62, -24), (0.95, 5), (s, 0)), "ear_far.giro": k((0, 0), (0.24, -6), (0.36, -16), (0.62, -14), (s, 0)),
        "flame.giro": k((0, 0), (0.24, 10), (0.38, -20), (0.62, -12), (s, 0)), "flame.lungo": k((0, 0), (0.26, 0.12), (0.36, 0.42), (0.62, 0.25), (0.95, 0), (s, 0)),
        "tail1.giro": k((0, 0), (0.24, -8), (0.36, 24), (0.62, 18), (s, 0)), "tail2.giro": k((0, 0), (0.26, -8), (0.4, 18), (0.66, 8), (s, 0)),
        "tail3.giro": k((0, 0), (0.28, -8), (0.44, 16), (0.7, 0), (s, 0)), "tail4.giro": k((0, 0), (0.3, -10), (0.48, 18), (0.74, -6), (s, 0)),
        # Punta le zampe davanti; quelle dietro restano piantate.
        "fn.x": k((0, 0), (0.24, 0), (0.33, 9), (0.64, 9), (0.86, 0), (s, 0)), "fn.y": k((0, 0), (0.24, 0), (0.28, 8), (0.34, 0), (0.64, 0), (0.75, 5), (0.86, 0), (s, 0)),
        "hn.giro": k((0, 0), (0.24, 0), (0.36, 10), (0.62, 8), (0.9, 0), (s, 0)), "hf.giro": k((0, 0), (0.24, 0), (0.36, 10), (0.62, 8), (0.9, 0), (s, 0)),
    }
    return {"seconds": s, "loop": False, "beats": (0.24, 0.34, 0.5, 0.95), "tracks": t}


def stamp():
    """Posa qualcosa a terra: alza una zampa, la pianta e gratta. Momenti come nel tiro."""
    s = 1.15
    k = lambda *p: keys(s, p)
    t = {
        "body.x": k((0, 0), (0.24, -6), (0.34, 7), (0.66, 5), (0.95, 0), (s, 0)), "body.y": k((0, 0), (0.24, 1), (0.34, -7), (0.66, -6), (0.95, 0), (s, 0)),
        "body.giro": k((0, 0), (0.24, -12), (0.34, 9), (0.66, 7), (0.95, 0), (s, 0)), "chest.y": k((0, 0), (0.24, 4), (0.35, -4), (0.66, -3), (s, 0)),
        "neck.giro": k((0, 0), (0.24, -10), (0.36, 26), (0.66, 22), (0.95, -2), (s, 0)), "neck.lungo": k((0, 0), (0.36, 0.1), (0.66, 0.06), (0.95, 0), (s, 0)),
        "head.giro": k((0, 0), (0.24, 10), (0.36, 4), (0.45, -2), (0.54, 5), (0.63, -2), (0.95, 0), (s, 0)),
        "jaw.giro": k((0, 0), (0.3, 6), (0.38, 18), (0.6, 12), (0.8, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.2, 0.2), (0.36, 0.5), (0.66, 0.4), (0.9, 0), (s, 0)), "lid_far.lungo": k((0, 0), (0.2, 0.2), (0.36, 0.45), (0.66, 0.35), (0.9, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.24, 8), (0.38, -22), (0.66, -16), (s, 0)), "ear_far.giro": k((0, 0), (0.24, 5), (0.38, -12), (0.66, -8), (s, 0)),
        "flame.giro": k((0, 0), (0.24, 12), (0.38, -16), (0.6, 8), (s, 0)), "flame.lungo": k((0, 0), (0.24, 0.08), (0.37, 0.32), (0.66, 0.1), (s, 0)),
        "tail1.giro": k((0, 0), (0.24, -10), (0.38, 26), (0.66, 18), (s, 0)), "tail2.giro": k((0, 0), (0.26, -6), (0.42, 14), (0.68, 6), (s, 0)),
        "tail3.giro": k((0, 0), (0.28, -6), (0.46, 14), (0.7, 0), (s, 0)), "tail4.giro": k((0, 0), (0.3, -8), (0.5, 16), (0.74, -4), (s, 0)),
        "fn.x": k((0, 0), (0.08, 0), (0.22, 12), (0.33, 22), (0.42, 22), (0.5, 12), (0.58, 21), (0.68, 12), (0.76, 12), (0.95, 0), (s, 0)),
        "fn.y": k((0, 0), (0.08, 0), (0.22, 34), (0.26, 34), (0.34, 0), (0.44, 0), (0.5, 0), (0.54, 6), (0.58, 0), (0.76, 0), (0.86, 6), (0.95, 0), (s, 0)),
        "fn.giro": k((0, 0), (0.08, 0), (0.2, 46), (0.27, -20), (0.34, 0), (0.95, 0), (s, 0)),
    }
    return {"seconds": s, "loop": False, "beats": (0.24, 0.34, 0.5, 0.95), "tracks": t}


def howl():
    """Il muso al cielo per chiamare il colpo. Momenti: e' su, comincia a scendere, e' tornato."""
    s = 1.3
    k = lambda *p: keys(s, p)
    call = [(0.34 + 0.06 * i, 1.8 if i % 2 else -1.8) for i in range(9)]
    t = {
        "body.y": k((0, 0), (0.12, -6), (0.26, 0), (0.86, 0), (1.1, -1), (s, 0)), "body.x": k((0, 0), (0.12, 2), (0.26, -5), (0.86, -4), (1.1, 0), (s, 0)),
        "body.giro": k((0, 0), (0.12, 3), (0.26, -12), (0.86, -10), (1.1, 1), (s, 0)), "chest.y": k((0, 0), (0.12, -3), (0.28, 3), (0.86, 2), (s, 0)),
        "chest.lungo": k((0, 0), (0.12, -0.03), (0.28, 0.06), (0.86, 0.02), (s, 0)),
        "neck.giro": k((0, 0), (0.12, 12), (0.27, -20), (0.86, -17), (1.1, 2), (s, 0)), "neck.lungo": k((0, 0), (0.12, -0.05), (0.28, 0.18), (0.86, 0.12), (1.1, 0), (s, 0)),
        "head.giro": k((0, 0), (0.12, 14), (0.28, -40), *[(at, -38 + v) for at, v in call], (1.1, 3), (s, 0)),
        "jaw.giro": k((0, 0), (0.14, 0), (0.28, 40), (0.6, 44), (0.84, 32), (1.0, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.12, 0.5), (0.28, 0.9), (0.84, 0.9), (1.05, 0), (s, 0)), "lid_far.lungo": k((0, 0), (0.12, 0.5), (0.28, 0.9), (0.84, 0.9), (1.05, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.14, 8), (0.3, -26), (0.84, -22), (1.1, 6), (s, 0)), "ear_far.giro": k((0, 0), (0.14, 5), (0.3, -14), (0.84, -12), (s, 0)),
        "flame.giro": k((0, 0), (0.14, -8), (0.3, 10), (0.5, 2), (0.7, 12), (0.9, 0), (s, 0)), "flame.lungo": k((0, 0), (0.14, 0), (0.32, 0.36), (0.6, 0.22), (0.8, 0.34), (1.05, 0), (s, 0)),
        "tail1.giro": k((0, 0), (0.12, -8), (0.3, 22), (0.86, 20), (s, 0)), "tail2.giro": k((0, 0), (0.14, -6), (0.33, 16), (0.86, 12), (s, 0)),
        "tail3.giro": k((0, 0), (0.16, -6), (0.36, 14), (0.6, 2), (0.86, 10), (s, 0)), "tail4.giro": k((0, 0), (0.18, -8), (0.4, 16), (0.64, -4), (0.9, 10), (s, 0)),
    }
    return {"seconds": s, "loop": False, "beats": (0.28, 0.86, 1.1), "tracks": t}


def cheer():
    """Si raccoglie, poi si raddrizza e incita i compagni. Momenti: raccolto, si raddrizza."""
    s = 1.5
    k = lambda *p: keys(s, p)
    hold = [(0.26 + 0.05 * i, 0.7 if i % 2 else -0.7) for i in range(6)]
    t = {
        "body.y": k((0, 0), (0.2, -9), *[(at, -9 + v) for at, v in hold], (0.55, -10), (0.68, 2), (0.8, 0), (1.1, 0), (s, 0)),
        "body.giro": k((0, 0), (0.2, 4), (0.55, 5), (0.68, -13), (1.05, -9), (s, 0)), "body.x": k((0, 0), (0.2, -3), (0.55, -4), (0.7, 0), (s, 0)),
        "chest.y": k((0, 0), (0.2, -3), (0.55, -3), (0.7, 3), (1.05, 1), (s, 0)), "hips.y": k((0, 0), (0.2, 2), (0.55, 2), (0.7, -2), (s, 0)),
        "neck.giro": k((0, 0), (0.2, 14), (0.55, 15), (0.7, -8), (1.05, -5), (s, 0)), "neck.lungo": k((0, 0), (0.2, -0.08), (0.55, -0.08), (0.7, 0.12), (1.1, 0.02), (s, 0)),
        "head.giro": k((0, 0), (0.2, 12), (0.55, 13), (0.68, -16), (0.76, -8), (0.84, -18), (0.92, -9), (1.1, -4), (s, 0)),
        "jaw.giro": k((0, 0), (0.55, 0), (0.67, 40), (0.76, 10), (0.84, 40), (0.93, 6), (1.05, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.18, 0.85), (0.55, 0.85), (0.66, 0), (s, 0)), "lid_far.lungo": k((0, 0), (0.18, 0.85), (0.55, 0.85), (0.66, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.2, -18), (0.55, -18), (0.68, 10), (s, 0)), "ear_far.giro": k((0, 0), (0.2, -10), (0.55, -10), (0.68, 6), (s, 0)),
        "flame.giro": k((0, 0), (0.2, -6), (0.55, -6), (0.7, 12), (0.9, -4), (s, 0)), "flame.lungo": k((0, 0), (0.2, -0.05), (0.55, 0.05), (0.7, 0.4), (1.0, 0.15), (s, 0)),
        "tail1.giro": k((0, 0), (0.2, -10), (0.55, -10), (0.72, 28), (1.05, 20), (s, 0)), "tail2.giro": k((0, 0), (0.22, -8), (0.57, -8), (0.76, 20), (1.05, 10), (s, 0)),
        "tail3.giro": k((0, 0), (0.24, -8), (0.59, -8), (0.78, 20), (0.95, -6), (1.12, 10), (s, 0)), "tail4.giro": k((0, 0), (0.26, -10), (0.61, -10), (0.8, 24), (0.97, -12), (1.14, 12), (s, 0)),
        "fn.y": k((0, 0), (0.56, 0), (0.7, 20), (0.95, 17), (1.12, 0), (s, 0)), "fn.x": k((0, 0), (0.56, 0), (0.7, 9), (0.95, 9), (1.12, 0), (s, 0)),
        "fn.giro": k((0, 0), (0.56, 0), (0.7, 40), (0.95, 34), (1.1, 0), (s, 0)),
    }
    return {"seconds": s, "loop": False, "beats": (0.2, 0.55), "tracks": t}


def dodge():
    """Un balzo indietro, raccolto. Momenti: e' indietro, e' tornato."""
    s = 0.55
    k = lambda *p: keys(s, p)
    t = {
        "body.y": k((0, 0), (0.05, -3), (0.14, 12), (0.24, -7), (0.36, 0), (s, 0)), "body.giro": k((0, 0), (0.1, -12), (0.24, 7), (0.4, 0), (s, 0)),
        "neck.giro": k((0, 0), (0.12, -22), (0.26, -8), (0.42, 2), (s, 0)), "head.giro": k((0, 0), (0.12, 14), (0.26, 4), (s, 0)),
        "hips.x": k((0, 0), (0.12, 7), (0.26, 0), (s, 0)), "chest.x": k((0, 0), (0.12, -7), (0.26, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.06, 0.5), (0.24, 0.3), (0.36, 0), (s, 0)), "lid_far.lungo": k((0, 0), (0.06, 0.45), (0.24, 0.25), (0.36, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.12, -24), (0.36, 4), (s, 0)), "ear_far.giro": k((0, 0), (0.12, -14), (0.36, 2), (s, 0)),
        "tail1.giro": k((0, 0), (0.12, -14), (0.28, 16), (s, 0)), "tail2.giro": k((0, 0), (0.14, -12), (0.3, 12), (s, 0)), "tail3.giro": k((0, 0), (0.16, -10), (0.32, 10), (s, 0)),
    }
    for n, late, high in (("fn", 0.0, 22.0), ("ff", 0.02, 22.0), ("hn", 0.02, 13.0), ("hf", 0.03, 13.0)):
        t[f"{n}.y"] = k((0, 0), (0.03 + late, 0), (0.12 + late, high), (0.24, 0), (s, 0))
        t[f"{n}.giro"] = k((0, 0), (0.03 + late, 0), (0.12 + late, 26), (0.24, 0), (s, 0))
    return {"seconds": s, "loop": False, "beats": (0.13, 0.36), "tracks": t}


def hop():
    """Un balzo in avanti o sul posto. Momento: tocca terra."""
    s = 0.7
    k = lambda *p: keys(s, p)
    t = {
        "body.y": k((0, -6), (0.08, 3), (0.24, 4), (0.4, -5), (0.47, -9), (0.58, 1), (s, 0)), "body.giro": k((0, 0), (0.08, -12), (0.22, -4), (0.38, 13), (0.5, 2), (s, 0)),
        "chest.x": k((0, -4), (0.1, 7), (0.24, -2), (0.38, 6), (0.5, -2), (s, 0)), "hips.x": k((0, 5), (0.1, -7), (0.26, 5), (0.4, 4), (0.5, 0), (s, 0)),
        "hips.giro": k((0, 6), (0.1, -8), (0.28, 12), (0.42, 4), (s, 0)),
        "neck.giro": k((0, 0), (0.1, 12), (0.38, 2), (0.48, 12), (0.6, -2), (s, 0)), "head.giro": k((0, 0), (0.1, -6), (0.38, -12), (0.48, 2), (s, 0)),
        "ear_near.giro": k((0, 0), (0.12, -20), (0.36, 12), (0.5, -6), (s, 0)), "ear_far.giro": k((0, 0), (0.12, -12), (0.36, 7), (s, 0)),
        "flame.giro": k((0, 0), (0.12, -12), (0.38, 12), (0.52, -4), (s, 0)),
        "tail1.giro": k((0, 0), (0.12, 6), (0.36, 22), (0.5, 2), (s, 0)), "tail2.giro": k((0, 0), (0.14, 2), (0.38, 14), (0.54, 0), (s, 0)),
        "tail3.giro": k((0, 0), (0.16, -10), (0.4, 14), (0.56, -4), (s, 0)), "tail4.giro": k((0, 0), (0.18, -12), (0.42, 16), (0.58, -6), (s, 0)),
        "fn.x": k((0, 0), (0.1, 16), (0.24, 6), (0.38, 12), (0.5, 4), (0.62, 0), (s, 0)), "fn.y": k((0, 0), (0.1, 16), (0.24, 14), (0.4, 0), (s, 0)),
        "fn.giro": k((0, 0), (0.1, 30), (0.24, 44), (0.36, -12), (0.42, 0), (s, 0)),
        "ff.x": k((0, 0), (0.12, 14), (0.26, 4), (0.4, 12), (0.52, 4), (0.64, 0), (s, 0)), "ff.y": k((0, 0), (0.12, 16), (0.26, 14), (0.42, 0), (s, 0)),
        "ff.giro": k((0, 0), (0.12, 30), (0.26, 44), (0.38, -12), (0.44, 0), (s, 0)),
        "hn.x": k((0, 0), (0.1, -16), (0.28, 8), (0.42, 4), (0.56, 0), (s, 0)), "hn.y": k((0, 0), (0.1, 3), (0.28, 16), (0.42, 0), (s, 0)),
        "hn.giro": k((0, 0), (0.08, 40), (0.28, 26), (0.42, 0), (s, 0)),
        "hf.x": k((0, 0), (0.12, -16), (0.3, 8), (0.43, 4), (0.56, 0), (s, 0)), "hf.y": k((0, 0), (0.12, 3), (0.3, 16), (0.43, 0), (s, 0)),
        "hf.giro": k((0, 0), (0.1, 40), (0.3, 26), (0.43, 0), (s, 0)),
    }
    return {"seconds": s, "loop": False, "beats": (0.42,), "tracks": t}


def fall(down, nod, chin, rump):
    """Le zampe cedono, la pancia tocca terra, poi la testa. L'ultima posa resta.
    down = di quanto scende il corpo, nod e chin = di quanto girano e scendono collo e testa,
    rump = di quanto resta piu' su il sedere."""
    s = 1.0
    k = lambda *p: keys(s, p)
    t = {
        "body.y": k((0, 0), (0.08, 5), (0.35, -down - 2), (0.46, -down + 4), (0.58, -down), (s, -down)), "body.x": k((0, 0), (0.08, -7), (0.35, -4), (s, -4)),
        "body.giro": k((0, 0), (0.08, -9), (0.24, 8), (0.38, 2), (s, 0)), "hips.y": k((0, 0), (0.2, rump * 0.5), (0.42, rump), (s, rump)),
        "neck.giro": k((0, 0), (0.08, -20), (0.3, nod * 0.4), (0.44, nod * 0.55), (0.62, nod * 1.06), (0.7, nod * 0.94), (0.8, nod), (s, nod)),
        "head.giro": k((0, 0), (0.08, -12), (0.3, 10), (0.45, -6), (0.64, -nod * 0.75 + 4), (0.8, -nod * 0.75), (s, -nod * 0.75)),
        "head.y": k((0, 0), (0.45, 0), (0.62, -chin), (0.69, -chin + 2), (0.78, -chin), (s, -chin)),
        "jaw.giro": k((0, 0), (0.06, 26), (0.3, 16), (0.6, 14), (0.75, 5), (s, 5)),
        "lid_near.lungo": k((0, 0), (0.05, 0.8), (0.2, 0.5), (0.5, 0.6), (0.72, 1), (s, 1)), "lid_far.lungo": k((0, 0), (0.05, 0.8), (0.2, 0.5), (0.5, 0.6), (0.72, 1), (s, 1)),
        "ear_near.giro": k((0, 0), (0.1, -26), (0.4, 10), (0.7, -26), (s, -22)), "ear_far.giro": k((0, 0), (0.1, -14), (0.4, 6), (0.7, -14), (s, -12)),
        "flame.giro": k((0, 0), (0.1, -14), (0.4, 14), (0.7, 0), (s, 0)), "flame.lungo": k((0, 0), (0.4, -0.15), (0.8, -0.34), (s, -0.34)),
        "tail1.giro": k((0, 0), (0.1, 20), (0.35, 20), (0.5, 2), (0.7, 7), (s, 6)), "tail2.giro": k((0, 0), (0.12, 16), (0.38, 14), (0.56, -2), (0.76, 2), (s, 2)),
        "tail3.giro": k((0, 0), (0.14, 14), (0.4, 14), (0.6, -10), (0.8, -5), (s, -6)), "tail4.giro": k((0, 0), (0.16, 16), (0.42, 16), (0.64, -12), (0.84, -6), (s, -8)),
        # Le zampe scivolano via, davanti e dietro.
        "fn.x": k((0, 0), (0.12, 0), (0.34, 26), (s, 28)), "fn.y": k((0, 0), (0.08, 7), (0.16, 0), (s, 0)),
        "ff.x": k((0, 0), (0.14, 0), (0.36, 20), (s, 21)), "ff.y": k((0, 0), (0.08, 5), (0.16, 0), (s, 0)),
        "hn.x": k((0, 0), (0.12, 0), (0.34, 10), (s, 11)), "hf.x": k((0, 0), (0.12, 0), (0.34, 12), (s, 13)),
    }
    return {"seconds": s, "loop": False, "beats": (0.35,), "tracks": t}


def rise(lying):
    """Dal disteso si puntella davanti, si tira su e si scrolla. Parte dall'ultima posa di chi cade."""
    s = 1.05
    end = {name: float(values[-1]) for name, values in lying["tracks"].items()}
    t = {name: keys(s, [(0, v), (0.12, v), (0.46, v * 0.12), (0.6, 0), (s, 0)]) for name, v in end.items() if v}
    more = {
        "body.y": [(0, 0), (0.42, 0), (0.54, 5), (0.68, -3), (s, 0)], "body.giro": [(0, 0), (0.12, 0), (0.3, -15), (0.5, -4), (0.62, 0), (s, 0)],
        "neck.giro": [(0, 0), (0.1, 0), (0.28, -14), (0.55, 0), (s, 0)],
        "head.giro": [(0, 0), (0.55, 0), (0.62, 13), (0.69, -13), (0.76, 11), (0.83, -8), (0.92, 0), (s, 0)],
        "ear_near.giro": [(0, 0), (0.58, 0), (0.65, -22), (0.72, 20), (0.79, -16), (0.9, 0), (s, 0)],
        "flame.lungo": [(0, 0), (0.5, 0.05), (0.66, 0.34), (0.9, 0), (s, 0)],
        "tail1.giro": [(0, 0), (0.4, 12), (0.66, 16), (0.9, 0), (s, 0)], "tail3.giro": [(0, 0), (0.6, -8), (0.72, 12), (0.86, -6), (s, 0)],
        "fn.y": [(0, 0), (0.18, 0), (0.28, 7), (0.38, 0), (s, 0)], "ff.y": [(0, 0), (0.28, 0), (0.38, 7), (0.48, 0), (s, 0)],
        "hn.y": [(0, 0), (0.36, 0), (0.46, 5), (0.55, 0), (s, 0)], "hf.y": [(0, 0), (0.4, 0), (0.5, 5), (0.58, 0), (s, 0)],
    }
    for name, points in more.items():
        t[name] = t.get(name, 0.0) + keys(s, points)
    return {"seconds": s, "loop": False, "beats": (), "tracks": t}


def clips(down=30.0, nod=34.0, chin=15.0, rump=12.0):
    import rig_moods
    lying = fall(down, nod, chin, rump)
    return {**rig_moods.four_legs(), "fermo": idle(), "cammina": walk(), "corre": run(), "morde": bite(), "piomba": pounce(), "soffia": breathe(), "posa": stamp(),
            "chiama": howl(), "incita": cheer(), "colpito": hurt(), "schiva": dodge(), "balza": hop(), "cade": lying, "si_rialza": rise(lying), "galoppa": bound()}


def softly(made, bones, **seconds):
    """Gli umori che cambiano molto la posa ci arrivano piano, con tutto il corpo: teme=0.5 (vedi "slow" in RigBody)."""
    for title, much in seconds.items():
        made[title]["slow"] = (much, [bone[0] for bone in bones])
    return made
