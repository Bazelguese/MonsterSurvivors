"""Gli umori dei mostri con lo scheletro (passo SK4): sei movimenti in piu' per ogni famiglia di corpi.

Tre durano finche' il duello non li spegne, e girano in tondo: "stanco" (sotto un terzo di vita: testa bassa,
bocca aperta, ansima), "teme" (il boss lo punta: si tira indietro, piccolo, e trema), "pronto" (puo'
intervenire: basso e teso, guarda il boss). Nel gioco si mettono sopra al movimento da fermo, piano.
Tre durano un attimo: "esulta" (un salto), "trionfa" (due salti), "sussulta" (il boss l'ha appena puntato).
Durano quanto i gesti di data/config/duel_stage.tres (joy, great_joy, flinch), e cominciano e finiscono da
fermo. Quanto si alza da terra e quanto si sposta lo decide il gesto: qui c'e' solo il corpo."""

import numpy as np

from rig_moves import RATE, cycle, keys, square, wave

# I tempi dei gesti: si raccoglie, in cima, tocca terra, ammortizza, fine. Trionfa ne ha due di salti.
JOY = 0.66
TRIUMPH = 1.12
FLINCH = 0.6


def jump(low, top, land, end=0.0):
    """Un valore nei momenti di esulta: raccolto, in cima, all'atterraggio."""
    return [(0, 0), (0.09, low), (0.2, top), (0.3, top * 0.9), (0.42, land * 0.3), (0.52, land), (JOY, end)]


def jumps(low, top, land, top2=None, land2=None):
    """Lo stesso nei due salti di trionfa."""
    top2 = top if top2 is None else top2
    land2 = land if land2 is None else land2
    return [(0, 0), (0.09, low), (0.21, top), (0.34, top * 0.9), (0.45, land * 0.3), (0.53, land), (0.64, top2), (0.76, top2 * 0.9), (0.87, land2 * 0.3), (0.97, land2), (TRIUMPH, 0)]


def start(back, hold):
    """Un valore nei momenti di sussulta: lo scatto indietro, poi si riprende."""
    return [(0, 0), (0.08, back), (0.3, hold), (FLINCH, 0)]


def looped(make, s):
    """Un movimento in tondo fatto con chi sa fare solo movimenti che finiscono: si fanno tre giri di fila
    e si tiene quello in mezzo, cosi' anche i pezzi in ritardo tornano dove hanno cominciato.
    make(secondi, giri) fa il movimento; giri ripete tre volte i momenti di un giro."""
    def turns(points):
        if isinstance(points, np.ndarray):
            return np.concatenate([points[:-1], points[:-1], points])
        if not isinstance(points, (list, tuple)):
            return [(0, points), (3 * s, points)]
        return [(at + n * s, v) for n in range(3) for at, v in points[:-1]] + [(3 * s, points[-1][1])]
    clip = make(3 * s, turns)
    n = int(round(s * RATE))
    clip["tracks"] = {name: np.asarray(v, float)[n:2 * n + 1] for name, v in clip["tracks"].items()}
    clip["seconds"], clip["loop"] = s, True
    clip.pop("beats", None)
    return clip


def pants(s, amount, times, middle=0.0, shift=0.0):
    """Il fiato corto: su in fretta, giu' piano."""
    return cycle(s, lambda p: middle + amount * np.sin(2 * np.pi * ((p * times - shift) % 1.0) ** 0.75))


def shiver(s, amount, middle=0.0, shift=0.0, pace=9.0):
    return cycle(s, wave(amount, shift, round(pace * s), middle))


def once(s, tracks):
    return {"seconds": s, "loop": False, "tracks": {name: keys(s, points) for name, points in tracks.items()}}


def eyes(s, open_, *blinks):
    """Le palpebre a mezz'asta (open_ = quanto sono abbassate), che ogni tanto si chiudono."""
    points = [(0, open_)]
    for at, long in blinks:
        points += [(at, open_), (at + 0.1, 1), (at + 0.1 + long, 1), (at + 0.24 + long, open_)]
    return keys(s, points + [(s, open_)])


# --- Quattro zampe: furetti, talpe, tartarughe, tassi, Ampero ---

def four_legs():
    s = 2.6
    c = lambda f: cycle(s, f)
    lid = eyes(s, 0.5, (0.9, 0.35))
    weary = {
        "body.y": pants(s, 1.0, 4, -7.0), "body.giro": c(wave(0.8, 0.0, 1, 2.5)), "body.x": c(wave(1.2, 0.2, 1)),
        "chest.y": pants(s, 1.8, 4, -2.0, 0.05), "chest.lungo": pants(s, 0.035, 4), "hips.y": pants(s, 1.0, 4, -1.0, 0.12),
        "neck.giro": pants(s, 2.6, 4, 15.0, 0.1), "neck.lungo": pants(s, 0.02, 4, -0.03), "head.giro": pants(s, 2.0, 4, 9.0, 0.18), "head.y": pants(s, 1.0, 4, -3.0, 0.1),
        "jaw.giro": pants(s, 5.0, 4, 17.0, 0.1), "lid_near.lungo": lid, "lid_far.lungo": lid,
        "ear_near.giro": pants(s, 2.0, 4, -24.0, 0.2), "ear_far.giro": pants(s, 1.5, 4, -14.0, 0.2), "flame.lungo": c(wave(0.05, 0.0, 3, -0.28)), "flame.giro": c(wave(4.0, 0.1, 3, 4.0)),
        "tail1.giro": pants(s, 1.0, 4, -7.0, 0.2), "tail2.giro": c(wave(2.0, 0.1, 1, -5.0)), "tail3.giro": c(wave(3.0, 0.25, 1, 3.0)), "tail4.giro": c(wave(4.0, 0.4, 1, 5.0)),
        # Le zampe un po' larghe, per reggersi.
        "fn.x": c(lambda p: 4.0), "ff.x": c(lambda p: 2.0), "hn.x": c(lambda p: -3.0), "hf.x": c(lambda p: -2.0),
    }
    s2 = 1.2
    q = lambda f: cycle(s2, f)
    shake = lambda amount, middle, late=0.0: shiver(s2, amount, middle, late)
    afraid = {
        # Il peso va dietro, il muso rientra, una zampa resta a mezz'aria.
        "body.x": shake(0.8, -8.0), "body.y": q(wave(0.6, 0.0, 1, -6.0)), "body.giro": q(wave(0.6, 0.1, 1, -7.0)), "hips.y": shake(0.4, -1.5, 0.3), "chest.x": shake(0.4, -2.0, 0.2),
        "neck.giro": shake(0.8, -15.0, 0.1), "neck.lungo": q(wave(0.01, 0.0, 1, -0.12)), "head.giro": shake(1.0, 15.0, 0.2), "head.x": shake(0.5, -3.0, 0.1),
        "jaw.giro": shake(1.6, 3.0, 0.4), "lid_near.lungo": q(lambda p: 0.0), "lid_far.lungo": q(lambda p: 0.0), "ear_near.giro": shake(1.5, -34.0, 0.3), "ear_far.giro": shake(1.0, -19.0, 0.3),
        "flame.lungo": q(wave(0.05, 0.0, 3, -0.2)), "flame.giro": shake(2.0, 9.0, 0.2),
        "tail1.giro": shake(0.8, 1.0, 0.2), "tail2.giro": shake(1.0, -4.0, 0.4), "tail3.giro": shake(1.4, 6.0, 0.6), "tail4.giro": shake(2.0, 10.0, 0.8),
        "fn.y": shake(0.8, 11.0, 0.3), "fn.x": shake(0.4, -5.0), "fn.giro": q(wave(2.0, 0.0, 1, 26.0)), "ff.x": q(lambda p: 3.0),
    }
    s3 = 1.6
    r = lambda f: cycle(s3, f)
    tense = {
        # Davanti basso, dietro alto: dimena il sedere come un gatto prima del balzo.
        "body.x": r(wave(0.8, 0.0, 4, -3.0)), "body.y": r(wave(0.8, 0.2, 2, -7.0)), "body.giro": r(wave(0.6, 0.1, 2, 6.0)), "chest.y": r(wave(0.8, 0.3, 2, -3.0)), "chest.lungo": r(wave(0.012, 0.2, 2)),
        "hips.y": r(wave(1.2, 0.0, 4, 2.0)), "hips.giro": r(wave(2.2, 0.1, 4)), "hips.x": r(wave(1.6, 0.2, 4)), "neck.giro": r(wave(1.2, 0.4, 2, 12.0)), "neck.lungo": r(lambda p: 0.06),
        "head.giro": r(wave(1.2, 0.5, 2, -15.0)), "head.x": r(lambda p: 3.0), "jaw.giro": r(wave(2.0, 0.2, 2, 5.0)), "lid_near.lungo": eyes(s3, 0.3), "lid_far.lungo": eyes(s3, 0.26),
        "ear_near.giro": r(wave(2.0, 0.0, 2, 6.0)), "ear_far.giro": r(wave(1.5, 0.0, 2, 4.0)), "flame.lungo": r(wave(0.08, 0.0, 5, 0.22)), "flame.giro": r(wave(5.0, 0.2, 3)),
        "tail1.giro": r(wave(3.0, 0.0, 2, 14.0)), "tail2.giro": r(wave(6.0, 0.1, 2, 5.0)), "tail3.giro": r(wave(10.0, 0.22, 2)), "tail4.giro": r(wave(14.0, 0.34, 2)),
        "fn.x": r(lambda p: 8.0), "ff.x": r(lambda p: 5.0), "hn.x": r(lambda p: -4.0), "hf.x": r(lambda p: -3.0),
    }
    def leap(s, hop, tilt):
        shut = [(at, 1.0 if 0 < at < s and v > 0 else 0.0) for at, v in hop(-1, 1, 1)]
        t = {
            "body.y": hop(-9, 2, -8), "body.giro": tilt, "chest.x": hop(-3, 6, -3), "hips.x": hop(4, -5, 3), "hips.giro": hop(6, -7, 5), "chest.lungo": hop(-0.03, 0.05, -0.03),
            "neck.giro": hop(10, -12, 9), "neck.lungo": hop(-0.06, 0.12, -0.05), "head.giro": hop(6, -16, 7), "jaw.giro": hop(0, 38, 14), "lid_near.lungo": shut, "lid_far.lungo": shut,
            "ear_near.giro": hop(-12, 16, -20), "ear_far.giro": hop(-8, 10, -12), "flame.lungo": hop(-0.05, 0.42, 0.1), "flame.giro": hop(6, -10, 8),
            "tail1.giro": hop(-6, 30, 6), "tail2.giro": hop(-6, 20, -6), "tail3.giro": hop(-6, 18, -12), "tail4.giro": hop(-8, 22, -16),
            "fn.x": hop(0, 13, 2), "fn.y": hop(0, 20, 0), "fn.giro": hop(0, 34, 0), "ff.x": hop(0, 9, 1), "ff.y": hop(0, 14, 0), "ff.giro": hop(0, 28, 0),
            "hn.x": hop(0, -7, 0), "hn.giro": hop(0, 26, 0), "hf.x": hop(0, -5, 0), "hf.giro": hop(0, 26, 0),
        }
        return once(s, t)
    fright = once(FLINCH, {
        "body.y": [(0, 0), (0.08, 3), (0.2, -8), (0.36, -5), (FLINCH, 0)], "body.x": start(-9, -7), "body.giro": start(-13, -5), "neck.giro": start(-26, -12), "neck.lungo": start(-0.1, -0.08),
        "head.giro": start(4, 14), "head.x": start(-6, -3), "jaw.giro": start(20, 4), "lid_near.lungo": [(0, 0), (0.05, 0.9), (0.13, 0.9), (0.2, 0), (FLINCH, 0)], "lid_far.lungo": [(0, 0), (0.05, 0.9), (0.13, 0.9), (0.2, 0), (FLINCH, 0)],
        "ear_near.giro": start(-38, -28), "ear_far.giro": start(-20, -15), "flame.lungo": start(0.15, -0.15), "flame.giro": start(-14, 6),
        "tail1.giro": start(16, -6), "tail2.giro": start(14, -6), "tail3.giro": start(12, 4), "tail4.giro": start(14, 8),
        "fn.y": [(0, 0), (0.08, 20), (0.2, 15), (0.36, 9), (0.48, 0), (FLINCH, 0)], "fn.x": start(4, -4), "fn.giro": start(-14, 20), "ff.y": [(0, 0), (0.08, 9), (0.18, 0), (FLINCH, 0)],
    })
    return {"stanco": {"seconds": s, "loop": True, "tracks": weary}, "teme": {"seconds": s2, "loop": True, "tracks": afraid}, "pronto": {"seconds": s3, "loop": True, "tracks": tense},
            "esulta": leap(JOY, jump, [(0, 0), (0.09, 4), (0.2, -15), (0.32, -4), (0.44, 9), (0.54, 2), (JOY, 0)]),
            "trionfa": leap(TRIUMPH, jumps, [(0, 0), (0.09, 4), (0.21, -17), (0.35, -5), (0.46, 9), (0.55, 2), (0.65, -13), (0.77, -3), (0.88, 10), (0.98, 2), (TRIUMPH, 0)]), "sussulta": fright}


# --- Chi galleggia: Efirella e Ciclomeda ---

def jellies(act, order):
    weary = looped(lambda s, r: act(order, s, (), x=r(0), y=r([(0, -8), (0.35, -5), (1.0, -9), (1.4, -8)]), turn=r([(0, 5), (0.7, 7), (1.4, 5)]), close=r([(0, 0.35), (0.3, 0.8), (0.55, 0.5), (1.0, 0.2), (1.4, 0.35)]),
                                    sweep=r([(0, 3), (0.7, -3), (1.4, 3)]), flare=r([(0, -10), (0.4, -16), (1.0, -8), (1.4, -10)]), lid=r([(0, 0.5), (0.7, 0.62), (1.4, 0.5)]), eye_y=r(-5), stare=r(-0.04)), 1.4)
    afraid = looped(lambda s, r: act(order, s, (), x=r(shake(-8.0, 0.9, 1.0)), y=r([(0, -5), (0.5, -3), (1.0, -5)]), turn=r(shake(-9.0, 1.0, 1.0)), close=r(shake(0.9, 0.12, 1.0)), sweep=r([(0, 16), (0.5, 13), (1.0, 16)]),
                                     flare=r([(0, -24), (0.5, -21), (1.0, -24)]), lid=r(0.0), eye_x=r(6), stare=r(shake(-0.17, 0.015, 1.0)), shiver=5.0), 1.0)
    tense = looped(lambda s, r: act(order, s, (), x=r([(0, -3), (0.2, -1), (0.4, -3)]), y=r([(0, -4), (0.2, -6), (0.4, -4)]), turn=r([(0, 11), (0.2, 12), (0.4, 11)]), close=r([(0, 0.4), (0.2, 0.75), (0.4, 0.4)]),
                                    sweep=r([(0, -26), (0.2, -31), (0.4, -26)]), flare=r([(0, 20), (0.2, 15), (0.4, 20)]), lid=r(0.36), eye_x=r(7), eye_y=r(-2)), 0.8 / 2)
    def leap(s, hop, tilt):
        return act(order, s, (), x=hop(0, 0, 0), y=hop(-6, 5, -6), turn=tilt, close=hop(0.9, -1.0, 0.8), sweep=hop(6, -10, 5), flare=hop(-22, 46, -16), lid=hop(0.5, 0.0, 0.3), eye_y=hop(-3, 7, -2), stare=hop(0, 0.08, 0))
    fright = act(order, FLINCH, (), x=start(-9, -7), y=[(0, 0), (0.08, 6), (0.22, -6), (0.4, -3), (FLINCH, 0)], turn=start(-15, -8), close=[(0, 0), (0.06, -0.9), (0.16, 1.1), (0.34, 0.8), (FLINCH, 0)], sweep=start(26, 14), flare=[(0, 0), (0.08, 34), (0.2, -26), (0.36, -18), (FLINCH, 0)],
                 lid=[(0, 0), (0.05, 0.8), (0.12, 0.8), (0.2, 0), (FLINCH, 0)], eye_x=start(5, 5), stare=start(0.1, -0.14))
    return bare({"stanco": weary, "teme": afraid, "pronto": tense, "esulta": leap(JOY, jump, jump(3, -8, 3)), "trionfa": leap(TRIUMPH, jumps, jumps(3, -10, 3, 9, -3)), "sussulta": fright})


def shake(middle, amount, s, pace=9.0):
    return shiver(s, amount, middle, 0.0, pace)


def bare(clips):
    for clip in clips.values():
        clip.pop("beats", None)
    return clips


# --- Gocciolo, sulla sua ventosa ---

def polyp(act):
    weary = looped(lambda s, r: act(s, (), r([(0, -0.55), (0.3, -0.25), (0.9, -0.65), (1.3, -0.55)]), r([(0, 11), (0.6, 14), (1.3, 11)]), r(0), r([(0, 34), (0.35, 28), (0.95, 36), (1.3, 34)]), r([(0, 0.5), (0.65, 0.62), (1.3, 0.5)]), eye_x=r(2), eye_y=r(-6)), 1.3)
    afraid = looped(lambda s, r: act(s, (), r(shake(-0.75, 0.07, 1.0)), r(shake(-13.0, 1.2, 1.0)), r(0), r([(0, -20), (0.5, -17), (1.0, -20)]), r(0.0), sweep=r(12), ahead=r(shake(-4.0, 0.7, 1.0)), eye_x=r(4), stare=r(shake(-0.19, 0.015, 1.0)), shiver=6.0), 1.0)
    tense = looped(lambda s, r: act(s, (), r([(0, -0.75), (0.2, -0.55), (0.4, -0.75)]), r([(0, 10), (0.2, 12), (0.4, 10)]), r(0), r([(0, 14), (0.2, 19), (0.4, 14)]), r(0.36), sweep=r([(0, -16), (0.2, -20), (0.4, -16)]), eye_x=r(6), eye_y=r(-1)), 0.4)
    def leap(s, hop, tilt):
        return act(s, (), hop(-1.0, 1.0, -0.9), tilt, [(0, 0), (s, 0)], hop(-20, 42, 26), hop(0.5, 0.0, 0.4), eye_y=hop(-3, 7, -3), stare=hop(0, 0.09, 0))
    fright = act(FLINCH, (), [(0, 0), (0.07, 0.8), (0.18, -1.0), (0.34, -0.7), (FLINCH, 0)], start(-20, -11), [(0, 0), (FLINCH, 0)], start(42, -14), [(0, 0), (0.05, 0.85), (0.12, 0.85), (0.2, 0), (FLINCH, 0)], sweep=start(30, 10), ahead=start(-6, -4), eye_x=start(4, 4), stare=start(0.1, -0.15))
    return bare({"stanco": weary, "teme": afraid, "pronto": tense, "esulta": leap(JOY, jump, jump(3, -8, 3)), "trionfa": leap(TRIUMPH, jumps, jumps(3, -10, 3, 10, -3)), "sussulta": fright})


# --- Chi batte le ali ---

def birds(act, b):
    s = 2.4
    # Stanco sta piu' basso, e ogni pochi battiti perde quota e si riprende.
    drop = [(0, -8), (0.45, -5), (0.95, -11), (1.2, -8), (1.65, -5), (2.15, -11), (s, -8)]
    weary = act(b, s, (), 0.0, drop, [(0, 7), (0.6, 5), (1.2, 7), (1.8, 5), (s, 7)], flap=[(0, 0.95), (0.95, 0.6), (1.15, 1.2), (2.15, 0.6), (s, 0.95)], lift=-12.0, rate=0.8, head=[(0, 13), (0.95, 17), (1.2, 12), (2.15, 17), (s, 13)], tail=9.0, legs=-7.0,
                lid=[(0, 0.5), (0.85, 0.5), (0.97, 1), (1.2, 1), (1.35, 0.5), (s, 0.5)], crest=-15.0, spin=0.6, loop=True)
    s2 = 1.2
    afraid = act(b, s2, (), -7.0, -3.0, -13.0, flap=0.4, lift=30.0, rate=1.6, head=12.0, thrust=-3.0, tail=14.0, legs=18.0, lid=0.0, crest=20.0, spin=1.6, loop=True)
    for name, amount, late in (("body.x", 0.9, 0.0), ("head.giro", 1.4, 0.2), ("crest.giro", 2.4, 0.4), ("body.giro", 0.7, 0.1)):
        afraid["tracks"][name] = afraid["tracks"][name] + shiver(s2, amount, 0.0, late)
    s3 = 1.2
    tense = act(b, s3, (), [(0, -4), (0.3, -2), (0.6, -4), (0.9, -2), (s3, -4)], [(0, -4), (0.3, -6), (0.6, -4), (0.9, -6), (s3, -4)], [(0, 11), (0.3, 13), (0.6, 11), (0.9, 13), (s3, 11)], flap=0.65, lift=26.0, rate=1.5, head=-9.0, thrust=2.0, tail=10.0, legs=-16.0, lid=0.34, crest=-12.0, spin=1.7, loop=True)
    def leap(s, hop, tilt):
        return act(b, s, (), 0.0, hop(-5, 4, -4), tilt, flap=[(0, 1), (0.09, 0.4), (0.2, 1.3), (s - 0.15, 1.3), (s, 1)], lift=hop(-26, 36, -14), rate=1.35, head=hop(9, -13, 6), tail=hop(12, -20, 8), legs=hop(12, -26, 8), lid=hop(0.6, 1.0, 0.7), crest=hop(-12, 24, -8), spin=[(0, 1), (0.2, 2.2), (s, 1)])
    fright = act(b, FLINCH, (), start(-9, -6), [(0, 0), (0.08, 7), (0.22, -5), (0.4, -2), (FLINCH, 0)], start(-20, -11), flap=[(0, 1), (0.07, 0.2), (0.24, 0.5), (FLINCH, 1)], lift=[(0, 0), (0.08, 44), (0.3, 26), (FLINCH, 0)], rate=1.5, head=start(14, 10), thrust=start(-5, -3), tail=start(18, 10), legs=start(28, 14),
                 lid=[(0, 0), (0.05, 0.9), (0.13, 0.9), (0.2, 0), (FLINCH, 0)], crest=start(26, 16), spin=[(0, 1), (0.1, 2.4), (FLINCH, 1)])
    return bare({"stanco": weary, "teme": afraid, "pronto": tense, "esulta": leap(JOY, jump, jump(5, -13, 5)), "trionfa": leap(TRIUMPH, jumps, jumps(5, -15, 6, 12, 3)), "sussulta": fright})


# --- Le lumache ---

def snails(act, sn):
    whip, curl, open_ = (0.55 * v for v in sn.wilt)
    weary = looped(lambda s, r: act(sn, s, (), eyes=r([(0, -0.24), (0.3, -0.16), (0.9, -0.3), (1.3, -0.24)]), look=r([(0, 24), (0.4, 20), (1.0, 26), (1.3, 24)]), lids=r([(0, 0.52), (0.65, 0.62), (1.3, 0.52)]), bunch=r([(0, -0.1), (0.3, 0.4), (0.9, -0.2), (1.3, -0.1)]),
                                    whip=r([(0, whip), (0.35, whip * 0.9), (0.95, whip * 1.08), (1.3, whip)]), curl=r(curl), open_=r([(0, open_), (0.35, open_ + 0.12), (0.95, open_), (1.3, open_)]), nod=r([(0, 5), (0.35, 3), (0.95, 6), (1.3, 5)]), sink=r(3),
                                    pupils=(r(0.0), r(-0.8))), 1.3)
    # Si chiude: gli occhi rientrano ma restano aperti, a guardare il boss.
    afraid = looped(lambda s, r: act(sn, s, (), eyes=r(shake(-0.62, 0.03, 1.2)), look=r(shake(-13.0, 1.4, 1.2)), lids=r(0.12), bunch=r(shake(0.95, 0.05, 1.2)), ahead=r(shake(-6.0, 0.8, 1.2)), whip=r(shake(-9.0, 1.2, 1.2)), curl=r([(0, 24), (0.6, 21), (1.2, 24)]), open_=r(-0.45), nod=r(-3),
                                     pupils=(r(0.9), r(0.0))), 1.2)
    tense = looped(lambda s, r: act(sn, s, (), eyes=r([(0, 0.22), (0.25, 0.3), (0.5, 0.22)]), look=r([(0, 14), (0.25, 16), (0.5, 14)]), lids=r(0.34), bunch=r([(0, 0.95), (0.25, 0.75), (0.5, 0.95)]), whip=r([(0, -20), (0.25, -24), (0.5, -20)]), curl=r([(0, 14), (0.25, 18), (0.5, 14)]), open_=r(0.15), nod=r(4),
                                    pupils=(r(0.8), r(-0.2))), 0.5)
    def leap(s, hop, tilt):
        return act(sn, s, (), eyes=hop(-0.45, 0.6, -0.25), look=hop(8, -14, 10), lids=hop(0.6, 0.0, 0.5), bend=tilt, bunch=hop(1.0, -0.7, 0.8), whip=hop(10, -16, 12), curl=hop(24, -34, 8), open_=hop(-0.4, 0.95, 0.1), nod=hop(5, -8, 4), pupils=(hop(0, 0.5, 0), hop(0, 1.0, 0)))
    fright = act(sn, FLINCH, (), eyes=start(-0.7, -0.5), look=start(-18, -10), lids=[(0, 0), (0.05, 0.9), (0.14, 0.9), (0.24, 0.1), (FLINCH, 0)], bend=start(-7, -2), ahead=start(-9, -6), bunch=start(1.1, 0.8), whip=start(-22, -9), curl=start(-18, 16), open_=start(0.5, -0.3), nod=start(-6, -3), pupils=(start(0.9, 0.9), start(0, 0)))
    return bare({"stanco": weary, "teme": afraid, "pronto": tense, "esulta": leap(JOY, jump, jump(3, -7, 3)), "trionfa": leap(TRIUMPH, jumps, jumps(3, -9, 3, 5, 2)), "sussulta": fright})


# --- I lemuri su due appoggi ---

def lemurs(act, body, droop):
    """droop = di quanto si abbandona la coda quando e' stanco."""
    weary = looped(lambda s, r: act(body, s, (), crouch=r([(0, 8), (0.3, 5), (0.9, 9), (1.3, 8)]), lean=r([(0, 5), (0.65, 6), (1.3, 5)]), trunk=r([(0, 15), (0.3, 11), (0.9, 17), (1.3, 15)]), head=r([(0, 17), (0.35, 12), (0.95, 19), (1.3, 17)]), arms=r([(0, -28), (0.3, -24), (0.9, -30), (1.3, -28)]),
                                    tail=r([(0, droop), (0.65, droop * 1.08), (1.3, droop)]), curl=r(6), ears=r([(0, 22), (0.3, 19), (1.3, 22)]), lids=r([(0, 0.52), (0.65, 0.64), (1.3, 0.52)])), 1.3)
    afraid = looped(lambda s, r: act(body, s, (), crouch=r(shake(9.0, 0.5, 1.2)), ahead=r(shake(-6.0, 0.9, 1.2)), lean=r(-6), trunk=r(shake(9.0, 0.8, 1.2)), head=r(shake(4.0, 1.4, 1.2)), arms=r(shake(38.0, 2.2, 1.2)), tail=r([(0, 24), (0.6, 21), (1.2, 24)]), curl=r(shake(24.0, 2.5, 1.2)), ears=r(shake(30.0, 1.5, 1.2)), lids=r(0.0)), 1.2)
    tense = looped(lambda s, r: act(body, s, (), crouch=r([(0, 10), (0.25, 7), (0.5, 10)]), lean=r([(0, 6), (0.25, 7), (0.5, 6)]), trunk=r([(0, 11), (0.25, 9), (0.5, 11)]), head=r([(0, -10), (0.25, -8), (0.5, -10)]), arms=r([(0, 14), (0.25, 20), (0.5, 14)]), tail=r([(0, -20), (0.25, -10), (0.5, -20)]), curl=r([(0, 12), (0.25, -6), (0.5, 12)]), ears=r(-6), lids=r(0.32)), 0.5)
    def leap(s, hop, tilt):
        return act(body, s, (), crouch=hop(12, -9, 11), lean=tilt, trunk=hop(9, -10, 8), head=hop(8, -14, 6), arms=hop(-26, 60, -8), tail=hop(14, -16, 12), curl=hop(16, -24, 10), ears=hop(14, -12, 14), lids=hop(0.6, 1.0, 0.7))
    fright = act(body, FLINCH, (), crouch=[(0, 0), (0.08, -5), (0.2, 11), (0.36, 7), (FLINCH, 0)], ahead=start(-10, -6), lean=start(-10, -5), trunk=start(-14, 6), head=start(-10, 5), arms=start(46, 30), tail=start(28, 18), curl=start(24, 16), ears=start(36, 24), lids=[(0, 0), (0.05, 1), (0.13, 1), (0.21, 0), (FLINCH, 0)])
    return bare({"stanco": weary, "teme": afraid, "pronto": tense, "esulta": leap(JOY, jump, jump(3, -8, 4)), "trionfa": leap(TRIUMPH, jumps, jumps(3, -9, 4, 7, 3)), "sussulta": fright})


# --- Rampasso, in piedi con gli artigli ---

def upright(shut):
    """shut = di quanto gira la mascella per chiudersi."""
    s = 2.6
    c = lambda f: cycle(s, f)
    lid = eyes(s, 0.5, (0.9, 0.35))
    weary = {
        "body.y": pants(s, 1.4, 4, -13.0), "body.giro": pants(s, 0.8, 4, 9.0), "chest.giro": pants(s, 2.0, 4, 14.0, 0.05), "chest.lungo": pants(s, 0.03, 4), "head.giro": pants(s, 2.4, 4, 12.0, 0.12), "head.y": pants(s, 1.2, 4, -5.0, 0.1), "jaw.giro": pants(s, 5.0, 4, -4.0, 0.1),
        # Le braccia pendono.
        "an1.giro": pants(s, 1.5, 4, 14.0, 0.1), "an2.giro": pants(s, 2.0, 4, 22.0, 0.15), "an3.giro": c(wave(3.0, 0.1, 1, 14.0)), "af1.giro": pants(s, 1.5, 4, 12.0, 0.15), "af2.giro": pants(s, 2.0, 4, 18.0, 0.2), "af3.giro": c(wave(3.0, 0.3, 1, 14.0)),
        "lid_near.lungo": lid, "lid_far.lungo": lid, "ear_near.giro": c(wave(1.5, 0.0, 2, -24.0)), "tail1.giro": c(wave(2.0, 0.1, 1, -6.0)), "tail2.giro": c(wave(4.0, 0.25, 1, -4.0)),
    }
    s2 = 1.2
    q = lambda f: cycle(s2, f)
    trembling = lambda amount, middle, late=0.0: shiver(s2, amount, middle, late)
    afraid = {
        "body.x": trembling(0.9, -8.0), "body.y": q(wave(0.8, 0.0, 1, -11.0)), "body.giro": q(wave(0.6, 0.1, 1, -7.0)), "chest.giro": trembling(0.8, 8.0, 0.2), "head.giro": trembling(1.2, 4.0, 0.3), "head.x": trembling(0.5, -4.0), "jaw.giro": trembling(3.0, shut * 0.8, 0.4),
        # Gli artigli davanti alla faccia.
        "an1.giro": trembling(1.2, -34.0, 0.1), "an2.giro": trembling(1.4, -32.0, 0.3), "an3.giro": trembling(2.0, -10.0, 0.5), "af1.giro": trembling(1.2, -26.0, 0.2), "af2.giro": trembling(1.4, -30.0, 0.4), "af3.giro": trembling(2.0, -10.0, 0.6),
        "lid_near.lungo": q(lambda p: 0.0), "lid_far.lungo": q(lambda p: 0.0), "ear_near.giro": trembling(1.5, -32.0, 0.3), "tail1.giro": trembling(0.8, -9.0, 0.2), "tail2.giro": trembling(1.4, -8.0, 0.5),
    }
    s3 = 1.6
    r = lambda f: cycle(s3, f)
    tense = {
        "body.x": r(wave(1.0, 0.0, 2)), "body.y": r(wave(1.4, 0.2, 2, -12.0)), "body.giro": r(wave(0.8, 0.1, 2, 9.0)), "chest.giro": r(wave(1.2, 0.2, 2, 9.0)), "head.giro": r(wave(1.4, 0.4, 2, -15.0)), "head.x": r(lambda p: 3.0), "jaw.giro": r(wave(3.0, 0.2, 2, -6.0)),
        # Gli artigli aperti, che si stringono e si riaprono.
        "an1.giro": r(wave(2.5, 0.1, 2, -16.0)), "an2.giro": r(wave(3.0, 0.2, 2, -16.0)), "an3.giro": r(wave(9.0, 0.3, 4)), "af1.giro": r(wave(2.5, 0.3, 2, -20.0)), "af2.giro": r(wave(3.0, 0.4, 2, -12.0)), "af3.giro": r(wave(9.0, 0.6, 4)),
        "lid_near.lungo": eyes(s3, 0.32), "lid_far.lungo": eyes(s3, 0.32), "ear_near.giro": r(wave(2.0, 0.0, 2, -8.0)), "tail1.giro": r(wave(4.0, 0.0, 2, 12.0)), "tail2.giro": r(wave(9.0, 0.15, 2, 8.0)),
    }
    def leap(s, hop, tilt):
        lid = hop(0.6, 1.0, 0.7)
        return once(s, {"body.y": hop(-11, 3, -11), "body.giro": tilt, "chest.giro": hop(10, -10, 9), "chest.lungo": hop(-0.03, 0.05, -0.02), "head.giro": hop(8, -16, 7), "jaw.giro": hop(shut * 0.7, 6, -10), "lid_near.lungo": lid, "lid_far.lungo": lid,
                        "an1.giro": hop(6, -66, -10), "an2.giro": hop(0, -30, -10), "an3.giro": hop(0, 12, 0), "af1.giro": hop(6, -52, -10), "af2.giro": hop(0, -28, -10), "af3.giro": hop(0, 12, 0), "ear_near.giro": hop(-14, 12, -18), "tail1.giro": hop(-6, 18, 0), "tail2.giro": hop(-8, 20, -10),
                        "hn.giro": hop(0, 16, 0), "hf.giro": hop(0, 16, 0), "hn.x": hop(0, -4, 0), "hf.x": hop(0, 5, 0)})
    fright = once(FLINCH, {"body.x": start(-10, -7), "body.y": [(0, 0), (0.08, 2), (0.2, -12), (0.36, -8), (FLINCH, 0)], "body.giro": start(-11, -5), "chest.giro": start(-10, 6), "head.giro": start(-14, 4), "jaw.giro": start(6, shut * 0.7), "an1.giro": start(-46, -30), "an2.giro": start(-30, -26), "af1.giro": start(-36, -22), "af2.giro": start(-28, -24),
                           "lid_near.lungo": [(0, 0), (0.05, 0.9), (0.13, 0.9), (0.2, 0), (FLINCH, 0)], "lid_far.lungo": [(0, 0), (0.05, 0.9), (0.13, 0.9), (0.2, 0), (FLINCH, 0)], "ear_near.giro": start(-36, -26), "tail1.giro": start(14, -6), "tail2.giro": start(16, -6)})
    return {"stanco": {"seconds": s, "loop": True, "tracks": weary}, "teme": {"seconds": s2, "loop": True, "tracks": afraid}, "pronto": {"seconds": s3, "loop": True, "tracks": tense},
            "esulta": leap(JOY, jump, jump(5, -9, 5)), "trionfa": leap(TRIUMPH, jumps, jumps(5, -10, 5, -7, 5)), "sussulta": fright}


# --- La trivella e la mascella ---

def drilling(clips, crystals, spin):
    """Le talpe: la trivella gira quando sono pronte e quando esultano, i cristalli tremano con loro."""
    tense = clips["pronto"]
    s = tense["seconds"]
    rate = round(5.0 * s) / s
    tense["tracks"]["drill.via"] = np.ones(int(round(s * RATE)) + 1)
    for turn, name in enumerate("abc"):
        tense["tracks"][f"show_{name}.lungo"] = square(s, 0.0, s, rate, turn)
    spin(clips["esulta"], 0.1, 0.54)
    spin(clips["trionfa"], 0.1, 0.98)
    for at, name in enumerate(crystals):
        clips["teme"]["tracks"][f"{name}.giro"] = shiver(clips["teme"]["seconds"], 1.7, 0.0, 0.17 * at)
        way = 3.0 if at % 2 else -3.0
        clips["esulta"]["tracks"][f"{name}.giro"] = keys(JOY, jump(0, way, -way))
        clips["trionfa"]["tracks"][f"{name}.giro"] = keys(TRIUMPH, jumps(0, way, -way))


def jaws(s):
    """Le tartarughe: quanto tengono chiusa la bocca, che nel disegno e' aperta (1 = chiusa)."""
    chatter = [(i / 24.0 * s, 0.95 if i % 2 else 0.7) for i in range(24)]
    return {"stanco": [(0, 0.1), (s, 0.1)], "teme": chatter + [(s, 0.7)], "pronto": [(0, 0.75), (s * 0.5, 0.5), (s, 0.75)], "esulta": jump(0.8, 0.0, 0.6), "trionfa": jumps(0.8, 0.0, 0.6), "sussulta": start(0.1, 0.9)}
