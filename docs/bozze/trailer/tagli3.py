"""I tagli del trailer introduttivo, quarta stesura (TAGLI=tagli3): 150 battiti al minuto, una battuta = 96 fotogrammi.
Montato A ONDE (Davide, 2027-01-02: "gli spezzoni devono essere distribuiti"): niente blocchi per argomento. Mostri, mosse, orda, luoghi,
domatore, boss tornano in ogni onda, ogni volta piu' forti; fra un'onda e l'altra si torna al lago, con la domanda dopo.
from/to e il primo numero di ogni punto di `at` sono in battute, il secondo e' il fotogramma della ripresa.
Bande nere = momento da film; senza = gioco vero. `python3 tagli3.py` controlla che niente si ripeta e che nessun argomento stia in blocco."""
from tagli import WHITE

BPM = 150.0
B = 96  # fotogrammi in una battuta


def cut(start, end, clip, frame, sound=0.4, **more):
    at = frame if isinstance(frame, list) else [(start, frame)]
    return dict({"from": start, "to": end, "clip": clip, "at": at, "sound": sound}, **more)


def react(start, end, clip, f):
    """Una reazione: il colpo cade sulla battuta (`f`), con un fermo cortissimo, e poi lo scoppio."""
    return cut(start, end, clip, [(start, f), (start + 0.06, f + 5), (start + 0.14, f + 9), (end, f + 9 + (end - start - 0.14) * B * 0.8)], 0.75, kick=[(start, 0.09)], what="mosse")


# I mostri: ripresa di mostri.gd, primo fotogramma (righe TAGLIO), nome di quello stadio.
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
    "cactus": ("moE", 24, "Spinarca"), "calamaro": ("moE", 100, "Falcalamaro"), "rana_pescatrice": ("moE", 207, "Tagliolampo"),
    "ragno": ("moF", 22, "Velabisso"), "megattera": ("moF", 113, "Maremadre"), "granchio": ("moF", 206, "Falcimonte"),
    "chitone": ("moE", 302, "Rullospina"), "vespa": ("moE", 391, "Stoccalama"), "planaria": ("moE", 481, "Occhidra"), "fregata": ("moE", 575, "Goladifuoco"),
    "ratto_canguro": ("moF", 297, "Mollacoscia"), "serpente": ("moF", 412, "Ciclodrago"), "geco": ("moF", 513, "Crestavolt"), "stella": ("moF", 611, "Boccanestro"),
}
# Le mosse: ripresa di trailer.gd (take_moves), primo fotogramma (il lampo arriva 8 dopo), nome.
MOVES = {
    "upheaval": ("mv1", 36, "Upheaval"), "railshot": ("mv1", 141, "Railshot"), "thorn_volley": ("mv1", 246, "Thorn Volley"), "shadow_brood": ("mv1", 351, "Shadow Brood"),
    "stampede": ("mv2", 36, "Stampede"), "rogue_wave": ("mv2", 141, "Rogue Wave"), "thunderhead": ("mv2", 246, "Thunderhead"), "dust_devil": ("mv2", 351, "Dust Devil"),
    "ball_lightning": ("mv3", 36, "Ball Lightning"), "grave_burst": ("mv3", 141, "Grave Burst"), "crystal_shower": ("mv3", 246, "Crystal Shower"),
    "coup_de_grace": ("mv3", 351, "Coup de Grâce"), "downdraft": ("mv4", 36, "Downdraft"), "sinkhole": ("mv4", 141, "Sinkhole"), "sproutlings": ("mv4", 246, "Sproutlings"),
    "wildfire": ("mv4", 351, "Wildfire"), "eye_beam": ("mv5", 36, "Eye Beam"), "needlestorm": ("mv5", 141, "Needlestorm"), "hedgehog": ("mv5", 246, "Hedgehog"),
    "lava_flow": ("mv5", 351, "Lava Flow"),
    "swallow_whole": ("mv6", 74, "Swallow Whole"), "come_full_circle": ("mv6", 306, "Come Full Circle"),
    "straight": ("mv6", 351, "Straight to the Point"),
}

NAMES = []


def label(text, start, end):
    """Il nome di un mostro, di una mossa o di un luogo: piccolo, sempre in basso a sinistra."""
    NAMES.append({"say": text, "from": start + 0.01, "to": end - 0.01, "size": 76, "y": 990, "left": 96, "in": 0.03, "out": 0.03})


def who(start, end, name):
    """Un mostro a casa sua. Il nome solo se resta almeno mezza battuta: prima non si legge."""
    clip, first, called = MONSTERS[name]
    if end - start > 0.45:
        label(called, start, end)
    return cut(start, end, clip, first + (6 if end - start > 0.45 else 14), 0.5, kick=[(start, 0.05)], what="mostri")


def move(start, end, name, named=True):
    clip, first, called = MOVES[name]
    if named and end - start > 0.45:
        label(called, start, end)
    return cut(start, end, clip, first + (0 if end - start > 0.45 else 7), 0.7, kick=[(start, 0.05)], what="mosse")


def place(start, end, clip, f, name=None):
    if name:
        label(name, start, end)
    return cut(start, end, clip, f, 0.4, kick=[(start, 0.05)], what="luoghi")


def dress(start, *frames):
    """I vestiti, un quarto l'uno."""
    return [cut(start + k / 4.0, start + k / 4.0 + 0.25, "ward", f, 0.35, kick=[(start + k / 4.0, 0.05)], what="domatore") for k, f in enumerate(frames)]


CUTS = [
    # 0-4. Il gancio: cosa si gioca, subito e senza parole. Poi il nero.
    cut(0, 1, "v_ring", 200, 0.5, fade=(8, 0), what="orda"),
    cut(1, 1.5, "elite", 172, 0.6, kick=[(1, 0.06)], what="orda"),
    move(1.5, 2, "swallow_whole", False),
    who(2, 2.25, "fregata"),
    cut(2.25, 2.5, "v_dpresa", 566, 0.7, kick=[(2.25, 0.06)], what="boss"),
    who(2.5, 2.75, "serpente"),
    cut(2.75, 3, "reactB", 502, 0.7, kick=[(2.75, 0.06)], what="mosse"),
    cut(3, 3.5, "v_eyes", 206, 0.6, kick=[(3, 0.1)], what="orda"),
    cut(3.5, 4, None, 0, 0),
    # 4-7. La prima domanda.
    cut(4, 7, "lago1", [(4, 205), (4.65, 300), (5.85, 510), (7, 656)], 0.35, fade=(30, 0), blend=False, what="lago"),
    # 7-21. Prima onda: chi sei, chi viene con te, cosa si fa.
    cut(7, 8, "porta", 136, 0.3, fade=(8, 0), what="domatore"),
    who(8, 8.5, "ghepardo"),
    cut(8.5, 9, "conca", 118, 0.35, what="luoghi"),
    who(9, 9.5, "leone"),
    cut(9.5, 10.75, "corte", 200, 0.3, what="domatore"),
    *dress(10.75, 186, 272),
    cut(11.25, 12.25, "playC", 120, 0.6, kick=[(11.25, 0.07)], what="orda"),
    who(12.25, 12.75, "casuario"),
    move(12.75, 13.25, "thorn_volley"),
    place(13.25, 13.75, "luoM", 70, "Torre caduta"),
    cut(13.75, 14.75, "playB", 140, 0.6, kick=[(13.75, 0.07)], what="orda"),
    who(14.75, 15, "granchio"),
    who(15, 15.25, "falena"),
    cut(15.25, 17.5, "sched2", [(15.25, 40), (15.75, 118), (17.5, 366)], 0.5, blend=False, what="menu"),
    *[who(17.5 + k / 4.0, 17.75 + k / 4.0, n) for k, n in enumerate(("montone", "calamaro", "scarabeo", "cactus", "axolotl", "vespa"))],
    cut(19, 19.5, "mount3", 122, 0.6, kick=[(19, 0.05)], what="luoghi"),
    cut(19.5, 21, "moon", 212, 0.3, what="orda"),
    # 21-28. Il cuore del gioco, spiegato bene una volta: il tempo si ferma, si sceglie, parte tutto.
    cut(21, 24, "focus3", [(21, 128), (24, 606)], 0.55, hear=[[21, 128], [22.05, 290], [23.1, 455]], what="focus"),
    cut(24, 25, "focus3", [(24, 611), (25, 700)], 0.6, kick=[(24, 0.05)], what="focus"),
    cut(25, 28, "focus3", [(25, 706), (25.9, 757), (26, 759), (26.05, 764), (26.18, 768), (26.95, 817), (27, 820), (27.05, 825), (27.18, 829), (28, 912)], 0.75,
        kick=[(25, 0.05), (26, 0.1), (27, 0.12)], hear=[[25, 706], [26, 759], [27, 820]], what="focus"),
    # 28-31. La seconda domanda: le sciarpe.
    cut(28, 29.25, "lago1", [(28, 935), (28.75, 1085), (29.25, 1172)], 0.35, blend=False, what="lago"),
    cut(29.25, 31, "lago2", [(29.25, 1368), (31, 1650)], 0.4, blend=False, what="lago"),
    # 31-47. Seconda onda: quello che nasce fra loro. Mosse che si uniscono, chi si aiuta, il patto, chi cresce.
    move(31, 31.5, "rogue_wave"),
    who(31.5, 32, "tartaruga"),
    react(32, 33, "reA", 45),
    place(33, 33.5, "luoW", 68, "Grande nido"),
    cut(33.5, 34.75, "pasA", 40, 0.6, kick=[(34.05, 0.06)], what="passive"),
    move(34.75, 35.25, "eye_beam"),
    place(35.25, 35.75, "luoM", 184, "Mulino spezzato"),
    *dress(35.75, 502),
    react(36, 37, "reB", 45),
    cut(37, 38, "bivac", 346, 0.35, what="passive"),
    move(38, 38.5, "crystal_shower"),
    cut(38.5, 39.5, "deal3", 74, 0.5, what="patto"),
    cut(39.5, 40, "deal3", 170, 0.7, kick=[(39.5, 0.09)], what="patto"),
    cut(40, 41, "deal3", 368, 0.55, what="patto"),
    move(41, 41.5, "thunderhead"),
    cut(41.5, 42.25, "gait0", 262, 0.6, what="luoghi"),
    cut(42.25, 43.5, "pasE", 92, 0.6, what="passive"),
    who(43.5, 43.75, "geco"),
    who(43.75, 44, "cervo"),
    cut(44, 44.5, "playA", 150, 0.6, kick=[(44, 0.05)], what="orda"),
    cut(44.5, 44.75, "v_padb", 556, 0.7, kick=[(44.5, 0.05)], what="boss"),
    who(44.75, 45, "istrice"),
    cut(45, 47, "evol", [(45, 190), (46.6, 376), (47, 434)], 0.6, what="crescere"),
    # 47-49. La terza domanda: la luna rossa.
    cut(47, 49, "lago2", [(47, 2560), (49, 2746)], 0.4, blend=False, what="lago"),
    # 49-68. Terza onda: la paura. I boss e il duello, tagliati con l'orda.
    cut(49, 50, "thr", 300, 0.4, what="boss"),
    cut(50, 50.5, "v_coro", 950, 0.7, kick=[(50, 0.05)], what="boss"),
    cut(50.5, 51.25, "playD", 150, 0.6, kick=[(50.5, 0.07)], what="orda"),
    cut(51.25, 51.75, "v_pad", 470, 0.7, what="boss"),
    who(51.75, 52.25, "megattera"),
    cut(52.25, 52.75, "v_dom", 478, 0.7, what="boss"),
    cut(52.75, 53.75, "due3", 27, 0.6, kick=[(52.75, 0.06)], what="duello"),
    move(53.75, 54.25, "straight"),
    cut(54.25, 56.5, "due1", [(54.25, 757), (56, 922), (56.05, 926), (56.5, 972)], 0.65, kick=[(56, 0.1)], hear=[[54.25, 757], [56, 922]], what="duello"),
    move(56.5, 57, "railshot"),
    who(57, 57.25, "sfinge"),
    who(57.25, 57.5, "ragno"),
    cut(57.5, 59.75, "due2", [(57.5, 572), (59, 700), (59.05, 704), (59.75, 774)], 0.65, kick=[(59, 0.1)], hear=[[57.5, 572], [59, 700]], what="duello"),
    move(59.75, 60.25, "upheaval"),
    place(60.25, 60.75, "luoW", 182, "Albero padre"),
    cut(60.75, 61, "via", 260, 0.5, kick=[(60.75, 0.05)], what="domatore"),
    react(61, 62, "reC", 45),
    cut(62, 63.25, "due3", [(62, 640), (62.6, 696), (63.25, 758)], 0.65, kick=[(62.6, 0.08)], what="duello"),
    cut(63.25, 64, "elite", 222, 0.5, kick=[(63.25, 0.05)], what="orda"),
    cut(64, 66, "due3", [(64, 1104), (66, 1286)], 0.65, kick=[(64, 0.05)], what="duello"),
    cut(66, 66.75, "due3", [(66, 1286), (66.06, 1290), (66.75, 1356)], 0.7, kick=[(66, 0.1)], what="duello"),
    move(66.75, 67, "wildfire"),
    cut(67, 68, "dallo", 247, 0.7, kick=[(67.5, 0.1)], what="duello"),
    # 68-70. Silenzio. L'ultima domanda.
    cut(68, 70, "lago3", [(68, 3745), (68.9, 3826), (70, 3903)], 0.3, fade=(6, 8), what="lago"),
    # 70-79. Tutto insieme: mezze battute, quarti, ottavi.
    cut(70, 71, "v_ride", 262, 0.5, fade=(6, 0), what="luoghi"),
    cut(71, 71.5, "gait3", 262, 0.6, kick=[(71, 0.05)], what="luoghi"),
    cut(71.5, 72, "pasD", 96, 0.6, kick=[(71.5, 0.05)], what="passive"),
    cut(72, 72.5, "v_dpresa", 612, 0.6, kick=[(72, 0.05)], what="boss"),
    cut(72.5, 73, "playA", 280, 0.6, kick=[(72.5, 0.05)], what="orda"),
    who(73, 73.25, "squalo"),
    cut(73.25, 73.5, "reD", 54, 0.7, kick=[(73.25, 0.06)], what="mosse"),
    cut(73.5, 73.75, "v_dcoro", 540, 0.6, kick=[(73.5, 0.05)], what="boss"),
    who(73.75, 74, "stella"),
    *dress(74, 454),
    cut(74.25, 74.5, "due1", 2200, 0.6, kick=[(74.25, 0.05)], what="duello"),
    who(74.5, 74.75, "gipeto"),
    place(74.75, 75, "luoM", 300),
    move(75, 75.25, "stampede"),
    who(75.25, 75.5, "martin"),
    cut(75.5, 75.75, "v_dpad", 530, 0.6, kick=[(75.5, 0.05)], what="boss"),
    cut(75.75, 76, "pasC", 96, 0.6, kick=[(75.75, 0.05)], what="passive"),
    *[c for k, pair in enumerate((("planaria", "lava_flow"), ("lucciola", "ball_lightning"), ("bruco", "downdraft"), ("chitone", "come_full_circle")))
      for c in (who(76 + k / 4.0, 76.125 + k / 4.0, pair[0]), move(76.125 + k / 4.0, 76.25 + k / 4.0, pair[1]))],
    cut(77, 78.75, "allout", [(77, 92), (78.75, 276)], 0.75, kick=[(77, 0.06)], what="orda"),
    cut(78.75, 79.1, "v_dom", 1570, 0.7, kick=[(78.75, 0.1)], what="boss"),
    cut(79.1, 79.5, None, 0, 0),
    # 79,5-83. Il nome. Poi, quando sembra finito, la domanda per chi guarda.
    cut(79.5, 83, "bagni", 152, 0.2, light=(0.72, 0.42), fade=(0, 40), what="titolo"),
    cut(83, 85.5, "lago4", 4266, 0.4, fade=(10, 0), blend=False, what="lago"),
    cut(85.5, 86, None, 0, 0),
]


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
    ask("Chi sei?", 9.75, 10.7),
    tell("Loro combattono da soli.", 11.35, 12.2, dx=230),
    tell("54 linee. 162 forme.", 17.55, 18.95, y=150, size=96),
    ask("E se il tempo si fermasse?", 19.6, 20.95),
    tell("Fulmine + Fuoco = Detonazione", 32.02, 32.98, **FORMULA),
    *passive("In formazione", "Quando un compagno scatta, scatta anche lui.", 33.5, 34.75),
    tell("Fuoco + Acqua = Vapore", 36.02, 36.98, **FORMULA),
    tell("162 passive. Una sola per mostro.", 37.05, 37.97, size=76, left=90, y=1000),
    ask("Quanto pagheresti?", 38.55, 39.9),
    *passive("Salta su!", "Se un élite sta per colpire un compagno, lo porta via.", 42.25, 43.5),
    ask("Cosa diventerà?", 45.5, 46.9),
    tell("Natura + Fulmine = Rigoglio. Ce ne sono 28.", 61.02, 61.98, **FORMULA),
    *NAMES,
    {"say": "PROVIDENCE", "from": 79.5, "to": 83, "size": 190, "y": 560, "in": 0.05, "out": 0.45, "grow": 0.04, "gap": 4, "line": True},
]


def bands(*films):
    """Bande nere chiuse in questi tratti, aperte altrove; si muovono in poco piu' di un decimo di battuta."""
    out = []
    for a, b in films:
        out += [(a - 0.001 if a else 0, 0 if a else 1), (a + 0.12, 1), (b - 0.001, 1), (b + 0.12, 0)]
    return out


# Sul lago niente bande nostre: quelle del gioco hanno dentro le scritte.
MATTES = bands((0, 1.95), (7, 10.7), (19, 20.95), (38.5, 39.9), (45, 46.95), (49, 50.45), (51.25, 53.7), (70, 70.95), (78.75, 82.9))
FLASHES = [(25, 0.25, WHITE), (31, 0.25, WHITE), (66, 0.3, WHITE), (77, 0.3, WHITE), (78.75, 0.35, WHITE)]
SFX = [(78.75, "duel_stomp.wav", 0.6)]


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


WAVES = {"gancio": (0, 4), "prima": (7, 28), "seconda": (31, 47), "terza": (49, 68), "finale": (70, 79.5)}
SET_PIECES = ("focus", "lago", "titolo")  # le uniche cose che possono durare piu' di tre battute di fila


def spread():
    """La tabella: quante battute ha ogni argomento in ogni onda. Un argomento non sta mai tre battute di fila."""
    wrong, rows, run = [], {}, [None, 0.0, 0.0]
    for c in sorted(CUTS, key=lambda c: c["from"]):
        what = c.get("what", "nero")
        run = [what, run[1] + c["to"] - c["from"], run[2]] if what == run[0] else [what, c["to"] - c["from"], c["from"]]
        if run[1] > 2.8 and what not in SET_PIECES:
            wrong.append("%s in blocco da %.2f: %.2f battute" % (what, run[2], run[1]))
        for name, (a, z) in WAVES.items():
            if a <= c["from"] < z:
                rows.setdefault(what, {}).setdefault(name, 0.0)
                rows[what][name] += c["to"] - c["from"]
    print("%-10s" % "" + "".join("%9s" % n for n in WAVES))
    for what, row in sorted(rows.items(), key=lambda r: -len(r[1])):
        print("%-10s" % what + "".join("%9s" % ("%.2f" % row[n] if n in row else "-") for n in WAVES))
    return wrong


if __name__ == "__main__":
    print("\n".join(repeated() + spread()) or "niente si ripete, niente sta in blocco")
    shots = [c for c in CUTS if c["clip"]]
    print(len(shots), "inquadrature, %.0f secondi, in media %.2f s l'una" % (CUTS[-1]["to"] * 1.6, CUTS[-1]["to"] * 1.6 / len(shots)))
