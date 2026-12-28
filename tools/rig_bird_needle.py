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


def circle(s, start, end, turns):
    """Quanto dura, quanto e' acceso (con partenza e arrivo morbidi) e a che angolo e' un giro in tondo fra start ed end."""
    at = np.arange(int(round(s * RATE)) + 1) / RATE
    on = np.clip((at - start) / 0.12, 0, 1) * np.clip((end + 0.06 - at) / 0.1, 0, 1)
    return s, on * on * (3 - 2 * on), TAU * turns * np.clip((at - start) / (end - start), 0, 1)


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
    # Colpito: si piega in due attorno al colpo, i nastri gli volano davanti e poi lo sbilanciano.
    made["colpito"] = plain(do(0.7, (), ".07:-17 .24:-11 .48:1 .6:0", ".07:17 .22:-4 .4:4 .56:0", ".07:-32 .22:18 .37:-10 .52:4 .62:0", flap=[(0, 1), (0.06, 0.2), (0.2, 0.3), (0.34, 1.7), (0.7, 1)], lift=".07:46 .2:-28 .36:16 .55:0", rate=[(0, 1), (0.3, 1.5), (0.7, 1)],
                               head=".06:26 .2:-17 .35:10 .5:-4 .62:0", tail=".09:-6 .26:24 .44:-8 .6:0", legs=".09:36 .26:-24 .45:8 .6:0", lid=".04:1 .34:1 .45:0", crest=".08:24 .24:-14 .42:6 .6:0"))
    ribbons(made["colpito"], [(0, 0), (0.1, -11), (0.26, 38), (0.44, -12), (0.58, 0), (0.7, 0)], 1.0, 0.8, 0.02)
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
    # Trionfa: due salti, e al secondo i nastri fanno la spirale.
    made["trionfa"] = plain(do(TRIUMPH, (), ".21:4 .36:-3 .53:0 .66:-4 .8:4 .97:0", ".09:-6 .21:5 .34:4 .53:-5 .64:9 .76:8 .97:-5", ".09:7 .21:-20 .36:10 .53:8 .66:-26 .8:-18 .97:8", flap=[(0, 1), (0.09, 0.4), (0.21, 1.3), (0.97, 1.3), (TRIUMPH, 1)], lift=".09:-26 .21:38 .36:12 .53:-20 .66:42 .8:34 .97:-12", rate=1.35,
                               head=".09:11 .21:-18 .36:-4 .53:11 .66:-22 .8:-20 .97:7", tail=".09:12 .21:-4 .53:12 .66:-4 .97:6", legs=".09:14 .21:-26 .53:14 .66:-28 .97:10", lid=".12:.4 .18:1 .36:1 .46:0 .6:1 .82:1 .92:0", crest=".09:-12 .21:22 .53:-10 .66:22 .97:-6"))
    swirl(ribbons(made["trionfa"], [(0, 0), (0.1, -16), (0.27, 38), (0.5, -10), (TRIUMPH, 0)], 1.0, 0.8, 0.02), 34.0, 2.6, 0.5, 1.1)
    # Fermo: sta immobile a mezz'aria, poi in un guizzo e' un palmo piu' in la'. Come i colibri' veri.
    made["fermo"] = plain(do(2.4, (), ".48:0 .7:-13 1.04:-13 1.27:9 1.62:9 1.84:0", ".4:1 .7:5 1.0:3 1.27:-4 1.6:-3 1.86:1", ".56:-7 .74:4 .9:0 1.13:9 1.33:-4 1.5:0 1.71:-6 1.9:3 2.05:0", flap=[(0, 1), (0.5, 1), (0.58, 1.12), (0.75, 1), (2.4, 1)],
                             head=".56:4 .76:-5 .98:-5 1.14:-5 1.34:6 1.58:6 1.8:0", tail=".6:10 .8:-5 1.2:-10 1.4:5 1.78:7 2.0:0", legs=".6:-10 .8:3 1.2:12 1.4:-3 1.78:-7 2.0:0", lid=".3:0 .36:1 .4:1 .47:0 1.5:0 1.56:1 1.6:1 1.67:0", crest=".6:-8 .75:4 1.2:9 1.4:-3", loop=True))
    # Chiama: ricama nell'aria. Gira in tondo col becco avanti, i nastri disegnano il cerchio, e il punto finale e' in alto.
    s, on, turn = circle(1.3, 0.2, 0.8, 1.75)
    made["chiama"] = do(s, (0.28, 0.86, 1.1), [".1:-5 .22:0 .86:-3 1.08:0", 17.0 * on * np.sin(turn)], [".1:-6 .24:7 .78:9 .87:20 1.06:-3 1.2:0", -12.0 * on * np.cos(turn)], [".1:8 .24:4 .76:0 .87:-31 .96:-27 1.1:5 1.22:0", 21.0 * on * np.sin(turn + 0.9)],
                        flap=[(0, 1), (0.28, 1.2), (0.84, 1.2), (0.9, 0.5), (1.1, 1), (1.3, 1)], lift=".1:-20 .28:12 .76:6 .87:40 .97:34 1.12:-6 1.22:0", rate=[(0, 1), (0.3, 1.3), (0.86, 1.3), (1.3, 1)], head=[".1:10 .24:-4 .76:0 .87:-22 .97:-18 1.1:4 1.2:0", 7.0 * on * np.sin(turn - 0.6)],
                        tail=".3:10 .8:10 .88:-8 1.1:0", legs=".1:10 .3:-14 .8:-14 .88:-24 1.1:4 1.2:0", lid=".1:.4 .22:0 .82:0 .87:.9 .96:.9 1.04:0", crest=".1:-10 .3:8 .8:4 .88:22 1.1:-4 1.2:0")
    swirl(ribbons(made["chiama"], [(0, 0), (0.1, -12), (0.3, 16), (0.76, 14), (0.9, 40), (1.12, -4), (1.3, 0)], 1.0, 0.7, 0.03), 26.0, 2.6, 0.2, 0.95)
    # Per gli altri: la danza dei colibri'. Sale dietro di loro, si lascia cadere ad arco, risale dall'altra parte e torna.
    made["festa"] = do(1.5, (0.2, 0.55), ".2:-27 .36:-2 .54:27 .6:27 .78:3 .95:-20 1.0:-20 1.17:-2 1.3:7 1.42:0", ".2:17 .36:-15 .54:20 .6:20 .78:-9 .95:13 1.0:13 1.17:-5 1.3:3 1.42:0", ".1:-17 .2:-4 .3:36 .4:2 .52:-34 .62:-26 .76:-6 .92:24 1.02:18 1.17:4 1.3:-8 1.42:0",
                       flap=[(0, 1), (0.18, 1.2), (0.26, 0.3), (0.38, 0.4), (0.52, 1.3), (0.66, 0.6), (0.9, 1.2), (1.5, 1)], lift=".18:16 .28:-34 .4:-20 .54:42 .64:30 .78:-14 .96:28 1.16:-10 1.3:6", rate=[(0, 1), (0.5, 1.4), (1.1, 1.3), (1.5, 1)], head=".2:10 .32:-18 .42:0 .56:-20 .7:6 .94:-12 1.16:5 1.3:0",
                       tail=".2:-10 .34:16 .56:-14 .78:12 .98:-8 1.2:4 1.35:0", legs=".2:-20 .34:26 .56:-28 .78:16 .98:-16 1.2:8 1.35:0", lid=".46:0 .54:1 .64:1 .72:0 .9:0 .96:.8 1.02:.8 1.1:0", crest=".2:-10 .34:-22 .56:22 .8:-6 .98:14 1.2:0")
    swirl(ribbons(made["festa"], [(0, 0), (0.2, -14), (0.38, 34), (0.6, -26), (0.8, 26), (1.0, -14), (1.2, 10), (1.5, 0)], 1.0, 0.8, 0.03), 18.0, 2.0, 0.4, 1.4)
    # Balza: punta il becco dove vuole andare, ci si scaglia, e frena sedendosi sulla coda.
    made["balza"] = do(0.7, (0.42,), "0:-7 .1:9 .24:8 .42:-7 .56:2", "0:4 .12:6 .26:9 .42:-9 .54:4", "0:-15 .1:31 .24:26 .33:4 .42:-33 .54:9 .62:0", flap=[(0, 0.5), (0.08, 0.25), (0.26, 0.35), (0.36, 1.6), (0.7, 1)], lift="0:30 .1:-36 .26:-26 .38:42 .5:16 .62:0", rate=1.35, head="0:12 .1:-27 .24:-22 .42:21 .54:-6", thrust="0:-3 .1:6 .24:5 .42:-4 .56:0",
                       tail=".1:-4 .28:4 .42:-14 .58:4", legs=".12:40 .28:36 .42:-34 .56:6", lid=".08:.35 .26:.35 .38:0", crest=".1:-24 .28:-18 .44:20 .58:0")
    ribbons(made["balza"], [(0, 16), (0.12, -4), (0.3, 2), (0.45, 52), (0.6, 8), (0.7, 0)], 1.0, 0.7, 0.018)
    # Ha paura: il becco stretto al petto, i nastri tirati sopra la testa come un ombrello; ogni tanto sbircia.
    n = int(round(1.6 * RATE)) + 1
    beat = np.arange(n) / RATE
    quake = lambda much, shift=0.0: much * np.sin(TAU * (beat * 8.125 + shift))
    made["teme"] = plain(do(1.6, (), [-11.0, quake(1.0)], "0:-9 .5:-9 .72:-4 1.05:-4 1.3:-9", ["0:-15 .5:-15 .72:-9 1.05:-9 1.3:-15", quake(0.8, 0.2)], flap=0.22, lift="0:-38 .5:-38 .72:-26 1.05:-26 1.3:-38", rate=1.0, head=["0:30 .48:30 .74:12 .88:14 1.05:12 1.32:30", quake(1.3, 0.4)], thrust=-6.0, tail=12.0, legs=[-34.0, quake(3.0, 0.5)],
                            lid="0:.75 .5:.75 .62:0 1.12:0 1.24:.75", crest=["0:-22 .5:-22 .72:18 1.05:18 1.3:-22", quake(2.0)], loop=True))
    ribbons(made["teme"], np.full(n, 22.0) + quake(1.2, 0.3), 1.0, 0.95)
    # Esulta: due stoccate al cielo.
    made["esulta"] = plain(do(JOY, (), ".1:-6 .18:3 .27:-3 .36:4 .52:0", ".1:-8 .18:13 .27:3 .36:16 .52:-3", ".1:12 .18:-44 .27:-22 .36:-47 .44:-38 .56:6", flap=[(0, 1), (0.1, 0.4), (0.2, 1.2), (JOY, 1)], lift=".1:34 .18:-34 .27:16 .36:-36 .5:12", rate=1.35, head=".1:12 .18:-7 .27:5 .36:-8 .56:3", thrust=".1:-5 .18:6 .27:-3 .36:7 .5:0", tail=".1:-6 .2:14 .5:-4",
                              legs=".1:-14 .19:30 .27:12 .37:32 .54:-6", lid=".08:.4 .16:.35 .44:.35 .52:0", crest=".1:14 .18:-20 .27:6 .37:-22 .54:6"))
    ribbons(made["esulta"], [(0, 0), (0.1, 20), (0.2, -26), (0.29, 16), (0.39, -30), (0.55, 12), (JOY, 0)], 1.0, 0.8, 0.02)
    # Sussulta: schizza indietro e subito e' in guardia, il becco puntato.
    made["sussulta"] = plain(do(FLINCH, (), ".09:-21 .22:-17 .4:-9", ".09:12 .2:-7 .36:-6", ".08:-22 .2:19 .4:16", flap=[(0, 1), (0.07, 0.2), (0.2, 1.2), (FLINCH, 1)], lift=".08:46 .2:-10 .4:-4", rate=1.5, head=".08:20 .2:-20 .4:-17", thrust=".08:-6 .2:4 .4:3", tail=".1:-8 .24:18 .42:8", legs=".08:34 .22:-24 .42:-12", lid=".04:.9 .1:.9 .16:.3 .42:.3 .52:0", crest=".08:24 .22:-14 .42:-8"))
    ribbons(made["sussulta"], [(0, 0), (0.1, -6), (0.24, 40), (0.42, 20), (FLINCH, 0)], 1.0, 1.0, 0.012)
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
