"""I frutti che dicono quanti sono e come sono fatti i colpi (pagine 1 e 2 del pannello)."""
import types

from attack_fruit_core import *


def doppianana(m):
    # Due banane gemelle: stesso picciolo, una è lo specchio dell'altra.
    way = curve([(.030, .36, 0), (.085, .23, 0), (.235, .06, 0), (.330, -.15, 0), (.325, -.33, 0), (.245, -.47, 0)], 10)
    for side in (1, -1):
        put(m, "peel", pipe(way * (side, 1, 1), np.array([.030, .040, .074, .096, .104, .102, .092, .072, .044, .024]), 6, 30), "banana", hard=True, mottle=.16, tone=.02)
        end = way[-1] * (side, 1, 1)
        spike(m, end, end - way[-2] * (side, 1, 1), .045, .026, "husk", 5)
    put(m, "crown", capped(lathe([(.50, .052), (.44, .050), (.37, .066), (.30, .072)], 6)), "husk", hard=True)


def pompelmotore(m):
    # Mezzo pompelmo: gli spicchi sono le pale di una turbina, e dalla buccia escono i tubi di scarico.
    back = rot(x=90)       # la forma al tornio guarda in alto: la si gira verso +Z
    shell = lathe([(.10, .40), (.0, .405), (-.13, .36), (-.25, .24), (-.31, .10), (-.32, 0)], 14)
    put(m, "shell", shell @ back.T, "pompelmo", mottle=.22, dots=30)
    put(m, "rim", lathe([(.10, .325), (.10, .40)], 14) @ back.T, "pith", settled=True)
    put(m, "well", lathe([(-.06, .07), (-.06, .30), (.10, .325)], 14) @ back.T, "dark", settled=True)
    for k, a in enumerate(ring(9)):
        # Una pala: uno spicchio girato di taglio, più alto da una parte.
        r = np.array([np.cos(a), np.sin(a), 0])
        s = np.array([-np.sin(a), np.cos(a), 0])
        low, high = np.array([0, 0, -.025]), np.array([0, 0, .092])
        rows = []
        for t, w in ((.075, .022), (.17, .066), (.27, .100), (.318, .070)):
            rows.append([r * t - s * w + low, r * (t + .004) + (0, 0, .062), r * t + s * w + high])
        rows = np.array(rows)
        put(m, "blade", rows, "polpa_rosa", False, tone=.08, tip=.18, flip=False)
        put(m, "blade_back", rows - (0, 0, .016), "polpa_rosa", False, tone=-.12, flip=True)
    put(m, "hub", lathe([(.185, 0), (.165, .055), (.09, .088), (-.03, .088)], 8) @ back.T, "metal")
    for side in (1, -1):
        way = curve([(side * .20, .16, -.14), (side * .30, .27, -.24), (side * .35, .42, -.27)], 5)
        put(m, "pipe", pipe(way, (.050, .050, .052, .058, .070), 7), "metal")
        end = way[-1]
        up = (way[-1] - way[-2]) / np.linalg.norm(way[-1] - way[-2])
        put(m, "mouth", pipe([end - up * .062, end - up * .06, end], (.001, .045, .069), 7), "dark", settled=True)


FAMILY = types.SimpleNamespace(PAINTERS=painters())
# Nome del file di data/fruits/: ricetta, giro e inclinazione della foto, colori che brillano.
FRUITS = {"doppianana": (doppianana, 0, 6, ()), "pompelmotore": (pompelmotore, 24, 12, ())}
