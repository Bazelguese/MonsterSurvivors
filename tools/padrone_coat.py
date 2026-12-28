"""Il cappotto di lui, cucito come un capo vero: spalle e maniche attaccate, collo, bavero, doppio petto, martingala, tasche,
risvolti, fodera, spacco dietro. Il cappuccio è dello stesso panno: stretto dalla sciarpa e infilato nel collo.
Le masse grandi si scolpiscono; cuciture, impunture, orli, bottoni e rammendi si dipingono (sew: le legge padrone_paint)."""
from sculpt_core import V, curve, rot, unit
import numpy as np

from sculpt_core import many


def lay(c, group, pts, lift=0.):
    """Appoggia dei punti sulla stoffa. z >= .05: ci arrivano dritti da davanti; oltre c.behind: da dietro; se no dal più vicino."""
    p = np.array(pts, float)
    ops, blend = c.done()
    i, n = c.groups.index(group), len(c.groups)
    far = lambda q: many(q, ops, blend, 0, n, 1., 9.)[1][:, i] - lift
    way = np.where(p[:, 2] >= .05, 1., np.where(p[:, 2] <= c.behind, -1., 0.))
    p[:, 2] = np.where(way > 0, .7, np.where(way < 0, c.behind - .85, p[:, 2]))
    tips = np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1.]])
    for _ in range(40):
        d = far(p)
        g = sum(a * far(p + .004 * a)[:, None] for a in tips)
        g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
        go = np.where((way != 0)[:, None], np.c_[np.zeros(len(p)), np.zeros(len(p)), way], g)
        p = p - go * np.clip(d, -.05, .3)[:, None] * .8
    return p


def sew(c, group, kind, pts, count=60, laid=True):
    """Una linea di sarta sulla stoffa. kind: seam (due pezzi uniti), edge (un lembo che sta sopra: a sinistra di dove va la
    linea), hem (orlo impunturato), button (un punto solo)."""
    q = np.array(pts, float) if len(pts) == 1 else curve(pts, count)
    c.sewn = getattr(c, "sewn", []) + [(group, kind, lay(c, group, q) if laid else q)]


def patch(c, at, across, half, laid=True):
    """Una toppa: dove, il suo lato lungo, mezzi lati."""
    c.patches = getattr(c, "patches", []) + [(lay(c, "coat", [at])[0] if laid else V(*at), unit(across), half)]


def fold(c, group, pts, r=.022, k=.07):
    """Una piega che tira: un dorso morbido e la sua valle accanto."""
    q = lay(c, group, pts, -.004)
    c.tube(group, q, [.004] + [r] * (len(q) - 2) + [.004], k=k)
    c.tube(group, lay(c, group, np.array(pts) + V(0, -r * 2., 0), .012), [.003] + [r * .8] * (len(q) - 2) + [.003], k=k * .8, cut=1)


def cloth_grain(c, group, at):
    c.waves(group, .005, (.25, 1, .15), .19, at, 1.8, .5, .6)
    c.noise(group, .008, 3.5)
    c.noise(group, .0016, 60., fine=1)


def coat_up(c):
    """In piedi: abbottonato alla vita, aperto sotto, più lungo dietro. Largo di spalle: non era suo."""
    c.behind = -.95
    t = lambda pts, r, **k: c.tube("coat", pts, r, **k)
    wide = ((0, 0, 1), 1.30)
    t([(0, -1.02, -.46), (0, -1.28, -.49), (0, -1.62, -.52), (0, -2.02, -.56), (0, -2.34, -.57), (0, -2.76, -.57), (0, -3.22, -.56)], [.33, .41, .395, .340, .365, .425, .490], k=0, flat=wide)
    t([(-.55, -1.42, -.42), (-.50, -1.22, -.42), (-.29, -1.03, -.47), (0, -1.00, -.50), (.29, -1.03, -.47), (.50, -1.22, -.42), (.55, -1.42, -.42)], [.21, .225, .235, .25, .235, .225, .21], k=.12)
    c.ball("coat", (0, -1.20, -.67), (.37, .40, .30), k=.16)      # la gobba, sotto la stoffa
    c.pleat("coat", (0, 0, -.56), 9, .042, -2.06, -2.95, .4)      # dalla vita in giù cade a canne
    c.pleat("coat", (0, 0, -.52), 7, .010, -1.25, -1.75, 2.1)
    # sotto è vuoto, e davanti si apre dal bottone della vita in giù
    t([(0, -2.44, -.56), (0, -2.76, -.57), (0, -3.40, -.56)], [.300, .382, .470], k=.02, cut=1, flat=wide)
    t([(.05, -2.14, -.10), (.03, -2.36, -.08), (.02, -2.70, -.05), (0, -3.40, -.02)], [.015, .20, .30, .37], k=.02, cut=1, flat=((0, 0, 1), .62))
    for s in (1, -1):      # le cosce passano libere
        t([(s * .16, -2.44, -.48), (s * .20, -2.75, -.33), (s * .235, -3.16, -.16)], [.170, .195, .160], k=.02, cut=1, flat=((1, 0, 0), 1.35))
    c.plane("coat", (0, -3.08, -.5), (.08, -1, .10), k=0)
    slit = lambda a, h, r: t([(np.sin(a) * .47, y, -.56 + np.cos(a) * .47 * .77) for y in (-3.30, -3.05, -3.05 + h)], [r * 1.6, r, .004], k=.008, cut=1)
    for a, h, r in ((3.14, .52, .022), (2.2, .13, .040), (-1.35, .20, .034), (-2.45, .09, .05), (1.25, .08, .035)):
        slit(a, h, r)      # lo spacco dietro, e gli strappi dell'orlo
    for s in (1, -1):      # le maniche: attaccate alla spalla, col risvolto in fondo
        t([(s * .50, -1.30, -.42), (s * .625, -1.62, -.405), (s * .69, -1.97, -.385), (s * .705, -2.20, -.31), (s * .705, -2.44, -.225)], [.205, .165, .142, .146, .150], k=.035)
        for y, r, tip in ((-1.80, .024, .05), (-1.92, .030, -.05), (-2.05, .024, .05), (-2.17, .016, -.03)):      # il gomito: la stoffa si ammucchia
            z = np.interp(y, [-2.2, -1.97, -1.6], [-.31, -.385, -.405])
            t(lay(c, "coat", [(s * (.695 + .16 * np.sin(a)), y + tip * np.cos(a * .8), z + .16 * np.cos(a)) for a in np.radians((-75, -25, 30, 85, 130))], -.006), [.004, r, r, r, .004], k=.06)
        t([(s * .705, -2.29, -.280), (s * .706, -2.42, -.235), (s * .706, -2.60, -.170)], [.163, .172, .180], k=.006)
        t([(s * .706, -2.36, -.250), (s * .706, -2.47, -.215), (s * .706, -2.70, -.135)], [.02, .138, .160], k=.006, cut=1)
        c.box("coat", (s * .706, -2.60, -.170), (.24, .125, .24), rot(-18, 0, 0), k=.004, cut=1)
    for s in (1, -1):      # l'ascella alta: alzando il braccio la manica non si porta dietro il fianco
        t([(s * .432, -1.43, -.45), (s * .428, -1.52, -.45), (s * .430, -1.62, -.44), (s * .455, -1.80, -.43)], [.004, .020, .028, .040], k=.012, cut=1, flat=((0, 0, 1), .09))
    for s in (1, -1):      # tira dalle spalle e dai bottoni
        fold(c, "coat", [(s * .34, -1.10, .1), (s * .40, -1.34, .1), (s * .37, -1.62, .1), (s * .24, -1.84, .1)])
        fold(c, "coat", [(s * .13, -1.73, .1), (s * .25, -1.70, .1), (s * .36, -1.60, -.1)], .018)
        fold(c, "coat", [(s * .15, -1.95, .1), (s * .26, -2.02, .1), (s * .35, -2.02, -.3)], .018)
        fold(c, "coat", [(s * .22, -1.10, -1.), (s * .36, -1.36, -1.), (s * .33, -1.74, -1.), (s * .20, -1.96, -1.)], .024)
    # lo scollo, il bavero che ricade, il collo rialzato sotto la sciarpa
    q = lay(c, "coat", [(.0, -1.02, .2), (.005, -1.25, .2), (.02, -1.56, .2)], .035)
    t(q, [.150, .105, .010], k=.010, cut=1, flat=((0, 0, 1), 1.9))
    for s in (1, -1):
        q = lay(c, "coat", [(s * .20, -1.02, .1), (s * .235, -1.22, .1), (s * .175, -1.44, .1), (s * .055 + .03, -1.66, .1)], .004)
        t(q, [.070, .098, .078, .012], k=.004, flat=((s * .45, .1, 1), 4.2))
    ring = [(np.sin(a) * .315, -.955 - .085 * np.cos(a) ** 3 * (np.cos(a) > 0) + .03 * (np.cos(a) < 0), -.455 + np.cos(a) * .285) for a in np.radians(np.linspace(28, 332, 13))]
    t(ring, [.085, .100] + [.105] * 9 + [.100, .085], k=.012, flat=((0, 1, 0), .82))
    # la martingala e le tasche
    q = lay(c, "coat", [(x, -2.03 + .02 * abs(x), -1.2) for x in np.linspace(-.27, .27, 7)], .006)
    t(q, [.046] * 7, k=.004, flat=((0, 0, 1), 2.6))
    for s in (1, -1):
        at = lay(c, "coat", [(s * .335, -2.24, -.30)], -.004)[0]
        c.box("coat", at, (.085, .040, .016), rot(0, s * 52, 0) @ rot(0, 0, -s * 5), .012, 0., .004)
    c.inside = inside_up
    dress_up(c)
    cloth_grain(c, "coat", (0, -1.8, -.5))
    c.blend.update(coat=0.)


def inside_up(p, n, group):
    """Dove si vede il rovescio: la stoffa guarda verso l'asse del corpo."""
    if group == "hood":
        return ((p - V(0, .12, -.20)) * n).sum(1) < -.02
    trunk = (np.abs(p[:, 0]) < .54) & (p[:, 1] < -2.15)
    return trunk & (((p - V(0, 0, -.56)) * n * V(1, 0, 1)).sum(1) < -.05)


def dress_up(c):
    """Le cose cucite del cappotto in piedi."""
    s_ = lambda kind, pts, **k: sew(c, "coat", kind, pts, **k)
    turn = lambda y, r, a0, a1, z=-.56: [(np.sin(a) * r, y, z + np.cos(a) * r * .77) for a in np.linspace(a0, a1, 25)]
    for s in (1, -1):
        s_("seam", [(s * .30, -.93, -.45), (s * .44, -1.0, -.43), (s * .60, -1.10, -.42)])      # la spalla
        arm = lambda a: V(s * .515, -1.36, -.42) + .24 * (np.cos(a) * unit(V(s * .38, .92, 0)) + np.sin(a) * V(0, 0, 1))
        s_("seam", [arm(a) for a in np.radians(np.linspace(-142, 142, 15))], count=90)      # il giro della manica
        s_("seam", [(s * .72, -1.62, -.75), (s * .83, -1.95, -.60), (s * .80, -2.26, -.55)])
        s_("edge", ([(s * .705 + .172 * np.cos(a), -2.275 - .055 * np.sin(a), -.284 + .172 * np.sin(a)) for a in np.linspace(0, 6.283, 25)]), count=120)
        s_("seam", [(s * .42, -1.66, -.55), (s * .36, -2.02, -.56), (s * .40, -2.5, -.56), (s * .47, -3.03, -.56)])      # il fianco
        x = lambda a: s * a
        rim = [(x(.262), -1.02, .1), (x(.300), -1.12, .1), (x(.322), -1.24, .1), (x(.235), -1.46, .1), (x(.06) + .03, -1.665, .1)]
        s_("edge", rim if s < 0 else rim[::-1])
        s_("edge", [(x(.39), -2.20, -.33), (x(.39), -2.285, -.33), (x(.275), -2.285, -.19), (x(.275), -2.20, -.19)][::-s])      # la patta della tasca
        s_("seam", [(x(.315), -1.13, .1), (x(.255), -1.10, .1), (x(.215), -1.04, .1)])      # fra collo e bavero
    s_("edge", [(.165, -1.60, .1), (.180, -1.80, .1), (.175, -2.0, .1), (.150, -2.16, .1)][::-1])      # il lembo che sta sopra
    for x, y in ((.115, -1.74), (.110, -1.97), (-.10, -1.74)):
        s_("button", [(x, y, .1)])
    s_("lost", [(-.10, -1.97, .1)])      # qui il bottone manca: è rimasto il filo
    s_("button", [(.20, -2.035, -1.2)])
    s_("button", [(-.20, -2.035, -1.2)])
    s_("seam", [(0, -1.02, -1.2), (.004, -1.35, -1.2), (0, -1.90, -1.2)])
    s_("seam", [(0, -2.10, -1.2), (0, -2.52, -1.2)])
    s_("hem", turn(-3.03, .47, .75, 6.283 - .75), count=220)
    patch(c, (.79, -2.02, -.62), (.2, 1, .2), (.085, .065))
    patch(c, (-.26, -1.52, -1.0), (.94, .30, 0), (.095, .070))


def hood_up(c, o):
    """Alzato, pesante, vuoto dentro. La sciarpa lo stringe al collo: da lì partono le pieghe."""
    q = lambda x, y, z: o + V(x, y, z)
    h = lambda *a, **k: c.ball("hood", *a, **k)
    h(q(0, .03, -.08), (.352, .455, .46), k=0)
    h(q(0, .28, -.28), (.21, .25, .34), rot(-34, 0, 0), k=.14)      # la punta, che ricade indietro
    h(q(0, .32, .17), (.20, .13, .19), rot(12, 0, 0), k=.10)
    c.tube("hood", [q(0, -.10, -.16), q(0, -.42, -.23), q(0, -.80, -.29), q(0, -1.02, -.32), q(0, -1.40, -.36)], [.305, .312, .285, .310, .34], k=.12, flat=((0, 0, 1), 1.06))
    c.pleat("hood", q(0, 0, -.26), 10, .024, o[1] - .20, o[1] - .74, 1.)
    c.tube("hood", [q(0, .42, .22), q(0, .475, .0), q(0, .47, -.28), q(0, .28, -.52), q(0, -.05, -.55)], [.02, .045, .06, .045, .01], k=.12)      # la costura al centro lo tiene a cresta
    for s in (1, -1):
        fold(c, "hood", [q(s * .20, .34, .05), q(s * .34, .12, -.02), q(s * .34, -.18, -.05), q(s * .26, -.52, -.04)], .024)
        fold(c, "hood", [q(s * .26, .20, -.30), q(s * .36, -.05, -.24), q(s * .34, -.32, -.22), q(s * .27, -.62, -.24)], .026)
        fold(c, "hood", [q(s * .14, .12, -.60), q(s * .22, -.15, -.52), q(s * .20, -.55, -.50)], .024)
    c.shell("hood", .020)
    h(q(0, -.035, .36), (.256, .400, .46), k=.02, cut=1)      # l'apertura, più stretta in basso
    h(q(0, -.40, .26), (.20, .34, .34), k=.05, cut=1)
    rim = [(0, .405, .30), (.12, .375, .285), (.225, .24, .24), (.272, .0, .20), (.240, -.26, .14), (.17, -.48, .10)]
    for s in (1, -1):
        c.tube("hood", [q(s * x, y, z) for x, y, z in rim], [.034, .034, .036, .036, .032, .022], k=.02)      # l'orlo ripiegato
        sew(c, "hood", "hem", [q(s * (x + .035), y + .02 * (y > 0), z - .055) for x, y, z in rim], count=80)
    sew(c, "hood", "seam", [q(0, .56, .10), q(0, .62, -.05), q(0, .60, -.34), q(0, .36, -.68), q(0, -.10, -.66), q(0, -.55, -.62)], count=120)
    cloth_grain(c, "hood", q(0, 0, -.2))
    c.blend.update(hood=0.)


def coat_down(c):
    """Lo stesso cappotto addosso a una bestia: tirato sulla schiena ad arco, scucito dalle vertebre, le falde che pendono."""
    b = lambda *a, **k: c.ball("coat", *a, **k)
    t = lambda pts, r, **k: c.tube("coat", pts, r, **k)
    c.behind = -3.5
    side = V(1, 0, 0)
    b((0, -1.17, -1.46), (.375, .47, .44), k=0)
    t([(0, -.98, -1.30), (0, -.90, -1.75), (0, -.86, -2.15), (0, -.96, -2.62), (0, -1.16, -3.02)], [.34, .34, .285, .315, .26], k=.16, flat=(side, 1.05))
    b((0, -.78, -1.38), (.30, .20, .26), k=.12)
    t([(0, -1.24, -1.62), (0, -1.20, -2.05), (0, -1.20, -2.50), (0, -1.24, -2.90)], [.56, .59, .58, .40], k=.12, flat=(side, 1.62))
    c.pleat("coat", (0, 0, 0), 2.9, .034, -1.05, -1.75, .7, along=True)      # le falde cadono a canne dalla schiena
    b((0, -1.80, -2.30), (.325, .86, .62), k=.03, cut=1)      # sotto è vuoto e aperto
    b((0, -1.92, -2.95), (.345, .92, .52), k=.03, cut=1)
    b((0, -1.95, -1.82), (.30, .60, .30), k=.03, cut=1)
    for s in (1, -1):      # l'orlo: più alto davanti, dove c'è la pancia, e giù verso la groppa
        t([(s * .45, -2.36, -1.70), (s * .45, -2.38, -2.10), (s * .45, -2.44, -2.60), (s * .45, -2.50, -3.30)], [.52] * 4, k=.012, cut=1)
    for s in (1, -1):
        t([(s * .28, -1.02, -1.36), (s * .435, -1.42, -1.56), (s * .480, -1.76, -1.70), (s * .472, -2.08, -1.635), (s * .468, -2.24, -1.59)], [.205, .172, .152, .152, .156], k=.07)
        for y, r, tip in ((-1.58, .020, .05), (-1.69, .026, -.05), (-1.81, .020, .05), (-1.93, .014, -.03)):
            t(lay(c, "coat", [(s * (.472 + .17 * np.sin(a)), y + tip * np.cos(a * .8), -1.68 + .17 * np.cos(a)) for a in np.radians((-75, -25, 30, 85, 130))], -.006), [.004, r, r, r, .004], k=.06)
        t([(s * .470, -2.10, -1.63), (s * .468, -2.24, -1.59), (s * .466, -2.44, -1.53)], [.172, .184, .194], k=.006)
        t([(s * .468, -2.08, -1.63), (s * .467, -2.24, -1.59), (s * .464, -2.50, -1.51)], [.03, .155, .178], k=.006, cut=1)
        c.box("coat", (s * .466, -2.44, -1.53), (.24, .125, .24), rot(-16, 0, 0), k=.004, cut=1)
    b((0, -1.95, -1.82), (.30, .60, .30), k=.03, cut=1)      # il petto respira: le costole non toccano la fodera
    for s in (1, -1):      # tira dalla spalla e dalla schiena
        fold(c, "coat", [(s * .20, -.72, -1.50), (s * .34, -.95, -1.62), (s * .42, -1.25, -1.80)], .024)
        fold(c, "coat", [(s * .16, -.66, -1.95), (s * .32, -.90, -1.90), (s * .38, -1.20, -2.00)], .022)
        fold(c, "coat", [(s * .16, -.70, -2.60), (s * .30, -.95, -2.52), (s * .38, -1.25, -2.50)], .022)
    t([(0, -.95, -2.95), (0, -1.30, -3.15), (.03, -1.72, -3.25), (.05, -2.02, -3.26)], [.27, .30, .29, .25], k=.06, flat=(V(0, 0, 1), 5.))      # la falda dietro
    c.box("coat", (0, -2.11, -3.25), (.40, .20, .30), rot(0, 0, 5), k=.004, cut=1)
    # la schiena l'ha scucito al centro: due tratti aperti coi lembi rialzati
    for w, z0, z1 in ((.090, -1.52, -2.10), (.078, -2.20, -2.72)):
        zz = np.linspace(z0, z1, 5)
        t([(.012 * (-1) ** i, -.52 - .03 * (i in (0, 4)), z) for i, z in enumerate(zz)], [.01, w, w * 1.2, w * .9, .01], k=.012, cut=1, flat=(V(0, 1, 0), .28))
    for s in (1, -1):
        t([(s * .10, -.60, -1.50), (s * .150, -.555, -1.80), (s * .11, -.56, -2.10)], [.006, .022, .006], k=.02)
        t([(s * .10, -.60, -2.22), (s * .135, -.57, -2.46), (s * .09, -.62, -2.72)], [.006, .020, .006], k=.02)
        t([(s * .10, -.86, -1.02), (s * .21, -1.14, -.99), (s * .15, -1.50, -1.09)], [.05, .095, .015], k=.012, flat=((s * .3, .2, 1), 3.0))      # il bavero che pende
        q = lay(c, "coat", [(s * x, y, z) for x, y, z in ((.10, -.60, -2.16), (.24, -.74, -2.17), (.36, -1.0, -2.18), (.40, -1.22, -2.19))], .006)
        t(q, [.040] * 4, k=.004, flat=((s * .8, .6, 0), 2.4))      # la martingala, strappata in due
    for s, z, y0, h, r in ((1, -2.06, -1.98, .24, .045), (-1, -2.22, -2.0, .34, .05), (1, -2.50, -2.02, .20, .045), (-1, -2.74, -2.05, .16, .05), (1, -2.90, -2.08, .30, .045), (.12, -3.2, -2.04, .46, .022)):
        t([(s * .40, y0 - .12, z), (s * .40, y0, z), (s * .38, y0 + h, z + .03)], [r * 1.7, r, .004], k=.010, cut=1)      # strappi, e lo spacco dietro
    for s in (1, -1):      # le cosce passano libere
        t([(s * .175, -1.30, -2.70), (s * .235, -1.50, -2.56), (s * .30, -1.86, -2.34)], [.190, .262, .220], k=.02, cut=1, flat=(side, 1.42))
    c.inside = inside_down
    dress_down(c)
    cloth_grain(c, "coat", (0, -1.1, -2.))


def inside_down(p, n, group):
    if group == "hood":
        return np.zeros(len(p), bool)
    out = np.where(p[:, 2] < -3.0, -n[:, 2], np.sign(p[:, 0]) * n[:, 0])
    return (p[:, 1] < -1.25) & (np.abs(p[:, 0]) < .56) & (p[:, 2] < -1.86) & (out < -.25)


def dress_down(c):
    s_ = lambda kind, pts, **k: sew(c, "coat", kind, pts, **k)
    for s in (1, -1):
        s_("seam", [(s * .20, -.70, -1.18), (s * .30, -.80, -1.36), (s * .36, -.98, -1.50)])
        arm = lambda a: V(s * .335, -1.12, -1.40) + .23 * (np.cos(a) * unit(V(s * .62, .70, -.30)) + np.sin(a) * unit(V(0, .4, 1)))
        s_("seam", [arm(a) for a in np.radians(np.linspace(-120, 120, 13))], count=90)
        s_("seam", [(s * .50, -1.50, -1.80), (s * .52, -1.80, -1.86), (s * .50, -2.08, -1.80)])
        s_("edge", ([(s * .470 + .172 * np.cos(a), -2.085 - .045 * np.sin(a), -1.635 + .172 * np.sin(a)) for a in np.linspace(0, 6.283, 25)]), count=120)
        s_("seam", [(s * .38, -1.05, -1.75), (s * .41, -1.12, -2.10), (s * .42, -1.14, -2.60), (s * .34, -1.15, -2.95)])
        s_("hem", [(s * .40, -1.84, -1.95), (s * .41, -1.87, -2.3), (s * .41, -1.90, -2.65), (s * .36, -1.94, -2.95)], count=160)
        s_("button", [(s * .37, -1.06, -2.18)])
        s_("edge", [(s * .105, -.90, -.95), (s * .30, -1.12, -.98), (s * .24, -1.34, -1.02), (s * .15, -1.52, -1.07)][::s])
    s_("seam", [(0, -.62, -1.20), (0, -.56, -1.50)])
    s_("seam", [(0, -.70, -2.76), (0, -.95, -3.6), (0, -1.50, -3.6)])
    s_("hem", [(-.24, -1.87, -3.6), (0, -1.86, -3.6), (.26, -1.84, -3.6)])
    patch(c, (.40, -1.45, -2.32), (0, .3, 1), (.095, .070))
    patch(c, (.52, -1.86, -1.84), (.1, 1, .2), (.085, .065))


def hood_down(c, nape):
    """Caduto sulle spalle: tre pieghe morbide attorno alla nuca, l'orlo cucito in cima."""
    for y, z, r, w in ((0, 0, .080, .38), (-.09, -.10, .100, .46), (-.23, -.13, .095, .41)):
        c.tube("hood", [nape + V(w * np.sin(a) * 1.02, y - .10 * abs(np.sin(a)) ** 3, z + .30 - w * .85 * np.cos(a)) for a in np.linspace(-1.75, 1.75, 9) * .80], [r * .75, r * .9, r, r, r * 1.1, r, r, r * .9, r * .75], k=.075, flat=((0, .8, -.6), 1.4))
    sew(c, "hood", "hem", [nape + V(.38 * np.sin(a) * 1.02, .10 - .10 * abs(np.sin(a)) ** 3, .30 - .30 * np.cos(a)) for a in np.linspace(-1.2, 1.2, 9)], count=90)
    sew(c, "hood", "seam", [nape + V(0, .06, -.05), nape + V(0, -.06, -.24), nape + V(0, -.24, -.24)])
    cloth_grain(c, "hood", nape)
    c.blend.update(hood=0.)
