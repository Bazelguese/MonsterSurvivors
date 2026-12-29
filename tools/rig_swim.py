"""Chi nuota nell'aria come un anfibio nell'acqua (gli axolotl dallo stadio 2): non tocca mai terra. Un'onda gli scende dalla
testa alla punta della coda e lo spinge; le zampe remano una dopo l'altra, dalla prima all'ultima, come quelle di un
millepiedi, e quando va veloce si chiudono contro la pancia; le branchie si aprono e si richiudono di scatto, come fanno
davvero gli axolotl per far girare l'acqua.

Una ricetta dice con uno Swimmer quali ossa sono schiena, zampe e branchie. L'acqua attorno e' la stessa, il carattere no, e
nessun gesto e' in comune: Branchiolo e' un cucciolo che sguazza (spanciate, capriole, si scrolla come un cane), Eternotl e'
una spira lunghissima che si carica piano e scatta (frusta, sonaglio, molla, anello)."""

import numpy as np

from rig_four import WHEN, curve
from rig_moves import RATE
from rig_moods import shiver

TAU = 2 * np.pi


class Swimmer:
    """spine = [(osso, gradi dell'onda, ritardo in giri)] dal petto alla punta della coda; tail = [(osso, srotolata, frustata,
    a terra)] in gradi; legs = [(zampa, quanto rema)] dalla prima all'ultima; gills = [(osso, gradi aperta, ritardo, a terra)];
    limbs = {zampa: come si piega a terra (coscia, gamba, piede)}; hover = quanto sta alto, down = di quanto scende a terra;
    middle = il mezzo attorno a cui gira tutto intero; ancient = il carattere (falso = cucciolo)."""

    def __init__(self, spine, tail, legs, gills, limbs, hover, down, pivot, middle, ancient=False, lids=("lid_near", "lid_far")):
        self.spine, self.tail, self.legs, self.gills, self.limbs = spine, tail, legs, gills, limbs
        self.hover, self.down, self.ancient, self.lids = hover, down, ancient, lids
        self.pivot, self.middle = np.array(pivot, float), np.array(middle, float)


def act(w, s, loop=False, beats=None, x=0.0, y=0.0, turn=0.0, spin=None, wave=1.0, waves=None, row=1.0, rows=None, fold=0.0, spread=0.0, gill=0.0, whip=0.0, bend=0.0, head=0.0, reach=0.0, gulp=0.0, lid=0.0, alive=1.0, lag=0.018, **bones):
    """Ogni canale e' una riga di momenti (come in rig_four). wave = quanto e' grande l'onda e waves quante ne passano; row = quanto
    remano le zampe e rows quanti colpi; fold = zampe chiuse indietro (gradi), spread = zampe aperte a ventaglio (gradi);
    gill = branchie aperte (1) o schiacciate indietro (-1); whip = la coda, da srotolata indietro (-1) a frustata in avanti (1),
    lag = di quanto ogni suo osso arriva dopo; bend = la schiena ad arco (gradi per osso, + = a gobba); spin = gira tutto intero
    attorno al suo mezzo; gulp = la testa che si gonfia (+) o si stringe (-); alive = 1 vivo, 0 a terra senza forze.
    bones = altre ossa per nome (fn1_giro, tail5_giro...), sommate a tutto il resto."""
    n = int(round(s * RATE)) + 1
    k = lambda how: curve(s, how, loop)[:n]
    u, at = np.linspace(0, 1, n), np.arange(n) / RATE
    late = lambda v, t: np.interp((at - t) % s if loop else at - t, at, v)
    live = k(alive)
    # Un gesto che finisce comincia e si chiude dalla posa di riposo: l'onda cresce e si spegne, non parte a meta'.
    calm = np.ones(n) if loop else np.clip(np.minimum(at / 0.14, (s - at) / 0.14), 0, 1)
    calm = calm * calm * (3 - 2 * calm)
    waves = max(round(s * 0.75), 1) if waves is None else waves
    rows = max(round(s * 0.9), 1) if rows is None else rows
    big, stroke = k(wave) * live * calm, k(row) * live * calm
    shut, fan, open_, tail, arch = k(fold), k(spread), k(gill), k(whip), k(bend)
    t = {"body.x": k(x).copy(), "body.y": k(y) + w.hover * live - w.down * (1 - live), "body.giro": k(turn).copy()}
    # L'onda alza e abbassa anche il corpo, in ritardo sul petto.
    t["body.y"] = t["body.y"] + 1.6 * big * np.sin(TAU * (waves * u - 0.1))
    fell = 1 - live
    for i, (bone, degrees, after) in enumerate(w.spine):
        # La coda arriva dopo: quando il corpo gira, lei ci mette un po'.
        behind = 0.3 * (late(t["body.giro"], 0.05 * (i + 1)) - t["body.giro"])
        t[f"{bone}.giro"] = big * degrees * np.sin(TAU * (waves * u - after)) + behind + (arch if i % 2 == 0 else 0.6 * arch) * (-1 if bone.startswith(("tail", "hips")) else 1)
    for i, (bone, cock, strike, flat) in enumerate(w.tail):
        v = late(tail, lag * i)
        t[f"{bone}.giro"] = t.get(f"{bone}.giro", 0.0) + np.where(v > 0, v * strike, -v * cock) + flat * fell
    many = len(w.legs)
    for i, (leg, much) in enumerate(w.legs):
        phase = TAU * (rows * u - 0.17 * i)
        down = w.limbs[leg]
        place = np.clip(-down[0] / 60.0, -1, 1)      # si apre dalla parte in cui si stende a terra: 1 = avanti, -1 = indietro
        pull = np.sin(phase)
        t[f"{leg}1.giro"] = stroke * much * pull + shut * (0.55 + 0.45 * (1 - i / many)) - fan * place + down[0] * fell
        t[f"{leg}2.giro"] = stroke * much * 0.8 * np.sin(phase - 1.0) + 0.45 * shut - 0.3 * fan * place + down[1] * fell
        t[f"{leg}3.giro"] = stroke * much * 1.1 * np.sin(phase - 1.9) + 0.5 * shut + 0.3 * fan + down[2] * fell
    # Le branchie: un'onda leggera sempre, e ogni tanto (chi lo dice e' gill) uno scatto. A terra si afflosciano.
    for i, (bone, wide, after, flat) in enumerate(w.gills):
        v = late(open_, 0.012 * i)
        t[f"{bone}.giro"] = wide * v + (0.16 * wide + 1.6 * np.sign(wide)) * live * calm * np.sin(TAU * (max(waves, 1) * u - after)) + flat * fell
        t[f"{bone}.lungo"] = 0.07 * v + 0.025 * live * calm * np.sin(TAU * (max(waves, 1) * u - after - 0.2)) - 0.06 * fell
    t["head.giro"], t["head.x"], t["head.lungo"], t["head.largo"] = k(head).copy(), k(reach), k(gulp), 1.2 * k(gulp)
    for bone in w.lids:
        t[f"{bone}.lungo"] = k(lid).copy()
    for name, how in bones.items():
        bone, channel = name.rsplit("_", 1)
        track = f"{bone}.{channel}"
        t[track] = np.asarray(t.get(track, np.zeros(n)), float) + k(how)
    if spin is not None:
        # Gira attorno al suo mezzo, non all'osso del bacino.
        g = k(spin)
        a = np.radians(g)
        dx, dy = w.middle[0] - w.pivot[0], w.pivot[1] - w.middle[1]
        t["body.giro"] = t["body.giro"] + g
        t["body.x"] = t["body.x"] - (dx - dx * np.cos(a) + dy * np.sin(a))
        t["body.y"] = t["body.y"] + (dy - dx * np.sin(a) - dy * np.cos(a))
    clip = {"seconds": s, "loop": loop, "tracks": t}
    if beats is not None:
        clip["beats"] = beats
    return clip


def book(w):
    """made, do(nome, ...): i gesti coi tempi fissi non dicono quanto durano."""
    made = {}

    def do(name, s=None, **how):
        beats = None
        if s is None:
            s, beats = WHEN[name]
        made[name] = act(w, s, beats=beats, **how)
        return made[name]
    return made, do


def paws(near, far=None):
    """Le due zampe davanti (gradi, + = indietro)."""
    return {"fn1_giro": near, "ff1_giro": near if far is None else far}


def up_from(w, fallen, s, **how):
    """Si rialza: comincia esattamente da come e' finita la caduta e arriva alla posa di riposo; how = come ci arriva."""
    clip = act(w, s, beats=(), **how)
    left = 1 - np.clip(np.arange(int(round(s * RATE)) + 1) / RATE / (0.62 * s), 0, 1)
    ease = left * left * (3 - 2 * left)
    for name, values in fallen["tracks"].items():
        mine = np.asarray(clip["tracks"].get(name, np.zeros(len(ease))), float)
        clip["tracks"][name] = mine + (float(values[-1]) - mine[0]) * ease
    return clip


def shaken(clip, *much, pace=9.0):
    """Trema: [(traccia, quanto)]."""
    for i, (track, amount) in enumerate(much):
        clip["tracks"][track] = clip["tracks"][track] + shiver(clip["seconds"], amount, 0.0, 0.13 * i, pace)


# --- Branchiolo ---

def puppy(w):
    """Un cucciolo in una pozza: fa tutto troppo forte, e gli piace."""
    made, do = book(w)
    # Fermo: pagaia sul posto; le branchie scattano da sole e lui se ne accorge, le guarda, ammicca.
    do("fermo", 3.2, loop=True, x="0:0 .96:2 2.24:-2", y="0:0 .8:5 1.6:0 2.4:5", turn="0:0 .64:-3 1.6:2 2.56:-2", waves=2, rows=2, row=0.9, wave=0.8, gill="0:0 1.34:0 1.41:-.7 1.51:1.1 1.64:-.4 1.84:0 2.3:0 2.37:-.5 2.47:.8 2.6:-.2 2.8:0",
       head="0:0 1.22:0 1.44:-8 1.98:-7 2.24:4 2.82:3", lid="0:0 .64:0 .71:1 .77:1 .88:0 2.4:0 2.47:1 2.52:1 2.62:0")
    # Va: a cagnolino, testa fuori dall'acqua e zampe davanti che scavano a turno.
    do("cammina", 1.2, loop=True, x=2.0, y="0:0 .15:4 .3:0 .45:-3 .6:0 .75:4 .9:0 1.05:-3", turn="0:-9 .3:-6 .6:-9 .9:-6", waves=1, rows=2, wave=0.8, row=0.8, gill=-0.2, head="0:-2 .15:5 .45:-1 .75:5 1.05:-1", whip="0:.15 .3:-.15 .6:.15 .9:-.15",
       fn1_giro=lambda p: -16 + 30 * np.sin(TAU * 2 * p), fn2_giro=lambda p: -10 + 18 * np.sin(TAU * (2 * p - 0.2)), ff1_giro=lambda p: -16 - 30 * np.sin(TAU * 2 * p), ff2_giro=lambda p: -10 - 18 * np.sin(TAU * (2 * p - 0.2)))
    # Corre: a balzi di delfino, dentro e fuori dall'acqua. Al galoppo: un siluro, spinge solo la coda.
    do("corre", 0.8, loop=True, x=3.0, y="0:-5 .2:8 .4:5 .6:-8", turn="0:-10 .2:0 .4:16 .6:8", waves=1, wave=1.3, row=0.2, fold="0:26 .2:52 .4:44 .6:18", gill="0:-.4 .2:-1 .6:-.6", head="0:-2 .2:-6 .4:-10 .6:0", reach=3.0, whip="0:-.1 .2:-.5 .4:-.2 .6:.35")
    do("galoppa", 0.5, loop=True, x=6.0, y="0:0 .125:2 .375:-2", turn="0:9 .125:11 .375:7", waves=1, wave=2.3, row=0.0, fold=66.0, gill=-1.1, head="0:-10 .125:-12 .375:-8", reach=8.0, lid=0.3, whip=-0.3, chest_lungo=0.04, body_lungo=0.03)
    # Morde: il risucchio. Si gonfia tutto indietro, branchie spalancate, e GLUP: scatta avanti con la testa stretta; poi ingoia, due volte.
    do("morde", x=".2:-12 .34:-20 .46:34 .56:28 .74:22 1.0:-2 1.1:0", y=".24:8 .34:9 .46:-6 .6:-2 .8:3 1.05:0", turn=".2:-14 .34:-20 .46:16 .6:6 .8:-5 1.0:0", bend=".32:7 .46:-6 .7:0", gill=".12:-.5 .3:1.2 .4:1.6 .47:-1.3 .58:.5 .66:-.5 .76:.5 1.0:0",
       gulp=".2:.04 .34:.15 .41:.17 .47:-.09 .56:.12 .63:-.03 .71:.09 .79:-.02 .95:0", head=".3:10 .45:-15 .57:0 .64:7 .74:-3 1.0:0", reach=".3:-8 .46:14 .58:6 .8:1 1.0:0", wave=".3:.4 .46:1.6 .8:.8 1.15:.8", fold=".34:-10 .45:60 .7:20 1.0:0", spread=".3:14 .4:14 .47:0", whip=".32:.5 .46:-.8 .62:-.3 .8:.15 1.0:0", lid=".3:0 .42:0 .47:1 .68:1 .8:0")
    # Piomba: la spanciata. Prende lo slancio, sale con le zampe a stella, e PLAF: piatto sulla pancia; rimbalza.
    do("piomba", x=".2:-6 .5:4 .68:10 .9:9 1.2:0", y=".16:-14 .24:-13 .42:30 .54:34 .68:-46 .74:-43 .84:-14 .95:-22 1.1:4 1.3:0", turn=".2:10 .36:-24 .52:-8 .66:2 .78:-4 .9:2 1.1:-3 1.3:0", bend=".2:6 .4:-6 .64:-4 .7:3 .9:0", wave=".2:.4 .5:.2 .9:1.2 1.4:.8", row=".2:.1 .9:.1 1.3:.8",
       spread=".2:-6 .38:44 .64:56 .69:72 .84:40 1.05:12 1.25:0", gill=".2:-1 .4:.6 .6:-1.1 .7:1.7 .82:.2 .92:1 1.1:0", whip=".2:.5 .42:-.5 .62:.3 .7:-.9 .84:-.1 1.05:.2 1.25:0", head=".2:8 .42:-10 .64:2 .7:-7 .82:6 1.0:0", gulp=".62:0 .69:.09 .8:-.04 .95:0", lid=".4:0 .52:.8 .66:1 .82:1 .95:0")
    # Soffia: una fontana. Ingoia aria rannicchiato, le guance tonde, poi butta fuori tutto e il getto lo spinge indietro.
    do("soffia", x=".22:6 .28:7 .36:-6 .56:-20 .66:-19 1.0:0", y=".22:-9 .28:-10 .36:4 .6:9 1.0:0", turn=".22:15 .28:16 .36:-6 .56:-12 .66:-11 .95:0", bend=".24:9 .36:-4 .62:-3 .95:0", gill=".18:-1.2 .28:-1.3 .37:1.5 .42:1 .47:1.5 .52:1 .57:1.5 .64:.8 .9:0", gulp=".12:.06 .22:.17 .28:.19 .36:-.09 .6:-.06 .85:0",
       head=".24:12 .35:-8 .62:-4 .95:0", reach=".24:-6 .36:10 .62:6 .95:0", fold=".22:34 .3:36 .38:-24 .62:-18 .95:0", whip=".24:.7 .38:-.7 .62:-.8 1.0:0", wave=".25:.2 .6:.3 1.15:.8", row=".25:.1 .7:.2 1.1:.8", lid=".12:0 .2:1 .3:1 .36:0 .44:.4 .62:.4 .76:0")
    # Posa: si scrolla come un cane bagnato, dalla testa alla coda, e sotto di lui resta la pozza.
    rattle = lambda much, start, end: f"{start}~{end}:0:{much}:.036"
    do("posa", y=[".22:-7 .34:-10 .66:-8 .85:5 1.05:0"], x=".24:-3 .66:-3 .9:0", turn=[".22:6 .66:4 .9:-3 1.05:0", rattle(8.0, .28, .66)], head=[".22:10 .5:6 .8:0", rattle(-15.0, .24, .6)], bend=[".22:5 .66:3 .9:0", rattle(4.0, .28, .66)], gill=[".22:-.7 .3:.3 .62:.3 .72:1.2 .86:0", rattle(1.1, .26, .64)],
       whip=[".24:-.2 .66:0 1.0:0", rattle(.55, .34, .76)], spread=[".24:16 .66:18 .85:0", rattle(12.0, .3, .68)], wave=0.2, row=0.1, lid=".16:0 .22:1 .66:1 .78:0", gulp=".66:0 .74:.05 .86:0")
    # Chiama: si tira su dritto in piedi e sventola le zampe davanti: quaggiu'! quaggiu'!
    wag = lambda way: lambda p: way * 26 * np.sin(TAU * 6 * p) * float(np.clip(min((p - 0.2) / 0.08, (0.72 - p) / 0.08), 0, 1))
    do("chiama", x=".1:4 .28:-16 .86:-16 1.08:0", y=[".1:-10 .28:12 .86:12 1.05:-4 1.2:0", ".32~.84:0:4:.08"], turn=".1:12 .28:-54 .86:-52 1.05:6 1.2:0", bend=".1:5 .28:-3 .86:-3 1.05:0", head=[".1:4 .28:30 .86:28 1.05:0", ".32~.84:0:5:.08"], gill=".1:-1 .28:1.3 .4:.9 .52:1.3 .64:.9 .76:1.3 .9:.4 1.1:0",
       **paws([".1:14 .28:-62 .84:-60 1.05:0", wag(1)], [".1:14 .28:-56 .84:-54 1.05:0", wag(-1)]), fn2_giro=".28:-24 .84:-24 1.05:0", ff2_giro=".28:-20 .84:-20 1.05:0", mn1_giro=".28:22 .84:22 1.05:0", hn1_giro=".28:14 .84:14 1.05:0", row=".2:.1 .9:.1 1.2:.8", wave=0.3,
       whip=".1:.2 .28:.3 .5:.1 .7:.35 .86:.2 1.08:0", lid=".3:0 .36:.7 .8:.7 .9:0")
    # Incita: la coda batte l'acqua come quella di un castoro. Ciaf. Ciaf. CIAF.
    do("incita", turn=".14:-10 .22:8 .36:-10 .5:-12 .58:8 .78:-14 .96:-20 1.06:18 1.2:4 1.4:0", y=".14:4 .22:-6 .36:4 .5:5 .58:-6 .78:6 .96:14 1.06:-10 1.2:2 1.4:0", x=".96:-4 1.06:6 1.3:0", whip=".14:.9 .23:-1.1 .36:.8 .5:.95 .59:-1.1 .78:.9 .96:1.25 1.07:-1.35 1.24:-.3 1.42:0", bend=".14:-4 .22:3 .5:-4 .58:3 .96:-6 1.06:5 1.3:0",
       gill=".14:-.6 .23:1 .4:0 .5:-.6 .59:1 .78:0 .96:-1.1 1.07:1.6 1.25:.3 1.42:0", head=".14:6 .22:-6 .5:7 .58:-6 .96:14 1.06:-12 1.25:0", spread=".22:12 .4:0 .58:12 .8:0 .96:0 1.07:34 1.25:10 1.42:0", lag=0.028, wave=0.2, row=0.4, lid=".16:0 .22:1 .32:0 .52:0 .58:1 .68:0 .98:0 1.05:1 1.24:1 1.34:0")
    # Colpito: ruzzola all'indietro, chiuso a gamberetto, poi le zampe annaspano per ritrovare l'acqua.
    do("colpito", 0.7, x=".06:-22 .2:-24 .46:-4 .64:0", y=".07:14 .2:8 .36:-10 .54:3 .66:0", turn=".07:-46 .18:-40 .34:18 .5:-6 .64:0", bend=".08:12 .22:9 .4:-3 .6:0", gill=".06:-1.5 .2:-1.2 .34:1 .5:0", fold=".07:-50 .18:-44 .32:30 .5:0", whip=".08:.9 .22:.7 .38:-.4 .58:0", head=".06:-20 .16:16 .34:-8 .5:0",
       gulp=".06:-.09 .2:.04 .4:0", wave=0.2, row=".2:.2 .34:1.6 .6:1", rows=2, lid=".04:1 .34:1 .44:0", tail4_giro=".1:-16 .24:10 .5:0")
    # Schiva: colpo di coda da gamberetto: via all'indietro, tutto arrotolato.
    do("schiva", x=".05:4 .14:-26 .3:-24 .46:0", y=".05:-6 .15:16 .3:10 .46:0", turn=".05:8 .14:26 .3:20 .46:0", bend=".05:-6 .14:14 .3:11 .46:0", fold=".05:0 .14:62 .3:54 .44:0", gill=".05:.6 .13:-1.3 .32:-.8 .46:0", whip=".05:-.7 .15:1.3 .3:1.1 .48:0", head=".14:20 .3:16 .45:0", reach=".14:-8 .3:-6 .45:0", wave=0.1, row=0.1, lag=0.01, lid=".1:.5 .3:.5 .4:0")
    # Balza: il salto della focena, un arco intero: naso su, naso giu', la coda dietro.
    do("balza", y="0:-14 .1:6 .22:34 .32:30 .43:-14 .54:4 .64:0", turn="0:-18 .1:-34 .22:-8 .34:30 .43:22 .54:-6 .64:0", bend="0:-4 .12:-5 .24:7 .36:4 .5:0", fold="0:0 .12:40 .3:46 .42:0", spread=".34:0 .44:30 .58:0", gill="0:-.5 .14:-1 .34:-.6 .44:1.4 .6:0", whip="0:.6 .12:-.5 .24:.2 .36:-.5 .46:.4 .62:0", head="0:-4 .12:6 .3:-10 .43:4 .56:0", wave=0.2, row=0.1, lid=".38:0 .43:1 .52:0")
    # Cade: l'acqua sparisce. Resta li' un attimo a pagaiare nel vuoto, poi giu' di muso: sbatte il naso, si ribalta sulla pancia, piatto.
    do("cade", x=".06:-10 .2:-6 .35:8 .5:18 .7:22 1.0:22", y=".08:10 .2:6 .35:4 .45:12 .55:0 .62:3 .7:0 1.0:0", turn=".07:-18 .2:4 .33:30 .42:22 .55:-3 .64:2 .72:0 1.0:0", alive="0:1 .16:1 .38:.25 .55:0 1.0:0", gill=".07:1 .2:-.6 .34:-1 .5:.7 .66:-.2 .8:0 1.0:0", row=".1:2.2 .26:2 .4:0", rows=3, wave=0.2, head=".07:-12 .3:6 .37:-20 .5:4 .6:-3 .7:0 1.0:0",
       gulp=".34:0 .38:-.09 .5:.03 .6:-.03 1.0:-.03", whip=".08:-.4 .34:.7 .5:.2 .64:0 1.0:0", spread=".3:0 .52:14 .62:0 1.0:0", lid=".05:1 .14:0 .3:0 .37:1 1.0:1")
    # Si rialza: l'acqua torna dalla coda. Prima si gonfia lei e lo tira su per il sedere, col muso ancora a terra; poi la testa stura.
    made["si_rialza"] = up_from(w, made["cade"], 1.1, y=".3:0 .5:10 .66:4 .78:14 .92:-3 1.02:0", turn=".12:0 .34:20 .52:30 .66:16 .78:-20 .92:4 1.02:0", whip=".08:0 .26:.7 .38:.4 .5:.8 .7:-.4 .9:.2 1.02:0", gill=".5:0 .58:.6 .64:-.6 .76:1.5 .9:0", head=".3:0 .5:-24 .66:-14 .78:12 .92:0", gulp=".5:0 .62:.1 .72:.14 .79:-.05 .92:0",
                               fold=".3:0 .5:26 .7:0", spread=".66:0 .78:28 .94:0", wave=".5:0 .8:1.2 1.1:.8", row=".5:0 .8:1.4 1.1:.8", rows=2, lid_near_lungo=".5:0 .58:-.6 .62:0 .68:-.6 .74:0", lid_far_lungo=".5:0 .58:-.6 .62:0 .68:-.6 .74:0")
    # Stanco: non galleggia piu' bene. Affonda col sedere, le zampe a penzoloni, poi si tira su con due colpi.
    do("stanco", 2.4, loop=True, y="0:-14 .5:-17 1.3:-24 1.5:-23 1.64:-15 1.78:-17 1.92:-11 2.1:-13", turn="0:-4 .6:0 1.3:-9 1.6:-2 2.0:-5", bend="0:5 1.3:8 1.7:4", wave=0.3, waves=1, row="0:.1 1.3:.05 1.6:1.6 1.9:1.5 2.1:.1", rows=5, gill="0:-.9 .4:-.5 .8:-1 1.3:-1.2 1.6:-.2 1.76:-.9 1.92:-.1 2.1:-.8",
       head="0:20 .6:17 1.3:27 1.62:12 1.8:19 1.95:12 2.2:18", whip="0:-.7 .6:-.75 1.3:-1 1.7:-.5 2.0:-.6", tail1_giro=-26.0, tail2_giro=-14.0, lid="0:.55 .9:.6 1.2:1 1.46:1 1.6:.3 2.0:.4", fold=-6.0, **paws(8.0))
    # Teme: si tira la coda addosso come una coperta e trema li' sotto.
    do("teme", 1.2, loop=True, x="0:-10 .3:-12 .36:-8.5 .7:-10", y="0:-9 .3:-9 .38:-11.5 .62:-10 .9:-7.5", turn=-6.0, bend=9.0, fold=52.0, wave=0.0, row=0.0, waves=1, rows=1, gill=-1.3, head="0:20 .28:21 .36:14 .5:18 .9:22", reach=-8.0, whip=1.4, tail1_giro=26.0, tail2_giro=18.0, tail4_giro=-6.0, tail5_giro=-34.0, lid="0:.1 .3:.1 .38:1 .48:.1")
    shaken(made["teme"], ("body.x", 1.2), ("head.giro", 1.6), ("body.giro", 0.9), ("tail3.giro", 2.0))
    made["teme"]["slow"] = (0.42, ["n1", "n2", "n3", "f1", "f2", "f3", "tail1", "tail2", "tail3", "tail4", "tail5"])     # branchie e coda lunghe: si raccolgono, non scattano
    # Pronto: su le zampe, come un pugile che saltella in acqua.
    box = lambda way: lambda p: way * 16 * np.sin(TAU * 2 * p)
    do("pronto", 1.2, loop=True, x="0:-4 .3:3 .6:-4 .9:3", y="0:-2 .15:4 .3:0 .45:5 .6:-3 .8:1 .95:-1 1.05:4", turn="0:-24 .3:-17 .5:-20 .7:-25 .95:-19", bend=2.0, waves=2, rows=2, wave=0.5, row=0.5, gill="0:.9 .15:1.3 .3:.9 .45:1.3 .6:.9 .75:1.3 .9:.9 1.05:1.3", head=16.0, reach=3.0, lid=0.25,
       **paws([-46.0, box(1)], [-40.0, box(-1)]), fn2_giro=-34.0, ff2_giro=-26.0, whip="0:.5 .3:.8 .6:.5 .9:.8")
    # Contento: schizza su a stella, occhi chiusi. Vinto: capriola in acqua, giro intero, e poi le zampe al cielo.
    do("esulta", y=".09:-12 .2:24 .32:22 .44:-4 .53:3 .64:0", turn=".09:8 .2:-22 .32:-16 .44:4 .6:0", bend=".09:6 .2:-7 .32:-5 .46:0", spread=".09:-10 .2:48 .32:42 .46:0", gill=".09:-1.1 .2:1.6 .28:1 .34:1.5 .5:0", whip=".09:.5 .2:-.8 .28:-.2 .36:-.7 .52:0", head=".09:8 .2:-12 .34:-8 .5:0", wave=0.2, row=0.1, gulp=".09:.05 .2:-.03 .4:0", lid=".12:0 .18:1 .4:1 .48:0")
    do("trionfa", y=".09:-14 .3:20 .5:14 .62:-4 .74:14 .92:13 1.06:0", spin=".09:14 .2:-60 .34:-190 .5:-330 .58:-360 1.12:-360", turn=".58:0 .74:-34 .92:-32 1.06:0", bend=".09:6 .2:9 .46:9 .6:0 .74:-4 .92:-4 1.06:0", fold=".09:0 .2:44 .46:44 .58:0", gill=".09:-1 .2:-1.2 .46:-1 .62:.4 .74:1.6 .82:1 .9:1.5 1.06:0",
       whip=".09:.2 .22:.9 .46:.9 .62:-.2 .74:.3 .92:.1 1.06:0", head=".2:12 .46:12 .6:0 .74:14 .92:12 1.06:0", **paws(".6:0 .74:-66 .82:-50 .9:-66 1.04:0", ".6:0 .74:-50 .82:-64 .9:-50 1.04:0"), wave=0.1, row=0.1, lid=".12:0 .2:1 .5:1 .6:0 .72:0 .78:1 .94:1 1.02:0")
    # Sussulta: uno spruzzo: tutto si drizza, poi sbircia.
    do("sussulta", x=".07:-12 .3:-9 .56:0", y=".07:14 .24:12 .36:-4 .56:0", turn=".07:-12 .3:-16 .56:0", bend=".07:-6 .16:4 .4:0", spread=".07:36 .2:10 .42:0", gill=".06:1.5 .18:-1 .4:-.5 .56:0", whip=".07:-.8 .2:.3 .42:.1 .58:0", head=".07:-14 .2:12 .36:8 .54:0", wave=0.1, row=0.1, lid=".05:1 .14:1 .22:0")
    made["cammina"]["stride"], made["corre"]["stride"], made["galoppa"]["stride"] = 70.0, 220.0, 420.0
    return made


# --- Eternotl ---

def ancient(w):
    """Il bambino che non e' mai cresciuto: non sguazza e non saltella. Quasi fermo, col ghigno, si muove a spire;
    a parlare e' la coda, che si arrotola prima di ogni cosa e si srotola quando la fa."""
    made, do = book(w)
    # Fermo: scende e risale lentissimo, la testa si inclina di lato come chi ascolta, resta li', e torna di scatto.
    do("fermo", 4.8, loop=True, x="0:0 1.6:3 3.4:-3", y="0:0 1.3:-4 3.2:5", turn="0:0 1.2:2 2.0:-3 3.3:-3", bend="0:0 1.4:1.5 3.2:-1.5", waves=1, rows=3, row=0.75, wave=1.0, gill="0:0 1.0:.35 2.05:0 2.12:-.77 2.22:1.1 2.35:-.4 2.55:0 3.2:.3",
       head="0:0 1.5:1 2.0:9 3.1:10 3.25:-3 3.6:0", whip="0:0 1.6:-.25 3.1:.2", lid="0:0 3.6:0 3.72:1 3.86:1 4.05:0")
    # Va: striscia nell'aria come un serpente, un'onda sola lunga quanto lui, e le otto zampe camminano sul niente, una dopo l'altra.
    do("cammina", 1.6, loop=True, x=2.0, y="0:3 .4:0 .8:-3 1.2:0", turn=lambda p: 2 + 7 * np.sin(TAU * (p + 0.1)), waves=1, rows=2, wave=2.3, row=1.5, gill="0:-.2 .8:.2", head=lambda p: -2 - 8 * np.sin(TAU * (p + 0.02)), reach=2.0)
    # Corre: a molla. Si raccoglie sulla coda e si stende tutto. Al galoppo e' una freccia: la coda dritta dietro, le zampe sparite.
    # Da elite: una spira. Si raccoglie tenendo la testa bassa e ferma sulla preda, e la coda, srotolandosi, lo spinge avanti; le zampe
    # restano chiuse sotto, tranne l'ultima spinta.
    do("incede", 1.35, loop=True, x="0:-5 .4:-3 .72:7 1.05:3", y="0:-4 .35:-7 .75:4 1.1:1", turn="0:-3 .4:-7 .72:9 1.05:4", bend="0:5 .4:9 .72:-6 1.05:-2", waves=1, wave=1.5, row=0.5, fold="0:34 .4:20 .72:48 1.05:44", gill="0:.1 .4:.45 .75:-.8 1.1:-.3", head="0:-2 .4:6 .72:-9 1.05:-5", reach="0:-2 .4:-5 .72:6 1.05:3", whip="0:.5 .4:1.0 .74:-1.2 1.05:-.5")
    do("corre", 1.0, loop=True, x="0:-6 .25:-2 .5:8 .75:4", y="0:-3 .3:-5 .55:6 .8:2", turn="0:-14 .25:-12 .5:12 .75:6", bend="0:10 .25:8 .5:-8 .75:-2", waves=1, wave=0.7, row=0.2, fold="0:4 .25:10 .5:64 .75:48", gill="0:.3 .25:.4 .5:-1.1 .75:-.8", head="0:8 .25:6 .5:-10 .75:-6", reach="0:-4 .5:7 .75:5", whip="0:1.0 .25:1.1 .5:-1.3 .75:-.8", lid=0.15)
    do("galoppa", 0.6, loop=True, x=8.0, y="0:0 .15:2 .45:-2", turn="0:6 .15:8 .45:4", waves=1, wave=1.5, row=0.0, fold=74.0, gill=-1.2, head="0:-7 .15:-9 .45:-5", reach=8.0, lid=0.25, tail1_giro=-6.0, tail2_giro=-40.0, tail3_giro=-40.0, tail4_giro=-34.0, tail5_giro=20.0, tail6_giro=60.0)
    # Morde: la frusta. Si tira indietro con la coda tutta srotolata, immobile; poi la coda gli passa sopra la testa e SCHIOCCA davanti.
    do("morde", x=".3:-20 .37:-20 .46:22 .72:16 1.0:-2 1.12:0", y=".3:-9 .37:-9 .46:12 .6:5 1.0:0", turn=".3:-22 .37:-23 .46:24 .58:18 .74:11 1.0:-4 1.12:0", bend=".3:-5 .37:-5 .46:8 .7:4 1.0:0", whip=".26:-1.3 .35:-1.4 .43:2.0 .5:1.8 .6:1.4 .78:.5 1.0:-.1 1.12:0", tail1_giro=".41:0 .48:32 .6:24 .78:0", tail6_giro=".4:0 .47:34 .54:-16 .64:12 .8:0", lag=0.012, wave=".3:.1 .5:.1 .9:.6 1.15:.8",
       row=".3:.1 .6:.1 1.0:.8", spread=".3:22 .37:22 .47:-6 .7:6 1.0:0", fold=".36:0 .46:52 .7:28 1.0:0", gill=".3:1.2 .36:1.3 .46:-1.3 .6:.5 .8:0", head=".3:14 .36:14 .46:-14 .7:-6 1.0:2 1.12:0", reach=".3:-6 .46:10 .7:5 1.0:0", lid=".2:.4 .36:.5 .46:0")
    # Piomba: la molla. Si stringe in una spira, parte in alto dritto come una lancia, si gira e viene giu' a picco: prima lui, poi, un attimo dopo, la coda.
    do("piomba", x=".28:-8 .46:0 .68:12 .9:8 1.2:0", y=".2:-14 .3:-16 .46:26 .56:30 .68:-6 .8:-3 .9:-10 1.12:6 1.3:0", turn=".3:-26 .4:-58 .5:-30 .6:34 .68:52 .8:40 .9:14 1.08:-10 1.25:0", bend=".3:9 .42:-4 .6:3 .7:-4 .82:6 1.0:0", whip=".3:1.1 .42:-1 .6:-1.1 .72:-.7 .84:.5 .94:.3 1.15:-.1 1.3:0", lag=0.014, wave=".3:0 .8:.1 1.1:1 1.4:.8", row=".3:.1 .9:.1 1.3:.8",
       fold=".28:14 .42:70 .66:70 .8:20 1.05:0", spread=".68:0 .78:24 1.0:0", gill=".3:.8 .42:-1.2 .66:-1.3 .72:1.2 .84:-.4 .92:1 1.15:0", head=".3:20 .42:-4 .6:-12 .68:-20 .84:2 1.0:6 1.2:0", lid=".3:.4 .42:0 .62:.3 .7:1 .82:.4 .94:0")
    # Soffia: il cobra. Si drizza sulla coda, allarga la corona, dondola il capo; poi affonda in avanti col getto.
    do("soffia", x=".24:-18 .36:14 .62:11 .95:0", y=".22:12 .36:-3 .62:0 1.0:0", turn=".22:-40 .27:-42 .36:4 .62:0 .95:-3 1.1:0", bend=".24:5 .36:-4 .62:-3 .95:0", whip=".22:.75 .27:.8 .38:-.5 .62:-.35 .9:.1 1.1:0", gill=".12:-.7 .23:1.3 .28:1.4 .36:-.4 .42:1.2 .48:.7 .54:1.2 .6:.7 .8:0", head=".22:34 .28:36 .36:-12 .62:-7 .95:0", reach=".24:-4 .36:12 .62:8 .95:0",
       fold=".24:16 .36:38 .62:30 .95:0", gulp=".24:.08 .29:.09 .36:-.05 .62:-.03 .85:0", wave=0.2, row=".25:.2 .7:.2 1.1:.8", lid=".22:.5 .29:.5 .36:0")
    # Posa: scende e striscia sopra il punto: le zampe lo tastano una dopo l'altra, dalla prima all'ultima, e ultima la coda ci passa sopra.
    do("posa", x=".22:-16 .36:-8 .68:18 .95:2 1.1:0", y=".22:-2 .34:-23 .68:-23 .95:3 1.1:0", turn=".22:10 .36:5 .54:-2 .7:-8 .95:0", waves=1, wave=".3:1.8 .68:1.8 1.15:.8", rows=2, row=".3:2.2 .7:2.2 1.1:.8", gill=".3:-.8 .66:-.5 .86:.6 1.05:0", head=".22:6 .4:16 .54:10 .68:0 .95:0", whip=".3:.1 .54:-.2 .7:-.8 .84:-.4 1.0:0", lid=".3:.45 .66:.45 .85:0")
    # Chiama: il sonaglio. La coda sale dritta dietro di lui e la punta vibra; lui sta basso, la testa piegata di lato, e aspetta.
    do("chiama", x=".28:6 .86:6 1.1:0", y=".1:4 .28:-12 .86:-12 1.08:2 1.2:0", turn=".1:-5 .28:9 .86:9 1.08:-3 1.2:0", bend=".28:3 .86:3 1.08:0", tail2_giro=".28:26 .86:26 1.08:0", tail3_giro=".28:-27 .86:-27 1.08:0", tail4_giro=".28:-49 .86:-49 1.08:0", tail5_giro=[".28:24 .86:24 1.08:0", ".3~.86:0:7:.024"], tail6_giro=[".28:66 .86:66 1.08:0", ".3~.86:0:22:.024"],
       gill=[".12:-.6 .3:1 .86:1 1.06:0", ".32~.86:0:.28:.03"], spread=".28:16 .86:16 1.05:0", row=0.2, wave=0.0, head=".28:-10 .46:-10 .54:6 .8:6 .86:-6 1.05:0", lid=".3:0 .38:.45 .8:.45 .9:0")
    # Incita: si avvolge, un attimo di silenzio, e la coda SCHIOCCA dritta verso il cielo; lui le fa l'inchino.
    do("incita", y=".2:-8 .55:-12 .68:10 .9:4 1.2:0", x=".55:-4 .68:4 1.2:0", turn=".2:-10 .55:-14 .68:20 .95:16 1.25:0", whip=".2:.95 .55:1.15 .66:-.95 .76:-.6 .86:-.85 1.2:-.1 1.35:0", tail6_giro=".6:0 .7:-30 .78:16 .9:0", bend=".2:3 .55:6 .68:-5 1.0:-2 1.25:0", wave=0.1, row=0.3, gill=".2:-.9 .55:-1.1 .68:1.5 .85:.9 1.0:1.2 1.3:0", head=".2:-4 .55:-6 .7:20 1.0:18 1.25:0", spread=".55:0 .68:26 1.0:16 1.3:0", lid=".6:0 .72:1 1.02:1 1.18:0")
    # Colpito: il colpo gli corre dentro come un'onda in una corda, dal muso alla punta della coda. La testa e' la prima a tornare a guardare.
    do("colpito", 0.7, x=".07:-20 .22:-16 .48:0", y=".09:-9 .24:7 .42:-3 .6:0", turn=".07:16 .18:-22 .34:10 .5:-3 .64:0", chest_giro=".06:-16 .16:12 .28:0", hips_giro=".1:14 .2:-14 .34:0", tail2_giro=".06:0 .16:-26 .27:18 .42:0", tail3_giro=".1:0 .21:-32 .33:22 .5:0", tail4_giro=".15:0 .27:-34 .4:24 .58:0", tail5_giro=".2:0 .33:-34 .46:22 .64:0", tail6_giro=".24:0 .38:-40 .52:20 .68:0",
       gill=".06:-1.5 .22:-.9 .38:.7 .56:0", head=".05:-26 .16:18 .3:4 .46:0", fold=".08:40 .24:-14 .42:0", wave=0.0, row=0.2, lid=".04:1 .2:1 .27:0")
    # Schiva: si ritrae a molla sulla coda, come una serpe: il collo a S, il colpo gli passa davanti.
    do("schiva", x=".13:-28 .33:-27 .48:0", y=".13:-10 .33:-9 .48:0", turn=".13:-30 .33:-28 .47:3 .54:0", bend=".13:12 .33:11 .47:0", whip=".13:1.15 .33:1.1 .48:0", lag=0.006, wave=0.0, row=0.1, fold=".13:30 .33:28 .46:0", gill=".12:-1.3 .3:-1 .46:0", head=".13:26 .33:26 .46:0", reach=".13:-8 .33:-8 .46:0", lid=".12:.4 .32:.4 .4:0")
    # Balza: un nastro. Si alza il davanti, e mentre gia' ridiscende si alza la coda.
    do("balza", y="0:-8 .14:14 .28:20 .43:-12 .56:3 .66:0", turn="0:6 .13:-32 .26:-8 .4:24 .52:4 .64:0", chest_giro="0:4 .12:-14 .28:6 .42:12 .58:0", whip="0:.8 .12:.4 .26:-.7 .4:-1 .5:.4 .64:0", lag=0.026, wave=0.1, row=0.2, fold="0:10 .14:30 .3:54 .42:0", spread=".38:0 .45:18 .6:0", gill="0:-.4 .14:-1 .4:-.5 .47:1.1 .62:0", head="0:0 .13:14 .3:-8 .43:-6 .56:0")
    # Cade: si affloscia un pezzo alla volta, dalla testa: il muso, il petto, e per ultima la coda gli si posa addosso a spira. E resta li'.
    do("cade", x=".07:-10 .3:-2 .5:0 1.0:0", y=".08:9 .26:4 .4:0 .47:4 .56:0 1.0:0", turn=".07:-14 .24:14 .4:6 .5:-2 .6:0 1.0:0", alive="0:1 .1:1 .4:.12 .52:0 1.0:0", gill=".07:1 .26:-.8 .42:.7 .6:-.1 .74:0 1.0:0", head=".07:-14 .3:-8 .4:-12 .5:5 .6:0 1.0:0", whip=".08:-.5 .28:-.6 .44:.2 .6:0 1.0:0", tail5_giro=".4:0 .56:-20 .7:6 .8:0 1.0:0", tail6_giro=".4:0 .6:-34 .74:10 .86:0 1.0:0", wave=0.1, row=0.2,
       gulp=".38:0 .43:-.05 .56:-.02 1.0:-.02", lid=".04:1 .14:.3 .3:.5 .42:1 1.0:1")
    # Si rialza: prima la punta della coda, che si guarda attorno come un periscopio; poi la spira si srotola e lui sale, gia' col ghigno.
    made["si_rialza"] = up_from(w, made["cade"], 1.1, y=".4:0 .6:-6 .78:12 .92:-2 1.04:0", turn=".3:0 .5:4 .68:-26 .84:6 1.0:0", tail5_giro=".1:0 .22:-26 .34:-12 .48:-24 .64:0", tail6_giro=".08:0 .18:-40 .28:10 .38:-44 .48:4 .62:0", whip=".45:0 .62:.6 .76:-.7 .92:.15 1.04:0", bend=".5:0 .62:6 .76:-4 .92:0", gill=".5:0 .6:-.7 .72:1.3 .88:-.2 1.02:0",
                               head=".4:0 .56:-8 .7:20 .86:-3 1.0:0", fold=".5:0 .66:20 .85:0", wave=".6:0 .85:1 1.1:.8", row=".5:0 .8:1.2 1.1:.8", lid_near_lungo=".3:0 .36:-.7 .5:-.4 .62:0", lid_far_lungo=".3:0 .36:-.7 .5:-.4 .62:0")
    # Stanco: pende in mezzo, come un panno bagnato appeso: testa giu' da una parte, coda giu' dall'altra.
    do("stanco", 3.0, loop=True, y="0:-14 .9:-9 1.5:-17 2.4:-10", turn="0:7 1.5:9", bend="0:11 .75:9 1.5:12 2.25:10", wave=0.4, waves=1, row=0.25, rows=1, gill="0:-1.1 .4:-.5 .8:-1.2 1.5:-1.1 1.9:-.5 2.3:-1.2", head="0:20 .75:16 1.5:25 2.25:19", tail1_giro="0:-46 1.5:-52", tail2_giro=-52.0, tail3_giro=2.0, tail4_giro=16.0, tail5_giro="0:30 .8:38 1.5:26 2.2:36", tail6_giro="0:50 .9:62 1.6:44 2.3:58", fold=-8.0, lid="0:.5 1.2:.5 1.4:1 1.8:1 2.0:.5")
    # Teme: come un gatto: schiena a gobba, il muso ritirato, e la coda dritta in aria, dura, che trema.
    do("teme", 1.2, loop=True, x=-14.0, y=-2.0, turn=-15.0, bend=8.0, fold=34.0, wave=0.0, row=0.0, waves=1, rows=1, gill=-1.2, head="0:24 .5:24 .6:16 .9:16 1.0:24", reach=-8.0, tail2_giro=58.0, tail3_giro=-30.0, tail4_giro=-46.0, tail5_giro=22.0, tail6_giro=60.0, lid=0.0)
    shaken(made["teme"], ("body.x", 0.9), ("head.giro", 1.3), ("tail4.giro", 1.6), ("tail6.giro", 4.0))
    # Pronto: basso, disteso all'indietro, la coda gia' caricata; immobile, solo le branchie contano il tempo.
    do("pronto", 2.0, loop=True, x=-8.0, y="0:-12 .4:-15 .9:-11 1.4:-14", turn="0:7 .5:9 1.3:6", bend=-3.0, wave=0.15, waves=1, row=0.3, rows=1, spread=14.0, whip="0:-1.05 1.0:-1.2", tail6_giro="0:14 .5:30 1.0:14 1.5:30", gill="0:.2 .25:1.2 .5:.2 .75:1.2 1.0:.2 1.25:1.2 1.5:.2 1.75:1.2", head=-9.0, reach=4.0, lid=0.3)
    # Contento: la coda schiocca una volta, lui dondola il capo dall'altra parte.
    do("esulta", y=".1:-8 .22:9 .4:4 .6:0", turn=".1:9 .22:-26 .38:-20 .58:0", whip=".1:1.1 .22:-1.05 .3:-.7 .38:-.95 .58:0", tail6_giro=".16:0 .26:-30 .34:14 .5:0", lag=0.01, gill=".1:-.8 .22:1.4 .4:.8 .58:0", head=".1:-8 .22:30 .4:24 .58:0", wave=0.1, spread=".1:0 .22:20 .4:10 .56:0", row=0.2, lid=".14:0 .2:1 .4:1 .5:0")
    # Vinto: si morde la coda: un anello che gira intero, senza inizio ne' fine. Poi si apre e saluta.
    do("trionfa", y=".1:-6 .24:0 .4:14 .54:26 .66:12 .74:-4 .86:8 1.04:0", spin=".1:0 .2:12 .34:-70 .5:-215 .66:-345 .72:-360 1.12:-360", turn=".72:0 .86:-20 1.05:0", bend=".2:12 .66:12 .82:-3 1.04:0", tail1_giro=".2:28 .66:28 .84:0", tail2_giro=".2:16 .66:16 .84:0", tail3_giro=".2:12 .66:12 .84:0", tail4_giro=".2:12 .66:12 .84:0", tail5_giro=".2:66 .66:66 .84:0", tail6_giro=".2:64 .66:64 .84:-20 1.0:0",
       lag=0.0, fold=".2:46 .66:46 .84:0", spread=".7:0 .86:24 1.04:0", gill=".2:-1.1 .66:-1.1 .8:1.5 .92:1 1.05:0", head=".2:16 .66:16 .84:18 1.0:0", wave=0.0, row=0.1, lid=".14:0 .22:1 .66:1 .8:.5 .98:0")
    # Sussulta: un nodo che si stringe e si scioglie.
    do("sussulta", x=".08:-16 .3:-11 .56:0", y=".08:-10 .24:3 .5:0", turn=".08:16 .22:6 .5:0", bend=".08:14 .28:8 .54:0", whip=".09:1.5 .28:.8 .56:0", lag=0.008, fold=".08:30 .28:16 .5:0", gill=".07:-1.2 .3:-.7 .52:0", head=".07:-12 .2:4 .48:0", wave=0.0, row=0.1, lid=".05:.9 .13:.9 .2:.2 .44:0")
    made["cammina"]["stride"], made["corre"]["stride"], made["galoppa"]["stride"] = 70.0, 220.0, 420.0
    made["incede"]["stride"] = 198.0
    return made


def open_eyes(made):
    """A occhi aperti la palpebra si stringe anche di lato: se no resta una riga di puntini in mezzo all'occhio."""
    for clip in made.values():
        for name in [name for name in clip["tracks"] if name.startswith("lid") and name.endswith(".lungo")]:
            clip["tracks"][name[:-5] + "largo"] = np.clip(np.asarray(clip["tracks"][name]) * 12.0, 0.0, 1.0) * 0.98 - 0.98
    return made


def clips(w):
    return ancient(w) if w.ancient else puppy(w)
