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
    {"from": 0, "to": 5, "clip": "lake", "at": [(0, 175)], "fade": (50, 0), "sound": 0.5},
    # 2. Contrasto
    {"from": 5, "to": 7, "clip": "walk", "at": [(5, 230)], "fade": (10, 0), "sound": 0.25},
    {"from": 7, "to": 8, "clip": "friend", "at": [(7, 200)], "flip": True, "zoom": (1.0, 1.05), "sound": 0.2},
    {"from": 8, "to": 10, "clip": "pact", "at": [(8, 185)], "zoom": (1.05, 1.16), "center": (0.5, 0.45), "sound": 0.3},
    # 3. Caos
    {"from": 10, "to": 11, "clip": "back", "at": [(10, 120)], "sound": 0.4, "kick": [(10, 0.08)]},
    {"from": 11, "to": 11.5, "clip": "eyes", "at": [(11, 250)], "sound": 0.3, "kick": [(11, 0.05)]},
    {"from": 11.5, "to": 12, "clip": "run", "at": [(11.5, 200)], "sound": 0.4},
    {"from": 12, "to": 12.5, "clip": "ring", "at": [(12, 150)], "sound": 0.4, "kick": [(12, 0.05)]},
    {"from": 12.5, "to": 13.25, "clip": "ride", "at": [(12.5, 215)], "sound": 0.5},
    {"from": 13.25, "to": 13.5, "clip": "eyes", "at": [(13.25, 320)], "sound": 0.3},
    {"from": 13.5, "to": 14, "clip": "ride", "at": [(13.5, 330)], "sound": 0.5},
    # 4. Tutto si ferma
    {"from": 14, "to": 15, "clip": "focus", "at": [(14, 136), (14.12, 146), (15, 162)], "light": (0.62, 0.5), "zoom": (1.0, 1.08)},
    {"from": 15, "to": 18.56, "clip": "focus", "at": [(15, 163), (18.56, 606)], "sound": 0.55, "hear": [[15, 163], [15.9, 285], [16.7, 385], [17.6, 500]]},
    hits("focus", (18.56, 606), [(20, 754), (21, 827), (22, 901)], (23, 990), sound=0.75),
    # 5. Speranza
    {"from": 23, "to": 24.6, "clip": "pact", "at": [(23, 190)], "zoom": (1.0, 1.05), "sound": 0.3, "fade": (14, 0)},
    {"from": 24.6, "to": 26, "clip": "pact", "at": [(24.6, 345)], "zoom": (1.05, 1.0), "sound": 0.6},
    {"from": 26, "to": 28, "clip": "evo", "at": [(26, 300)], "sound": 0.5},
    {"from": 28, "to": 30, "clip": "allout", "at": [(28, 142)], "sound": 0.7},
    # 6. Paura
    {"from": 30, "to": 32, "clip": "coro", "at": [(30, 0)], "sound": 0.7},
    {"from": 32, "to": 33.5, "clip": "dom", "at": [(32, 0)], "sound": 0.7},
    {"from": 33.5, "to": 35, "clip": "pad", "at": [(33.5, 0)], "sound": 0.7},
    {"from": 35, "to": 36, "clip": "flow", "at": [(35, 1440)], "sound": 0.6},
    {"from": 36, "to": 37, "clip": "dpresa", "at": [(36, 0)], "sound": 0.6},
    {"from": 37, "to": 38, "clip": "dcoro", "at": [(37, 0)], "sound": 0.6},
    {"from": 38, "to": 39, "clip": "dpad", "at": [(38, 0)], "sound": 0.6},
    # 7. Nero, gli occhi, il titolo
    {"from": 39, "to": 40.5, "clip": None},
    {"from": 40.5, "to": 42, "clip": "padb", "at": [(40.5, 0)], "sound": 0.5},
    {"from": 42, "to": 45.6, "clip": "lake", "at": [(42, 2900)], "light": (0.75, 0.6), "fade": (4, 70), "zoom": (1.0, 1.05)},
]

TEXTS = [
    {"say": "Erano come i tuoi.", "from": 8.45, "to": 9.95, "size": 92, "y": 880},
    {"say": "Ferma il tempo.", "from": 14.12, "to": 15.0, "size": 118, "y": 585, "in": 0.16, "out": 0.08},
    {"say": "Riportali indietro.", "from": 23.35, "to": 24.7, "size": 92, "y": 880},
    {"say": "PROVIDENCE", "from": 42.0, "to": 45.6, "size": 262, "y": 470, "in": 0.05, "out": 0.6, "grow": 0.05, "gap": 6},
]

# Le bande nere: 1 = 2,39:1, 0 = schermo pieno (nel Focus e nel duello si vede l'interfaccia intera).
MATTES = [(0, 1), (14.97, 1), (15.08, 0), (22.95, 0), (23, 1), (35, 1), (35.001, 0), (38.99, 0), (39, 1)]
FLASHES = [(8, 0.5, (150, 60, 255)), (20, 0.5, WHITE), (21, 0.55, WHITE), (22, 0.7, WHITE), (39, 0.9, WHITE)]
SFX = [(5, "lake_moon_out.wav", 0.3), (39, "duel_stomp.wav", 0.6)]
