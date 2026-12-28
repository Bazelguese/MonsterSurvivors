"""Silurago: un siluro. Non ondeggia mai: e' una canna di fucile che galleggia. Sta immobile e punta il muso a scattini, come
una torretta; le quattro bobine si accendono una alla volta dalla coda alla testa, e quando sono tutte accese parte. Dritto,
senza una piega. Finito il colpo torna al suo posto a marcia indietro, piano, sempre col muso sul bersaglio."""

import numpy as np

from rig_float import afloat, both, one_after, stride
from rig_four import TAU, book, rise
from rig_moves import RATE, wave

COILS = ("r4", "r3", "r2", "r1")       # dalla coda alla testa


def coils(start, step, line, wide=0.8):
    """Le quattro bobine, una dopo l'altra."""
    made = {}
    for name, text in one_after(COILS, start, step, line).items():
        made.update(both(name, text, wide))
    return made


def dark(clip, name, spans):
    """Un anello spento: da un certo secondo e per quanto. Al suo posto si vede quello senza luce."""
    t = np.arange(len(clip["tracks"]["body.y"])) / RATE
    off = np.any([(t >= start - 1e-6) & (t < start + long) for start, long in spans], 0).astype(float)
    clip["tracks"][f"{name}.via"] = off
    clip["tracks"][f"show_{name}.lungo"] = off


def clips(r):
    made, do = book(r)
    stiff = lambda text: {"s1": text, "s2": text}      # l'ago si flette tutto insieme, poco
    # Fermo: punta, si ferma, punta. Le bobine contano: una, due, tre, quattro. Poi si scaricano insieme e ricomincia.
    do("fermo", 5.0, loop=True, roll="0:0 ^.9:-3 1.82:-3 ^2.0:2 2.82:2 ^3.0:4 3.75:4 ^3.95:0", head="0:0 ^.9:-3 1.86:-3 ^2.03:3 3.78:3 ^4.0:0", tail="0:0 .8:0 .9:9 1.0:-6 1.1:0 1.82:0 1.93:-9 2.05:6 2.16:0 3.75:0 3.86:9 3.97:-5 4.08:0 4.9:0", s3="0:0 .84:0 .94:3 1.06:-1 1.16:0 1.86:0 1.97:-3 2.1:1 2.2:0 3.8:0 3.9:3 4.03:-1 4.14:0 4.9:0", x="0:0 4.24:0 4.38:3 4.55:-3 4.8:0", jaw="0:0 4.2:0 4.34:-12 4.5:-12 4.62:5 4.8:0", lid="0:0 2.4:0 2.46:1 2.53:0 4.3:0 4.36:1 4.46:0", **coils(0.6, 0.9, "0:0 {0}:0 {0.06}:.18 {0.16}:.1 4.3:.1 4.4:.2 4.52:-.05 4.75:0"))
    # Va: un colpo secco di coda, e poi scivola, fermo come un palo.
    do("cammina", 1.2, loop=True, x="0:-1 .1:-6 .26:12 .7:6 1.2:-1", tail="0:0 .09:-20 .19:26 .29:-16 .4:9 .52:-3 .64:0 1.2:0", s3="0:0 .06:-3 .16:5 .26:-4 .38:2 .5:0 1.2:0", roll="0:0 .1:-2 .24:3 .6:1 1.2:0", jaw=-6.0, **coils(0.1, 0.06, "0:0 {0}:0 {0.07}:.15 {0.36}:0 1.2:0"))
    do("corre", 0.4, loop=True, x=wave(2.0, 0.1, 1, 2.0), roll=wave(1.5, 0.0, 1, 4.0), tail=wave(24.0, 0.0, 1), s3=wave(5.0, 0.85, 1), jaw=-12.0, lid=0.25, **{k: v for name, a in zip(COILS, (0.0, 0.2, 0.4, 0.6)) for k, v in both(name, wave(0.07, a, 1, 0.07), 0.8).items()})
    do("galoppa", 0.24, loop=True, x=wave(1.5, 0.1, 1, 5.0), roll=wave(1.5, 0.0, 1, 7.0), tail=wave(22.0, 0.0, 1), s3=wave(5.0, 0.85, 1), jaw=-15.0, lid=0.4, **{k: v for name, a in zip(COILS, (0.0, 0.25, 0.5, 0.75)) for k, v in both(name, wave(0.08, a, 1, 0.1), 0.8).items()})
    # Colpisce: si carica come una molla, il corpo a esse e la coda raccolta... poi una frustata e in due fotogrammi e' in fondo, tutto
    # disteso. Una chiusa di mascelle. Torna in retromarcia, dritto.
    do("morde", x=".1:-10 .24:-34 .34:-42 .39:-43 .455:66 .54:70 .66:60 .8:36 1.08:0", y=".34:-5 .455:3 .6:0", roll=".12:-8 .32:-23 .39:-24 .455:4 .64:3 .82:0", head=".32:-12 .39:-13 .455:7 .56:9 .72:0",
       s1=".12:11 .32:33 .39:35 .455:-4 .56:2 .7:0", s2=".14:12 .32:30 .39:32 .46:-5 .57:3 .72:0", s3=".16:-8 .33:-38 .39:-41 .47:9 .55:-7 .66:3 .78:0", tail=".12:-16 .33:-52 .39:-55 .46:34 .53:-30 .61:18 .7:-8 .82:0",
       **{f"{name}_lungo": ".32:-.09 .39:-.1 .455:.13 .6:.05 .8:0" for name in ("s1", "s2", "s3")}, jaw=".1:-8 .32:-10 .42:12 .49:12 .55:-17 .76:-16 .97:0", lid=".2:.5 .4:.5 .48:0 .54:.6 .66:0", **coils(0.08, 0.075, "{0}:0 {0.06}:.2 .37:.17 .43:.3 .5:-.12 .75:-.12 .95:0"))
    # Piomba: si punta verso il cielo, sale in verticale, si ribalta e viene giu' dritto come un arpione. Si pianta e vibra.
    do("piomba", y=".12:-4 .3:0 .42:16 .54:26 .67:-3 .9:-2 1.06:10 1.25:0", roll=".12:4 .3:-34 .42:-24 .54:20 .64:42 .67:44 .72:39 .76:46 .8:41 .84:44 .92:42 1.12:-4 1.28:0", x=".3:-8 .54:2 .67:12 .92:10 1.2:0", jaw=".3:-12 .6:-15 .67:4 .74:-12 1.0:0", tail=[".3:-10 .42:16 .54:-10 .66:0 1.0:-12 1.12:10 1.25:0", ".68~.88:0:8:.024"], s3=".68~.86:0:3:.024", lid=".62:0 .67:1 .78:0", **coils(0.12, 0.06, "{0}:0 {0.04}:.16 .6:.12 .68:.26 .76:-.12 1.1:0"))
    # Soffia: il colpo vero. Le bobine corrono tre volte sempre piu' in fretta, la bocca e' la volata, e il rinculo lo rimanda indietro tutto d'un pezzo.
    do("soffia", x=".2:2 .33:4 .4:-30 .55:-26 .95:0", roll=".2:1 .33:3 .4:-14 .5:-6 .64:0", jaw=".12:-4 .3:9 .36:10 .5:9 .62:-13 .85:0", head=".33:4 .4:-8 .54:0", lid=".2:.5 .34:.5 .36:1 .44:0", tail=".33:0 .4:-26 .48:18 .56:-10 .66:0", s3=".33:0 .38:-5 .48:3 .6:0", **coils(0.05, 0.03, "{0}:0 {0.04}:.18 {0.09}:.04 .24:.16 .32:.28 .4:-.18 .7:-.1 1.0:0"))
    # Posa: scivola in avanti radente e lascia cadere una bobina di scintille dalla coda alla testa.
    do("posa", y=".2:5 .36:-12 .66:-12 .92:3 1.05:0", x=".22:-18 .36:-12 .66:16 .94:3 1.1:0", roll=".22:12 .36:-2 .5:3 .66:-3 .88:-9 1.05:0", tail=".12:-10 .24:18 .36:-18 .46:10 .56:-6 .66:4 .8:12 .98:0", s3=".24:4 .36:-5 .5:2 .66:0", jaw=".2:-8 .36:3 .66:3 .85:-10 1.0:0", lid=".3:.4 .64:.4 .78:0", **coils(0.36, 0.08, "{0}:0 {0.05}:.32 {0.13}:-.14 .82:-.08 1.0:0"))
    # Chiama: si mette in piedi sulla coda come un'antenna, immobile, e le bobine salgono di corsa lungo il corpo.
    do("chiama", rear=".1:-6 .28:38 .84:38 1.04:-3 1.18:0", y=".1:-4 .28:3 .84:3 1.05:-1 1.2:0", jaw=".28:9 .84:9 1.0:-6 1.15:0", x=".3~.84:0:.8:.022", tail=".1:14 .28:-22 .84:-22 1.04:8 1.18:0", lid=".3:.6 .84:.6 .96:0", **{k: " ".join([f"{0.28 + 0.14 * j + 0.035 * i:.3f}:{v}" for j in range(4) for i, v in [(COILS.index(k[:2]), .02), (COILS.index(k[:2]) + 1, .24 if k.endswith("lungo") else .19), (COILS.index(k[:2]) + 1.9, .02)]] + ["1.1:0"]) for name in COILS for k in (f"{name}_lungo", f"{name}_largo")})
    # Incita: scatta sull'attenti, si accende tutto, e da' due colpi a vuoto: clac, clac.
    do("incita", roll=".2:5 .5:5 .59:-16 .75:-14 .84:-2 .94:-15 1.1:-12 1.28:0", x=".2:-5 .5:-6 .57:7 .8:4 .84:8 1.0:4 1.3:0", jaw=".5:-4 .58:10 .67:-15 .77:7 .86:-15 1.05:-15 1.25:0", head=".58:-5 .68:4 .78:-3 .86:3 1.1:0", tail=".5:-10 .57:18 .66:-8 .84:12 .95:0", lid=".2:.6 .5:.6 .56:0", **coils(0.12, 0.09, "{0}:0 {0.04}:.14 .52:.14 .57:.28 .64:.08 .82:.08 .86:.24 .95:.05 1.2:0"))
    # Colpito: e' un ago di bussola: gira di lato e torna, gira e torna, sempre meno, finche' ripunta.
    do("colpito", 1.0, roll=".09:-30 .24:20 .37:-13 .52:9 .66:-5 .78:2 .9:0", x=".09:-20 .25:-9 .7:0", jaw=".06:7 .16:-13 .5:0", lid=".04:1 .2:1 .28:0", tail=".1:-26 .24:18 .4:-12 .56:7 .72:0", s3=".07:-5 .22:4 .4:0", **coils(0.04, 0.02, "{0.06}:-.25 {0.15}:.06 {0.26}:-.2 {0.36}:0"))
    # Schiva: la coda frusta, il corpo si piega a molla e si ritrova lontano, basso e disteso; poi risale al suo posto.
    do("schiva", x=".05:6 .14:-58 .3:-55 .52:0", y=".05:6 .14:8 .3:4 .42:3 .52:0", roll=".05:-20 .14:34 .28:27 .41:-6 .52:0", s1=".05:26 .14:-9 .28:-6 .42:0", s2=".05:27 .145:-10 .28:-6 .42:0", s3=".05:-30 .15:12 .24:-6 .36:0", tail=".05:-40 .13:42 .21:-26 .3:12 .42:0", head=".05:-9 .14:-7 .3:-5 .44:0",
       **{f"{name}_lungo": ".05:-.1 .14:.1 .28:.05 .42:0" for name in ("s1", "s2", "s3")}, jaw=".08:-15 .3:-15 .45:0", lid=".08:.5 .3:.3 .42:0", **coils(0.03, 0.02, "{0}:.0 {0.06}:.2 {0.14}:-.14 .32:-.08 .5:0"))
    do("balza", y="0:-3 .1:9 .24:13 .36:4 .42:-4 .5:1 .58:0", roll="0:3 .1:-15 .24:-2 .36:13 .44:3 .56:0", tail="0:-12 .08:20 .18:-10 .3:0 .42:-14 .52:8 .62:0", jaw=-8.0, x="0:-3 .1:3 .42:3 .6:0", lid=".38:0 .43:.8 .52:0", **coils(0.0, 0.05, "{0}:0 {0.04}:.16 {0.16}:0"))
    # Cade: gli anelli sfarfallano e si spengono; senza di loro pesa. Si pianta di muso come un siluro inesploso, resta ritto un
    # attimo, poi si rovescia sul dorso e si affloscia: muso e coda a terra, gli anelli spenti che gli ricadono attorno.
    do("cade", x=".07:-10 .34:12 .5:12 .72:0 1.0:0", y=".09:8 .3:-10 .4:-70 1.0:-70", roll=".09:-20 .2:4 .34:78 .39:84 .44:80 .5:86 .6:126 .7:176 .76:166 .84:171 1.0:170", head=".07:-6 .34:8 .42:-4 .6:0 .7:-8 .77:-13 .84:-7 .92:-10 1.0:-10", jaw=".06:8 .3:4 .36:-21 1.0:-20", lid=".05:1 .13:.3 .3:.4 .37:1 1.0:1",
       s1=".34:6 .42:-5 .6:4 .7:-2 .78:4 1.0:3", s2=".34:9 .43:-9 .6:7 .71:-5 .8:6 1.0:5", s3=".35:14 .44:-14 .6:10 .72:-9 .82:9 1.0:7", tail=".08:14 .3:-12 .37:30 .46:-26 .58:18 .72:-30 .82:24 .9:12 1.0:14",
       r1_y=".4:0 .5:-8 .7:-2 .76:12 .84:6 1.0:8", r2_y=".4:0 .5:-10 .7:-2 .77:12 .85:6 1.0:8", r3_y=".42:0 .52:-12 .7:0 .78:12 .86:6 1.0:8", r4_y=".42:0 .52:-14 .7:0 .79:10 .87:4 1.0:6",
       r1=".7:0 .8:-20 .88:-13 1.0:-16", r2=".7:0 .81:-15 .89:-7 1.0:-10", r3=".7:0 .82:17 .9:9 1.0:12", r4=".7:0 .83:24 .91:16 1.0:19")
    # Si rialza: si riaccende una bobina, e quella parte di corpo si stacca da terra: prima la coda, il muso per ultimo.
    made["si_rialza"] = rise(r, made["cade"], 1.3, (0.42, 0.8), roll=".2:0 .3:-8 .38:4 .66:14 .84:-10 .95:4 1.08:0", y=".3:0 .62:14 .84:5 1.05:0", tail=".12:0 .2:22 .28:-16 .36:24 .5:-20 .66:14 .85:-10 1.0:0", s3=".2:8 .28:-8 .36:10 .5:-6 .7:0", jaw=".6:0 .8:12 .95:12 1.12:0", lid=".5:0 .62:-1 .72:0 .9:0 .96:1 1.03:0", **coils(0.16, 0.14, "{0}:0 {0.07}:.3 {0.15}:.1 {0.3}:.14 .95:.05 1.1:0"))
    # Stanco: pende per la coda, una bobina sola sfarfalla. Impaurito: tutto spento, dritto, indietreggia. Pronto: tutte accese, che ronzano.
    # Stanco: pende per la coda, a muso in giu' ogni tanto si assopisce, e una bobina sola sfarfalla.
    do("stanco", 3.2, loop=True, y="0:-9 1.4:-12 1.9:-15 2.2:-15 2.42:-8 3.2:-9", roll="0:9 1.4:12 1.9:17 2.2:17 2.42:5 2.7:10 3.2:9", head="0:7 1.4:9 1.9:13 2.2:13 2.42:0 2.7:8 3.2:7", s3="0:-7 1.6:-9 2.3:-9 2.5:-4 3.2:-7", tail="0:-22 1.2:-26 2.2:-30 2.44:2 2.62:-28 2.9:-20 3.2:-22", jaw="0:5 1.4:7 2.2:9 2.4:-3 2.7:5 3.2:5", lid="0:.55 1.4:.65 1.8:1 2.2:1 2.34:.05 2.7:.5 3.2:.55", **both("r1", "0:-.12 .95:-.12 1.05:.06 1.15:-.16 1.26:.0 1.38:-.12 2.3:-.12 2.42:.05 2.55:-.12 3.2:-.12"), **both("r2", -0.16), **both("r3", -0.18), **both("r4", -0.2))
    do("teme", 1.0, loop=True, x=lambda p: -14.0 + 1.3 * np.sin(TAU * 13 * p), y=wave(1.5, 0.0, 1, -6.0), roll=wave(2.0, 0.1, 1, -13.0), head=9.0, jaw=lambda p: -10.0 + 4.0 * np.sin(TAU * 8 * p), s3=9.0, tail=wave(7.0, 0.0, 4, 26.0), lid="0:-.1 .55:-.1 .65:.95 .78:-.1 1.0:-.1", **{k: v for i, name in enumerate(COILS) for k, v in both(name, wave(0.03, 0.2 * i, 6, -0.2)).items()})
    do("pronto", 0.8, loop=True, x=lambda p: -7.0 + 0.4 * np.sin(TAU * 14 * p), roll=0.0, jaw=wave(1.5, 0.0, 2, -5.0), tail=wave(5.0, 0.0, 4), lid=0.35, **{k: v for i, name in enumerate(COILS) for k, v in both(name, wave(0.05, 0.25 * i, 2, 0.15), 0.8).items()})
    do("esulta", roll="0:0 .08:8 .22:-30 .4:-27 .6:0", y=".08:-5 .22:10 .4:8 .56:-2 .66:0", jaw=".08:-8 .22:9 .3:9 .38:-15 .5:0", tail=".09:14 .22:-24 .31:18 .4:-12 .5:6 .62:0", s3=".1:3 .24:-5 .36:3 .5:0", lid=".2:0 .27:.8 .4:.8 .5:0", **coils(0.1, 0.05, "{0}:0 {0.06}:.26 {0.15}:.06 .55:0"))
    do("trionfa", roll="0:0 .08:8 .22:-28 .32:-28 .45:14 .6:-48 .84:-46 1.05:0", y=".08:-5 .22:7 .32:6 .45:-8 .6:14 .84:12 1.05:0", x=".32:0 .45:-8 .6:5 .9:0", jaw=".08:-8 .2:9 .28:9 .37:-15 .45:-15 .57:11 .8:10 .89:-15 1.05:0", tail=".09:14 .22:-20 .34:-10 .46:22 .6:-28 .7:-8 .8:-26 .92:4 1.05:0", s3=".34:0 .47:6 .6:-7 .75:0", lid=".55:0 .64:.8 .84:.8 .94:0", **coils(0.1, 0.05, "{0}:0 {0.06}:.22 {0.15}:.06 .45:.06 {0.42}:.06 {0.48}:.3 {0.6}:.1 1.08:0"))
    do("sussulta", x=".09:-20 .26:-15 .6:0", roll=".09:-14 .2:8 .3:-4 .42:0", head=".09:-7 .2:4 .32:0", jaw=".08:8 .18:-14 .4:0", lid=".07:1 .16:1 .26:0", tail=".1:-22 .21:15 .31:-6 .42:0", s3=".1:-4 .22:3 .34:0", **coils(0.03, 0.02, "{0}:0 {0.06}:-.2 {0.14}:.12 {0.24}:-.06 .5:0"))
    # Da a terra gli anelli sono spenti: l'ultimo sfarfallio e' cadendo; rialzandosi si riaccendono uno alla volta.
    for i, name in enumerate(reversed(COILS)):
        dark(made["cade"], name, [(0.1 + 0.05 * i, 0.04), (0.19 + 0.05 * i, 0.05), (0.3 + 0.05 * i, 9.0)])
    for i, name in enumerate(COILS):
        dark(made["si_rialza"], name, [(0.0, 0.16 + 0.14 * i), (0.2 + 0.14 * i, 0.04)])
    afloat(made, 12.0, bob=0.8)
    return stride(made, cammina=110.0, corre=240.0, galoppa=300.0)
