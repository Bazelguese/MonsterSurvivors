"""La testa del Padrone: il muso della bestia e la faccia di lui."""
from sculpt_core import *
from padrone_coat import coat_down, coat_up, hood_down, hood_up
LIMB = ["hide", "claw"]
GROUPS = ["skin", "gum", "tooth", "tongue", "eye"]
MAN = ["face", "strap", "eye", "dark"]
DRESS = ["scarf", "coat", "hood"]
COL = dict(skin=(150, 136, 128), gum=(120, 60, 56), tooth=(214, 196, 156), tongue=(110, 58, 60), eye=(255, 40, 24), face=(214, 190, 160), strap=(120, 84, 44), scarf=(168, 116, 44), coat=(70, 58, 48), hood=(78, 64, 52), dark=(4, 3, 5))


EYE = (.110, .128, .165)


def teeth_row(c, path, F, start, up, sizes, rng, lean=(0, 0), gum=.30):
    """Denti da persona, uno accanto all'altro come in una bocca vera, ognuno nella sua gengiva."""
    q = np.array([path(u) * F for u in np.linspace(0, 1, 400)]); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; at = L[-1] - start; on = lambda s: np.array([np.interp(s, L, q[:, i]) for i in range(3)])
    for i, (w, h, t, point) in enumerate(sizes):
        s = at - w * .5; at -= w * .97
        if s < .02: break
        a = unit(on(min(s + .02, L[-1])) - on(s - .02)); f = s / L[-1]; j = rng.normal(size=3) * [.055, .05, .05]; d = V(0, up, 0) + V(F[0], 0, 0) * lean[0] + V(0, 0, 1) * lean[1] * max(f - .8, 0) * 5; d = unit(d - a * (a @ d)); d = unit(d + a * j[0] + np.cross(a, d) * j[1]); a = unit(a - d * (a @ d)); o = np.cross(a, d); M = np.stack([a, d, o], 1); h *= 1 + j[2]; p = on(s)
        if not hasattr(c, 'teeth'): c.teeth = []
        c.teeth.append((c.P(p), c.turn @ M, w * c.size, h * c.size, t * c.size, point))
        if point: c.tube("tooth", [p - d * h * .3, p + d * h * .15, p + d * h * .46, p + d * h * .68], [w * .38, w * .46, w * .38, w * .20], k=0, flat=(o, 1.25))
        else: c.box("tooth", p + d * h * .28, (w * .49, h * .50, t * .5), M, min(w, t) * .36, taper=-.22, k=0); c.ball("tooth", p + d * h * .30 + o * t * .16, (w * .40, h * .44, t * .42), M, k=.008); c.ball("tooth", p + d * h * .30 - o * t * .16, (w * .40, h * .44, t * .42), M, k=.008)
        c.ball("gum", p + d * h * .02, (w * .56, h * gum, t * .74), M, k=.012)


def beast(gape=16., part=8., ears=True, at=(0, 0, 0), turn=None, size=1., seed=2, clay=None, neck=None, gaze=None, hid=False):
    c = clay or Clay(GROUPS); base = np.eye(3) if turn is None else turn; at = np.array(at, float); c.place(at, base, size); rng = np.random.default_rng(seed); B = lambda *a, **k: c.ball("skin", *a, **k); T = lambda *a, **k: c.tube("skin", *a, **k)
    # il cranio, e la pelle tirata sopra
    B(*(((0, .055, -.13), (.185, .165, .25)) if not hid else ((0, .030, -.02), (.170, .140, .17))), k=.0); B((0, .10, .06), (.120, .10, .19), k=.10); T([(0, .02, .10), (0, .005, .36), (0, -.030, .66), (0, -.075, .94), (0, -.098, 1.06)], [.140, .118, .092, .082, .066], k=.10, flat=(V(1, 0, 0), 1.10))
    T([(0, .150, -.02), (0, .112, .24), (0, .045, .46), (0, .006, .74), (0, -.016, .96)], [.046, .036, .026, .032, .040], k=.045); B((0, .150, .13), (.085, .055, .10), k=.05)                      # il filo del naso
    B((0, -.052, 1.078), (.058, .038, .052), k=.030); B((.032, -.064, 1.084), (.036, .034, .046), k=.022, both=True); B((0, -.098, 1.075), (.030, .030, .040), k=.02); T([(.062, -.085, .92), (.052, -.112, 1.05), (.010, -.118, 1.108)], [.034, .032, .024], k=.03, both=True)       # tartufo
    T([(.024, .150, .215), (.080, .190, .170), (.140, .178, .085), (.165, .14, .0)] if not hid else [(.024, .135, .200), (.080, .150, .140), (.130, .140, .060), (.150, .11, .0)], [.022, .032, .032, .02] if not hid else [.016, .020, .020, .016], k=.050, both=True)                                                          # arcata sopra l'occhio
    T([(.095, -.020, .46), (.150, -.012, .32), (.192, .010, .16), (.205, .020, .00), (.180, .020, -.14)] if not hid else [(.085, -.030, .46), (.120, -.032, .32), (.140, -.020, .16), (.150, -.010, .00), (.140, .0, -.14)], [.026, .036, .042, .034, .030] if not hid else [.024, .030, .030, .028, .026], k=.045, both=True)     # zigomo
    B((.185, .105, -.03), (.055, .085, .125), k=.06, cut=1, both=True); B((.128, .020, .50), (.040, .050, .20), rot(0, -7, 0), k=.05, cut=1, both=True)          # tempie e guance vuote
    B((.180, -.055, .06), (.050, .045, .14), k=.05, cut=1, both=True); T([(0, .20, -.05), (0, .215, -.22), (0, .15, -.36)] if not hid else [(0, .12, -.05), (0, .10, -.2), (0, .06, -.3)], [.018, .026, .02], k=.05)                    # cresta
    # occhi: affondati, con le palpebre
    E = V(*EYE); er = rot(-6, 34, -14) if gaze is None else gaze; B(E + er @ V(0, .002, .036), (.066, .050, .040), er, k=.030, cut=1, both=True); B(E, .0535, k=.020, both=True)
    B(E + er @ V(.004, -.002, .046), (.046, .0205, .040), er, k=.006, cut=1, both=True); B(E + er @ V(-.044, -.008, .036), (.016, .008, .022), er @ rot(0, 0, 24), k=.006, cut=1, both=True); c.ball("eye", E, .0465 if not hid else .058, k=0, both=True)
    for y, z, w in ((.034, .046, .0045), (.050, .036, .0045), (-.032, .046, .004), (-.047, .034, .004)): T([E + er @ V(x * .05, y * (1 - .55 * x * x), z - .020 * x * x) for x in np.linspace(-1, 1, 6)], [.002, w, w, w, w, .002], k=.008, cut=1, both=True)
    T([E + er @ V(-.050, -.006, .034), E + er @ V(-.085, -.030, .040), E + er @ V(-.100, -.075, .035)], [.010, .006, .003], k=.014, cut=1, both=True)                                  # il solco della lacrima
    # narici a virgola
    T([(.024, -.062, 1.136), (.040, -.056, 1.122), (.060, -.066, 1.090)], [.009, .0115, .004], k=.012, cut=1, both=True); T([(0, -.030, 1.135), (0, -.075, 1.142), (0, -.130, 1.128)], [.003, .005, .005], k=.008, cut=1)
    # bocca di sopra: palato scavato e gengive
    zz = [.20, .34, .50, .66, .82, .95, 1.045]; side = lambda z: np.interp(z, [.1, .3, .6, .85, .98, 1.05, 1.08], [.132, .120, .092, .078, .064, .036, .0]); edge = lambda z: np.interp(z, [.1, .4, .7, .95, 1.08], [-.105, -.112, -.122, -.150, -.156])
    c.ball("skin", (0, -.165, .58), (.074, .075, .56), k=.03, cut=1)
    path = lambda s: (lambda z: V(side(z), edge(z), z))(np.interp(s, [0, .82, 1], [.16, .985, 1.078])); T([path(s) for s in np.linspace(-.02, 1, 12)], [.026, .027, .025, .024, .024, .023, .022, .022, .022, .021, .020, .019], k=.030, both=True); c.tube("gum", [path(s) - V(0, .014, 0) for s in np.linspace(.03, 1, 12)], [.019] * 12, k=.01, both=True)
    # pochi denti, grossi: (larghezza, altezza, spessore, a punta)
    front = [(.074, .125, .046, 0), (.066, .115, .044, 0), (.072, .150, .058, 1)]; back = [(.082, .110, .062, 0)] * 2 + [(.092, .100, .070, 0)] * 8
    for s in (1, -1): teeth_row(c, lambda u: path(np.interp(u, [0, 1], [.02, 1])) - V(.004, .024, 0), V(s, 1, 1), .003, -1, front + back, rng, (-.05, .10))
    # le grinze del naso, quando ringhia
    k = np.clip((gape - 10) / 25, .25, 1); c.waves("skin", .0062 * k, (0, .45, 1), .058, (0, .03, .50), .26, .22, .8); c.waves("skin", .0040, (.55, .5, -.7), .034, (.13, .16, .27), .10, .15, .9); c.waves("skin", .0040, (-.55, .5, -.7), .034, (-.13, .16, .27), .10, .15, .9)
    # orecchie mozzate, tirate indietro
    if ears and not hid:
        for s, cut in ((1, .19), (-1, .13)):
            R = rot(-40, s * 30, -s * 74); o = V(s * .138, .135, -.13); q = lambda x, y, z: o + R @ V(x, y, z); T([q(0, -.05, 0), q(0, .06, 0), q(0, cut, .012), q(s * .01, cut + .055, .03)], [.056, .058, .044, .014], k=.035, flat=(R @ V(0, 0, 1), 2.6)); T([q(0, .0, .034), q(0, .08, .030), q(0, cut, .030)], [.026, .032, .016], k=.014, cut=1, flat=(R @ V(0, 0, 1), 1.4))
            B(q(s * .040, cut + .02, .01), (.026, .030, .05), k=.006, cut=1); B(q(-s * .046, cut * .55, .01), (.016, .012, .05), k=.004, cut=1)
    # mandibola: due mezze, ognuna sul suo cardine
    hinge = V(.115, -.070, -.03)
    for s in (1, -1):
        F = V(s, 1, 1); J = base @ rot(gape, 0, 0) @ rot(0, s * part, 0); c.place(c_at := at + base @ (hinge * F) * size, J, size); jq = lambda x, y, z: V(x, y, z) * F
        c.tube("skin", [jq(.010, .035, -.05), jq(.020, -.035, .02), jq(.006, -.060, .18), jq(-.018, -.052, .42), jq(-.044, -.040, .70), jq(-.076, -.026, .92), jq(-.096, -.012, .985)], [.050, .058, .052, .041, .038, .037, .026], k=.045, flat=(V(1, 0, 0), 1.35))
        c.tube("skin", [jq(.018, .06, .015), jq(.020, .0, .08), jq(.010, -.03, .16)], [.036, .036, .03], k=.05)
        jp = lambda u: V(np.interp(u, [0, .5, .85, 1], [-.004, -.026, -.056, -.092]), np.interp(u, [0, .5, .9, 1], [-.014, -.008, .008, .016]), np.interp(u, [0, .85, 1], [.17, .885, .968]))
        c.tube("skin", [jp(u) * F for u in np.linspace(-.05, 1, 9)], [.022] * 9, k=.03); c.tube("gum", [(jp(u) + V(0, .014, 0)) * F for u in np.linspace(.02, 1, 10)], [.017] * 10, k=.01)
        teeth_row(c, lambda u: jp(u) + V(0, .024, 0), F, .004, 1, [(w * .90, h * .92, d * .95, p) for w, h, d, p in front + back], rng, (-.04, .10))
        c.waves("skin", .003, (0, .2, 1), .05, jq(0, -.05, .25), .2, .2, .9)
    # la pelle fra le due mezze e fra sopra e sotto: tendini che si tirano, non fili appoggiati
    c.place(at, base, size); hj = lambda s, x, y, z: hinge * V(s, 1, 1) + rot(gape, 0, 0) @ rot(0, s * part, 0) @ (V(x, y, z) * V(s, 1, 1))
    for s in (1, -1):
        F = V(s, 1, 1)
        for i, (z, th) in enumerate(((.17, .026), (.255, .017))): a = V(side(z) + .006, edge(z) + .01, z) * F; b = hj(s, .018, -.01, z + .02); m = (a + b) / 2 + V(-s * .012, 0, -.030 - .012 * i); T([a, m, b], [th * 1.5, th, th * 1.5], k=.040, flat=(V(1, 0, 0), 1.4))
    for i, z in enumerate((.02, .08, .14, .20, .26, .32)): a, b = hj(1, -.01, -.075, z), hj(-1, -.01, -.075, z); T([a, (a + b) / 2 + V(0, -.012 - .02 * np.sin(i), -.02), b], [.030, .024 - .0015 * i, .030], k=.055, flat=(V(0, 1, 0), 1.9))
    if hid: c.tube("gum", [(hj(1, -.02, -.050, z) + hj(-1, -.02, -.050, z)) / 2 for z in (.05, .25, .45, .65, .85, .95)], [.034] * 5 + [.030], k=.03, flat=(V(1, 0, 0), 3.4))      # il fondo della bocca: chiusa, non ci si vede attraverso
    c.tube("tongue", [(0, -.17, .0), (0, -.17, .14), (.006, -.185, .34), (.014, -.215 - .003 * gape, .56), (.02, -.235 - .004 * gape, .70)], [.05, .052, .046, .038, .016] if not hid else [.06, .07, .066, .056, .02], k=.02, flat=(V(0, 1, 0), 2.2)); c.waves("tongue", .003, (0, 0, 1), .035, (0, -.2, .4), .4, .15)
    c.place()
    if neck is not None: collo(c, neck)
    # la pelle vista da vicino
    c.noise("skin", .006, 7.); c.noise("skin", .0022, 38., fine=1); c.veins("skin", .0030, 9., (0, .06, -.05), .5, .6, 26.); c.noise("gum", .003, 30., fine=1); c.noise("tooth", .0016, (60, 8, 60), fine=1); c.blend.update(gum=.006, tooth=.004, tongue=.012, eye=.0); c.frame = (at, base, size); c.jaws = [(at + base @ hj(s, 0, -.02, .0) * size, at + base @ hj(s, .05, -.02, .98) * size) for s in (1, -1)]; c.eyes = [(at + base @ (E * V(s, 1, 1)) * size, base @ (np.diag([s, 1., 1]) @ er @ V(.10, -.10, 1)), .0465 * size) for s in (1, -1)]; return c


def collo(c, pts, radii=(.140, .150, .165, .20, .24)):
    """Il collo segue una linea: tendini, trachea e vertebre ci stanno attorno, dentro la stessa pelle."""
    q = curve(pts, 25); R = curve([[r] for r in radii], 25)[:, 0]; t = np.gradient(q, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); x = V(1, 0, 0); up = np.cross(t, x); up *= np.sign(up[0] @ V(0, 1, .2)); c.tube("skin", q, R, k=.08, count=25); at = lambda i, a, m: q[i] + (np.sin(np.radians(a)) * x + np.cos(np.radians(a)) * up[i]) * R[i] * m
    for s in (1, -1):
        for a0, a1, m, r in ((95, 150, .93, .036), (40, 62, .92, .040), (70, 100, .95, .022)): c.tube("skin", [at(i, s * np.interp(i, [0, 24], [a0, a1]), m) for i in range(0, 25, 4)], [r * .8, r, r * 1.05, r, r, r, r], k=.045)
    c.tube("skin", [at(i, 180, .98) for i in range(0, 25, 4)], [.05, .048, .046, .046, .046, .05, .05], k=.05)
    for i in range(1, 25, 2): c.ball("skin", at(i, 0, .97), (.030, .042, .030), k=.05)
    c.waves("skin", .006, t[8], .062, at(8, 180, .8), .34, .3, .9)


def lui(at=(0, 0, 0), turn=None, size=1.15, lit=True, laces=()):
    """La faccia di lui: cuoio conciato, tenuto lucido. Serena, un po' compiaciuta. L'unica cosa curata che ha addosso."""
    c = Clay(MAN); c.place(at, turn, size); B = lambda *a, **k: c.ball("face", *a, **k); T = lambda *a, **k: c.tube("face", *a, **k)
    B((0, .075, -.055), (.205, .262, .250), k=0); B((0, -.130, .010), (.152, .185, .175), k=.09); B((0, -.268, .125), (.050, .040, .040), k=.06); T([(.150, -.05, -.02), (.140, -.175, .02), (.075, -.262, .100)], [.030, .032, .030], k=.06, both=True)
    T([(.018, .080, .198), (.075, .100, .190), (.150, .072, .115), (.178, .03, .05)], [.016, .021, .020, .012], k=.045, both=True); B((.120, -.020, .128), (.058, .036, .046), rot(0, 30, 12), k=.055, both=True); B((.150, -.118, .125), (.040, .066, .040), k=.07, cut=1, both=True)
    B((.080, .032, .222), (.050, .036, .040), rot(0, 18, 0), k=.035, cut=1, both=True); B((.080, .030, .160), (.046, .036, .040), rot(0, 14, 0), k=.018, both=True)
    T([(0, .075, .196), (0, .020, .216), (0, -.040, .240), (0, -.072, .252)], [.018, .0165, .020, .0245], k=.028); B((.027, -.080, .226), (.0165, .0165, .024), k=.014, both=True); T([(.012, -.098, .236), (.022, -.096, .222)], [.007, .008], k=.006, cut=1, both=True); T([(0, -.108, .222), (0, -.138, .216)], [.006, .008], k=.010, cut=1)
    m = lambda x, y, z: (x, -.160 + y + 2.6 * x * x, z - 5.2 * x * x)
    c.tube("face", [m(x, .012 - .004 * (abs(x) < .01), .204) for x in np.linspace(-.066, .066, 9)], [.002, .006, .0100, .0125, .0118, .0125, .0100, .006, .002], k=.016); c.tube("face", [m(x, -.016, .200) for x in np.linspace(-.056, .056, 9)], [.002, .0065, .0110, .0142, .0155, .0142, .0110, .0065, .002], k=.016); c.tube("face", [m(x, 0, .218) for x in np.linspace(-.076, .076, 11)], [.003] + [.0042] * 9 + [.003], k=.005, cut=1)
    T([(.036, -.075, .212), (.066, -.115, .186), (.082, -.160, .158)], [.003, .006, .003], k=.012, cut=1, both=True); B((0, -.212, .190), (.040, .012, .020), k=.02, cut=1)
    # palpebre socchiuse, e i buchi da cui guarda lei
    for y, w in ((.019, .0032), (-.020, .0026)): T([(.080 + .036 * x, .030 + y * (1 - .6 * x * x), .202 - .016 * x * x - .012 * x) for x in np.linspace(-1, 1, 7)], [.001, w, w, w, w, w, .001], k=.005, cut=1, both=True)
    c.shell("face", .018)
    c.holes = len(c.ops); B((.080, .028, .200), (.034, .0150, .09), rot(0, 10, 4), k=.004, cut=1, both=True); c.holes = (c.holes, len(c.ops))
    # il bordo: tagliato male, coi buchi dove passano i lacci
    c.plane("face", (0, 0, -.040), (0, -.20, -1), k=.006); rng = np.random.default_rng(4)
    for a in np.linspace(0, 2 * np.pi, 15)[:-1]: p = V(np.sin(a) * .205, .02 + np.cos(a) * .27, -.040 - .054 * np.cos(a)); B(p + V(0, 0, -.004) + rng.normal(size=3) * .008, (.018 + .014 * rng.random(), .018 + .014 * rng.random(), .022 + .022 * rng.random()), k=.010, cut=1)
    for s in (1, -1):
        for y in (.085, -.075):
            p = V(s * (.196 if y > 0 else .160), y, .012); B(p, .0095, k=.003, cut=1)
    c.place()      # i lacci: punti veri nel mondo, fra un buco e quello che stringono
    c.laces = [(np.array(p), r) for p, r in laces]
    for pts, r in laces: c.tube("strap", pts, [r * .8] + [r] * (len(pts) - 2) + [r * .7], k=0, flat=((0, 1, .2), .62), count=8 * len(pts))
    c.place(at, turn, size)
    c.noise("face", .0035, 9.); c.noise("face", .0011, 46., fine=1); c.veins("face", .0010, 9., fine=1, sharp=60.); c.waves("face", .0016, (0, 1, .1), .020, (0, .17, .19), .12, .12, .8, fine=1); c.noise("strap", .002, 40., fine=1)
    c.ball("dark", (.080, .028, .126), (.056, .048, .060), k=0, both=True)
    if lit: c.ball("eye", (.0795, .0275, .1765), .0130, k=0, both=True)
    c.blend.update(strap=.0, eye=0, dark=0); c.frame = (np.array(at, float), np.eye(3) if turn is None else turn, size); c.eyes = [(c.P((s * .0795, .0275, .1765)), c.turn @ V(0, 0, 1), .0130 * size) for s in (1, -1)]; return c


def vesti(c, ring, tilt, r, tails):
    """La sciarpa del suo padrone, uguale a quella del domatore: due fasce larghe girate strette e storte, e le code piatte."""
    around = np.linspace(0, 2 * np.pi, 25)
    for wide, down, turn, seed in ((r * 1.10, -.095, rot(6, 0, -5), 0.), (r, .055, rot(-7, 0, 4), 2.)):      # sotto la più larga, sopra l'altra
        for j in range(-2, 3):
            pts = []
            for a in around:
                fat = 1 + .10 * np.sin(2 * a + seed) + .05 * np.sin(5 * a + seed * 2)
                rr = wide - .010 * j * j + .010 * np.sin(3 * a + 1.9 * j + seed)
                pts.append(ring + tilt @ (V(0, down, 0) + turn @ V(rr * np.sin(a), .040 * j * fat + .010 * np.sin(2 * a + 1.3 * j), rr * .95 * np.cos(a))))
            c.tube("scarf", pts, [.046, .043, .040, .043, .046][j + 2:j + 3] * 25, k=.022, count=73)
    c.tails = []
    for pts, half in tails:
        q = curve(pts, 9)
        c.tails.append(q)
        across = unit(np.cross(q[-1] - q[0], V(0, 0, 1)))
        across = across * np.sign(across[0])
        for e in np.linspace(-1, 1, 7):      # si apre scendendo, e in fondo è tagliata di sbieco
            line = [p + across * half * e * (.55 + .45 * min(i / 4, 1)) + V(0, 0, .010 * np.sin(e * 5 + i * .6)) for i, p in enumerate(q)]
            line[-1] = line[-1] + V(0, .055 * e, 0)
            c.tube("scarf", line, [.026] * 9, k=.026, flat=((0, 0, 1), 1.5))
    c.noise("scarf", .005, 8.)
    c.frame = (np.array(ring, float), tilt, 1.)
    c.eyes = []
    return c

O_, K_, ROLL = V(0, .16, .10), 1.16, 6.


def calma():
    """Prima: da lontano è un uomo incappucciato. Poi il muso, che gli esce da dove dovrebbe avere la bocca."""
    Q = rot(-5, 0, ROLL); R = rot(0, 0, ROLL) @ rot(57, 0, 0); sz = .90; mid = O_ + Q @ V(0, .040, .175) * K_; H = mid - V(0, 0, .064) - R @ V(0, EYE[1], EYE[2]) * sz
    hd = beast(20, 3, True, H, R, sz, hid=True, neck=[H + R @ V(0, -.05, -.02), V(0, H[1] - .14, -.26), V(0, -.36, -.30), V(0, -.74, -.35), V(0, -1.12, -.42)], gaze=R.T @ rot(2, 10, 0) @ rot(0, 0, ROLL)); f = lui(O_, Q, K_, False)
    d = Clay(DRESS); coat_up(d); d = vesti(d, V(0, -.67, -.36), rot(9, 0, 3), .325, [([V(.13, -.76, -.03), V(.205, -.92, .035), V(.25, -1.18, .045), V(.27, -1.62, .02)], .110)]); hood_up(d, V(0, .16, -.06)); return [hd, f, d]


def aperta():
    R = rot(-8, -4, 3); H = V(0, 0, 0); hd = beast(33, 13, True, H, R, .95, neck=[H + R @ V(0, .02, -.16), V(0, -.06, -.44), V(0, -.24, -.74), V(0, -.55, -1.02), V(0, -.92, -1.16)]); O, Q, K = V(.05, -1.06, -.34), rot(12, 14, -24), 1.20; h = lambda s, y, dx=0, dz=0: O + Q @ (V(s * ((.196 if y > 0 else .160) + dx), y, .012 + dz) * K); C = V(0, -.52, -.86)
    laces = [([h(1, .085, -.014, .012), h(1, .085, .012, .004), h(1, .085, .03, -.04), V(.27, -.80, -.52), V(.20, -.62, -.50), V(.16, -.52, -.60)], .013), ([h(-1, .085, -.014, .012), h(-1, .085, .012, .004), h(-1, .085, .02, -.05), V(-.17, -.76, -.50), V(-.06, -.62, -.50), V(-.02, -.54, -.60)], .013), ([h(1, -.075, -.014, .012), h(1, -.075, .012, .004), h(1, -.075, .03, -.03), h(1, -.13, .035, -.04), h(1, -.22, .02, -.035)], .011), ([h(-1, -.075, -.014, .012), h(-1, -.075, .012, .004), h(-1, -.11, .03, -.02), h(-1, -.19, .028, -.03)], .011)]
    d = Clay(DRESS); coat_down(d); d.blend.update(coat=0.); d = vesti(d, C, rot(46, 0, 5), .335, [([V(-.17, -.66, -.62), V(-.28, -.84, -.46), V(-.33, -1.12, -.41), V(-.34, -1.52, -.42)], .110)])
    hood_down(d, V(0, -.62, -1.22))
    for p, _ in laces[:2]: p[-2:] = list(d.rest("scarf", [p[-2], p[-1]], .012))
    f = lui(O, Q, K, False, laces); return [hd, f, d]


GROUND, GROUND_B = -4.15, -2.75
VLO, VHI = (-1.35, -4.25, -2.05), (1.35, .72, 1.25)
GLO, GHI = (-1.0, -2.85, -3.60), (1.0, .72, 1.25)


def finger(c, base, way, bend, L, r):
    """Tre falangi con le nocche, e l'unghia."""
    way, bend = unit(way), unit(bend); p = [np.array(base, float)]; a = 0.
    for k, l in enumerate((.40, .33, .27)): a += (8, 22, 26)[k]; d = way * np.cos(np.radians(a)) + bend * np.sin(np.radians(a)); p.append(p[-1] + d * L * l)
    c.tube("hide", p, [r * 1.05, r * .95, r * .85, r * .66], k=.018, count=10); [c.ball("hide", q, r * 1.18, k=.016) for q in p[1:3]]
    c.tube("claw", [p[-1] - d * r * .7, p[-1] + d * r * 1.7 , p[-1] + (d * .8 + bend * .5) * r * 3.4], [r * .62, r * .46, r * .08], k=.0, count=5)


def hand(c, at, M, s, L=.30, spread=1.):
    """at = polso; M: colonne = pollice-verso, dorso, dita. s = quale mano."""
    q = lambda x, y, z: at + M @ V(x, y, z); d = lambda *a: M @ V(*a); c.ball("hide", q(0, 0, .085), (.082, .040, .100), M, k=.05); c.tube("hide", [q(-.01, 0, -.05), q(0, 0, .04)], [.046, .050], k=.05)
    for i, (x, l) in enumerate(((.062, .92), (.022, 1.06), (-.020, 1.), (-.060, .84))): finger(c, q(x, .004, .165 - .012 * abs(i - 1.3)), d(x * 2.6 * spread, .10, 1), d(0, -1, .1), L * l, .0255); c.tube("hide", [q(x * .5, .030, .03), q(x, .024, .15)], [.008, .013], k=.02)
    finger(c, q(.070, -.010, .060), d(.95, -.25, .75), d(-.2, -1, .3), L * .72, .028)


def paw(c, at, M, L=.17):
    """Il piede: quattro dita da cane, larghe, coi cuscinetti."""
    q = lambda x, y, z: at + M @ V(x, y, z); d = lambda *a: M @ V(*a); c.ball("hide", q(0, .012, .05), (.085, .042, .110), M, k=.05)
    for x, l in ((-.066, .86), (-.023, 1.05), (.023, 1.05), (.066, .86)):
        a, b, e = q(x, .018, .10), q(x * 1.25, .040, .10 + L * .55 * l), q(x * 1.35, -.002, .10 + L * l); c.tube("hide", [a, b, e], [.034, .035, .028], k=.022, count=8); c.tube("claw", [e, q(x * 1.40, -.004, .10 + L * l + .035), q(x * 1.42, -.026, .10 + L * l + .078)], [.017, .014, .003], k=0, count=5)


def leg(c, hip, knee, hock, foot, fat=1., flat=1.35):
    """La zampa di dietro: coscia piatta e lunga, garretto alto, tendine staccato."""
    hip, knee, hock, foot = [np.array(x, float) for x in (hip, knee, hock, foot)]; X = V(1, 0, 0); m = lambda a, b, t: a + (b - a) * t
    c.tube("hide", [hip, m(hip, knee, .5), knee], [.175 * fat, .150 * fat, .072], k=.05, flat=(X, flat)); c.tube("hide", [knee, m(knee, hock, .35), hock], [.076, .078, .046], k=.05); c.ball("hide", knee + V(0, .0, .02), .078, k=.04); c.tube("hide", [hock, m(hock, foot, .5), foot], [.050, .042, .052], k=.04)
    back = unit(np.cross(X, foot - hock)) * (1 if np.cross(X, foot - hock)[2] < 0 else -1); c.ball("hide", hock + back * .025 + V(0, .02, 0), .042, k=.03); c.tube("hide", [m(knee, hock, .45) + V(0, 0, -.055), m(knee, hock, .75) + V(0, .005, -.055), hock + back * .035], [.020, .016, .018], k=.02)


def finish(c):
    c.noise("hide", .007, 7.); c.noise("hide", .0022, 38., fine=1); c.veins("hide", .0030, 9., fine=1, sharp=26.); c.blend.update(claw=.004); c.frame = (V(0, 0, 0), np.eye(3), 1.); c.eyes = []; return c


def limbs_up():
    c = Clay(LIMB)
    for s in (1, -1):
        w = V(s * .69, -2.88, -.03); e = V(s * .70, -2.10, -.38); g = e + (w - e) * .20; c.tube("hide", [g, e + (w - e) * .33, (e + w) / 2 + V(s * .01, .0, .01), w], [.066, .076, .066, .044], k=.05); c.tube("hide", [g + V(s * .02, -.06, .03), (e + w) / 2 + V(s * .03, .02, .045), w + V(s * .02, .05, .02)], [.03, .032, .014], k=.03)
        F = unit(V(-s * .05, -1, .22)); B = unit(V(s, 0, .10) - F * (V(s, 0, .10) @ F)); T = np.cross(B, F); T *= np.sign(T[2]); hand(c, w, np.stack([T, B, F], 1), s, .40)
        leg(c, (s * .16, -2.40, -.56), (s * .235, -3.10, -.20), (s * .21, -3.52, -.80), (s * .22, GROUND + .055, -.60)); paw(c, V(s * .22, GROUND + .040, -.60), rot(0, s * 7, 0), .20)
    c.ball("hide", (0, -2.40, -.58), (.21, .20, .17), k=.08); c.tube("hide", [(0, -2.42, -.66), (0, -2.72, -.70), (.02, -3.10, -.71), (.05, -3.42, -.60), (.06, -3.56, -.36), (.03, -3.46, -.14)], [.052, .042, .034, .028, .020, .007], k=.05)
    c.dark = lambda p: .55 + .9 * np.clip((-.50 - p[:, 2]) / .5, -.6, .6) - .75 * np.exp(-((p[:, 1] + 2.95) / .42) ** 2) * (np.abs(p[:, 0]) > .5) + .35 * (p[:, 1] < -3.75)      # mani chiare, dietro scuro
    return finish(c)


def standing(): return calma() + [limbs_up()]


def limbs_down():
    c = Clay(LIMB); G = GROUND_B
    for s in (1, -1):
        e, w = V(s * .485, -1.80, -1.70), V(s * .455, G + .20, -1.47); g = e + (w - e) * .22; c.tube("hide", [g, e + (w - e) * .36, (e + w) / 2 + V(s * .01, 0, -.01), w], [.066, .074, .066, .044], k=.05); c.tube("hide", [g + V(s * .02, -.06, -.02), (e + w) / 2 + V(s * .02, .02, -.030), w + V(s * .01, .05, -.02)], [.03, .030, .014], k=.03)
        F = unit(V(s * .10, -.10, 1)); B = unit(V(0, 1, 0) - F * F[1]); T = np.cross(B, F); T *= -np.sign(T[0]) * s; hand(c, w, np.stack([T, B, F], 1), s, .36, 1.5)
        leg(c, (s * .17, -1.18, -2.78), (s * .30, -1.82, -2.38), (s * .245, -2.13, -3.05), (s * .25, G + .055, -2.88), 1.05, 1.75); paw(c, V(s * .25, G + .040, -2.88), rot(0, s * 7, 0), .20)
    # il ventre magro sotto il cappotto: gabbia fonda, vita stretta, costole
    c.tube("hide", [(0, -1.18, -1.42), (0, -1.16, -1.80), (0, -1.02, -2.22), (0, -1.06, -2.70), (0, -1.10, -2.92)], [.27, .26, .175, .20, .16], k=.08, flat=(V(1, 0, 0), 1.10))
    c.tube("hide", [(0, -.80, -1.25), (0, -.74, -1.60), (0, -.70, -2.0), (0, -.72, -2.40), (0, -.90, -2.80), (0, -1.02, -3.0)], [.13, .13, .12, .12, .11, .06], k=.10); c.tube("hide", [(0, -.95, -1.4), (0, -.90, -2.1), (0, -.98, -2.7)], [.20, .17, .17], k=.12)
    for i, z in enumerate(np.linspace(-1.50, -2.64, 9)): y = np.interp(-z, [1.25, 1.6, 2., 2.4, 2.8], [-.62, -.545, -.515, -.545, -.73]); c.tube("hide", [(0, y - .02, z + .03), (0, y + .075, z - .03)], [.046, .020], k=.03, count=4)      # le vertebre
    for i in range(5): z = -1.62 - .12 * i; r = .255 - .014 * i * i * .6; [c.tube("hide", [(s * r * .9, -.98, z - .02), (s * (r + .0), -1.16, z), (s * r * .55, -1.36 + .03 * i, z + .05)], [.012, .016, .010], k=.03) for s in (1, -1)]
    c.tube("hide", [(0, -1.10, -2.92), (0, -1.50, -2.99), (.03, -1.90, -3.02), (.07, -2.20, -3.02), (.08, -2.38, -2.88), (.04, -2.40, -2.66)], [.052, .042, .034, .028, .020, .007], k=.05)
    c.dark = lambda p: .55 + .9 * np.clip((p[:, 1] + 1.25) / .5, -.5, .6) - .75 * np.exp(-((p[:, 1] - GROUND_B - .1) / .42) ** 2) * (p[:, 2] > -2.) + .35 * (p[:, 1] < -2.3) * (p[:, 2] < -2.)
    return finish(c)


def crawling(): return aperta() + [limbs_down()]


# Dove stanno le due sculture: (angolo basso, angolo alto), e la quota del terreno.
POSES = dict(up=(standing, VLO, VHI, GROUND), down=(crawling, GLO, GHI, GROUND_B))
