"""I tagli del trailer. from/to e la prima voce di ogni punto di `at` sono in battute (1 battuta = 1,714 s = 102,9 fotogrammi);
la seconda voce di `at` e' il fotogramma della ripresa. Due o piu' punti = la ripresa si tende fra quelli (rallenti e fermi)."""
WHITE = (255, 250, 235)


def hits(clip, start, marks, end, **more):
    """Raffica: marks = [(battuta, fotogramma del colpo)]. Dopo ogni colpo un fermo corto, poi riparte."""
    at = [start]
    for bar, f in marks:
        at += [(bar, f), (bar + 0.05, f + 5), (bar + 0.20, f + 8)]
    at.append(end)
    return dict({"from": start[0], "to": end[0], "clip": clip, "at": at, "kick": [(b, 0.09) for b, _ in marks],
                 "hear": [[start[0], start[1]]] + [[b, f] for b, f in marks]}, **more)


CUTS = [
    # 1. Silenzio
    {"from": 0, "to": 5, "clip": "lake", "at": [(0, 176)], "fade": (50, 0), "sound": 0.22},
    # 2. Contrasto: la stessa creatura, al sole e corrotta
    {"from": 5, "to": 7, "clip": "walk", "at": [(5, 359)], "fade": (8, 0), "sound": 0.25},
    {"from": 7, "to": 8, "clip": "friend", "at": [(7, 200)], "flip": True, "zoom": (1.0, 1.06), "sound": 0.2},
    {"from": 8, "to": 10, "clip": "pact", "at": [(8, 164), (10, 310)], "zoom": (1.06, 1.22), "center": (0.5, 0.45), "sound": 0.0},
    # 3. Caos
    {"from": 10, "to": 11, "clip": "back", "at": [(10, 340)], "sound": 0.4, "zoom": (1.0, 1.28), "center": (0.5, 0.62), "kick": [(10, 0.08)]},
    {"from": 11, "to": 11.5, "clip": "eyes", "at": [(11, 206)], "sound": 0.3, "kick": [(11, 0.06)]},
    {"from": 11.5, "to": 12, "clip": "ride", "at": [(11.5, 222)], "sound": 0.5},
    {"from": 12, "to": 12.5, "clip": "ring", "at": [(12, 190)], "sound": 0.4, "kick": [(12, 0.05)]},
    {"from": 12.5, "to": 13.25, "clip": "ride", "at": [(12.5, 300)], "sound": 0.5},
    {"from": 13.25, "to": 13.5, "clip": "eyes", "at": [(13.25, 318)], "sound": 0.3},
    {"from": 13.5, "to": 14, "clip": "ring", "at": [(13.5, 296)], "sound": 0.4, "zoom": (1.0, 1.12)},
    # 4. Tutto si ferma
    {"from": 14, "to": 15, "clip": "focus", "at": [(14, 136), (14.12, 146), (15, 162)], "light": (0.62, 0.5), "zoom": (1.0, 1.08)},
    {"from": 15, "to": 18.52, "clip": "focus", "at": [(15, 163), (18.52, 606)], "sound": 0.55,
     "hear": [[15, 163], [15.9, 276], [16.7, 377], [17.6, 490]]},
    hits("focus", (18.52, 606), [(20, 758), (21, 828), (22, 906)], (23, 1000), sound=0.75),
    # 5. Speranza: i colori tornano sulla battuta 25
    {"from": 23, "to": 25.75, "clip": "pact", "at": [(25, 398)], "sound": 0.5, "fade": (14, 0), "hear": [[23, 192]]},
    {"from": 25.75, "to": 28, "clip": "evo", "at": [(27, 370)], "sound": 0.5, "hear": [[25.75, 241]]},
    {"from": 28, "to": 30, "clip": "allout", "at": [(28, 120), (28.25, 141), (28.95, 163), (29.2, 184), (30, 246)], "sound": 0.7, "kick": [(29, 0.09)],
     "hear": [[28, 120], [29, 166]]},
    # 6. Paura
    {"from": 30, "to": 31, "clip": "coro", "at": [(30, 728)], "sound": 0.7},
    {"from": 31, "to": 31.75, "clip": "coro", "at": [(31, 906)], "sound": 0.7},
    {"from": 31.75, "to": 32.25, "clip": "dom", "at": [(31.75, 480)], "sound": 0.7},
    {"from": 32.25, "to": 33, "clip": "dom", "at": [(32.25, 1022)], "sound": 0.7},
    # Il Padrone: a ogni buio e' piu' vicino
    {"from": 33, "to": 33.375, "clip": "pad", "at": [(33, 362)], "sound": 0.6},
    {"from": 33.375, "to": 33.5, "clip": "pad", "at": [(33.375, 408)], "sound": 0.6},
    {"from": 33.5, "to": 33.875, "clip": "pad", "at": [(33.5, 440)], "sound": 0.6},
    {"from": 33.875, "to": 34, "clip": "pad", "at": [(33.875, 552)], "sound": 0.6},
    {"from": 34, "to": 34.375, "clip": "pad", "at": [(34, 582)], "sound": 0.6},
    {"from": 34.375, "to": 34.625, "clip": "pad", "at": [(34.375, 655)], "sound": 0.6},
    {"from": 34.625, "to": 35, "clip": "padb", "at": [(34.625, 566)], "sound": 0.6, "zoom": (1.0, 1.1)},
    # Il duello
    {"from": 35, "to": 35.75, "clip": "dpresa", "at": [(35, 351)], "sound": 0.6},
    {"from": 35.75, "to": 36.5, "clip": "dpresa", "at": [(36, 530)], "sound": 0.7, "hear": [[35.75, 504]], "kick": [(36, 0.06)]},
    {"from": 36.5, "to": 37, "clip": "flow", "at": [(36.5, 883)], "sound": 0.7, "kick": [(36.52, 0.05)]},
    {"from": 37, "to": 37.5, "clip": "dcoro", "at": [(37.25, 543)], "sound": 0.7, "hear": [[37, 517]], "kick": [(37.25, 0.07)]},
    {"from": 37.5, "to": 38, "clip": "dpad", "at": [(37.5, 536)], "sound": 0.8},
    {"from": 38, "to": 38.5, "clip": "flow", "at": [(38, 2656)], "sound": 0.7},
    {"from": 38.5, "to": 39.35, "clip": "flow", "at": [(38.5, 2352), (38.74, 2376), (38.75, 2391), (39, 2407), (39.35, 2432)], "sound": 0.7,
     "hear": [[38.5, 2352], [39, 2407]], "kick": [(39, 0.1)]},
    # 7. Nero, gli occhi, il titolo
    {"from": 39.35, "to": 40.5, "clip": None},
    {"from": 40.5, "to": 42, "clip": "pad", "at": [(40.5, 652), (42, 727)], "sound": 0.0, "fade": (40, 0), "zoom": (1.0, 1.5), "center": (0.47, 0.18)},
    {"from": 42, "to": 45.9, "clip": "luna", "at": [(42, 3004), (45.9, 3232)], "light": (1.15, 0.95), "fade": (0, 80), "zoom": (1.0, 1.04)},
]

TEXTS = [
    {"say": "Erano come i tuoi.", "from": 8.45, "to": 9.95, "size": 92, "y": 880},
    {"say": "Ferma il tempo.", "from": 14.12, "to": 15.0, "size": 118, "y": 585, "in": 0.16, "out": 0.08},
    {"say": "Riportali indietro.", "from": 23.35, "to": 24.7, "size": 92, "y": 880},
    {"say": "PROVIDENCE", "from": 42.0, "to": 45.9, "size": 190, "y": 555, "dx": -322, "in": 0.05, "out": 0.6, "grow": 0.04, "gap": 4, "line": True},
]

# Le bande nere: 1 = 2,39:1, 0 = schermo pieno (nel Focus e nel duello si vede l'interfaccia intera).
MATTES = [(0, 1), (14.97, 1), (15.08, 0), (22.95, 0), (23, 1), (27.999, 1), (28, 0), (29.995, 0), (30, 0.6), (34.999, 0.6), (35, 0), (39.34, 0), (39.35, 1),
          (40.4, 1), (40.5, 0.6)]
FLASHES = [(8, 0.4, (150, 60, 255)), (39, 0.35, WHITE)]
SFX = [(5, "lake_moon_out.wav", 0.3), (39, "duel_stomp.wav", 0.6)]
