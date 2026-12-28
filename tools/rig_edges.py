"""Il bordo del disegno prima del taglio, per lombrichi e squali. La luce della luna sul contorno si legge dallo sprite del
gioco (256), i pezzi vengono dall'originale piu' grande: dove i due bordi non combaciano restavano quadratini neri spenti
tutto attorno. trim li fa combaciare; smooth toglie anche i forellini e le sbavature di un ritaglio frastagliato."""

import numpy as np
from PIL import Image

from rig_core import ROOT, SIDE, spread


def trim(src, picture):
    small = Image.open(ROOT / f"art/sprites/{picture}.png").convert("RGBA").getchannel("A")
    src[..., 3] *= np.asarray(small.resize((SIDE, SIDE), Image.BILINEAR), np.float32) >= 128
    return src


def smooth(src, ink, dark=0.2, radius=2.0, deep=15.0):
    """dark = sotto questa luce un pixel e' contorno; radius = quanto e' grossa una sbavatura; deep = quanto il contorno e'
    spesso (pixel dell'originale): li' dentro i puntini chiari diventano contorno."""
    rgb, tone = src[..., :3], np.array(ink, np.float32) / 255.0
    solid = src[..., 3] > 0.5
    closed = ~spread(~spread(solid, radius), radius)
    kept = spread(~spread(~closed, radius), radius)
    # Le scintille sono sottili: si limano solo i denti neri.
    solid = closed & (kept | (rgb.max(-1) >= dark))
    light = solid & ~((src[..., 3] > 0.5) & (rgb.max(-1) >= dark))
    band = spread(spread(~solid, deep / 2), deep / 2)
    pale = solid & band & (rgb.max(-1) >= dark) & (src[..., 3] > 0.5)
    # I puntini chiari dentro il contorno: macchie di pochi pixel, circondate dal nero.
    thick = spread(~spread(~pale, 1.5), 3.0)
    specks = pale & ~thick & spread(light, 2.0) & ~near_big(solid & (rgb.max(-1) >= dark), pale)
    rgb[light | specks] = np.where(rgb[light | specks].max(-1, keepdims=True) < dark, rgb[light | specks], tone)
    src[..., 3] = solid
    return src


def near_big(bright, pale):
    """Chi e' attaccato a una zona chiara grande: quello e' disegno, non una briciola."""
    core = ~spread(~bright, 2.5)
    return spread(core, 5.0) & pale
