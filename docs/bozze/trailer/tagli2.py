"""I tagli del trailer introduttivo, a domande (TAGLI=tagli2). Stesse regole di tagli.py: from/to e il primo numero di ogni punto di `at`
sono in battute, il secondo e' il fotogramma della ripresa. Bande nere = momento da film; senza = gioco vero con la sua interfaccia."""
from tagli import WHITE, hits  # noqa: F401


def cut(start, end, clip, frame, sound=0.4, **more):
    at = frame if isinstance(frame, list) else [(start, frame)]
    return dict({"from": start, "to": end, "clip": clip, "at": at, "sound": sound}, **more)


def react(start, bar, end, clip, f):
    """Una reazione: un attimo prima, il colpo sulla battuta con un fermo corto, e lo scoppio."""
    b = 102.857
    return cut(start, end, clip, [(start, f - (bar - start) * b), (bar, f), (bar + 0.05, f + 5), (bar + 0.13, f + 8), (end, f + 8 + (end - bar - 0.13) * b)], 0.75,
               kick=[(bar, 0.09)], hear=[[bar, f]])


CUTS = [
    # Chi sei? La cabina, la porta, il cortile, la via, i vestiti
    cut(0, 1.28, "notte", 103, 0.3, fade=(60, 20)),
    cut(1.28, 3, "notte", 286, 0.3, fade=(26, 0)),
    cut(3, 5, "porta", 132, 0.3, fade=(0, 16)),
    cut(5, 9, "corte", 158, 0.25, fade=(20, 0)),
    cut(9, 10.5, "via", 205, 0.3),
    cut(10.5, 11.0, "ward", 184, 0.35, kick=[(10.5, 0.05)]),
    cut(11, 11.5, "ward", 226, 0.35, kick=[(11, 0.05)]),
    cut(11.5, 12.0, "ward", 270, 0.35, kick=[(11.5, 0.05)]),
    cut(12, 12.5, "ward", 318, 0.35, kick=[(12, 0.05)]),
    cut(12.5, 13.0, "ward", 406, 0.35, kick=[(12.5, 0.05)]),
    cut(13, 13.5, "ward", 452, 0.35, kick=[(13, 0.05)]),
    cut(13.5, 14.0, "ward", 500, 0.35, kick=[(13.5, 0.05)]),
    # Chi viene con te? La conca, la fila, le tane, la partita
    cut(14, 16, "conca", 118, 0.35, fade=(6, 0)),
    cut(16, 17, "creature", 128, 0.3),
    cut(17, 21, "first", 78, 0.55),
    cut(21, 21.75, "hab1", 70, 0.4),
    cut(21.75, 22.5, "hab1", 222, 0.4),
    cut(22.5, 23, "hab1", 392, 0.4),
    cut(23, 23.5, "hab2", 80, 0.4),
    cut(23.5, 24.25, "hab2", 236, 0.4),
    cut(24.25, 25, "hab2", 378, 0.4),
    cut(25, 28, "play", 140, 0.6, kick=[(25, 0.07)]),
    cut(28, 28.5, "v_ring", 200, 0.4),
    cut(28.5, 29, "v_eyes", 206, 0.4, kick=[(28.5, 0.06)]),
    # E se il tempo si fermasse?
    cut(29, 31, "moon", 212, 0.3),
    cut(31, 36, "focus2", [(31, 154), (36, 684)], 0.55),
    cut(36, 36.62, "focus2", 690, 0.5),
    hits("focus2", (36.62, 760), [(37, 824), (38, 902), (39, 981)], (40, 1046), sound=0.75),
    # Cosa succede se li unisci?
    cut(40, 42.08, "storm", 194, 0.5),
    cut(42.08, 42.3, "reactA", 300, 0.4),
    react(42.3, 42.5, 43.25, "reactA", 493),
    cut(43.25, 43.38, "reactB", 312, 0.4),
    react(43.38, 43.5, 44.25, "reactB", 500),
    cut(44.25, 44.38, "reactC", 338, 0.4),
    cut(44.38, 46, "reactC", [(44.38, 515), (44.5, 527), (44.55, 532), (44.63, 535), (45.15, 572), (46, 590)], 0.75, kick=[(44.5, 0.09)], hear=[[44.5, 527]]),
    # Quanto pagheresti?
    cut(46, 47.2, "v_back", 300, 0.3),
    cut(47.2, 48, "deal", [(48, 157)], 0.5),
    cut(48, 49.25, "deal", 158, 0.7, kick=[(48, 0.09)]),
    cut(49.25, 52.5, "deal", 322, 0.55),
    cut(52.5, 53.5, "deal", 656, 0.6),
    cut(53.5, 55, "v_friend", 300, 0.2),
    # Cosa diventera'?
    cut(55, 57.5, "card", 500, 0.5),
    cut(57.5, 59.98, "evo2", 128, 0.5),
    cut(59.98, 61.87, "v_evo", [(61.87, 380)], 0.55),
    cut(61.87, 62, None, 0, 0),
    # Fin dove arriverai?
    cut(62, 65, "map", [(62, 140), (65, 430)], 0.5),
    cut(65, 67, "mount3", [(65, 94), (67, 290)], 0.65),
    cut(67, 68.5, "gait0", 240, 0.6),
    cut(68.5, 70, "gait3", 222, 0.6),
    cut(70, 71, "mount0", 186, 0.6),
    cut(71, 71.6, "v_ride", 300, 0.5),
    cut(71.6, 72.3, "v_walk", 302, 0.3),
    cut(72.3, 73, "storm", 300, 0.5),
    # Chi c'e' nella tana?
    cut(73, 74.6, "thr", [(73, 300), (74.6, 396)], 0.4),
    cut(74.6, 76, "thr", 634, 0.4),
    cut(76, 77.5, "thr", 1206, 0.5),
    cut(77.5, 78, "v_dom", 478, 0.7),
    cut(78, 78.5, "v_coro", 950, 0.7),
    cut(78.5, 79, "v_dom", 890, 0.7),
    cut(79, 79.5, "v_padb", 880, 0.7),
    cut(79.5, 80, "v_dom", 1240, 0.7),
    # Chi lo ferma?
    cut(80, 81, "duel", 44, 0.6, kick=[(80, 0.06)]),
    cut(81, 83.45, "duel", 267, 0.6, kick=[(83, 0.06)]),
    cut(83.45, 85.86, "duel", [(85.5, 933)], 0.65, kick=[(85.5, 0.09)]),
    cut(85.86, 86.8, "v_dpad", 500, 0.75),
    cut(86.8, 87.77, "v_dcoro", 484, 0.7),
    cut(87.77, 92.2, "duel", [(88, 1404)], 0.65, kick=[(88, 0.05), (90.5, 0.08)], hear=[[87.77, 1380], [90.5, 1661]]),
    cut(92.2, 93, "v_dpresa", 500, 0.65),
    # Tutto insieme, senza spiegare
    cut(93, 93.5, "v_allout", 160, 0.6, kick=[(93, 0.07)]),
    cut(93.5, 94, "bagni", 300, 0.4),
    cut(94, 94.5, "v_dpresa", 602, 0.6, kick=[(94, 0.07)]),
    cut(94.5, 95, "ward", 700, 0.4),
    cut(95, 95.25, "v_coro", 1010, 0.6, kick=[(95, 0.06)]),
    cut(95.25, 95.5, "hab2", 240, 0.4),
    cut(95.5, 95.75, "v_dcoro", 540, 0.6),
    cut(95.75, 96, "v_run", 120, 0.5),
    cut(96, 96.25, "mount0", 130, 0.6, kick=[(96, 0.06)]),
    cut(96.25, 96.5, "v_dpad", 540, 0.6),
    cut(96.5, 96.75, "moon", 420, 0.4),
    cut(96.75, 97, "v_padb", 600, 0.6),
    cut(97, 97.35, "v_dom", 1570, 0.7, kick=[(97, 0.1)]),
    cut(97.35, 98.5, None, 0, 0),
    cut(98.5, 102, "bagni", 152, 0.2, light=(0.72, 0.42), fade=(0, 70)),
]


def ask(text, start, end, **more):
    """La domanda: grande, gotica, sulle inquadrature da film."""
    return dict({"say": text, "from": start, "to": end, "size": 112, "y": 880, "in": 0.3, "out": 0.25}, **more)


def tell(text, start, end, **more):
    """La notizia: piccola, sotto, mentre si gioca."""
    return {**{"say": text, "from": start, "to": end, "size": 66, "y": 905, "in": 0.2, "out": 0.2}, **more}


TEXTS = [
    ask("Chi sei?", 7.3, 8.95),
    ask("Chi viene con te?", 14.35, 16.9),
    tell("24 linee. 72 forme.", 21.3, 24.1),
    tell("Loro combattono da soli.", 25.5, 27.9),
    ask("E se il tempo si fermasse?", 29.2, 30.95),
    ask("Cosa succede se li unisci?", 40.15, 42.0),
    tell("Fuoco + Natura = Incendio", 42.5, 43.23, size=88, dx=130, y=1010, **{"in": 0.05, "out": 0.05}),
    tell("Fulmine + Acqua = Corrente", 43.5, 44.23, size=88, dx=130, y=1010, **{"in": 0.05, "out": 0.05}),
    tell("Aria + Terra = Tempesta di sabbia", 44.5, 45.2, size=88, dx=130, y=1010, **{"in": 0.05, "out": 0.05}),
    tell("Ce ne sono 28.", 45.26, 45.98, size=88, y=1010, **{"in": 0.05, "out": 0.05}),
    ask("Quanto pagheresti?", 46.2, 47.95),
    ask("Cosa diventerà?", 60.1, 61.8),
    ask("Fin dove arriverai?", 62.1, 63.05),
    tell("Ogni elemento corre a modo suo.", 67.15, 69.9),
    ask("Chi c'è nella tana?", 73.1, 74.55),
    {"say": "PROVIDENCE", "from": 98.5, "to": 102, "size": 190, "y": 560, "in": 0.05, "out": 0.6, "grow": 0.04, "gap": 4, "line": True},
]


def bands(*films):
    """Bande nere chiuse in questi tratti, aperte altrove; si muovono in poco piu' di un decimo di battuta."""
    out = []
    for a, b in films:
        out += [(a - 0.001 if a else 0, 0 if a else 1), (a + 0.12, 1), (b - 0.001, 1), (b + 0.12, 0)]
    return out


MATTES = bands((0, 10.4), (14, 16.95), (29, 30.95), (40, 42.05), (46, 49.2), (52.5, 54.95), (57.5, 61.95), (65, 66.95), (70, 74.55), (76, 80.95), (85.86, 87.7), (92.2, 102.1))
FLASHES = [(25, 0.3, WHITE), (90.5, 0.3, WHITE), (97, 0.35, WHITE)]
SFX = [(3.9, "lake_moon_out.wav", 0.3), (97, "duel_stomp.wav", 0.6)]
