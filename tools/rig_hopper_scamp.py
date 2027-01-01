"""Ratto canguro, stadio 1: il furfantello. Non sta mai fermo piu' di un attimo: scatta, si blocca, annusa, riscatta. Di fronte al nemico non ci sta:
gli gira le spalle e scalcia, coi due piedi insieme, e girato di spalle gli tira addosso anche la sabbia. La coda e' il suo timone:
va sempre dall'altra parte. Ha le guance piene di semi rubati."""

import numpy as np

from rig_four import TAU, digging, follow
from rig_hopper import hidden_effects, put, rise, still, tread
from rig_moves import paw, wave

SHAPES = {
    "antenna": "50 74 88 92 92 90 86",            # dritta in su
    "dietro": "10 14 12 8 4 0 -4",                # tesa all'indietro
    "timone": "24 34 40 38 30 22 16",             # indietro e un po' in su
    "alta": "36 66 92 108 112 104 80",
    "avanti": "60 92 130 158 174 180 184",        # sopra la testa, indica davanti
    "sotto": "-8 -22 -26 -14 0 12 24",            # giu' dietro, come un freno
    "ricciolo": "30 74 130 190 250 310 360",      # arrotolata
    "stesa": "-14 -10 -4 0 2 1 0",
    "bandiera": "40 70 96 112 98 70 44",
    "frusta": "44 60 60 44 14 -14 -30",
}
BOTH = ("hn", "hf")


def seed(brush):
    """Un seme rigato, rubato chissa' dove."""
    drop = [(0, -13), (6.5, -5), (7.5, 4), (4, 10), (0, 11.5), (-4, 10), (-7.5, 4), (-6.5, -5)]
    brush.soft(drop, (250, 240, 214), 3.6, (40, 24, 18))
    for x in (-3.0, 0.4, 3.8):
        brush.ribbon([(x * 0.4, -10), (x, 0), (x * 0.8, 9)], 2.6, (58, 40, 34))
    return brush


def feet(x="0:0", y="0:0", g="0:0", apart=(5.0, 3.0), when=None):
    """I due piedi insieme, quello lontano un filo piu' avanti (apart = avanti, in su). when = da quando sono scostati (riga 0-1)."""
    shift = when or "0:0"
    much = lambda k: [f"{w.split(':')[0]}:{float(w.split(':')[1]) * k:.2f}" for w in shift.split()]
    return {"hn": (x, y, g), "hf": ([x, " ".join(much(apart[0]))], [y, " ".join(much(apart[1]))], g)}


def trot(s, starts, ground, reach, high, curl=26.0):
    """Le zampette davanti nei passi."""
    made = {}
    for foot, start in zip(("fn", "ff"), starts):
        for what, v in paw(s, start, ground, reach, high, curl).items():
            made[f"{foot}_{'g' if what == 'giro' else what}"] = v
    return made


def clips(h, bones, edge, sizes):
    do = h.do
    tail = h.tails["tail"]
    # Fermo: annusa a raffica, si blocca, un orecchio gira, un'occhiata in su; il pennacchio batte il tempo da solo.
    do("fermo", 3.6, loop=True, y=wave(0.9, 0.2, 3), chest_lungo=wave(0.018, 0.2, 3), head="0:0 .7:-2 .8:-9 1.5:-8 1.62:3 2.4:2 2.9:-3 3.6:0", nod="0:0 .8:-2 1.5:-2 1.65:2 3.6:0",
       snout_y="0:0 .1:2.2 .2:-1 .3:2.2 .4:-1 .5:2.2 .62:0 1.8:0 1.88:2 1.98:-1 2.08:2 2.18:-1 2.28:2 2.4:0 3.6:0", snout_x=wave(0.6, 0.0, 9), cheek_lungo=wave(0.05, 0.1, 3),
       ear_near="0:0 .82:0 .88:-14 .98:6 1.08:-10 1.2:0 2.5:0 2.6:12 2.8:0 3.6:0", ear_far="0:0 1.0:0 1.08:12 1.2:0 2.55:0 2.65:-10 2.85:0 3.6:0", lid="0:0 1.55:0 1.62:1 1.67:1 1.75:0 3.1:0 3.16:1 3.2:1 3.28:0 3.6:0",
       tail=tail.sway(3.6, "disegno", 5.0, 2, more=[("alta", lambda p: 0.5 * np.exp(-((p - 0.3) / 0.09) ** 2))]))
    # Cammina: saltelli corti da furtivo, naso a terra; i piedoni insieme, le zampette davanti svelte.
    s, ground, reach = 0.44, 0.5, 34.0
    do("cammina", s, loop=True, y="0:-2 .14:1 .3:7 .4:2 .44:-2", x=wave(1.6, 0.6), rear="0:0 .15:-5 .3:4 .44:0", hips_giro=wave(4.0, 0.1), head=wave(4.0, 0.55, 1, 6.0), nod=wave(1.5, 0.3, 2, 3.0), snout_y=wave(1.6, 0.0, 3), ears=wave(6.0, 0.4, 1, -4.0), front=0.0,
       hn=tread(s, 0.0, ground, reach, 15.0, 42.0, 0.0, 40.0), hf=tread(s, 0.05, ground, reach, 17.0, 42.0, 0.0, 40.0), **trot(s, (0.62, 0.5), 0.5, reach, 7.0), tail=tail.sway(s, "alta*.4+disegno*.6", 9.0, 1))["stride"] = reach / ground
    # Corre: due balzi per volta, uno alto e uno basso, dritto sui piedoni con le zampette al petto; la coda sterza ogni volta dall'altra parte.
    s, ground, reach = 0.62, 0.34, 78.0
    do("corre", s, loop=True, y="0:-1 .05:-7 .1:4 .2:32 .31:6 .36:-2 .41:4 .5:19 .62:-1", x=wave(3.0, 0.1, 2), rear="0:12 .09:20 .2:2 .29:10 .4:22 .5:10 .62:12", hips_giro="0:6 .1:-12 .22:10 .32:6 .41:-10 .52:6 .62:6", chest_giro=wave(4.0, 0.3, 2), head="0:-4 .1:-14 .2:6 .31:-4 .41:-14 .52:0 .62:-4", ears=wave(14.0, 0.35, 2, -14.0), front=1.0, frill_near_largo="0:-.35 .05:0 .24:0 .31:-.35 .37:0 .55:0 .62:-.35", frill_near_lungo="0:-.25 .05:0 .24:0 .31:-.25 .37:0 .55:0 .62:-.25",
       fn_g=20.0, ff_g=20.0, fn_x=wave(3.0, 0.1, 2), ff_x=wave(3.0, 0.35, 2), hn=hops(s, 0.0, ground, reach, (52, 38)), hf=hops(s, 0.04, ground, reach, (54, 40)),
       tail=tail.go(s, "0:timone .1:sotto .22:bandiera .29:timone .41:alta .52:dietro .62:timone", 0.0))["stride"] = 2 * reach / ground
    # Galoppa: lungo e basso come un sasso che rimbalza sull'acqua; il corpo si tende in volo e si chiude quando i piedi passano davanti.
    s, ground, reach = 0.29, 0.21, 84.0
    do("galoppa", s, loop=True, y="0:7 .03:1 .07:9 .15:36 .24:17 .29:7", x=wave(4.0, 0.2), rear="0:4 .07:18 .16:0 .24:-8 .29:4", hips_giro="0:14 .07:-16 .16:-4 .24:18 .29:14", chest_giro="0:-8 .07:6 .16:4 .24:-10 .29:-8", head="0:0 .07:-14 .16:-2 .24:8 .29:0", ears=wave(10.0, 0.3, 1, -30.0), front=1.0, frill_near_largo="0:-.35 .05:0 .26:0 .29:-.35", frill_near_lungo="0:-.2 .05:0 .26:0 .29:-.2",
       fn_g=26.0, ff_g=26.0, fn_x=wave(8.0, 0.0), ff_x=wave(8.0, 0.12), hn=tread(s, 0.0, ground, reach, 56.0, 62.0, 0.0, 96.0), hf=tread(s, 0.04, ground, reach, 58.0, 62.0, 0.0, 96.0),
       tail=tail.sway(s, "dietro", 12.0, 1, 0.5))["stride"] = reach / ground
    # Colpisce: si raccoglie, con un saltino si gira di spalle, il sedere in alto, e scalcia: due piedi insieme, dritti. Poi si rigira al volo.
    do("morde", x=".1:4 .18:14 .34:2 .4:12 .46:36 .58:35 .7:22 .84:8 1.02:0", y=".08:-14 .17:30 .26:-2 .34:-8 .4:12 .46:20 .58:18 .68:24 .78:26 .9:-8 1.0:0", dive=".12:0 .24:14 .34:10 .42:34 .48:38 .58:34 .7:16 .82:0", rear=".08:-4 .14:10 .22:0 .8:0 .88:-4 1.0:0", front=".08:0 .13:1 .8:1 .9:0", hips_giro=".08:10 .2:16 .34:22 .42:-10 .48:-16 .6:-8 .74:10 .92:0",
       head=".08:10 .2:14 .34:26 .44:-10 .58:-6 .7:10 .9:-4 1.02:0", ears=".1:-24 .34:-30 .46:30 .6:14 .8:-10 1.0:0", fn_y=".1:0 .15:6 .24:0", lid=".2:0 .32:.4 .42:.5 .47:1 .56:1 .64:0", squash=".08:.12 .16:-.08 .26:.1 .34:.16 .42:-.1 .5:-.06 .64:0 .88:.1 1.02:0",
       **feet("0:0 .1:0 .2:22 .3:14 .34:10 .41:58 .46:104 .57:102 .68:60 .8:4 .9:0", "0:0 .09:0 .17:38 .25:14 .34:26 .41:58 .46:77 .57:72 .68:46 .78:30 .87:0", "0:0 .08:0 .13:44 .2:-10 .34:-34 .41:-60 .46:-38 .57:-36 .68:-10 .78:30 .87:0", (13.0, 12.0), "0:0 .15:0 .22:.4 .34:1 .6:1 .8:0 1.15:0"),
       turned=[(0.17, 0.75)], tail=(".08:disegno .17:ricciolo .34:avanti .42:alta .47:dietro^20 .58:timone^12 .7:ricciolo*.5+alta*.5 .84:sotto .96:alta*.4+disegno*.6 1.1:disegno", {"lag": 0.01}))
    # Piomba: si schiaccia, schizza altissimo coi piedoni raccolti sotto la pancia, poi li stende e ci cade sopra: la sabbia si apre ai due lati.
    # Rimbalza su e resta li', petto in fuori e coda dritta, fierissimo.
    do("piomba", x=".28:-10 .4:2 .66:8 .84:6 1.0:4 1.24:0", y=".14:-10 .28:-20 .35:58 .47:140 .55:136 .62:74 .68:-8 .75:-14 .86:30 .93:24 1.02:-5 1.1:3 1.22:0", rear=".28:8 .36:46 .48:4 .58:24 .68:4 .75:-4 .86:30 1.02:26 1.18:24 1.32:0", hips_giro=".28:12 .38:-14 .5:18 .6:-10 .7:12 .86:-10 1.02:-4 1.18:-4 1.32:0", chest_giro=".28:-6 .4:8 .5:-12 .62:6 .72:-6 .88:6 1.18:6 1.32:0", squash=".26:.18 .37:-.16 .5:.1 .62:-.14 .71:.2 .78:.1 .87:-.12 1.02:.1 1.12:-.02 1.24:0",
       head=".28:12 .38:-20 .5:18 .62:8 .71:16 .86:-18 1.02:-6 1.18:-10 1.32:0", ears=".28:-24 .4:-34 .55:20 .64:34 .73:-26 .88:16 1.02:-8 1.18:8 1.32:0", front=".28:0 .34:1 .66:1 .7:0 .77:0 .83:1 1.18:1 1.3:0", back=".29:0 .37:1 .62:1 .68:0 .78:0 .83:1 .95:1 1.0:0",
       fn_x=".34:0 .46:8 .6:14 .7:6 .88:-4 1.18:-4 1.3:0", ff_x=".34:0 .46:8 .6:16 .7:8 .88:-2 1.18:-2 1.3:0", fn_y=".34:0 .46:10 .6:8 .7:0", ff_y=".34:0 .46:10 .6:10 .7:0", **feet("0:0 .29:0 .36:-26 .43:12 .55:18 .62:6 .69:0 .8:0 .88:-6 1.0:0", "0:0 .3:0 .36:-8 .43:32 .54:32 .62:-20 .68:0 .8:0 .88:-6 1.0:0", "0:0 .29:0 .35:58 .42:30 .48:0 .55:0 .62:26 .69:0 .8:0 .87:34 1.0:0", (8.0, 6.0), "0:0 .3:0 .4:1 .6:1 .7:.6 1.0:.6 1.2:0 1.4:0"),
       tail=(".26:ricciolo*.6+alta*.4 .36:sotto .46:frusta .54:ricciolo .63:antenna .71:bandiera .8:alta .88:sotto 1.02:antenna 1.18:antenna 1.34:disegno", {"lag": 0.008}), lid=".64:0 .69:.9 .76:.5 .84:0 .98:0 1.04:.5 1.18:.5 1.26:0")
    # Soffia: due raspate davanti e il mucchio e' pronto; si gira di scatto e coi piedoni lo spazza via: parte un'onda sola, piu' alta di lui.
    do("soffia", x=".06:-4 .16:-2 .24:6 .3:4 .36:26 .5:24 .7:10 .9:0", y=".05:-6 .15:-4 .2:16 .26:4 .3:-8 .36:2 .5:0 .66:16 .76:-7 .9:0", dive=".05:12 .15:14 .22:4 .3:6 .36:24 .5:22 .66:6 .8:0", front=".18:0 .21:1 .7:1 .78:0", hips_giro=".05:-8 .2:8 .3:20 .37:-14 .52:-10 .68:8 .84:0", squash=".06:.1 .2:-.08 .3:.16 .37:-.1 .5:-.04 .66:-.06 .76:.12 .92:0",
       head=".05:16 .1:10 .15:18 .22:4 .3:20 .37:-12 .52:-8 .68:4 .8:8 .95:0", ears=".05:-14 .22:-26 .37:28 .54:10 .76:-14 .95:0", **digging(0.0, 0.17, 0.2, x=16, y=9, step=0.075), lid=".24:0 .3:.4 .36:.8 .46:.3 .6:0",
       **feet("0:0 .17:0 .24:-14 .3:-22 .36:92 .46:104 .54:96 .66:30 .76:0", "0:0 .17:0 .21:22 .27:0 .31:2 .345:16 .37:44 .46:52 .54:44 .64:26 .75:0", "0:0 .17:0 .2:30 .27:0 .31:-10 .36:-54 .46:-70 .54:-60 .66:20 .75:0", (12.0, 7.0), "0:0 .2:0 .26:1 .56:1 .72:0 1.15:0"), turned=[(0.22, 0.65)],
       tail=(".08:antenna .16:antenna .24:ricciolo .31:avanti .37:alta .44:antenna^-20 .56:bandiera .68:ricciolo*.5+alta*.5 .78:sotto .9:alta*.5+disegno*.5 1.05:disegno", {"lag": 0.008}))
    # Posa: sputa un seme dalle guance, ci tira sopra la sabbia e la batte coi pugni, pat pat; un'occhiata dietro: nessuno ha visto?
    do("posa", x=".1:-4 .24:4 .34:-4 .6:-4 .75:0 .95:0", y=".12:3 .24:-3 .3:0 .36:-6 .42:0 .48:-7 .54:0 .6:-6 .72:4 .84:0", dive=".14:-4 .24:10 .3:0 .7:0", rear=".28:0 .34:26 .38:9 .42:24 .48:8 .54:24 .6:8 .66:18 .74:18 .86:15 1.0:0", front=".64:0 .72:1 .88:1 .98:0", head=".12:-8 .22:24 .28:0 .34:16 .42:12 .48:20 .54:12 .6:18 .66:4 .7:-10 .76:-18 .84:-14 .9:6 1.0:0", cheek_lungo="0:0 .08:.5 .2:.62 .245:-.12 .3:0", cheek_largo="0:0 .08:.3 .2:.4 .245:-.06 .3:0", snout_x=".2:0 .24:5 .3:0", ears=".1:6 .24:-22 .6:-14 .72:22 .86:10 1.0:0",
       fn_x=".26:0 .32:18 .36:22 .42:18 .48:22 .54:18 .6:22 .7:0", ff_x=".26:0 .32:6 .36:10 .42:6 .48:10 .54:6 .6:10 .7:0", fn_y=".26:0 .32:38 .37:15 .42:38 .48:13 .54:36 .6:11 .68:14 .76:0", ff_y=".26:0 .31:40 .37:17 .42:40 .48:15 .54:38 .6:13 .68:14 .76:0", lid=".18:0 .24:.7 .3:.2 .36:.7 .42:.2 .48:.7 .54:.1 .72:0 .79:0 .82:1 .85:0",
       tail=(".12:alta .24:ricciolo*.4+alta*.6 .36:antenna .42:alta .48:antenna .54:alta .64:antenna .76:bandiera .9:disegno^6 1.05:disegno", {"lag": 0.01}))
    # Chiama: su dritto come un palo, la coda a bandiera sopra tutto, e fischia: tre volte.
    do("chiama", y=".1:-12 .26:9 .34:6 .86:7 .98:-5 1.12:0", x=".1:-3 .28:-4 .86:-4 1.05:0", rear=".1:-6 .26:62 .34:58 .46:62 .5:57 .62:62 .66:57 .78:62 .86:58 1.0:-5 1.14:0", hips_giro=".1:8 .28:-14 .86:-14 1.0:4 1.12:0", front=".08:0 .16:1 .94:1 1.02:0", fn_g=".12:0 .3:6 .86:6 1.0:0", ff_g=".12:0 .3:4 .86:4 1.0:0", head=".1:14 .28:-26 .36:-40 .44:-28 .52:-42 .6:-28 .68:-42 .76:-28 .86:-30 .98:8 1.12:0", squash=".1:.14 .26:-.08 .36:-.02 .86:-.02 .98:.1 1.12:0",
       ears=".1:-20 .28:20 .36:-14 .44:8 .52:-14 .6:8 .68:-14 .86:4 1.0:-8 1.14:0", lid=".3:0 .36:1 .42:1 .46:.3 .52:1 .58:1 .62:.3 .68:1 .74:1 .8:0", **feet("0:0", "0:0", "0:0 .12:0 .26:14 .34:0"), tail=(".1:ricciolo*.6+alta*.4 .28:antenna .86:antenna .98:sotto*.5+disegno*.5 1.12:disegno", {"quiver": [(0.28, 0.9, 12.0, 6.0)]}))
    # Incita: salta sul posto e la coda gli passa sopra la testa e indica: di la', di la'!
    do("incita", y=".1:-12 .2:20 .32:-9 .42:2 .55:-8 .65:17 .77:-8 .88:2 1.1:0", x=".1:-4 .22:4 .34:6 .56:4 .68:10 .8:12 1.05:10 1.3:0", rear=".1:-4 .2:30 .34:20 .56:16 .66:34 .8:22 1.05:22 1.3:0", front=".08:0 .14:1 1.1:1 1.28:0", hips_giro=".1:8 .2:-12 .33:10 .56:10 .66:-12 .78:10 1.0:0", head=".1:10 .22:-16 .34:-2 .44:-12 .56:0 .68:-22 .8:-6 .9:-14 1.05:-8 1.3:0", fn_g=".14:0 .3:-6 1.1:-6 1.3:0", ff_g=".14:0 .3:-10 1.1:-10 1.3:0", ears=".1:-18 .22:20 .34:-12 .56:-16 .68:22 .8:-10 1.0:8 1.3:0",
       squash=".1:.12 .2:-.1 .32:.1 .42:0 .55:.1 .65:-.1 .77:.1 .9:0", **feet("0:0 .1:0 .2:-2 .3:0 .56:0 .66:4 .76:0", "0:0 .13:0 .2:14 .28:0 .58:0 .65:13 .73:0", "0:0 .1:0 .16:50 .22:40 .29:0 .55:0 .61:50 .67:40 .74:0"), tail=(".1:dietro .22:antenna .34:avanti .44:avanti^-14 .56:antenna .66:ricciolo*.4+antenna*.6 .78:avanti .88:avanti^-14 .98:avanti 1.1:avanti^-8 1.36:disegno", {"lag": 0.01}))
    # Colpito: la botta lo ribalta: fa una capriola all'indietro come una pallina, si ritrova seduto, e si scrolla.
    do("colpito", 0.95, x=".06:-10 .2:-30 .36:-38 .6:-30 .85:0", y=".05:2 .16:26 .3:16 .37:-5 .44:8 .5:-4 .62:0 .8:4 .9:0", roll=".05:-20 .16:-150 .28:-300 .37:-372 .46:-352 .56:-360 .95:-360", tumble=".04:0 .08:1 .28:1 .35:0", front=".04:0 .08:1 .36:1 .5:0", back=".04:0 .08:1 .28:1 .35:0", hips_giro=".05:-10 .16:26 .3:22 .4:0", chest_giro=".05:8 .16:-20 .3:-16 .4:0", squash=".05:.1 .16:.06 .3:.06 .38:.18 .5:-.04 .6:0",
       head=".04:-34 .14:30 .3:26 .38:22 .46:-8 .54:14 .6:-16 .66:14 .72:-12 .78:6 .86:0", ears=".05:40 .16:-34 .36:-30 .44:30 .54:-26 .6:26 .66:-24 .72:18 .84:0", lid=".03:1 .46:1 .52:.6 .56:1 .72:1 .8:0", **feet("0:0 .06:10 .16:-24 .3:-20 .4:-34 .62:-30 .74:-14 .86:0", "0:0 .06:16 .16:-2 .28:8 .32:16 .38:0 .66:0 .74:9 .82:0", "0:0 .06:-30 .16:40 .3:30 .4:0"),
       tail=(".06:avanti .16:ricciolo .3:ricciolo .38:antenna .46:dietro .56:alta .64:disegno^-12 .8:disegno^4 .92:disegno", {"lag": 0.01}))
    # Schiva: si appiattisce come un tappeto e sguscia via di lato; sopra gli passa solo l'aria.
    do("schiva", y=".04:4 .11:-19 .28:-20 .36:-14 .44:4 .52:0", x=".04:4 .13:-20 .28:-26 .4:-12 .52:0", rear=".04:8 .12:2 .3:2 .42:0", hips_giro=".12:-6 .3:-6 .42:0", squash=".04:-.06 .12:.2 .3:.2 .42:-.05 .52:0", head=".04:-10 .12:2 .3:0 .44:-6 .52:0", nod=".12:-7 .3:-7 .42:0", ears=".04:14 .12:-44 .3:-40 .42:14 .54:0", front=".04:0 .08:1 .36:1 .44:0", fn_x=".1:16 .3:18 .42:0", ff_x=".1:20 .3:22 .42:0", fn_y=".1:12 .3:12 .42:0", ff_y=".1:12 .3:12 .42:0", lid=".08:0 .12:.7 .28:.6 .36:0", **feet("0:0 .06:0 .13:-26 .28:-30 .42:0", "0:0 .06:0 .1:3 .14:0 .32:0 .37:9 .43:0", "0:0 .06:0 .1:20 .14:0 .32:0 .37:24 .43:0"),
       tail=(".05:alta .13:dietro .28:stesa .38:alta .48:disegno^-6 .55:disegno", {"lag": 0.004}))
    # Balza indietro: due rimbalzi svelti all'indietro, muso sempre avanti, i piedoni che frenano.
    do("balza", y="0:0 .05:-12 .14:20 .23:-8 .27:-4 .34:14 .43:-10 .54:2 .64:0", x="0:0 .06:5 .16:-8 .24:2 .35:-7 .45:4 .62:0", rear="0:0 .05:-4 .14:20 .24:2 .34:16 .44:-6 .58:0", front="0:0 .04:0 .08:1 .4:1 .46:0", hips_giro="0:0 .05:8 .15:-12 .24:10 .34:-10 .45:10 .6:0", squash="0:0 .05:.12 .14:-.08 .23:.12 .33:-.07 .43:.14 .56:0", head="0:0 .05:8 .16:-14 .25:4 .35:-10 .45:8 .6:0", ears="0:0 .06:-16 .16:24 .26:-14 .36:20 .47:-16 .62:0", **feet("0:0 .05:0 .13:24 .21:4 .27:0 .34:22 .41:0", "0:0 .06:0 .14:24 .22:0 .27:0 .34:19 .41:0", "0:0 .05:0 .1:44 .18:-26 .23:0 .27:0 .31:36 .37:-22 .42:0"),
       tail=("0:disegno .05:alta .14:dietro .24:antenna .34:dietro .44:alta .56:disegno^-6 .68:disegno", {"lag": 0.008}))
    # Cade: inciampa nei suoi piedi, finisce col muso per terra, il sedere resta su un momento... e si affloscia. La coda, dritta come un albero, cala per ultima.
    do("cade", x=".08:8 .2:20 .34:14 .6:10 1.0:10", y=".06:4 .14:14 .24:-12 .34:-6 .46:-18 .52:-16 .58:-21 1.0:-21", dive=".08:8 .2:42 .28:46 .36:38 .46:4 .52:7 .58:-2 1.0:-3", front=".08:0 .14:1 1.0:1", hips_giro=".1:10 .24:-10 .36:-6 .48:6 .56:0", fn_x=".14:0 .24:18 .5:22 1.0:22", ff_x=".14:0 .24:24 .5:28 1.0:28", fn_g=".2:0 .4:-14 1.0:-14", ff_g=".2:0 .4:-14 1.0:-14", chest_giro=".2:0 .28:-12 .44:0 1.0:0", head=".07:-14 .2:-6 .27:-32 .34:-20 .46:-4 .54:-11 .62:-5 1.0:-5", nod=".22:0 .3:-6 .46:-3 .6:-6 1.0:-6", squash=".24:.1 .34:0 .48:.12 .56:.06 1.0:.08",
       ears=".08:20 .22:-30 .32:30 .46:-34 .54:8 .64:-26 1.0:-28", lid=".06:0 .12:.5 .2:.3 .27:1 1.0:1", hn=(".08:0 .14:-10 .24:-60 .36:-92 .46:-150 .54:-146 1.0:-148", ".08:0 .14:10 .24:44 .34:36 .44:9 .5:13 .55:9 1.0:9", ".08:0 .14:60 .24:120 .36:140 .46:170 1.0:172"), hf=(".08:0 .14:-20 .24:-50 .36:-80 .48:-134 .56:-130 1.0:-132", ".08:0 .14:14 .24:52 .34:44 .46:9 .52:14 .57:9 1.0:9", ".08:0 .14:70 .24:124 .36:140 .48:168 1.0:171"),
       tail=(".1:alta .2:avanti .32:antenna^-6 .46:antenna^6 .56:antenna .66:alta^-14 .78:dietro^16 .86:stesa^3 .91:stesa^9 .97:stesa 1.0:stesa", {"lag": 0.006}))
    # Si rialza: un orecchio, il naso che annusa, e hop: in piedi come se niente fosse. Una scrollata.
    rise(h, "si_rialza", 1.5, (0.5, 0.82), {"tail": ".4:- .56:dietro^10 .72:ricciolo*.4+alta*.6 .86:sotto 1.02:alta 1.2:disegno^-5 1.4:disegno"}, y=".5:0 .6:-2 .74:26 .9:-9 1.04:3 1.16:0", rear=".5:0 .66:6 .76:16 .92:-4 1.05:0", ears=".12:0 .18:34 .26:0 .32:30 .42:4 .7:20 .92:-22 1.0:20 1.06:-22 1.12:18 1.18:-14 1.28:0", snout_y=".2:0 .26:3 .32:0 .38:3 .44:0 .5:3 .56:0", head=".3:0 .4:-9 .52:-4 .74:-12 .92:10 1.0:-14 1.06:12 1.12:-12 1.18:8 1.28:0", lid=".3:0 .38:-.7 .44:-.7 .48:0 .56:-1 .6:0 .9:0", squash=".56:.06 .74:-.1 .9:.12 1.04:0",
         **feet("0:0 .5:0 .8:0", "0:0 .5:0 .6:30 .7:44 .78:26 .88:0", "0:0 .5:0 .62:30 .78:-10 .88:0"))
    # Stanco: seduto per terra, i piedoni davanti, la coda a terra come un tappeto; ansima a bocca aperta e la testa gli casca.
    do("stanco", 2.4, loop=True, y=["0:-12 1.2:-15 2.4:-12", wave(1.6, 0.0, 6)], x="0:-10 2.4:-10", rear="0:24 1.0:20 1.5:14 1.7:26 2.4:24", hips_giro="0:-14 2.4:-14", front=1.0, fn_g=30.0, ff_g=30.0, head=["0:0 .9:10 1.45:26 1.62:-8 1.9:-2 2.4:0", wave(2.0, 0.1, 6)], chest_lungo=wave(0.05, 0.0, 6), cheek_y=wave(1.0, 0.2, 6), nod="0:4 1.4:9 1.65:1 2.4:4", ears="0:-34 1.4:-46 1.64:-12 2.4:-34", lid="0:.45 .9:.65 1.4:1 1.56:1 1.66:.2 2.0:.4 2.4:.45", squash="0:.1 2.4:.1",
       hn=(16.0, 0.0, wave(4.0, 0.0, 1, -26.0)), hf=(30.0, 4.0, wave(4.0, 0.2, 1, -32.0)), tail=tail.sway(2.4, "stesa", 2.0, 1))
    # Ha paura: schiacciato a terra, i piedoni sotto di se', la coda gli gira davanti al muso; trema, sbircia, e giu' di nuovo.
    do("teme", 1.8, loop=True, x=[shiver(1.0, 26), "0:-12 .8:-12 .9:-8 1.3:-8 1.36:-16 1.8:-12"], y="0:-17 .8:-17 .92:-7 1.3:-8 1.38:-19 1.8:-17", rear="0:-2 .8:-2 .92:7 1.3:7 1.38:-4 1.8:-2", hips_giro="0:12 .92:4 1.38:14 1.8:12", chest_giro=shiver(1.2, 26, 0.3), head=["0:10 .8:10 .92:-10 1.06:-4 1.2:-12 1.3:-8 1.38:14 1.8:10", shiver(1.4, 26)], nod="0:0 .92:-5 1.38:2 1.8:0", reach="0:-8 .92:-2 1.38:-10 1.8:-8", ears=["0:-50 .8:-50 .92:-14 1.3:-14 1.38:-56 1.8:-50", shiver(3.0, 26)], lid="0:.6 .8:.6 .9:0 1.3:0 1.38:1 1.5:.9 1.8:.6", front=1.0, squash="0:.12 .92:.04 1.38:.15 1.8:.12",
       fn_y=8.0, ff_y=8.0, tail=tail.sway(1.8, "ricciolo*.75+disegno*.25", 3.0, 13, 0.6))
    # Pronto: rimbalza sui piedoni, zampette su, e la coda batte di qua e di la'.
    do("pronto", 0.84, loop=True, y=["0:-6 .1:0 .21:9 .32:0 .42:-6 .52:0 .63:6 .74:0 .84:-6"], x="0:5 .21:9 .42:4 .63:-4 .84:5", rear=wave(5.0, 0.25, 2, 26.0), hips_giro=wave(8.0, 0.0, 2, 2.0), front=1.0, fn_g=-6.0, ff_g=-10.0, fn_y=wave(3.0, 0.1, 2), ff_y=wave(3.0, 0.4, 2), head=wave(5.0, 0.1, 2, -14.0), ears=wave(9.0, 0.4, 2, -6.0), squash=wave(0.05, 0.75, 2),
       hn=("0:0 .1:0 .21:6 .34:4 .42:0 .52:0 .63:-6 .76:-2 .84:0", wavehop(0.84, 6.0), wavehop(0.84, 26.0)), hf=("0:8 .1:8 .21:14 .34:12 .42:8 .52:8 .63:0 .76:6 .84:8", wavehop(0.84, 7.0), wavehop(0.84, 30.0)), tail=tail.sway(0.84, "alta", 16.0, 1, 0.35))
    # Contento: in aria batte i talloni, tac, e la coda gli fa un ricciolo.
    do("esulta", y=".07:-12 .2:36 .32:36 .45:-10 .56:3 .64:0", rear=".07:-4 .2:24 .34:20 .47:-3 .6:0", hips_giro=".07:8 .2:-20 .34:-14 .46:8 .6:0", front=".05:0 .1:1 .4:1 .47:0", squash=".07:.14 .2:-.1 .32:-.04 .45:.13 .58:0", head=".07:10 .18:-20 .26:-6 .34:-18 .46:8 .6:0", ears=".07:-20 .18:26 .28:-20 .36:20 .48:-16 .62:0", lid=".12:0 .18:1 .34:1 .4:0", hn=(".09:0 .18:-26 .24:-10 .3:-28 .4:0", ".09:0 .18:46 .3:48 .41:0", ".08:0 .14:60 .22:30 .26:44 .32:26 .4:0"), hf=(".09:0 .18:-6 .24:-18 .3:-4 .4:0", ".09:0 .18:52 .3:52 .41:0", ".08:0 .14:60 .2:20 .24:50 .3:20 .4:0"),
       tail=(".07:sotto .18:ricciolo .32:ricciolo^40 .46:sotto*.5+disegno*.5 .58:disegno", {"lag": 0.006}))
    # Vinto: su dritto, una piroetta intera sulle punte con la coda che gli gira attorno, e si pianta coi pugnetti ai fianchi.
    do("trionfa", y=".08:-14 .22:16 .4:18 .62:18 .72:4 .8:-8 .9:4 1.05:0", x=".1:-4 .3:0 1.0:0", rear=".08:-6 .22:50 .6:50 .72:56 .9:44 1.05:0", hips_giro=".08:10 .24:-12 .7:-12 .82:4 1.0:0", front=".06:0 .12:1 .95:1 1.06:0", fn_g=".12:0 .24:-50 .7:-50 .84:20 .94:20 1.06:0", ff_g=".12:0 .24:-50 .7:-50 .84:20 .94:20 1.06:0", fn_y=".12:0 .24:10 .66:10 .8:0", ff_y=".12:0 .24:12 .66:12 .8:0", squash=".08:.14 .24:-.1 .64:-.08 .78:.1 .92:0", head=".08:12 .24:-20 .62:-24 .76:-10 .84:-34 .94:-28 1.06:0", ears=".08:-20 .24:20 .4:-20 .56:20 .76:-16 .88:10 1.06:0", lid=".2:0 .28:1 .62:1 .7:.2 .8:.8 .94:.8 1.02:0",
       **feet("0:0", "0:0 .12:0 .24:9 .62:9 .74:0", "0:0 .08:0 .22:50 .62:50 .75:0"), turned=[(0.3, 0.44), (0.52, 0.64)], tail=(".08:sotto .22:alta .3:dietro^12 .44:bandiera .54:dietro^12 .66:bandiera .78:antenna .92:antenna 1.08:disegno", {"lag": 0.006, "quiver": [(0.74, 1.0, 9.0, 6.0)]}))
    # Sussulta: schizza in su con le quattro zampe rigide, il pennacchio gonfio e dritto. Poi: ah, niente.
    do("sussulta", y=".05:-6 .12:30 .2:34 .3:-9 .4:3 .5:0", x=".06:3 .14:-8 .3:-9 .5:0", rear=".05:0 .12:6 .22:2 .32:0", hips_giro=".05:4 .12:10 .24:8 .34:0", squash=".05:.12 .12:-.12 .22:-.08 .3:.14 .42:0", front=".04:0 .07:1 .24:1 .3:0", fn_g=".12:-20 .22:-20 .32:0", ff_g=".12:-20 .22:-20 .32:0", head=".05:-16 .13:-24 .24:-10 .32:12 .42:-4 .54:0", ears=".05:-10 .12:34 .24:24 .34:-14 .5:0", **feet("0:0 .06:0 .12:14 .22:14 .3:0", "0:0 .06:0 .13:24 .21:26 .29:0", "0:0 .06:0 .12:-26 .22:-22 .29:0"),
       tail=(".05:sotto .12:antenna .24:antenna^6 .34:alta^10 .46:disegno^-6 .58:disegno", {"lag": 0.003}), **follow({"tail5_largo": 1.0, "tail6_largo": 1.2, "tail7_largo": 1.0}, ".06:0 .12:.3 .24:.26 .36:0", 0.004), lid=".34:0 .38:1 .42:1 .48:0")
    made = h.finish(edge)
    still(made, bones)
    effects(made, bones, sizes)
    made["teme"]["slow"] = (0.6, [row[0] for row in bones])     # si rannicchia tutto: ci arriva piano, code comprese
    return made


def shiver(much, times, late=0.0):
    return lambda p: much * np.sin(TAU * (times * p + late))


def wavehop(s, high):
    """Due saltelli per giro: a terra, su, a terra, su."""
    return lambda p: high * max(0.0, np.sin(TAU * ((2 * p - 0.22) % 1.0) / 1.12)) ** 1.0 if (2 * p - 0.22) % 1.0 < 0.56 else 0.0


def hops(s, start, ground, reach, highs):
    """Due balzi in un giro solo, uno alto e uno basso."""
    one = [tread(s / 2, start, ground, reach, high, 60.0, -12.0, 84.0) for high in highs]
    n = int(round(s * 60)) + 1
    p = np.linspace(0, 2, n)
    out = []
    for k in range(3):
        half = [np.asarray(row[k], float) for row in one]
        out.append(np.array([np.interp(v % 1.0, np.linspace(0, 1, len(half[0])), half[int(v) % 2]) for v in p]))
    return tuple(out)


def effects(made, bones, sizes):
    # L'onda: nasce ai piedi, piccola, e corre via crescendo; alla fine si abbassa e si sfa.
    put(made["soffia"], bones, "sand", sizes["sand"], (0.345, 0.86), "0:70 .345:62 .5:-60 .7:-170 .86:-240", 1.0, 0.0, "0:.3 .345:.35 .46:1.0 .62:1.25 .76:1.2 .86:1.0", "0:1 .345:.7 .44:1.12 .56:1 .72:.9 .86:.06")
    put(made["soffia"], bones, "mound", sizes["mound"], (0.05, 0.35), "0:82", 1.0, 0.0, "0:.2 .05:.25 .1:.7 .13:.66 .18:1.15 .24:1.1 .33:1.2 .35:.8", "0:.4 .05:.4 .1:1.1 .18:1.15 .24:1 .35:1")
    put(made["piomba"], bones, "splash", sizes["splash"], (0.65, 1.04), "0:84", 1.0, 0.0, "0:.5 .65:.6 .685:1.34 .8:1.34 1.04:1.36", "0:.3 .65:.4 .685:1.4 .74:1.25 .83:1.05 .93:.55 1.04:.05")
    put(made["posa"], bones, "seed", sizes["seed"], (0.24, 0.36), "0:12 .24:6 .3:34 .36:58", "0:46 .24:36 .3:16 .32:20 .36:13", "0:-40 .215:-40 .3:30 .36:80", "0:.5 .215:.6 .25:1.2 .36:1.2")
    put(made["posa"], bones, "mound", sizes["mound"], (0.335, 1.15), "0:58", 1.0, 0.0, "0:.3 .335:.3 .36:.9 1.0:.95 1.15:.9", "0:1 .335:.8 .36:.8 .42:1.35 .48:.85 .54:1.3 .6:.8 .7:.95 1.0:.95 1.15:.05")
    hidden_effects(made, ("sand", "mound", "seed", "splash"), bones)
    for clip in made.values():
        clip["tracks"]["mouth.via"] = np.ones(2)
    talk(made)


def talk(made):
    """La bocca aperta: quando fischia, quando prende le botte, quando ansima."""
    for title, spans in {"chiama": ((0.33, 0.43), (0.49, 0.59), (0.65, 0.76)), "colpito": ((0.04, 0.3),), "incita": ((0.2, 0.3), (0.64, 0.76)), "esulta": ((0.14, 0.42),), "trionfa": ((0.76, 0.98),), "sussulta": ((0.06, 0.3),), "stanco": ((0.0, 1.3), (1.62, 2.4)), "cade": ((0.06, 0.3),), "piomba": ((0.52, 0.66),)}.items():
        clip = made[title]
        at = np.linspace(0, clip["seconds"], len(clip["tracks"]["body.y"]))
        clip["tracks"]["mouth.via"] = 1.0 - np.any([(at >= a) & (at <= b) for a, b in spans], 0)
