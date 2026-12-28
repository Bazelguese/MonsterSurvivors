"""Il suono delle tre camminate, coi tempi dei passi veri. python3 suono.py capofila|padrone|cercatore"""
from voci import *
import voci, importlib
w = sys.argv[1]; F = importlib.import_module("w_" + w).Film(); voci.LEN = F.LONG; LEN = F.LONG; m = Mix(); wind(m, .38, LEN)
def drone(at, s, notes, g):
    t = T(s); m.add(sum(np.sin(2 * np.pi * hz(n) * t + i) + .4 * np.sin(4 * np.pi * hz(n) * 1.003 * t) for i, n in enumerate(notes)) * np.minimum(t / (s * .4), 1) * np.clip((s - t) / (s * .25), 0, 1), at, g, 0, .5)
def scrape(s, lo=300, hi=2600): t = T(s); return band(nz(s), lo, hi) * (np.sin(np.pi * t / s) ** 1.2) * (.55 + .45 * np.sin(2 * np.pi * 17 * t + 3 * np.sin(9 * t)))
def breath(s, inn=True, rough=.0): t = T(s); x = band(nz(s), 260 if inn else 180, 1500 if inn else 900) * np.sin(np.pi * (t / s) ** (.7 if inn else 1.3)) ** 1.4; return x * (1 - rough + rough * (np.sin(2 * np.pi * 31 * t) > 0))
def growl(s, f=52, g=1.):
    t = T(s); p = np.cumsum(f * (1 + .12 * np.sin(2 * np.pi * 1.3 * t) + .05 * rng.normal(size=len(t)).cumsum() / np.sqrt(len(t)))) / R; saw = 2 * (p % 1) - 1; return (band(saw * (.6 + .4 * np.sin(2 * np.pi * 23 * t)), 60, 900) + .5 * band(nz(s), 200, 1400) * (saw > 0)) * np.sin(np.pi * t / s) ** .6 * g
def bone(): return clack(rng.uniform(260, 620), .09, .8)
def step(at, big=1., soft=False, pan=0.): m.add(thud(58 if big > 1 else 74, .55), at, .75 * big, pan); m.add(band(nz(.22), 200, 1400 if soft else 2600) * np.exp(-T(.22) / .05), at, .30 * big, pan)
def breaths(a, b, per, g, rough=0.):
    while a < b: m.add(breath(per * .42, True, rough), a, g, .1); m.add(breath(per * .5, False, rough), a + per * .45, g * .8, .1); a += per
if w == "capofila":
    breaths(.6, 11.0, 3.6, .20); m.add(scrape(.35, 80, 500), 2.65, .5); m.add(thud(48, 1.6), 3.2, .9); drone(3.1, 9.5, (26, 27, 38), .05)
    for i, (a, d) in enumerate(F.walk.steps): m.add(scrape(d * .55, 200, 1400), a + d * .2, .42, .2 * (-1) ** i); step(a + d * .93, 1.0, True, .15 * (-1) ** i); m.add(creak(.3, 70), a + d, .16)
    m.add(creak(1.6, 26), 11.6, .6, -.2); [m.add(bone(), a, .30, -.3) for a in (12.2, 12.55, 12.8, 13.05, 13.2)]
    m.add(thud(40, 1.8), 13.6, 1.3)
    for i in range(18): m.add(bone(), 13.8 + 1.05 * (i / 18) ** .8, .42, rng.uniform(-.5, .5), .4)
    m.add(creak(1.2, 40), 13.8, .8); m.add(voice(38, 1.6, "a", .3, .6), 14.3, .25); drone(14.0, 6.4, (24, 25, 31, 36), .10)
    [m.add(clack(300 + 40 * i, .12, .9), 15.12, .30, i / 4 - 1) for i in range(9)]; [m.add(thud(60, .6), a, .9, p) for a, p in ((15.45, .4), (15.8, -.4))]
    for i, (a, d) in enumerate(F.crawl.steps): step(a + d * .92, 1.35, False, .35 * (-1) ** i); m.add(whoosh(.35, 150, 1200), a, .35); m.add(clack(420, .10, .9), a + d * .5, .35)
    m.add(growl(1.4, 46), 18.3, .5); m.add(whoosh(.5, 120, 1800), 19.3, .9); [m.add(clack(rng.uniform(240, 420), .16, 1.), 19.84 + rng.uniform(0, .02), .5, i / 4 - 1) for i in range(9)]; m.add(thud(38, 1.2), 19.85, 1.6)
if w == "padrone":
    pant = lambda a, b, per, g: [m.add(breath(per * .5, k % 2 == 0, .25), a + k * per * .5, g, 0, .2) for k in range(int((b - a) / per * 2))]
    pant(.6, 10.0, .66, .26); drone(.8, 9, (33, 40), .05)
    for i, (a, d) in enumerate(F.walk.steps): step(a + d * .93, .9, False, .15 * (-1) ** i); [m.add(clack(rng.uniform(900, 1500), .03, .5), a + d * .93 + .02 * k, .16) for k in range(3)]
    m.add(whoosh(.5, 150, 900), 6.35, .5); m.add(growl(.5, 80), 6.6, .35)
    m.add(whoosh(.7, 100, 900), 10.2, .4); m.add(voice(45, .9, "o", .08, .4), 11.0, .30); m.add(voice(44, .5, "o", .08, .4, 3), 11.95, .16)      # prova a dare l'ordine
    t = T(.9); m.add(sum(np.sin(2 * np.pi * np.cumsum(hz(74) * (1 + .10 * np.sin(np.pi * t / .9)) * np.ones_like(t)) * k / R) / k ** 1.6 for k in (1, 2, 3)) * np.sin(np.pi * t / .9) ** .8 * .5, 12.55, .26, .1, .6)   # un guaito
    for a in np.arange(14.0, 15.1, 1 / 6.05): m.add(scrape(.10, 600, 4200), a, .55, .3, .15)
    m.add(growl(1.0, 60), 15.2, .6); m.add(scrape(.5, 400, 5000), 15.6, .5); m.add(thud(44, 1.4), 16.0, 1.7); m.add(clack(200, .2, 1.), 16.0, .5)
    for a in np.arange(16.35, 17.2, .21): m.add(whoosh(.2, 300, 2400), a, .5, np.sin(a * 30) * .5); m.add(clack(520, .05, .5), a + .1, .35)
    m.add(growl(1.15, 44, 1.5), 16.85, 1.0, 0, .7); m.add(voice(41, .9, "a", .1, .5, 9), 16.95, .35, 0, .8); drone(17.4, 5.5, (26, 27, 38, 44), .09)
    for i, (a, d) in enumerate(F.trot.steps): step(a + d * .9, 1.2, False, .3 * (-1) ** i); step(a + d * .9 + .07, .7, False, -.3 * (-1) ** i); m.add(clack(560, .05, .4), a + d * .6, .26)
    pant(17.7, 21.2, .42, .42); m.add(growl(1.6, 40, 1.6), 21.25, 1.1, 0, .7); m.add(voice(38, 1.2, "a", .1, .6, 12), 21.35, .4, 0, .8); m.add(thud(36, 1.4), 21.7, 1.5)
if w == "cercatore":
    def gulp(at, g=.4): t = T(.34); m.add(np.sin(2 * np.pi * np.cumsum(160 - 70 * np.sin(np.pi * t / .34)) / R) * np.sin(np.pi * t / .34) ** 2 + .6 * band(nz(.34), 150, 700) * np.sin(np.pi * t / .34) ** 3, at, g, .1, .4)
    for a in np.arange(.7, 13.2, 1.795): gulp(a, .5); m.add(creak(.7, 34), a + .5, .22)
    drone(.8, 12, (28, 34), .05); m.add(voice(50, 1.4, "u", .5, .7, 4), 5.7, .035, 0, .9)
    for i, (a, d) in enumerate(F.walk.steps): [m.add(clack(rng.uniform(700, 1200), .03, .5), a + d * (.45 + .09 * k), .15, .4 * (-1) ** i) for k in range(4)]; step(a + d * .95, 1.0, False, .35 * (-1) ** i); m.add(creak(.4, 55), a + .1, .2)
    for a in (11.55, 11.68, 11.8, 11.92, 12.04, 12.16, 12.28): m.add(clack(rng.uniform(500, 800), .05, .7), a, .4, -.4, .4); m.add(thud(110, .15), a, .3, -.4)
    m.add(clack(1200, .03, .2), 13.4, .0); m.add(thud(66, .6), 14.2, .9, -.3)       # silenzio, poi
    for a, g in ((14.25, .6), (14.6, .8), (14.95, 1.)): gulp(a, g); m.add(creak(.35, 40), a, .7)
    m.add(scrape(.7, 120, 900), 15.0, 1.0); m.add(thud(50, 1.2), 15.38, 1.2); m.add(breath(1.4, True, .4), 15.5, .9, 0, .7)      # il primo respiro dopo anni
    [m.add(clack(1900, .09, .1), a, .25, 0, .7) for a in (15.62, 15.95, 16.4, 17.4, 18.36)]; step(16.6, 1.2, False, .4); drone(16.0, 7, (24, 30, 36, 37), .09); m.add(voice(43, 1.5, "a", .5, .6, 5), 16.7, .16, 0, .8)
    m.add(creak(.4, 90), 17.0, .5); m.add(creak(.35, 110), 17.68, .5); m.add(clack(260, .12, 1.), 18.36, .8)
    for i, (a, d) in enumerate(F.crawl.steps): step(a + d * .92, 1.3, False, .35 * (-1) ** i); m.add(clack(1700, .07, .1), a + d * .5, .16, 0, .6); m.add(creak(.3, 60), a, .3)
    m.add(breath(.5, True, .3), 22.15, .7); m.add(whoosh(.45, 120, 1600), 22.4, .9); m.add(voice(38, 1.2, "a", .06, .7, 8), 22.7, .5, 0, .8); m.add(voice(45, 1.2, "a", .06, .7, 11), 22.72, .4, 0, .8); m.add(thud(38, 1.4), 22.75, 1.5)
m.save("s_%s.wav" % w)
