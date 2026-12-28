"""Lumarva: un bruco che porta una candela sulla testa e ha sonno. Tutto quello che fa, lo fa stando attento alla fiamma: la
testa resta dritta, la guarda, la protegge. Cammina a gobbe: tira avanti il sedere, la schiena si alza ad arco, poi si
allunga davanti. Quando la fiamma si abbassa gli si chiudono gli occhi; quando gli occhi si aprono davvero, e' tardi."""

import numpy as np

from rig_float import stride
from rig_four import TAU, book, layers, later, rise, scaled
from rig_moves import wave
from rig_worm import flicker


def _all(shares, how, lag=0.0):
    """Tanti ossi insieme: shares = {osso_canale: quanto}; how = una riga, una funzione del giro o un numero."""
    made = {}
    for i, (name, much) in enumerate(shares.items()):
        if isinstance(how, str):
            made[name] = scaled(later(how, lag * i) if lag else how, much)
        elif callable(how):
            made[name] = lambda p, m=much, d=lag * i: m * how(p - d)
        else:
            made[name] = much * how
    return made


def front(how):
    """Alza il davanti (pixel): la testa, il primo anello e i due piedini."""
    return _all({"leaf_y": 1.0, "s1_y": 0.95, "s2_y": 0.45, "f1_y": 0.8, "ff1_y": 0.9}, how)


def hump(how):
    """La gobba: + = la schiena si arca e sedere e testa si avvicinano; - = si allunga."""
    return _all({"s2_y": 0.55, "s3_y": 1.0, "s4_y": 0.45, "s1_x": -0.35, "leaf_x": -0.35, "f1_x": -0.35, "ff1_x": -0.35, "s4_x": 0.75, "f3_x": 0.75, "g2_x": 0.5, "f2_x": 0.1, "s3_x": 0.3}, how)


def ripple(how, lag=0.05):
    """Un'onda dalla testa alla coda."""
    return _all({"s1_y": 0.6, "s2_y": 0.9, "s3_y": 1.0, "s4_y": 0.9, "s5_giro": 1.4}, how, lag)


def flame(tall, lean=0.0):
    """La fiamma: tall = quanto e' alta (0 = come nel disegno), lean = + si piega in avanti."""
    k = lambda how, much: scaled(how, much) if isinstance(how, str) else (lambda p: much * how(p)) if callable(how) else much * how
    return {"flame1_lungo": k(tall, 0.45), "flame2_lungo": k(tall, 0.8), "flame1_largo": k(tall, 0.2), "flame1_giro": k(lean, 0.45), "flame2_giro": k(lean, 0.7)}


def crawl(do, title, s, step, high, back=(0.0, 0.42), ahead=(0.48, 0.9), fly=0.0, **how):
    """Il passo del bruco: prima il sedere (back = quando si muove, in giri), poi il davanti (ahead). In mezzo, la gobba."""
    def goes(a, b):
        def x(p):
            q = np.asarray(p, float) % 1.0
            u = np.clip((q - a) / (b - a), 0, 1)
            return step * (u * u * (3 - 2 * u) - q)
        middle = float(np.mean(x(np.linspace(0, 1, 200, endpoint=False))))
        return lambda p: x(p) - middle
    rear, mid, face = goes(*back), goes(0.5 * (back[0] + ahead[0]), 0.5 * (back[1] + ahead[1])), goes(*ahead)
    lift = lambda a, b, h: lambda p: h * np.sin(np.pi * np.clip((p % 1.0 - a) / (b - a), 0, 1))
    arch = lambda p: high * np.clip((rear(p) - face(p)) / (0.62 * step), -0.25, 1.2)
    up = lambda p: fly * np.maximum(np.sin(TAU * (p - 0.42)), 0.0)
    both = lambda a, b: lambda p: a(p) + b(p)
    do(title, s, loop=True, y=up, **layers(
        {"s1_x": face, "leaf_x": face, "f1_x": face, "ff1_x": face, "s2_x": lambda p: 0.7 * face(p) + 0.3 * mid(p), "s3_x": lambda p: 0.6 * mid(p) + 0.4 * rear(p), "f2_x": mid, "g2_x": lambda p: 0.4 * mid(p) + 0.6 * rear(p), "s4_x": rear, "f3_x": rear},
        {"s2_y": lambda p: 0.55 * arch(p), "s3_y": arch, "s4_y": lambda p: 0.4 * arch(p)},
        {"f1_y": both(lift(*ahead, 7.0), up), "ff1_y": both(lift(ahead[0] + 0.04, min(ahead[1] + 0.04, 1.0), 7.0), up), "f3_y": both(lift(*back, 6.0), up), "g2_y": both(lift(back[0] + 0.05, back[1] + 0.06, 6.0), up), "f2_y": both(lift(0.24, 0.62, 5.0), up)},
        {"leaf_y": lift(*ahead, 5.0), "s1_y": lift(*ahead, 4.0)}, how))


# Quanta strada fa con un balzo di corsa (pixel).
SPRING = 372.0


def spring(do, title, s, step, high, fly, touch=0.17, late=0.2, **how):
    """La corsa a balzi: ogni meta' tocca terra per touch del giro, il sedere late dopo il davanti; a terra sta ferma dov'e'."""
    def goes(at):
        def x(p):
            q = (np.asarray(p, float) - at) % 1.0
            u = np.clip((q - touch) / (1 - touch), 0, 1)
            return step * touch * np.where(q < touch, 0.5 - q / touch, -0.5 + u * u * (3 - 2 * u))
        return x
    def jumps(at):
        return lambda p: fly * np.sin(np.pi * np.clip(((np.asarray(p, float) - at) % 1.0 - touch) / (1 - touch), 0, 1))
    face, mid, rear = goes(0.0), goes(0.5 * late), goes(late)
    up, half, down = jumps(0.0), jumps(0.5 * late), jumps(late)
    arch = lambda p: high * np.clip((rear(p) - face(p)) / (0.8 * step * touch), -0.2, 1.2)
    # Il corpo sale tutto insieme (ci sta seduto il domatore); gli anelli ci aggiungono la differenza, i piedini vanno da soli.
    over = lambda how: lambda p: how(p) - half(p)
    do(title, s, loop=True, y=half, **layers(
        {f"{name}_x": face for name in ("s1", "leaf", "f1", "ff1")}, {f"{name}_y": over(up) for name in ("s1", "leaf")}, {"f1_y": up, "ff1_y": up},
        {f"{name}_x": mid for name in ("s2", "s3", "f2")}, {"f2_y": half},
        {f"{name}_x": rear for name in ("s4", "f3", "g2")}, {"s4_y": over(down), "f3_y": down, "g2_y": down},
        {"s2_y": lambda p: 0.55 * arch(p), "s3_y": arch, "s4_y": lambda p: 0.4 * arch(p)}, how))


def clips(r):
    made, do = book(r)
    # Fermo: gli occhi si chiudono, la testa scende, la fiamma con lei... la testa cade: si sveglia di soprassalto, la fiamma fa un balzo. Guarda su: c'e' ancora.
    do("fermo", 6.0, loop=True, **layers(ripple(wave(1.6, 0.0, 2), 0.0), {"leaf_y": "0:0 1.6:-1 3.0:-5 3.4:-6 ^3.46:5 3.8:2 4.6:2 5.4:0", "leaf_giro": "0:0 1.6:3 3.0:9 3.4:12 ^3.46:-9 3.8:-4 4.0:-8 4.8:-8 5.3:0", "leaf_x": "0:0 3.4:3 ^3.46:-3 3.9:0"}, flame("0:0 1.6:-.3 3.0:-.75 3.4:-.85 3.52:.8 3.8:.15 4.6:.2 5.6:0", "0:0 3.0:-8 3.4:-10 3.52:16 3.7:-10 3.9:4 4.2:0")), lid="0:.05 1.0:.3 1.05:.7 1.2:.35 2.2:.6 3.0:.95 3.4:1 3.45:0 4.4:0 4.45:1 4.55:0 5.4:.05")
    # Va: a gobbe. La testa resta dritta e la fiamma si piega all'indietro solo quando il davanti si allunga.
    crawl(do, "cammina", 1.5, 34.0, 24.0, leaf_giro=wave(2.0, 0.2, 1), **flame(wave(0.12, 0.4, 1), lambda p: -9.0 * np.sin(np.pi * np.clip((p % 1.0 - 0.48) / 0.42, 0, 1)) + 3.0), s5=wave(9.0, 0.1, 1), lid=0.2)
    crawl(do, "corre", 0.72, 50.0, 34.0, leaf_giro=wave(3.0, 0.2, 1), **flame(wave(0.2, 0.4, 1, -0.2), lambda p: -16.0 * np.sin(np.pi * np.clip((p % 1.0 - 0.45) / 0.5, 0, 1)) - 6.0), s5=wave(14.0, 0.1, 1), lid=0.0)
    # Corre dietro al domatore: a molla. Atterra col davanti, il sedere lo raggiunge, la gobba lo rilancia; per aria si stende, la fiamma tutta indietro.
    spring(do, "galoppa", 0.34, SPRING, 52.0, 40.0, leaf_giro=wave(7.0, 0.3, 1, 2.0), **flame(wave(0.3, 0.4, 1, -0.4), wave(10.0, 0.1, 1, -30.0)), s5=wave(20.0, 0.1, 1), lid=0.0)
    # Colpisce (l'occhiata): chiude gli occhi. La fiamma si spegne quasi. Li apre: la fiamma esplode, e il colpo gli corre indietro lungo tutti gli anelli.
    do("morde", **layers(front(".12:0 .34:-3 .41:-4 .46:14 .6:9 .8:0"), hump(".34:9 .41:11 .46:-7 .6:-3 .85:0"), ripple(".44:0 .5:9 .58:-3 .68:0", 0.05), {"leaf_giro": ".12:3 .34:11 .41:13 .46:-9 .6:-5 .8:0", "leaf_x": ".34:-3 .46:8 .6:5 .85:0"}, flame(".12:-.2 .34:-1.0 .42:-1.1 .47:1.7 .58:1.1 .8:.2 1.0:0", ".34:0 .46:26 .56:-12 .7:5 .85:0")), lid=".08:0 .13:1 .43:1 .455:-.05 .7:0 .76:1 .84:0")
    # Piomba: una gobba altissima, come una molla... e salta tutto insieme; per aria si stende; atterra di pancia, PLAF, e la fiamma ci mette un attimo a tornare.
    do("piomba", y=".3:0 .44:26 .54:31 .67:0", f1_y=".3:0 .44:24 .54:32 .67:0", ff1_y=".3:0 .44:24 .54:32 .67:0", f2_y=".3:0 .45:20 .55:30 .67:0", g2_y=".3:0 .46:18 .56:30 .67:0", f3_y=".3:0 .47:16 .57:30 .67:0", x=".3:-4 .54:4 .68:9 .92:6 1.2:0", **layers(hump(".12:6 .28:34 .32:36 .42:-14 .58:-12 .67:-6 .78:8 .92:0"), {"leaf_giro": ".28:6 .42:-12 .58:-4 .68:12 .8:-6 .95:-9 1.15:-6 1.3:0", "leaf_y": ".67:0 .7:-5 .78:5 .9:0"}, flame(".28:.4 .42:-.8 .6:-1.0 .7:-1.2 .84:-1.0 .98:.9 1.15:.1 1.35:0", ".42:-30 .58:24 .7:20 .85:-6 1.0:0"), ripple(".67:0 .71:-7 .8:5 .9:0", 0.03)), body_lungo=".66:0 .7:-.13 .8:.03 .92:0", body_largo=".66:0 .7:.07 .8:0", s5=".44:-18 .58:24 .7:-14 .85:6 1.0:0", lid=".3:.2 .5:0 .66:.5 .69:1 .84:.2 .95:0")
    # Soffia: gonfia le guance, china la candela in avanti e ci soffia dietro: la fiamma diventa una lingua.
    do("soffia", **layers(front(".22:7 .3:8 .37:-4 .58:-4 .85:0"), hump(".22:12 .31:14 .38:-5 .58:-2 .85:0"), {"leaf_giro": ".22:-12 .3:-14 .37:24 .58:22 .8:-6 .95:0", "leaf_x": ".3:-4 .37:9 .58:8 .85:0", "leaf_lungo": ".22:.05 .3:.06 .37:-.04 .58:-.02 .75:0", "leaf_largo": ".22:.05 .3:.06 .37:-.03 .6:0"}, flame(".22:-.4 .31:-.6 .38:2.0 .58:1.7 .72:-.6 .9:.1 1.05:0", ".22:-12 .31:-16 .38:46 .58:40 .74:-10 .9:0"), ripple(".31:0 .38:6 .48:-3 .6:0", 0.04)), lid=".22:.7 .32:.8 .37:.3 .58:.3 .7:0")
    # Posa: inclina la testa e lascia colare una goccia di cera. Aspetta che cada. Poi controlla la fiamma.
    do("posa", **layers(front(".16:4 .34:-3 .62:-3 .85:5 1.05:0"), hump(".34:8 .62:9 .9:0"), {"leaf_giro": [".16:-5 .34:19 .5:21 .62:20 .8:-12 .95:-10 1.08:0", ".44~.54:0:1.6:.025"], "leaf_x": ".34:6 .62:6 .9:0"}, flame(".34:-.3 .5:-.4 .62:-.3 .8:.5 1.0:0", ".34:-24 .62:-26 .8:12 1.0:0")), lid=".3:.3 .5:.4 .56:1 .64:.2 .8:0", s5=".34:10 .62:10 .9:0")
    # Chiama: si tira su davanti, con la candela piu' in alto che puo', e fa come un faro: di qua, di la'.
    do("chiama", **layers(front(".12:-4 .3:34 .5:40 .86:42 1.02:-4 1.16:0"), {"s2_x": ".3:4 .86:5 1.1:0", "leaf_giro": ".12:8 .3:-6 .42:-12 .56:7 .72:-12 .86:4 1.05:3 1.2:0", "leaf_x": ".3:-4 .42:-10 .56:3 .72:-10 .86:0 1.1:0"}, hump(".12:8 .3:-4 .86:-4 1.05:4 1.2:0"), flame(".12:-.5 .3:.6 .5:1.0 .86:1.5 1.02:-.4 1.2:0", ".3:-10 .42:14 .56:-14 .72:14 .86:-10 1.05:0")), s5=".3:20 .5:10 .7:22 .86:14 1.1:0", lid=".12:.6 .28:0 1.0:0 1.06:.8 1.15:0")
    # Incita: due gobbe che partono dalla coda e arrivano alla testa: la seconda la fa saltare.
    back_wave = lambda at, much: _all({"s5_giro": 1.6, "s4_y": 0.7, "f3_y": 0.3, "s3_y": 1.0, "s2_y": 1.0, "s1_y": 0.8, "leaf_y": 0.8}, f"{at:.2f}:0 {at + 0.1:.2f}:{much} {at + 0.22:.2f}:{-0.15 * much:.1f} {at + 0.3:.2f}:0", 0.06)
    do("incita", **layers(back_wave(0.06, 13), back_wave(0.56, 20), {"f1_y": ".88:0 1.0:14 1.12:0", "ff1_y": ".88:0 1.0:15 1.12:0", "leaf_giro": ".3:3 .42:-6 .56:4 .86:6 1.0:-13 1.2:-4 1.4:0"}, flame(".4:0 .5:.5 .62:0 .92:-.4 1.06:1.6 1.25:.5 1.45:0", ".46:-8 .6:4 1.0:-14 1.15:10 1.3:0")), lid=".4:0 .45:.6 .55:0 .96:0 1.02:.6 1.22:.6 1.32:0")
    # Colpito: la testa va via, la fiamma quasi si stacca. Un attimo di buio. La guarda: resta accesa? Resta accesa.
    do("colpito", 1.15, **layers(hump(".07:14 .24:10 .5:4 .8:0"), {"leaf_giro": ".06:-17 .18:8 .3:-10 .74:-11 .95:0", "leaf_x": ".06:-9 .3:-5 .8:0", "leaf_y": ".07:5 .18:-3 .34:3 .74:3 .95:0"}, ripple(".06:0 .12:7 .2:-4 .3:0", 0.03), flame(".06:-.8 .16:-1.3 .42:-1.1 .56:-.2 .68:.6 .85:0", ".06:52 .16:-24 .28:14 .4:-6 .55:0")), lid=".04:1 .16:1 .22:0 .74:0 .78:1 .86:0", s5=".07:26 .2:-12 .34:6 .5:0")
    # Schiva: si ritira come una fisarmonica: tutto in un anello solo. Poi si riallunga, un pezzo alla volta.
    do("schiva", **layers(hump("^.1:40 .26:38 .42:-5 .53:0"), _all({"s1_x": 1.0, "leaf_x": 1.0, "f1_x": 1.0, "ff1_x": 1.0}, "^.1:-13 .26:-12 .42:0"), {"leaf_y": "^.1:-3 .26:-3 .42:2 .52:0", "leaf_giro": "^.1:7 .26:6 .42:-5 .53:0", "f1_y": ".04:0 .07:5 .1:0 .28:0 .36:5 .42:0", "ff1_y": ".04:0 .07:5 .1:0 .28:0 .36:5 .42:0"}, flame("^.1:-.9 .26:-.7 .42:.4 .54:0", ".1:34 .26:4 .42:-20 .54:0")), lid="^.08:1 .26:.8 .34:0", s5=".1:22 .28:4 .44:-10 .54:0")
    do("balza", y="0:0 .06:2 .2:15 .36:4 .42:0", f1_y="0:0 .06:4 .2:17 .36:4 .42:0", ff1_y="0:0 .06:4 .2:17 .36:4 .42:0", f2_y="0:0 .08:3 .22:15 .37:4 .43:0", g2_y="0:0 .09:2 .23:14 .38:4 .44:0", f3_y="0:0 .1:2 .24:13 .39:4 .45:0", **layers(hump("0:20 .12:-8 .3:-4 .45:12 .6:0"), {"leaf_giro": "0:5 .12:-8 .3:0 .43:9 .58:0"}, flame("0:.2 .14:-.7 .32:.4 .45:-.7 .6:.2 .69:0", "0:0 .14:-26 .32:18 .45:8 .6:0")), body_lungo=".41:0 .45:-.08 .55:0", s5="0:10 .16:-16 .34:14 .46:-10 .6:0", lid=".38:0 .44:1 .54:0")
    # Cade: si sgonfia dalla coda: un anello dopo l'altro si abbassa. La testa si posa. La fiamma diventa un puntino. Gli occhi, piano.
    do("cade", x=".07:-6 .3:-3 1.0:-3", **layers({"s5_giro": ".07:16 .2:-14 .3:-22 1.0:-22", "s4_y": ".07:5 .22:-9 .3:-7 1.0:-9", "s3_y": ".07:8 .32:-14 .4:-11 1.0:-13", "s2_y": ".07:6 .44:-13 .52:-10 1.0:-12", "s1_y": ".07:5 .3:3 .56:-7 .62:-4 1.0:-6"}, {"leaf_y": ".07:7 .2:2 .36:5 .58:-7 .64:-4 .72:-7 1.0:-7", "leaf_giro": ".07:-14 .2:6 .36:-8 .58:12 .66:7 .76:9 1.0:9", "leaf_x": ".07:-6 .36:-2 .6:4 1.0:4", "leaf_lungo": ".56:0 .62:-.08 .72:-.04 1.0:-.05", "leaf_largo": ".56:0 .62:.05 1.0:.03"}, flame(".07:-.6 .2:.4 .36:-.2 .58:-.9 .66:-.5 1.0:-.7", ".07:40 .2:-18 .36:10 .58:28 .72:4 1.0:6")), f3_x=".2:0 .32:-7 1.0:-7", g2_x=".3:0 .4:-5 1.0:-5", f1_x=".45:0 .58:7 1.0:7", ff1_x=".45:0 .58:8 1.0:8", lid=".05:1 .14:.1 .4:.5 .6:.8 .66:.6 .9:1 1.0:1")
    # Si rialza: un puntino; si riaccende: puf. Gli occhi. Poi si rigonfia, dalla testa alla coda, e con una gobba si rimette a posto.
    made["si_rialza"] = rise(r, made["cade"], 1.5, (0.5, 0.86), **layers(flame(".16:0 .22:.5 .28:.1 .36:0 .42:1.6 .54:.9 .9:1.2 1.1:.3 1.35:0", ".42:0 .5:-10 .6:4 .7:0"), {"leaf_giro": ".44:0 .56:-20 .8:-12 1.05:-3 1.25:0", "leaf_y": ".44:0 .58:11 .8:9 1.0:-2 1.15:0"}, _all({"s1_y": 0.8, "s2_y": 1.0, "s3_y": 1.0, "s4_y": 0.8, "s5_giro": 1.6}, ".52:0 .66:13 .78:4 .9:0", 0.07), hump(".78:0 .98:14 1.12:-4 1.3:0")), lid=".22:0 .26:-.3 .36:0 .44:0 .48:-1 .84:-1 1.0:0 1.05:.9 1.15:0")
    # Stanco: disteso, la fiamma bassa, gli occhi pesanti. Impaurito: tutto raccolto, protegge la fiamma. Pronto: la gobba carica, gli occhi fissi.
    do("stanco", 3.6, loop=True, **layers(ripple(wave(1.8, 0.0, 1, -7.0), 0.0), {"leaf_y": "0:-3 1.8:-5 2.4:-6 2.5:-2 3.0:-3", "leaf_giro": "0:8 1.8:12 2.4:14 2.5:4 3.0:6"}, flame(wave(0.15, 0.1, 1, -1.0), wave(4.0, 0.0, 1, -4.0))), lid="0:.55 1.4:.8 2.4:1 2.5:.3 3.0:.5", s5=-12.0)
    do("teme", 1.0, loop=True, x=lambda p: 0.6 * np.sin(TAU * 14 * p), **layers(hump(34.0), _all({"s1_x": 1.0, "leaf_x": 1.0, "f1_x": 1.0, "ff1_x": 1.0}, -8.0), {"leaf_y": -4.0, "leaf_giro": lambda p: 8.0 + 0.7 * np.sin(TAU * 14 * p)}, flame(lambda p: -1.05 + 0.1 * np.sin(TAU * 5 * p), lambda p: -8.0 + 5.0 * np.sin(TAU * 7 * p))), lid="0:.1 .5:.1 .55:1 .63:.1", s5=18.0)
    do("pronto", 1.0, loop=True, **layers(hump(wave(3.0, 0.0, 1, 24.0)), {"leaf_y": -2.0, "leaf_x": 6.0, "leaf_giro": wave(1.0, 0.0, 1, 4.0)}, flame(wave(0.25, 0.0, 1, 0.7), wave(4.0, 0.1, 1, 6.0))), lid=0.3, s5=wave(9.0, 0.0, 2, 12.0))
    # Contento: due saltelli col davanti. Vinto: su piu' in alto che puo', la fiamma alta, e gli occhi chiusi dalla contentezza.
    do("esulta", **layers(front(".08:-3 .18:15 .3:0 .4:12 .52:0"), hump(".08:7 .18:-3 .3:7 .4:-3 .54:0"), {"leaf_giro": ".08:4 .18:-9 .3:4 .4:-7 .54:0"}, flame(".08:-.3 .2:.8 .3:0 .42:.8 .58:0", ".18:-12 .3:10 .4:-10 .52:0")), lid=".12:0 .17:.7 .46:.7 .56:0", s5=".1:-10 .2:16 .3:-6 .42:14 .56:0")
    do("trionfa", **layers(front(".1:-4 .22:16 .34:0 .44:-4 .58:40 .7:36 .84:40 1.02:0"), hump(".1:8 .22:-3 .34:6 .44:14 .58:-5 .84:-5 1.03:0"), {"leaf_giro": ".1:5 .22:-8 .34:4 .44:7 .58:-14 .7:2 .84:-12 1.03:0", "s2_x": ".44:0 .58:5 .84:5 1.03:0"}, flame(".1:-.4 .24:.7 .36:0 .46:-.6 .6:2.0 .84:1.7 1.04:0", ".22:-12 .34:10 .46:8 .58:-18 .7:12 .84:-10 1.0:0")), lid=".16:0 .2:.7 .32:.3 .5:.3 .56:1 .84:1 .95:0", s5=".1:-10 .24:18 .4:-8 .6:26 .72:10 .84:22 1.02:0")
    do("sussulta", **layers(hump("^.05:18 .18:10 .4:0"), {"leaf_y": "^.05:8 .16:-2 .3:0", "leaf_giro": "^.05:-8 .18:4 .36:0", "leaf_x": "^.05:-6 .3:-3 .5:0", "f1_y": "^.05:7 .14:0", "ff1_y": "^.05:7 .14:0"}, flame("^.05:-.9 .2:.9 .34:.1 .5:0", ".06:28 .18:-16 .32:0")), lid=".07:0 .12:1 .2:0", s5=".06:24 .2:-8 .34:0")
    flicker(made, out=())
    return stride(made, cammina=34.0, corre=50.0, galoppa=SPRING)
