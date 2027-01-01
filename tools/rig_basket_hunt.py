"""La stella canestro grande: il corpo sta quasi fermo e sorride sempre; le tre braccia grosse sono tre serpenti con la bocca, ognuno guarda per conto
suo e schiocca quando gli pare. hit = tre morsi in fila, l'ultimo il piu' lungo; leap = piomba lei, poi le teste si tuffano una dopo l'altra; cast =
le tre bocche spalancate insieme soffiano una nube sola; place = una sputa un occhio; call = ululano al cielo una dopo l'altra; help = battono i denti a
tempo; hurt = loro urlano, lei no; teme = si nascondono dietro di lei; trionfa = ridono solo le bocche; galoppa = la portano loro, come tre trampoli che
mordono la terra; fall = si afflosciano una alla volta, l'ultima prova ancora a mordere, e lei si addormenta sorridendo."""

import numpy as np

import rig_basket as bk
from rig_basket import Wave
from rig_four import TAU, WHEN, Four, gait, gently, hurried, rise


def clips(bones, arms, effects, lids, jaws):
    r = Four(bones, hip=(186, 236), shoulder=(60, 236), middle=(118, 200))
    when = {**WHEN, "cade": (1.9, (0.35,))}
    ring = [((x, y), {"body": 1.0}) for x, y in ((80, 206), (84, 222), (98, 232), (120, 235), (140, 234), (160, 226))]
    st = bk.Star(r, bones, arms, when, ring, effects, lids=lids)
    st.jaws = tuple(jaws.values())
    m, l, r_ = (arms[k] for k in "mlr")
    M, L, R = (112, 178), (92, 172), (138, 176)
    rest = {k: a.pose() for k, a in arms.items()}
    ml = lambda *p, **o: m.line([M, *p], **o)
    ll = lambda *p, **o: l.line([L, *p], **o)
    rl = lambda *p, **o: r_.line([R, *p], **o)

    def side(much=1.0, turns=1, **poses):
        """Le braccia piccole: ondeggiano sempre un po', ognuna col suo ritardo."""
        out = {k: {"waves": [Wave("sway", w * much, turns, 0.21 * i, 0.3), Wave("curl", 0.10 * much, turns, 0.21 * i + 0.4, 0.3)]} for i, (k, w) in enumerate((("s", 12), ("t", 12), ("u", -12), ("v", 14)))}
        for k, beats in poses.items():
            out[k]["poses"] = [(at, p if isinstance(p, bk.Pose) else arms[k].pose(*p)) for at, p in beats]
        return out

    def do(title, s=None, loop=False, sides=None, m=None, l=None, r=None, **how):
        return st.do(title, s, loop, arms={**{k: {} for k in "stuv"}, **(sides or side(0.7, 1 if loop else 2)), "m": m or {}, "l": l or {}, "r": r or {}}, **how)

    idle = {"m": [Wave("curl", 0.09, 2, 0.0, 0.3), Wave("sway", 11, 2, 0.1, 0.3)], "l": [Wave("curl", 0.10, 2, 0.37, 0.3), Wave("sway", 12, 2, 0.45, 0.3)], "r": [Wave("curl", 0.10, 2, 0.7, 0.3), Wave("sway", -12, 2, 0.8, 0.3)]}

    # Ferma: lei respira e basta. Le teste, una alla volta, si srotolano, guardano ognuna da una parte e schioccano.
    look_l = ll((62, 142), (24, 138), (2, 112), (-8, 86), (-40, 78))
    look_r = rl((160, 138), (204, 128), (232, 98), (250, 78), (286, 82))
    look_m = ml((124, 134), (118, 92), (88, 58), (52, 46), (16, 62))
    do("fermo", 6.4, loop=True, roll="0:0 1.0:0 1.12:1.6 1.45:0 1.66:-1.2 2.1:0 2.9:0 3.02:-1.8 3.4:-.3 3.6:-1.7 4.1:0 4.65:0 4.82:2.2 5.0:.4 5.17:2 5.8:0 6.4:0", sides=side(1.0, 2), squash=lambda p: 0.014 * np.sin(TAU * 3 * p), y=lambda p: 0.6 * np.sin(TAU * 3 * p), top_giro=lambda p: 1.4 * np.sin(TAU * p), lid="2.4:0 2.47:1 2.55:1 2.66:0 5.5:0 5.57:1 5.65:1 5.76:0 6.4:0",
       l={"poses": [(0, rest["l"]), (0.5, rest["l"]), (1.0, look_l), (1.35, look_l.plus(-6, [(6, 13, -26)])), (1.75, look_l.plus(4, [(6, 13, 18)])), (2.25, rest["l"]), (6.4, rest["l"])], "lag": 0.12, "waves": idle["l"], "hunts": [(0.82, 1.98)], "open": ".8:0 1.0:.8 1.1:0 1.5:0 1.62:.9 1.7:0", "munch": "3.0:1 3.2:.4 3.4:1 5.0:1 5.2:.5 5.4:1 6.4:1"},
       r={"poses": [(0, rest["r"]), (2.3, rest["r"]), (2.85, look_r), (3.2, look_r.plus(8, [(7, 13, 22)])), (3.6, look_r.plus(-4, [(7, 13, -24)])), (4.15, rest["r"]), (6.4, rest["r"])], "lag": 0.12, "waves": idle["r"], "hunts": [(2.66, 3.9)], "open": "2.7:0 2.9:.7 3.0:0 3.4:0 3.52:.9 3.62:0", "munch": ".6:1 .8:.4 1.0:1 5.4:1 5.6:.4 5.8:1 6.4:1"},
       m={"poses": [(0, rest["m"]), (3.9, rest["m"]), (4.5, look_m), (4.9, look_m.plus(4, [(8, 14, 30)])), (5.3, look_m.plus(0, [(8, 14, -14)])), (5.95, rest["m"]), (6.4, rest["m"])], "lag": 0.14, "waves": idle["m"], "hunts": [(4.3, 5.68)], "open": "4.3:.2 4.6:.2 4.7:1 4.82:0 5.05:.9 5.17:0", "munch": "1.6:1 1.8:.4 2.0:1 2.6:1 2.8:.5 3.0:1 6.4:1"})

    # Cammina: lei scivola sulle zampe, e una testa le va avanti rasoterra a fiutare, come un cane al guinzaglio.
    sniff = ll((56, 150), (12, 160), (-20, 194), (-52, 222))
    walk = gait(r, 1.0, (0.0, 0.5, 0.36, 0.8), 0.64, 32, 9, curl=10, y=lambda p: 1.2 * np.cos(TAU * 2 * p), roll=lambda p: 1.4 * np.sin(TAU * p), squash=lambda p: 0.015 * np.cos(TAU * 2 * p), top_giro=lambda p: 2.4 * np.sin(TAU * p + 0.6))
    st.keep("cammina", walk, {**side(1.4), "l": {"poses": [(0, sniff)], "waves": [Wave("sway", 34, 1, 0.0, 0.5)], "hunt": 1, "open": ".0:.1 .3:.1 .42:.6 .5:0 .7:.1 1.0:.1"},
                              "m": {"waves": [Wave("sway", 20, 1, 0.2, 0.35), Wave("curl", 0.12, 1, 0.4, 0.3)], "munch": ".5:1 .65:.4 .8:1 1.0:1"}, "r": {"waves": [Wave("sway", -24, 1, 0.6, 0.35), Wave("curl", 0.14, 1, 0.7, 0.3)], "munch": ".1:1 .25:.4 .4:1 1.0:1"}})

    # Da élite: lei avanza composta e sorride; una testa sta dritta sopra come un cobra e guarda chi ha davanti, le altre due gli vanno incontro basse, una per parte, e schioccano a turno.
    cobra = ml((126, 132), (118, 88), (82, 62), (40, 74))
    low = ll((56, 156), (16, 170), (-18, 168), (-52, 176))
    wide = rl((156, 128), (150, 82), (104, 52), (54, 44))
    stalk = gait(r, 0.62, (0.0, 0.5, 0.34, 0.8), 0.5, 52, 15, curl=16, y=lambda p: 2.5 * np.cos(TAU * 2 * p), roll=lambda p: 2.0 * np.sin(TAU * p), squash=lambda p: 0.02 * np.cos(TAU * 2 * p), top_giro=lambda p: 2 + 2.6 * np.sin(TAU * p + 0.6))
    st.keep("incede", stalk, {**side(1.3), "m": {"poses": [(0, cobra)], "waves": [Wave("sway", 12, 1, 0.1, 0.5)], "hunt": 1, "open": ".0:.1 .62:.1"},
                              "l": {"poses": [(0, low)], "waves": [Wave("sway", 24, 1, 0.0, 0.5)], "hunt": 1, "open": ".0:.1 .1:.1 .22:.8 .3:0 .62:.1"},
                              "r": {"poses": [(0, wide)], "waves": [Wave("sway", -20, 1, 0.5, 0.5)], "hunt": 1, "open": ".0:.1 .4:.1 .52:.8 .6:0 .62:.1"}})

    # Corre: le tre teste tirano tutte avanti, tese, e mordono l'aria a turno.
    chase = {"m": ml((104, 138), (66, 104), (18, 90), (-34, 96)), "l": ll((56, 160), (14, 152), (-30, 156), (-74, 170)), "r": rl((140, 132), (104, 92), (52, 62), (0, 56))}
    run = gait(r, 0.5, (0.0, 0.46, 0.3, 0.75), 0.42, 60, 20, curl=22, y=lambda p: 5 + 5 * np.sin(TAU * (2 * p - 0.12)), dive=lambda p: 5 + 2 * np.sin(TAU * p), squash=lambda p: -0.02 + 0.03 * np.sin(TAU * (2 * p + 0.4)), top_giro=lambda p: 5 + 3 * np.sin(TAU * p))
    snap = lambda a: f".0:.15 {a:.2f}:.15 {a + 0.1:.2f}:.9 {a + 0.17:.2f}:0 .5:.15"
    st.keep("corre", run, {**side(1.4, 1, s=[(0, (-30, [], 0.4))], t=[(0, (-40, [], 0.5))], u=[(0, (-36, [], 0.5))], v=[(0, (6, [(1, 9, 20)], 0.6))]),
                           **{k: {"poses": [(0, chase[k])], "waves": [Wave("sway", 26, 1, 0.33 * i, 0.5)], "hunt": 1, "open": snap(0.02 + 0.13 * i)} for i, k in enumerate("lmr")}})

    # Galoppa: la portano loro. Tre trampoli che mordono la terra davanti e la lasciano dietro; lei sta su, ferma, le zampe raccolte.
    UP = 50     # di quanto sta su: le teste arrivano a terra lo stesso
    leg = lambda line, knee, x: line(*((a, b + 0.55 * UP) for a, b in knee), (x, 249 + UP))
    tm = [leg(ml, ((80, 92), (14, 96)), -46), leg(ml, ((90, 88), (40, 92)), 8), leg(ml, ((102, 88), (70, 92)), 62), ml((100, 100), (62, 86), (20, 130), (4, 190))]
    tl = [leg(ll, ((52, 108), (-12, 118)), -66), leg(ll, ((58, 102), (6, 106)), -18), leg(ll, ((66, 100), (28, 104)), 36), ll((64, 114), (22, 102), (-18, 140), (-30, 190))]
    tr = [leg(rl, ((168, 100), (190, 100)), 168), leg(rl, ((176, 102), (216, 106)), 222), leg(rl, ((184, 108), (240, 118)), 276), rl((176, 110), (214, 100), (226, 140), (206, 190))]
    s = 0.66
    step_ = lambda poses, off: sorted([((off + a) % s, p) for a, p in zip((0.0, 0.15, 0.3, 0.5), poses)], key=lambda v: v[0])
    do("galoppa", s, loop=True, stride=660, sides=side(1.8, 1, v=[(0, (10, [], 0.3))]), front=1, back=1, y=lambda p: 50 + 5 * np.sin(TAU * 3 * p), roll=lambda p: 3 * np.sin(TAU * p), top_giro=lambda p: -2 * np.sin(TAU * p), fn_x=lambda p: -12 + 6 * np.sin(TAU * p), ff_x=lambda p: -10 + 6 * np.sin(TAU * (p + 0.3)), hn_x=lambda p: 10 + 6 * np.sin(TAU * (p + 0.6)),
       fn_g=16, ff_g=20, hn_g=-20, fn_y=8, ff_y=10, hn_y=10, hf_y=6,
       **{k: {"poses": step_(p, o * s), "lag": 0.02, "hunt": 1, "open": " ".join(f"{a:.3f}:{v}" for a, v in sorted(((o * s + d) % s, v) for d, v in ((0.0, 0.1), (0.2, 0.0), (0.34, 0.2), (0.56, 0.9))))} for k, p, o in (("m", tm, 0.0), ("l", tl, 0.36), ("r", tr, 0.68))})

    # Morde: tre morsi in fila, da tre strade: basso, dall'alto, e quella di mezzo, la piu' lunga, che scuote.
    back_l, hit_l = ll((74, 134), (72, 100), (96, 76), (76, 50)), ll((56, 158), (12, 172), (-22, 184), (-58, 190))
    back_r, hit_r = rl((168, 130), (186, 86), (170, 46), (134, 36)), rl((134, 112), (84, 70), (24, 74), (-26, 104))
    back_m, hit_m = ml((134, 134), (160, 98), (164, 54), (124, 34)), ml((92, 134), (46, 118), (-6, 126), (-62, 146))
    do("morde", x=".14:-2 .32:-7 .46:11 .6:7 .74:-3 1.0:0", squash=".32:.07 .46:-.05 .6:.02 1.0:0", top_giro=".2:-7 .3:3 .36:-9 .46:16 .6:10 .76:-5 1.05:0", rear=".32:3 .46:-2 .7:2 1.0:0", sides=side(1.0, 2, v=[(0, (0,)), (0.32, (-20, [], -0.2)), (0.47, (30, [], 0.4)), (1.1, (0,))], u=[(0, (0,)), (0.32, (-30,)), (0.47, (34, [], 0.3)), (1.1, (0,))]),
       l={"poses": [(0, rest["l"]), (0.14, back_l), (0.18, back_l), (0.27, hit_l), (0.34, hit_l), (0.52, ll((60, 146), (30, 156), (6, 178), (-22, 194))), (0.78, look_l), (1.12, rest["l"])], "lag": 0.03, "hunts": [(0.1, 0.94)], "open": ".1:.3 .18:1.1 .25:1.1 .285:0 .36:0 .46:.5 .54:0", "head": ".18:0 .27:.18 .4:0"},
       r={"poses": [(0, rest["r"]), (0.22, back_r), (0.27, back_r), (0.365, hit_r), (0.42, hit_r), (0.58, rl((156, 124), (140, 78), (96, 50), (54, 58))), (0.8, look_r), (1.13, rest["r"])], "lag": 0.03, "hunts": [(0.14, 0.96)], "open": ".14:.2 .27:1.1 .345:1.1 .38:0 .5:0 .6:.5 .68:0", "head": ".27:0 .365:.18 .5:0"},
       m={"poses": [(0, rest["m"]), (0.26, back_m), (0.36, back_m.plus(-8)), (0.46, hit_m), (0.53, hit_m.plus(-7)), (0.59, hit_m.plus(6)), (0.65, hit_m.plus(-5)), (0.8, ml((116, 128), (92, 90), (50, 80), (16, 100))), (1.13, rest["m"])], "lag": 0.03, "hunts": [(0.16, 1.0)], "open": ".16:.2 .34:1.2 .44:1.2 .475:0 .7:0 .8:.4 .88:0", "head": ".3:.1 .46:.42 .64:.36 .8:0"})

    # Piomba: salta lei, con le teste tirate su in alto; atterra di peso, e una dopo l'altra si tuffano su quello che c'e' sotto.
    aloft = {"m": ml((118, 120), (112, 60), (92, 8), (60, -24)), "l": ll((70, 126), (44, 76), (28, 26), (0, -6)), "r": rl((158, 122), (164, 66), (146, 14), (112, -16))}
    dive = {"l": ll((52, 130), (8, 124), (-28, 142), (-48, 168)), "r": rl((134, 104), (84, 66), (28, 88), (0, 156), (-6, 196)), "m": ml((100, 118), (52, 84), (4, 106), (-20, 158), (-26, 196))}
    again = {"l": ll((52, 134), (12, 130), (-20, 144), (-46, 176)), "r": rl((140, 110), (96, 74), (48, 86), (14, 124)), "m": ml((106, 122), (66, 92), (20, 100), (-14, 134))}
    do("piomba", roll=".3:0 .5:-5 .69:3 .78:-3 .87:3 .96:-3 1.08:1 1.3:0", y=".2:-6 .3:-8 .42:34 .55:46 .68:0 .74:-5 .9:-2 1.1:0", x=".3:-4 .5:3 .7:9 1.0:6 1.3:0", squash=".2:.09 .3:.12 .4:-.08 .56:-.03 .69:.17 .82:.06 1.0:0", rear=".42:7 .58:3 .69:-4 .85:0", top_giro=".3:-4 .5:-6 .7:10 .9:6 1.2:0", front=".32:0 .4:1 .6:1 .69:0", back=".32:0 .4:1 .6:1 .69:0", fn_x=".5:-6 .68:12 1.0:10 1.2:0", ff_x=".5:-8 .68:14 1.0:12 1.2:0", hn_x=".5:8 .68:-14 1.0:-12 1.2:0", fn_g=".4:14 .6:-10 .7:0", ff_g=".4:16 .6:-14 .7:0", hn_g=".4:-14 .6:14 .7:0",
       lid=".62:0 .69:.45 .84:0", sides=side(1.0, 2, s=[(0, (0,)), (0.5, (50, [], 0.4)), (0.72, (-30, [], 0.4)), (1.3, (0,))], v=[(0, (0,)), (0.5, (-40, [], 0.4)), (0.72, (26, [], 0.5)), (1.3, (0,))]),
       **{k: {"poses": [(0, rest[k]), (0.26, rest[k].plus(-10 if k != "r" else 10, [], None)), (0.46, aloft[k]), (0.58, aloft[k]), (0.69 + 0.09 * i, dive[k]), (0.8 + 0.1 * i, dive[k].plus(4)), (0.94 + 0.06 * i, again[k]), (1.36, rest[k])], "lag": 0.03, "hunts": [(0.36, 1.2)], "open": f".4:.2 .56:1.1 {0.68 + 0.09 * i:.2f}:1.1 {0.72 + 0.09 * i:.2f}:0 {0.86 + 0.09 * i:.2f}:.1 {0.94 + 0.06 * i:.2f}:.7 {1.02 + 0.06 * i:.2f}:0", "head": f".56:.1 {0.7 + 0.09 * i:.2f}:.25 1.0:0"} for i, k in enumerate("lrm")})

    # Soffia: le tre teste si ritraggono, poi si mettono una sopra l'altra davanti a lei, si spalancano insieme e ne esce una nube sola.
    suck = {"m": ml((136, 136), (156, 98), (140, 62), (104, 54)), "l": ll((80, 134), (66, 106), (60, 82), (32, 72)), "r": rl((172, 138), (204, 108), (196, 76), (160, 72))}
    blow = {"m": ml((114, 132), (100, 100), (72, 90), (36, 104)), "l": ll((74, 154), (62, 156), (48, 160), (24, 168)), "r": rl((150, 108), (128, 54), (82, 38), (34, 60))}
    do("soffia", roll=".2:5 .34:-5 .42:-1.5 .5:-5 .58:-1.5 .66:-4 1.0:0", x=".2:-7 .34:9 .52:5 .9:0", squash=".2:-.07 .34:.07 .6:.02 .95:0", rear=".2:5 .34:-3 .6:-1 .95:0", top_giro=".2:-10 .34:10 .6:6 1.0:0", lid=".18:.4 .3:0", sides=side(1.0, 2, v=[(0, (0,)), (0.22, (-26, [], -0.2)), (0.38, (26, [], 0.5)), (1.1, (0,))], s=[(0, (0,)), (0.22, (20,)), (0.38, (-24, [], 0.5)), (1.1, (0,))]),
       effects=[("wave", 0.33, 1.02, ".33:14 .42:12 .56:6 .66:-22 1.02:-230", ".33:128 1.02:122", ".33:.2 .42:.62 .54:.85 .7:1.1 1.02:1.25", "0:0 .5:3 1.02:-4")],
       **{k: {"poses": [(0, rest[k]), (0.2, suck[k]), (0.24, suck[k]), (0.35, blow[k]), (0.5, blow[k].plus(-2)), (0.64, blow[k].plus(2)), (0.78, suck[k].mix(blow[k], 0.6)), (1.12, rest[k])], "lag": 0.03, "hunts": [(0.12, 0.98)], "open": ".12:.1 .24:.1 .345:1.25 .62:1.2 .72:0", "head": ".24:-.1 .35:.16 .62:.1 .76:0"} for k in "mlr"})

    # Posa: quella di mezzo si china, sputa un occhio per terra; le altre due si girano a guardarlo, e lui guarda loro.
    full, spit = ml((132, 130), (120, 84), (82, 62), (44, 82)), ml((104, 124), (62, 104), (24, 136), (2, 196))
    do("posa", roll=".2:-4 .35:5 .46:0 .6:4 .74:1 .88:3 1.05:0", x=".1:3 .24:-4 .36:6 .5:-1 .64:3 .95:0", squash=".22:-.03 .36:.05 .6:.02 .95:0", top_giro=".2:-6 .36:9 .6:5 1.0:0", lid=".62:0 .68:1 .76:1 .84:0",
       m={"poses": [(0, rest["m"]), (0.2, full), (0.26, full), (0.35, spit), (0.47, spit.plus(2)), (0.62, ml((116, 122), (86, 84), (46, 84), (20, 124))), (1.12, rest["m"])], "lag": 0.03, "hunts": [(0.1, 0.96)], "open": ".1:0 .3:0 .345:1.1 .46:.9 .56:0", "head": ".2:.2 .3:.26 .37:.05 .6:0"},
       l={"poses": [(0, rest["l"]), (0.36, look_l), (0.56, ll((58, 144), (18, 142), (-14, 166), (-36, 196))), (0.86, ll((58, 144), (18, 144), (-16, 162), (-44, 184))), (1.13, rest["l"])], "lag": 0.06, "hunts": [(0.26, 0.98)], "open": ".5:0 .62:.5 .7:0"},
       r={"poses": [(0, rest["r"]), (0.36, rest["r"].plus(14)), (0.6, rl((142, 112), (104, 76), (62, 84), (36, 128))), (0.84, rl((142, 112), (104, 78), (64, 88), (42, 130))), (1.13, rest["r"])], "lag": 0.06, "hunts": [(0.44, 0.98)], "open": ".66:0 .76:.5 .84:0"},
       effects=[("egg", 0.36, 1.15, ".36:-8 .42:-20 .5:-22 1.15:-22", ".36:226 .42:252 .47:246 .52:252 1.15:252", ".36:.7 .42:1.3 .5:1.12 .6:1.25 1.15:1.22", ".36:30 .44:0")])

    # Chiama: una dopo l'altra si alzano e ululano al cielo; lei chiude gli occhi, contenta.
    howl = {"l": ll((66, 136), (44, 100), (34, 58), (24, 16)), "m": ml((122, 124), (118, 70), (106, 16), (92, -40)), "r": rl((164, 128), (184, 86), (188, 40), (180, -4))}
    low_ = {"l": rest["l"].plus(14), "m": rest["m"].plus(8), "r": rest["r"].plus(-14)}
    do("chiama", roll=".14:3 .32:-3 .44:2.5 .54:-3 .72:2 .92:-2 1.12:0", y=".14:-5 .32:3 .8:2 1.05:0", squash=".14:.08 .32:-.05 .8:-.04 1.05:0", top_giro=".14:4 .3:-5 .5:0 .72:4 1.1:0", lid=".22:0 .3:1 .86:1 .96:0", sides=side(1.4, 2, s=[(0, (0,)), (0.34, (-34, [], 0.3)), (0.9, (-30, [], 0.3)), (1.25, (0,))], v=[(0, (0,)), (0.34, (24, [], 0.2)), (0.9, (20, [], 0.2)), (1.25, (0,))]),
       **{k: {"poses": [(0, rest[k]), (0.12, low_[k]), (0.3 + 0.1 * i, howl[k]), (0.62 + 0.05 * i, howl[k].plus(5)), (0.86 + 0.04 * i, howl[k].plus(-4)), (1.28, rest[k])], "lag": 0.05, "hunts": [(0.19 + 0.08 * i, 1.1)], "open": f"{0.22 + 0.1 * i:.2f}:.1 {0.33 + 0.1 * i:.2f}:1.0 {0.5 + 0.1 * i:.2f}:.8 {0.6 + 0.08 * i:.2f}:1.05 {0.86 + 0.04 * i:.2f}:.9 {0.96 + 0.03 * i:.2f}:0", "head": f"{0.3 + 0.1 * i:.2f}:.12 .9:.1 1.05:0"} for i, k in enumerate("lmr")})

    # Incita: battono i denti a tempo come nacchere, una di qua e una di la', e quella di mezzo indica avanti.
    beat = lambda *at: " ".join(f"{a - 0.07:.2f}:0 {a - 0.02:.2f}:.8 {a + 0.03:.2f}:0" for a in at)
    nl, nr = ll((64, 142), (30, 124), (8, 92), (-14, 60)), rl((162, 136), (204, 116), (226, 80), (248, 48))
    ahead = ml((108, 128), (76, 92), (24, 80), (-34, 88))
    do("incita", y=lambda p: 2.4 * np.abs(np.sin(TAU * 2 * p)) * np.sin(np.pi * p), roll=".16:3 .34:-3 .52:3 .7:-3 .9:4 1.2:3 1.45:0", top_giro=".16:5 .34:-5 .52:5 .7:-5 .92:12 1.2:9 1.45:0", squash=".25:.03 .34:-.02 .43:.03 .52:-.02 .61:.03 .7:-.02 1.0:0", lid=".86:0 .92:.6 1.0:0",
       l={"poses": [(0, rest["l"]), (0.18, nl), (0.34, nl.plus(-14, [(6, 13, -20)])), (0.52, nl.plus(8, [(6, 13, 10)])), (0.7, nl.plus(-14, [(6, 13, -20)])), (0.96, nl.plus(20)), (1.46, rest["l"])], "lag": 0.05, "hunts": [(0.12, 1.24)], "open": beat(0.2, 0.52, 0.94, 1.08)},
       r={"poses": [(0, rest["r"]), (0.18, nr), (0.34, nr.plus(-10, [(7, 13, -10)])), (0.52, nr.plus(12, [(7, 13, 20)])), (0.7, nr.plus(-10, [(7, 13, -10)])), (0.96, nr.plus(14)), (1.46, rest["r"])], "lag": 0.05, "hunts": [(0.12, 1.24)], "open": beat(0.36, 0.7, 0.98, 1.12)},
       m={"poses": [(0, rest["m"]), (0.5, rest["m"].plus(-10)), (0.72, back_m), (0.88, ahead), (1.14, ahead.plus(4)), (1.46, rest["m"])], "lag": 0.04, "hunts": [(0.6, 1.3)], "open": ".64:0 .84:.3 .9:1 1.0:0 1.06:.9 1.14:0", "munch": ".2:1 .3:.4 .4:1", "head": ".7:0 .88:.15 1.1:.1 1.25:0"})

    # Colpita: il corpo si ammacca e scivola indietro; le teste schizzano via e urlano tutte insieme. Lei strizza gli occhi e sorride.
    fling = {"m": ml((134, 126), (164, 84), (182, 38), (196, -10)), "l": ll((78, 128), (66, 84), (78, 40), (100, 4)), "r": rl((174, 142), (218, 124), (256, 96), (290, 70))}
    do("colpito", 0.8, roll=".06:-7 .15:4 .26:-3 .38:4 .52:-2 .7:0", x=".06:-13 .13:-9 .22:-20 .36:-15 .54:3 .8:0", y=".07:4 .18:-3 .3:0", squash=".06:.15 .16:-.05 .3:.08 .46:-.02 .7:0", rear=".08:10 .24:6 .42:-3 .6:0", top_giro=".07:-16 .2:-9 .38:7 .56:-2 .8:0", fn_x=".1:-4 .28:-9 .46:-9 .56:0", ff_x=".1:-8 .24:-12 .32:-12 .44:0", hn_x=".14:-12 .36:-12 .5:0", ff_y=".1:7 .18:0 .33:0 .38:5 .44:0", hn_y=".4:0 .45:5 .5:0", lid=".03:1 .3:1 .42:0",
       sides=side(1.0, 2, s=[(0, (0,)), (0.09, (-50, [], 0.6)), (0.4, (10,)), (0.8, (0,))], t=[(0, (0,)), (0.09, (-40, [], 0.6)), (0.4, (10,)), (0.8, (0,))], u=[(0, (0,)), (0.09, (-50, [], 0.6)), (0.4, (10,)), (0.8, (0,))], v=[(0, (0,)), (0.09, (24, [], 0.7)), (0.4, (-8,)), (0.8, (0,))]),
       **{k: {"poses": [(0, rest[k]), (0.1, fling[k]), (0.24, fling[k].plus(b)), (0.44 + 0.05 * i, rest[k].plus(-b)), (0.8, rest[k])], "lag": 0.035, "hunts": [(0.04, 0.42 + 0.04 * i)], "open": f".04:.6 .1:1.3 .26:1.1 {0.34 + 0.03 * i:.2f}:.1"} for i, (k, b) in enumerate((("l", -12), ("m", -10), ("r", -14)))})

    # Schiva: si abbassa e slitta indietro; le teste si aprono in due come una tenda e il colpo passa in mezzo.
    part = {"m": ml((140, 142), (184, 118), (224, 82), (238, 40)), "l": ll((56, 158), (16, 172), (-16, 196), (-46, 226)), "r": rl((176, 156), (220, 156), (262, 168), (296, 196))}
    do("schiva", roll=".06:-4 .13:7 .22:-3 .32:4 .42:-3 .55:0", x=".05:3 .15:-26 .3:-29 .5:0", y=".1:2 .15:-8 .3:-7 .5:0", squash=".12:.14 .3:.12 .5:0", top_giro=".05:3 .13:-13 .3:-9 .5:0", front=".04:0 .1:1 .36:1 .5:0", back=".04:0 .1:1 .36:1 .5:0", fn_x=".12:14 .3:8 .5:0", ff_x=".12:14 .3:8 .5:0", hn_x=".12:-6 .3:-4 .5:0", sides=side(1.0, 1, v=[(0, (0,)), (0.13, (20, [], 0.7)), (0.32, (16, [], 0.5)), (0.55, (0,))], s=[(0, (0,)), (0.13, (30, [], 0.4)), (0.55, (0,))]),
       **{k: {"poses": [(0, rest[k]), (0.13, part[k]), (0.3, part[k].plus(b)), (0.55, rest[k])], "lag": 0.02, "hunts": [(0.05, 0.42)], "open": ".05:.1 .3:.1 .36:0"} for k, b in (("m", 5), ("l", 5), ("r", -5))})

    # Balza indietro: un saltello, e le tre teste le coprono la ritirata soffiando in avanti.
    hiss = {"m": ml((96, 128), (52, 104), (0, 96), (-56, 104)), "l": ll((56, 158), (14, 160), (-30, 170), (-76, 186)), "r": rl((140, 114), (94, 66), (38, 42), (-18, 40))}
    do("balza", y=".08:-5 .2:16 .34:9 .42:0 .48:-5 .7:0", squash=".07:.09 .2:-.06 .42:.03 .48:.11 .6:-.02 .7:0", rear=".08:-3 .22:7 .4:4 .5:-2 .7:0", top_giro=".08:5 .24:12 .42:6 .5:-6 .7:0", front=".08:0 .14:1 .36:1 .44:0", back=".08:0 .14:1 .36:1 .44:0", fn_x=".2:10 .42:0", ff_x=".2:12 .42:0", hn_x=".2:8 .42:0", fn_g=".08:0 .2:-16 .42:0", ff_g=".08:0 .2:-16 .42:0",
       **{k: {"poses": [(0, rest[k]), (0.1, rest[k].plus(-8 if k != "r" else 8)), (0.22, hiss[k]), (0.38, hiss[k].plus(3)), (0.7, rest[k])], "lag": 0.03, "hunts": [(0.12, 0.56)], "open": f".14:.1 {0.2 + 0.02 * i:.2f}:1.1 .38:.9 .46:0"} for i, k in enumerate("lmr")})

    # Cade: si afflosciano una alla volta; l'ultima si tira su e prova ancora a mordere, a vuoto; poi cedono le zampe e lei si addormenta.
    lie = {"l": ll((60, 162), (26, 184), (4, 220), (-32, 232), (-78, 226)), "r": rl((176, 164), (216, 186), (240, 224), (278, 245), (318, 247)), "m": ml((100, 158), (64, 160), (36, 192), (14, 228), (-26, 244), (-60, 246))}
    limp = {"s": arms["s"].pose(44, [], 0.5), "t": arms["t"].line([(114, 142), (98, 134), (82, 144), (74, 162)], keep=5, curl=1.0, long=1.0), "u": arms["u"].line([(144, 142), (158, 133), (176, 142), (186, 162)], keep=5, curl=1.0, long=1.0), "v": arms["v"].line([(160, 180), (190, 200), (220, 236), (256, 250), (292, 250)], keep=9, curl=1.0)}
    lying = do("cade", x=".08:-5 .4:-2 1.9:-2", rear=".08:5 .3:0", y=".5:0 .62:-3 1.1:-4 1.34:-14 1.44:-11 1.9:-12", squash=".08:-.03 .3:.03 1.1:.05 1.34:.15 1.46:.1 1.9:.115", roll="1.1:0 1.34:4 1.9:4", top_y="1.05:0 1.36:-15 1.48:-12 1.9:-13", top_giro=".08:-8 .3:4 .62:-5 .9:-8 1.04:10 1.2:4 1.36:8 1.9:7",
               fn_x="1.1:0 1.32:14 1.9:14", fn_y="1.1:0 1.32:0", fn_g="1.1:0 1.32:-18 1.9:-18", ff_x="1.0:0 1.26:14 1.9:14", ff_g="1.0:0 1.26:-10 1.9:-10", hn_x="1.1:0 1.34:-18 1.9:-18", hn_g="1.1:0 1.34:22 1.9:22", lid=".05:0 .09:.8 .2:.8 .3:.2 .8:.35 1.1:.55 1.3:.5 1.5:1 1.9:1",
               sides={k: {"poses": [(0, rest[k]), (0.1, rest[k].plus(-20)), (a, rest[k]), (a + 0.4, limp[k]), (1.9, limp[k])], "lag": 0.08} for k, a in (("s", 0.5), ("t", 0.8), ("u", 1.0), ("v", 0.6))},
               l={"poses": [(0, rest["l"]), (0.09, rest["l"].plus(-16, [], None)), (0.24, ll((64, 130), (28, 106), (-6, 88), (-40, 92))), (0.56, lie["l"]), (1.9, lie["l"])], "lag": 0.07, "hunts": [(0.12, 1.9)], "open": ".12:.2 .24:.9 .5:.7 .58:.35 .7:.5 1.0:.3 1.9:.3"},
               r={"poses": [(0, rest["r"]), (0.1, rest["r"].plus(14)), (0.5, rl((166, 130), (206, 104), (236, 66), (262, 40))), (0.88, lie["r"]), (1.9, lie["r"])], "lag": 0.07, "hunts": [(0.3, 1.9)], "open": ".3:.1 .5:.8 .82:.6 .9:.3 1.0:.45 1.3:.25 1.9:.25"},
               m={"poses": [(0, rest["m"]), (0.1, rest["m"].plus(-12)), (0.5, rest["m"].plus(-6, [(1, 6, -14)])), (0.84, ml((130, 130), (142, 88), (116, 52), (74, 50))), (1.02, ml((96, 128), (52, 110), (4, 114), (-40, 128))), (1.14, ml((94, 134), (50, 122), (10, 140), (-26, 176))), (1.42, lie["m"]), (1.9, lie["m"])], "lag": 0.05, "hunts": [(0.66, 1.9)], "open": ".66:.1 .84:.9 .98:1.0 1.03:0 1.14:.4 1.2:0 1.4:.2 1.5:.35 1.9:.3", "head": ".84:0 1.0:.15 1.2:0"})
    # Si rialza: la prima a svegliarsi e' una bocca, che pizzica le altre; poi apre gli occhi lei.
    clip = rise(r, lying, 1.4, leave=(0.4, 0.74), roll=".3:0 .44:5 .58:-4 .74:5 .9:-3 1.05:2 1.2:0", x=".4:0 .5:6 .62:-5 .76:4 .95:0", squash=".7:0 .8:-.05 .92:.04 1.1:0", top_giro=".5:0 .74:-6 .9:4 1.1:0", lid="0:0")
    at = np.linspace(0, 1.4, len(clip["tracks"]["body.y"]))
    for name, t0 in (("lid_far", 0.46), ("lid_near", 0.6)):
        clip["tracks"][f"{name}.lungo"] = np.clip(1 - (at - t0) / 0.12, 0, 1)
    st.keep("si_rialza", clip, {**{k: {"poses": [(0, limp[k]), (0.5, limp[k]), (0.84, rest[k].plus(10)), (1.1, rest[k])], "lag": 0.07} for k in "stuv"},
                                "m": {"poses": [(0, lie["m"]), (0.12, lie["m"]), (0.34, ml((94, 132), (50, 114), (12, 130), (-22, 168))), (0.42, ml((92, 136), (48, 126), (10, 154), (-30, 200))), (0.6, look_m), (1.1, rest["m"].plus(-6)), (1.4, rest["m"])], "lag": 0.05, "hunts": [(0, 1.0)], "open": "0:.3 .1:.3 .34:.8 .43:0 .7:0 .8:.6 .88:0"},
                                "l": {"poses": [(0, lie["l"]), (0.43, lie["l"]), (0.6, ll((62, 134), (28, 112), (-4, 92), (-36, 92))), (0.8, look_l), (1.16, rest["l"].plus(6)), (1.4, rest["l"])], "lag": 0.05, "hunts": [(0, 1.05)], "open": "0:.3 .45:.3 .55:1.1 .66:.6 .76:0"},
                                "r": {"poses": [(0, lie["r"]), (0.6, lie["r"]), (0.86, look_r), (1.22, rest["r"].plus(-6)), (1.4, rest["r"])], "lag": 0.06, "hunts": [(0, 1.12)], "open": "0:.25 .6:.25 .78:.9 .9:0"}})

    # --- Umori ---
    # Stanca: i colli non reggono piu' le teste, che penzolano a bocca aperta e ansimano, ognuna col suo fiato.
    hang = {"l": ll((56, 144), (18, 148), (-2, 180), (-10, 218)), "m": ml((136, 142), (176, 124), (212, 144), (228, 184), (232, 214)), "r": rl((176, 146), (224, 142), (260, 166), (276, 210))}
    do("stanco", 3.2, loop=True, x=lambda p: 2.2 * np.sin(TAU * p + 0.9) + 1.4 * np.sin(TAU * 3 * p), sides=side(0.7, 1, s=[(0, (26, [], 0.2))], t=[(0, (-30, [], 0.1))], u=[(0, (-40, [], 0.1))], v=[(0, (-14, [(1, 9, -24)], 0.1))]), y=lambda p: -6 + 2.4 * np.sin(TAU * 2 * p) + 1.3 * np.sin(TAU * 4 * p + 1), squash=lambda p: 0.10 + 0.03 * np.sin(TAU * 2 * p + 2.7), roll=lambda p: 1.2 * np.sin(TAU * p) + 1.2 * np.sin(TAU * 2 * p + 2), top_giro=lambda p: 3 * np.sin(TAU * 2 * p + 0.6), lid=lambda p: 0.48 + 0.14 * np.sin(TAU * p), fn_x=6, ff_x=6, hn_x=-7,
       **{k: {"poses": [(0, hang[k])], "waves": [Wave("sway", 10, 2, 0.2 * i, 0.3)], "hunt": 1, "open": (lambda p, i=i: 0.42 + 0.2 * np.sin(TAU * ((4 + i % 2 * 2) * p + 0.3 * i)))} for i, k in enumerate("lmr")})
    # Spaventata: le bocche si rannicchiano tutte dietro di lei, chiuse, e battono i denti; davanti resta lei, sola, a sorridere.
    hide = {"m": ml((119, 150), (130, 118), (162, 106), (196, 126), (206, 166)), "l": ll((94, 146), (112, 118), (152, 106), (188, 118), (206, 140)), "r": rl((158, 154), (196, 152), (226, 176), (230, 206), (208, 222))}
    shake = lambda much, times, off=0.0: (lambda p: much * np.sin(TAU * (times * p + off)))
    chatter = lambda i: (lambda p: 0.07 + 0.07 * np.sin(TAU * (16 * p + 0.3 * i)))
    do("teme", 1.6, loop=True, sides=side(0.6, 1, s=[(0, (50, [], -0.3))], t=[(0, (-50, [], -0.2))], u=[(0, (-30, [], -0.3))], v=[(0, (-20, [], -0.3))]), x=[shake(0.6, 14), "0:-4 .5:-4 .64:-8 1.0:-7 1.14:-2 1.3:-4 1.6:-4"], y=[shake(0.4, 14, 0.3), "0:-5 .2:-7 .5:-4 .64:-1 .8:-5 1.0:-3 1.12:-9 1.6:-5"], squash=lambda p: 0.09 + 0.012 * np.sin(TAU * 2 * p), top_giro=lambda p: -6 + 1.2 * np.sin(TAU * 14 * p), ff_x=-8, hn_x=7, fn_x=-4,
       m={"poses": [(0, hide["m"]), (0.5, hide["m"]), (0.66, hide["m"].plus(16, [(6, 14, 30)])), (1.0, hide["m"].plus(16, [(6, 14, 30)])), (1.12, hide["m"]), (1.6, hide["m"])], "waves": [Wave("sway", 5, 14, 0.0, 0.6)], "hunt": 1, "open": chatter(0), "head": -0.2},
       l={"poses": [(0, hide["l"])], "waves": [Wave("sway", 6, 14, 0.3, 0.6)], "hunt": 1, "open": chatter(1), "head": -0.2}, r={"poses": [(0, hide["r"])], "waves": [Wave("sway", 5, 14, 0.6, 0.6)], "hunt": 1, "open": chatter(2), "head": -0.2})
    # Pronta: tre cobra. Ondeggiano sfasati, a turno una fa una finta.
    cobra = {"l": ll((60, 148), (34, 160), (0, 152), (-14, 122), (-46, 114)), "m": ml((130, 132), (136, 88), (112, 58), (70, 56)), "r": rl((172, 140), (200, 104), (188, 66), (150, 52), (118, 60))}
    lunge = {"l": ll((54, 150), (14, 152), (-22, 144), (-62, 142)), "m": ml((112, 128), (86, 88), (42, 70), (-2, 74)), "r": rl((158, 126), (160, 72), (112, 38), (60, 34))}
    do("pronto", 1.5, loop=True, x="0:0 .12:-2 .25:4 .42:0 .58:-2 .71:5 .88:0 1.04:-2 1.17:4 1.34:0 1.5:0", roll="0:0 .25:2 .42:-1.5 .71:-2.5 .88:1 1.17:3 1.34:-1 1.5:0", sides=side(1.4, 2), y=lambda p: -3 + 1.2 * np.sin(TAU * 2 * p), squash=lambda p: 0.045 + 0.015 * np.sin(TAU * 2 * p), top_giro=lambda p: 3 + 3 * np.sin(TAU * p), lid=0.2, fn_x=5, ff_x=6, hn_x=-6,
       **{k: {"poses": [(0, cobra[k]), (0.12 + 0.46 * i, cobra[k].plus(-7)), (0.25 + 0.46 * i, lunge[k]), (0.42 + 0.46 * i, cobra[k]), (1.5, cobra[k])], "lag": 0.03, "waves": [Wave("sway", 16, 1, 0.33 * i, 0.5)], "hunt": 1, "open": f"0:.12 {0.12 + 0.46 * i:.2f}:.2 {0.22 + 0.46 * i:.2f}:1 {0.27 + 0.46 * i:.2f}:0 {0.42 + 0.46 * i:.2f}:.12 1.5:.12"} for i, k in enumerate("lmr")})
    # Esulta: un saltello, e le teste schizzano su a ventaglio e addentano l'aria tutte e tre.
    fan = {"l": ll((62, 136), (32, 104), (4, 66), (-24, 28)), "m": ml((118, 126), (108, 76), (92, 26), (70, -18)), "r": rl((168, 134), (206, 104), (232, 64), (256, 22))}
    do("esulta", x=".09:0 .2:-5 .27:3 .34:-4 .41:3 .5:0", roll=".09:-3 .2:5 .27:-4 .34:4 .41:-4 .55:0", y=".09:-5 .2:13 .32:7 .4:0 .47:-4 .66:0", squash=".09:.09 .2:-.06 .4:0 .48:.08 .66:0", top_giro=".09:4 .22:-5 .4:3 .66:0", front=".09:0 .14:1 .34:1 .41:0", back=".09:0 .14:1 .34:1 .41:0", lid=".14:0 .2:1 .4:1 .5:0", sides=side(1.0, 1, s=[(0, (0,)), (0.22, (-40, [], 0.5)), (0.66, (0,))], v=[(0, (0,)), (0.22, (30, [], 0.5)), (0.66, (0,))]),
       **{k: {"poses": [(0, rest[k]), (0.08, rest[k].plus(-10 if k != "r" else 10)), (0.21 + 0.02 * i, fan[k]), (0.36, fan[k].plus(5 if k != "r" else -5)), (0.65, rest[k])], "lag": 0.025, "hunts": [(0.1, 0.54)], "open": f".1:.2 {0.2 + 0.02 * i:.2f}:1.1 {0.255 + 0.02 * i:.3f}:0 {0.34 + 0.02 * i:.2f}:.8 {0.39 + 0.02 * i:.2f}:0"} for i, k in enumerate("lmr")})
    # Trionfa: ridono le bocche, sguaiate, buttandosi indietro una addosso all'altra; lei no: chiude gli occhi e basta.
    laugh = lambda i: (lambda p: np.where((p > 0.16) & (p < 0.84), 0.62 + 0.5 * np.sin(TAU * (7 * p + 0.33 * i)), 0.1))
    glee = {"l": ll((72, 132), (50, 94), (24, 66), (-14, 50)), "m": ml((128, 128), (128, 78), (100, 36), (58, 14)), "r": rl((170, 128), (186, 80), (166, 36), (130, 10))}
    do("trionfa", y=lambda p: 1.6 * np.abs(np.sin(TAU * 3.5 * p)) * np.sin(np.pi * p), top_giro=lambda p: (-5 + 3 * np.sin(TAU * 3.5 * p)) * np.sin(np.pi * p), lid=".14:0 .22:1 .94:1 1.04:0", sides=side(1.6, 3),
       **{k: {"poses": [(0, rest[k]), (0.2, glee[k]), (0.36 + 0.05 * i, glee[k].plus(-13, [(6, 12, -34)])), (0.5 + 0.05 * i, glee[k].plus(12, [(6, 12, 30)])), (0.64 + 0.05 * i, glee[k].plus(-13, [(6, 12, -34)])), (0.8 + 0.03 * i, glee[k].plus(9, [(6, 12, 20)])), (1.11, rest[k])], "lag": 0.06, "hunts": [(0.1, 0.98)], "open": laugh(i), "head": ".2:0 .3:.12 .8:.12 .96:0"} for i, k in enumerate("lmr")})
    # Sussulta: le teste scattano a guardare tutte dalla stessa parte, a denti stretti; lei sbatte gli occhi.
    alert = {"l": ll((66, 138), (40, 122), (12, 118), (-26, 128)), "m": ml((128, 132), (124, 96), (92, 80), (48, 90)), "r": rl((166, 130), (170, 84), (134, 50), (92, 46))}
    do("sussulta", roll=".07:-5 .14:3 .22:-2.5 .32:2 .45:-1 .6:0", x=".07:-5 .15:1 .26:-4 .4:-1 .6:0", y=".06:3 .13:-3 .3:-2 .6:0", squash=".06:-.05 .14:.07 .3:.05 .6:0", top_giro=".07:-9 .2:-6 .6:0", lid=".12:0 .17:1 .22:1 .3:0", **{k: {"poses": [(0, rest[k]), (0.09, alert[k].plus(-8)), (0.14, alert[k]), (0.36, alert[k].plus(3)), (0.6, rest[k])], "lag": 0.02, "hunts": [(0.045, 0.49)], "open": ".045:.5 .1:.7 .15:0"} for k in "mlr"})
    made = bk.tidy(st.finish())
    hurried(made, "cade", 1.15)      # da élite deve essere gia' giu' quando lo si va a prendere
    return gently(made, teme=1.1, pronto=0.65)
