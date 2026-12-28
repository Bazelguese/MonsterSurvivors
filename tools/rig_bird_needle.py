"""I gesti di Spillino: impara a pungere. Il becco e' lungo quanto lui e pesa: quando e' stanco lo tira giu', quando cede
ci si pianta. I due nastri di coda dicono il resto: frustano, si aprono a lira, fanno la spirale."""

import numpy as np

from rig_bird import act, late
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import RATE, keys

TAU = 2 * np.pi


def ribbons(clip, how, first=1.0, second=1.0, lag=0.05):
    """In piu', i due nastri: how in gradi (+ = si arricciano in su), un osso dopo l'altro; first e second = quanto vale per ognuno."""
    t = clip["tracks"]
    whole = keys(clip["seconds"], how) if isinstance(how, list) else how
    for name, share in (("ra", first), ("rb", second)):
        for i in range(1, 6):
            t[f"{name}{i}.giro"] = t[f"{name}{i}.giro"] + share * late(whole, lag * (i - 1)) * (0.5 if i == 1 else 0.22 + 0.04 * i)
    return clip


def swirl(clip, much, times, start, end):
    """I nastri fanno la spirale: un'onda che corre dalla radice alla punta."""
    t = clip["tracks"]
    at = np.arange(len(t["body.x"])) / RATE
    on = np.clip((at - start) / 0.15, 0, 1) * np.clip((end - at) / 0.2, 0, 1)
    for name, shift in (("ra", 0.0), ("rb", 0.5)):
        for i in range(1, 6):
            t[f"{name}{i}.giro"] = t[f"{name}{i}.giro"] + on * (0.45 + 0.14 * i) * much * np.sin(TAU * (at * times - 0.14 * i - shift))
    return clip


def plain(clip):
    del clip["beats"]
    return clip


def own(b):
    do = lambda *a, **how: act(b, *a, **how)
    made = {}
    # Tre punture dritte, il corpo steso dietro al becco; i nastri frustano a ogni colpo.
    made["stoccata"] = do(1.15, (0.34, 0.46, 0.76, 1.05), ".28:-24 .36:-27 .46:32 .54:10 .6:30 .67:10 .73:30 .92:2 1.06:0", ".28:10 .36:10 .46:-4 .54:1 .6:-3 .67:2 .73:-3 .92:6 1.06:0", ".28:-19 .36:-21 .46:20 .54:11 .6:20 .67:11 .73:19 .95:-6 1.08:0",
                          flap=[(0, 1), (0.28, 0.6), (0.36, 0.3), (0.46, 0.35), (0.8, 1.2), (1.15, 1)], lift=".3:32 .36:34 .45:-34 .54:-8 .6:-26 .67:-6 .73:-24 .95:10 1.08:0", rate=[(0, 1), (0.4, 1.4), (1.15, 1)],
                          head=".3:15 .37:10 .46:-22 .54:-6 .6:-22 .67:-6 .73:-21 .95:4 1.08:0", thrust=".3:-4 .46:6 .54:-2 .6:6 .67:-2 .73:6 1.0:0", tail=".3:22 .48:-14 .75:-8 1.0:6", legs=".3:-14 .46:42 .75:34 1.05:0", lid=".2:.35 .76:.35 .95:0", crest=".3:12 .46:-22 .75:-8 1.0:0")
    ribbons(made["stoccata"], [(0, 0), (0.3, 34), (0.46, -30), (0.54, 14), (0.61, -26), (0.68, 12), (0.75, -24), (0.95, 12), (1.15, 0)], 1.0, 0.7, 0.025)
    # Si impenna coi nastri alti dietro, poi li frusta avanti insieme alle ali: il vento parte da tutto lui.
    made["raffica"] = do(1.15, (0.24, 0.34, 0.5, 0.95), ".22:-12 .35:12 .5:-2 .68:1 .95:0", ".22:12 .35:11 .5:12 .7:4 .95:-1 1.08:0", ".22:-26 .35:17 .48:-12 .64:4 .8:-3 .95:0", flap=[(0, 1), (0.16, 0.2), (0.35, 0.2), (0.46, 1.5), (0.72, 1.5), (0.95, 1), (1.15, 1)], rate=[(0, 1), (0.4, 1.3), (0.75, 1.3), (1.15, 1)],
                         lift=".2:42 .25:44 .35:-44 .5:12 .64:0", head=".22:14 .35:-14 .5:6 .66:-3 .85:0", thrust=".22:-4 .35:6 .62:0", tail=".22:34 .4:-12 .6:6 .8:0", legs=".22:18 .36:-30 .6:-10 .85:0", lid=".16:.6 .26:.5 .34:0 .8:0 .86:1 .9:1 .98:0", crest=".22:-14 .36:20 .7:8 .95:0")
    ribbons(made["raffica"], [(0, 0), (0.22, 46), (0.38, -30), (0.52, 20), (0.66, -10), (0.85, 4), (1.15, 0)], 1.0, 1.0, 0.03)
    # Due punti di cucito: il becco va giu', risale, va giu' di nuovo.
    made["posa"] = do(1.15, (0.24, 0.34, 0.5, 0.95), ".2:-6 .34:8 .42:3 .52:9 .64:7 .92:0", ".2:12 .34:-6 .42:7 .52:-7 .64:-5 .84:8 1.0:0", ".2:-12 .34:21 .42:8 .52:23 .64:20 .84:-6 1.0:0", flap=[(0, 1), (0.36, 1.25), (0.7, 1.25), (1.15, 1)], lift=".2:14 .34:34 .42:8 .52:36 .64:28 .85:-6 1.0:0", rate=[(0, 1), (0.36, 1.25), (1.15, 1)],
                      head=".2:-10 .34:13 .42:-4 .52:14 .58:10 .64:14 .84:-5 1.0:0", tail=".2:-10 .36:20 .44:6 .54:20 .66:14 .9:-4 1.05:0", legs=".2:10 .36:-22 .64:-20 .9:0", lid=".28:0 .36:.45 .62:.45 .76:0", crest=".36:10 .66:8 .95:0")
    # Il becco al cielo, i nastri aperti a lira.
    made["chiama"] = do(1.3, (0.28, 0.86, 1.1), ".12:3 .28:-7 .86:-6 1.1:0", ".12:-8 .28:15 .57:11 .86:15 1.06:-3 1.2:0", ".12:9 .28:-25 .57:-20 .86:-25 1.08:4 1.2:0", flap=[(0, 1), (0.2, 0.6), (0.3, 0.5), (0.86, 0.5), (1.1, 1), (1.3, 1)], lift=".12:-24 .29:38 .57:30 .86:36 1.06:-8 1.2:0", rate=[(0, 1), (0.3, 1.5), (0.86, 1.5), (1.3, 1)],
                        head=".12:14 .28:-20 .42:-11 .55:-20 .7:-11 .86:-20 1.08:4 1.2:0", tail=".12:-8 .32:14 .86:12 1.1:-4 1.22:0", legs=".12:14 .3:-16 .86:-12 1.1:0", lid=".12:.5 .24:0 .34:0 .4:1 .82:1 .92:0", crest=".12:-12 .3:20 .86:16 1.1:-5 1.2:0")
    lyre = [(0, 0), (0.12, -14), (0.34, 1), (0.58, 0.82), (0.84, 1), (1.1, -0.12), (1.3, 0)]
    ribbons(made["chiama"], [(at, 46 * v if v <= 1 and v >= -1 else v) for at, v in lyre], 1.0, -0.75, 0.03)
    # Per gli altri: si raccoglie, poi sale coi nastri che girano a spirale.
    made["festa"] = do(1.5, (0.2, 0.55), ".55:-3 .72:4 .9:-5 1.08:4 1.3:0", ".2:-8 .55:-9 .7:17 .88:9 1.02:15 1.25:0", ".2:9 .55:10 .7:-17 .88:9 1.04:-12 1.25:2 1.4:0", flap=[(0, 1), (0.2, 0.35), (0.52, 0.35), (0.72, 0.9), (1.0, 1.3), (1.5, 1)], lift=".2:-30 .55:-34 .69:40 .86:10 1.02:32 1.25:0", rate=[(0, 1), (0.7, 1.5), (1.1, 1.4), (1.5, 1)],
                       head=".2:15 .55:17 .7:-18 .88:4 1.04:-14 1.25:0", tail=".2:16 .55:18 .75:-8 1.0:4 1.2:0", legs=".2:14 .55:16 .72:-24 .9:6 1.05:-14 1.3:0", lid=".14:1 .57:1 .66:0", crest=".2:-14 .55:-14 .72:22 1.0:14 1.3:0")
    swirl(made["festa"], 30.0, 2.4, 0.5, 1.45)
    # Colpito: si piega in due attorno al colpo, i nastri gli volano davanti e poi lo sbilanciano.
    made["colpito"] = plain(do(0.7, (), ".07:-17 .24:-11 .48:1 .6:0", ".07:17 .22:-4 .4:4 .56:0", ".07:-32 .22:18 .37:-10 .52:4 .62:0", flap=[(0, 1), (0.06, 0.2), (0.2, 0.3), (0.34, 1.7), (0.7, 1)], lift=".07:46 .2:-28 .36:16 .55:0", rate=[(0, 1), (0.3, 1.5), (0.7, 1)],
                               head=".06:26 .2:-17 .35:10 .5:-4 .62:0", tail=".09:-6 .26:24 .44:-8 .6:0", legs=".09:36 .26:-24 .45:8 .6:0", lid=".04:1 .34:1 .45:0", crest=".08:24 .24:-14 .42:6 .6:0"))
    ribbons(made["colpito"], [(0, 0), (0.1, -18), (0.26, 38), (0.44, -12), (0.58, 0), (0.7, 0)], 1.0, 0.8, 0.02)
    # Schiva: i colibri' volano anche all'indietro. Un guizzo a zig zag, il becco sempre puntato.
    made["schiva"] = do(0.55, (0.13, 0.36), ".04:3 .13:-20 .22:-15 .32:-3 .45:0", ".04:-5 .13:3 .22:17 .33:2 .45:0", ".04:7 .13:-26 .22:-8 .33:8 .46:0", flap=[(0, 1), (0.05, 0.5), (0.14, 1.6), (0.55, 1)], lift=".04:28 .13:-34 .22:26 .34:-6 .48:0", rate=[(0, 1), (0.15, 1.7), (0.55, 1)],
                        head=".04:-6 .13:22 .22:6 .34:-8 .48:0", tail=".05:-6 .15:20 .3:-14 .48:0", legs=".13:34 .3:-12 .5:0", lid=".06:.45 .24:.3 .36:0", crest=".13:-14 .32:8 .5:0")
    ribbons(made["schiva"], [(0, 0), (0.05, -10), (0.15, 40), (0.27, -30), (0.4, 8), (0.55, 0)], 1.0, 0.6, 0.02)
    made["cade"] = fallen(b, do(1.0, (0.35,), ".08:-9 .22:-3 .36:6 .5:2 1.0:2", ".09:9 .22:6 .36:-6 .46:-5 .58:-20 .68:-18 .76:-20 1.0:-20", ".09:-22 .24:14 .36:28 .46:25 .58:11 .68:15 .76:12 1.0:12", flap=[(0, 1), (0.1, 1.4), (0.3, 0.3), (0.4, 0), (1.0, 0)], lift=".12:40 .32:46 .44:-30 .54:-62 .64:-50 .72:-54 1.0:-54", rate=[(0, 1), (0.12, 1.4), (0.4, 0.5), (1.0, 0.5)],
                                head=".09:18 .24:2 .36:-1 .44:-2 .58:17 .68:10 .76:13 1.0:13", tail=0.0, legs=".12:24 .34:-14 .5:66 1.0:66", lid=".05:1 .16:.5 .33:.5 .4:1 1.0:1", crest=".1:18 .36:-20 .5:12 .62:-14 1.0:-12"))
    # Stanco: il becco e' troppo pesante e lo tira giu'; si riprende a strappi.
    made["stanco"] = plain(do(2.4, (), "0:0 .8:3 1.15:-2 1.7:0 2.0:3", "0:-7 .4:-5 .9:-14 1.18:-5 1.6:-4 2.05:-13 2.22:-9", "0:7 .4:6 .9:17 1.18:0 1.6:7 2.05:15 2.24:4", flap=[(0, 0.95), (0.85, 0.5), (1.1, 1.4), (1.6, 0.9), (2.05, 0.5), (2.2, 1.3), (2.4, 0.95)], lift="0:-10 .9:-22 1.1:8 1.6:-12 2.05:-20 2.24:4", rate=0.8,
                              head="0:14 .4:15 .9:22 1.05:20 1.2:5 1.6:15 2.05:22 2.24:9", tail="0:-14 .9:-20 1.2:-8 2.05:-20", legs="0:-8 .9:-14 1.15:10 1.6:-8 2.05:-14", lid="0:.5 .8:.5 .94:1 1.08:1 1.2:.4 1.9:.55 2.08:.9 2.2:.5", crest=-15.0, loop=True))
    ribbons(made["stanco"], np.full(int(2.4 * RATE) + 1, -26.0), 1.0, 0.35)
    # Esulta: un saltello coi nastri che si alzano. Trionfa: due, e al secondo la spirale.
    made["esulta"] = plain(do(JOY, (), ".2:3 .4:-2 .55:0", ".09:-6 .2:5 .32:4 .5:-5", ".09:7 .2:-22 .34:-4 .5:7", flap=[(0, 1), (0.09, 0.4), (0.2, 1.3), (0.5, 1.3), (JOY, 1)], lift=".09:-28 .2:40 .34:18 .5:-14", rate=1.35, head=".09:12 .2:-22 .34:-14 .5:8", tail=".09:14 .2:-4 .36:10 .52:4", legs=".09:14 .2:-26 .5:8", lid=".1:.4 .17:1 .38:1 .46:0", crest=".09:-12 .2:22 .5:-6"))
    ribbons(made["esulta"], [(0, 0), (0.1, -16), (0.26, 44), (0.44, 10), (0.56, -8), (JOY, 0)], 1.0, 0.8, 0.02)
    made["trionfa"] = plain(do(TRIUMPH, (), ".21:4 .36:-3 .53:0 .66:-4 .8:4 .97:0", ".09:-6 .21:5 .34:4 .53:-5 .64:9 .76:8 .97:-5", ".09:7 .21:-20 .36:10 .53:8 .66:-26 .8:-18 .97:8", flap=[(0, 1), (0.09, 0.4), (0.21, 1.3), (0.97, 1.3), (TRIUMPH, 1)], lift=".09:-26 .21:38 .36:12 .53:-20 .66:42 .8:34 .97:-12", rate=1.35,
                               head=".09:11 .21:-18 .36:-4 .53:11 .66:-22 .8:-20 .97:7", tail=".09:12 .21:-4 .53:12 .66:-4 .97:6", legs=".09:14 .21:-26 .53:14 .66:-28 .97:10", lid=".12:.4 .18:1 .36:1 .46:0 .6:1 .82:1 .92:0", crest=".09:-12 .21:22 .53:-10 .66:22 .97:-6"))
    swirl(ribbons(made["trionfa"], [(0, 0), (0.1, -16), (0.27, 38), (0.5, -10), (TRIUMPH, 0)], 1.0, 0.8, 0.02), 34.0, 2.6, 0.5, 1.1)
    made["sussulta"] = plain(do(FLINCH, (), ".08:-13 .3:-7", ".08:8 .22:-3 .4:-1", ".08:-22 .24:-8 .38:-10", flap=[(0, 1), (0.07, 0.2), (0.24, 0.8), (FLINCH, 1)], lift=".08:46 .3:26", rate=1.5, head=".08:22 .3:10", thrust=".08:-5 .3:-3", tail=".1:16 .3:6", legs=".08:30 .3:14", lid=".05:.9 .12:.9 .19:0", crest=".08:24 .3:14"))
    ribbons(made["sussulta"], [(0, 0), (0.1, 44), (0.3, 26), (FLINCH, 0)], 1.0, 1.0, 0.012)
    return made


# I nastri stesi per terra: dove punta ogni osso (gradi, 0 = dritto indietro, + = in su).
FLAT = {"ra": (10, 2, 4, 12, 30), "rb": (-2, -3, 0, 8, 26)}


def fallen(b, clip):
    """A terra e' fermo del tutto. I nastri si stendono dietro di lui, l'ala lontana gli cade lungo il fianco."""
    from rig_spillino import RIBBON1, RIBBON2
    t = clip["tracks"]
    n = len(t["body.x"])
    at = np.arange(n) / RATE
    lean = t["body.giro"][-1]
    for name, line in (("ra", RIBBON1), ("rb", RIBBON2)):
        before = lean
        for i in range(5):
            (x0, y0), (x1, y1) = line[i], line[i + 1]
            drawn = np.degrees(np.arctan2(y0 - y1, x1 - x0))
            turn = (FLAT[name][i] - drawn - before + 180) % 360 - 180
            before += turn
            still = np.clip((at - 0.4 - 0.04 * i) / 0.22, 0, 1)
            still = still * still * (3 - 2 * still)
            t[f"{name}{i + 1}.giro"] = t[f"{name}{i + 1}.giro"] * (1 - still) + turn * still
    still = np.clip((at - 0.5) / 0.2, 0, 1)
    for name, rest in (("leg1.giro", 66.0), ("leg2.giro", 58.0), ("crest.giro", -9.0)):
        t[name] = t[name] * (1 - still) + rest * still
    drop = np.clip((at - 0.4) / 0.2, 0, 1)
    for name, rest in (("fara.giro", -76.0), ("farb.giro", -30.0)):
        t[name] = t[name] * (1 - drop) + rest * drop
    return clip
