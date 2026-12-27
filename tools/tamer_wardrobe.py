"""Il guardaroba del domatore: la ricetta dei set (docs/superpowers/specs/2026-12-26-set-domatore-design.md).

    python3 tools/tamer_wardrobe.py                     sforna tutto in art/tamer/wardrobe/ e data/tamer/
    python3 tools/tamer_wardrobe.py --only raven        un set solo (hood, hat, bare, raven, diver, ...)
    python3 tools/tamer_wardrobe.py --preview <file>    anche un foglio di foto da guardare
    python3 tools/tamer_wardrobe.py --check             solo i controlli

Il domatore è diviso in quattro pezzi con le stesse ossa: corpo (collo, sciarpa, movimenti), testa,
mani e vestito (dal collo agli stivali). Ogni pezzo va con tutti gli altri, quindi ha dei confini:
- la testa copre dal collo in su e non scende sotto 1.40;
- le maniche di un vestito, dopo il gomito (0.30 dalla spalla), stanno entro 0.070 dal mezzo del braccio,
  e le mani coprono da 0.40 in giù;
- le suole restano quelle di `legs`: i movimenti sono misurati lì.
Un set ha un colore solo e al massimo un punto che brilla (GLOWS). Mai viola, rosa o occhi rossi.
Le forme del domatore sono in tools/tamer_model.py, gli attrezzi dei set in tools/wardrobe_core.py, i set
in un file per famiglia (wardrobe_beasts.py, wardrobe_trades.py, wardrobe_survivors.py,
wardrobe_moor.py). Y in alto, guarda verso +Z, la sinistra è +X.
"""
import argparse
import io
import os
import sys

import numpy as np
from PIL import Image

import wardrobe_beasts
import wardrobe_crows
import wardrobe_deep
import wardrobe_moor
import wardrobe_survivors
import wardrobe_trades
from wardrobe_core import *

HOME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
ART = "art/tamer/wardrobe"
DATA = "data/tamer"
SLOTS = ("body", "head", "hands", "dress")
SHEET = 768          # il foglio di una figura intera: un quarto per pezzo
MOST = dict(body=700, head=1500, hands=1100, dress=3000)   # triangoli
# Il colore della sciarpa, uno per classe.
SCARVES = dict(ochre=tm.SCARF, rust=hexes("170806 3a120b 662013 8f3520 b45a3b"), petrol=hexes("051013 0c2930 154952 286c75 55969a"))


# --- Oggi: le tre teste, i guanti, i due cappotti --------------------------------------------------
def head_hood(m):
    tm.face(m)
    tm.hood(m)


def head_hat(m):
    tm.face(m)
    tm.hat(m)


def head_bare(m):
    tm.face(m)
    tm.ears(m)
    tm.hair(m)


def hands_usual(m):
    tm.gauntlet(m)
    tm.hand(m, "L", 1.12)
    tm.cuff(m)
    # Il polso dentro il polsino: fra la manica e la mano restava un filo di vuoto.
    tm.cuffed(m, "wrist", "R", [(.440, .038, .046), (.535, .031, .046)], lambda d: {"foreR": 1}, "gloveR")
    tm.hand(m, "R")




def dress_mantle(m):
    underneath(m)
    tm.coat(m)
    tm.mantle(m)


def dress_collar(m):
    underneath(m)
    tm.coat(m)
    tm.collar(m)


# --- I set ---------------------------------------------------------------------------------------
# Nome, testa, mani, vestito e quali pezzi si scrivono da questa figura. Un pezzo si dipinge addosso
# al suo set, così gli angoli riparati sono quelli giusti.
SETS = dict(
    hood=("Di sempre: cappuccio", head_hood, hands_usual, dress_mantle, ("head", "hands", "dress")),
    hat=("Di sempre: cappello", head_hat, hands_usual, dress_collar, ("body", "head", "dress")),
    bare=("Di sempre: capo scoperto", head_bare, hands_usual, dress_collar, ("head",)))
# Da dove viene un pezzo che il set non scrive.
SHARED = dict(hat=dict(hands="hood"), bare=dict(hands="hood", dress="hat"))
# Le famiglie: un file ciascuna.
FAMILIES = (wardrobe_beasts, wardrobe_crows, wardrobe_deep, wardrobe_trades, wardrobe_survivors, wardrobe_moor)
DYES, OVER, CLOSED_BACK, OPEN_FACE = {}, {}, (), ()
for _family in FAMILIES:
    SETS.update({name: made + (SLOTS[1:],) for name, made in _family.SETS.items()})
    DYES.update(_family.DYES)
    OVER.update(getattr(_family, "OVER", {}))
    CLOSED_BACK += _family.CLOSED_BACK
    OPEN_FACE += getattr(_family, "OPEN_FACE", ())
# I temi, nell'ordine in cui i set si leggono nel gioco: ognuno avrà tre set.
THEMES = (("Corvi", ("raven", "magpie", "bones")), ("Abissi", ("diver", "angler", "wreck")), ("Bosco", ("stag",)), ("Forgia", ("smith",)), ("Miniera", ("miner",)), ("Tempesta", ("storm",)),
          ("Ferro", ("scrap",)), ("Convalescenti", ("healed",)), ("Sciame", ("bees",)), ("Campi", ("straw",)), ("Campane", ("bell",)), ("Regno caduto", ("heir",)))
THEME_OF = {_name: _theme for _theme, _names in THEMES for _name in _names}
SETS = {_name: SETS[_name] for _name in tm.LOOKS + tuple(THEME_OF)}
for _set, _scales in DYES.items():
    for _paint in WORN:
        tm.PAINTERS["%s_%s" % (_paint, _set)] = dyed(_paint, OVER.get(_set, {}).get(_paint), **_scales)
# Come il guardaroba presenta un set: il suo colore e una frase.
SHOWN = dict(
    hood=("7d8a94", "Il cappuccio di sempre."), hat=("7d8a94", "Il cappello di sempre."), bare=("7d8a94", "Il cappotto di sempre, a capo scoperto."),
    raven=("7fa3b5", "Un becco lungo, un cappello piatto e un mantello di penne nere."),
    magpie=("86a3b4", "Una maschera di cartapesta tirata su sulla fronte, penne bianche, e addosso le cose degli altri."),
    bones=("8fa9b0", "Il cranio di un corvo troppo grande, una gabbia di costole e un'ala sola."),
    diver=("4f9a86", "Elmo d'ottone con la luce accesa dentro, tuta cerata, piombi sul petto."),
    angler=("3f7f74", "La testa di un pesce degli abissi per cappuccio. La sua luce è ancora accesa."),
    wreck=("5f8f78", "Il cappotto di chi comandava una nave: ora ci cresce il corallo, e l'ancora pesa sulla schiena."),
    stag=("7a9440", "Il teschio di un cervo, mani di radici e foglie morte all'orlo."),
    smith=("d8602c", "Una stufa al posto della testa: dallo sportello si vede la brace."),
    miner=("bb8436", "Elmetto ammaccato con la lampada accesa, nocche di pietra, il piccone sulla schiena."),
    storm=("cbae3c", "Un cappuccio di rame col parafulmine: la scintilla non si spegne mai."),
    scrap=("9c4e30", "Pezzi di armature diverse legati con la corda, e spade spezzate nella schiena."),
    healed=("c9c0ac", "Mezza maschera bianca. Dietro, solo buio."),
    bees=("d99a2e", "Un alveare di paglia per cappello, con la porta accesa e il miele che cola."),
    straw=("c2a659", "Testa di sacco, un rastrello per mano, un corvo posato sul palo."),
    bell=("a4763a", "Una campana crepata al posto della testa: dentro c'è ancora qualcuno."),
    heir=("b3923a", "Una corona spezzata, un velo da lutto e uno stendardo che non segue più nessuno."))
PIECE_NAMES = dict(head="Testa", hands="Mani", dress="Vestito")


def build(name):
    _title, head, hands, dress, _own = SETS[name]
    m = Model(bones(), tm.DENSITY, SHEET, SLOTS)
    tm.scarf(m)
    tm.neck(m)
    for m.slot, make in (("head", head), ("hands", hands), ("dress", dress)):
        make(m)
    for part in m.parts:
        if part["slot"] == "dress" and part["paint"] in WORN and name in DYES:
            part["paint"] += "_" + name
    m.finish()
    m.solid = None
    learn_soles(m)
    return m


# --- Controlli e file ----------------------------------------------------------------------------
LOOSE = ("feather", "leaf", "quill", "wing", "moss", "straw", "flag")


def solid(m):
    """Chi tocca terra: solo gli stivali e il corpo di sempre. Le lame di stoffa e penna no."""
    loose = tm.LOOSE + LOOSE
    m.solid = np.array([not m.parts[q]["name"].startswith(loose) for q in m.part_of])


def checks(name, m):
    bad = []
    say = lambda ok, text: (print(("[ok] " if ok else "[NO] ") + "%s: %s" % (name, text)), None if ok else bad.append(text))
    for slot in SLOTS:
        count = sum(m.parts[m.part_of[t[0]]]["slot"] == slot for t in m.tris)
        say(count <= MOST[slot], "%s, %d triangoli (al massimo %d)" % (slot, count, MOST[slot]))
    inside = sorted({q["name"] for k, q in enumerate(m.parts) if q["closed"] and not q["settled"] and m.volume(k) < -1e-7})
    say(not inside, "le facce guardano in fuori %s" % ", ".join(inside))
    say(np.allclose(m.amounts.sum(axis=1), 1) and (m.amounts >= 0).all(), "ogni punto è legato alle ossa")
    p = m.pos[m.tris]
    say(np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1).min() > 1e-8, "nessun triangolo vuoto")
    slot_of = np.array([m.parts[q]["slot"] for q in m.part_of])
    say(m.pos[slot_of == "head"][:, 1].min() > 1.25, "la testa non scende sul vestito")
    # Le maniche dopo il gomito stanno strette, se no escono dai guanti di un altro set.
    for side in "LR":
        mine = np.array([m.parts[q]["name"] == "sleeve" + side for q in m.part_of])
        q = m.pos[mine] * (1 if side == "L" else -1, 1, 1) - tm.SHOULDER
        far = np.linalg.norm(q - np.outer(q @ ARM, ARM), axis=1)[q @ ARM > .32]
        say(far.max() < .071, "manica %s entro il guanto (%.3f)" % (side, far.max()))
    solid(m)
    say(abs(m.pos[m.solid][:, 1].min()) < .002, "le suole sono a terra (%.3f)" % m.pos[m.solid][:, 1].min())
    return bad


def sheet_of(m, texture, path):
    shots = [("idle", 0, 25, 14), ("idle", 0, 90, 14), ("idle", 0, 205, 14), ("run", .23, 60, 14), ("order", .5, 40, 14), ("idle", 0, 25, 45), ("run", .23, -60, 45), ("idle", 0, 180, 45)]
    w, h = 420, 520
    tiles = [snapshot(m, texture, tm.pose_at(m, n, t), a, tilt, w, h, 2.45, 1.10) for n, t, a, tilt in shots]
    rows = [np.concatenate(tiles[k:k + 4], 1) for k in range(0, 8, 4)]
    Image.fromarray(np.concatenate(rows, 0)).save(path)


# Come vuole i modelli e i fogli il gioco; il resto lo scrive Godot importando.
GLB_IMPORT = """[remap]

importer="scene"
importer_version=1
type="PackedScene"

[params]

meshes/ensure_tangents=false
meshes/generate_lods=false
meshes/create_shadow_meshes=false
meshes/light_baking=1
meshes/force_disable_compression=true
animation/import=true
animation/fps=30
gltf/embedded_image_handling=0
"""
PNG_IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=0
mipmaps/generate=true
process/fix_alpha_border=false
detect_3d/compress_to=0
"""


def write(path, data):
    path = os.path.join(HOME, path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)


def write_new(path, text):
    if not os.path.exists(os.path.join(HOME, path)):
        write(path, text.encode())


def write_texture(path, texture):
    data = io.BytesIO()
    Image.fromarray(texture).save(data, "PNG")
    write(path, data.getvalue())
    write_new(path + ".import", PNG_IMPORT)


def quarter(m, texture, slot):
    x, y = m.corner(slot)
    return texture[y:y + SHEET // 2, x:x + SHEET // 2]


def write_piece(name, slot, m, texture, clips):
    stem = "%s/%s" % (ART, "body" if slot == "body" else "%s_%s" % (slot, name))
    os.makedirs(os.path.join(HOME, ART), exist_ok=True)
    blank = io.BytesIO()
    Image.new("RGB", (1, 1)).save(blank, "PNG")
    write_glb(os.path.join(HOME, stem + ".glb"), m.only(slot), blank.getvalue(), clips if slot == "body" else {}, tm.FPS, skinned=True)
    write_new(stem + ".glb.import", GLB_IMPORT)
    if slot != "body":
        write_texture(stem + ".png", quarter(m, texture, slot))
        write("%s/pieces/%s_%s.tres" % (DATA, slot, name), (PIECE % (stem, stem, ("HEAD", "HANDS", "DRESS").index(slot.upper()), "%s: %s" % (SETS[name][0], PIECE_NAMES[slot].lower()), str(slot == "dress" and name in CLOSED_BACK).lower())).encode())
        return
    for scarf, scale in SCARVES.items():
        tm.SCARF = scale
        write_texture("%s/scarf_%s.png" % (ART, scarf), quarter(m, tm.paint(m), "body"))
    tm.SCARF = SCARVES["ochre"]


def bust(m, texture):
    """Il ritratto di un set: più largo di quello di sempre se la testa è alta. Lo stesso conto del gioco
    (TamerView.bust)."""
    top = max(1.895, m.pos[np.array([m.parts[q]["slot"] == "head" for q in m.part_of])][:, 1].max() + .03)
    return tm.portrait(m, texture, top - 1.195, (top + 1.195) / 2)


PIECE = """[gd_resource type="Resource" script_class="TamerPieceData" format=3]

[ext_resource type="Script" path="res://scripts/resources/tamer_piece_data.gd" id="1"]
[ext_resource type="PackedScene" path="res://%s.glb" id="2"]
[ext_resource type="Texture2D" path="res://%s.png" id="3"]

[resource]
script = ExtResource("1")
slot = %d
title = "%s"
model = ExtResource("2")
cloth = ExtResource("3")
closed_back = %s
"""


def write_data():
    """I set e il guardaroba, dai nomi di qui sopra."""
    for name, (title, *_rest) in SETS.items():
        lines = ['[gd_resource type="Resource" script_class="TamerSetData" format=3]', "", '[ext_resource type="Script" path="res://scripts/resources/tamer_set_data.gd" id="1"]']
        face = "art/tamer/tamer_%s_face.png" % name if name in tm.LOOKS else "%s/face_%s.png" % (ART, name)
        color = [int(SHOWN[name][0][k:k + 2], 16) / 255 for k in (0, 2, 4)]
        lines += ['[ext_resource type="Texture2D" path="res://%s" id="face"]' % face, "", "[resource]", 'script = ExtResource("1")', 'title = "%s"' % title,
                  'phrase = "%s"' % SHOWN[name][1], 'theme = "%s"' % THEME_OF.get(name, ""), "color = Color(%.3f, %.3f, %.3f, 1)" % tuple(color), 'face = ExtResource("face")', "of_class = %s" % str(name in tm.LOOKS).lower()]
        lines += ['%s_file = "res://%s/pieces/%s_%s.tres"' % (slot, DATA, slot, SHARED.get(name, {}).get(slot, name)) for slot in SLOTS[1:]]
        write("%s/sets/%s.tres" % (DATA, name), ("\n".join(lines) + "\n").encode())
    lines = ['[gd_resource type="Resource" script_class="TamerWardrobeData" format=3]', "", '[ext_resource type="Script" path="res://scripts/resources/tamer_wardrobe_data.gd" id="1"]', '[ext_resource type="Script" path="res://scripts/resources/tamer_set_data.gd" id="set"]',
             '[ext_resource type="PackedScene" path="res://%s/body.glb" id="body"]' % ART]
    lines += ['[ext_resource type="Resource" path="res://%s/sets/%s.tres" id="%s"]' % (DATA, name, name) for name in SETS]
    lines += ['[ext_resource type="Texture2D" path="res://%s/scarf_%s.png" id="%s"]' % (ART, scarf, scarf) for scarf in SCARVES]
    lines += ["", "[resource]", 'script = ExtResource("1")', 'body = ExtResource("body")',
              'sets = Array[ExtResource("set")]([%s])' % ", ".join('ExtResource("%s")' % n for n in SETS),
              "scarves = Array[Texture2D]([%s])" % ", ".join('ExtResource("%s")' % n for n in SCARVES)]
    write("%s/wardrobe.tres" % DATA, ("\n".join(lines) + "\n").encode())


def make(name, args):
    # La luce sul viso: chi lo lascia scoperto ce l'ha come il capo scoperto.
    tm.LOOK = name if name in tm.LOOKS else "bare" if name in OPEN_FACE else "hat"
    m = build(name)
    bad = checks(name, m)
    if args.check and not args.preview:
        return not bad
    texture = tm.paint(m, 20 if args.quick else 72)
    if args.preview:
        stem, end = os.path.splitext(args.preview)
        sheet_of(m, texture, "%s_%s%s" % (stem, name, end))
        Image.fromarray(texture[:, :, :3]).save("%s_%s_tessuto%s" % (stem, name, end))
        tm.portrait(m, texture).save("%s_%s_volto%s" % (stem, name, end))
    if bad or args.check:
        return not bad
    own = SETS[name][4]
    clips = tm.bake_clips(m) if "body" in own else {}
    for slot in own:
        write_piece(name, slot, m, texture, clips)
    if name not in tm.LOOKS:
        write_texture("%s/face_%s.png" % (ART, name), np.array(bust(m, texture)))
    print("%s: scritti %s (tessuto: %d righe su %d)" % (name, ", ".join(own), m.used, SHEET // 2))
    return True


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--only", choices=SETS)
    args.add_argument("--preview")
    args.add_argument("--check", action="store_true")
    args.add_argument("--quick", action="store_true", help="angoli riparati alla buona: per provare le forme in fretta")
    args = args.parse_args()
    good = [make(name, args) for name in ([args.only] if args.only else SETS)]
    if not all(good):
        sys.exit("Un controllo non passa: quel set non è stato scritto.")
    if not args.check and not args.preview:
        write_data()


if __name__ == "__main__":
    main()
