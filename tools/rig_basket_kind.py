"""La stella canestro di mezzo: gentile e strana. Lei cammina, guarda e sorride; a fare le cose ci pensano le tre spirali, ognuna un attimo dopo
l'altra: si guardano fra loro, si sfregano, salutano. hit = tre frustate sullo stesso punto, l'ultima col corpo dietro; leap = si fionda
sulle tre braccia e le sbatte giu' davanti; cast = le unisce a cono e ne esce un vortice solo; place = quella di mezzo posa piano una gemma; call = le apre a cesto;
help = due si danno il cinque; hurt = si srotolano di colpo dallo spavento; dodge = quella dietro la tira via; galoppa = rema con le braccia come fanno le
stelle canestro; fall = si srotolano una alla volta e cadono lunghe, poi cedono le zampotte."""

import numpy as np

import rig_basket as bk
from rig_basket import Wave
from rig_four import TAU, WHEN, Four, gait, gently, hurried


def clips(bones, arms, effects, lids):
    r = Four(bones, hip=(185, 238), shoulder=(80, 238), middle=(125, 196))
    when = {**WHEN, "cade": (1.7, (0.35,))}
    points = [((x, y), {"head": 1.0}) for x, y in ((52, 200), (60, 214), (80, 228))] + [((x, y), {"body": 1.0}) for x, y in ((100, 234), (125, 238), (150, 236))] + [((x, y), {"hips": 1.0}) for x, y in ((180, 228), (200, 200))]
    st = bk.Star(r, bones, arms, when, points, effects, lids=lids)
    do = st.do
    a, b, c = (arms[k] for k in "abc")
    A0, B0, C0 = a.pose(), b.pose(), c.pose()
    life = lambda much=1.0, turns=1: {k: [Wave("curl", 0.10 * much, turns, 0.3 * i, 0.3), Wave("sway", w * much, turns, 0.3 * i + 0.1, 0.3)] for i, (k, w) in enumerate((("a", 9), ("b", 10), ("c", -9)))}

    # Fermo: respira; le spirali si aprono e si chiudono, poi quella di mezzo si china a guardare quella davanti, e lei si gira.
    w = life(1.0, 2)
    do("fermo", 5.2, loop=True, squash=lambda p: 0.018 * np.sin(TAU * 3 * p), y=lambda p: 0.8 * np.sin(TAU * 3 * p), head="1.6:0 2.1:-3 3.4:-2.4 3.9:1 5.2:0", tail=lambda p: 7 * np.sin(TAU * 2 * p),
       lid="1.1:0 1.17:1 1.24:1 1.34:0 3.7:0 3.77:1 3.84:1 3.94:0 5.2:0",
       arms={"a": {"poses": [(0, A0), (1.7, A0), (2.4, a.pose(-9, [(4, 7, -22)], 0.12)), (3.3, a.pose(-6, [(4, 7, -14)], -0.1)), (4.1, A0)], "lag": 0.25, "waves": w["a"]},
             "b": {"poses": [(0, B0), (1.4, B0), (2.1, b.pose(20, [(3, 6, 20)], 0.22)), (3.1, b.pose(16, [(3, 6, 26)], 0.05)), (4.0, B0)], "lag": 0.3, "waves": w["b"]},
             "c": {"poses": [(0, C0), (2.4, C0), (3.2, c.pose(10, [(2, 5, 16)], -0.12)), (4.3, C0)], "lag": 0.3, "waves": w["c"]}})

    # Cammina: passetti da cuscino, e le spirali tengono l'equilibrio come tre code.
    swing = lambda much, turns=1: {"a": {"waves": [Wave("sway", 22 * much, turns, 0.0, 0.35), Wave("curl", 0.14 * much, turns, 0.2, 0.3)]},
                                   "b": {"waves": [Wave("sway", 24 * much, turns, 0.33, 0.35), Wave("curl", 0.16 * much, turns, 0.5, 0.3)]},
                                   "c": {"waves": [Wave("sway", -22 * much, turns, 0.66, 0.35), Wave("curl", 0.14 * much, turns, 0.8, 0.3)]}}
    walk = gait(r, 1.0, (0.0, 0.5, 0.36), 0.62, 34, 9, curl=10, y=lambda p: 1.6 * np.cos(TAU * 2 * p), roll=lambda p: 2.0 * np.sin(TAU * p), squash=lambda p: 0.02 * np.cos(TAU * 2 * p + 0.6), head=lambda p: 2.6 * np.sin(TAU * p + 0.8),
                tail=lambda p: 12 * np.sin(TAU * p))
    st.keep("cammina", walk, swing(1.0))

    # Corre: rimbalza, orecchie al vento: le spirali si aprono dietro e battono il tempo.
    back = {"a": a.line([(78, 182), (66, 150), (72, 112), (104, 86), (150, 78), (170, 88)], keep=12, curl=0.8), "b": b.line([(112, 176), (124, 130), (158, 100), (208, 90), (252, 100), (276, 90)], keep=14, curl=0.7),
            "c": c.line([(149, 172), (176, 154), (220, 146), (262, 152), (300, 140)], keep=13, curl=0.7)}
    run = gait(r, 0.5, (0.0, 0.42, 0.62), 0.4, 62, 20, curl=22, y=lambda p: 6 + 6 * np.sin(TAU * (p - 0.12)), dive=lambda p: 3 + 5 * np.sin(TAU * (p + 0.1)), squash=lambda p: -0.03 + 0.05 * np.sin(TAU * (p + 0.4)), head=lambda p: -3 + 4 * np.sin(TAU * (p + 0.3)),
               tail=lambda p: 16 + 14 * np.sin(TAU * p))
    st.keep("corre", run, {k: {"poses": [(0, back[k])], "waves": [Wave("sway", 34, 1, 0.12 * i, 0.5), Wave("curl", 0.12, 1, 0.12 * i, 0.4)]} for i, k in enumerate("abc")})

    # Galoppa: rema con le braccia, come le stelle canestro vere: due si piantano davanti e la tirano sopra, quella dietro spinge.
    reach_a = a.line([(78, 182), (30, 160), (-24, 176), (-62, 228), (-84, 246)], keep=14, curl=0.6)
    drag_a = a.line([(78, 182), (52, 196), (56, 226), (92, 246), (130, 246)], keep=14, curl=0.6)
    lift_a = a.line([(78, 182), (52, 160), (40, 128), (66, 104), (90, 116)], keep=11, curl=1.0)
    reach_b = b.line([(112, 176), (70, 116), (0, 110), (-70, 160), (-112, 232)], keep=16, curl=0.6)
    drag_b = b.line([(112, 176), (88, 130), (44, 140), (20, 196), (44, 244), (90, 250)], keep=16, curl=0.6)
    lift_b = b.line([(112, 176), (106, 130), (124, 92), (150, 90), (164, 110)], keep=11, curl=1.0)
    push_c = c.line([(149, 172), (192, 168), (232, 200), (270, 244), (300, 250)], keep=15, curl=0.6)
    pull_c = c.line([(149, 172), (172, 150), (206, 134), (226, 112)], keep=9, curl=0.9)
    do("galoppa", 0.52, loop=True, stride=470, y=lambda p: 50 + 13 * np.sin(TAU * (p - 0.2)), dive=lambda p: 7 * np.sin(TAU * (p + 0.12)), squash=lambda p: -0.05 + 0.06 * np.sin(TAU * (p + 0.3)), head=lambda p: -6 * np.sin(TAU * (p + 0.2)), front=1, back=1,
       fn_x=lambda p: -8 + 10 * np.sin(TAU * p), ff_x=lambda p: -8 + 10 * np.sin(TAU * (p + 0.15)), hn_x=lambda p: -12 + 10 * np.sin(TAU * (p + 0.4)), fn_g=26, ff_g=26, hn_g=30, tail=lambda p: 20 + 16 * np.sin(TAU * p),
       arms={"a": {"poses": [(0, reach_a), (0.23, drag_a), (0.4, lift_a)], "lag": 0.03}, "b": {"poses": [(0.0, reach_b), (0.24, drag_b), (0.4, lift_b)], "lag": 0.04}, "c": {"poses": [(0, pull_c), (0.26, push_c), (0.38, push_c)], "lag": 0.04}})

    # Morde: tre frustate sullo stesso punto, una dopo l'altra: quella davanti da sotto, quella di mezzo dall'alto, e quella dietro, la piu' lunga, che le passa
    # sopra la testa: li' si butta avanti anche lei, con tutto il peso.
    load = {"a": a.line([(78, 182), (76, 148), (108, 118), (140, 116)], keep=9, curl=1.15), "b": b.line([(112, 176), (136, 130), (178, 112), (212, 128)], keep=11, curl=1.15), "c": c.line([(149, 172), (186, 150), (222, 110), (248, 72)], keep=11, curl=1.2)}
    lash = {"a": a.line([(78, 182), (40, 168), (-6, 176), (-58, 196)], keep=16, curl=0.3), "b": b.line([(112, 176), (86, 108), (30, 100), (-24, 146), (-62, 196)], keep=17, curl=0.3),
            "c": c.line([(149, 172), (140, 84), (76, 40), (0, 76), (-52, 146), (-74, 200)], keep=17, curl=0.3)}
    after = {"a": a.line([(78, 182), (44, 188), (12, 204), (-26, 228)], keep=13, curl=0.8), "b": b.line([(112, 176), (88, 120), (42, 118), (4, 164), (-16, 212)], keep=14, curl=0.8), "c": c.line([(149, 172), (140, 96), (84, 58), (20, 92), (-22, 158), (-40, 220)], keep=16, curl=0.5)}
    do("morde", x=".12:-3 .2:3 .28:-1 .33:4 .4:-9 .47:26 .58:24 .72:6 .86:-3 1.08:0", y=".38:-4 .44:8 .5:-5 .6:-2 .8:0", rear=".14:4 .2:-1 .28:4 .33:-2 .4:11 .47:-10 .6:-6 .8:2 1.04:0", squash=".12:.06 .2:-.03 .28:.05 .33:-.02 .4:.11 .46:-.1 .52:.1 .66:.02 1.0:0", head=".14:-4 .2:3 .28:-3 .33:3 .4:-9 .47:9 .6:5 .8:-2 1.0:0", tail=".14:-14 .2:12 .28:-14 .33:14 .4:-30 .48:36 .7:-10 1.0:0", front=".4:0 .43:1 .47:0", fn_x=".4:0 .47:14 .62:14 .74:0", ff_x=".4:0 .47:16 .66:16 .78:0",
       lid_near=".3:0 .38:.4 .44:.3 .49:0 .62:0 .68:1 .74:1 .82:0", lid_far=".3:0 .38:.4 .44:.3 .49:0 .62:0 .68:1 .74:1 .82:0",
       arms={"a": {"poses": [(0, A0), (0.1, load["a"]), (0.13, load["a"]), (0.2, lash["a"]), (0.235, lash["a"].plus(3)), (0.36, after["a"]), (0.7, after["a"].plus(-6)), (1.08, A0)], "lag": 0.035},
             "b": {"poses": [(0, B0), (0.18, load["b"]), (0.23, load["b"].plus(-5)), (0.32, lash["b"]), (0.355, lash["b"].plus(3)), (0.48, after["b"]), (0.72, after["b"].plus(-6)), (1.1, B0)], "lag": 0.04},
             "c": {"poses": [(0, C0), (0.26, load["c"]), (0.37, load["c"].plus(-10)), (0.46, lash["c"]), (0.51, lash["c"].plus(4)), (0.56, lash["c"].plus(-3)), (0.72, after["c"]), (1.12, C0)], "lag": 0.045}})

    # Piomba: le tre spirali si schiacciano come molle, la sparano su, e arrivano giu' prima di lei, tutte e tre insieme.
    spring = {"a": a.line([(78, 182), (52, 166), (28, 186), (22, 222), (40, 244)], keep=11, curl=1.0), "b": b.line([(112, 176), (100, 140), (60, 120), (22, 146), (4, 200), (-4, 240)], keep=15, curl=0.8), "c": c.line([(149, 172), (182, 158), (222, 178), (238, 226), (228, 246)], keep=13, curl=0.9)}
    stream = {"a": a.line([(78, 182), (72, 208), (82, 238), (104, 266)], keep=14, curl=0.6), "b": b.line([(112, 176), (128, 130), (170, 130), (200, 180), (212, 240)], keep=17, curl=0.6), "c": c.line([(149, 172), (174, 184), (198, 222), (208, 268)], keep=16, curl=0.6)}
    high = {"a": a.line([(78, 182), (48, 140), (10, 108), (-10, 60)], keep=13), "b": b.line([(112, 176), (96, 110), (60, 50), (20, 10)], keep=15), "c": c.line([(149, 172), (150, 110), (118, 50), (70, 10)], keep=15)}
    slam = {"a": a.line([(78, 182), (40, 186), (6, 214), (-30, 249)], keep=15, curl=0.6), "b": b.line([(112, 176), (82, 108), (24, 96), (-26, 150), (-52, 246)], keep=17, curl=0.6), "c": c.line([(149, 172), (128, 90), (70, 50), (4, 84), (-32, 160), (-40, 246)], keep=17, curl=0.6)}
    do("piomba", y=".22:-12 .3:-13 .42:30 .55:34 .68:0 .76:-10 .9:-6 1.18:0", x=".28:-6 .5:4 .7:10 .9:6 1.18:0", squash=".26:.2 .4:-.14 .56:-.06 .7:.2 .82:.1 1.0:-.03 1.18:0", rear=".4:10 .56:4 .66:-9 .8:-5 1.1:0", head=".28:5 .45:-8 .68:9 .9:2 1.1:0",
       front=".3:0 .4:1 .62:1 .7:0", back=".3:0 .4:1 .62:1 .7:0", fn_x=".34:0 .45:-10 .6:8 .7:4 1.0:0", ff_x=".34:0 .45:-10 .6:8 .7:4 1.0:0", hn_x=".34:0 .45:-14 .6:-4 .7:0", fn_g=".34:0 .45:34 .66:0", ff_g=".34:0 .45:34 .66:0", hn_g=".34:0 .45:34 .66:0", tail=".3:-24 .5:-34 .7:36 1.0:0",
       lid_near=".6:0 .68:.5 .8:0", lid_far=".6:0 .68:.5 .8:0",
       arms={k: {"poses": [(0, p0), (0.27, spring[k]), (0.31, spring[k]), (0.42, stream[k]), (0.58 + 0.0 * i, high[k]), (0.69, slam[k]), (0.86, slam[k]), (1.3, p0)], "lag": 0.03 + 0.01 * i} for i, (k, p0) in enumerate((("a", A0), ("b", B0), ("c", C0)))})

    # Soffia: le spirali si tirano indietro strette, poi si uniscono davanti in un cono solo, e dalla punta esce il vortice.
    pull = {"a": a.pose(-34, [(2, 6, -30)], -0.25), "b": b.pose(-22, [(2, 6, -30)], -0.25), "c": c.pose(-10, [(1, 5, -10)], -0.25)}
    cone = {"a": a.line([(78, 182), (42, 196), (10, 188), (-2, 164), (8, 144)], keep=13, curl=0.9), "b": b.line([(112, 176), (100, 120), (72, 86), (36, 88), (12, 112), (4, 138)], keep=14, curl=0.9),
            "c": c.line([(149, 172), (138, 110), (104, 58), (50, 48), (8, 84), (-6, 130)], keep=15, curl=0.9)}
    held = {k: v.plus(4, [(2, 6, -6)]) for k, v in cone.items()}
    do("soffia", x=".2:-9 .34:9 .5:6 .95:0", rear=".2:8 .34:-4 .6:-2 .95:0", squash=".2:-.08 .34:.08 .6:.03 .95:0", head=".2:-7 .34:4 .6:2 .95:0", tail=".2:-20 .36:26 .7:4 1.0:0", lid_near=".2:.45 .3:0", lid_far=".2:.45 .3:0",
       arms={k: {"poses": [(0, p0), (0.2, pull[k]), (0.23, pull[k]), (0.345, cone[k]), (0.5, held[k]), (0.62, cone[k]), (1.05, p0)], "lag": 0.05 + 0.015 * i} for i, (k, p0) in enumerate((("a", A0), ("b", B0), ("c", C0)))},
       effects=[("gust", 0.345, 0.98, ".34:4 .5:0 .62:-14 .98:-260", ".34:146 .42:148 .58:142 .8:136 1.15:136", ".34:.2 .42:.62 .54:.85 .7:1.2 .98:1.25", "0:0 1.15:0")])

    # Posa: quella di mezzo scende piano davanti e lascia una gemma viola; le altre due stanno a guardare.
    hold_ = b.line([(112, 176), (96, 116), (56, 92), (24, 110), (12, 140)], keep=13, curl=1.0)
    down = b.line([(112, 176), (92, 124), (48, 110), (4, 140), (-22, 196), (-30, 226)], keep=16, curl=0.9)
    off = b.line([(112, 176), (96, 120), (50, 96), (6, 118), (-14, 160)], keep=14, curl=0.5)
    do("posa", x=".22:-4 .36:7 .5:3 .6:6 .7:3 .95:0", y=".3:0 .38:-4 .48:2 .58:-3 .7:1 .82:-1 .95:0", squash=".22:-.05 .36:.08 .6:.05 .95:0", dive=".22:-3 .36:6 .62:5 .95:0", head=".2:-4 .36:8 .7:6 1.0:0", tail=lambda p: 14 * np.sin(TAU * 2 * p) * np.sin(np.pi * p),
       lid_near=".5:0 .56:1 .62:1 .7:0", lid_far=".5:0 .56:1 .62:1 .7:0",
       arms={"a": {"poses": [(0, A0), (0.3, a.pose(-16, [], -0.15)), (0.6, a.pose(12, [(3, 7, 26)], 0.25)), (1.1, A0)], "lag": 0.16},
             "b": {"poses": [(0, B0), (0.2, hold_), (0.34, down), (0.5, down), (0.68, off), (1.08, B0)], "lag": 0.06},
             "c": {"poses": [(0, C0), (0.4, c.pose(20, [(1, 5, 30)], 0.1)), (0.7, c.pose(24, [(1, 5, 36)], -0.1)), (1.1, C0)], "lag": 0.16}},
       effects=[("bud", 0.3, 1.15, "0:-32", ".3:240 .36:252 1.15:252", ".3:.3 .42:1.25 .5:.95 .6:1.05 1.15:1", "0:0 .3:-14 .42:8 .55:0")])

    # Chiama: si alza, e apre le braccia a cesto, coi riccioli in fuori; poi il cesto si chiude piano, una spirale dopo l'altra.
    shut = {"a": a.pose(-24, [(1, 7, -40)], -0.25), "b": b.pose(4, [(1, 6, 10)], -0.3), "c": c.pose(30, [(1, 5, 44)], -0.3)}
    basket = {"a": a.line([(78, 182), (36, 168), (-10, 130), (-26, 76), (-6, 36)], keep=12, curl=0.7), "b": b.line([(112, 176), (102, 110), (92, 40), (108, -30)], keep=12, curl=0.8), "c": c.line([(149, 172), (196, 152), (244, 106), (256, 46), (232, 6)], keep=13, curl=0.7)}
    do("chiama", x=".14:4 .3:-5 .5:3 .7:-4 .9:3 1.15:0", roll=".3:0 .5:5 .7:-5 .9:4 1.15:0", y=".14:-7 .3:6 .5:3 .6:6 .8:3 .9:5 1.1:0", squash=".14:.12 .3:-.1 .8:-.07 1.1:0", rear=".14:-3 .3:9 .8:8 1.1:0", head=".3:-8 .8:-6 1.1:0", tail=".3:26 .8:20 1.1:0",
       arms={k: {"poses": [(0, p0), (0.14, shut[k]), (0.3 + 0.04 * i, basket[k]), (0.62, basket[k].plus(0, [(2, 8, s)])), (0.88, basket[k]), (1.26, p0)], "lag": 0.06, "waves": [Wave("curl", 0.10, 2.4, 0.2 * i, 0.4, when=".3:0 .5:1 .8:1 1.0:0")]}
             for i, (k, p0, s) in enumerate((("a", A0, 14), ("b", B0, 10), ("c", C0, -14)))})

    # Incita: quella davanti e quella di mezzo si danno il cinque due volte, poi quella dietro indica avanti.
    apart = {"a": a.pose(18, [(2, 7, 30)], 0.1), "b": b.pose(-14, [(2, 6, -24)], 0.0)}
    clap = {"a": a.pose(-16, [(2, 7, -50)], 0.3), "b": b.pose(26, [(2, 6, 40)], 0.28)}
    point = c.line([(149, 172), (138, 118), (96, 76), (36, 66), (-30, 82)], keep=17, curl=0.4)
    do("incita", y=lambda p: 3.4 * np.abs(np.sin(TAU * 2 * p)) * np.sin(np.pi * p), squash=".2:.07 .34:-.05 .5:.05 .62:-.05 1.0:.02 1.4:0", head=".2:4 .55:-5 .8:5 1.2:3 1.45:0", tail=lambda p: 18 * np.sin(TAU * 3 * p) * np.sin(np.pi * p), lid_near=".28:0 .34:.6 .42:0", lid_far=".28:0 .34:.6 .42:0",
       arms={"a": {"poses": [(0, A0), (0.18, apart["a"]), (0.34, clap["a"]), (0.48, apart["a"]), (0.62, clap["a"]), (0.84, a.pose(6, [], 0.2)), (1.4, A0)], "lag": 0.04}, "b": {"poses": [(0, B0), (0.18, apart["b"]), (0.34, clap["b"]), (0.48, apart["b"]), (0.62, clap["b"]), (0.86, b.pose(-6, [], 0.1)), (1.4, B0)], "lag": 0.05},
             "c": {"poses": [(0, C0), (0.4, c.pose(14, [(1, 5, 20)], -0.2)), (0.7, c.pose(20, [(1, 5, 30)], -0.2)), (0.9, point), (1.14, point.plus(3)), (1.46, C0)], "lag": 0.06}})

    # Colpito: il cuscino si ammacca e vola indietro, e le tre spirali si srotolano di colpo dallo spavento; poi si riavvolgono piano.
    burst = {"a": a.line([(78, 182), (44, 144), (-10, 104), (-60, 76)]), "b": b.line([(112, 176), (96, 100), (60, 20), (30, -70)]), "c": c.line([(149, 172), (176, 110), (190, 30), (178, -60)])}
    s = 0.8
    do("colpito", s, x=".07:-15 .2:-21 .4:-9 .56:3 .8:0", y=".08:6 .18:3 .3:-5 .5:0", rear=".09:15 .26:9 .42:-5 .6:1 .8:0", squash=".06:.2 .16:-.1 .3:.12 .46:-.03 .7:0", head=".07:-16 .2:-9 .36:8 .55:0", front=".08:.8 .2:.2 .3:0", ff_x=".1:-10 .26:-14 .34:-14 .46:0", fn_x=".1:-6 .3:-10 .5:-10 .6:0", hn_x=".12:-14 .4:-14 .54:0", hn_y=".06:8 .14:0 .44:0 .49:5 .54:0", ff_y=".1:8 .2:0 .36:0 .41:6 .46:0", tail=".08:34 .2:-26 .4:10 .7:0",
       lid_near=".03:1 .3:1 .42:0", lid_far=".03:1 .3:1 .42:0",
       arms={k: {"poses": [(0, p0), (0.09, burst[k]), (0.2, burst[k].plus(bend, [(3, 12, -bend * 3)])), (0.62 + 0.05 * i, p0.plus(0, [(1, 6, bend)])), (s, p0)], "lag": 0.03} for i, (k, p0, bend) in enumerate((("a", A0, -10), ("b", B0, -14), ("c", C0, -10)))})

    # Schiva: la spirale di dietro si aggrappa a terra e la tira via, a pancia bassa; le altre restano indietro.
    grab = c.line([(149, 172), (196, 158), (244, 188), (286, 244), (312, 250)], keep=16, curl=0.6)
    do("schiva", x=".05:3 .15:-30 .3:-33 .5:0", y=".1:3 .15:-9 .3:-9 .5:0", squash=".12:.2 .3:.18 .5:0", rear=".12:-6 .3:-4 .5:0", head=".12:9 .3:4 .5:0", front=".04:0 .1:1 .36:1 .5:0", back=".04:0 .1:1 .36:1 .5:0", fn_x=".12:14 .3:6 .5:0", ff_x=".12:16 .3:8 .5:0", hn_x=".12:8 .3:0", tail=".14:-26 .4:14 .55:0",
       arms={"a": {"poses": [(0, A0), (0.13, a.line([(78, 182), (36, 168), (-14, 164), (-50, 150)], keep=12, curl=0.7)), (0.34, a.pose(-14, [], -0.2)), (0.55, A0)], "lag": 0.03}, "b": {"poses": [(0, B0), (0.13, b.line([(112, 176), (80, 120), (28, 92), (-26, 84)], keep=14, curl=0.7)), (0.36, b.pose(-10, [], -0.2)), (0.55, B0)], "lag": 0.04},
             "c": {"poses": [(0, C0), (0.09, grab), (0.2, grab.plus(-14, [(1, 6, 30)])), (0.32, c.pose(-8, [], 0.2)), (0.55, C0)], "lag": 0.02}})

    # Balza: torna indietro volando all'indietro, con le tre braccia tese in avanti come nastri; atterra di sedere e le braccia le passano sopra.
    trail = {"a": a.line([(78, 182), (30, 170), (-30, 156), (-86, 148)], keep=14), "b": b.line([(112, 176), (74, 124), (8, 98), (-72, 92)], keep=16), "c": c.line([(149, 172), (124, 110), (56, 62), (-30, 50)], keep=16)}
    do("balza", y=".08:-6 .2:14 .34:8 .42:0 .48:-9 .7:0", squash=".07:.12 .2:-.1 .42:.05 .48:.17 .6:-.03 .7:0", rear=".08:-6 .22:14 .4:9 .5:-3 .7:0", head=".2:8 .46:-8 .7:0", front=".08:0 .14:1 .36:1 .44:0", back=".08:0 .14:1 .36:1 .44:0", fn_x=".08:0 .2:10 .42:0", ff_x=".08:0 .2:12 .42:0", hn_x=".08:0 .2:8 .42:0", fn_g=".08:0 .2:-20 .42:0", ff_g=".08:0 .2:-20 .42:0", tail=".2:-22 .46:24 .7:0",
       arms={k: {"poses": [(0, p0), (0.08, p0.plus(-6)), (0.22, trail[k]), (0.36, trail[k]), (0.52, p0.plus(-16, [(1, 6, -26)])), (0.7, p0)], "lag": 0.04} for k, p0 in (("a", A0), ("b", B0), ("c", C0))})

    # Cade: le spirali si srotolano una alla volta e cadono lunghe attorno; poi le zampotte si aprono e il cuscino si posa. Sorride ancora.
    fold = {"a": a.pose(-6, [(1, 6, -10)], -0.2), "b": b.pose(-10, [], -0.2), "c": c.pose(8, [], -0.2)}
    up = {"a": a.line([(78, 182), (52, 140), (20, 100), (-20, 74)]), "b": b.line([(112, 176), (106, 100), (90, 20), (60, -60)]), "c": c.line([(149, 172), (190, 120), (232, 60), (282, 20)])}
    lie = {"a": a.line([(78, 182), (42, 176), (10, 214), (-22, 246), (-78, 249)], keep=16, curl=0.5, free=0), "b": b.line([(112, 176), (96, 130), (50, 122), (14, 160), (-6, 214), (-36, 246), (-100, 249)], keep=18, curl=0.5), "c": c.line([(149, 172), (186, 158), (222, 186), (244, 236), (290, 248), (350, 249)], keep=18, curl=0.5)}
    lying = do("cade", y=".1:4 .3:0 .35:-3 .8:-2 1.05:-17 1.15:-15 1.7:-16", x=".08:-6 .4:-2 1.7:-2", rear=".1:9 .35:-3 .6:2 .85:0 1.7:0", roll=".85:0 1.1:3 1.7:3", squash=".1:-.06 .35:.06 .8:.02 1.06:.16 1.2:.1 1.7:.12", head=".1:-9 .35:5 .8:3 1.08:9 1.7:7", tail=".1:20 .8:0 1.1:-46 1.7:-50", nub1=".9:0 1.2:-30 1.7:-30",
              fn_x=".8:0 1.05:22 1.7:22", fn_g=".8:0 1.05:-46 1.7:-46", fn_y=".8:0 1.05:3 1.7:3", ff_x=".7:0 .95:5 1.7:5", ff_g=".7:0 .95:-8 1.7:-8", ff_y=".7:0 .95:3 1.7:3", hn_x=".85:0 1.08:-24 1.7:-24", hn_g=".85:0 1.08:50 1.7:50", hn_y=".85:0 1.08:3 1.7:3",
              lid_near=".06:0 .1:.8 .22:.8 .34:.3 .8:.55 1.05:1 1.7:1", lid_far=".06:0 .1:.8 .22:.8 .34:.3 .8:.55 1.05:1 1.7:1",
              arms={k: {"poses": [(0, p0), (0.1, fold[k]), (t0, fold[k]), (t0 + 0.2, up[k]), (t0 + 0.52, lie[k]), (1.7, lie[k])], "lag": 0.1} for k, p0, t0 in (("b", B0, 0.16), ("c", C0, 0.36), ("a", A0, 0.6))})

    # Si rialza: prima apre un occhio, poi le zampe la tirano su, e le spirali si riavvolgono una alla volta.
    from rig_four import rise
    clip = rise(r, lying, 1.6, leave=(0.35, 0.8), y=".6:0 .82:5 1.0:-3 1.2:0", squash=".6:0 .82:-.06 1.0:.05 1.2:0", head=".5:0 .8:-8 1.1:0", lid_near="0:0 .3:0")
    n = len(clip["tracks"]["body.y"])
    at = np.linspace(0, 1.6, n)
    for name, t0 in (("lid_near", 0.22), ("lid_far", 0.5)):
        clip["tracks"][f"{name}.lungo"] = np.clip(1 - (at - t0) / 0.14, 0, 1)
    st.keep("si_rialza", clip, {k: {"poses": [(0, lie[k]), (t0, lie[k]), (t0 + 0.3, up[k].plus(0, [(1, 6, bend)])), (t0 + 0.62, p0), (1.6, p0)], "lag": 0.12} for k, p0, t0, bend in (("a", A0, 0.3, 10), ("b", B0, 0.45, 14), ("c", C0, 0.6, -12))})

    # --- Umori ---
    # Stanca: le spirali pendono srotolate, una struscia per terra; ansima.
    droop = {"a": a.line([(78, 182), (48, 164), (20, 186), (8, 226), (16, 244)], keep=12, curl=0.6), "b": b.line([(112, 176), (98, 134), (60, 122), (24, 150), (10, 206), (24, 244)], keep=15, curl=0.6), "c": c.line([(149, 172), (186, 160), (222, 186), (240, 232), (266, 248)], keep=14, curl=0.6)}
    do("stanco", 3.4, loop=True, x=lambda p: 5 * np.sin(TAU * p) , roll=lambda p: 3.2 * np.sin(TAU * p - 0.5), y=lambda p: -8 + 2.2 * np.sin(TAU * 2 * p), squash=lambda p: 0.08 + 0.05 * np.sin(TAU * 2 * p - 0.4), rear=-3, head=lambda p: 9 + 2.5 * np.sin(TAU * 2 * p - 0.8), tail=lambda p: -34 + 4 * np.sin(TAU * p), fn_x=6, ff_x=7, hn_x=-7, lid=lambda p: 0.55 + 0.12 * np.sin(TAU * p),
       arms={k: {"poses": [(0, droop[k])], "waves": [Wave("sway", 9, 1, 0.3 * i, 0.4), Wave("curl", 0.07, 2, 0.2 * i, 0.3)]} for i, k in enumerate("abc")})
    # Spaventata: le tre spirali le si stringono addosso, strette strette, e tremano; occhi grandi.
    hug = {"a": a.pose(-30, [(2, 7, -20)], -0.4), "b": b.pose(2, [(1, 6, 30)], -0.45), "c": c.pose(36, [(1, 5, 40)], -0.45)}
    shake = lambda much, times, off=0.0: (lambda p: much * np.sin(TAU * (times * p + off)))
    do("teme", 1.6, loop=True, x=[-7, shake(0.9, 14), ".2:0 .3:-4 .8:-3 .95:3 1.3:2 1.5:0"], y=[-8, shake(0.5, 14, 0.3), ".2:0 .28:3 .4:0 .85:0 .92:3 1.05:0"], squash=lambda p: 0.10 + 0.03 * np.sin(TAU * 2 * p), rear=4, head=lambda p: 6 + 3 * np.sin(TAU * p), fn_x=-7, ff_x=-9, hn_x=7, tail=-40,
       eye_near_lungo=0.10, eye_near_largo=0.14, eye_far_lungo=0.10, eye_far_largo=0.14, lid="1.1:0 1.16:1 1.2:1 1.28:0 1.6:0",
       arms={k: {"poses": [(0, hug[k])], "waves": [Wave("sway", 6, 14, 0.2 * i, 0.8), Wave("curl", 0.05, 2, 0.3 * i, 0.3)]} for i, k in enumerate("abc")})
    # Pronta: si dondola bassa, le spirali puntate avanti che si aprono e si chiudono come mani.
    aim = {"a": a.line([(78, 182), (42, 160), (4, 146), (-14, 120)], keep=9, curl=0.95), "b": b.line([(112, 176), (92, 118), (56, 82), (16, 76)], keep=11, curl=0.95), "c": c.line([(149, 172), (156, 120), (140, 70), (104, 40)], keep=9, curl=0.95)}
    do("pronto", 1.4, loop=True, y=".12:-7 .24:-1 .36:-6 .7:-6 .82:0 .94:-6 1.1:-1 1.22:-6 1.4:-5", x=".24:7 .5:5 .82:-3 1.1:1 1.4:3", squash=lambda p: 0.06 + 0.03 * np.sin(TAU * 2 * p), dive=4, head=lambda p: -3 + 2 * np.sin(TAU * p), fn_x=7, ff_x=7, hn_x=-6, tail=lambda p: 14 + 12 * np.sin(TAU * 2 * p), lid=0.2,
       arms={k: {"poses": [(0, aim[k])], "waves": [Wave("curl", 0.17, 1, 0.33 * i, 0.3), Wave("sway", 12, 1, 0.33 * i, 0.3)]} for i, k in enumerate("abc")})
    # Esulta: un salto con le spirali che schizzano su dritte e si riarrotolano.
    cheer = {"a": a.line([(78, 182), (46, 130), (24, 66), (20, 0)], keep=13), "b": b.line([(112, 176), (108, 100), (112, 10), (116, -50)], keep=15), "c": c.line([(149, 172), (176, 116), (200, 50), (216, -20)], keep=15)}
    do("esulta", x=".12:-4 .24:7 .4:-6 .54:3 .66:0", roll=".12:4 .24:-9 .4:8 .54:-2 .66:0", y=".09:-9 .2:20 .3:18 .5:-5 .66:0", squash=".09:.16 .2:-.12 .42:0 .51:.13 .66:0", head=".2:-10 .5:4 .66:0", front=".1:0 .15:1 .4:1 .48:0", back=".1:0 .15:1 .4:1 .48:0", fn_g=".1:0 .25:24 .46:0", ff_g=".1:0 .25:-24 .46:0", hn_g=".1:0 .25:-24 .46:0", tail=".1:-20 .25:34 .66:0",
       arms={k: {"poses": [(0, p0), (0.09, p0.plus(0, [(1, 6, s)])), (0.21 + 0.03 * i, cheer[k]), (0.36, cheer[k]), (0.62, p0)], "lag": 0.03} for i, (k, p0, s) in enumerate((("a", A0, 20), ("b", B0, 20), ("c", C0, -20)))})
    # Trionfa: le tre spirali fanno la ola, una dopo l'altra, avanti e indietro, e lei si dondola sotto.
    do("trionfa", y=".09:-8 .21:14 .34:12 .5:-6 .64:10 .76:9 .95:-4 1.12:0", x=".2:5 .55:-6 .9:3 1.12:0", squash=".09:.14 .21:-.08 .5:.12 .64:-.06 .96:.09 1.12:0", roll=".25:-7 .62:8 .95:-2 1.12:0", head=".25:-7 .62:-7 1.0:0", front=".1:0 .15:1 .42:1 .5:0 .56:0 .6:1 .84:1 .92:0", back=".1:0 .15:1 .42:1 .5:0 .56:0 .6:1 .84:1 .92:0", tail=lambda p: 26 * np.sin(TAU * 3 * p) * np.sin(np.pi * p), lid=".3:0 .4:.6 .7:.6 .85:0",
       arms={k: {"poses": [(0, p0), (0.1 + 0.07 * i, p0.plus(0, [(1, 6, s)], )), (0.22 + 0.09 * i, cheer[k]), (0.4 + 0.07 * i, p0.plus(-s, [], )), (0.58 + 0.09 * (2 - i), cheer[k].plus(-0.4 * s)), (1.1, p0)], "lag": 0.03} for i, (k, p0, s) in enumerate((("a", A0, 20), ("b", B0, 20), ("c", C0, -20)))})
    # Sussulta: le spirali scattano indietro come lumache toccate, tutte dalla stessa parte, e lei si rannicchia e sbircia.
    away = {"a": a.pose(-52, [(1, 6, -30)], -0.4), "b": b.pose(-40, [(1, 6, -20)], -0.4), "c": c.pose(-32, [(1, 5, -16)], -0.4)}
    do("sussulta", x=".07:-9 .3:-5 .6:0", y=".06:7 .14:-7 .35:-5 .6:0", squash=".06:-.08 .14:.16 .35:.1 .6:0", rear=".07:8 .2:2 .6:0", head=".07:-8 .2:5 .6:0", eye_near_lungo=".04:.16 .3:.1 .6:0", eye_near_largo=".04:.2 .3:.14 .6:0", eye_far_lungo=".04:.16 .3:.1 .6:0",
       eye_far_largo=".04:.2 .3:.14 .6:0", tail=".1:-34 .6:0", arms={k: {"poses": [(0, p0), (0.1, away[k]), (0.26, away[k].plus(0, [(1, 6, 8)])), (0.58, p0)], "lag": 0.03} for k, p0 in (("a", A0), ("b", B0), ("c", C0))})
    made = bk.tidy(st.finish())
    hurried(made, "cade", 1.3)
    return gently(made, teme=0.5, pronto=0.7)
