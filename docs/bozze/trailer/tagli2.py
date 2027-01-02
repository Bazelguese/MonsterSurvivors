"""I tagli del trailer introduttivo, terza stesura (TAGLI=tagli2): 150 battiti al minuto, una battuta = 96 fotogrammi.
Regola di Davide (2026-12-30): niente si ripete. Nessun tratto di ripresa compare due volte e ogni scena ha mostri e posti suoi (lo controlla
`python3 tagli2.py`). from/to e il primo numero di ogni punto di `at` sono in battute, il secondo e' il fotogramma della ripresa.
Bande nere = momento da film; senza = gioco vero.
START sono le prime battute vere (0-19: le domande sul lago, chi sei, lo schedario). Tutto il resto tiene i numeri della seconda stesura
(dalla 12 in poi) e in fondo al file slitta di LATER battute, come nella musica."""
from tagli import WHITE

BPM = 150.0
B = 96  # fotogrammi in una battuta
LATER = 7


def cut(start, end, clip, frame, sound=0.4, **more):
    at = frame if isinstance(frame, list) else [(start, frame)]
    return dict({"from": start, "to": end, "clip": clip, "at": at, "sound": sound}, **more)


def react(start, end, clip, f):
    """Una reazione: il colpo cade sulla battuta (`f`), con un fermo cortissimo, e poi lo scoppio."""
    return cut(start, end, clip, [(start, f), (start + 0.06, f + 5), (start + 0.14, f + 9), (end, f + 9 + (end - start - 0.14) * B * 0.8)], 0.75, kick=[(start, 0.09)])


# I quaranta: ripresa di mostri.gd, primo fotogramma (righe TAGLIO), nome di quello stadio.
MONSTERS = {
    "ghepardo": ("moA", 20, "Sciabolampo"), "squalo": ("moA", 109, "Turbomaglio"), "leone": ("moA", 199, "Tarassaleone"),
    "lombrico": ("moA", 294, "Folgoverme"), "gipeto": ("moA", 384, "Avvoltosso"), "colibri": ("moA", 473, "Tifoclo"),
    "tartaruga": ("moA", 563, "Fortezzuga"), "talpa": ("moA", 652, "Drusore"), "montone": ("moA", 740, "Falovello"),
    "pescepalla": ("moA", 828, "Bollicino"), "coniglio": ("moA", 915, "Ghignello"), "lemure": ("moA", 1003, "Lampuro"),
    "falena": ("moB", 14, "Nefalena"), "clamidosauro": ("moB", 103, "Sventolo"), "istrice": ("moB", 196, "Spillone"),
    "sfinge": ("moB", 286, "Erosfinge"), "scarabeo": ("moB", 375, "Gigliofuso"), "rana": ("moB", 464, "Ranasana"),
    "cervo": ("moB", 552, "Ramofolgore"), "scoiattolo": ("moB", 640, "Cumulone"), "pipistrello": ("moB", 728, "Facciala"),
    "martin": ("moB", 819, "Specchiardo"), "scorpione": ("moB", 907, "Scavatorpio"), "formica": ("moB", 995, "Formidabile"),
    "upupa": ("moC", 24, "Florupupa"), "axolotl": ("moC", 113, "Eternotl"), "bruco": ("moC", 203, "Falceottero"),
    "lucciola": ("moC", 296, "Malaluce"), "tasso": ("moC", 384, "Rampasso"), "cuculo": ("moC", 475, "Scroccucù"),
    "elefante": ("moC", 564, "Mastargilla"), "furetto": ("moC", 651, "Mascardo"), "barracuda": ("moC", 739, "Rotaiodonte"),
    "grillo": ("moD", 19, "Cantabrace"), "canocchia": ("moD", 108, "Pavonda"), "casuario": ("moD", 197, "Elmosauro"), "diavolo": ("moD", 286, "Saguardo"),
    "lumaca": ("moC", 828, "Selvalla"), "cavalluccio": ("moC", 914, "Galoppino"), "medusa": ("moC", 1003, "Ciclomeda"),
}
# Uno lungo (mezza battuta) e due corti (un quarto); nelle battute 15, 19, 22 e 23 quattro corti. Mai due dello stesso posto di fila.
PARADE = [("ghepardo", 2), ("squalo", 1), ("leone", 1), ("montone", 2), ("clamidosauro", 1), ("bruco", 1), ("casuario", 2), ("falena", 1), ("istrice", 1),
          ("lucciola", 1), ("rana", 1), ("talpa", 1), ("cuculo", 1),
          ("cervo", 2), ("scarabeo", 1), ("barracuda", 1), ("axolotl", 2), ("scoiattolo", 1), ("elefante", 1), ("martin", 2), ("furetto", 1), ("canocchia", 1),
          ("gipeto", 1), ("sfinge", 1), ("coniglio", 1), ("medusa", 1),
          ("grillo", 2), ("pescepalla", 1), ("upupa", 1), ("diavolo", 2), ("lemure", 1), ("colibri", 1),
          ("pipistrello", 1), ("scorpione", 1), ("formica", 1), ("lumaca", 1), ("tasso", 1), ("tartaruga", 1), ("cavalluccio", 1), ("lombrico", 1)]
# Le mosse: ripresa di trailer.gd (take_moves), primo fotogramma (il lampo arriva 8 dopo), nome.
MOVES = {
    "upheaval": ("mv1", 36, "Upheaval"), "railshot": ("mv1", 141, "Railshot"), "thorn_volley": ("mv1", 246, "Thorn Volley"), "shadow_brood": ("mv1", 351, "Shadow Brood"),
    "stampede": ("mv2", 36, "Stampede"), "rogue_wave": ("mv2", 141, "Rogue Wave"), "thunderhead": ("mv2", 246, "Thunderhead"), "dust_devil": ("mv2", 351, "Dust Devil"),
    "ball_lightning": ("mv3", 36, "Ball Lightning"), "grave_burst": ("mv3", 141, "Grave Burst"), "crystal_shower": ("mv3", 246, "Crystal Shower"),
    "coup_de_grace": ("mv3", 351, "Coup de Grâce"), "downdraft": ("mv4", 36, "Downdraft"), "sinkhole": ("mv4", 141, "Sinkhole"), "sproutlings": ("mv4", 246, "Sproutlings"),
    "wildfire": ("mv4", 351, "Wildfire"), "eye_beam": ("mv5", 36, "Eye Beam"), "needlestorm": ("mv5", 141, "Needlestorm"), "hedgehog": ("mv5", 246, "Hedgehog"),
    "lava_flow": ("mv5", 351, "Lava Flow"),
}
# Dodici da mezza battuta e otto da un quarto.
SHOWN = [("rogue_wave", 2), ("eye_beam", 2), ("wildfire", 2), ("railshot", 1), ("coup_de_grace", 1), ("crystal_shower", 2), ("thunderhead", 2), ("needlestorm", 1), ("thorn_volley", 1), ("lava_flow", 2),
         ("grave_burst", 2), ("downdraft", 2), ("ball_lightning", 1), ("hedgehog", 1), ("upheaval", 2), ("sproutlings", 2), ("shadow_brood", 1), ("dust_devil", 1), ("stampede", 2), ("sinkhole", 2)]

NAMES = []


def label(text, start, end):
    """Il nome di un mostro o di una mossa: piccolo, sempre nello stesso posto, in basso a sinistra."""
    NAMES.append({"say": text, "from": start + 0.01, "to": end - 0.01, "size": 76, "y": 990, "left": 96, "in": 0.03, "out": 0.03})


def row(start, order, book, early, sound):
    """Tante riprese in fila; `early` = quanti fotogrammi si saltano all'inizio di una lunga e di una corta."""
    out, at = [], float(start)
    for name, n in order:
        clip, first, called = book[name]
        out.append(cut(at, at + n / 4.0, clip, first + early[0 if n > 1 else 1], sound, kick=[(at, 0.05)]))
        label(called, at, at + n / 4.0)
        at += n / 4.0
    return out


START = [
    # Le domande sul lago, con le scritte del gioco
    cut(0, 2.6, "lago1", [(0, 205), (0.55, 300), (1.6, 510), (2.6, 648)], 0.35, fade=(40, 0), blend=False),
    cut(2.6, 4, "lago1", [(2.6, 935), (3.5, 1085), (4, 1170)], 0.35, blend=False),
    cut(4, 6, "lago2", [(4, 1368), (6, 1650)], 0.4, blend=False),
    cut(6, 7.5, "lago2", [(6, 2560), (7.5, 2742)], 0.4, blend=False),
    cut(7.5, 9, "lago3", 3750, 0.35, fade=(6, 10)),
    # Chi sei? La porta, il cortile, i vestiti
    cut(9, 10.5, "porta", 136, 0.3, fade=(14, 14)),
    cut(10.5, 13, "corte", 178, 0.25, fade=(16, 0)),
    *[cut(13 + k / 4.0, 13.25 + k / 4.0, "ward", f, 0.35, kick=[(13 + k / 4.0, 0.05)]) for k, f in enumerate((186, 228, 272, 320, 408, 454, 502, 700))],
    # Con chi parti? La conca, e lo schedario nella via delle botteghe
    cut(15, 16.25, "conca", 118, 0.35, fade=(6, 0)),
    cut(16.25, 16.5, "creature", 150, 0.3),
    cut(16.5, 19, "schedario", [(16.5, 34), (17.05, 118), (19, 415)], 0.5, blend=False),
]
CUTS = [
    # I quaranta
    *row(12, PARADE, MONSTERS, (6, 14), 0.5),
    # Loro combattono da soli: due squadre, l'orda, i capi, l'All-Out
    cut(24, 26, "playC", 120, 0.6, kick=[(24, 0.07)]),
    cut(26, 28, "playB", 140, 0.6, kick=[(26, 0.07)]),
    cut(28, 29, "v_ring", 200, 0.4),
    cut(29, 30.25, "elite", [(29, 172), (30.25, 280)], 0.5, kick=[(29, 0.05)]),
    cut(30.25, 31, "v_eyes", 206, 0.4),
    cut(31, 33, "allout", 92, 0.7, kick=[(31, 0.05)]),
    # E se il tempo si fermasse?
    cut(33, 34.5, "moon", 212, 0.3),
    cut(34.5, 38, "focus3", [(34.5, 128), (38, 606)], 0.55, hear=[[34.5, 128], [35.7, 290], [36.9, 455]]),
    cut(38, 39, "focus3", [(38, 611), (39, 700)], 0.6, kick=[(38, 0.05)]),
    cut(39, 42, "focus3", [(39, 706), (39.9, 757), (40, 759), (40.05, 764), (40.18, 768), (40.95, 817), (41, 820), (41.05, 825), (41.18, 829), (42, 912)], 0.75,
        kick=[(39, 0.05), (40, 0.1), (41, 0.12)], hear=[[39, 706], [40, 759], [41, 820]]),
    # Le mosse
    *row(42, SHOWN, MOVES, (0, 7), 0.7),
    # Cosa succede se li unisci?
    cut(50, 51.5, "storm", 194, 0.5),
    react(51.5, 52.5, "reA", 45),
    react(52.5, 53.5, "reB", 45),
    react(53.5, 54.5, "reC", 45),
    react(54.5, 55.5, "reD", 45),
    # Le passive: il bivacco, poi quattro
    cut(55.5, 57, "bivac", 346, 0.35),
    cut(57, 58.5, "pasC", 40, 0.6, kick=[(57.55, 0.06)]),
    cut(58.5, 60, "pasA", 40, 0.6, kick=[(59.05, 0.06)]),
    cut(60, 61.5, "pasE", 84, 0.6),
    cut(61.5, 63, "pasD", [(61.5, 40), (63, 200)], 0.5),
    # Quanto pagheresti?
    cut(63, 64, "deal3", 74, 0.5),
    cut(64, 65, "deal3", 170, 0.7, kick=[(64, 0.09)]),
    cut(65, 67.5, "deal3", 368, 0.55),
    cut(67.5, 68.5, "deal3", 656, 0.6),
    # Cosa diventera'?
    cut(68.5, 70.5, "impara", 540, 0.6),
    cut(70.5, 74.1, "evol", [(70.5, 150), (73.5, 376), (74.1, 434)], 0.6),
    # Fin dove arriverai?
    cut(74.1, 75, "map", [(74.1, 190), (75, 290)], 0.4),
    cut(75, 76.5, "mount3", [(75, 100), (76.5, 270)], 0.65),
    cut(76.5, 77.25, "gait0", 262, 0.6),
    cut(77.25, 78, "gait3", 262, 0.6),
    cut(78, 78.5, "luoM", 70, 0.4, kick=[(78, 0.05)]),
    cut(78.5, 79, "luoM", 184, 0.4, kick=[(78.5, 0.05)]),
    cut(79, 79.5, "luoM", 300, 0.4, kick=[(79, 0.05)]),
    cut(79.5, 80, "luoW", 68, 0.4, kick=[(79.5, 0.05)]),
    cut(80, 80.5, "luoW", 182, 0.4, kick=[(80, 0.05)]),
    cut(80.5, 81, "luoW", 296, 0.4, kick=[(80.5, 0.05)]),
    cut(81, 82, "ramo", 456, 0.4),
    # Chi c'e' nella tana?
    cut(82, 83.25, "thr", 300, 0.4),
    cut(83.25, 84, "thr", 1240, 0.5),
    cut(84, 84.5, "v_dom", 478, 0.7),
    cut(84.5, 85, "v_dom", 890, 0.7),
    cut(85, 85.5, "v_pad", 470, 0.7),
    cut(85.5, 86, "v_padb", 600, 0.7),
    cut(86, 86.5, "v_coro", 950, 0.7),
    cut(86.5, 87, "v_dom", 1262, 0.7),
    # Il duello: tre squadre, tre boss
    cut(87, 88, "due3", 27, 0.6, kick=[(87, 0.06)]),
    cut(88, 89, "due3", 345, 0.6),
    cut(89, 91.65, "due1", [(89, 757), (91, 922), (91.05, 926), (91.65, 984)], 0.65, kick=[(91, 0.1)], hear=[[89, 757], [91, 922]]),
    cut(91.65, 93.8, "due2", [(91.65, 572), (93, 700), (93.05, 704), (93.8, 777)], 0.65, kick=[(93, 0.1)], hear=[[91.65, 572], [93, 700]]),
    cut(93.8, 95, "due3", [(93.8, 640), (94.4, 696), (95, 754)], 0.65, kick=[(94.4, 0.08)]),
    # Chi lo ferma?
    cut(95, 98, "due3", [(95, 1104), (98, 1286)], 0.65, kick=[(95, 0.05)]),
    cut(98, 99, "due3", [(98, 1286), (98.06, 1290), (99, 1376)], 0.7, kick=[(98, 0.1)]),
    cut(99, 100.3, "due1", 2745, 0.6),
    cut(100.3, 101.7, "due1", [(100.3, 3081), (101, 3117), (101.7, 3186)], 0.65, kick=[(101, 0.08)]),
    cut(101.7, 103, "dallo", 226, 0.7, kick=[(102.42, 0.1)]),
    # Tutto insieme, senza spiegare: immagini mai viste prima
    *[cut(a, z, clip, f, 0.6, kick=[(a, 0.05)]) for a, z, clip, f in (
        (103, 103.5, "v_dpresa", 612), (103.5, 103.75, "v_ride", 262), (103.75, 104, "due1", 2200), (104, 104.25, "pasB", 96), (104.25, 104.5, "mount0", 176),
        (104.5, 104.75, "v_dcoro", 540), (104.75, 105, "via", 260), (105, 105.5, "v_dpad", 530), (105.5, 105.75, "reactB", 502), (105.75, 106, "due2", 1480),
        (106, 106.25, "v_run", 140), (106.25, 106.5, "playA", 312), (106.5, 106.75, "due3", 1840), (106.75, 107, "lago3", 4440))],
    cut(107, 107.35, "v_dom", 1570, 0.7, kick=[(107, 0.1)]),
    cut(107.35, 108, None, 0, 0),
    cut(108, 112, "bagni", 152, 0.2, light=(0.72, 0.42), fade=(0, 60)),
]


for _k, _name in enumerate(("Torre caduta", "Mulino spezzato", "Cresta di ferro", "Grande nido", "Albero padre", "Cerchio di massi")):
    label(_name, 78 + _k / 2.0, 78.5 + _k / 2.0)


def ask(text, start, end, **more):
    """La domanda: grande, gotica, sulle inquadrature da film."""
    return dict({"say": text, "from": start, "to": end, "size": 112, "y": 880, "in": 0.22, "out": 0.18}, **more)


def tell(text, start, end, **more):
    """La notizia: piccola, sotto, mentre si gioca."""
    return {**{"say": text, "from": start, "to": end, "size": 70, "y": 985, "in": 0.12, "out": 0.12}, **more}


def passive(name, line, start, end):
    """Una passiva: il nome che ha nel gioco e, sotto, cosa fa."""
    return [tell(name, start + 0.04, end - 0.02, size=100, y=150, color=(255, 196, 84), **{"in": 0.05, "out": 0.05}),
            tell(line, start + 0.1, end - 0.02, size=62, y=232, **{"in": 0.05, "out": 0.05})]


FORMULA = dict(size=88, y=1000, **{"in": 0.05, "out": 0.05})
TEXTS = [
    tell("40 linee. 120 forme.", 20.2, 23.9, y=150, size=96),
    tell("Loro combattono da soli.", 24.3, 27.8, dx=230),
    ask("E se il tempo si fermasse?", 33.1, 34.45),
    tell("185 mosse.", 46.2, 49.9, y=150, size=96),
    ask("Cosa succede se li unisci?", 50.1, 51.45),
    tell("Fulmine + Fuoco = Detonazione", 51.52, 52.48, **FORMULA),
    tell("Fuoco + Acqua = Vapore", 52.52, 53.48, **FORMULA),
    tell("Natura + Fulmine = Rigoglio", 53.52, 54.48, **FORMULA),
    tell("Ce ne sono 28.", 54.55, 55.45, **FORMULA),
    tell("120 passive. Una sola per mostro.", 55.6, 56.95, size=76, left=90, y=1000),
    *passive("Imboscata", "La mossa parte dal cespuglio, non da lei.", 57, 58.5),
    *passive("In formazione", "Quando un compagno scatta, scatta anche lui.", 58.5, 60),
    *passive("Salta su!", "Se un élite sta per colpire un compagno, lo porta via.", 60, 61.5),
    *passive("Nessuno resta indietro", "Trascina dal domatore chi è a terra.", 61.5, 63),
    ask("Quanto pagheresti?", 63.05, 64.6),
    ask("Cosa diventerà?", 71.2, 73.2),
    ask("Fin dove arriverai?", 74.2, 76.3),
    tell("15 cimeli. 14 eventi.", 81.05, 81.95),
    ask("Chi c'è nella tana?", 82.1, 83.9),
    *NAMES,
    {"say": "PROVIDENCE", "from": 108, "to": 112, "size": 190, "y": 560, "in": 0.05, "out": 0.6, "grow": 0.04, "gap": 4, "line": True},
]


START_TEXTS = [ask("Chi sei?", 11.5, 12.95), ask("Chi viene con te?", 15.1, 16.45)]


def bands(*films):
    """Bande nere chiuse in questi tratti, aperte altrove; si muovono in poco piu' di un decimo di battuta."""
    out = []
    for a, b in films:
        out += [(a - 0.001 if a else 0, 0 if a else 1), (a + 0.12, 1), (b - 0.001, 1), (b + 0.12, 0)]
    return out


MATTES = bands((29, 30.95), (33, 34.45), (50, 51.45), (63, 64.9), (67.5, 68.4), (70.5, 74.05), (75, 76.4), (82, 87.95), (103, 103.45), (107, 112.1))
FLASHES = [(24, 0.3, WHITE), (42, 0.3, WHITE), (98, 0.3, WHITE), (107, 0.35, WHITE)]
SFX = [(107, "duel_stomp.wav", 0.6)]


def later(x):
    return x + LATER


for _c in CUTS:
    _c["from"], _c["to"] = later(_c["from"]), later(_c["to"])
    for _key in ("at", "hear", "kick"):
        if _key in _c:
            _c[_key] = [(later(p[0]), p[1]) for p in _c[_key]]
for _t in TEXTS:
    _t["from"], _t["to"] = later(_t["from"]), later(_t["to"])
CUTS = START + CUTS
TEXTS = START_TEXTS + TEXTS
MATTES = bands((9, 12.95), (15, 16.45)) + [(later(a), v) for a, v in MATTES]
FLASHES = [(later(f[0]), *f[1:]) for f in FLASHES]
SFX = [(later(f[0]), *f[1:]) for f in SFX]


def repeated():
    """Nessun tratto di ripresa due volte, nessun buco fra un taglio e l'altro."""
    wrong, seen = [], {}
    order = sorted(CUTS, key=lambda c: c["from"])
    for one, two in zip(order, order[1:]):
        if abs(one["to"] - two["from"]) > 1e-6:
            wrong.append("buco o doppio a %.2f - %.2f" % (one["to"], two["from"]))
    for c in order:
        if c["clip"] is None:
            continue
        keys = c["at"]
        lo = min(p[1] for p in keys)
        hi = max(p[1] for p in keys) if len(keys) > 1 else keys[0][1] + (c["to"] - c["from"]) * B
        for a, z, at in seen.get(c["clip"], []):
            if lo < z - 2 and hi > a + 2:
                wrong.append("%s ripetuta: %.0f-%.0f a %.2f e %.0f-%.0f a %.2f" % (c["clip"], a, z, at, lo, hi, c["from"]))
        seen.setdefault(c["clip"], []).append((lo, hi, c["from"]))
    return wrong


if __name__ == "__main__":
    print("\n".join(repeated()) or "niente si ripete")
    print(len(CUTS), "inquadrature")
