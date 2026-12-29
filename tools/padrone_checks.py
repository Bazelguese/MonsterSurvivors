"""I controlli del Padrone, posa per posa: niente che buchi la stoffa dove si vede, niente sotto terra, piedi e mani a terra che
non scivolano, pelle che non si tira, giri che si chiudono, niente scatti. Li lancia padrone_model.py, divisi fra i processori."""
import numpy as np

from padrone_caress import CLIPS
from padrone_strikes import GROUNDED, TRIALS, make
from padrone_rig import FPS, Rig, twist
from padrone_shape import inside
from sculpt_core import V, unit

MOST = 6000
PARTS = ("beast", "face", "cloth", "limbs")
# Dove un pezzo entra già in un altro (il collo nella sciarpa) il contatto può scorrere di tanto.
DRIFT = .12
# Da quante parti si guarda se una bucatura si vede.
LOOKS = [np.array(d) / np.linalg.norm(d) for d in [(x, y, z) for x in (-1, 0, 1) for y in (-.3, .2, 1) for z in (-1, 0, 1) if x or z]]
# Una pelle che affiora di meno di tanto (due centesimi e mezzo su un corpo alto quasi cinque) non si vede.
GRAZE = .025
# Ogni quanti fotogrammi si cercano gli incastri.
EVERY = 5
# Quanto può allungarsi uno spigolo della pelle: volte, e almeno di quanto.
STRETCH, LONGER = 3.3, .30
# Dove una cosa è premuta sull'altra apposta, il bordo può affondare in tanti punti: nella fine la faccia sul muso,
# e le dita che la stringono; nello strappo i capelli che escono dal cappuccio e le mani sulla faccia; nella carezza le dita che
# strusciano; cadendo e nel manrovescio la gola contro la sciarpa, e piombando a quattro zampe i capelli contro il bavero, per un fotogramma.
# Una zampa scura che sfiora la stoffa scura: fino a tanti spigoli in un fotogramma non si vede (provato nel motore). Il muso, la
# faccia e tutto il resto: al più due.
DARK = {("limbs", "cloth"): 8}
LEAST = 2
PRESSED = {("smooth", "limbs", "face"): 4, ("smooth", "limbs", "cloth"): 4, ("tear", "limbs", "face"): 4, ("tear", "limbs", "cloth"): 4, ("fall", "beast", "cloth"): 2, ("sweepL", "beast", "cloth"): 6, ("sweepR", "beast", "cloth"): 6,
           ("die", "beast", "face"): 16, ("die", "limbs", "face"): 6, ("tear", "face", "cloth"): 2, ("land", "face", "cloth"): 3}
# Ossa che in una posizione possono non muovere niente: la coda comincia nel bacino, e in piedi i lembi davanti seguono le cosce
# (a quattro zampe quelli di fianco).
IDLE_BONES = {"up": ("tail1", "flapFL", "flapFR"), "down": ("tail1", "flapSL", "flapSR", "clavL", "clavR")}
# Quanto può restare corta una zampa che si allunga per aria (chi poggia lo guarda GROUNDED).
SHORT = .15
# Quanto può girare un osso in un fotogramma.
SNAP = 60.
WHIP = 70.       # un lembo spinto dalla zampa schiocca
# In piedi, di quanti gradi un braccio può avvitarsi su se stesso: alla spalla quasi niente (se no la manica si strizza e il braccio
# sembra staccato: Davide, 2026-12-28), al polso quanto un polso vero; e quanto può girare in un fotogramma, anche in un colpo.
SCREW, WRIST, FLICK = 15., 70., 50.
# Punti che il gioco legge (occhi, punta del muso): non muovono pelle.
MARKS = ("eyeL", "eyeR", "muzzle")


def solid(m, sheet, part):
    """I triangoli che si vedono di un pezzo: quelli bucati (alfa 230) non contano."""
    t = m.tris[m.part_of[m.tris[:, 0]] == part]
    uv = m.uv[t].mean(1)
    a = sheet[np.minimum((uv[:, 1] * sheet.shape[0]).astype(int), sheet.shape[0] - 1), np.minimum((uv[:, 0] * sheet.shape[1]).astype(int), sheet.shape[1] - 1), 3]
    return t[~((a > 220) & (a < 240))]


def crossings(p, edges, tris):
    """Quali spigoli attraversano quali triangoli: (numero dello spigolo, dove, a che punto dello spigolo, di quanto spunta)."""
    a, d = p[edges[:, 0]], p[edges[:, 1]] - p[edges[:, 0]]
    o, e1, e2 = p[tris[:, 0]], p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]
    low, high = p[tris].min(1), p[tris].max(1)
    lo, hi = np.minimum(a, a + d), np.maximum(a, a + d)
    who, part, deep = [], [], []
    side = np.cross(e1, e2)
    side /= np.maximum(np.linalg.norm(side, axis=1), 1e-12)[:, None]
    for k in range(0, len(edges), 256):
        s = slice(k, k + 256)
        i, j = np.nonzero(((lo[s, None] <= high[None]) & (hi[s, None] >= low[None])).all(2))
        i += k
        t, hit = strike(a[i], d[i], o[j], e1[j], e2[j])
        hit &= (t > 0) & (t < 1)
        who.append(i[hit])
        part.append(t[hit])
        deep.append(np.minimum(t, 1 - t)[hit] * np.abs((d[i[hit]] * side[j[hit]]).sum(1)))
    who, part, deep = np.concatenate(who), np.concatenate(part), np.concatenate(deep)
    return who, a[who] + d[who] * part[:, None], part, deep


def strike(a, d, o, e1, e2):
    """A che punto di ogni raggio si incontra il suo triangolo, e se lo si incontra."""
    h = np.cross(d, e2)
    det = (e1 * h).sum(-1)
    det = np.where(np.abs(det) < 1e-12, np.inf, det)
    r = a - o
    u = (r * h).sum(-1) / det
    q = np.cross(r, e1)
    v = (d * q).sum(-1) / det
    return (e2 * q).sum(-1) / det, (u >= 0) & (v >= 0) & (u + v <= 1)


def seen(points, p, tris):
    """Quali punti si vedono da fuori, da almeno una parte."""
    out = np.zeros(len(points), bool)
    o, e1, e2 = p[tris[:, 0]], p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]
    for d in LOOKS:
        for k in np.nonzero(~out)[0]:
            t, hit = strike(points[k][None], d[None], o, e1, e2)
            out[k] = not (hit & (t > .012)).any()
    return out


# Chi non deve bucare chi, muovendosi.
PAIRS = [("beast", "face"), ("beast", "cloth"), ("limbs", "cloth"), ("face", "cloth"), ("limbs", "face"), ("limbs", "beast")]


def edges_of(tris):
    return np.unique(np.sort(np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]]), axis=1), axis=0)


class Touch:
    """Gli incastri di una posa, tolti quelli che c'erano già com'è scolpito."""

    def __init__(self, m, sheet):
        self.m, self.seen = m, np.concatenate([solid(m, sheet, k) for k in range(4)])
        self.pairs = {}
        for a, b in PAIRS:
            e = edges_of(solid(m, sheet, PARTS.index(a)))
            if a == "face":     # i lacci sono legati lì: solo la faccia
                e = e[(m.amounts * (m.joints == m.index("face"))).sum(1)[e].min(1) > .99]
            tb = solid(m, sheet, PARTS.index(b))
            self.pairs[a, b] = e, tb, crossings(m.pos, e, tb)

    def of(self, posed):
        """[(chi, chi buca, dove, dov'era da fermo)] che si vedono."""
        m, out = self.m, []
        for (a, b), (e, tb, base) in self.pairs.items():
            who, where, part, deep = crossings(posed, e, tb)
            who, where, part = who[deep > GRAZE], where[deep > GRAZE], part[deep > GRAZE]
            before = m.pos[e[who, 0]] * (1 - part)[:, None] + m.pos[e[who, 1]] * part[:, None]
            known = np.isin(who, base[0])
            far = np.array([not k and (len(base[1]) == 0 or np.linalg.norm(base[1] - q, axis=1).min() > DRIFT) for k, q in zip(known, before)], bool)
            show = seen(where[far], posed, self.seen)
            if show.any():
                out.append((a, b, where[far][show], before[far][show]))
        return out


def check_body(pose, m, sheet):
    bad, n = [], len(m.tris)
    said = ["%s: %d triangoli (massimo %d), %d ossa, foglio %dx%d" % (pose, n, MOST, len(m.names), sheet.shape[1], sheet.shape[0])]
    if n > MOST:
        bad.append("troppi triangoli")
    if np.abs(m.amounts.sum(1) - 1).max() > 1e-6:
        bad.append("pesi che non fanno uno")
    if abs(m.pos[:, 1].min()) > .06:
        bad.append("non poggia a terra: %.3f" % m.pos[:, 1].min())
    for k, name in enumerate(m.names[1:], 1):
        if not (m.amounts[m.joints == k] > .3).any() and name not in IDLE_BONES[pose] + MARKS:
            bad.append("l'osso %s non muove niente" % name)
    if loose_teeth(m, m.pos):
        bad.append("da fermo %d radici dei denti fuori dalla gengiva" % loose_teeth(m, m.pos))
    return said, bad


def told(name, at, found):
    return ["%s, %s: %s buca %s in %d punti che si vedono, per esempio %s (da fermo: %s)" % (name, at, a, b, len(where), np.round(where[0], 2).tolist(), np.round(before[0], 2).tolist()) for a, b, where, before in found]


def loose_teeth(m, p):
    """Quante radici dei denti si vedono, fuori dalla gengiva."""
    return len(np.unique(p[m.roots][~inside(p[m.roots], p, m.mouth)].round(5), axis=0))


def check_clip(pose, m, sheet, name):
    """Un movimento intero, o una posa di prova. Restituisce (cosa dire, cosa non va)."""
    touch = Touch(m, sheet)
    if name in TRIALS[pose]:
        return [], told(name, "posa di prova", [f for f in touch.of(m.posed(TRIALS[pose][name][0][0])) if len(f[2]) > DARK.get((f[0], f[1]), LEAST)])
    clips, short = make(Rig(m, pose), [name])
    poses, loop = clips[name]
    bad = []
    for i in range(0, len(poses), EVERY):
        now = m.posed(poses[i])
        found = touch.of(now)
        if loose_teeth(m, now):
            bad.append("%s, secondo %.2f: %d radici dei denti fuori dalla gengiva" % (name, i / FPS, loose_teeth(m, now)))
        bad += told(name, "secondo %.2f" % (i / FPS), [f for f in found if len(f[2]) > max(PRESSED.get((name, f[0], f[1]), 0), DARK.get((f[0], f[1]), LEAST))])
    if short[name][0] > SHORT:
        bad.append("%s: una zampa non arriva dove deve, manca %.2f al secondo %.2f" % (name, *short[name]))
    turns, places = (np.array(q) for q in zip(*[m.globals_of(p) for p in poses]))
    edges = edges_of(m.tris)
    edges = edges[np.isin(edges[:, 0], np.unique(touch.seen))]
    lace = (m.part_of == PARTS.index("face")) & ((m.amounts * (m.joints == m.index("face"))).sum(1) < .99)      # i lacci cedono apposta
    edges = edges[~lace[edges].any(1)]
    long = np.linalg.norm(m.pos[edges[:, 0]] - m.pos[edges[:, 1]], axis=1)
    lowest, pulled, tear = 0., 0., None
    for i in range(0, len(poses), 3):
        p = m.posed(poses[i])
        now = np.linalg.norm(p[edges[:, 0]] - p[edges[:, 1]], axis=1)
        torn = (now > long * STRETCH) & (now - long > LONGER)
        if torn.any() and (now - long)[torn].max() > pulled:
            k = np.argmax(np.where(torn, now - long, 0))
            pulled = (now - long)[k]
            tear = ("%s, secondo %.2f: la pelle si tira in %d spigoli, il peggiore da %.2f a %.2f (%s, da fermo %s)" % (name, i / FPS, torn.sum(), long[k], now[k], PARTS[m.part_of[edges[k, 0]]], np.round(m.pos[edges[k, 0]], 2).tolist()))
        if p[:, 1].min() < lowest:
            lowest, at, where = p[:, 1].min(), i / FPS, p[:, 1].argmin()
    if tear:
        bad.append(tear)
    if lowest < (-.20 if m.part_of[where] == PARTS.index("cloth") else -.15) if lowest < 0 else False:       # un lembo può finire nella terra
        bad.append("%s, secondo %.2f: sotto terra di %.2f (%s, da fermo %s)" % (name, at, -lowest, PARTS[m.part_of[where]], np.round(m.pos[where], 2).tolist()))
    # chi poggia va indietro come la terra, e nient'altro
    for bone, (begin, end, speed) in GROUNDED(pose, name):
        a, b = int(np.ceil(begin * FPS)), int(end * FPS)
        if b - a < 1:
            continue
        line = places[a:b + 1, m.index(bone)] + V(0, 0, speed) * (np.arange(b - a + 1) / FPS)[:, None]
        slip = np.linalg.norm(line - line[0], axis=1).max()
        if slip > .02:
            bad.append("%s: %s scivola di %.3f fra %.2f e %.2f" % (name, bone, slip, begin, end))
    if loop and np.linalg.norm(m.posed(poses[-1]) - m.posed(poses[-2]), axis=1).max() > 1.8 * max(np.linalg.norm(m.posed(poses[k + 1]) - m.posed(poses[k]), axis=1).max() for k in range(0, len(poses) - 2)) + .01:
        bad.append("%s: il giro non si chiude" % name)
    worst = ("", 0., 0.)
    for k, bone in enumerate(m.names):
        one = np.array([p.get(bone, (np.eye(3), 0))[0] for p in poses])
        gone = np.degrees(np.arccos(np.clip((np.einsum("nij,nij->n", one[1:], one[:-1]) - 1) / 2, -1, 1)))
        gone = gone * (SNAP / WHIP if bone.startswith("flap") else 1.)
        if gone.max() > worst[1]:
            worst = bone, gone.max(), gone.argmax() / FPS
    if worst[1] > SNAP:
        bad.append("%s: %s gira di %.0f gradi in un fotogramma (secondo %.2f)" % (name, *worst))
    if pose == "up":
        bad += arms(name, m, poses)
    return ["  %-7s %.1f secondi, al più %.0f gradi a fotogramma (%s)" % (name, (len(poses) - 1) / FPS, worst[1], worst[0])], bad


def arms(name, m, poses):
    """Le braccia restano attaccate alla spalla: vedi SCREW, WRIST e FLICK."""
    bad = []
    for q in "LR":
        arm, fore, hand = (m.index(n + q) for n in ("arm", "fore", "hand"))
        upper, lower = (unit(m.rest[b] - m.rest[a]) for a, b in ((arm, fore), (fore, hand)))
        turned = [m.globals_of(p)[0] for p in poses]
        chest = m.index("chest")
        for what, most, a, b, axis in (("la spalla", SCREW, chest, arm, upper), ("il polso", WRIST, fore, hand, lower)):
            much = np.abs([twist(r[a].T @ r[b], axis) for r in turned])
            if much.max() > most:
                bad.append("%s, secondo %.2f: %s %s si avvita di %.0f gradi" % (name, much.argmax() / FPS, what, q, much.max()))
        for k in (arm, fore):
            one = np.array([r[chest].T @ r[k] for r in turned])
            gone = np.degrees(np.arccos(np.clip((np.einsum("nij,nij->n", one[1:], one[:-1]) - 1) / 2, -1, 1)))
            if len(gone) and gone.max() > FLICK:
                bad.append("%s, secondo %.2f: %s scatta di %.0f gradi in un fotogramma" % (name, gone.argmax() / FPS, m.names[k], gone.max()))
    return bad


def jobs(pose):
    return [*TRIALS[pose], *CLIPS[pose]]
