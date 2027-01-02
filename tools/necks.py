#!/usr/bin/env python3
"""Dove passa il cappio di "Al guinzaglio" (il Padrone) sul disegno di ogni mostro: scrive data/config/necks.tres.
Si cambia qui. Ogni riga: mezzo del cappio (da sinistra e dall'alto, in parti del disegno), quanto è largo (parte del lato), di quanti
gradi è inclinato (0 = in piano, più di zero = scende a destra). Chi non ha un collo lo prende nel punto più stretto, o attorno al corpo.
    python3 tools/necks.py            scrive il file
    python3 tools/necks.py --check    dice solo se manca qualcuno o se il file è vecchio
    python3 tools/necks.py --sheet <cartella>    disegna i cappi sugli sprite: vanno guardati
Un mostro o uno stadio nuovo deve avere la sua riga."""
import argparse
import glob
import math
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data", "config", "necks.tres")

NECKS = {
    "agnello": [(.50, .66, .38, -60), (.52, .72, .34, -45), (.57, .69, .30, -55)],
    "cavalluccio": [(.53, .52, .22, -10), (.45, .475, .20, -12), (.46, .43, .24, 5)],
    "cervo": [(.46, .50, .20, -22), (.33, .475, .20, -15), (.36, .475, .17, -10)],
    "clamidosauro": [(.65, .465, .28, 5), (.36, .55, .22, 15), (.34, .53, .26, 0)],
    "elefante": [(.50, .49, .24, -5), (.45, .40, .40, -25), (.49, .44, .34, -42)],
    "pescepalla": [(.715, .52, .15, 82), (.68, .53, .14, 86), (.68, .645, .12, 84)],
    "upupa": [(.47, .54, .20, -10), (.48, .56, .15, -8), (.41, .53, .15, 0)],
    "formica": [(.53, .66, .28, -70), (.60, .66, .28, -80), (.52, .60, .14, 10)],
    "cuculo": [(.44, .36, .26, 0), (.27, .42, .24, -4), (.41, .53, .20, 60)],
    "martin": [(.62, .42, .15, 4), (.49, .62, .15, 40), (.445, .36, .17, 0)],
    "istrice": [(.37, .60, .36, -70), (.36, .66, .26, -80), (.40, .60, .30, -65)],
    "lucciola": [(.42, .57, .34, -80), (.37, .63, .26, -80), (.46, .37, .20, 70)],
    "ghepardo": [(.40, .62, .30, -20), (.27, .74, .16, -60), (.27, .56, .22, -50)],
    "rana": [(.42, .72, .72, 0), (.38, .55, .34, 4), (.52, .40, .44, 10)],
    "gipeto": [(.42, .43, .22, 0), (.40, .27, .16, -10), (.31, .36, .16, 40)],
    "bruco": [(.50, .66, .44, -70), (.50, .60, .46, 0), (.36, .60, .22, 0)],
    "grillo": [(.52, .62, .34, 60), (.40, .56, .30, 50), (.36, .53, .24, 50)],
    "canocchia": [(.22, .46, .34, 0), (.49, .40, .16, 10), (.35, .44, .18, 0)],
    "casuario": [(.33, .36, .14, 0), (.24, .42, .13, 0), (.36, .55, .26, 70)],
    "diavolo": [(.40, .68, .46, 60), (.43, .72, .40, 60), (.38, .78, .34, 60)],
    "cactus": [(.48, .58, .66, 0), (.38, .68, .30, 70), (.31, .66, .22, 0)],
    "calamaro": [(.45, .64, .40, 0), (.40, .70, .36, 60), (.36, .78, .24, 60)],
    "rana_pescatrice": [(.60, .68, .30, 80), (.42, .63, .20, 70), (.52, .56, .32, 40)],
    "chitone": [(.50, .66, .46, 60), (.36, .34, .20, 30), (.38, .52, .26, 50)],
    "vespa": [(.46, .50, .24, 80), (.365, .43, .15, 75), (.385, .44, .11, 75)],
    "planaria": [(.36, .58, .32, -25), (.36, .53, .22, -10), (.455, .33, .12, 10)],
    "fregata": [(.58, .60, .30, 40), (.32, .58, .16, 70), (.44, .28, .09, 0)],
    "ragno": [(.52, .66, .26, 80), (.44, .60, .16, 70), (.44, .64, .16, 70)],
    "megattera": [(.45, .65, .42, 80), (.46, .45, .24, -40), (.27, .38, .26, -10)],
    "granchio": [(.45, .52, .60, 12), (.42, .50, .48, 12), (.42, .60, .44, 8)],
    "ratto_canguro": [(.34, .74, .26, 75), (.33, .57, .22, 65), (.24, .37, .15, -45)],
    "serpente": [(.35, .47, .24, 5), (.51, .38, .20, -5), (.65, .38, .18, 10)],
    "geco": [(.38, .60, .26, 15), (.42, .40, .22, 15), (.34, .50, .20, 40)],
    "stella_canestro": [(.46, .52, .52, 8), (.44, .63, .42, 6), (.42, .71, .36, 5)],
    "scoiattolo": [(.38, .61, .30, -18), (.36, .45, .24, 0), (.32, .67, .24, -20)],
    "axolotl": [(.52, .66, .32, 40), (.45, .70, .30, -75), (.31, .70, .20, -65)],
    "barracuda": [(.68, .55, .42, -60), (.40, .73, .24, 85), (.48, .47, .20, 45)],
    "colibri_vortice": [(.56, .575, .38, 0), (.40, .725, .17, -20), (.38, .455, .20, -10)],
    "coniglio": [(.34, .53, .42, 0), (.42, .455, .22, -40), (.43, .50, .24, -65)],
    "falena": [(.42, .76, .36, 85), (.48, .585, .36, 0), (.35, .385, .18, 0)],
    "furetto_mascherato": [(.33, .50, .27, -12), (.26, .795, .16, -60), (.28, .68, .22, -30)],
    "lemure": [(.46, .41, .27, -20), (.35, .74, .24, -60), (.47, .545, .17, 0)],
    "leone": [(.42, .65, .34, 0), (.48, .64, .34, -45), (.42, .66, .30, -45)],
    "lombrico": [(.33, .53, .44, 3), (.25, .57, .30, -75), (.47, .62, .25, -5)],
    "lumaca_felce": [(.46, .75, .28, -75), (.41, .75, .26, -75), (.38, .77, .26, -75)],
    "medusa_ciclope": [(.50, .73, .68, 0), (.47, .765, .40, 0), (.49, .60, .54, 0)],
    "pipistrello": [(.37, .60, .46, 0), (.37, .845, .24, 0), (.33, .90, .28, 0)],
    "scarabeo": [(.51, .70, .80, 0), (.42, .60, .24, -75), (.36, .58, .22, -60)],
    "scorpione": [(.56, .62, .46, 80), (.55, .61, .26, -70), (.43, .60, .26, -75)],
    "sfinge": [(.25, .70, .28, 5), (.36, .595, .28, -12), (.21, .485, .18, -8)],
    "squalo": [(.54, .71, .37, 80), (.66, .765, .25, 75), (.59, .765, .23, 75)],
    "talpa_geode": [(.38, .52, .46, -15), (.40, .60, .34, -40), (.50, .55, .34, -60)],
    "tartaruga_cyborg": [(.42, .59, .30, -65), (.35, .65, .28, -65), (.31, .69, .30, -65)],
    "tasso_occhi": [(.56, .57, .50, -40), (.46, .55, .42, -60), (.47, .29, .30, -50)],
}


def written():
    rows = []
    for name in sorted(NECKS):
        for stage, (x, y, wide, tilt) in enumerate(NECKS[name]):
            rows.append('"%s_%d": Vector4(%g, %g, %g, %g)' % (name, stage + 1, x, y, wide, tilt))
    return ('[gd_resource type="Resource" script_class="NeckMap" format=3]\n\n'
            '[ext_resource type="Script" path="res://scripts/resources/neck_map.gd" id="1"]\n\n'
            '[resource]\nscript = ExtResource("1")\nnecks = Dictionary[String, Vector4]({\n%s\n})\n' % ",\n".join(rows))


def missing():
    lines = [os.path.basename(f)[:-5] for f in glob.glob(os.path.join(ROOT, "data", "monsters", "*.tres"))]
    return sorted(n for n in lines if len(NECKS.get(n, [])) != 3)


def sheet(folder):
    from PIL import Image, ImageDraw
    cell, wide = 330, 6
    all_ = [("%s_%d" % (n, k + 1), v) for n in sorted(NECKS) for k, v in enumerate(NECKS[n])]
    os.makedirs(folder, exist_ok=True)
    for part in range(0, len(all_), 24):
        im = Image.new("RGB", (cell * wide, cell * 4), (60, 70, 60))
        d = ImageDraw.Draw(im)
        for k, (name, (u, v, w, t)) in enumerate(all_[part:part + 24]):
            x, y = k % wide * cell, k // wide * cell
            a = Image.open(os.path.join(ROOT, "art", "sprites", name + ".png")).convert("RGBA").resize((cell, cell))
            im.paste(a, (x, y), a)
            c, s = math.cos(math.radians(t)), math.sin(math.radians(t))
            pts = []
            for i in range(25):
                q = i / 24 * math.pi * 2
                ex, ey = math.cos(q) * w / 2, math.sin(q) * w * .13
                pts.append((x + cell * (u + ex * c - ey * s), y + cell * (v + ex * s + ey * c)))
            d.line(pts, fill=(255, 170, 0), width=6)
            d.text((x + 4, y + 4), name, fill=(255, 255, 0))
        im.save(os.path.join(folder, "necks_%d.png" % (part // 24)))


if __name__ == "__main__":
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("--check", action="store_true")
    args.add_argument("--sheet", metavar="DIR")
    asked = args.parse_args()
    if missing():
        sys.exit("Senza cappio: " + ", ".join(missing()))
    if asked.sheet:
        sheet(asked.sheet)
    elif asked.check:
        if open(OUT).read() != written():
            sys.exit("data/config/necks.tres è vecchio: python3 tools/necks.py")
        print("a posto: %d disegni" % (3 * len(NECKS)))
    else:
        open(OUT, "w").write(written())
        print("scritto", OUT)
