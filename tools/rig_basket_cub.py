"""La stella canestro piccola: una stellina che si dondola, si appallottola e si riapre. Il musetto resta sempre dritto, anche quando lei gira.
hit = si chiude a pugno e si spalanca addosso: un abbraccio a stella; leap = salta appallottolata e atterra di pancia, tutta aperta; cast = gira come una
trottola e i riccioli lanciano una girandola sola; place = pesta il piedino e lascia un'impronta a stella; call = saluta coi riccioli;
help = batte le mani sopra la testa; hurt = rotola all'indietro; dodge = si schiaccia come una frittella; corre a pulsazioni, chiusa e aperta, e per andare forte fa la ruota;
fall = si appallottola, rotola e si apre molle come una stella posata."""

import numpy as np

import rig_basket as bk
from rig_basket import Wave
from rig_four import TAU, WHEN, Four, gait, gently, rise

PETALS = "pqrt"


def wheel_low(solid, heart):
    """Quanto sta in basso la stella girata di ogni grado, girando attorno al suo mezzo (y in su, dal mezzo)."""
    from rig_core import RES
    ys, xs = np.nonzero(solid[::6, ::6])
    x, y = xs * 6 / RES - heart[0], heart[1] - ys * 6 / RES
    a = np.radians(np.arange(361))
    return np.array([(x * np.sin(k) + y * np.cos(k)).min() for k in a])


def clips(bones, arms, effects, lids, solid, heart):
    r = Four(bones, hip=(190, 214), shoulder=(56, 212), middle=heart)
    when = {**WHEN, "cade": (1.5, (0.35,))}
    ring = [(heart[0] + 57 * np.cos(a), heart[1] + 57 * np.sin(a)) for a in np.arange(0, TAU, TAU / 14)]
    st = bk.Star(r, bones, arms, when, [(p, {"body": 1.0}) for p in ring], effects, lids=lids)
    st.free = ("galoppa", "trionfa")
    do = st.do
    p, q, r_, t, w = (arms[k] for k in "pqrtw")
    rest = {k: a.pose() for k, a in arms.items()}
    wide = {"p": p.pose(14, [], 0.16, long=1.1, fat=1.06), "q": q.pose(-8, [], 0.16, long=1.1, fat=1.06), "r": r_.pose(-16, [(1, 5, -14)], 0.16, long=1.12, fat=1.06), "t": t.pose(-26, [], 0.12, long=1.12, fat=1.08), "w": w.pose(-6, [], 0.15)}
    fist = {"p": p.pose(-30, [(1, 5, -50)], -0.3, fat=0.9), "q": q.pose(26, [(1, 6, 70)], -0.35), "r": r_.pose(34, [(1, 6, 74)], -0.35), "t": t.pose(34, [(1, 4, 30)], -0.3, fat=0.9), "w": w.pose(10, [(1, 4, 40)], -0.3)}
    limp = {"p": p.line([(86, 134), (52, 128), (18, 160), (-6, 208), (-26, 246)], keep=5, curl=0.85, long=1.08, fat=1.1), "q": q.line([(126, 134), (170, 112), (214, 138), (242, 196), (262, 244)], keep=6, curl=0.85, long=1.08, fat=1.1), "r": r_.line([(156, 134), (196, 144), (226, 186), (244, 236), (276, 248)], keep=6, curl=0.85, long=1.08, fat=1.1),
            "t": t.line([(72, 168), (46, 196), (22, 222), (-4, 244)], keep=4, curl=0.85, long=1.08, fat=1.1), "w": w.pose(-10, [], 0.15)}
    # Tutte insieme: la stessa posa al suo momento, con un attimo di ritardo da un braccio all'altro.
    both = lambda beats, lag=0.05, late=0.0, order="qprtw", waves=None: {k: {"poses": [(at + (late * i if 0 < at < beats[-1][0] else 0), pose[k]) for at, pose in beats], "lag": lag, "waves": (waves or {}).get(k, ())} for i, k in enumerate(order)}
    turned = lambda pose, much: {k: v.plus(much if np.isscalar(much) else much.get(k, 0)) for k, v in pose.items()}
    breeze = {k: [Wave("curl", 0.12, 2, 0.17 * i, 0.3), Wave("sway", 8 * s, 2, 0.17 * i + 0.1, 0.3)] for i, (k, s) in enumerate((("p", 1), ("q", 1), ("r", -1), ("t", 1), ("w", -0.6)))}
    def sink(clip, how):
        """I due piedini piu' lontani poggiano piu' in su: quando il cuscino si schiaccia scendono con lui."""
        from rig_four import curve
        for foot, much in (("ff", 1.0), ("hn", 0.8)):
            clip["tracks"][f"{foot}.y"] = clip["tracks"][f"{foot}.y"] - much * np.asarray(curve(clip["seconds"], how, clip["loop"]), float)
        return clip

    def turns(clip, start, whole):
        """Dopo un giro intero i piedi tornano a posto al giro dopo (whole gradi), non srotolandosi all'indietro."""
        t, share = clip["tracks"], clip["carried_"]
        at = np.linspace(0, clip["seconds"], len(t["body.giro"]))
        for foot in ("fn", "ff", "hn"):
            t[f"{foot}.giro"] = t[f"{foot}.giro"] + np.where(at > start, whole * (1 - share[foot]), 0.0)
        return clip

    # Ferma: si dondola da una parte e dall'altra come una barchetta, e il musetto si guarda attorno.
    do("fermo", 5.0, loop=True, roll=lambda p: 5 * np.sin(TAU * p) + 3.4 * np.sin(TAU * 2 * p + 1.1), y=lambda p: 1.1 * np.sin(TAU * 3 * p) + 1.1 * np.sin(TAU * p + 2), squash=lambda p: 0.022 * np.sin(TAU * 3 * p + 0.5), face_giro=lambda p: -5 * np.sin(TAU * p), face_x="0:0 1.2:0 1.5:5 2.4:5 2.8:-7 4.0:-7 4.4:0 5.0:0", face_y="1.2:0 1.5:2 2.4:2 2.8:-2 4.0:-2 4.4:0",
       lid="1.36:0 1.43:1 1.5:1 1.6:0 3.2:0 3.27:1 3.34:1 3.44:0 5.0:0", arms={k: {"waves": breeze[k]} for k in arms})

    # Cammina: in punta di braccia, dondolando tutta: un piedino, poi l'altro.
    walk = gait(r, 0.9, (0.0, 0.5, 0.25), 0.6, 30, 12, curl=12, roll=lambda p: 11 * np.sin(TAU * (p + 0.1)), y=lambda p: 4 * np.abs(np.sin(TAU * (p + 0.1))), x=lambda p: 3 * np.sin(TAU * p), squash=lambda p: 0.03 * np.cos(TAU * 2 * p), face_giro=lambda p: -9 * np.sin(TAU * (p + 0.1)))
    st.keep("cammina", walk, {k: {"waves": [Wave("sway", 20 * s, 1, h, 0.3), Wave("curl", 0.12, 1, h, 0.3)]} for k, s, h in (("p", 1, 0.0), ("q", 1, 0.1), ("r", 1, 0.2), ("t", -1, 0.0), ("w", 0.5, 0.3))})

    # Corre a pulsazioni: si chiude e si spalanca, e ogni volta schizza avanti.
    lean = {"p": -26, "q": -34, "r": -10, "t": 18, "w": 6}
    do("corre", 0.62, loop=True, stride=330, y=".0:0 .06:-6 .14:4 .28:34 .4:26 .52:2 .62:0", squash=".0:.12 .06:.2 .16:-.16 .3:-.06 .42:-.02 .52:.06 .62:.12", roll=".0:6 .16:-9 .3:4 .46:13 .62:6", face_giro=".0:-4 .16:6 .3:-3 .46:-9 .62:-4", face_x=6, x=".0:0 .16:7 .34:2 .62:0",
       front=".0:0 .1:0 .16:1 .44:1 .5:0 .62:0", back=".0:0 .1:0 .16:1 .44:1 .5:0 .62:0", fn_x=".0:0 .1:-14 .2:-10 .34:10 .46:12 .52:12 .62:0", ff_x=".0:0 .1:-14 .2:-8 .34:12 .46:12 .52:12 .62:0", hn_x=".0:0 .1:-14 .2:-18 .34:8 .46:12 .52:12 .62:0", fn_g=".1:0 .2:20 .34:-16 .5:0", ff_g=".1:0 .2:20 .34:-16 .5:0", hn_g=".1:0 .2:-20 .34:14 .5:0",
       arms=both([(0, fist), (0.06, fist), (0.2, turned(wide, lean)), (0.32, turned(wide, lean)), (0.5, fist), (0.62, fist)], 0.04, 0.0))

    # Galoppa: la ruota. Il musetto resta dritto in mezzo.
    low = wheel_low(solid, heart)
    s = 0.62
    n = int(round(s * 60)) + 1
    angle = np.linspace(0, 360, n)
    up = -np.interp(angle, np.arange(361), low)      # quanto deve stare alto il mezzo perche' la punta piu' bassa tocchi
    from rig_basket import smoothed
    up = np.maximum(smoothed(np.concatenate([up[-9:-1], up, up[1:9]]), 7)[8:-8], up - 3)
    base = 253.0 - heart[1]
    spin = lambda p: 360 * np.asarray(p)
    do("galoppa", s, loop=True, stride=640, tumble=1, front=1, back=1, roll=spin, y=lambda p: np.interp(np.asarray(p) * 360, angle, up) - base, face_giro=lambda p: -360 * np.asarray(p) + 6 * np.sin(TAU * np.asarray(p)), face_x=2, face_y=1, lid=0.0,
       arms={k: {"poses": [(0, arms[k].pose(0, [], -0.12))], "waves": [Wave("sway", -9, 1, 0.1 * i, 0.2)]} for i, k in enumerate("pqrtw")})
    for name, v in st.made["galoppa"]["tracks"].items():      # il giro si chiude a 360, non torna a zero
        if name.endswith(".giro") and abs(v[-1] - v[-2]) > 180:
            v[-1] -= 360 * np.sign(v[-1] - v[-2])

    # Morde: si chiude a pugno, si butta avanti e si spalanca di botto: l'abbraccio a stella, poi stringe.
    grab = {"p": p.line([(86, 134), (48, 118), (6, 122), (-34, 134)], keep=5, curl=0.85, long=1.08, fat=1.1), "q": q.line([(126, 134), (112, 78), (62, 52), (8, 62)], keep=6, curl=0.85, long=1.08, fat=1.1), "r": r_.pose(-18, [(1, 5, -16)], 0.16, long=1.15, fat=1.06), "t": t.line([(72, 168), (34, 176), (0, 178), (-28, 172)], keep=4, curl=0.85, long=1.08, fat=1.1), "w": w.pose(-14, [], 0.15)}
    squeeze = {"p": p.line([(86, 134), (46, 122), (14, 134), (4, 156)], keep=5, curl=0.9, long=1.08, fat=1.1), "q": q.line([(126, 134), (108, 82), (62, 66), (22, 88)], keep=6, curl=1, long=1.08, fat=1.1), "r": r_.pose(8, [(1, 5, 20)], -0.1), "t": t.line([(72, 168), (38, 184), (12, 182), (0, 168)], keep=4, curl=0.9, long=1.08, fat=1.1), "w": rest["w"]}
    do("morde", x=".14:-4 .33:-20 .455:40 .55:36 .7:28 .86:8 1.06:0", y=".2:-4 .33:-6 .4:16 .46:9 .54:2 .62:4 .7:0 .86:6 1.0:0", squash=".2:.1 .33:.17 .4:-.1 .46:-.16 .54:.02 .62:.1 .74:.05 .9:-.04 1.06:0", roll=".33:-16 .455:14 .56:9 .7:13 .86:-5 1.06:0", face_giro=".33:10 .455:-10 .7:-9 .86:4 1.06:0", face_x=".33:-3 .455:-3 .7:2 1.0:0",
       front=".3:0 .37:1 .48:1 .52:.6 .74:.6 .84:1 .92:0", back=".3:0 .37:1 .48:1 .52:.6 .74:.6 .84:1 .92:0", fn_x=".2:-10 .33:-16 .455:16 .6:6 .8:0", ff_x=".2:-16 .33:-22 .455:22 .6:10 .8:0", hn_x=".2:12 .33:18 .455:-18 .6:-6 .8:0", fn_g=".33:0 .455:-22 .6:0", ff_g=".33:0 .455:-26 .6:0", hn_g=".33:0 .455:20 .6:0",
       lid=".2:0 .28:.4 .4:.3 .455:0 .56:0 .62:1 .78:1 .88:0", arms=both([(0, rest), (0.28, fist), (0.35, fist), (0.45, grab), (0.52, grab), (0.62, squeeze), (0.78, squeeze), (1.12, rest)], 0.03))

    # Piomba: salta tutta chiusa, in cima si apre, e atterra di pancia larga larga; poi rimbalza come gelatina.
    flat = {"p": p.line([(86, 134), (46, 140), (4, 172), (-34, 214)], keep=5, curl=0.85, long=1.08, fat=1.1), "q": q.line([(126, 134), (150, 92), (194, 72), (238, 84)], keep=6, curl=0.85, long=1.08, fat=1.1), "r": r_.line([(156, 134), (198, 146), (238, 178), (276, 216)], keep=6, curl=0.85, long=1.08, fat=1.1), "t": t.line([(72, 168), (36, 188), (4, 214), (-30, 238)], keep=4, curl=0.85, long=1.08, fat=1.1), "w": w.pose(-16, [], 0.16, long=1.1)}
    do("piomba", y=".16:-10 .3:-14 .4:44 .52:70 .6:58 .68:-2 .76:-26 .88:-12 .98:-16 1.1:-4 1.3:0", x=".3:-10 .42:7 .53:-5 .68:14 .8:4 .92:11 1.2:0", squash=".16:.16 .3:.26 .38:-.2 .5:-.04 .62:-.12 .68:.18 .76:.4 .88:.2 .98:.27 1.1:.04 1.2:-.03 1.35:0", roll=".3:-8 .42:14 .53:-9 .64:6 .74:-6 .88:6 1.02:-4 1.2:0", face_giro=".3:5 .42:-11 .53:7 .64:-4 .74:4 .88:-4 1.02:3 1.2:0", face_y=".3:-4 .5:4 .68:6 .76:-2 1.1:0",
       front=".3:0 .36:1 .62:1 .69:0", back=".3:0 .36:1 .62:1 .69:0", fn_x=".3:-8 .5:-12 .66:24 .9:24 1.12:0", ff_x=".3:-10 .5:-22 .66:20 .9:20 1.12:0", hn_x=".3:8 .5:18 .66:-26 .9:-26 1.12:0", fn_g=".4:20 .6:-20 .7:0", ff_g=".4:24 .6:-30 .7:0", hn_g=".4:-20 .6:26 .7:0", fn_y=".9:0 1.0:8 1.12:0", hn_y=".95:0 1.05:8 1.16:0",
       lid=".6:0 .68:1 .84:1 .96:0", arms=both([(0, rest), (0.24, fist), (0.48, fist), (0.6, turned(wide, {"p": -10, "q": 6, "r": 14})), (0.68, flat), (0.94, flat), (1.36, rest)], 0.05))

    sink(st.made["piomba"], ".62:0 .72:12 .98:10 1.1:0")
    # Soffia: si avvita all'indietro, gira come una trottola, e i riccioli lanciano la girandola.
    twirl = {k: v.pose(-10 if k != "t" else -20, [], 0.18, long=0.96, fat=1.04) for k, v in arms.items()}
    do("soffia", tumble=".0:0 .1:1 .95:1 1.05:0", roll="0:0 .2:-52 .24:-54 .34:70 .5:330 .68:566 .86:704 .98:726 1.08:720 1.15:720", face_giro="0:0 .2:46 .24:48 .34:-66 .5:-326 .68:-560 .86:-698 .98:-722 1.08:-720 1.15:-720", y=".2:8 .3:48 .5:64 .76:62 .9:14 1.0:-5 1.1:0", x=".2:-14 .34:10 .5:2 .8:0", squash=".2:.1 .34:-.05 .9:0 1.0:.1 1.12:0",
       front=".02:0 .1:1 .94:1 1.02:0", back=".02:0 .1:1 .94:1 1.02:0", face_x=".2:-4 .34:-3 .8:-2 1.0:0", lid=".18:.5 .3:0",
       arms=both([(0, rest), (0.2, turned(fist, -8)), (0.32, twirl), (0.8, twirl), (1.1, rest)], 0.04),
       effects=[("disk", 0.33, 1.0, ".33:10 .44:-16 .62:-52 1.0:-230", ".33:120 .5:134 1.0:140", ".33:.3 .46:.9 .6:1.2 1.0:1.25", ".33:0 1.0:560")])
    turns(st.made["soffia"], 0.5, 720.0)

    # Posa: alza il piedino, lo pesta, e sotto resta un'impronta a stella; le batte le mani.
    do("posa", ff_y=".08:0 .24:44 .3:42 .35:0", ff_x=".24:12 .35:14 .5:14 .64:-6 .8:0", ff_g=".24:-26 .35:0 .5:0 .58:-14 .7:0", roll=".22:-15 .35:13 .46:9 .62:-5 .8:0", y=".22:4 .35:-5 .45:-1 .8:0", squash=".22:-.05 .35:.12 .46:.02 .56:.05 .8:0", face_giro=".22:12 .35:-9 .46:-6 .62:3 .8:0", face_x=".22:4 .35:8 .7:8 .9:0", face_y=".35:-5 .7:-5 .9:0",
       lid=".56:0 .62:1 .7:1 .78:0", arms={"p": {"poses": [(0, rest["p"]), (0.24, p.pose(-26, [], -0.2)), (0.36, p.pose(26, [], 0.14)), (0.62, p.pose(-34, [], 0.0)), (0.74, p.pose(-14)), (0.84, p.pose(-34)), (1.1, rest["p"])], "lag": 0.05}, "q": {"poses": [(0, rest["q"]), (0.24, q.pose(-18, [], 0.2)), (0.36, q.pose(16, [], -0.2)), (0.62, q.pose(34, [(1, 6, 20)])), (0.74, q.pose(12)), (0.84, q.pose(34, [(1, 6, 20)])), (1.12, rest["q"])], "lag": 0.05},
                                               "r": {"poses": [(0, rest["r"]), (0.24, r_.pose(-22)), (0.38, r_.pose(20, [], -0.2)), (0.8, rest["r"])], "lag": 0.08}, "t": {"poses": [(0, rest["t"]), (0.24, t.pose(-30, [], 0.2)), (0.36, t.pose(20)), (0.8, rest["t"])], "lag": 0.06}},
       effects=[("seed", 0.33, 1.15, 17, 252, ".33:.6 .4:1.35 .48:1.0 .56:1.12 .7:1.05 1.15:1.05", "0:0")])

    # Chiama: si tira su e saluta coi riccioli di sopra, uno di qua e uno di la', dondolandosi forte.
    wave = lambda sgn: {"p": p.pose(sgn * 26, [(1, 5, sgn * 24)], 0.12 - 0.1 * sgn), "q": q.pose(sgn * 24, [(1, 6, sgn * 30)], 0.12 + 0.1 * sgn), "r": r_.pose(12 + sgn * 18, [], 0.2), "t": t.pose(-14 - sgn * 16, [], 0.2), "w": rest["w"]}
    do("chiama", y=".12:-8 .28:12 .42:3 .56:10 .7:2 .84:9 .98:-3 1.12:0", squash=".12:.14 .28:-.12 .42:-.02 .56:-.1 .7:-.02 .84:-.08 .98:.06 1.12:0", roll=".12:0 .28:13 .56:-14 .84:12 1.12:0", face_giro=".28:-8 .56:9 .84:-7 1.12:0", face_y=".28:5 .84:4 1.12:0", ff_y=".14:0 .28:0 .5:14 .62:10 .7:0", hn_y=".16:0 .28:14 .38:8 .46:0 .74:0 .84:12 .96:0",
       lid=".6:0 .66:1 .74:1 .82:0", arms=both([(0, rest), (0.12, fist), (0.28, wave(1)), (0.56, wave(-1)), (0.84, wave(1)), (1.2, rest)], 0.09))

    # Incita: batte i riccioli sopra la testa, due volte e poi una forte, saltellando.
    hands, open_ = {"p": p.pose(-40, [(1, 5, -28)], 0.14), "q": q.pose(36, [(1, 6, 34)], 0.2), "r": r_.pose(14), "t": t.pose(-16), "w": rest["w"]}, {"p": p.pose(12, [], 0.2), "q": q.pose(-12, [], 0.2), "r": r_.pose(-8), "t": t.pose(8), "w": rest["w"]}
    do("incita", y=".1:-4 .2:6 .3:-3 .42:6 .52:-3 .7:-8 .84:16 .98:-5 1.12:0", squash=".1:.05 .2:-.05 .3:.07 .42:-.05 .52:.07 .7:.12 .84:-.1 .98:.1 1.12:0", x=".2:3 .42:-3 .7:-4 .9:6 1.2:0", roll=".7:-6 .86:8 1.2:0", face_y=".2:3 .52:3 .84:5 1.1:0", front=".74:0 .78:1 .92:1 .97:0", back=".74:0 .78:1 .92:1 .97:0", face_giro=".7:4 .86:-6 1.2:0",
       lid=".18:0 .24:.7 .34:0 .8:0 .86:1 1.0:1 1.1:0", arms=both([(0, rest), (0.12, open_), (0.22, hands), (0.34, open_), (0.44, hands), (0.68, turned(open_, {"p": 14, "q": -14, "r": -14, "t": -20})), (0.86, hands), (1.0, hands), (1.36, rest)], 0.03))

    # Colpita: rotola all'indietro coi riccioli per aria, e torna su come un misirizzi. Sorride lo stesso.
    fling = {"p": p.pose(34, [(1, 5, 30)], 0.15), "q": q.pose(40, [(1, 6, 30)], 0.18), "r": r_.pose(30, [(1, 5, 20)], 0.18), "t": t.pose(-34, [], 0.12), "w": w.pose(20, [], 0.15)}
    do("colpito", 0.8, tumble=".04:0 .1:1 .5:1 .62:0", roll=".06:-10 .2:-78 .3:-62 .44:16 .56:-9 .68:4 .8:0", face_giro=".06:4 .2:44 .3:38 .44:-12 .56:7 .8:0", x=".07:-12 .2:-26 .34:-14 .5:2 .8:0", y=".05:8 .12:20 .22:17 .32:8 .44:5 .54:-3 .7:0", squash=".05:.24 .13:-.12 .24:.16 .36:-.04 .5:.08 .66:0", front=".04:0 .1:1 .44:1 .54:0", back=".04:0 .1:1 .44:1 .54:0", face_x=".08:-8 .3:-6 .5:3 .8:0",
       lid=".03:1 .36:1 .46:0", eye_near_lungo=".42:0 .48:.08 .7:0", eye_far_lungo=".42:0 .48:.08 .7:0", arms=both([(0, rest), (0.1, fling), (0.26, turned(fling, -14)), (0.46, turned(rest, {"p": -24, "q": -28, "r": -20, "t": 18, "w": -8})), (0.6, turned(rest, 8)), (0.8, rest)], 0.05))

    # Schiva: si schiaccia a frittella e lascia passare il colpo sopra la testa.
    pancake = {"p": p.line([(86, 134), (44, 150), (2, 176), (-32, 188)], keep=5, curl=0.85, long=1.08, fat=1.1), "q": q.line([(126, 134), (170, 116), (216, 128), (252, 160)], keep=6, curl=0.85, long=1.08, fat=1.1), "r": r_.line([(156, 134), (200, 150), (244, 176), (282, 186)], keep=6, curl=0.85, long=1.08, fat=1.1), "t": t.pose(16, [], 0.12), "w": w.pose(-12, [], 0.12)}
    do("schiva", y=".05:4 .13:-34 .32:-32 .42:8 .5:-2 .55:0", x=".05:4 .13:-18 .21:-9 .3:-21 .4:-5 .5:0", squash=".05:-.06 .13:.5 .3:.46 .42:-.12 .5:.04 .55:0", fn_x=".13:16 .32:16 .46:0", ff_x=".13:14 .32:14 .46:0", hn_x=".13:-26 .32:-26 .46:0", face_y=".13:-3 .32:-2 .5:0", roll=".05:6 .13:-5 .2:4 .28:-4 .36:4 .44:-5 .55:0", eye_near_lungo=".13:.08 .3:.08 .44:0", eye_far_lungo=".13:.08 .3:.08 .44:0", arms=both([(0, rest), (0.13, pancake), (0.3, pancake), (0.55, rest)], 0.02))

    sink(st.made["schiva"], ".05:0 .13:16 .32:16 .44:0")
    # Balza: indietro a palla, un rimbalzo, e si riapre.
    do("balza", x=".08:4 .22:-9 .34:3 .43:-5 .55:3 .7:0", tumble=".06:0 .14:1 .5:1 .58:0", roll=".08:8 .22:-40 .38:-14 .42:-18 .5:8 .6:-3 .7:0", face_giro=".08:-5 .22:28 .4:12 .5:-6 .7:0", y=".08:-8 .22:36 .34:26 .42:-3 .5:9 .58:-2 .7:0", squash=".08:.18 .2:-.08 .34:0 .43:.22 .52:-.07 .6:.05 .7:0", front=".08:0 .13:1 .4:1 .47:.4 .56:0", back=".08:0 .13:1 .4:1 .47:.4 .56:0", fn_x=".08:0 .22:-14 .44:-6 .56:0", ff_x=".08:0 .22:-20 .44:-8 .56:0", hn_x=".08:0 .22:16 .44:6 .56:0",
       arms=both([(0, rest), (0.12, fist), (0.4, fist), (0.52, turned(wide, 0)), (0.7, rest)], 0.03))

    # Cade: si appallottola, rotola piano all'indietro di un giro, e si apre molle, stesa come una stella posata. Dorme e sorride.
    lying = do("cade", tumble=".1:0 .2:1 .9:1 1.0:0", roll=".1:9 .3:-90 .35:-108 .6:-250 .86:-352 1.0:-366 1.12:-359 1.5:-360", face_giro=".1:-6 .35:104 .6:246 .86:350 1.0:372 1.12:366 1.5:366", x=".1:6 .35:-14 .6:-24 .9:-8 1.5:-6", y=".1:4 .2:14 .26:28 .32:40 .4:43 .48:33 .6:12 .84:2 .98:-20 1.1:-31 1.22:-24 1.5:-26", squash=".1:.08 .35:.04 .8:.02 .98:.2 1.1:.34 1.22:.25 1.5:.29",
              front=".1:0 .2:1 .84:1 .94:0", back=".1:0 .2:1 .84:1 .94:0", fn_x=".2:-10 .8:-10 .98:18 1.5:20", ff_x=".2:-16 .8:-16 .98:18 1.5:20", hn_x=".2:14 .8:14 .98:-26 1.5:-28", fn_g=".9:0 1.02:-10 1.5:-10", face_y=".9:0 1.02:9 1.5:9",
              lid=".05:0 .1:1 .22:1 .3:.4 .8:.6 .98:1 1.5:1", arms={k: {"poses": [(0, rest[k]), (0.18, fist[k]), (0.8, fist[k]), (0.98 + 0.05 * i, limp[k]), (1.5, limp[k])], "lag": 0.09} for i, k in enumerate("qrptw")})
    turns(lying, 0.6, -360.0)
    sink(lying, ".9:0 1.02:17 1.5:16")
    # Si rialza: apre un occhio, si gonfia di colpo e si scrolla.
    lying = {"tracks": {**lying["tracks"], "body.giro": lying["tracks"]["body.giro"] + 360, "face.giro": lying["tracks"]["face.giro"] - 360, **{f"{k}.giro": lying["tracks"][f"{k}.giro"] + 360 for k in ("fn", "ff", "hn")}}, "carried": lying["carried_"]}      # il giro intero non conta piu'
    clip = rise(r, lying, 1.3, leave=(0.3, 0.62), x=".3:0 .42:6 .54:-6 .66:4 .8:-4 1.0:0", y=".5:0 .62:8 .74:-4 .9:0", squash=".5:0 .62:-.12 .74:.08 .9:0", roll=".6:0 .74:9 .86:-8 .98:5 1.1:0", lid="0:0")
    at = np.linspace(0, 1.3, len(clip["tracks"]["body.y"]))
    for name, t0 in (("lid_far", 0.16), ("lid_near", 0.36)):
        clip["tracks"][f"{name}.lungo"] = np.clip(1 - (at - t0) / 0.12, 0, 1)
    st.keep("si_rialza", clip, {k: {"poses": [(0, limp[k]), (0.34, limp[k]), (0.6 + 0.03 * i, wide[k]), (0.8, rest[k].plus(-12)), (0.94, rest[k].plus(9)), (1.2, rest[k])], "lag": 0.07} for i, k in enumerate("qprtw")})

    # --- Umori ---
    # Stanca: sgonfia, i riccioli penzolano a terra, il cuscino va su e giu'.
    sag = {"p": p.line([(86, 134), (56, 118), (26, 140), (10, 186), (0, 232)], keep=5, curl=0.9, long=1.08, fat=1.1), "q": q.line([(126, 134), (160, 100), (204, 110), (230, 156), (238, 206)], keep=6, curl=0.9, long=1.08, fat=1.1), "r": r_.line([(156, 134), (194, 138), (226, 170), (244, 220)], keep=6, curl=0.9, long=1.08, fat=1.1), "t": t.pose(34, [], 0.1), "w": w.pose(-8, [], 0.2)}
    do("stanco", 3.0, loop=True, y=lambda p: -22 + 3.4 * np.sin(TAU * 2 * p) + 1.8 * np.sin(TAU * 4 * p + 1), squash=lambda p: 0.24 + 0.055 * np.sin(TAU * 2 * p + 2.7), roll=lambda p: 2.6 * np.sin(TAU * p) + 2.6 * np.sin(TAU * 3 * p + 0.5), x=lambda p: 2.4 * np.sin(TAU * 3 * p + 1.4), face_giro=lambda p: 6 - 3 * np.sin(TAU * p), face_y=-3, fn_x=9, ff_x=9, hn_x=-12, lid=lambda p: 0.5 + 0.16 * np.sin(TAU * p),
       arms={k: {"poses": [(0, sag[k])], "waves": [Wave("sway", 9, 2, 0.15 * i, 0.3)]} for i, k in enumerate("pqrtw")})
    sink(st.made["stanco"], 12.0)
    # Spaventata: una palla che trema, con gli occhioni fuori.
    shake = lambda much, times, off=0.0: (lambda p: much * np.sin(TAU * (times * p + off)))
    tight_ = {k: v.plus(6 if k in "qr" else -4) for k, v in fist.items()}
    do("teme", 1.6, loop=True, x=[shake(1.0, 14), ".3:0 .4:-6 .9:-6 1.0:0 1.6:0"], y=[-9, shake(0.6, 14, 0.3), ".3:0 .36:5 .42:0 .92:0 .98:4 1.04:0"], squash=lambda p: 0.13 + 0.02 * np.sin(TAU * 2 * p), roll=lambda p: 5 * np.sin(TAU * p), face_giro=lambda p: -5 * np.sin(TAU * p), fn_x=-8, ff_x=-16, hn_x=14, face_x=".3:4 .5:-6 1.0:-6 1.2:4 1.6:4",
       eye_near_lungo=0.12, eye_near_largo=0.16, eye_far_lungo=0.12, eye_far_largo=0.16, arms={k: {"poses": [(0, tight_[k])], "waves": [Wave("sway", 6, 14, 0.2 * i, 0.6), Wave("curl", 0.05, 2, 0.3 * i, 0.3)]} for i, k in enumerate("pqrtw")})
    # Pronta: saltella e fa a pugni coi riccioli, uno dopo l'altro.
    guard, jab_p, jab_q = {"p": p.pose(-6, [], -0.15), "q": q.pose(30, [(1, 6, 24)], -0.2), "r": r_.pose(16, [], -0.2), "t": t.pose(-20), "w": rest["w"]}, p.line([(86, 134), (50, 122), (14, 116)], keep=5, curl=1, long=1.08, fat=1.1), q.line([(126, 134), (104, 80), (54, 60), (14, 70)], keep=6, curl=1, long=1.08, fat=1.1)
    do("pronto", 1.2, loop=True, y=lambda p: -5 + 6 * np.abs(np.sin(TAU * 1.5 * p)) , squash=lambda p: 0.07 - 0.09 * np.abs(np.sin(TAU * 1.5 * p)), x=".3:7 .5:0 .9:9 1.1:0", roll=".12:-4 .3:9 .5:0 .72:-5 .9:11 1.1:0", face_giro=".3:-6 .5:0 .9:-8 1.1:0", face_x=4, lid=0.22, fn_x=4, ff_x=4, hn_x=-6,
       arms={"p": {"poses": [(0, guard["p"]), (0.18, guard["p"].plus(-16)), (0.3, jab_p), (0.42, guard["p"]), (1.2, guard["p"])], "lag": 0.03}, "q": {"poses": [(0, guard["q"]), (0.74, guard["q"].plus(-22)), (0.9, jab_q), (1.04, guard["q"]), (1.2, guard["q"])], "lag": 0.03}, "r": {"poses": [(0, guard["r"])], "waves": [Wave("sway", 14, 3, 0, 0.3)]}, "t": {"poses": [(0, guard["t"])], "waves": [Wave("sway", 12, 3, 0.3, 0.3)]}, "w": {}})
    # Esulta: un salto a stella, spalancata.
    do("esulta", x=".09:-4 .2:5 .28:-3 .36:5 .46:-4 .66:0", y=".09:-9 .2:30 .3:27 .42:4 .5:-7 .58:1 .66:0", squash=".09:.18 .2:-.1 .42:0 .51:.17 .6:-.02 .66:0", roll=".09:-7 .19:9 .26:-7 .34:7 .42:-7 .51:5 .66:0", face_giro=".22:-6 .34:5 .66:0", front=".09:0 .14:1 .4:1 .47:0", back=".09:0 .14:1 .4:1 .47:0", fn_x=".09:0 .22:12 .45:0", ff_x=".09:0 .22:16 .45:0", hn_x=".09:0 .22:-20 .45:0", fn_g=".09:0 .22:-14 .45:0", ff_g=".09:0 .22:-24 .45:0", hn_g=".09:0 .22:20 .45:0",
       lid=".16:0 .22:1 .36:1 .44:0", arms=both([(0, rest), (0.08, fist), (0.2, wide), (0.36, wide), (0.64, rest)], 0.03))
    # Trionfa: un saltello, poi una piroetta intera a braccia aperte, col musetto che resta li' a sorridere.
    do("trionfa", tumble=".4:0 .5:1 .92:1 1.0:0", roll=".09:6 .22:-9 .42:12 .5:18 .72:-190 .92:-352 1.0:-366 1.12:-360", face_giro=".22:7 .42:-9 .5:-14 .72:190 .92:350 1.0:363 1.12:360", y=".09:-9 .21:15 .34:9 .46:-8 .58:62 .68:78 .82:50 .94:2 1.02:-6 1.12:0", squash=".09:.16 .21:-.07 .46:.16 .62:-.07 .92:.02 1.0:.13 1.12:0", x=".21:7 .46:4 .7:-4 .95:2 1.12:0", front=".1:0 .15:1 .36:1 .43:0 .5:0 .55:1 .88:1 .96:0", back=".1:0 .15:1 .36:1 .43:0 .5:0 .55:1 .88:1 .96:0",
       lid=".5:0 .56:1 .84:1 .92:0", arms=both([(0, rest), (0.09, fist), (0.21, wide), (0.44, fist), (0.6, wide), (0.88, wide), (1.1, rest)], 0.03))
    turns(st.made["trionfa"], 0.7, -360.0)
    # Sussulta: si chiude di scatto come un anemone toccato, poi sbircia.
    do("sussulta", y=".06:13 .13:-6 .2:-10 .38:-7 .6:0", squash=".06:-.1 .14:.2 .24:.13 .4:.09 .6:0", x=".07:-6 .3:-4 .6:0", roll=".07:-10 .2:-4 .4:-7 .6:0", face_giro=".07:8 .2:3 .4:6 .6:0", eye_near_lungo=".05:.16 .3:.12 .6:0", eye_near_largo=".05:.2 .3:.16 .6:0", eye_far_lungo=".05:.16 .3:.12 .6:0", eye_far_largo=".05:.2 .3:.16 .6:0", front=".02:0 .05:1 .1:1 .14:0", back=".02:0 .05:1 .1:1 .14:0", fn_x=".14:-8 .4:-6 .6:0", ff_x=".14:-16 .4:-12 .6:0", hn_x=".14:14 .4:10 .6:0", face_x=".2:-3 .3:7 .45:7 .6:0",
       arms=both([(0, rest), (0.06, wide), (0.15, fist), (0.38, fist), (0.6, rest)], 0.02))
    made = st.finish()
    for clip in made.values():      # a occhi chiusi l'occhio sotto non c'e': il suo bordo spunterebbe dalla palpebra
        t = clip["tracks"]
        for eye in ("near", "far"):
            if f"lid_{eye}.lungo" in t:
                t[f"eye_{eye}.via"] = np.where(t[f"lid_{eye}.lungo"] > 0.96, 1.0, 0.0)
    return gently(bk.tidy(made), pronto=0.8)
