"""Chi nuota nell'aria come un anfibio nell'acqua (gli axolotl dallo stadio 2): non tocca mai terra. Un'onda gli scende dalla
testa alla punta della coda e lo spinge; le zampe remano una dopo l'altra, dalla prima all'ultima, come quelle di un
millepiedi, e quando va veloce si chiudono contro la pancia; le branchie si aprono e si richiudono di scatto, come fanno
davvero gli axolotl per far girare l'acqua. Quando attacca non morde e basta: risucchia, oppure frusta con la coda.

Una ricetta dice con uno Swimmer quali ossa sono schiena, zampe e branchie; Branchiolo e Eternotl hanno la stessa acqua
attorno ma non lo stesso carattere: il primo e' un cucciolo che sguazza, il secondo si muove piano, come un serpente."""

import numpy as np

from rig_moods import FLINCH, JOY, TRIUMPH, jump, jumps, shiver, start
from rig_moves import RATE, keys
from rig_ram import shake

TAU = 2 * np.pi


class Swimmer:
    """spine = [(osso, gradi dell'onda, ritardo in giri)] dal petto alla punta della coda; tail = [(osso, caricata, frustata,
    a terra)] in gradi; legs = [(zampa, quanto rema)] dalla prima all'ultima; gills = [(osso, gradi aperta, ritardo)];
    limbs = {zampa: come si piega a terra (coscia, gamba, piede)}; hover = quanto sta alto, down = di quanto scende a terra;
    calm = quanto e' lento (1 = cucciolo)."""

    def __init__(self, spine, tail, legs, gills, limbs, hover, down, calm=1.0, size=1.0, lids=("lid_near", "lid_far")):
        self.spine, self.tail, self.legs, self.gills, self.limbs = spine, tail, legs, gills, limbs
        self.hover, self.down, self.calm, self.size, self.lids = hover, down, calm, size, lids


def act(w, s, beats=None, x=0.0, y=0.0, turn=0.0, wave=1.0, waves=None, row=1.0, rows=None, fold=0.0, spread=0.0, gill=0.0, whip=0.0, bend=0.0, head=0.0, reach=0.0, gulp=0.0, lid=0.0, alive=1.0, loop=False):
    """wave = quanto e' grande l'onda e waves quante ne passano; row = quanto remano le zampe e rows quanti colpi; fold = zampe chiuse
    indietro (gradi), spread = zampe aperte a ventaglio (gradi); gill = branchie aperte (1) o schiacciate indietro (-1);
    whip = la coda, da caricata (-1) a frustata in avanti (1); bend = la schiena ad arco (gradi per osso, + = a gobba);
    gulp = la testa che si gonfia (+) o si stringe (-); alive = 1 vivo, 0 a terra senza forze."""
    n = int(round(s * RATE)) + 1
    k = lambda p: keys(s, p)[:n] if isinstance(p, (list, tuple)) else np.full(n, float(p)) if np.isscalar(p) else np.asarray(p, float)
    u, at = np.linspace(0, 1, n), np.arange(n) / RATE
    late = lambda v, t: np.interp((at - t) % s if loop else at - t, at, v)
    live = k(alive)
    waves = max(round(s * 0.75 / w.calm), 1) if waves is None else waves
    rows = max(round(s * 0.9 / w.calm), 1) if rows is None else rows
    big, stroke, shut, fan, open_, tail, arch = k(wave) * live, k(row) * live, k(fold), k(spread), k(gill), k(whip), k(bend)
    t = {"body.x": w.size * k(x), "body.y": w.size * k(y) + w.hover * live - w.down * (1 - live), "body.giro": k(turn)}
    # L'onda alza e abbassa anche il corpo, in ritardo sul petto.
    t["body.y"] = t["body.y"] + 1.6 * big * np.sin(TAU * (waves * u - 0.1))
    fell = 1 - live
    for i, (bone, degrees, after) in enumerate(w.spine):
        # La coda arriva dopo: quando il corpo gira, lei ci mette un po'.
        behind = 0.3 * (late(t["body.giro"], 0.05 * (i + 1)) - t["body.giro"])
        t[f"{bone}.giro"] = big * degrees * np.sin(TAU * (waves * u - after)) + behind + (arch if i % 2 == 0 else 0.6 * arch) * (-1 if bone.startswith(("tail", "hips")) else 1)
    for i, (bone, cock, strike, flat) in enumerate(w.tail):
        v = late(tail, 0.018 * i)
        t[f"{bone}.giro"] = t.get(f"{bone}.giro", 0.0) + np.where(v > 0, v * strike, -v * cock) + flat * fell
    many = len(w.legs)
    for i, (leg, much) in enumerate(w.legs):
        phase = TAU * (rows * u - 0.17 * i)
        place = 1 - 2 * i / max(many - 1, 1)      # 1 = la prima davanti, -1 = l'ultima
        down = w.limbs[leg]
        pull = np.sin(phase)
        t[f"{leg}1.giro"] = stroke * much * pull + shut * (0.55 + 0.45 * (1 - i / many)) - fan * place + down[0] * fell
        t[f"{leg}2.giro"] = stroke * much * 0.8 * np.sin(phase - 1.0) + 0.45 * shut - 0.3 * fan * place + down[1] * fell
        t[f"{leg}3.giro"] = stroke * much * 1.1 * np.sin(phase - 1.9) + 0.5 * shut + 0.3 * fan + down[2] * fell
    # Le branchie: un'onda leggera sempre, e ogni tanto (chi lo dice e' gill) uno scatto.
    for i, (bone, wide, after) in enumerate(w.gills):
        v = late(open_, 0.012 * i)
        t[f"{bone}.giro"] = wide * v + (0.16 * wide + 1.6 * np.sign(wide)) * live * np.sin(TAU * (max(waves, 1) * u - after)) - 0.7 * wide * fell
        t[f"{bone}.lungo"] = 0.07 * v + 0.025 * live * np.sin(TAU * (max(waves, 1) * u - after - 0.2)) - 0.08 * fell
    t["head.giro"], t["head.x"], t["head.lungo"], t["head.largo"] = k(head), w.size * k(reach), k(gulp), 1.2 * k(gulp)
    for bone in w.lids:
        t[f"{bone}.lungo"] = k(lid)
    clip = {"seconds": s, "loop": loop, "tracks": t}
    if beats is not None:
        clip["beats"] = beats
    return clip


# Lo scatto delle branchie: si aprono, si chiudono, si aprono ancora.
def flick(at, much=1.0):
    return [(at, 0), (at + 0.07, -0.7 * much), (at + 0.17, much), (at + 0.3, -0.35 * much), (at + 0.5, 0)]


def ancient(w):
    """Eternotl, il bambino che non e' mai cresciuto: non sguazza e non saltella. Quasi fermo, col ghigno, si muove a spire;
    a parlare e' la coda, che si arrotola prima di ogni cosa e si srotola quando la fa."""
    made = {}
    s = 4.8
    # Fermo: scende e risale lentissimo, la testa si inclina di lato come chi ascolta, resta li', e torna di scatto.
    made["fermo"] = act(w, s, x=[(0, 0), (1.6, 3), (3.4, -3), (s, 0)], y=[(0, 0), (1.3, -4), (3.2, 5), (s, 0)], turn=[(0, 0), (1.2, 2), (2.0, -3), (3.3, -3), (s, 0)], bend=[(0, 0), (1.4, 1.5), (3.2, -1.5), (s, 0)], waves=1, rows=3, row=0.75, wave=1.0, gill=[(0, 0), (1.0, 0.35), *flick(2.05, 1.1), (3.2, 0.3), (s, 0)],
                        head=[(0, 0), (1.5, 1), (2.0, 9), (3.1, 10), (3.25, -3), (3.6, 0), (s, 0)], whip=[(0, 0), (1.6, -0.25), (3.1, 0.2), (s, 0)], lid=[(0, 0), (3.6, 0), (3.72, 1), (3.86, 1), (4.05, 0), (s, 0)], loop=True)
    # Il soffio: la coda si alza dietro come un'onda e gli si rovescia davanti; lui resta dritto e apre la corona.
    made["soffia"] = act(w, 1.15, (0.24, 0.34, 0.5, 0.95), x=[(0, 0), (0.24, -6), (0.36, 3), (0.62, 3), (0.95, 0), (1.15, 0)], y=[(0, 0), (0.22, 9), (0.36, 1), (0.62, 4), (1.15, 0)], turn=[(0, 0), (0.22, -24), (0.27, -24), (0.36, -2), (0.62, -5), (0.95, 0), (1.15, 0)], bend=[(0, 0), (0.24, -4), (0.36, 4), (0.7, 0), (1.15, 0)], whip=[(0, 0), (0.22, -0.9), (0.26, -0.9), (0.36, 1), (0.5, 0.85), (0.64, 0.9), (0.9, 0.1), (1.15, 0)], wave=0.3, gill=[(0, 0), (0.24, 1.1), (0.34, 1.3), (0.62, 1.0), (0.95, 0), (1.15, 0)],
                         row=[(0, 0.8), (0.3, 0.2), (0.7, 0.2), (1.15, 0.8)], spread=[(0, 0), (0.24, 20), (0.38, 8), (0.62, 10), (1.0, 0), (1.15, 0)], head=[(0, 0), (0.24, 12), (0.36, -5), (0.62, -2), (1.0, 0), (1.15, 0)], lid=[(0, 0), (0.24, 0), (0.36, 0.5), (0.6, 0.5), (0.8, 0), (1.15, 0)])
    # Posa: passa sopra il punto strisciando nell'aria, le otto zampe lo toccano una dopo l'altra.
    made["posa"] = act(w, 1.15, (0.24, 0.34, 0.5, 0.95), x=[(0, 0), (0.24, -10), (0.36, -4), (0.66, 9), (0.95, 1), (1.15, 0)], y=[(0, 0), (0.24, 3), (0.36, -10), (0.66, -11), (0.95, 2), (1.15, 0)], turn=[(0, 0), (0.24, 6), (0.36, 3), (0.66, -4), (0.95, 0), (1.15, 0)], waves=1, wave=[(0, 0.8), (0.3, 1.8), (0.66, 1.8), (1.15, 0.8)], rows=2, row=[(0, 0.8), (0.3, 1.9), (0.68, 1.9), (1.15, 0.8)], gill=[(0, 0), (0.3, -0.6), (0.66, -0.4), (0.9, 0.4), (1.15, 0)], head=[(0, 0), (0.24, 5), (0.4, 11), (0.66, 2), (0.95, 0), (1.15, 0)], lid=[(0, 0), (0.3, 0.4), (0.66, 0.4), (0.85, 0), (1.15, 0)])
    # Chiama: sale dritto come un cobra, la coda fa da piedistallo, e resta li' a ghignare mentre la corona trema.
    made["chiama"] = act(w, 1.3, (0.28, 0.86, 1.1), x=[(0, 0), (0.28, -12), (0.86, -12), (1.1, 0), (1.3, 0)], y=[(0, 0), (0.1, -4), (0.28, 6), (0.86, 9), (1.1, -2), (1.3, 0)], turn=[(0, 0), (0.1, 4), (0.28, -50), (0.57, -54), (0.86, -50), (1.1, 2), (1.3, 0)], bend=[(0, 0), (0.28, 3), (0.86, 3), (1.1, 0), (1.3, 0)], whip=[(0, 0), (0.28, 0.5), (0.86, 0.55), (1.1, -0.2), (1.3, 0)], wave=0.35, waves=1, gill=[(0, 0), (0.12, -0.6), (0.3, 1.2), *[(0.36 + 0.035 * i, 1.25 if i % 2 else 1.0) for i in range(14)], (1.06, 0), (1.3, 0)],
                         fold=[(0, 0), (0.28, 12), (0.86, 12), (1.1, 0), (1.3, 0)], row=1.0, rows=2, head=[(0, 0), (0.28, 38), (0.57, 40), (0.86, 38), (1.1, 0), (1.3, 0)])
    # Incita: la coda si avvolge, si srotola con uno schiocco verso il cielo, e lui le fa un inchino.
    made["incita"] = act(w, 1.5, (0.2, 0.55), y=[(0, 0), (0.2, -5), (0.55, -7), (0.7, 6), (1.1, 3), (1.5, 0)], turn=[(0, 0), (0.2, -8), (0.55, -10), (0.7, 12), (1.0, 9), (1.3, 0), (1.5, 0)], whip=[(0, 0), (0.2, 0.75), (0.55, 0.85), (0.68, -1.1), (0.8, -0.8), (0.95, -1), (1.25, -0.1), (1.5, 0)], bend=[(0, 0), (0.55, 3), (0.7, -3), (1.1, 0), (1.5, 0)], wave=0.35, gill=[(0, 0), (0.2, -0.8), (0.55, -0.9), (0.7, 1.3), (0.9, 0.9), (1.1, 1.1), (1.4, 0), (1.5, 0)], head=[(0, 0), (0.2, -4), (0.55, -5), (0.72, 13), (1.0, 11), (1.3, 0), (1.5, 0)], spread=[(0, 0), (0.55, 0), (0.7, 18), (1.1, 12), (1.4, 0), (1.5, 0)], lid=[(0, 0), (0.6, 0), (0.75, 1), (1.05, 1), (1.2, 0), (1.5, 0)])
    # Colpito: il colpo gli passa attraverso come in un'onda, dal muso alla coda; la testa torna subito a guardare.
    made["colpito"] = act(w, 0.7, x=[(0, 0), (0.1, -11), (0.3, -7), (0.7, 0)], y=[(0, 0), (0.12, -5), (0.4, 1), (0.7, 0)], turn=[(0, 0), (0.09, 10), (0.24, -7), (0.44, 2), (0.7, 0)], waves=1, wave=[(0, 1), (0.08, 3.2), (0.4, 1.6), (0.7, 1)], gill=[(0, 0), (0.07, -1.2), (0.3, -0.5), (0.5, 0.5), (0.7, 0)], head=[(0, 0), (0.06, -15), (0.2, 11), (0.34, 0), (0.7, 0)], fold=[(0, 0), (0.1, 22), (0.4, 0), (0.7, 0)], lid=[(0, 0), (0.05, 1), (0.14, 1), (0.24, 0), (0.7, 0)])
    # Schiva: si ritrae a molla sulla coda, come una serpe.
    made["schiva"] = act(w, 0.55, (0.13, 0.36), x=[(0, 0), (0.12, -7), (0.34, 2), (0.55, 0)], y=[(0, 0), (0.13, -7), (0.34, 1), (0.55, 0)], turn=[(0, 0), (0.13, -9), (0.34, 3), (0.55, 0)], bend=[(0, 0), (0.13, 9), (0.34, -2), (0.55, 0)], whip=[(0, 0), (0.14, 0.9), (0.36, -0.2), (0.55, 0)], wave=0.4, fold=[(0, 0), (0.13, 24), (0.36, 0), (0.55, 0)], gill=[(0, 0), (0.12, -1), (0.36, 0.3), (0.55, 0)], head=[(0, 0), (0.13, 3), (0.55, 0)])
    # Pronto: tutto avvolto sulla coda, immobile, solo le branchie contano il tempo.
    made["pronto"] = act(w, 2.0, x=-6.0, y=[(0, -6), (1.0, -7), (2.0, -6)], turn=[(0, -6), (1.0, -7), (2.0, -6)], bend=4.0, wave=0.25, waves=1, row=0.6, rows=2, whip=[(0, -0.85), (1.0, -1), (2.0, -0.85)], gill=[(0, 0.4), (0.25, 1.1), (0.5, 0.4), (0.75, 1.1), (1.0, 0.4), (1.25, 1.1), (1.5, 0.4), (1.75, 1.1), (2.0, 0.4)], head=6.0, reach=2.0, lid=0.2, loop=True)
    # Contento: la coda schiocca una volta (due se trionfa), lui dondola il capo.
    for name, s, hop in (("esulta", JOY, jump), ("trionfa", TRIUMPH, jumps)):
        made[name] = act(w, s, y=hop(-3, 5, -2), turn=hop(-6, 9, -4), whip=hop(0.7, -1.0, 0.3), gill=hop(-0.6, 1.2, 0), head=hop(-5, 14, -4), wave=0.4, waves=1, spread=hop(0, 12, 0), row=0.6)
    return made


def clips(w):
    """I 21 movimenti. c = quanto e' calmo: chi e' calmo si muove piu' piano, meno su e giu', e usa la coda."""
    c = w.calm
    old = c > 1.2
    made = {}
    s = round(3.2 * c, 2)
    made["fermo"] = act(w, s, x=[(0, 0), (0.3 * s, 2), (0.7 * s, -2), (s, 0)], y=[(0, 0), (0.25 * s, 4), (0.5 * s, 0), (0.75 * s, 4), (s, 0)], turn=[(0, 0), (0.2 * s, -2.5), (0.5 * s, 1.5), (0.8 * s, -2), (s, 0)], waves=2, rows=2, row=0.8, wave=0.8,
                        gill=[(0, 0), *flick(0.42 * s), *flick(0.72 * s, 0.7), (s, 0)], head=[(0, 0), (0.38 * s, 0), (0.45 * s, -5), (0.62 * s, -4), (0.7 * s, 3), (0.88 * s, 2), (s, 0)], lid=[(0, 0), (0.2 * s, 0), (0.2 * s + 0.07, 1), (0.2 * s + 0.13, 1), (0.2 * s + 0.24, 0), (0.75 * s, 0), (0.75 * s + 0.07, 1), (0.75 * s + 0.12, 1), (0.75 * s + 0.22, 0), (s, 0)], loop=True)
    # Va: si stende, l'onda cresce, le zampe remano.
    s = round(1.2 * c, 2)
    made["cammina"] = act(w, s, x=2.0, y=[(0, 0), (0.25 * s, 3), (0.75 * s, -3), (s, 0)], turn=[(0, 5), (0.5 * s, 8), (s, 5)], waves=1, rows=2, wave=1.5, row=1.1, fold=14.0, gill=-0.4, head=[(0, -5), (0.25 * s, -8), (0.75 * s, -2), (s, -5)], reach=2.0, loop=True)
    # Veloce: zampe chiuse contro la pancia, solo la coda spinge.
    for name, s, much, lean in (("corre", round(0.8 * c, 2), 1.9, 9.0), ("galoppa", round(0.6 * c, 2), 2.0, 12.0)):
        made[name] = act(w, s, x=4.0, y=[(0, 0), (0.25 * s, 3), (0.75 * s, -3), (s, 0)], turn=[(0, lean - 2), (0.3 * s, lean + 3), (0.8 * s, lean - 5), (s, lean - 2)], waves=1, rows=1, wave=much, row=0.25, fold=50.0, gill=-1.0, head=[(0, -lean * 0.7), (0.3 * s, -lean - 3), (0.8 * s, -2), (s, -lean * 0.7)], reach=5.0, lid=0.2, loop=True)
    made["cammina"]["stride"], made["corre"]["stride"], made["galoppa"]["stride"] = 70.0, 220.0, 420.0
    if old:
        # La frusta: si avvolge tutto sulla coda, resta immobile, poi la coda passa sopra la testa e lui le va dietro.
        made["morde"] = act(w, 1.15, (0.34, 0.46, 0.74, 1.04, 0.10, 0.22), x=[(0, 0), (0.3, -14), (0.36, -14), (0.46, 16), (0.72, 11), (1.0, -1), (1.15, 0)], y=[(0, 0), (0.3, -6), (0.46, 8), (0.6, 3), (1.0, 0), (1.15, 0)], turn=[(0, 0), (0.3, -13), (0.36, -13), (0.46, 15), (0.58, 11), (0.74, 7), (1.0, -3), (1.15, 0)],
                            whip=[(0, 0), (0.28, -1), (0.35, -1.05), (0.45, 1), (0.53, 0.8), (0.62, 0.95), (0.8, 0.3), (1.0, -0.1), (1.15, 0)], wave=[(0, 0.8), (0.3, 0.1), (0.5, 0.2), (0.9, 0.8), (1.15, 0.8)], row=[(0, 0.8), (0.3, 0.2), (0.6, 0.2), (1.0, 0.8), (1.15, 0.8)], spread=[(0, 0), (0.3, 16), (0.37, 16), (0.47, -4), (0.7, 6), (1.15, 0)], fold=[(0, 0), (0.36, 0), (0.46, 40), (0.7, 24), (1.0, 0), (1.15, 0)],
                            gill=[(0, 0), (0.3, 1), (0.36, 1), (0.46, -1), (0.6, 0.5), (0.8, 0), (1.15, 0)], head=[(0, 0), (0.3, 9), (0.46, -10), (0.7, -5), (1.0, 2), (1.15, 0)], reach=[(0, 0), (0.3, -4), (0.46, 7), (0.7, 4), (1.0, 0), (1.15, 0)], lid=[(0, 0), (0.2, 0.4), (0.36, 0.5), (0.46, 0), (1.15, 0)])
    else:
        # Il risucchio: si avvicina piano, apre le branchie, e in un attimo aspira; poi ingoia due volte.
        made["morde"] = act(w, 1.15, (0.34, 0.46, 0.74, 1.04, 0.10, 0.22), x=[(0, 0), (0.24, -9), (0.35, -12), (0.46, 21), (0.56, 15), (0.74, 11), (1.0, -2), (1.15, 0)], y=[(0, 0), (0.3, 5), (0.46, -2), (0.7, 1), (1.0, 2), (1.15, 0)], turn=[(0, 0), (0.3, -9), (0.36, -10), (0.46, 12), (0.6, 4), (0.8, -3), (1.15, 0)], bend=[(0, 0), (0.33, 5), (0.46, -4), (0.7, 0), (1.15, 0)],
                            gill=[(0, 0), (0.3, 0.8), (0.4, 1.3), (0.48, -1), (0.6, 0.6), (0.68, -0.4), (0.78, 0.4), (1.0, 0), (1.15, 0)], gulp=[(0, 0), (0.32, -0.03), (0.42, 0.09), (0.49, -0.05), (0.57, 0.07), (0.64, -0.03), (0.72, 0.05), (0.8, -0.02), (0.92, 0), (1.15, 0)], head=[(0, 0), (0.3, 7), (0.45, -11), (0.57, -2), (0.64, 5), (0.74, -3), (1.0, 0), (1.15, 0)], reach=[(0, 0), (0.3, -5), (0.45, 9), (0.55, 4), (0.8, 1), (1.15, 0)],
                            wave=[(0, 0.8), (0.3, 0.4), (0.46, 1.8), (0.8, 0.8), (1.15, 0.8)], fold=[(0, 0), (0.34, 0), (0.45, 48), (0.7, 18), (1.0, 0), (1.15, 0)], whip=[(0, 0), (0.33, 0.35), (0.46, -0.6), (0.7, 0.1), (1.15, 0)], lid=[(0, 0), (0.24, 0.25), (0.4, 0), (0.48, 1), (0.66, 1), (0.8, 0), (1.15, 0)])
    # Il tuffo: sale, si arrotola in avanti, scende di testa come un delfino e risale con un colpo di coda.
    made["piomba"] = act(w, 1.4, (0.3, 0.68, 0.88, 1.18), x=[(0, 0), (0.28, -8), (0.5, 2), (0.68, 9), (0.9, 5), (1.18, -3), (1.4, 0)], y=[(0, 0), (0.2, -7), (0.38, 8), (0.55, 12), (0.68, 2), (0.88, 2), (1.05, 12), (1.4, 0)], turn=[(0, 0), (0.28, -20), (0.42, -10), (0.58, 26), (0.68, 33), (0.86, 18), (1.04, -16), (1.22, 3), (1.4, 0)], bend=[(0, 0), (0.28, -5), (0.5, 7), (0.68, 3), (0.9, -5), (1.1, 0), (1.4, 0)],
                         wave=[(0, 0.8), (0.3, 1.2), (0.68, 0.4), (0.95, 1.8), (1.4, 0.8)], row=[(0, 0.8), (0.3, 0.2), (0.9, 0.3), (1.4, 0.8)], fold=[(0, 0), (0.28, 10), (0.5, 55), (0.68, 40), (0.95, 20), (1.2, 0), (1.4, 0)], gill=[(0, 0), (0.28, 0.6), (0.5, -1), (0.67, -1), (0.76, 1), (1.0, 0.3), (1.4, 0)], whip=[(0, 0), (0.28, 0.2), (0.55, -0.6), (0.7, 0.75 if old else 0.45), (0.9, 0.2), (1.05, -0.5), (1.4, 0)], head=[(0, 0), (0.3, 8), (0.6, -8), (0.7, -14), (0.9, -4), (1.1, 6), (1.4, 0)], lid=[(0, 0), (0.6, 0.2), (0.68, 0.8), (0.8, 0.3), (1.0, 0), (1.4, 0)])
    # Il soffio: tutte le branchie si chiudono, poi si spalancano insieme e l'acqua parte.
    made["soffia"] = act(w, 1.15, (0.24, 0.34, 0.5, 0.95), x=[(0, 0), (0.22, -9), (0.35, 6), (0.6, -4), (0.95, 0), (1.15, 0)], y=[(0, 0), (0.22, 4), (0.4, 0), (0.6, 3), (1.15, 0)], turn=[(0, 0), (0.22, -11), (0.35, 8), (0.62, 3), (0.95, 0), (1.15, 0)], bend=[(0, 0), (0.22, 5), (0.35, -4), (0.62, -2), (1.0, 0), (1.15, 0)], gill=[(0, 0), (0.2, -1.1), (0.27, -1.1), (0.36, 1.4), *[(0.42 + 0.05 * i, 1.0 + (0.3 if i % 2 else -0.2)) for i in range(5)], (0.9, 0), (1.15, 0)],
                         gulp=[(0, 0), (0.22, 0.07), (0.28, 0.08), (0.36, -0.05), (0.62, -0.03), (0.85, 0), (1.15, 0)], head=[(0, 0), (0.22, 9), (0.35, -9), (0.62, -7), (0.95, 0), (1.15, 0)], reach=[(0, 0), (0.22, -4), (0.35, 7), (0.62, 3), (1.0, 0), (1.15, 0)], spread=[(0, 0), (0.24, 6), (0.36, 20), (0.62, 14), (1.0, 0), (1.15, 0)], row=[(0, 0.8), (0.3, 0.2), (0.7, 0.3), (1.15, 0.8)], whip=[(0, 0), (0.24, -0.3), (0.38, 0.35), (0.62, 0.15), (1.15, 0)], lid=[(0, 0), (0.14, 0.8), (0.28, 0.8), (0.35, 0), (1.15, 0)])
    # Posa: scende girandosi col muso in giu' e lascia qualcosa sotto di se'.
    made["posa"] = act(w, 1.15, (0.24, 0.34, 0.5, 0.95), x=[(0, 0), (0.22, -4), (0.36, 5), (0.64, 5), (0.95, 0), (1.15, 0)], y=[(0, 0), (0.18, 8), (0.36, -9), (0.64, -8), (0.92, 4), (1.15, 0)], turn=[(0, 0), (0.18, -9), (0.36, 13), (0.64, 11), (0.92, -4), (1.15, 0)], bend=[(0, 0), (0.36, 5), (0.64, 4), (1.0, 0), (1.15, 0)], row=[(0, 0.8), (0.34, 1.6), (0.66, 1.6), (1.15, 0.8)], rows=3, spread=[(0, 0), (0.34, 10), (0.66, 10), (1.0, 0), (1.15, 0)], gill=[(0, 0), (0.2, -0.5), (0.36, 0.9), (0.6, 0.5), (1.0, 0), (1.15, 0)],
                       head=[(0, 0), (0.18, -5), (0.36, 7), (0.45, 2), (0.54, 8), (0.64, 3), (0.95, 0), (1.15, 0)], whip=[(0, 0), (0.2, 0.2), (0.38, -0.35), (0.64, -0.2), (1.15, 0)], lid=[(0, 0), (0.3, 0), (0.38, 0.5), (0.62, 0.5), (0.8, 0), (1.15, 0)])
    # Chiama: si drizza in piedi nell'acqua, apre la corona di branchie e tutte le zampe.
    tall = -40.0 if old else -34.0
    made["chiama"] = act(w, 1.3, (0.28, 0.86, 1.1), x=[(0, 0), (0.12, 4), (0.28, -4), (0.86, -4), (1.1, 1), (1.3, 0)], y=[(0, 0), (0.12, -8), (0.28, 10), (0.57, 13), (0.86, 10), (1.08, -3), (1.3, 0)], turn=[(0, 0), (0.12, 9), (0.28, tall), (0.57, tall - 3), (0.86, tall), (1.08, 5), (1.3, 0)], bend=[(0, 0), (0.12, 4), (0.3, -4), (0.86, -4), (1.1, 0), (1.3, 0)], gill=[(0, 0), (0.12, -1), (0.28, 1.4), *[(0.36 + 0.07 * i, 1.35 if i % 2 else 0.95) for i in range(7)], (1.06, -0.4), (1.3, 0)],
                         spread=[(0, 0), (0.12, -8), (0.3, 24), (0.86, 22), (1.08, -4), (1.3, 0)], row=[(0, 0.8), (0.3, 0.6), (0.86, 0.6), (1.3, 0.8)], rows=3, head=[(0, 0), (0.12, 6), (0.3, 4), (0.86, 5), (1.1, -2), (1.3, 0)], whip=[(0, 0), (0.12, 0.2), (0.3, -0.45), (0.57, -0.2), (0.86, -0.45), (1.1, 0.15), (1.3, 0)], lid=[(0, 0), (0.12, 0.6), (0.26, 0), (0.4, 0), (0.46, 0.8), (0.8, 0.8), (0.92, 0), (1.3, 0)])
    # Incita: una giravolta su se' stesso a onda, poi scatta su con tutte le zampe aperte.
    made["incita"] = act(w, 1.5, (0.2, 0.55), y=[(0, 0), (0.2, -8), (0.55, -9), (0.7, 15), (0.88, 4), (1.02, 10), (1.28, 0), (1.5, 0)], turn=[(0, 0), (0.2, 11), (0.55, 13), (0.7, -22), (0.88, 6), (1.02, -12), (1.28, 1), (1.5, 0)], bend=[(0, 0), (0.2, 6), (0.55, 7), (0.7, -5), (0.9, 2), (1.05, -3), (1.3, 0), (1.5, 0)], gill=[(0, 0), (0.2, -0.9), (0.55, -1), (0.69, 1.3), (0.84, 0.2), (1.0, 1.2), (1.25, 0), (1.5, 0)], fold=[(0, 0), (0.2, 30), (0.55, 34), (0.68, 0), (1.5, 0)],
                         spread=[(0, 0), (0.55, 0), (0.7, 26), (0.88, 6), (1.02, 20), (1.3, 0), (1.5, 0)], wave=[(0, 0.8), (0.2, 0.3), (0.55, 0.3), (0.75, 1.5), (1.1, 1.5), (1.5, 0.8)], waves=2, head=[(0, 0), (0.2, 7), (0.55, 9), (0.7, -8), (0.88, 4), (1.02, -6), (1.3, 0), (1.5, 0)], whip=[(0, 0), (0.2, 0.3), (0.55, 0.35), (0.72, -0.6), (0.9, 0.2), (1.05, -0.4), (1.3, 0), (1.5, 0)], lid=[(0, 0), (0.16, 0.9), (0.55, 0.9), (0.65, 0), (1.5, 0)])
    # Colpito: si chiude a riccio e l'acqua lo riporta su.
    made["colpito"] = act(w, 0.7, x=[(0, 0), (0.07, -14), (0.24, -10), (0.5, 1), (0.7, 0)], y=[(0, 0), (0.08, 6), (0.24, -7), (0.48, 3), (0.7, 0)], turn=[(0, 0), (0.07, -22), (0.24, 9), (0.42, -4), (0.7, 0)], bend=[(0, 0), (0.09, 8), (0.28, 5), (0.5, -2), (0.7, 0)], gill=[(0, 0), (0.06, -1.3), (0.22, -1), (0.36, 0.7), (0.52, 0), (0.7, 0)], fold=[(0, 0), (0.09, 44), (0.28, 26), (0.5, 0), (0.7, 0)], whip=[(0, 0), (0.1, 0.4), (0.3, -0.25), (0.7, 0)], head=[(0, 0), (0.06, 12), (0.22, -6), (0.4, 3), (0.7, 0)], gulp=[(0, 0), (0.06, -0.05), (0.2, 0.03), (0.4, 0), (0.7, 0)], wave=[(0, 0.8), (0.1, 0.2), (0.4, 1.4), (0.7, 0.8)], lid=[(0, 0), (0.05, 1), (0.32, 1), (0.44, 0), (0.7, 0)])
    # Schiva: un colpo di coda e sguscia via all'indietro.
    made["schiva"] = act(w, 0.55, (0.13, 0.36), y=[(0, 0), (0.05, -4), (0.15, 11), (0.32, 2), (0.55, 0)], turn=[(0, 0), (0.06, 6), (0.15, -24), (0.32, 6), (0.55, 0)], bend=[(0, 0), (0.06, -5), (0.15, 6), (0.34, 0), (0.55, 0)], fold=[(0, 0), (0.08, 0), (0.16, 42), (0.36, 0), (0.55, 0)], gill=[(0, 0), (0.12, -1.1), (0.3, 0.4), (0.55, 0)], whip=[(0, 0), (0.06, 0.45), (0.17, -0.7), (0.36, 0.1), (0.55, 0)], head=[(0, 0), (0.14, 12), (0.34, -3), (0.55, 0)], lid=[(0, 0), (0.06, 0.4), (0.24, 0.2), (0.36, 0), (0.55, 0)])
    made["balza"] = act(w, 0.7, (0.42,), y=[(0, -6), (0.12, 10), (0.28, 7), (0.44, -8), (0.58, 3), (0.7, 0)], turn=[(0, 3), (0.12, -15), (0.3, 8), (0.44, 9), (0.58, -2), (0.7, 0)], bend=[(0, 0), (0.12, -4), (0.32, 5), (0.5, 0), (0.7, 0)], fold=[(0, 0), (0.14, 34), (0.4, 6), (0.7, 0)], gill=[(0, 0), (0.12, -0.8), (0.42, 0.8), (0.7, 0)], whip=[(0, 0.2), (0.12, -0.5), (0.32, 0.25), (0.7, 0)], head=[(0, 0), (0.12, -5), (0.42, 4), (0.7, 0)])
    # Cade: l'acqua smette di reggerlo. Le branchie si afflosciano, le zampe si aprono, la coda arriva a terra per ultima.
    made["cade"] = act(w, 1.0, (0.35,), x=[(0, 0), (0.08, -8), (0.35, -3), (1.0, -3)], y=[(0, 0), (0.09, 7), (0.36, 0), (0.44, 5), (0.56, 0), (1.0, 0)], turn=[(0, 0), (0.09, -16), (0.3, 6), (0.44, -2), (0.6, 0), (1.0, 0)], alive=[(0, 1), (0.1, 1), (0.37, 0), (1.0, 0)], gill=[(0, 0), (0.08, 0.9), (0.4, 0.25), (0.5, -0.2), (0.7, 0), (1.0, 0)], head=[(0, 0), (0.09, -8), (0.38, 6), (0.48, -4), (0.62, 3), (0.75, 2), (1.0, 2)], gulp=[(0, 0), (0.4, 0), (0.5, -0.025), (0.7, -0.015), (1.0, -0.015)], lid=[(0, 0), (0.05, 1), (0.16, 0.4), (0.4, 0.5), (0.64, 1), (1.0, 1)])
    end = {name: float(v[-1]) for name, v in made["cade"]["tracks"].items()}
    # Si rialza: le branchie danno due colpi, l'acqua torna, e lui si stacca da terra dalla testa alla coda.
    up = act(w, 1.1, (), y=[(0, 0), (0.5, 0), (0.7, 9), (0.88, -2), (1.1, 0)], turn=[(0, 0), (0.3, 0), (0.5, -13), (0.72, 5), (0.9, 0), (1.1, 0)], alive=[(0, 0), (0.2, 0), (0.56, 1), (1.1, 1)], gill=[(0, 0), (0.08, 0.5), (0.16, 0), (0.26, 0.9), (0.36, 0.1), (0.52, 1.2), (0.64, -0.4), (0.8, 0.5), (1.0, 0), (1.1, 0)], wave=[(0, 0), (0.3, 0.6), (0.6, 1.8), (1.1, 0.8)], waves=2, head=[(0, 2), (0.2, 2), (0.46, -9), (0.7, 5), (0.9, 0), (1.1, 0)], gulp=[(0, end["head.lungo"]), (0.3, 0), (1.1, 0)], lid=[(0, 1), (0.16, 1), (0.32, 0.4), (0.42, 0), (1.1, 0)])
    up["tracks"]["body.x"] = up["tracks"]["body.x"] + keys(1.1, [(0, end["body.x"]), (0.2, end["body.x"]), (0.6, 0), (1.1, 0)])
    made["si_rialza"] = up
    # Gli umori.
    s = 2.4
    made["stanco"] = act(w, s, y=[(0, -9), (0.6, -5), (1.0, -10), (1.2, -9), (1.8, -5), (2.2, -10), (s, -9)], turn=[(0, 6), (0.6, 3), (1.2, 6), (1.8, 3), (s, 6)], wave=0.45, waves=1, row=0.45, rows=1, gill=[(0, -0.7), (0.3, -0.1), (0.6, -0.7), (0.9, -0.1), (1.2, -0.7), (1.5, -0.1), (1.8, -0.7), (2.1, -0.1), (s, -0.7)], head=[(0, 6), (0.6, 4), (1.2, 7), (1.8, 4), (s, 6)], whip=-0.25, lid=[(0, 0.5), (0.9, 0.5), (1.05, 1), (1.3, 1), (1.45, 0.5), (s, 0.5)], loop=True)
    made["teme"] = act(w, 1.2, x=-9.0, y=-2.0, turn=-11.0, bend=6.0, fold=38.0, wave=0.25, row=0.2, waves=1, rows=2, gill=-1.1, head=9.0, reach=-4.0, whip=0.4, loop=True)
    for name, much, after in (("body.x", 0.9, 0.0), ("head.giro", 1.3, 0.2), ("body.giro", 0.7, 0.1)):
        made["teme"]["tracks"][name] = made["teme"]["tracks"][name] + shiver(1.2, much, 0.0, after)
    s = 1.6
    made["pronto"] = act(w, s, x=[(0, -3), (0.4 * s, 1), (0.6 * s, 1), (s, -3)], y=[(0, -5), (0.5 * s, -2), (s, -5)], turn=[(0, 7), (0.5 * s, 9), (s, 7)], bend=2.0, waves=1, rows=2, wave=1.0, row=1.1, gill=[(0, 0.7), (0.25 * s, 1.1), (0.5 * s, 0.7), (0.75 * s, 1.1), (s, 0.7)], head=-6.0, reach=3.0, whip=[(0, -0.6), (0.5 * s, -0.75), (s, -0.6)] if old else [(0, 0.1), (0.5 * s, -0.25), (s, 0.1)], lid=0.25, loop=True)
    def leap(s, hop, tilt):
        return act(w, s, y=hop(-6, 6, -5), turn=tilt, bend=hop(4, -5, 4), gill=hop(-0.8, 1.3, -0.4), fold=hop(24, 0, 14), spread=hop(0, 26, 0), whip=hop(0.25, -0.6, 0.2), head=hop(6, -8, 5), wave=1.2, waves=1, row=0.6, lid=hop(0.3, 1.0, 0.4))
    made["esulta"], made["trionfa"] = leap(JOY, jump, jump(6, -20, 6)), leap(TRIUMPH, jumps, jumps(6, -22, 7, 14, 4))
    if old:
        made.update(ancient(w))
    made["sussulta"] = act(w, FLINCH, x=start(-11, -7), y=[(0, 0), (0.08, 8), (0.24, -3), (FLINCH, 0)], turn=start(-19, -9), bend=start(6, 5), fold=start(40, 30), gill=start(-1.3, -0.9), whip=start(0.4, 0.3), head=start(10, 7), lid=[(0, 0), (0.05, 0.9), (0.13, 0.9), (0.2, 0), (FLINCH, 0)])
    return made
