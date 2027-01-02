"""Un corpo a quattro zampe, per chi non e' un furetto: qui c'e' solo come si muove (si impenna facendo perno dietro, si pianta
facendo perno davanti, rotola attorno al suo mezzo, la testa rientra e scatta, la coda va un osso dopo l'altro).
Che cosa fa ognuno sta in un file per carattere: rig_ferruga_moves, rig_elmuga_moves, e cosi' via.

I momenti si scrivono in una riga: ".3:27 .46:0" = a 0,3 secondi vale 27, a 0,46 torna a zero. Comincia e finisce a zero da se'
(in tondo: finisce dove comincia). "^.4:5" = resta fermo e scatta li' in un attimo, come una macchina;
".5~.8:17:1.5" = fra 0,5 e 0,8 trema di 1,5 attorno a 17."""

import numpy as np

from rig_moves import RATE, cycle, keys, paw
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_ram import FEET, shake

SNAP = 0.05
CHANNELS = ("x", "y", "giro", "lungo", "largo")
TAU = 2 * np.pi
# Quanto dura ogni momento e i suoi passaggi (gli stessi per tutti: il duello ci stira sopra i suoi tempi).
WHEN = {"morde": (1.15, (0.34, 0.46, 0.74, 1.04, 0.10, 0.22)), "piomba": (1.4, (0.3, 0.68, 0.88, 1.18)), "soffia": (1.15, (0.24, 0.34, 0.5, 0.95)), "posa": (1.15, (0.24, 0.34, 0.5, 0.95)),
        "chiama": (1.3, (0.28, 0.86, 1.1)), "incita": (1.5, (0.2, 0.55)), "schiva": (0.55, (0.13, 0.36)), "balza": (0.7, (0.42,)), "cade": (1.0, (0.35,)), "esulta": (JOY, None), "trionfa": (TRIUMPH, None), "sussulta": (FLINCH, None)}


def moments(s, text, loop=False):
    """Dalla riga ai momenti."""
    points = []
    for word in text.split():
        head, *rest = word.split(":")
        if "~" in head:
            start, end = (float(v) for v in head.split("~"))
            points += shake(start, end, float(rest[1]), float(rest[0]), float(rest[2]) if len(rest) > 2 else 0.04, False)
        elif head[0] == "^":
            at = float(head[1:])
            if not points or at - SNAP > points[-1][0] + 1e-4:
                points.append((at - SNAP, points[-1][1] if points else 0.0))
            points.append((at, float(rest[0])))
        else:
            points.append((float(head), float(rest[0])))
    if points[0][0] > 0:
        points.insert(0, (0.0, 0.0))
    if points[-1][0] < s:
        points.append((s, points[0][1] if loop else 0.0))
    return points


def curve(s, how, loop=False):
    """Un canale intero, da una riga, da un numero fisso, da una funzione del giro (0-1) o gia' fatto."""
    n = int(round(s * RATE)) + 1
    if isinstance(how, list):
        return sum(curve(s, one, loop) for one in how)
    if isinstance(how, str):
        return keys(s, moments(s, how, loop))[:n]
    if callable(how):
        return cycle(s, how)[:n]
    return np.full(n, float(how)) if np.isscalar(how) else np.asarray(how, float)


class Four:
    """Le misure che servono, prese dalle ossa. down = quanto scende quando e' a terra; splay = dove finiscono le zampe allora
    (fn, ff, hn, hf); middle = il mezzo attorno a cui rotola; whip = come si divide la coda fra le sue ossa; late = di quanto
    ogni osso della coda arriva dopo quello prima."""

    def __init__(self, bones, down=20.0, splay=(24.0, 18.0, -10.0, -8.0), middle=None, whip=None, late=0.03, hip=None, shoulder=None):
        at = {b[0]: np.array(b[2], float) for b in bones}
        ends = {b[0]: np.array(b[3], float) for b in bones}
        self.names = list(at)
        self.pivot = at["body"]
        self.feet = [f for f in FEET + ("mn", "mf") if f + "3" in at]      # mn, mf = quelle di mezzo, per chi ne ha sei
        self.legs = [(f + "1", f + "2", f + "3") for f in self.feet]
        self.soles = {f: at[f + "3"] for f in self.feet}
        self.joints = {f: at.get(f + "1", at[f + "3"]) for f in self.feet}
        pair = lambda a, b: (self.joints[a] + self.joints[b]) / 2
        self.hip = np.array(hip, float) if hip else pair("hn", "hf")
        self.shoulder = np.array(shoulder, float) if shoulder else pair("fn", "ff")
        self.middle = np.array(middle, float) if middle else self.pivot - (0.0, 45.0)
        self.tail = [n for n in self.names if n.startswith("tail")]
        self.whip = whip or [1.0 / max(len(self.tail), 1)] * len(self.tail)
        self.late, self.down, self.splay = late, down, splay
        self.ends = ends

    def turned(self, point, degrees):
        """Di quanto si sposta un punto (avanti, in su) se il corpo gira attorno al suo perno (+ = il muso scende)."""
        a = np.radians(degrees)
        fore, up = self.pivot[0] - point[0], self.pivot[1] - point[1]
        return fore * np.cos(a) + up * np.sin(a) - fore, -fore * np.sin(a) + up * np.cos(a) - up


def scaled(text, much):
    """La stessa riga, piu' forte o piu' piano (o al contrario)."""
    def word(w):
        at, *rest = w.split(":")
        return ":".join([at, f"{float(rest[0]) * much:.3g}"] + ([f"{abs(float(rest[1]) * much):.3g}"] + rest[2:] if len(rest) > 1 else []))
    return " ".join(word(w) for w in text.split())


def later(text, dt):
    """La stessa riga, un attimo dopo (chi comincia o finisce fermo da qualche parte resta li')."""
    words = []
    for i, w in enumerate(text.split()):
        at, rest = w.split(":", 1)
        stay = float(at.strip("^").split("~")[0]) == 0.0 or (i == len(text.split()) - 1 and abs(float(rest.split(":")[0])) > 1e-6)
        sign = "^" if at[0] == "^" else ""
        words.append(w if stay else sign + "~".join(f"{float(v) + dt:.4g}" for v in at.strip("^").split("~")) + ":" + rest)
    return " ".join(words)


def follow(shares, how, lag=0.012):
    """Un pezzo dopo l'altro: shares = {osso: quanto vale 1}, dalla radice alla punta; ognuno parte un attimo dopo quello prima.
    how e' una riga di momenti (o piu' d'una, in un elenco), una funzione del giro o un numero fermo."""
    if isinstance(how, list):
        return layers(*(follow(shares, one, lag) for one in how))
    if np.isscalar(how) and not isinstance(how, str):
        return {bone: share * how for bone, share in shares.items()}
    if callable(how):
        return {bone: (lambda p, b=share, d=lag * i: b * how(p - d)) for i, (bone, share) in enumerate(shares.items())}
    return {bone: scaled(later(how, lag * i), share) for i, (bone, share) in enumerate(shares.items())}


def layers(*parts):
    """Piu' cose sullo stesso osso, sommate (righe, funzioni del giro o numeri: si mescolano)."""
    made = {}
    for part in parts:
        for bone, how in part.items():
            made.setdefault(bone, []).append(how)
    return {bone: hows[0] if len(hows) == 1 else hows for bone, hows in made.items()}


def book(r):
    """Dove si scrivono i momenti: do("morde", ...) coi tempi di WHEN, do("fermo", 4.0, loop=True, ...) coi suoi."""
    made = {}

    def do(title, s=None, loop=False, **how):
        seconds, beats = WHEN.get(title, (s, None))
        made[title] = act(r, s or seconds, beats, loop, **how)
    return made, do


def act(r, s, beats=None, loop=False, **how):
    """Un movimento. Il corpo: x, y; rear = si impenna (perno dietro); kneel = cede davanti (stesso perno); dive = si pianta
    davanti e alza il sedere; roll = rotola (gradi, + = in avanti); front, back = quanto le zampe seguono il corpo invece di stare
    piantate (0-1); tumble = chi fa una capriola o si stende: le zampe girano col corpo invece di restargli sotto (0-1); puff = gonfio, squash = schiacciato. La testa: head = gradi, + = il muso scende; reach, nod = avanti, in giu'.
    lid = tutti gli occhi; ears; tail = la coda intera (gradi, + = in su), wag = quanto scodinzola, wags = volte al secondo.
    I piedi: fn_x, fn_y, fn_g (il giro)... Ogni altro nome e' un osso: jaw, crest, ruff_lungo; lid_near = quell'occhio solo."""
    c = lambda name, base=0.0: curve(s, how.pop(name, base), loop)
    n = len(c("", 0.0))
    up, low, over, roll = c("rear"), c("kneel"), c("dive"), c("roll")
    front, back, tumble = c("front"), c("back"), c("tumble")
    turn = low + over - up + roll
    hx, hy = r.turned(r.hip, low - up)
    sx, sy = r.turned(r.shoulder, over)
    mx, my = r.turned(r.middle, roll)
    t = {"body.x": c("x") - hx - sx - mx, "body.y": c("y") - hy - sy - my, "body.giro": turn}
    fat, flat = c("puff"), c("squash")
    for bone in ("body", "chest", "hips"):
        t[f"{bone}.lungo"], t[f"{bone}.largo"] = fat - flat, 1.4 * fat - 0.1 * flat
    t["head.giro"], t["head.x"], t["head.y"] = c("head"), c("reach"), -c("nod")
    ears = c("ears")
    t["ear_near.giro"], t["ear_far.giro"] = ears, -0.8 * ears
    at = np.arange(n) / RATE
    wags = max(round(s * float(how.pop("wags", 4.0))), 1) / s
    whole = c("tail")
    much = c("wag")
    for i, (bone, share) in enumerate(zip(r.tail, r.whip)):
        # In tondo il ritardo gira anche lui.
        back_at = (at - r.late * i) % s if loop else np.maximum(at - r.late * i, 0.0)
        t[f"{bone}.giro"] = share * (np.interp(back_at, at, whole) + np.interp(back_at, at, much) * np.sin(TAU * wags * (at - r.late * i)))
        if not loop:
            t[f"{bone}.giro"][-1] = share * whole[-1]
    lid = c("lid")
    for name in r.names:
        if name.startswith("lid"):
            t[f"{name}.lungo"] = lid
    for foot in r.feet:
        share = front if foot[0] == "f" else back
        near, sole = r.turned(r.joints[foot], turn), r.turned(r.soles[foot], turn)
        dx, dy = (a + tumble * (b - a) for a, b in zip(near, sole))
        t[f"{foot}.x"] = share * (dx + t["body.x"]) + c(foot + "_x")
        t[f"{foot}.y"] = np.maximum(share * (dy + t["body.y"]) + c(foot + "_y"), 0.0)
        t[f"{foot}.giro"] = share * turn + c(foot + "_g")
    for name in list(how):
        bone, _, channel = name.rpartition("_")
        key = f"{bone}.{channel}" if channel in CHANNELS and bone else f"{name}.lungo" if name.startswith("lid") else f"{name}.giro"
        assert key.split(".")[0] in r.names, f"osso che non c'e': {name}"
        t[key] = t.get(key, 0.0) + curve(s, how[name], loop)
    alive = set(r.names) | set(r.feet) | {"drill"}
    clip = {"seconds": s, "loop": loop, "tracks": {k: v for k, v in t.items() if k.split(".")[0] in alive}}
    clip["carried"] = {foot: front if foot[0] == "f" else back for foot in r.feet}      # quanto il piede segue il corpo
    if beats is not None:
        clip["beats"] = beats
    return clip


def gait(r, s, starts, ground, stride, high, curl=14.0, late=0.8, lift=None, ahead=0.0, **how):
    """Un passo che gira in tondo: starts = quando si posa ogni zampa (fn, ff, hn, hf, e mn, mf per chi ne ha sei); ground = quanto resta a terra;
    ahead = di quanto appoggia piu' avanti del disegno (per chi ci sta gia' con la zampa indietro);
    high, curl, stride possono essere due numeri, davanti e dietro; lift(p) = quanto le zampe in aria salgono col corpo."""
    made = act(r, s, loop=True, **how)
    two = lambda v, foot: v if np.isscalar(v) else v[0 if foot[0] == "f" else 1]
    for foot, start in zip(r.feet, starts):
        for what, values in paw(s, start, ground, stride, two(high, foot), two(curl, foot), late).items():
            if what == "y" and lift is not None:
                values = values + np.where(values > 0, cycle(s, lift), 0.0)
            made["tracks"][f"{foot}.{what}"] = values + (two(ahead, foot) if what == "x" else 0.0)
    made["stride"] = stride / ground
    return made


def rise(r, lying, s, leave=(0.14, 0.5), **how):
    """Si rialza: parte dall'ultima posa di chi e' caduto (lying) e ci somma quello che fa di suo."""
    made = act(r, s, (), **how)
    for name, values in lying["tracks"].items():
        v = float(np.asarray(values)[-1])
        if abs(v) > 1e-6:
            made["tracks"][name] = made["tracks"].get(name, 0.0) + keys(s, [(0, v), (leave[0], v), (leave[1], 0.06 * v), (leave[1] + 0.12, 0), (s, 0)])
    for foot in r.feet:
        made["tracks"][f"{foot}.y"] = np.maximum(made["tracks"][f"{foot}.y"], 0.0)
        # Finche' e' a terra le zampe seguono il corpo come quando e' caduto.
        share = lying.get("carried", {}).get(foot, 0.0)
        share = float(np.asarray(share).reshape(-1)[-1])
        made["carried"][foot] = np.maximum(made["carried"][foot], keys(s, [(0, share), (leave[0], share), (leave[1], 0), (s, 0)]))
    return made


def digging(start, end, back, feet=("fn", "ff"), x=20, y=14, step=0.085):
    """Scava: le zampe davanti a turno graffiano da davanti a dietro, svelte."""
    made = {}
    for k, foot in enumerate(feet):
        fx, fy, fg = [f"{start}:0"], [f"{start}:0"], [f"{start}:0"]
        t = start + step * (1 + 0.5 * k)
        while t + step * 0.5 < end:
            fx += [f"{t:.3f}:{x}", f"{t + step * 0.5:.3f}:{-x * 0.5:.0f}"]
            fy += [f"{t - step * 0.25:.3f}:{y}", f"{t:.3f}:0", f"{t + step * 0.5:.3f}:0"]
            fg += [f"{t - step * 0.25:.3f}:22", f"{t:.3f}:0", f"{t + step * 0.5:.3f}:10"]
            t += step
        made[f"{foot}_x"], made[f"{foot}_y"], made[f"{foot}_g"] = (" ".join(v + [f"{back}:0"]) for v in (fx, fy, fg))
    return made


def one_by_one(made, names, late, first="lid_near.lungo", skip=()):
    """Gli altri occhi (o cristalli) fanno quello che fa il primo, ognuno un po' dopo."""
    for title, clip in made.items():
        if title in skip or first not in clip["tracks"]:
            continue
        lead = np.asarray(clip["tracks"][first], float)
        at = np.linspace(0, clip["seconds"], len(lead))
        for k, name in enumerate(names):
            back = at - late * (k + 1)
            clip["tracks"][f"{name}.lungo"] = np.interp(back % clip["seconds"] if clip["loop"] else np.maximum(back, 0), at, lead)
            if not clip["loop"]:
                clip["tracks"][f"{name}.lungo"][-1] = lead[-1]
    return made


def gently(made, firm=("body", "hips", "top", "fn", "ff", "hn", "hf"), **seconds):
    """Gli umori di chi ha code, braccia o dita lunghe: ci arriva piano, tutto tranne il tronco e le zampe. seconds = in quanto, per movimento."""
    loose = sorted({name.split(".")[0] for clip in made.values() for name in clip["tracks"]} - set(firm))
    loose = [name for name in loose if not name.rstrip("0123456789") in firm]
    for title, late in seconds.items():
        made[title]["slow"] = (late, loose)
    return made


def hurried(made, title, seconds):
    """Lo stesso movimento, in meno tempo: le pose sono a passo fisso, si accorciano tutte insieme."""
    clip = made[title]
    clip["beats"] = tuple(beat * seconds / clip["seconds"] for beat in clip["beats"])
    clip["seconds"] = seconds
    return made
