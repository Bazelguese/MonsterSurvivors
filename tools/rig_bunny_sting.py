"""Ghignaspina: una cosa che ha visto un coniglio una volta e adesso lo imita. Sta immobile, poi scatta. Cammina sulle braccia
come se fossero stampelle e saltella solo di dietro; batte il piede come i conigli, ma troppo forte; la testa si inclina di lato
e non si ferma dove dovrebbe. La maschera non cambia mai faccia: chi parla e' la coda, una vertebra dopo l'altra."""

import numpy as np

from rig_four import TAU, WHEN, act, book, curve, gait, scaled
from rig_moves import RATE, keys, wave

BASE = (170.0, 155.0)      # dove la coda esce dalla schiena
# Le pose della coda: da che parte guarda, dalla radice all'ultima vertebra, e dopo la barra l'aculeo.
# 90 = in su, 180 = in avanti (verso il muso), 0 = indietro, 270 o -90 = in giu'.
SHAPES = {
    "molla": "8 30 85 150 215 275 | 318",            # raccolta dietro, stretta: la carica
    "punge": "112 128 152 176 190 204 | 222",        # sopra la testa, l'aculeo davanti alla faccia
    "affonda": "116 134 158 182 200 216 | 236",
    "dritta": "46 66 84 91 93 97 | 112",             # in piedi come un'antenna
    "spia": "40 62 88 120 168 214 | 262",            # alta, curva, che guarda in basso davanti
    "dietro": "12 14 12 8 4 0 | -8",                 # tesa all'indietro
    "vela": "30 34 40 50 66 92 | 140",               # indietro e in su, nella corsa
    "bastone": "46 26 -18 -60 -62 -24 | -6",        # piantata per terra dietro
    "stesa": "2 -14 -16 -4 0 1 | -2",
    "avvolta": "22 -10 -80 -163 -183 -187 | -200", # gira attorno ai piedi
    "chiocciola": "14 36 104 186 266 342 | 418",      # arrotolata su se stessa
    "esse": "6 38 86 116 98 60 | 14",               # a esse, da ballerina
}


class Tail:
    """La coda: si danno le pose e i momenti, e ogni vertebra arriva un attimo dopo quella prima."""

    def __init__(self, r):
        self.names = [n for n in r.names if n.startswith("tail")] + ["sting"]
        spots = np.array([BASE] + [r.ends[n] for n in self.names])
        way = np.diff(spots, axis=0) * (1, -1)
        self.rest = np.degrees(np.unwrap(np.arctan2(way[:, 1], way[:, 0])))
        self.along = (way / np.linalg.norm(way, axis=1)[:, None]) ** 2
        self.shapes = {"disegno": self.rest}
        for name, text in SHAPES.items():
            chain, tip = text.split("|")
            marks = np.array([float(v) for v in chain.split()])
            self.shapes[name] = np.append(np.interp(np.linspace(0, 1, len(self.names) - 1), np.linspace(0, 1, len(marks)), marks), float(tip))

    def shape(self, name):
        """Una posa; "spia*.4+molla*.6" le mescola."""
        total, share = 0.0, 0.0
        for one in name.split("+"):
            word, _, much = one.partition("*")
            total, share = total + self.shapes[word] * float(much or 1), share + float(much or 1)
        return total / share

    def bones(self, whole):
        """Dalle direzioni (una riga per vertebra) ai giri delle ossa, ognuna rispetto a quella prima."""
        off = whole - self.rest[:, None]
        return {f"{n}": off[k] - (off[k - 1] if k else 0.0) for k, n in enumerate(self.names)}

    def go(self, s, text, lag=0.012, quiver=None):
        """text = "0:disegno .3:molla .46:punge 1.1:disegno". quiver = (da, a, gradi, volte al secondo): trema."""
        marks = [(float(w.split(":")[0]), self.shape(w.split(":")[1])) for w in text.split()]
        if marks[0][0] > 0:
            marks.insert(0, (0.0, self.rest))
        if marks[-1][0] < s:
            marks.append((s, marks[-1][1]))
        n = int(round(s * RATE)) + 1
        whole = np.zeros((len(self.names), n))
        for k in range(len(self.names)):
            late = [(t + lag * k * min(1.0, 4.0 * (s - t) / s) if 0 < t < s else t, v[k]) for t, v in marks]
            whole[k] = keys(s, late)[:n]
        if quiver:
            for start, end, much, fast in quiver if isinstance(quiver[0], tuple) else [quiver]:
                t = np.arange(n) / RATE
                on = np.clip((t - start) / 0.05, 0, 1) * np.clip((end - t) / 0.05, 0, 1)
                whole += on * much * (np.arange(len(self.names))[:, None] / 15.0) * np.sin(TAU * fast * t[None] - 0.55 * np.arange(len(self.names))[:, None])
        return self.bones(whole)

    def sway(self, s, name, much, times=1, waves=0.8, more=None):
        """In tondo: una posa, e un'onda che la percorre dalla radice alla punta. more = [(posa, quota del giro -> quanto)]."""
        n = int(round(s * RATE)) + 1
        p = np.linspace(0, 1, n)
        k = np.arange(len(self.names)) / 15.0
        whole = self.shape(name)[:, None] + much * (0.25 + 0.75 * k[:, None]) * np.sin(TAU * (times * p[None] - waves * k[:, None]))
        for other, how in more or []:
            row = np.array([how((x - 0.05 * j) % 1.0) for j in k for x in p]).reshape(len(k), n)
            whole += (self.shape(other) - self.shape(name))[:, None] * row
        return self.bones(whole)

    def longer(self, s, text):
        """Le vertebre si aprono (o si stringono) lungo la coda, da qualunque parte sia disegnata ognuna."""
        much = curve(s, text)
        made = {}
        for n, (side, up) in list(zip(self.names, self.along))[:-1]:
            made[f"{n}_lungo"], made[f"{n}_largo"] = much * up, much * (side + 0.4 * up)
        return made


def back(row, times=1.0):
    """Tutte e due le orecchie dalla stessa parte (+ = in avanti). In rig_four quella lontana va al contrario."""
    return {"ear_near": row, "ear_far": scaled(row, times) if isinstance(row, str) else (lambda p: times * row(p)) if callable(row) else times * row}


def room(clip, least=25.0):
    """La zampa dietro lontana e' corta: se la caviglia finisce troppo vicina all'anca il ginocchio salta dall'altra parte.
    Qui le si tiene lo spazio: in aria la zampa si alza meno, a terra il piede scivola un po' dalla parte dove gia' sta."""
    t = clip["tracks"]
    n = max(len(np.atleast_1d(t[k])) for k in ("body.y", "hf.x", "hf.y"))
    soft = lambda v: np.convolve(np.pad(v[:-1], 3, "wrap") if clip["loop"] else np.pad(v, 3, "edge"), np.array([1, 2, 3, 4, 3, 2, 1]) / 16.0, "valid")[np.arange(n) % (n - 1 if clip["loop"] else n)]
    row = lambda k: np.broadcast_to(np.asarray(t.get(k, 0.0), float), (n,)).copy()
    x, y, turn = row("hf.x"), row("hf.y"), np.radians(row("body.giro"))
    ahead = 3.0 + 13.0 * (1 - np.cos(turn)) + x - row("body.x")
    under = 33.0 - y - 13.0 * np.sin(turn) + row("body.y")
    lower = np.clip(np.sqrt(np.maximum(least ** 2 - ahead ** 2, 0.0)) - under, 0.0, np.maximum(y, 0.0))
    y, under = y - soft(lower), under + lower
    was = x.copy()
    side, inside = 1.0, False
    for k in range(n):
        need = np.sqrt(max(least ** 2 - under[k] ** 2, 0.0))
        if abs(ahead[k]) < need:
            side = side if inside else (1.0 if ahead[k] >= 0 else -1.0)
            x[k] += side * need - ahead[k]
        inside = abs(ahead[k]) < need
    t["hf.x"], t["hf.y"] = was + soft(x - was), y
    return clip


def rounded(clip, names):
    """Liscia le tracce di un giro (l'ultimo fotogramma e' il primo)."""
    for name, row in clip["tracks"].items():
        row = np.asarray(row, float)
        if name.split(".")[0] in names and row.ndim and len(row) > 8:
            wide = np.convolve(np.pad(row[:-1], 3, "wrap"), np.array([1, 3, 5, 6, 5, 3, 1]) / 24.0, "valid")
            clip["tracks"][name] = wide[np.arange(len(row)) % (len(row) - 1)]


def clips(r):
    made, plain = book(r)
    tail = Tail(r)

    def level(clip, much=1.0):
        """La coda guarda dove dice la sua posa, comunque sia girato il corpo."""
        t = clip["tracks"]
        t["tail1.giro"] = t["tail1.giro"] - much * t["body.giro"]
        return clip

    def do(title, s=None, loop=False, whip=None, long=None, sink=None, much=1.0, **how):
        """whip = la coda; sink = quanto una caviglia scende sotto il suo posto (chi e' steso ha il piede per piatto)."""
        seconds = WHEN.get(title, (s,))[0]
        if isinstance(whip, tuple):
            whip = tail.go(seconds, *whip) if not isinstance(whip[-1], dict) else tail.go(seconds, *whip[:-1], **whip[-1])
        elif isinstance(whip, str):
            whip = tail.go(seconds, whip)
        plain(title, s, loop, **(whip or {}), **(tail.longer(seconds, long) if long else {}), **how)
        for foot, row in (sink or {}).items():
            made[title]["tracks"][f"{foot}.y"] = made[title]["tracks"][f"{foot}.y"] - curve(seconds, row, loop)
        level(made[title], much)

    def walk(title, s, *how, whip, **more):
        made[title] = level(gait(r, s, *how, **whip, **more))
        if title != "cammina":      # stacco e appoggio arrotondati: in corsa una zampa non cambia passo di colpo
            for _ in range(2 if title == "galoppa" else 1):
                rounded(made[title], ("fn", "ff", "hn", "hf", "body", "chest"))
            rounded(room(made[title]), ("hf",))

    # Fermo: immobile. Solo la coda si muove, piano, un'onda alla volta. Poi la testa scatta di lato, troppo; aspetta; ancora un po'; e di colpo torna.
    do("fermo", 6.0, loop=True, whip=tail.sway(6.0, "disegno", 5.0, 2, 0.9, [("spia", lambda p: 0.5 * np.exp(-((p - 0.55) / 0.13) ** 2))]),
       y=wave(0.7, 0.0, 2, -0.7), chest=wave(0.6, 0.1, 2), head="0:0 1.86:0 1.99:33 2.08:30 3.26:30 3.38:54 3.47:51 4.46:51 4.62:-5 4.7:1 4.85:0 6.0:0", reach="0:0 1.9:0 2.0:4 3.3:4 3.4:8 4.5:8 4.62:0 6.0:0", nod="0:0 3.3:0 3.4:-6 4.5:-6 4.62:0 6.0:0",
       lid="0:0 1.0:0 1.05:1 1.1:0 2.6:0 2.65:1 2.7:0 2.78:1 2.83:0 5.3:0 5.35:1 5.4:0", ear_near="0:0 1.2:0 1.27:-14 1.35:4 1.42:0 5.0:0 5.07:-12 5.14:3 5.2:0", ear_far="0:0 5.1:0 5.17:12 5.25:-3 5.32:0",
       ff_g="0:0 3.75:0 3.82:11 3.88:0 3.95:0 4.02:11 4.08:0 6.0:0", mane1=wave(1.2, 0.2, 2), mane3=wave(1.5, 0.4, 2))
    # Cammina: davanti sono stampelle, una alla volta, lunghe; dietro saltella a piedi pari, come ha visto fare. La maschera resta alla stessa altezza.
    hip = lambda p: np.exp(-(((p - 0.12 + 0.5) % 1.0 - 0.5) / 0.12) ** 2)
    walk("cammina", 1.05, (0.0, 0.5, 0.3, 0.34), 0.62, 37.0, (14.0, 13.0), curl=(26.0, 24.0), late=0.75, whip=tail.sway(1.05, "disegno", 7.0, 1, 0.7),
         dive=lambda p: 9.0 * hip(p) - 1.0, y=wave(1.8, 0.1, 2, -5.0), x=wave(3.0, 0.35, 2), chest=wave(3.0, 0.2, 1), head=lambda p: 5.0 - 7.0 * hip(p), reach=wave(2.0, 0.3, 2, 2.0), ear_far=wave(4.0, 0.3, 2), ear_near=wave(3.0, 0.4, 2), mane1=wave(3.0, 0.5, 2), mane3=wave(4.0, 0.5, 2), scut=wave(8.0, 0.35, 1))
    # Da elite, che va a 1,6 unita' al secondo grande 2,8 (146 pixel del disegno): striscia basso, tira su una spalla alla volta e a ogni bracciata
    # la maschera si inclina di piu', come se ascoltasse. La coda sta gia' alta, puntata.
    walk("incede", 0.8, (0.0, 0.5, 0.3, 0.36), 0.56, 65.4, (22.0, 15.0), curl=(38.0, 30.0), late=0.8, whip=tail.sway(0.8, "disegno", 6.0, 1, 0.8),
         dive=lambda p: 12.0 * hip(p) + 5.0, y=wave(2.6, 0.12, 2, -13.0), x=wave(3.0, 0.35, 2), chest=wave(5.0, 0.2, 1, 3.0), head=lambda p: -9.0 - 9.0 * hip(p) + 7.0 * np.sin(TAU * p), reach=wave(3.0, 0.3, 2, 7.0), nod=wave(2.0, 0.1, 2, 4.0), ear_far=wave(5.0, 0.3, 2, -8.0), ear_near=wave(4.0, 0.4, 2, -8.0), mane1=wave(5.0, 0.5, 2, 5.0), mane2=wave(4.0, 0.45, 2, 4.0), mane3=wave(5.0, 0.5, 2, 4.0), scut=wave(8.0, 0.35, 1), lid=0.2)
    # Corre: le braccia si aggrappano avanti insieme e lo tirano; il dietro le scavalca. La testa resta ferma, a fissare.
    fold = lambda p, at, wide=0.16: np.exp(-(((p - at + 0.5) % 1.0 - 0.5) / wide) ** 2)
    walk("corre", 0.5, (0.0, 0.1, 0.46, 0.52), 0.36, 66.0, (30.0, 20.0), curl=(44.0, 40.0), late=(0.9), lift=lambda p: 3.0, whip=tail.sway(0.5, "vela", 9.0, 1, 0.6),
         dive=lambda p: 17.0 * fold(p, 0.28) - 13.0 * fold(p, 0.78), y=lambda p: -7.0 + 9.0 * fold(p, 0.86) + 4.0 * fold(p, 0.36), x=wave(5.0, 0.1), chest=lambda p: 7.0 * fold(p, 0.3) - 8.0 * fold(p, 0.8), head=lambda p: 3.0 - 21.0 * fold(p, 0.3) + 17.0 * fold(p, 0.8), reach=4.0, **back(lambda p: -18.0 + 12.0 * np.sin(TAU * (p - 0.1)), 1.5), ear_tip_far=wave(12.0, 0.3), ear_tip_near=wave(9.0, 0.3), mane1=wave(7.0, 0.3), mane2=wave(7.0, 0.35), mane3=wave(7.0, 0.3, 1, 8.0), scut=wave(12.0, 0.2))
    walk("galoppa", 0.42, (0.0, 0.08, 0.44, 0.5), 0.22, 70.0, (29.0, 25.0), curl=(46.0, 50.0), late=1.0, ahead=(-7.0, 0.0), lift=lambda p: 5.0, whip=tail.sway(0.42, "vela*.5+dietro*.5", 9.0, 1, 0.55),
         dive=lambda p: 22.0 * fold(p, 0.24) - 18.0 * fold(p, 0.74), y=lambda p: -8.0 + 17.5 * fold(p, 0.84) + 8.0 * fold(p, 0.32, 0.12), x=wave(6.0, 0.1), chest=lambda p: 9.0 * fold(p, 0.26) - 10.0 * fold(p, 0.76), head=lambda p: 4.0 - 28.0 * fold(p, 0.26) + 22.0 * fold(p, 0.76), reach=6.0, **back(lambda p: -26.0 + 13.0 * np.sin(TAU * (p - 0.1)), 1.8), ear_tip_far=wave(12.0, 0.3), ear_tip_near=wave(9.0, 0.3), mane1=wave(8.0, 0.3), mane2=wave(8.0, 0.35), mane3=wave(8.0, 0.3, 1, 14.0), scut=wave(14.0, 0.2))
    # Colpisce: si china e piega la testa di lato, curioso, a fissarti. Dietro, la coda si raccoglie un anello alla volta e trema. Poi una volta sola: gli passa sopra e pianta l'aculeo; resta li' a spingere; lo sfila.
    do("morde", whip=("0:disegno .27:molla .35:molla .455:punge .56:affonda .7:affonda .82:dritta 1.15:disegno", 0.004, {"quiver": [(0.2, 0.38, 3.0, 17.0), (0.52, 0.74, 3.5, 10.0)]}), long=".3:-.04 .455:.16 .56:.05 .72:.05 .85:0",
       kneel=".12:3 .3:13 .38:12 .46:4 .7:7 .9:-2 1.05:0", y=".12:-5 .3:-20 .36:-21 .46:-12 .56:-18 .7:-16 .88:0", x=".3:-13 .36:-14 .46:17 .56:13 .7:15 .95:-3 1.08:0", head=".1:4 .2:36 .36:41 .45:-12 .54:-4 .7:-8 .95:4 1.05:0", reach=".2:3 .36:4 .46:9 .7:7 .95:0", nod=".3:-6 .46:6 .7:4 .9:0", chest=".3:5 .46:-4 .7:-2 .95:0",
       fn_x=".36:0 .455:24 .78:24 .96:0", fn_y=".36:0 .41:15 .455:0 .8:0 .88:9 .96:0", fn_g=".36:0 .41:18 .47:0 .8:0 .88:16 .97:0", hn_g=".36:0 .45:14 .6:4 .8:0", hf_g=".36:0 .45:14 .6:4 .8:0", ears=".3:12 .46:-24 .6:-12 .9:4 1.05:0", lid=".2:.4 .36:.4 .42:0")
    # Piomba: il balzo sbagliato. Si acquatta, parte dritto in su con le gambe che gli restano sotto, si piega in aria dalla parte sbagliata e viene giu' sulle mani; il dietro arriva dopo, e la faccia si ferma a un palmo da te.
    do("piomba", whip=("0:disegno .27:molla .42:dietro .62:dritta .8:punge .96:punge*.7+spia*.3 1.4:disegno", 0.006), long=".3:0 .4:.12 .6:0 .8:.12 .95:0",
       y=".12:-12 .28:-44 .33:-45 .5:48 .58:46 .69:-14 .78:-26 .9:-22 1.1:-4 1.22:0", x=".28:-12 .5:4 .69:20 .9:22 1.15:2 1.28:0", rear=".28:5 .4:30 .5:12 .58:0", dive=".4:0 .52:24 .62:42 .7:38 .82:8 .92:4 1.1:0", front=".33:0 .37:1 .62:1 .67:0", back=".33:0 .38:1 .7:1 .8:0",
       head=".28:22 .4:-22 .56:-36 .69:-46 .8:-20 .92:-14 1.12:3 1.25:0", reach=".28:0 .69:6 .9:8 1.15:0", chest=".28:8 .42:-8 .68:8 .9:2 1.1:0", fn_x=".34:0 .5:-8 .67:22 1.0:22 1.12:8 1.2:0", ff_x=".34:0 .5:-4 .67:20 .96:20 1.06:8 1.14:0", fn_y=".62:0 .67:0 1.0:0 1.1:10 1.2:0", ff_y=".94:0 1.04:10 1.14:0", fn_g=".34:0 .42:34 .56:20 .66:-14 .72:0", ff_g=".34:0 .42:30 .56:16 .66:-12 .72:0",
       hn_g=".33:0 .42:52 .6:70 .74:16 .8:0", hf_g=".33:0 .42:48 .6:60 .76:14 .82:0", hn_x=".4:0 .58:-22 .8:0", hf_x=".4:0 .58:-14 .8:0", ears=".28:16 .42:-44 .58:20 .72:26 .84:-10 1.0:0", lid=".2:.5 .32:.5 .38:0")
    # Soffia: si alza sulle gambe con le braccia a penzoloni e la testa rovesciata indietro; i rami tremano. Poi si butta giu' di faccia, e dai rami parte tutto.
    do("soffia", whip=("0:disegno .2:vela .3:vela*.6+dietro*.4 .38:spia*.6+punge*.4 .5:dritta*.5+spia*.5 .8:spia 1.15:disegno", 0.004, {"quiver": (0.1, 0.34, 3.5, 16.0)}),
       rear=".06:-3 .23:31 .28:33 .35:-2 .5:2 .7:0", kneel=".3:0 .36:15 .5:12 .75:4 .95:0", y=".06:-7 .23:4 .28:5 .36:-17 .5:-14 .75:-4 .95:0", x=".23:-10 .28:-11 .37:13 .55:10 .92:0", front=".07:0 .14:1 .3:1 .345:0", fn_g=".1:0 .23:42 .29:38 .35:-6 .4:0", ff_g=".1:0 .23:36 .29:32 .35:-6 .4:0", fn_x=".26:0 .345:16 .72:16 .88:0", ff_x=".26:0 .345:12 .66:12 .82:0", fn_y=".7:0 .8:8 .88:0", ff_y=".64:0 .74:8 .82:0",
       head=".06:8 .23:-46 .29:-50 .36:46 .42:30 .48:40 .54:31 .6:37 .8:8 .95:0", reach=".23:-6 .36:12 .6:8 .85:0", chest=".23:-6 .36:8 .6:5 .85:0", bf1=".24:-7 .29:-8 .37:11 .44:-4 .5:4 .6:0", bn1=".24:-7 .29:-8 .37:11 .44:-4 .5:4 .6:0", bf2=".3:-6 .38:12 .45:-6 .52:4 .62:0", bn2=".3:-6 .38:12 .45:-6 .52:4 .62:0", ears=".24:-14 .37:34 .48:-10 .6:6 .75:0", ear_tip_far=".3:-12 .4:22 .52:-10 .66:0", ear_tip_near=".3:-10 .4:18 .52:-8 .66:0", lid=".16:.7 .3:.7 .34:0")
    # Posa: una mano entra piano nella terra, col peso sopra; gira, come si gira una chiave. Poi l'altra copre: due pacche. La coda guarda da sopra.
    do("posa", whip=("0:disegno .26:spia .5:spia*.7+punge*.3 .8:spia 1.15:disegno", 0.006),
       ff_x=".1:4 .2:24 .3:26 .7:26 .84:8 .92:0", ff_y=".05:0 .18:26 .24:24 .34:0 .7:0 .8:14 .92:0", ff_g=".18:-16 .3:-8 .36:16 .42:-14 .48:16 .56:0 .7:0 .8:18 .92:0", kneel=".18:-2 .36:14 .5:16 .72:12 .95:0", y=".18:1 .36:-15 .5:-19 .72:-15 .95:0", x=".34:7 .5:10 .72:8 .98:0",
       fn_x=".46:0 .56:30 .74:30 .92:0", fn_y=".46:0 .52:20 .57:3 .63:16 .68:3 .74:16 .8:12 .92:0", fn_g=".46:0 .53:-20 .57:-6 .63:-18 .68:-6 .76:10 .92:0", head=".16:-6 .34:20 .42:26 .48:18 .56:30 .7:26 .92:0", reach=".34:4 .7:5 .92:0", nod=".34:4 .56:6 .72:4 .92:0", chest=".36:5 .7:5 .92:0", ears=".34:8 .57:16 .63:4 .68:16 .85:0", lid=".3:.45 .7:.45 .8:0")
    # Chiama: si mette in piedi, le braccia morte, la coda dritta come un'antenna; e la testa comincia a girare, a scatti, come una lancetta, finche' e' sottosopra. Poi torna su tutta d'un colpo.
    do("chiama", whip=("0:disegno .26:dritta .9:dritta 1.3:disegno", 0.008, {"quiver": (0.26, 0.95, 2.6, 13.0)}),
       rear=".08:-4 .26:38 .34:36 .84:40 .98:4 1.06:-3 1.16:0", y=".08:-10 .26:6 .34:4 .84:6 1.0:-9 1.12:0", x=".26:-8 .84:-8 1.02:4 1.16:0", front=".08:0 .15:1 .9:1 .98:0", fn_g=".08:0 .26:44 .4:34 .84:40 .98:-4 1.03:0", ff_g=".08:0 .26:36 .4:28 .84:34 .98:-4 1.03:0", fn_x=".26:0 .4:4 .6:-3 .8:4 .95:0", ff_x=".26:0 .4:-3 .6:4 .8:-3 .95:0",
       head=".08:6 .26:30 .36:30 .41:74 .48:72 .53:118 .6:116 .65:166 .72:164 .78:220 .88:218 .99:-12 1.06:5 1.14:0", reach=".34:0 .53:10 .65:22 .78:30 .88:30 .98:0", nod=".53:-4 .78:-10 .88:-10 .97:0", chest=".26:-4 .84:-4 1.0:0", lid=".36:0 .4:.6 .45:0 .48:0 .52:.6 .57:0 .61:0 .64:.6 .69:0")
    # Incita: batte il piede, come i conigli quando c'e' pericolo. Due colpi secchi, uno doppio, e l'ultimo coi due piedi. I rami ballano.
    thump = lambda up: f".08:0 .18:{up} .25:0 .33:0 .42:{up} .49:0 .56:0 .63:{0.8 * up:.0f} .69:0 .76:{0.8 * up:.0f} .82:0 .9:0 1.02:{1.3 * up:.0f} 1.11:0 1.5:0"
    do("incita", whip=("0:disegno .16:spia*.6+molla*.4 .25:spia .4:spia*.6+molla*.4 .49:spia .74:spia 1.0:molla 1.11:punge*.6+dritta*.4 1.5:disegno", 0.004),
       hn_y=thump(28), hn_g=".08:0 .18:-16 .25:0 .33:0 .42:-16 .49:0 .56:0 .63:-12 .69:0 .76:-12 .82:0 .9:0 1.02:-10 1.11:0 1.5:0", hf_y=".9:0 1.02:26 1.12:0", hf_g=".9:0 1.02:-10 1.12:0", dive=".18:4 .25:0 .42:4 .49:0 .63:3 .69:0 .76:3 .82:0 1.02:20 1.11:-3 1.22:0", y=".18:-3 .26:-9 .33:-3 .42:-2 .5:-9 .57:-3 .7:-8 .76:-3 .83:-8 .92:-6 1.02:6 1.12:-17 1.26:-3 1.4:0", x=".18:5 .82:5 1.02:9 1.14:4 1.36:0",
       head=".18:-4 .26:5 .33:0 .42:-4 .5:5 .57:0 .7:5 .76:0 .83:5 .92:0 1.02:-14 1.12:16 1.2:30 1.3:28 1.44:0", ears=".25:14 .32:-4 .49:14 .56:-4 .69:12 .75:0 .82:12 .9:0 1.02:-16 1.13:26 1.24:-6 1.36:0", mane1=".26:8 .34:0 .5:8 .58:0 .7:7 .77:0 .83:7 .92:0 1.13:14 1.25:0", lid=".24:0 .26:.8 .32:0 .48:0 .5:.8 .56:0 1.1:0 1.12:1 1.2:0")
    # Colpito: la maschera gli va via di traverso e lui resta li', storto. Allora la coda gli passa sopra, si appoggia al legno e gliela rimette dritta.
    do("colpito", 1.15, whip=("0:disegno .1:dietro .26:molla .44:dritta .6:punge*.85+avvolta*.15 .74:affonda .9:spia 1.15:disegno", 0.004),
       x="^.05:-22 .16:-19 .3:-10 .5:-12 .72:-10 1.0:0", rear="^.06:17 .16:10 .26:-3 .36:4 .5:1 .72:3 .9:0", y="^.05:4 .16:-7 .28:-14 .5:-10 .72:-13 .95:0", head="^.06:-78 .13:-58 .2:-72 .28:-64 .6:-66 .75:12 .82:-3 .92:0", reach="^.06:-8 .3:-4 .62:-4 .76:5 .92:0", chest=".06:-8 .2:4 .36:0", fn_x=".04:0 .12:-16 .2:-18 .8:-18 .94:0", fn_y=".03:0 .08:14 .14:0 .8:0 .87:8 .94:0", fn_g=".08:22 .16:0", ff_g=".06:-14 .16:0", ears="^.07:34 .18:-20 .3:10 .42:0 .72:-14 .84:8 1.0:0", lid=".03:0 .06:1 .2:1 .3:.5 .7:.5 .76:0", mane1=".07:16 .2:-8 .34:0", mane3=".07:16 .2:-8 .34:0")
    # Schiva: si lascia cadere piatto come un ragno, braccia e gambe larghe, le orecchie giu'; la faccia ti guarda da terra.
    do("schiva", whip=("0:disegno .1:dietro .3:dietro .44:dritta .55:disegno", 0.003), y=".03:3 .11:-56 .15:-52 .31:-52 .42:4 .49:0", x=".11:-17 .31:-20 .44:0", kneel=".11:6 .31:6 .42:0", fn_x=".1:26 .32:26 .44:0", ff_x=".1:32 .32:32 .44:0", fn_y=".03:0 .06:8 .1:0", ff_y=".03:0 .06:8 .1:0", fn_g=".1:-16 .32:-16 .43:0", ff_g=".1:-16 .32:-16 .43:0", hn_x=".1:-24 .32:-24 .44:0", hf_x=".1:-14 .32:-14 .44:0", hn_g=".1:12 .32:12 .43:0", hf_g=".1:12 .32:12 .43:0", head=".04:-6 .11:16 .16:6 .3:8 .42:-6 .5:0", **back(".1:-40 .3:-34 .42:10 .52:0", 1.6), mane1=".06:14 .13:-10 .3:-6 .44:0")
    # Balza indietro: la coda pianta per terra e spinge; lui vola raccolto, con le ginocchia al petto e le mani che pendono. Le mani toccano per ultime.
    do("balza", whip=("0:bastone .07:bastone .2:dietro*.5+stesa*.5 .36:vela .5:spia .7:disegno", 0.003), long="0:-.08 .1:.14 .24:0", y="0:-24 .07:-28 .2:38 .28:36 .41:-22 .5:-3 .58:-5 .66:0", rear="0:4 .08:12 .2:24 .3:16 .42:6 .5:-4 .6:0", back=".05:0 .08:1 .35:1 .41:0", front=".04:0 .07:1 .38:1 .46:0", hn_x=".05:0 .2:24 .34:12 .41:0", hf_x=".05:0 .2:22 .34:12 .41:0", hn_y=".05:0 .2:18 .36:0", hf_y=".05:0 .2:16 .36:0", hn_g=".05:0 .2:-24 .36:-10 .41:0", hf_g=".05:0 .2:-24 .36:-10 .41:0", fn_g=".04:0 .16:36 .3:20 .46:0", ff_g=".04:0 .16:32 .3:18 .46:0", head="0:12 .1:-10 .2:-16 .3:-8 .43:20 .54:-3 .64:0", ears="0:-20 .12:26 .26:18 .43:-26 .55:8 .66:0", lid=".38:0 .42:.8 .5:0")
    # Cade: un colpo, un attimo dritto e immobile, e poi si spegne un pezzo alla volta: un braccio, l'altro, il dietro. La maschera batte a terra di guancia, e la coda si stende per ultima, vertebra dopo vertebra.
    do("cade", whip=("0:disegno .08:dritta .24:dritta .5:dietro .66:stesa 1.0:stesa", 0.014), sink={"fn": ".3:0 .5:23 1.0:23", "ff": ".22:0 .42:24 1.0:24", "hn": ".42:0 .6:16 1.0:16", "hf": ".42:0 .6:22 1.0:22"},
       x=".06:-12 .2:-6 .5:10 1.0:12", rear=".06:12 .2:2 .3:0", kneel=".22:0 .4:19 .52:13 .62:9 1.0:8", y=".06:3 .2:0 .3:-16 .5:-50 .57:-45 .66:-56 .74:-53 .82:-55 1.0:-55", head=".06:-26 .2:4 .34:-20 .54:60 .6:52 .68:68 1.0:67", reach=".3:0 .54:16 1.0:17", nod=".3:0 .54:8 .68:10 1.0:10", chest=".3:-4 .54:2 1.0:2",
       ff_x=".2:0 .42:38 1.0:41", ff_g=".2:0 .42:-66 1.0:-66", fn_x=".28:0 .5:44 1.0:46", fn_g=".28:0 .5:-68 1.0:-68", hn_x=".42:0 .6:-14 1.0:-15", hn_y=".4:0 .5:16 .6:0", hn_g=".42:0 .6:98 1.0:98", hf_x=".2:0 .32:-14 1.0:-16", hf_g=".42:0 .6:-52 1.0:-52",
       ear_far=".06:20 .2:-6 .54:-10 .7:26 .8:20 1.0:22", ear_near=".06:16 .2:-4 .54:-10 .7:40 .8:32 1.0:34", ear_tip_far=".56:0 .74:18 1.0:16", ear_tip_near=".56:0 .74:16 1.0:14", mane1=".3:10 .56:-12 .7:4 1.0:0", mane3=".3:-10 .56:14 1.0:10", scut=".5:14 .66:-8 1.0:0", lid=".05:.7 .14:0 .4:0 .5:.3 .62:1 1.0:1")
    # Si rialza: prima una mano, che cerca, si pianta e spinge; poi l'altra. Il corpo sale con la testa ancora a penzoloni, e per ultima la maschera va a posto con uno scatto.
    lying = made["cade"]["tracks"]
    s = 1.6
    up = tail.go(s, "0:stesa .5:stesa .8:dietro 1.05:molla*.6+dritta*.4 1.3:disegno 1.6:disegno", 0.012)
    clip = act(r, s, (), y=".24:0 .42:13 .56:9 .98:8 1.1:-6 1.22:1 1.32:0", rear=".5:0 .74:-7 1.0:7 1.14:-2 1.28:0", head=".5:0 .62:-14 .74:6 .9:12 1.04:26 1.16:30 1.23:-14 1.3:5 1.38:0", x=".44:0 .6:-5 .9:4 1.2:0", ff_y=".1:0 .24:22 .34:0 .9:0 1.0:9 1.08:0", fn_y=".3:0 .46:20 .56:0 1.02:0 1.12:9 1.2:0", ff_g=".1:0 .22:26 .34:0", fn_g=".3:0 .44:26 .56:0", hf_y=".2:0 .36:9 .74:10 .84:0", hn_y=".44:0 .6:16 .8:0", ears=".5:0 .7:-14 1.0:10 1.16:14 1.26:-26 1.36:10 1.48:0", mane1=".6:0 .8:12 1.0:-6 1.2:0", mane3=".6:0 .8:12 1.0:-6 1.2:0", lid=".12:0 .18:-1 .62:-1 .7:0")
    leave = {"ff": (0.1, 0.34), "fn": (0.3, 0.56), "hf": (0.4, 0.7), "hn": (0.44, 0.78), "head": (0.56, 1.02), "body": (0.3, 0.86), "lid_near": (0.5, 0.7), "lid_far": (0.5, 0.7)}
    for name, values in lying.items():
        v, bone = float(np.asarray(values)[-1]), name.split(".")[0]
        if abs(v) > 1e-6 and bone not in tail.names:
            a, b = leave.get(bone, (0.5, 1.0))
            clip["tracks"][name] = clip["tracks"].get(name, 0.0) + keys(s, [(0, v), (a, v), (b, 0), (s, 0)])
    clip["tracks"].update({f"{k}.giro": v for k, v in up.items()})
    clip["carried"] = made["cade"]["carried"]
    made["si_rialza"] = level(clip)
    # Stanco: appeso alle sue braccia. La maschera penzola, sempre piu' giu'; la coda struscia per terra; un braccio cede, e lui si ritira su.
    do("stanco", 3.4, loop=True, whip=tail.sway(3.4, "bastone", 4.0, 1, 0.8, [("stesa", lambda p: 0.75 * np.exp(-((p - 0.5) / 0.17) ** 2))]), y="0:-15 .8:-19 1.6:-24 1.9:-30 2.3:-20 2.7:-12 3.4:-15", kneel="0:9 1.6:14 1.85:21 2.3:11 2.8:7 3.4:9", x="0:-3 1.7:3 2.3:-5 3.4:-3", chest=wave(2.5, 0.1, 2, 3.0), head="0:22 .7:16 1.5:31 1.95:40 2.3:12 2.7:26 3.4:22", nod="0:12 1.6:19 2.0:20 2.4:9 3.4:12", reach="0:3 1.8:8 2.5:1 3.4:3", ears=wave(5.0, 0.2, 2, 22.0), ear_tip_far=14.0, ear_tip_near=12.0, mane1=wave(4.0, 0.2, 2, -8.0), mane3=wave(4.0, 0.3, 2, 6.0), scut=-14.0,
       ff_x="0:4 1.62:4 1.8:18 2.2:18 2.5:4 3.4:4", ff_y="0:0 2.2:0 2.36:9 2.5:0 3.4:0", ff_g="0:0 1.62:0 1.8:-14 2.2:-14 2.36:16 2.5:0 3.4:0", fn_x=6.0, lid="0:.45 1.3:.8 1.75:1 2.02:1 2.14:.1 2.4:.45 3.4:.45")
    # Impaurito: fa il coniglio, cioe' una palla. Mani tirate sotto il mento, orecchie giu', la coda avvolta attorno ai piedi. Trema; ogni tanto un occhio.
    shiver = lambda p: 0.55 + 0.45 * np.sin(TAU * p)
    do("teme", 1.6, loop=True, whip=tail.sway(1.6, "avvolta", 2.5, 3, 0.8), y=-29.0, kneel=17.0, x=lambda p: -4.0 + 1.3 * shiver(p) * np.sin(TAU * 22 * p), head=lambda p: 4.0 + 1.6 * shiver(p) * np.sin(TAU * 22 * p + 1.0), nod="0:5 .9:5 1.0:-1 1.3:-1 1.42:5 1.6:5", reach=-12.0, chest=9.0, **back(-40.0, 1.6), ear_tip_far=-18.0, ear_tip_near=-14.0, fn_x=-6.0, ff_x=2.0, hn_x=17.0, hf_x=14.0, hn_g=-6.0, mane1=-12.0, mane2=-10.0, mane3=wave(3.0, 0.0, 11), scut=wave(8.0, 0.0, 11), lid_far="0:1 1.6:1", lid_near="0:1 .86:1 .94:0 1.3:0 1.38:1 1.6:1")
    made["teme"]["slow"] = (0.42, tail.names)     # la coda e' lunga: si avvolge, non scatta
    # Pronto: davanti basso e larghissimo, il sedere alto che ondeggia prima del salto; la coda sopra, che prende la mira e finge di partire. La testa e' inchiodata.
    do("pronto", 1.5, loop=True, whip=tail.sway(1.5, "spia", 5.0, 1, 0.7, [("punge", lambda p: 0.62 * np.exp(-((p - 0.42) / 0.07) ** 2) + 0.5 * np.exp(-((p - 0.62) / 0.06) ** 2)), ("molla", lambda p: 0.45 * np.exp(-((p - 0.27) / 0.09) ** 2))]),
       kneel=wave(2.6, 0.1, 3, 15.0), y=wave(1.4, 0.3, 1, -15.0), x=lambda p: 5.0 + 3.0 * np.sin(TAU * 3 * p) * (0.4 + 0.6 * np.exp(-((p - 0.5) / 0.25) ** 2)), head=wave(1.8, 0.6, 3, -15.0), reach=8.0, nod=2.0, chest=-3.0, fn_x=17.0, ff_x=22.0, fn_g=wave(5.0, 0.0, 3), ff_g=wave(5.0, 0.4, 3), hn_x=-7.0, ears=wave(4.0, 0.1, 2, -20.0), mane1=wave(3.0, 0.2, 3, 12.0), scut=wave(10.0, 0.0, 3), lid=0.3)
    # Contento: la capriola a mezz'aria dei conigli felici, sbagliata: il corpo va da una parte, la testa dall'altra, le gambe scalciano di lato.
    do("esulta", whip=("0:disegno .09:molla .22:chiocciola .34:chiocciola .48:spia .66:disegno", 0.003), y=".08:-20 .1:-20 .22:26 .32:22 .44:-15 .53:2 .6:0", dive=".08:-3 .22:25 .32:18 .43:-3 .55:0", back=".1:0 .13:1 .33:1 .4:0", front=".11:0 .15:.8 .32:.8 .39:0", hn_x=".12:0 .22:-26 .3:-18 .4:0", hf_x=".12:0 .22:-10 .3:-22 .4:0", hn_y=".12:0 .22:10 .3:2 .4:0", hn_g=".1:0 .2:56 .3:40 .41:0", hf_g=".1:0 .22:40 .31:52 .41:0", fn_g=".12:0 .22:22 .36:0", ff_g=".12:0 .22:30 .36:0", head=".08:12 .22:-52 .32:-46 .43:16 .53:-3 .62:0", reach=".22:5 .4:0", ears=".08:-12 .22:26 .32:-12 .43:22 .55:-6 .64:0", lid=".08:.4 .14:0 .36:0 .42:.8 .5:0")
    # Vinto: si alza in piedi a scatti, apre le braccia lunghissime, e la coda gli fa l'aureola. Un inchino con la testa storta, e basta.
    do("trionfa", whip=("0:disegno .1:molla .28:esse .44:dritta .6:esse .78:dritta*.6+spia*.4 1.12:disegno", 0.008), rear=".08:-4 .24:33 .34:30 .5:36 .8:36 .94:-3 1.04:0", y=".08:-14 .24:7 .34:3 .5:8 .8:7 .95:-10 1.06:0", x=".24:-7 .8:-7 .96:3 1.08:0", front=".08:0 .14:1 .84:1 .92:0", fn_x=".1:0 .3:-34 .5:-66 .8:-66 .93:0", fn_y=".12:0 .3:34 .5:74 .57:69 .65:75 .8:72 .92:0", fn_g=".12:0 .3:52 .5:104 .57:92 .65:106 .8:102 .92:0", ff_x=".1:0 .3:24 .5:42 .8:42 .93:0", ff_y=".12:0 .3:34 .5:56 .58:51 .66:56 .8:54 .92:0", ff_g=".12:0 .3:-14 .5:-54 .58:-42 .66:-56 .8:-52 .92:0",
       head=".08:12 .24:20 .4:22 .47:72 .53:68 .66:70 .71:28 .76:30 .8:30 .94:16 1.02:-3 1.08:0", nod=".4:0 .5:-7 .66:-7 .73:0", reach=".4:0 .5:8 .66:8 .73:0", ears=".12:-14 .3:12 .46:-14 .56:12 .72:-12 .84:0 .96:16 1.06:0", lid=".44:0 .5:.7 .64:.7 .7:0")
    # Sussulta: si gela. Le orecchie su, il collo lungo, la coda dritta come un palo; e la testa si gira un poco troppo a guardare chi e' stato.
    do("sussulta", whip=(".11:dritta .3:dritta .6:disegno", 0.002), kneel=".05:3 .1:-5 .2:-5 .26:1 .36:1 .48:-2 .6:0", y=".05:-3 .1:8 .3:7 .46:-2 .6:0", x=".08:-7 .3:-6 .5:0", chest=".08:-5 .3:-4 .48:0", head=".08:-12 .17:-11 .23:28 .34:26 .42:-4 .52:0", reach=".08:-4 .3:-2 .46:0", ears=".08:18 .16:4 .24:-16 .34:-4 .46:6 .56:0", ff_y=".04:0 .1:14 .3:12 .42:0", ff_g=".04:0 .1:22 .3:20 .42:0", mane1=".08:20 .3:14 .48:0", mane2=".08:14 .3:10 .48:0", mane3=".08:-12 .3:-8 .48:0", scut=".08:22 .3:14 .48:0", lid=".2:0 .24:1 .3:0")
    return {name: room(clip) for name, clip in made.items()}
