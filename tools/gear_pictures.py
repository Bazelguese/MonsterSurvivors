"""Come il guardaroba presenta l'equipaggiamento: nomi e frasi (SETS e WORDS, si cambiano qui), di ogni set il busto e
di ogni pezzo il pezzo da solo, grande quanto il riquadro. Scrive art/tamer/gear/face_<set>.png e
item_<set>_<posto>.png, data/tamer/gear_sets/ e l'elenco di data/tamer/gear_wardrobe.tres.

  python3 -B tools/gear_pictures.py [--only raven] [--preview <file.png>] [--words]     un minuto; poi si importa
  --words: solo nomi e frasi, senza rifare le foto

Lo lancia anche tools/gear_bake.py, dopo i pezzi.
"""
import argparse
import os
from multiprocessing import Pool

import numpy as np
from PIL import Image

import gear_bake as gb
import tamer_gear as tg
import tamer_model as tm
import tamer_wardrobe as tw
from model_core import axis_rot, edged, snapshot

# Da che parte si guarda un pezzo (gradi), e quanto dall'alto.
VIEWS = dict(head=(38, 4), shoulders=(34, 14), chest=(32, 6), arms=(64, 8), legs=(32, 6))
TURNED = dict(hat_shoulders=(214, 10))                # il bavero da dietro: da davanti si vedrebbe solo la fodera
# I set: nome, colore, frase, cosa c'è in ogni posto. I primi tre sono i vestiti delle classi, il primo vale per chi non
# ne ha una. Due colori vicini devono essere diversi.
SETS = dict(
    hood=("Cappuccio", "7d8a9c", "Il cappuccio di sempre."),
    hat=("Cappello", "9a8a5e", "Il cappello di sempre."),
    bare=("Capo scoperto", "a87468", "Il cappotto di sempre, a capo scoperto."),
    **{name: (tw.SETS[name][0], tw.SHOWN[name][0], tw.SHOWN[name][1]) for name in ("raven", "diver", "stag")})
OF_CLASS = ("hood", "hat", "bare")
# I pezzi: come si chiamano e una frase. Niente che dica se chi li porta è uomo o donna.
WORDS = dict(
    bare_head=("Capo scoperto", "Niente in testa. Il vento fa quello che vuole."),
    hat_head=("Cappello", "Tesa larga e un nastro ocra: tiene gli occhi in ombra."),
    hood_head=("Cappuccio", "Tirato basso. Da fuori si vedono solo due occhi accesi."),
    raven_head=("Becco", "La maschera di chi curava la peste, sotto un cappello piatto con tre penne."),
    diver_head=("Elmo d'ottone", "Verde di sale, la grata sul vetro e un tubo che non porta più aria."),
    stag_head=("Teschio di cervo", "Un corno intero, uno spezzato, e il muschio che ci cresce sopra."),
    hat_shoulders=("Bavero", "Alto e rigido, contro il vento della brughiera."),
    hood_shoulders=("Mantellina", "Stoffa pesante che scende fino ai gomiti e tiene fuori la pioggia."),
    raven_shoulders=("Mantella di penne", "Penne nere cucite a file, dal collo ai gomiti."),
    diver_shoulders=("Collare d'ottone", "Qui si avvitava l'elmo. Pesa anche senza."),
    stag_shoulders=("Mantella di foglie", "Foglie morte legate una sull'altra, ancora umide."),
    hat_chest=("Cappotto", "Lana grigia, una fodera rossa che si vede quando corre."),
    raven_chest=("Giacca nera", "L'orlo si sfrangia in penne."),
    diver_chest=("Tuta cerata", "Due piombi sul petto, per restare giù."),
    stag_chest=("Giacca da bosco", "Colore della terra, e di terra ne ha addosso parecchia."),
    hat_arms=("Guantone", "Cuoio spesso fino al gomito: ci si può posare qualunque creatura."),
    raven_arms=("Artigli", "Bracciali fasciati e unghie d'acciaio blu."),
    diver_arms=("Guanti di gomma", "Soffietti ai polsi: non entra una goccia."),
    stag_arms=("Mani di radici", "Radici attorno alle braccia, che finiscono in dita."),
    hat_legs=("Falde e stivali", "Le code del cappotto e un paio di stivali che ne hanno viste tante."),
    raven_legs=("Falde di penne", "Due ali chiuse che si aprono quando corre."),
    diver_legs=("Stivali piombati", "Calzoni cerati e punte di piombo: ogni passo si sente."),
    stag_legs=("Falde di foglie", "L'autunno intero attaccato all'orlo."))
ROOM = 1.06                            # quanto spazio resta attorno
BIG = 4


def item(m, texture, slot, tris, view):
    """Il pezzo da solo: si inquadra quello che si vede."""
    turn, tilt = view
    every, m.tris = m.tris, tris
    pose = tm.portrait_pose()
    pose.move("hips", 0, -m.posed(pose)[tm.SOLID(m), 1].min())
    if slot == "arms":
        # Un braccio solo, il sinistro: insieme sarebbero lontani e piccoli.
        m.tris = tris[m.pos[tris][:, :, 0].mean(axis=1) > 0]
    view = axis_rot((1, 0, 0), tilt) @ axis_rot((0, 1, 0), turn)
    seen = (m.posed(pose)[np.unique(m.tris)]) @ view.T
    low, high = seen.min(axis=0), seen.max(axis=0)
    middle = (low + high) / 2
    tall = max(high[0] - low[0], high[1] - low[1]) * ROOM
    # Il centro della foto è (0, middle, 0) girato come lo sguardo: si sposta la figura perché ci cada in mezzo.
    away = view.T @ np.array([middle[0], middle[1], 0.0])
    pose.move("hips", -away[0], -away[1], -away[2])
    empty = (255, 0, 255)
    img = snapshot(m, texture, pose, turn, tilt, tm.FACE * BIG, tm.FACE * BIG, tall, 0.0, back=empty)
    m.tris = every
    return Image.fromarray(edged(img, np.any(img != np.array(empty, np.uint8), 2), tm.FACE, tm.EDGE), "RGBA")


def take(name):
    """Tutte le foto di un set: il busto e i suoi pezzi."""
    worn = gb.WHOLE["" if name == "bare" else name]
    m = gb.built(worn)
    texture = tg.lit(tm.paint(m, gb.SKY))
    top = max(1.895, m.pos[np.array([q.get("own") == "head" for q in m.parts])[m.part_of]][:, 1].max(initial=0) + .03)
    out = {"face_" + name: tm.portrait(m, texture, top - 1.195, (top + 1.195) / 2)}
    parts = list(gb.scraps(m, worn).values())
    for slot in gb.SLOTS:
        if "%s_%s" % (name, slot) in tg.PIECES:
            out["item_%s_%s" % (name, slot)] = item(m, texture, slot, np.concatenate([tris for piece, _s, _k, tris in parts if piece[0] == slot]), TURNED.get("%s_%s" % (name, slot), VIEWS[slot]))
    return out


def every(pool, names=tuple(SETS)):
    found = {}
    for made in pool.imap_unordered(take, names):
        found.update(made)
    return found


def write(found):
    for name, image in found.items():
        tw.write_texture("%s/%s.png" % (gb.ART, name), np.array(image))


def write_words():
    for name, (title, color, phrase) in SETS.items():
        worn = gb.WHOLE["" if name == "bare" else name]
        families = [worn[slot] or name for slot in gb.SLOTS]
        mine = [slot for slot, family in zip(gb.SLOTS, families) if family == name]
        pictures = {slot: "face_bare" if name == "bare" else "item_%s_%s" % (name, slot) for slot in mine}
        words = [WORDS["%s_%s" % (name, slot)] if slot in mine else ("", "") for slot in gb.SLOTS]
        lines = ['[gd_resource type="Resource" script_class="GearSetData" format=3]', "", '[ext_resource type="Script" path="res://scripts/resources/gear_set_data.gd" id="1"]',
                 '[ext_resource type="Texture2D" path="res://%s/face_%s.png" id="face"]' % (gb.ART, name)]
        lines += ['[ext_resource type="Texture2D" path="res://%s/%s.png" id="%s"]' % (gb.ART, pictures[slot], slot) for slot in mine]
        listed = lambda k: ", ".join('"%s"' % one[k] for one in words)
        lines += ["", "[resource]", 'script = ExtResource("1")', 'id = &"%s"' % name, 'title = "%s"' % title, 'phrase = "%s"' % phrase,
                  "color = Color(%.3f, %.3f, %.3f, 1)" % tuple(int(color[k:k + 2], 16) / 255 for k in (0, 2, 4)), 'face = ExtResource("face")', "of_class = %s" % str(name in OF_CLASS).lower(),
                  "families = Array[StringName]([%s])" % ", ".join('&"%s"' % f for f in families), "names = PackedStringArray(%s)" % listed(0), "phrases = PackedStringArray(%s)" % listed(1),
                  "pictures = Array[Texture2D]([%s])" % ", ".join('ExtResource("%s")' % slot if slot in mine else "null" for slot in gb.SLOTS)]
        tw.write("data/tamer/gear_sets/%s.tres" % name, ("\n".join(lines) + "\n").encode())
    gb.write_wardrobe()


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--only")
    args.add_argument("--preview")
    args.add_argument("--words", action="store_true")
    args = args.parse_args()
    if args.words:
        write_words()
        return
    tg.all_painters()
    with Pool(os.cpu_count() or 4) as pool:
        found = every(pool, tuple(args.only.split(",")) if args.only else tuple(SETS))
    if args.preview:
        sheet = Image.new("RGBA", (256 * 6, 256 * 6), (70, 74, 96, 255))
        for name, image in found.items():
            kind, who, *slot = name.split("_")
            sheet.alpha_composite(image, (256 * (gb.SLOTS.index(slot[0]) + 1 if slot else 0), 256 * list(SETS).index(who)))
        sheet.save(args.preview)
        return
    write(found)
    write_words()


if __name__ == "__main__":
    main()
