"""Silurago: un siluro. Non ondeggia mai: e' una canna di fucile che galleggia. Sta immobile e punta il muso a scattini, come
una torretta; le quattro bobine si accendono una alla volta dalla coda alla testa, e quando sono tutte accese parte. Dritto,
senza una piega. Finito il colpo torna al suo posto a marcia indietro, piano, sempre col muso sul bersaglio."""

import numpy as np

from rig_float import afloat, both, one_after, stride
from rig_four import TAU, book, rise
from rig_moves import wave

COILS = ("r4", "r3", "r2", "r1")       # dalla coda alla testa


def coils(start, step, line, wide=0.8):
    """Le quattro bobine, una dopo l'altra."""
    made = {}
    for name, text in one_after(COILS, start, step, line).items():
        made.update(both(name, text, wide))
    return made


def clips(r):
    made, do = book(r)
    stiff = lambda text: {"s1": text, "s2": text}      # l'ago si flette tutto insieme, poco
    # Fermo: punta, si ferma, punta. Le bobine contano: una, due, tre, quattro. Poi si scaricano insieme e ricomincia.
    do("fermo", 5.0, loop=True, roll="0:0 ^.9:-2.5 1.9:-2.5 ^1.95:1.5 2.9:1.5 ^2.95:3 3.8:3 ^3.85:0", head="0:0 ^.9:-2 1.9:-2 ^1.95:2 3.8:2 ^3.85:0", tail="0:0 .88:0 .93:7 .99:-5 1.06:0 1.93:0 1.98:-7 2.04:5 2.1:0 3.83:0 3.88:7 3.95:-4 4.02:0", jaw="0:0 4.2:0 4.3:-12 4.45:-12 4.55:0", lid="2.4:0 2.46:1 2.53:0 4.3:0 4.36:1 4.44:0", **coils(0.6, 0.9, "{0}:0 {0.05}:.16 {0.12}:.1 4.3:.1 4.36:.18 4.44:-.04 4.6:0"))
    # Va: un colpo secco di coda, e poi scivola, fermo come un palo.
    do("cammina", 1.2, loop=True, x="0:0 .08:-4 .2:9 1.0:-1", tail="0:0 .06:-16 .14:26 .22:-18 .3:8 .4:0", roll="0:0 .2:1.5 .5:0", jaw=-6.0, **coils(0.1, 0.05, "0:0 {0}:0 {0.05}:.12 {0.3}:0"))
    do("corre", 0.4, loop=True, x=2.0, roll=wave(0.8, 0.0, 2, 3.0), tail=wave(24.0, 0.0, 2), s3=wave(3.0, 0.8, 2), jaw=-12.0, lid=0.25, **coils(0.02, 0.09, "0:.04 {0}:.04 {0.05}:.16 {0.1}:.04"))
    do("galoppa", 0.24, loop=True, x=3.0, roll=wave(0.6, 0.0, 1, 5.0), tail=wave(17.0, 0.0, 2), s3=wave(2.0, 0.8, 2), jaw=-15.0, lid=0.4, **{k: v for name, a in zip(COILS, (0.0, 0.25, 0.5, 0.75)) for k, v in both(name, wave(0.08, a, 1, 0.08), 0.8).items()})
    # Colpisce: arretra di precisione mentre le bobine si accendono in fila... e in due fotogrammi e' in fondo. Una chiusa di mascelle. Torna in retromarcia.
    do("morde", x=".1:-3 .2:-7 .3:-14 .39:-15 ^.45:30 .62:28 .76:22 1.06:0", roll=".1:-3 .39:-3 .45:3 .62:1 .8:0", jaw=".1:-8 .39:-8 .43:9 .5:9 ^.56:-15 .74:-15 .95:0", head=".39:-2 .45:3 .56:5 .64:0", tail=".3:4 .4:-10 .45:22 .5:-16 .57:10 .66:0", lid=".2:.45 .42:.45 .5:0", s3=".45:-3 .56:2 .7:0", **coils(0.08, 0.075, "{0}:0 {0.04}:.22 .39:.18 .44:.3 .5:-.12 .75:-.12 .95:0"))
    # Piomba: si punta verso il cielo, sale in verticale, si ribalta e viene giu' dritto come un arpione. Si pianta e vibra.
    do("piomba", y=".12:-4 .3:0 .42:16 .54:26 .67:-3 .9:-2 1.06:10 1.25:0", roll=".12:4 .3:-34 .42:-24 .54:20 .64:42 .67:44 .72:39 .76:46 .8:41 .84:44 .92:42 1.12:-4 1.28:0", x=".3:-8 .54:2 .67:12 .92:10 1.2:0", jaw=".3:-12 .6:-15 .67:4 .74:-12 1.0:0", tail=[".3:-10 .42:16 .54:-10 .66:0 1.0:-12 1.12:10 1.25:0", ".68~.88:0:8:.024"], s3=".68~.86:0:3:.024", lid=".62:0 .67:1 .78:0", **coils(0.12, 0.06, "{0}:0 {0.04}:.16 .6:.12 .68:.26 .76:-.12 1.1:0"))
    # Soffia: il colpo vero. Le bobine corrono tre volte sempre piu' in fretta, la bocca e' la volata, e il rinculo lo rimanda indietro tutto d'un pezzo.
    do("soffia", x=".2:2 .33:3 ^.37:-22 .55:-20 .95:0", roll=".2:1 .33:0 .38:-7 .5:-3 .62:0", jaw=".12:-4 .3:9 .36:10 .5:9 .62:-13 .85:0", head=".33:2 .38:-5 .5:0", lid=".2:.5 .34:.5 .36:1 .44:0", tail=".33:0 .38:-22 .45:16 .53:-10 .64:0", s3=".33:0 .38:-5 .48:3 .6:0", **coils(0.05, 0.03, "{0}:0 {0.02}:.18 {0.06}:.02 {0.12}:.2 {0.15}:.05 .33:.26 .37:-.18 .7:-.1 1.0:0"))
    # Posa: scivola in avanti radente e lascia cadere una bobina di scintille dalla coda alla testa.
    do("posa", y=".2:3 .34:-9 .66:-9 .92:2 1.05:0", x=".22:-12 .34:-9 .64:10 .92:2 1.1:0", roll=".22:5 .34:0 .64:0 .85:-4 1.02:0", tail=".24:12 .32:-10 .4:0 .8:8 .95:0", jaw=-3.0, lid=".3:.4 .64:.4 .78:0", **coils(0.34, 0.08, "{0}:0 {0.03}:.3 {0.09}:-.1 .8:-.06 1.0:0"))
    # Chiama: si mette in piedi sulla coda come un'antenna, immobile, e le bobine salgono di corsa lungo il corpo.
    do("chiama", rear=".1:-6 .28:38 .84:38 1.04:-3 1.18:0", y=".1:-4 .28:3 .84:3 1.05:-1 1.2:0", jaw=".28:9 .84:9 1.0:-6 1.15:0", x=".3~.84:0:.8:.022", tail=".1:14 .28:-22 .84:-22 1.04:8 1.18:0", lid=".3:.6 .84:.6 .96:0", **{k: " ".join([f"{0.28 + 0.14 * j + 0.035 * i:.3f}:{v}" for j in range(4) for i, v in [(COILS.index(k[:2]), .02), (COILS.index(k[:2]) + 1, .24 if k.endswith("lungo") else .19), (COILS.index(k[:2]) + 1.9, .02)]] + ["1.1:0"]) for name in COILS for k in (f"{name}_lungo", f"{name}_largo")})
    # Incita: scatta sull'attenti, si accende tutto, e da' due colpi a vuoto: clac, clac.
    do("incita", roll=".2:5 .5:5 ^.56:-12 .78:-12 ^.83:-4 .92:-12 1.1:-12 1.28:0", x=".2:-5 .5:-6 .57:7 .8:4 .84:8 1.0:4 1.3:0", jaw=".5:-4 .56:9 ^.64:-15 .78:4 ^.86:-15 1.05:-15 1.25:0", head=".56:-3 .64:3 .78:-3 .86:3 1.1:0", tail=".5:-10 .57:18 .66:-8 .84:12 .95:0", lid=".2:.6 .5:.6 .56:0", **coils(0.12, 0.09, "{0}:0 {0.04}:.14 .52:.14 .57:.28 .64:.08 .82:.08 .86:.24 .95:.05 1.2:0"))
    # Colpito: e' un ago di bussola: gira di lato e torna, gira e torna, sempre meno, finche' ripunta.
    do("colpito", 1.0, roll=".07:-24 .22:18 .37:-13 .52:9 .66:-5 .78:2 .9:0", x=".06:-14 .25:-9 .7:0", jaw=".06:7 .16:-13 .5:0", lid=".04:1 .2:1 .28:0", tail=".08:-22 .24:18 .4:-12 .56:7 .72:0", s3=".07:-5 .22:4 .4:0", **coils(0.04, 0.02, "{0}:-.25 {0.06}:.1 {0.1}:-.25 {0.17}:.05 {0.21}:-.2 {0.36}:0"))
    # Schiva: scatta all'indietro, dritto, come se qualcuno lo avesse tirato per la coda.
    do("schiva", x="^.09:-24 .3:-24 .5:0", roll=".09:0 .16:-2 .3:0", tail=".05:14 .1:-18 .16:10 .24:0", jaw=".08:-15 .3:-15 .45:0", lid=".08:.4 .3:.3 .42:0", **coils(0.02, 0.012, "{0}:.2 {0.06}:-.1 .3:-.08 .48:0"))
    do("balza", y="0:-3 .1:9 .24:13 .36:4 .42:-4 .5:1 .58:0", roll="0:3 .1:-15 .24:-2 .36:13 .44:3 .56:0", tail="0:-12 .08:20 .18:-10 .3:0 .42:-14 .52:8 .62:0", jaw=-8.0, x="0:-3 .1:3 .42:3 .6:0", lid=".38:0 .43:.8 .52:0", **coils(0.0, 0.05, "{0}:0 {0.04}:.16 {0.16}:0"))
    # Cade: le bobine si spengono una alla volta dalla testa alla coda; senza di loro pesa, va giu' di muso e la coda sbatte per ultima.
    dark = {}
    for i, name in enumerate(reversed(COILS)):
        a = 0.08 + 0.07 * i
        dark.update(both(name, f"{a:.2f}:.1 {a + 0.05:.2f}:-.28 {a + 0.1:.2f}:-.14 {a + 0.15:.2f}:-.3 1.0:-.3", 0.7))
    do("cade", x=".06:-7 .3:4 1.0:4", y=".08:4 .34:-3 .46:-10 .52:-7 .6:-11 1.0:-11", roll=".07:-10 .2:6 .34:16 .42:12 .52:-3 .6:2 .7:0 1.0:0", head=".07:-6 .3:0 .42:6 .54:3 1.0:4", jaw=".06:8 .3:4 .42:-6 .56:2 1.0:2", lid=".05:1 .14:.3 .4:.5 .6:1 1.0:1", s3=".3:2 .5:-4 1.0:-4", tail=".08:14 .3:12 .46:16 .56:-14 .64:-6 .74:-10 1.0:-10", **dark)
    # Si rialza: si riaccende una bobina, e quella parte di corpo si stacca da terra: prima la coda, il muso per ultimo.
    made["si_rialza"] = rise(r, made["cade"], 1.3, (0.3, 0.76), roll=".2:0 .34:9 .5:13 .66:8 .8:-4 .9:2 1.02:0", y=".3:0 .6:3 .82:4 1.0:0", tail=".16:0 .22:14 .28:-10 .34:8 .5:0 .85:10 .95:0", jaw=".6:0 .8:-13 1.0:-13 1.15:0", lid=".5:0 .62:-1 .72:0 .9:0 .96:1 1.03:0", **coils(0.16, 0.14, "{0}:0 {0.04}:.5 {0.1}:.24 {0.14}:.42 {0.3}:.3 .95:.05 1.1:0"))
    # Stanco: pende per la coda, una bobina sola sfarfalla. Impaurito: tutto spento, dritto, indietreggia. Pronto: tutte accese, che ronzano.
    do("stanco", 3.2, loop=True, y=wave(1.5, 0.0, 1, -6.0), roll=wave(1.5, 0.2, 1, -6.0), head=wave(1.5, 0.3, 1, 7.0), s3=-4.0, tail=wave(4.0, 0.1, 1, -14.0), jaw=wave(2.0, 0.0, 2, 1.0), lid="0:.45 1.4:.6 1.7:1 2.0:1 2.2:.45", **both("r1", "0:-.12 1.0:-.12 1.05:.08 1.1:-.16 1.17:.02 1.24:-.12 2.5:-.12 2.55:.05 2.62:-.12"), **both("r2", -0.16), **both("r3", -0.18), **both("r4", -0.2))
    do("teme", 1.0, loop=True, x=lambda p: -10.0 + 0.7 * np.sin(TAU * 17 * p), roll=-3.0, jaw=-14.0, tail=lambda p: 5.0 + 4.0 * np.sin(TAU * 8 * p), lid="0:0 .6:0 .65:.9 .72:0", **{k: v for name in COILS for k, v in both(name, -0.2).items()})
    do("pronto", 0.8, loop=True, x=lambda p: -7.0 + 0.4 * np.sin(TAU * 14 * p), roll=0.0, jaw=wave(1.5, 0.0, 2, -5.0), tail=wave(5.0, 0.0, 4), lid=0.35, **{k: v for i, name in enumerate(COILS) for k, v in both(name, wave(0.05, 0.25 * i, 2, 0.15), 0.8).items()})
    do("esulta", roll="^.1:-28 .4:-28 .54:0", y=".1:6 .4:6 .55:0", jaw=".1:9 .3:9 ^.36:-15 .5:0", tail=".1:-14 .2:8 .4:-12 .55:0", lid=".2:0 .25:.8 .4:.8 .5:0", **coils(0.1, 0.05, "{0}:0 {0.03}:.26 {0.12}:.06 .5:0"))
    do("trionfa", roll="^.1:-28 .3:-28 .42:10 ^.52:-46 .86:-46 1.02:0", y=".1:5 .42:-3 .54:10 .86:10 1.02:0", x=".42:-5 .54:3 .9:0", jaw=".1:9 .26:9 ^.32:-15 .5:10 .8:10 ^.87:-15 1.02:0", tail=".1:-14 .3:-12 .42:14 .54:-26 .86:-22 1.02:0", lid=".55:0 .6:.8 .84:.8 .94:0", **coils(0.1, 0.05, "{0}:0 {0.03}:.22 {0.12}:.06 .46:.06 {0.42}:.06 {0.45}:.3 {0.55}:.1 1.05:0"))
    do("sussulta", x="^.06:-13 .26:-10 .6:0", roll=".06:-8 .16:5 .26:-3 .36:0", jaw=".05:6 .14:-14 .4:0", lid=".08:1 .18:0", tail=".06:-16 .16:10 .28:0", **coils(0.03, 0.015, "{0}:-.2 {0.06}:.12 {0.14}:-.06 .5:0"))
    afloat(made, 12.0, bob=0.8)
    return stride(made, cammina=110.0, corre=240.0, galoppa=300.0)
