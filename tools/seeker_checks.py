"""I controlli dei movimenti del Cercatore: niente sotto terra, chi poggia non scivola, niente scatti, pelle che non si tira, pezzi
che non passano uno dentro l'altro, e ogni movimento che riparte da dove finisce quello prima. Li lancia seeker_model.py."""
import multiprocessing
import os
import pickle
import tempfile

import numpy as np

import seeker_body as body
import seeker_found as found
import seeker_moves as moves
from padrone_checks import crossings, edges_of
from seeker_rig import FPS

CLIPS = {**moves.CLIPS, **found.CLIPS}
DARK = -.16          # a che profondità nella pancia non si vede più niente: lo stesso di gut_dark in data/config/seeker_model.tres
HEAD_MOST = -.20     # aspettando, la testa sta tutta sotto questa profondità
# Da che posa a che posa va ogni movimento che non gira in tondo.
JOINS = dict(hit=("calm", "calm"), fall=("calm", "downed"), rise=("downed", "calm"), split=("calm", "out"), back=("out", "calm"), emerge=("calm", "out"), out_hit=("out", "out"), out_fall=("out", "out_downed"), out_rise=("out_downed", "out"), die=("out", None))
# Quanto può spostarsi un punto in un fotogramma: un colpo è una frustata, il resto no.
FAST, SWIFT = 1.6, .90
STRIKES = ("grope", "spew", "rummage", "swallow", "clasp", "hit", "fall")
SKID = .05           # di quanto può strisciare chi poggia, per tutto il tempo che poggia
SLIDES = {"rummage": ("handL",), "fall": ("footL", "footR"), "out_fall": ("handL", "handR", "footL", "footR"), "die": ("footL", "footR")}     # chi striscia apposta: cedendo le ginocchia i piedi si trascinano indietro
BEND = 62.           # quanto può piegarsi il collo da un osso all'altro: di più è uno spigolo
GULPS = ("out_swallow",)        # inghiottendo la testa si gira di colpo, e la nuca le sta dietro a fatica
COLLAR = .78         # fin dove, dalla base, il collo sta nel bavero
EVERY = 6            # ogni quanti fotogrammi si cercano incastri e pelle tirata
GRAZE = .03          # un incastro meno profondo di così non si vede
HOLDS = ("hand", "first", "middle", "ring", "little", "thumb", "firstTip", "middleTip", "ringTip", "littleTip", "thumbTip", "fore")
# Chi non deve entrare in chi.
PAIRS = (("neck", "cloth"), ("neck", "trunk"), ("head", "cloth"), ("head", "trunk"), ("head", "limb"), ("neck", "limb"), ("limb", "cloth"), ("limb", "hem"), ("limb", "trunk"))
# Quanti spigoli possono farlo in un fotogramma: il cappotto sfiora le gambe che copre, la testa le spalle che scavalca. Sono i valori
# dei momenti peggiori guardati uno a uno nel motore: oltre si vede.
MOST = {("limb", "cloth"): 100, ("limb", "hem"): 150, ("limb", "trunk"): 10, ("neck", "cloth"): 26, ("head", "cloth"): 26, ("head", "trunk"): 4, ("neck", "trunk"): 5, ("head", "limb"): 36, ("neck", "limb"): 16}
DROPS = ("fall", "die")       # cadendo la stoffa arriva dopo le gambe, e per un attimo il petto tocca le ginocchia
DROP_MOST = {("limb", "cloth"): 130, ("limb", "hem"): 180, ("limb", "trunk"): 50}


def dark(m, p, pose):
    """Quali punti di collo, testa e guinzaglio sono già spariti nel buio della pancia (lo stesso conto dello shader)."""
    rs, os_ = m.globals_of(pose)
    k = m.index("gut")
    q = ((p - os_[k]) @ rs[k]) @ body.GUT_TURN
    return (m.scrap > .5) & (q[:, 2] < DARK) & (np.hypot(q[:, 0] / body.GUT_SIZE[0], q[:, 1] / body.GUT_SIZE[1]) < 1.9)


def families(m):
    """Di che parte del corpo è ogni triangolo."""
    # la base del collo sta nel colletto, e il braccio nella sua manica
    limb = ("fore", "hand", "first", "middle", "ring", "little", "thumb", "thigh", "shin", "foot", "toes", "toeTips", "toeThumb", "firstTip", "middleTip", "ringTip", "littleTip", "thumbTip")
    of = {}
    for n in m.names:
        of[n] = "" if n in ("fat1", "fat2", "fat3") else "neck" if n[:3] == "fat" else "head" if n in ("head", "jaw") else "limb" if n[:-1] in limb else "trunk" if n in ("hips", "waist", "chest", "upper") or n[:4] == "clav" else ""
    top = np.array([of[m.names[j]] for j in m.joints[:, 0]], dtype=object)
    out = top[m.tris[:, 0]]
    sleeve = np.array([m.names[j][:-1] in ("arm", "clav") for j in m.joints[:, 0]])[m.tris].any(1)
    out[m.owner == -2] = "cloth"
    out[(m.owner == -2) & sleeve] = ""
    bone = np.array([m.names[j] for j in m.joints[:, 0]], dtype=object)[m.tris[:, 0]]
    trousers = np.array([b in ("hips", "waist") or b[:3] == "rag" for b in bone])        # le cosce nascono da lì dentro
    out[(m.owner == -2) & trousers] = ""
    out[(m.owner == -2) & np.array([b[:3] == "hem" for b in bone])] = "hem"      # il fondo del cappotto pende fra le gambe e le sfiora
    out[(m.owner != -2) & (bone == "hips")] = ""
    out[(m.owner >= 0) & (out != "head")] = ""        # collari e medagliette stanno addosso al collo apposta
    return out


def soles(m):
    """I punti che toccano terra, per piede e per mano."""
    out = {}
    for limb in ("foot", "hand"):
        for q in "LR":
            own = [m.index(n + q) for n in (limb,) + (("toes", "toeTips", "toeThumb") if limb == "foot" else ("first", "middle", "ring", "little", "thumb"))]
            k = np.nonzero((m.amounts * np.isin(m.joints, own)).sum(1) > .95)[0]
            out[limb + q] = k
    return out


def check_clip(m, name, poses, missed, when, stretched):
    """[(va bene, cosa dire)]"""
    said = []
    tell = lambda ok, text: said.append((bool(ok), "%s: %s" % (name, text)))
    plain = name.replace("ready_", "").replace("out_", "")
    tell(missed < .045, "mani e piedi arrivano dove devono (manca %.3f al secondo %.2f), avambracci al più x%.2f" % (missed, when, stretched))
    edge = np.concatenate([m.tris[:, [0, 1]], m.tris[:, [1, 2]], m.tris[:, [2, 0]]])
    was = np.linalg.norm(m.pos[edge[:, 0]] - m.pos[edge[:, 1]], axis=1)
    sides = np.isin(m.joints[edge][:, :, 0], [m.index("jaw")]).sum(1)
    cheeks = (sides == 1) & np.isin(m.joints[edge][:, :, 0], [m.index("jaw"), m.index("head")]).all(1)      # spalancando la bocca la pelle agli angoli si tira apposta
    fam = families(m)
    holding = np.isin(m.joints[:, 0], [m.index(n + "L") for n in HOLDS])
    low, pulled, hits, step, before, flat = (9., ""), (0, ""), {}, (0., 0., ""), None, {}
    places = soles(m)
    chain = [m.index("neck%d" % k) for k in range(1, body.JOINTS + 1)] + [m.index("head")]
    for i, pose in enumerate(poses):
        p = m.posed(pose)
        shown = ~dark(m, p, pose)
        k = np.argmin(np.where(shown, p[:, 1], 9.))
        if p[k, 1] < low[0]:
            low = p[k, 1], "%s, secondo %.2f" % (m.names[m.joints[k, 0]], i / FPS)
        if before is not None:
            gone = np.linalg.norm(p - before, axis=1) * shown
            k = gone.argmax()
            if gone[k] > step[0]:
                step = gone[k], i / FPS, m.names[m.joints[k, 0]]
        for limb, k in places.items():
            if p[k, 1].min() < .03:
                flat.setdefault(limb, []).append((i, p[k].mean(0) * (1, 0, 1)))
        before = p
        if i % EVERY and i != len(poses) - 1:
            continue
        now = np.linalg.norm(p[edge[:, 0]] - p[edge[:, 1]], axis=1)
        far = (now > was * 3.2) & (now - was > .17) & shown[edge].all(1) & ~cheeks
        if far.sum() > pulled[0]:
            pulled = far.sum(), "%s, secondo %.2f" % (m.names[m.joints[edge[far][np.argmax((now - was)[far]), 0], 0]], i / FPS)
        ok = shown[m.tris].all(1)
        for a, b in PAIRS:
            x, y = m.tris[ok & (fam == a)], m.tris[ok & (fam == b)]
            if a == "neck" and b == "limb":     # la sinistra il collo lo stringe apposta
                y = y[~holding[y].any(1)]
            if a == "neck" and b in ("cloth", "trunk"):     # il collo che non serve rientra nel bavero apposta
                x = x[np.linalg.norm(p[x].mean(1) - m.globals_of(pose)[1][chain[0]], axis=1) > COLLAR]
            n = 0
            if len(x) and len(y):       # solo dove i due possono incontrarsi
                bottom, top = np.maximum(p[x].min((0, 1)), p[y].min((0, 1))), np.minimum(p[x].max((0, 1)), p[y].max((0, 1)))
                x, y = (t[((p[t].max(1) >= bottom) & (p[t].min(1) <= top)).all(1)] for t in (x, y))
            for one, other in ((x, y), (y, x)):
                if len(one) and len(other):
                    n += (crossings(p, edges_of(one), other)[3] > GRAZE).sum()
            if n > hits.get((a, b), (0, 0))[0]:
                hits[a, b] = n, i / FPS
    bent = (0., "")
    for i, pose in enumerate(poses):
        at = m.globals_of(pose)[1][chain]
        way = np.diff(at, axis=0)
        way /= np.maximum(np.linalg.norm(way, axis=1), 1e-6)[:, None]
        turn_ = np.degrees(np.arccos(np.clip((way[1:] * way[:-1]).sum(1), -1, 1)))
        if turn_.max() > bent[0]:
            bent = turn_.max(), "secondo %.2f, osso %d" % (i / FPS, turn_.argmax() + 2)
    tell(bent[0] < (BEND if name not in GULPS else BEND + 30), "il collo non fa spigoli (al più %.0f gradi, %s)" % bent)
    tell(low[0] > -.11, "il punto più basso è a %.3f dal terreno (%s)" % low)
    tell(pulled[0] <= 4, "%d spigoli tirati troppo %s" % pulled)
    most = FAST if plain in STRIKES else SWIFT
    tell(step[0] < most, "in un fotogramma al più %.2f (secondo %.2f, %s)" % step)
    tell(all(n <= (plain in DROPS and DROP_MOST.get(k) or MOST.get(k, 2)) for k, (n, _t) in hits.items()), "incastri: " + (", ".join("%s in %s %d (%.2f)" % (*k, n, t) for k, (n, t) in hits.items()) or "nessuno"))
    slow = (moves.WALK_WAY / moves.WALK_SECONDS / FPS) if plain == "walk" else 0.
    worst = (0., "")
    for limb, seen in flat.items():
        if limb in SLIDES.get(name, ()):
            continue
        run, start, last = 0., None, None
        for i, at in seen:
            if last is not None and i == last[0] + 1:
                run = np.linalg.norm(at + np.array((0, 0, slow * (i - start[0]))) - start[1])
                if run > worst[0]:
                    worst = run, "%s, secondo %.2f" % (limb, i / FPS)
            else:
                start = i, at
            last = i, at
    tell(worst[0] < SKID, "chi poggia non scivola (al più %.3f %s)" % worst)
    if name == "calm":
        pose = poses[0]
        rs, os_ = m.globals_of(pose)
        p, k = m.posed(pose), m.index("gut")
        head = np.isin(m.joints[:, 0], [m.index(n) for n in ("head", "jaw", "hers", "hersL", "hersR")]) & (m.amounts[:, 0] > .6)
        near = (((p[head] - os_[k]) @ rs[k]) @ body.GUT_TURN)[:, 2].max()
        tell(near < HEAD_MOST, "la testa è tutta nel buio (%.2f, sotto %.2f)" % (near, HEAD_MOST))
    hung = -9.
    for bone in [n for n in m.names if n.startswith("tag")]:
        its = m.joints[:, 0] == m.index(bone)
        for pose in poses[::8]:
            hung = max(hung, m.posed(pose)[its][:, 1].mean() - m.globals_of(pose)[1][m.index(bone)][1])
    tell(hung < -.03, "le medagliette pendono verso terra")
    return said


def work(job):
    path, name = job
    with open(path, "rb") as f:
        m, c, center = pickle.load(f)
    from seeker_rig import Rig
    poses, missed, stretched, when = moves.make(Rig(m, c, center), name, CLIPS)
    return name, poses, missed, stretched, when, check_clip(m, name, poses, missed, when, stretched)


class Measures:
    """Quello che serve della creta, senza la creta: passa da un processo all'altro."""

    def __init__(self, c):
        for name in ("neck", "head", "hers", "claws", "hands", "leash_from", "belts", "tags", "jaw", "sight", "joints", "ring", "belt"):
            if hasattr(c, name):
                setattr(self, name, getattr(c, name))


def run(m, c, center, only=None):
    """Tutti i movimenti, divisi fra i processori: ({nome: pose}, [(va bene, testo)])."""
    with tempfile.NamedTemporaryFile(suffix=".pkl", delete=False) as f:
        pickle.dump((m, Measures(c), center), f)
    for name in ("NUMBA_NUM_THREADS", "OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS"):
        os.environ.setdefault(name, "1")
    names = sorted(only or CLIPS, key=lambda n: -CLIPS[n][1])
    made, said = {}, []
    with multiprocessing.get_context("spawn").Pool() as pool:
        for name, poses, *_rest, told in pool.imap_unordered(work, [(f.name, n) for n in names]):
            made[name] = poses
            said += told
    os.remove(f.name)
    gap = lambda a, b: np.linalg.norm(m.posed(a) - m.posed(b), axis=1).max()
    for name, poses in made.items():
        if CLIPS[name][2]:
            said.append((gap(poses[0], poses[-1]) < .03, "%s: il giro si chiude (%.3f)" % (name, gap(poses[0], poses[-1]))))
            continue
        first, last = JOINS.get(name, ("out", "out") if name[:4] == "out_" else ("calm", "calm"))
        for other, pose, word in ((first, poses[0], "comincia"), (last, poses[-1], "finisce")):
            if other in made:
                far = gap(pose, made[other][0])
                said.append((far < .16, "%s: %s dov'è %s (%.3f)" % (name, word, other, far)))
    return {n: made[n] for n in CLIPS if n in made}, said
