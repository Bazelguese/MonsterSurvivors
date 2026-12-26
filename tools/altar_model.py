"""L'altare dei cimeli in 3D, low-poly (docs/superpowers/specs/2026-12-26-cimeli-3d-altare-design.md).

    python3 tools/altar_model.py                   sforna modello e tessuto in art/relics/
    python3 tools/altar_model.py --preview <file>  anche un foglio di foto da guardare
    python3 tools/altar_model.py --check           solo i controlli

È uguale per tutte le roccaforti: un blocco di pietra di brughiera spaccato, basso, col muschio
alla base e i due anelli intrecciati del legame incisi davanti (quelli sul cappotto del
domatore). La terra è a quota zero e il davanti è +Z; quello che sta sotto è sepolto. Attrezzi e
materiali sono quelli dei cimeli.
"""
import argparse
import hashlib
import io
import os
import sys

import numpy as np
from PIL import Image

from model_core import Model, hexes, noise, paint_model, rot, snapshot, write_glb
from relic_core import line, shade, splinter, stone
from relic_focus import rim_of

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "relics")
ATLAS = 512
DENSITY = 96.0
MAX_TRIANGLES = 600
HEIGHT = (.70, .90)      # quanto può essere alto: sotto la vita del domatore

ROCK = hexes("0a0c0e 171b1f 292f34 414a50 616c71 87918f")
MOSS = hexes("0d140c 1c2a17 33472a 516a3d")
# I due anelli: centro, raggio, quanto è largo il solco.
RINGS = (-.190, .440, .160, .138, .034)

# --- La forma --------------------------------------------------------------------------------
# Il blocco intero: (verso di fuori, distanza). Un po' più stretto in cima, gli spigoli rotti.
BLOCK = [((.02, 1, .04), .80), ((0, -1, 0), .30), ((0, .07, 1), .490), ((.02, .09, -1), .455), ((-1, .10, .04), .660), ((1, .12, -.03), .655),
         ((-1, .55, 1), 1.40), ((1, 1.2, .8), 1.86), ((1, .3, -1), 1.17), ((-1, 1.3, -1), 1.94), ((-.12, 1, 1.05), 1.245), ((.9, .1, 1), 1.02)]
# Dove si è spaccato, e quanto si sono allontanati i due pezzi.
CRACK = ((1, .42, .16), .335)


def altar(m):
    unit = lambda v: np.array(v, float) / np.linalg.norm(v)
    cut = unit(CRACK[0])
    whole = [(unit(n), d / np.linalg.norm(n)) if k > 5 else (unit(n), d) for k, (n, d) in enumerate(BLOCK)]
    last = len(whole)
    stone(m, whole + [(cut, CRACK[1])], "rock", hot=(last,))
    fallen = rot(z=-7.5, x=2.5, y=-4)
    stone(m, whole + [(-cut, -CRACK[1] - .012)], "rock", lambda p: p @ fallen.T + (.052, -.045, .012), hot=(last,))
    # La lastra davanti, consumata da chi si è fermato lì; e i pezzi caduti attorno.
    slab = [((0, 1, .03), .105), ((0, -1, 0), .12), ((.1, .3, 1), .250), ((0, .2, -1), .30), ((-1, .3, .2), .43), ((1, .3, .1), .40), ((1, .3, 1), .47), ((-1, .3, .9), .50)]
    stone(m, [(unit(n), d) for n, d in slab], "rock", lambda p: p @ rot(y=5, z=1.5).T + (-.09, .0, .60))
    for k, (x, z, size, turn) in enumerate(((.66, .46, .150, 20), (.83, -.06, .110, 70), (-.76, .30, .125, 140), (-.62, -.50, .140, 200), (.38, .80, .070, 260), (-.80, .56, .060, 10))):
        stone(m, splinter(np.array([size, size * .72, size * .86]), 91 + k, 9), "rock", lambda p, x=x, z=z, size=size, turn=turn: p @ rot(y=turn, z=12).T + (x, size * .30, z))


# --- Il tessuto ------------------------------------------------------------------------------
def moss(t, out):
    """Alla base, nelle fessure e dove l'acqua si ferma: sale a chiazze."""
    p = t["p"]
    up = -.02 + .34 * noise(p * (4.2, 1.6, 4.2), 821) + .10 * noise(p * 19, 822)
    flat = np.clip(t["n"][:, 1], 0, 1)
    thick = np.clip((up - p[:, 1]) / .14, 0, 1) + flat * np.clip(noise(p * 5.5, 823) - .62, 0, 1) * 2.4 * (p[:, 1] < .5)
    grain = noise(p * 48, 824)
    return np.where((thick > .30 + .55 * grain)[:, None], shade(t, MOSS, .10 + t["lit"] * .72 + (grain - .5) * .55), out)


def rock(t, extra=0.0):
    p = t["p"]
    e = rim_of(t)
    own_tone = noise(t["n"][:1] * 7 + 5, 811)[0]
    v = .06 + extra + t["lit"] * .58 + (own_tone - .5) * .16 + (noise(p * 7, 812) - .5) * .36 + (noise(p * 31, 813) - .5) * .26
    # I licheni chiari, le crepe, gli spigoli consumati.
    lichen = noise(p * 9, 814) * .7 + noise(p * 37, 815) * .3
    v = np.where(lichen > .69, v + .17, v)
    v = np.where((e < .017) & (noise(p * 9, 816) > .34), v + .30, v)
    out = shade(t, ROCK, v)
    crack = (np.abs(noise(p * 4.6, 817) - .5) < .011) & (noise(p * 3, 818) > .42)
    return line(ROCK[0], out, crack, .85)


def paint_rock(t):
    out = rock(t)
    p = t["p"]
    # Il legame, inciso davanti: il solco scuro, e il labbro di sotto che prende luce.
    middle, high, apart, radius, wide = RINGS
    front = (t["n"][:, 2] > .8) & (p[:, 2] > .30) & (p[:, 2] < .52) & (t["part"]["h"] > .3)
    dx, dy = p[:, 0] - middle, p[:, 1] - high
    for lift, color, k in ((-.013, ROCK[4], .75), (0, ROCK[0], .95)):
        for side in (-1, 1):
            r = np.hypot(dx - side * apart * .5, dy - lift)
            # Uno passa sopra l'altro: dove finisce sotto, il solco si interrompe.
            other = np.abs(np.hypot(dx + side * apart * .5, dy - lift) - radius)
            under = (other < wide * .95) & (dy * side > 0)
            out = line(color, out, front & (np.abs(r - radius) < wide * .5) & ~under, k)
    return moss(t, out)


def paint_broken(t):
    """Dentro la spaccatura: pietra viva, più chiara e senza licheni."""
    p = t["p"]
    v = .16 + t["lit"] * .55 + (noise(p * 12, 831) - .5) * .5 + (noise(p * 40, 832) - .5) * .3
    return moss(t, shade(t, ROCK, v))


# --- Controlli e file ------------------------------------------------------------------------
def build():
    m = Model([("root", None, (0, 0, 0))], DENSITY, ATLAS)
    altar(m)
    m.finish()
    return m


def checks(m):
    bad = []
    say = lambda ok, text: (print(("[ok] " if ok else "[NO] ") + text), None if ok else bad.append(text))
    say(len(m.tris) <= MAX_TRIANGLES, "triangoli: %d (al massimo %d)" % (len(m.tris), MAX_TRIANGLES))
    p = m.pos[m.tris]
    say(np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1).min() > 1e-8, "nessun triangolo vuoto")
    say(m.uv.min() >= 0 and m.uv.max() <= 1, "tessuto dentro il foglio (usate %d righe su %d)" % (m.used, m.atlas))
    say(HEIGHT[0] <= m.pos[:, 1].max() <= HEIGHT[1], "alto %.2f" % m.pos[:, 1].max())
    say(m.pos[:, 1].min() < -.2, "sepolto fino a %.2f: su un pendio non resta sospeso" % m.pos[:, 1].min())
    say(np.hypot(m.pos[:, 0], m.pos[:, 2]).max() < 1.10, "largo %.2f dal centro" % np.hypot(m.pos[:, 0], m.pos[:, 2]).max())
    return not bad


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--preview")
    args.add_argument("--check", action="store_true")
    args = args.parse_args()
    m = build()
    if not checks(m):
        sys.exit("Un controllo non passa: l'altare non è stato scritto.")
    if args.check:
        return
    texture = paint_model(m, {"rock": paint_rock, "hot": paint_broken}, [])
    if args.preview:
        whole = m.pos.copy()
        m.pos[:, 1] = np.maximum(m.pos[:, 1], 0)      # il terreno, solo per le foto
        shots = [snapshot(m, texture, {}, turn, tilt, 480, 420, 2.2, .3) for turn, tilt in ((0, 10), (35, 42), (-35, 42), (90, 30), (180, 42), (0, 60))]
        Image.fromarray(np.concatenate([np.concatenate(shots[:3], 1), np.concatenate(shots[3:], 1)], 0)).save(args.preview)
        m.pos = whole
    data = io.BytesIO()
    Image.fromarray(texture).save(data, "PNG")
    with open(os.path.join(OUT, "altar_cloth.png"), "wb") as f:
        f.write(data.getvalue())
    path = os.path.join(OUT, "altar.glb")
    write_glb(path, m, data.getvalue(), {}, 1, "Altar")
    print("Scritto art/relics/altar, impronta %s" % hashlib.sha256(open(path, "rb").read()).hexdigest()[:12])


if __name__ == "__main__":
    main()
