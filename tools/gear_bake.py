"""Il forno dei pezzi di equipaggiamento: quelli che il gioco monta addosso al domatore (TamerOutfit).

    python3 tools/gear_bake.py                 sforna art/tamer/gear/ e data/tamer/gear/ (poi si importa)
    python3 tools/gear_bake.py --point         solo le mani che indicano (la mappa), sui fogli già sfornati: un minuto
    python3 tools/gear_bake.py --check=1/4     una fetta di tutte le combinazioni: montate dai pezzi sono quelle intere?

Un pezzo non è sempre uguale: cambia un po' secondo cosa ha vicino (la manica è più magra sotto una mantella, i capelli
si schiacciano sotto il cappello). Qui si costruiscono tante combinazioni con tamer_gear.build, si guarda quali parti
compaiono con quali vicini, e ogni pezzo si scrive con tutte le sue parti: ognuna dice coi vicini di chi va (`needs`).
Un pezzo nuovo non chiede niente di più: basta che sia in tamer_gear.PIECES.
"""
import hashlib
import io
import itertools
import json
import os
import re
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

import gear_sets as gs
import tamer_base as tb
import tamer_gear as tg
import tamer_model as tm
import tamer_wardrobe as tw
from model_core import write_glb

ART, DATA = "art/tamer/gear", "data/tamer/gear"
SLOTS = gs.SLOTS
# Cosa può stare in ogni posto; "" = la testa scoperta, l'unico posto che può restare vuoto.
CHOICES = {slot: ([""] if slot == "head" else []) + [n for n in ("hat", "hood", "raven", "diver", "stag") if "%s_%s" % (n, slot) in tg.PIECES] for slot in SLOTS}
USUAL = dict(head="hat", shoulders="hat", chest="hat", arms="hat", legs="hat")
WHOLE = {"hat": USUAL, "hood": dict(USUAL, head="hood", shoulders="hood"), "": dict(USUAL, head=""), **{n: dict.fromkeys(SLOTS, n) for n in ("raven", "diver", "stag")}}
CELL = 512                             # il foglio di un pezzo; il corpo ne ha due affiancati (come in TamerOutfit)
SKY = 40                               # da quante parti si guarda per gli angoli riparati


def contexts():
    """Le combinazioni con cui si scoprono le dipendenze: ogni coppia di posti, ogni terna spalle, busto e gambe (una falda
    può dipendere da tutti e due gli altri), e ogni set con un posto cambiato."""
    out = [dict(w) for w in WHOLE.values()]
    for a, b in itertools.combinations(SLOTS, 2):
        out += [dict(USUAL, **{a: x, b: y}) for x in CHOICES[a] for y in CHOICES[b]]
    out += [dict(USUAL, shoulders=a, chest=b, legs=c) for a in CHOICES["shoulders"] for b in CHOICES["chest"] for c in CHOICES["legs"]]
    for w in WHOLE.values():
        out += [dict(w, **{slot: x}) for slot in SLOTS for x in CHOICES[slot]]
    return [dict(t) for t in dict.fromkeys(tuple((s, w[s]) for s in SLOTS) for w in out)]


def everything():
    return [dict(zip(SLOTS, v)) for v in itertools.product(*(CHOICES[s] for s in SLOTS))]


def mark(m):
    """Com'è fatta una figura, in quattro numeri: quanti triangoli, e la somma dei loro angoli. Il gioco rifà il conto
    (test_tamer_gear) e deve trovare lo stesso."""
    return [len(m.tris)] + [round(float(x), 2) for x in m.pos[m.tris.reshape(-1)].sum(axis=0)]


def built(worn):
    return tg.build(["%s_%s" % (worn[s], s) for s in SLOTS if worn[s]])


def digest(*things):
    h = hashlib.blake2b(digest_size=12)
    for t in things:
        h.update((np.round(t, 4) + 0.0).astype("<f4").tobytes() if isinstance(t, np.ndarray) and t.dtype.kind == "f" else t.astype("<i4").tobytes() if isinstance(t, np.ndarray) else repr(t).encode())
    return h.hexdigest()


def scraps(m, worn):
    """Le parti di una figura: {firma: (pezzo, firma del telo, numero del telo, triangoli)}. Un telo tagliato fra busto e
    gambe dà fino a tre parti: sopra la vita, in mezzo, sotto."""
    real = np.concatenate([np.arange(m.outside), m.twins])                            # il punto di fuori di ogni gemello
    inner = np.arange(len(m.pos)) >= m.outside
    part_of_tri = m.part_of[m.tris[:, 0]]
    out = {}
    for k, q in enumerate(m.parts):
        mine = np.where(m.part_of[:m.outside] == k)[0]
        rank = np.full(len(m.pos), -1)
        rank[mine] = np.arange(len(mine))
        # Due set possono avere una parte identica: resta di ognuno la sua.
        whose = q["own"] if q["own"] in ("body", "scarf") else worn[q["own"]]
        sheet = digest(whose, q["name"], q["paint"], q["px"], q.get("sky"), m.pos[mine], m.normal[mine], m.local[mine], m.joints[mine], m.amounts[mine])
        ids = np.where(part_of_tri == k)[0]
        zones = {}
        for t in ids:
            zone = ("",) if not q.get("split") else tuple(sorted(gs.place_of(q["name"], m.pos[m.tris[t]][:, 1].mean())))
            zones.setdefault(zone, []).append(t)
        for zone, tris in zones.items():
            own = q["own"] if zone == ("",) else zone[0] if len(zone) == 1 else "chest" if "chest" in q["mine"] else "legs"
            tris = m.tris[tris]
            made = digest(own, sheet, zone, rank[real[tris]], inner[tris].astype(int))
            assert made not in out, "due parti uguali: " + q["name"]
            out[made] = ((own, own if own in ("body", "scarf") else worn[own]), sheet, k, tris)
    return out


def seen(worn):
    """Quali parti ha una combinazione (gira in un processo a parte)."""
    m = built(worn)
    return worn, {f: (piece, sheet, m.parts[k].get("sky"), m.parts[k]["name"], len(tris)) for f, (piece, sheet, k, tris) in scraps(m, worn).items()}


def marked(worn):
    return worn, mark(built(worn))


def learn(found):
    """Per ogni parte: di che pezzo è, coi vicini di chi va (un elenco di regole: basta che ne valga una), e dove si è vista."""
    about, where = {}, {}
    for n, (_worn, parts) in enumerate(found):
        for f, what in parts.items():
            about[f] = what
            where.setdefault(f, set()).add(n)
    index = {tuple(w[s] for s in SLOTS): n for n, (w, _p) in enumerate(found)}
    needs = {}
    for f, (piece, *_rest) in about.items():
        # Dipende da un posto se, cambiando solo quello, la parte compare o sparisce.
        near = []
        for j, slot in enumerate(SLOTS):
            keys = [tuple(found[n][0][s] for s in SLOTS) for n in where[f]]
            if slot != piece[0] and any(index.get(k[:j] + (x,) + k[j + 1:], index[k]) not in where[f] for k in keys for x in CHOICES[slot]):
                near.append(slot)
        mine = [w for w, _p in found if piece[0] in ("body", "scarf") or w[piece[0]] == piece[1]]
        needs[f] = rules(near, [found[n][0] for n in where[f]], [w for w in mine if f not in found[index[tuple(w[s] for s in SLOTS)]][1]])
    return about, needs, where


def rules(near, yes, no):
    """Le regole più corte che prendono tutte le combinazioni yes e nessuna di quelle no."""
    rule = {slot: sorted({w[slot] for w in yes}) for slot in near}
    if not any(fits([rule], w) for w in no):
        return [rule]
    # Una sola non basta: la regola di un posto cambia secondo chi sta in un altro. Si divide su quello.
    best = None
    for slot in near:
        groups = {}
        for who in rule[slot]:
            for small in rules([s for s in near if s != slot], [w for w in yes if w[slot] == who], [w for w in no if w[slot] == who]):
                groups.setdefault(repr(small), (small, []))[1].append(who)
        made = [dict(small, **{slot: who}) for small, who in groups.values()]
        if best is None or len(made) < len(best):
            best = made
    return best if best is not None else [rule]


def fits(needs, worn):
    return any(all(worn[slot] in who for slot, who in rule.items()) for rule in needs)


def mended(worn, about, needs):
    """Le parti che il gioco monterebbe per questa combinazione."""
    return {f for f, (piece, *_rest) in about.items() if (piece[0] in ("body", "scarf") or worn[piece[0]] == piece[1]) and fits(needs[f], worn)}


def painted(job):
    """Dipinge una combinazione e ne ritaglia i teli che servono: {firma del telo: (pixel, dove sta, misura)}."""
    worn, wanted = job
    m = built(worn)
    texture = tg.lit(tm.paint(m, SKY))
    out = {}
    for _f, (_piece, sheet, k, _tris) in scraps(m, worn).items():
        if sheet in wanted:
            (x, y), (w, h) = m.parts[k]["at"], m.parts[k]["px"]
            out[sheet] = texture[y - 1:y + h + 1, x - 1:x + w + 1].copy()
    return out


def pack(sizes, wide):
    """I teli uno accanto all'altro, a scaffali: {firma: (x, y)}."""
    x = y = 1
    shelf, out = 0, {}
    for sheet, (w, h) in sorted(sizes.items(), key=lambda it: (-it[1][1], it[0])):
        if x + w + 1 > wide:
            x, y, shelf = 1, y + shelf + 1, 0
        out[sheet] = (x, y)
        x += w + 1
        shelf = max(shelf, h)
    return out, y + shelf + 1


class Piece:
    """Un pezzo pronto da scrivere: come un Model, ma con le parti di tutte le sue versioni."""

    def __init__(self, like):
        self.names, self.parents, self.rest = like.names, like.parents, like.rest
        self.fields = dict(pos=[], normal=[], joints=[], amounts=[], uv=[], scrap=[])
        self.tris, self.count, self.needs = [], 0, []

    def add(self, m, tris, part, corner, size, wide, tall, rule):
        used, new = np.unique(tris, return_inverse=True)
        pixel = np.array(corner) + 1 + .5 + m.local[used] * (np.array(size) - 1)
        for name, value in dict(pos=m.pos[used], normal=m.normal[used], joints=m.joints[used], amounts=m.amounts[used], uv=pixel / (wide, tall), scrap=np.full(len(used), len(self.needs))).items():
            self.fields[name].append(value)
        self.tris.append(new.reshape(-1, 3) + self.count)
        self.count += len(used)
        self.needs.append(rule)

    def close(self):
        for name, value in self.fields.items():
            setattr(self, name, np.concatenate(value))
        self.tris = np.concatenate(self.tris)


PIECE = """[gd_resource type="Resource" script_class="GearPieceData" format=3]

[ext_resource type="Script" path="res://scripts/resources/gear_piece_data.gd" id="1"]
[ext_resource type="PackedScene" path="res://%s.glb" id="2"]
[ext_resource type="Texture2D" path="res://%s.png" id="3"]
%s
[resource]
script = ExtResource("1")
slot = %d
family = &"%s"
title = "%s"
model = ExtResource("2")
cloth = ExtResource("3")
closed_back = %s%s
needs = [%s]
"""


def write_piece(stem, slot, family, title, piece, cloth, clips):
    blank = io.BytesIO()
    Image.new("RGB", (1, 1)).save(blank, "PNG")
    os.makedirs(os.path.join(tw.HOME, ART), exist_ok=True)
    write_glb(os.path.join(tw.HOME, ART, stem + ".glb"), piece, blank.getvalue(), clips, tm.FPS, skinned=True)
    tw.write_new("%s/%s.glb.import" % (ART, stem), tw.GLB_IMPORT)
    tw.write_texture("%s/%s.png" % (ART, stem), cloth)
    told = lambda rule: "{%s}" % ", ".join('%d: PackedStringArray(%s)' % (SLOTS.index(s), ", ".join('"%s"' % n for n in who)) for s, who in rule.items())
    needs = ", ".join("[%s]" % ", ".join(map(told, rules)) for rules in piece.needs)
    points = slot == SLOTS.index("arms")
    also = '[ext_resource type="PackedScene" path="res://%s/%s_point.glb" id="4"]\n' % (ART, stem) if points else ""
    tw.write("%s/%s.tres" % (DATA, stem), (PIECE % ("%s/%s" % (ART, stem), "%s/%s" % (ART, stem), also, slot, family, title, str(slot == SLOTS.index("legs") and family in tw.CLOSED_BACK).lower(),
                                                      '\npointing = ExtResource("4")' if points else "", needs)).encode())


# La mano che indica: l'indice teso, le altre dita chiuse sotto il palmo (come FINGERS di tamer_base: quanto piega ogni nocca).
POINTING = ((3, 7, 5), (66, 92, 62), (70, 94, 64), (72, 96, 66))


def write_pointing(who, corners, wide, tall):
    """La destra di un paio di guanti mentre indica (il puntatore della mappa): le stesse parti, sulla stoffa del pezzo."""
    worn = dict(USUAL, arms=who)
    m, usual = built(worn), tb.FINGERS
    tb.FINGERS = tuple(f[:4] + (bend,) for f, bend in zip(usual, POINTING))
    bent = built(worn)
    tb.FINGERS = usual
    assert len(m.pos) == len(bent.pos) and (m.part_of == bent.part_of).all(), "la mano che indica non ha le stesse parti"
    bent.local = m.local
    wrist = m.names.index("handR")
    piece = Piece(m)
    held = np.where(m.joints[bent.tris] == wrist, m.amounts[bent.tris], 0).sum(axis=2).min(axis=1) > .5
    for k, (own, sheet) in sorted({k: (own, sheet) for own, sheet, k, _tris in scraps(m, worn).values()}.items()):
        mine = held & (m.part_of[bent.tris[:, 0]] == k)
        if mine.any():
            assert own == ("arms", who), "la mano è di un altro pezzo: %s" % (own,)
            piece.add(bent, bent.tris[mine], k, corners[sheet], m.parts[k]["px"], wide, tall, [])
    piece.close()
    blank = io.BytesIO()
    Image.new("RGB", (1, 1)).save(blank, "PNG")
    write_glb(os.path.join(tw.HOME, ART, "%s_arms_point.glb" % who), piece, blank.getvalue(), {}, tm.FPS, skinned=False)
    tw.write_new("%s/%s_arms_point.glb.import" % (ART, who), tw.GLB_IMPORT)
    print("%-16s %5d triangoli, la mano che indica" % (who, len(piece.tris)), flush=True)


def layout(slot, sizes):
    """Dove stanno i teli di un pezzo sul suo foglio: {firma: (x, y)}, larghezza, altezza."""
    wide = CELL * 2 if slot == "body" else CELL // 2 if slot == "scarf" else CELL
    corners, tall = pack(sizes, wide)
    return corners, wide, next(t for t in (64, 128, 256, 384, 512, 9999) if t >= tall)


def point(pool):
    """Solo le mani che indicano: i teli stanno dove li ha messi l'ultima sfornata."""
    sizes = {}
    for worn, parts in pool.imap_unordered(sized, contexts(), 4):
        for sheet, size in parts.items():
            sizes.setdefault(worn["arms"], {})[sheet] = size
    for who in CHOICES["arms"]:
        write_pointing(who, *layout("arms", sizes[who]))


def sized(worn):
    """Quanto sono grandi i teli di quello che ha sulle braccia (gira in un processo a parte)."""
    m = built(worn)
    return worn, {sheet: tuple(np.array(m.parts[k]["px"]) + 2) for own, sheet, k, _t in scraps(m, worn).values() if own[0] == "arms"}


def write_wardrobe():
    from gear_pictures import SETS as shown
    stems = ["%s_%s" % (who, slot) for slot in SLOTS for who in CHOICES[slot] if who]
    lines = ['[gd_resource type="Resource" script_class="GearWardrobeData" format=3]', "", '[ext_resource type="Script" path="res://scripts/resources/gear_wardrobe_data.gd" id="1"]', '[ext_resource type="Script" path="res://scripts/resources/gear_piece_data.gd" id="piece"]', '[ext_resource type="Script" path="res://scripts/resources/gear_set_data.gd" id="set"]']
    lines += ['[ext_resource type="Resource" path="res://%s/%s.tres" id="%s"]' % (DATA, s, s) for s in ["body", "scarf"] + stems]
    lines += ['[ext_resource type="Texture2D" path="res://%s/scarf_%s.png" id="color_%s"]' % (ART, c, c) for c in tw.SCARVES]
    lines += ['[ext_resource type="Resource" path="res://data/tamer/gear_sets/%s.tres" id="set_%s"]' % (n, n) for n in shown]
    lines += ["", "[resource]", 'script = ExtResource("1")', 'body = ExtResource("body")', 'scarf = ExtResource("scarf")',
              "scarves = Array[Texture2D]([%s])" % ", ".join('ExtResource("color_%s")' % c for c in tw.SCARVES),
              'pieces = Array[ExtResource("piece")]([%s])' % ", ".join('ExtResource("%s")' % s for s in stems),
              'sets = Array[ExtResource("set")]([%s])' % ", ".join('ExtResource("set_%s")' % n for n in shown)]
    tw.write("data/tamer/gear_wardrobe.tres", ("\n".join(lines) + "\n").encode())


def scarf_of(job):
    """La sciarpa di un colore (gira in un processo a parte)."""
    color, sheets, corners, wide, tall = job
    usual, tm.SCARF = tm.SCARF, tw.SCARVES[color]
    tw.write_texture("%s/scarf_%s.png" % (ART, color), sewn(painted((USUAL, sheets)), corners, wide, tall))
    tm.SCARF = usual


def sewn(cuts, corners, wide, tall):
    out = np.zeros((tall, wide, 4), np.uint8)
    out[:, :, 3] = 255
    for sheet, (x, y) in corners.items():
        h, w = cuts[sheet].shape[:2]
        out[y:y + h, x:x + w] = cuts[sheet]
    return out


def bake(pool):
    found = pool.map(seen, contexts(), 4)
    about, needs, where = learn(found)
    wrong = sum(mended(w, about, needs) != set(parts) for w, parts in found)
    print("%d combinazioni, %d parti; montate dai pezzi: %d diverse" % (len(found), len(about), wrong))
    if wrong:
        raise SystemExit("I pezzi non bastano a rifare queste combinazioni: non scrivo niente.")
    # Ogni telo si dipinge nella combinazione che somiglia di più al suo set intero: da lì vengono le ombre dipinte.
    jobs, home = {}, {}
    for f, (piece, sheet, sky, _name, _n) in about.items():
        who = sky[1] if sky else "hat" if piece[0] == "scarf" else piece[1]
        best = max(where[f], key=lambda n: (sum(found[n][0][s] == WHOLE[who][s] for s in SLOTS), -n))
        if sheet not in home:
            home[sheet] = best
            jobs.setdefault(best, set()).add(sheet)
    print("%d combinazioni da dipingere" % len(jobs), flush=True)
    cuts = {}
    for made in pool.imap_unordered(painted, [(found[n][0], sheets) for n, sheets in jobs.items()]):
        cuts.update(made)
    # Le forme: ogni parte si prende dalla combinazione dove si è dipinto il suo telo, o dalla prima che ce l'ha.
    source = {}
    for f, (_piece, sheet, *_rest) in about.items():
        source.setdefault(home[sheet] if home[sheet] in where[f] else min(where[f]), []).append(f)
    shapes, usual = {}, None
    for n in sorted(source):
        m = built(found[n][0])
        parts = scraps(m, found[n][0])
        for f in source[n]:
            shapes[f] = (m, parts[f][3], parts[f][2])
    usual = built(USUAL)
    clips = tm.bake_clips(usual)
    order = lambda f: (about[f][3], f)
    for slot in ("body", "scarf") + SLOTS:
        for who in [slot] if slot in ("body", "scarf") else [w for w in CHOICES[slot] if w]:
            mine = sorted((f for f in about if about[f][0] == (slot, who)), key=order)
            sizes = {about[f][1]: (cuts[about[f][1]].shape[1], cuts[about[f][1]].shape[0]) for f in mine}
            corners, wide, tall = layout(slot, sizes)
            stem = slot if slot in ("body", "scarf") else "%s_%s" % (who, slot)
            if tall > CELL:
                raise SystemExit("Il tessuto di %s non ci sta." % stem)
            piece = Piece(usual)
            for f in mine:
                m, tris, k = shapes[f]
                piece.add(m, tris, k, corners[about[f][1]], m.parts[k]["px"], wide, tall, needs[f])
            piece.close()
            title = {"body": "Il corpo", "scarf": "La sciarpa"}.get(slot) or tg.PIECES[stem][0]
            write_piece(stem, -1 if slot in ("body", "scarf") else SLOTS.index(slot), who, title, piece, sewn(cuts, corners, wide, tall), clips if slot == "body" else {})
            print("%-16s %5d triangoli, %3d parti, foglio %dx%d" % (stem, len(piece.tris), len(mine), wide, tall), flush=True)
            if slot == "arms":
                write_pointing(who, corners, wide, tall)
            if slot == "scarf":
                pool.map(scarf_of, [(color, set(sizes), corners, wide, tall) for color in tw.SCARVES], 1)
    import gear_pictures
    gear_pictures.write(gear_pictures.every(pool))
    gear_pictures.write_words()
    marks = pool.map(marked, [w for w, _p in found], 4)
    tw.write("%s/checks.json" % ART, json.dumps({"/".join(w[s] for s in SLOTS): m for w, m in marks}, separators=(",", ":")).encode())


def check(pool, k, n):
    """Tutte le combinazioni: quelle montate dai pezzi sono le stesse del forno intero?"""
    about, needs, _where = learn(pool.map(seen, contexts(), 4))
    bad = 0
    mine = everything()[k - 1::n]
    for worn, parts in pool.imap_unordered(seen, mine, 4):
        got = mended(worn, about, needs)
        if got != set(parts):
            bad += 1
            if bad < 6:
                names = lambda fs: sorted({(about.get(f) or parts[f])[3] for f in fs})
                print("[NO]", worn, "mancano", names(set(parts) - got), "di troppo", names(got - set(parts)))
    print("%d combinazioni su %d: %d sbagliate" % (len(mine), len(everything()), bad))
    return bad


def main():
    tg.all_painters()
    part = [re.match(r"--check=(\d+)/(\d+)$", a) for a in sys.argv[1:]]
    with Pool(max(1, (os.cpu_count() or 4))) as pool:
        if part and part[0]:
            sys.exit(1 if check(pool, int(part[0][1]), int(part[0][2])) else 0)
        if "--point" in sys.argv:
            return point(pool)
        bake(pool)


if __name__ == "__main__":
    main()
