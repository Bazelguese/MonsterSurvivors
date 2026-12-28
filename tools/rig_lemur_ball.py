"""I gesti solo di Voltino. E' un misirizzi: seduto sulla palla della coda, a ogni spinta dondola e torna dritto da solo.
I nomi dei gesti sono quelli di rig_lemur."""

import numpy as np

from rig_lemur import act
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import RATE

TAU = 2 * np.pi


def own(body):
    return {"scarica": rub(body), "posa": lay(body), "chiama": bounces(body), "incita": drum(body), "balza": skip(body), "cade": topple(body), "si_rialza": righted(body), "teme": hide(body), "pronto": spring(body), "esulta": twirl(body), "sussulta": startle(body),
            "piomba": bomb(body), "colpito": knocked(body), "schiva": sway(body), "trionfa": rock(body)}


def bomb(body):
    """Si carica sulla palla come su una molla, si rovescia in volo e atterra di fronte, poi rimbalza."""
    s = 1.4
    return act(body, s, (0.3, 0.68, 0.88, 1.18), crouch=[(0, 0), (0.24, 18), (0.3, 19), (0.4, -13), (0.56, -4), (0.69, 15), (0.8, 5), (0.88, 9), (1.0, -8), (1.14, 2), (1.2, 11), (1.3, -2), (s, 0)],
               up=[(0, 0), (0.3, 0), (0.4, 8), (0.58, 12), (0.68, 2.5), (0.88, 0), (1.03, 12), (1.18, 0), (s, 0)], ahead=[(0, 0), (0.28, -10), (0.68, 12), (0.88, 9), (1.18, 0), (s, 0)],
               lean=[(0, 0), (0.28, 8), (0.42, -52), (0.56, -20), (0.68, 38), (0.8, 24), (0.88, 28), (1.05, -26), (1.2, 10), (1.3, -3), (s, 0)], trunk=[(0, 0), (0.28, 12), (0.42, -12), (0.58, 4), (0.69, 16), (0.88, 10), (1.05, -8), (1.2, 4), (s, 0)],
               head=[(0, 0), (0.28, -8), (0.42, 22), (0.58, 12), (0.69, -16), (0.88, -10), (1.05, 12), (1.2, -3), (s, 0)], arms=[(0, 0), (0.28, -20), (0.42, 40), (0.58, 60), (0.69, -30), (0.88, -18), (1.04, 36), (1.2, -6), (s, 0)],
               tail=[(0, 0), (0.28, -20), (0.44, 40), (0.58, -20), (0.7, 90), (0.88, 50), (1.06, -16), (1.22, 6), (s, 0)], ears=[(0, 0), (0.28, 16), (0.45, 34), (0.6, 28), (0.7, -16), (1.05, 24), (1.2, -8), (s, 0)],
               lids=[(0, 0), (0.24, 0.35), (0.6, 0), (0.68, 0.9), (0.84, 0.4), (1.02, 0), (s, 0)])


def knocked(body):
    """La botta lo rovescia indietro; il fondo tondo lo rimette dritto, a dondolii sempre piu' piccoli."""
    s = 0.7
    return act(body, s, (), crouch=[(0, 0), (0.06, 6), (0.2, -3), (0.36, 4), (0.52, 0), (s, 0)], ahead=[(0, 0), (0.08, -13), (0.24, 0), (0.38, -4), (0.54, 0), (s, 0)], lean=[(0, 0), (0.08, -56), (0.24, 34), (0.4, -18), (0.54, 7), (s, 0)],
               trunk=[(0, 0), (0.07, -10), (0.22, 12), (0.38, -5), (0.54, 2), (s, 0)], head=[(0, 0), (0.06, -18), (0.15, 14), (0.26, 14), (0.42, -8), (0.56, 2), (s, 0)], arms=[(0, 0), (0.08, 56), (0.24, -14), (0.4, 20), (0.56, 0), (s, 0)],
               tail=[(0, 0), (0.09, 60), (0.26, -20), (0.42, 14), (0.56, 0), (s, 0)], ears=[(0, 0), (0.09, 26), (0.26, -12), (0.42, 14), (0.58, 0), (s, 0)], lids=[(0, 0), (0.05, 1), (0.38, 1), (0.5, 0), (s, 0)])


def sway(body):
    """Schiva da misirizzi: si butta tutto indietro sulla palla e il dondolio lo riporta su."""
    s = 0.56
    return act(body, s, (0.13, 0.36), crouch=[(0, 0), (0.04, 5), (0.14, 4), (0.26, 2), (0.38, -4), (s, 0)], ahead=[(0, 0), (0.13, -16), (0.24, -13), (0.38, 2), (0.48, 0), (s, 0)], lean=[(0, 0), (0.04, 6), (0.14, -68), (0.23, -58), (0.38, 22), (0.48, -5), (s, 0)],
               trunk=[(0, 0), (0.14, 10), (0.24, 8), (0.38, -5), (s, 0)], head=[(0, 0), (0.05, -5), (0.14, 26), (0.24, 20), (0.38, -8), (0.48, 2), (s, 0)], arms=[(0, 0), (0.14, 60), (0.24, 50), (0.38, -12), (0.48, 3), (s, 0)],
               tail=[(0, 0), (0.15, 70), (0.26, 40), (0.4, -16), (s, 0)], ears=[(0, 0), (0.05, -10), (0.14, 24), (0.26, 8), (0.4, -10), (s, 0)], lids=[(0, 0), (0.06, 0.3), (0.22, 0.2), (0.34, 0), (s, 0)])


def rock(body):
    """Trionfa ballando: dondola avanti e indietro sulla palla, la testa dalla parte opposta."""
    s = TRIUMPH
    return act(body, s, (), crouch=[(0, 0), (0.1, 12), (0.22, -6), (0.33, 5), (0.44, -6), (0.55, 5), (0.66, -8), (0.78, -3), (0.92, 10), (1.03, -2), (s, 0)], lean=[(0, 0), (0.1, 5), (0.24, -46), (0.45, 38), (0.67, -46), (0.86, 18), (1.0, -5), (s, 0)],
               trunk=[(0, 0), (0.1, 9), (0.24, -4), (0.45, 6), (0.67, -8), (0.88, 5), (s, 0)], head=[(0, 0), (0.1, 10), (0.24, 12), (0.45, -18), (0.67, 6), (0.88, 4), (s, 0)], arms=[(0, 0), (0.1, -20), (0.24, 60), (0.45, 6), (0.67, 64), (0.88, -4), (s, 0)],
               tail=[(0, 0), (0.26, 50), (0.47, -20), (0.69, 50), (0.9, 0), (s, 0)], ears=[(0, 0), (0.12, 14), (0.26, -12), (0.47, 16), (0.69, -12), (0.92, 12), (s, 0)], lids=[(0, 0), (0.13, 0.4), (0.2, 1), (0.78, 1), (0.88, 0), (s, 0)])


def rub(body):
    """Si carica strofinandosi in fretta sulla palla, e la scossa gli parte dalle mani."""
    return act(body, 1.2, (0.24, 0.34, 0.5, 0.95), crouch=".1:9 .24:14 .34:-13 .42:-5 .5:-8 .66:7 .84:-2 .97:0", lean=".05:-11 .1:12 .15:-13 .2:13 .26:-24 .34:36 .42:28 .5:32 .66:-18 .82:9 .95:0", trunk=".24:-8 .34:13 .5:9 .68:-5 .95:0",
               head=".24:7 .34:-22 .5:-16 .68:9 .95:0", arms=".06:-18 .12:-4 .18:-18 .24:-8 .34:50 .42:40 .5:48 .7:-10 .95:0", tail=".24:-22 .34:86 .5:62 .7:-12 .95:0", ears=".24:26 .34:-22 .5:-16 .7:12 .95:0", lids=".1:.8 .28:.8 .34:0 .7:0 .76:1 .8:1 .9:0")


def lay(body):
    """Si sporge dalla palla fino a toccare terra con le mani, ci batte due volte, e il fondo tondo lo riporta su."""
    return act(body, 1.2, (0.24, 0.34, 0.5, 0.95), crouch=".2:-9 .34:12 .42:5 .5:13 .64:11 .8:-7 .94:3 1.05:0", ahead=".2:-8 .34:9 .64:8 .85:0", lean=".2:-30 .34:64 .42:50 .5:66 .64:60 .8:-24 .94:11 1.06:0", trunk=".2:-10 .34:15 .42:9 .5:16 .64:14 .82:-6 1.0:0",
               head=".2:-12 .34:8 .64:6 .82:12 1.0:0", arms=".2:44 .34:-46 .42:-20 .5:-48 .64:-40 .82:14 1.0:0", tail=".2:-10 .36:70 .64:50 .84:-10 1.05:0", ears=".2:-10 .36:-22 .64:-16 .82:20 1.0:0", lids=".3:.4 .64:.4 .76:0")


def bounces(body):
    """Chiama rimbalzando: tre salti sulla palla, ognuno piu' alto, e dal terzo la voce arriva a tutti."""
    return act(body, 1.35, (0.28, 0.86, 1.1), up=".12:0 .22:6 .32:0 .36:0 .47:13 .58:0 .62:0 .76:26 .9:0", crouch=".1:12 .22:-9 .34:13 .46:-11 .6:16 .75:-16 .92:16 1.04:-6 1.18:0", lean=".22:-9 .34:4 .47:10 .6:-3 .76:-14 .92:5 1.1:0", trunk=".1:6 .22:-4 .34:8 .47:-6 .6:10 .76:-14 .92:10 1.08:0",
               head=".1:7 .22:-6 .34:9 .47:-13 .6:11 .76:-32 .84:-26 .92:12 1.05:-4 1.2:0", arms=".1:-14 .22:22 .34:-18 .47:42 .6:-22 .76:70 .86:58 .94:-10 1.12:0", tail=".22:26 .34:-14 .47:46 .6:-20 .78:70 .95:-10 1.12:0", ears=".1:-8 .22:18 .34:-14 .47:22 .6:-18 .76:30 .86:16 .94:-18 1.1:0", lids=".6:.4 .7:0 .9:0 .95:1 1.0:1 1.08:0")


def drum(body):
    """Da' coraggio battendo il tempo con le mani sulla palla come su un tamburo, poi balla."""
    return act(body, 1.5, (0.2, 0.55), up=".55:0 .68:11 .8:0", crouch=".12:-3 .18:7 .25:1 .31:8 .38:1 .44:10 .55:12 .66:-11 .81:9 .98:-6 1.14:3 1.3:0", lean=".2:10 .5:12 .64:-32 .82:28 1.0:-22 1.18:9 1.34:0", trunk=".12:6 .18:15 .25:9 .31:16 .38:9 .44:17 .55:16 .66:-8 .82:6 1.0:-6 1.2:0",
               head=".12:-4 .18:14 .25:0 .31:15 .38:0 .44:16 .66:-22 .82:6 1.0:-16 1.2:0", arms=".12:24 .18:-32 .25:20 .31:-34 .38:20 .44:-36 .54:-14 .66:66 .82:24 1.0:62 1.22:0", tail=".4:0 .66:50 .84:-20 1.02:44 1.25:0", ears=".18:14 .25:-6 .31:14 .38:-6 .44:14 .66:-20 .84:14 1.0:-14 1.2:0", lids=".5:0 .62:1 1.0:1 1.1:0")


def skip(body):
    """Salta dondolando: in aria la palla gli passa avanti, all'arrivo e' lui che le va dietro."""
    return act(body, 0.7, (0.42,), up=".08:4 .24:17 .42:0", crouch="0:11 .1:-13 .26:3 .4:-9 .47:15 .59:-5", ahead=".12:-5 .42:7 .6:0", lean="0:26 .12:-44 .28:-14 .42:38 .55:-14 .64:0", trunk="0:7 .12:-9 .3:6 .46:12 .6:-3", head="0:8 .12:18 .28:-4 .42:-16 .56:9 .66:0", arms="0:-22 .12:40 .3:60 .46:-20 .6:6",
               tail="0:-10 .14:60 .32:-10 .48:30 .62:-4", ears="0:14 .12:30 .3:-10 .47:-20 .58:12", lids=".4:0 .46:.8 .56:0")


# L'ultima posa da steso: accasciato in avanti sulla palla sgonfia.
SPENT = {"crouch": 18, "ahead": -3, "lean": 5, "trunk": 28, "head": 32, "arms": -12, "tail": -46, "curl": 10, "ears": 24}


def topple(body):
    """Il dondolio non basta piu': ci prova due volte, poi si accascia in avanti sulla palla che si sgonfia."""
    end = lambda name, line: f"{line} 1.0:{SPENT[name]}"
    return act(body, 1.0, (0.35,), crouch=end("crouch", ".08:-6 .2:6 .34:2 .5:13 .6:21 .72:17"), ahead=end("ahead", ".09:-10 .34:-1 .6:-4"), lean=end("lean", ".1:-38 .24:34 .38:-14 .58:26 .72:0 .84:7"), trunk=end("trunk", ".09:-10 .24:12 .38:2 .6:30 .74:27"), head=end("head", ".08:-14 .22:12 .38:-6 .6:36 .74:31"),
               arms=end("arms", ".09:50 .24:-10 .38:26 .62:-16"), tail=end("tail", ".1:40 .26:-10 .4:10 .66:-50"), curl=end("curl", ".6:12"), ears=end("ears", ".09:28 .26:-8 .4:14 .64:30"), lids=".05:.9 .18:.4 .4:.5 .6:1 1.0:1")


def righted(body):
    """Come un misirizzi: basta che la palla si rigonfi, e torna su da solo dondolando."""
    start = lambda name, line: f"0:{SPENT[name]} .14:{SPENT[name]} {line}"
    made = act(body, 1.1, (), crouch=start("crouch", ".28:21 .44:-10 .6:7 .76:-4 .92:0"), ahead=start("ahead", ".44:3 .7:0"), lean=start("lean", ".28:14 .47:-40 .65:26 .81:-13 .95:5 1.05:0"), trunk=start("trunk", ".28:30 .47:-9 .66:6 .84:0"), head=start("head", ".28:27 .47:8 .57:-12 .65:12 .73:-10 .82:5 .92:0"),
               arms=start("arms", ".28:-20 .47:54 .66:-8 .84:10 1.0:0"), tail=start("tail", ".47:30 .7:-8 .9:0"), curl=start("curl", ".5:0"), ears=start("ears", ".3:20 .47:-14 .57:20 .65:-16 .74:14 .84:0"), lids="0:1 .14:1 .22:.3 .3:.9 .42:0")
    made["beats"] = ()
    return made


def hide(body):
    """Si nasconde: s'infila nella palla fino alle orecchie e trema. Ogni tanto tira su la testa a guardare, e torna giu'."""
    s = 1.6
    at = np.arange(int(round(s * RATE)) + 1) / RATE
    quake = lambda much, shift=0.0: much * np.sin(TAU * (at * 8.125 + shift))
    return bare(act(body, s, (), {"hips.y": "0:-30 .55:-30 .78:-6 1.1:-6 1.35:-30", "ball.largo": quake(0.012)}, loop=True, crouch=[8.0, quake(0.5)], ahead=[-5.0, quake(0.9, 0.3)], lean=-7.0, trunk=["0:12 .55:12 .78:3 1.1:3 1.35:12", quake(0.8, 0.2)], head=["0:10 .55:10 .78:-6 .9:-2 1.1:-7 1.35:10", quake(1.4, 0.4)],
                    arms=[24.0, quake(2.5)], tail=22.0, curl=[24.0, quake(3.0, 0.5)], ears=["0:40 .55:40 .76:-14 1.12:-14 1.32:40", quake(2.0, 0.1)], lids="0:.75 .55:.75 .68:0 1.15:0 1.28:.75"))


def spring(body):
    """Pronto a scattare: tutto proteso in avanti sulla palla schiacciata, che gli molleggia sotto. Orecchie puntate, mani alte."""
    return bare(act(body, 0.9, (), loop=True, crouch="0:17 .22:7 .45:16 .67:8", ahead="0:4 .45:7", lean="0:36 .22:42 .45:34 .67:42", trunk="0:9 .22:5 .45:10 .67:5", head="0:-30 .22:-25 .45:-31 .67:-26", arms="0:34 .22:48 .45:32 .67:46", tail="0:52 .22:26 .45:54 .67:28", ears="0:-20 .22:-12 .45:-22 .55:4 .62:-22", lids=0.3))


def twirl(body):
    """Esulta: un salto piegato da una parte, uno dall'altra, con le orecchie che sventolano."""
    return bare(act(body, JOY, (), up=".07:0 .19:19 .31:0 .34:0 .44:10 .53:0", crouch=".07:13 .18:-12 .32:14 .43:-8 .54:10 .62:-1", lean=".07:-12 .2:40 .32:-6 .44:-34 .55:7", trunk=".07:8 .2:-8 .32:7 .44:-6 .55:5", head=".07:11 .2:-26 .32:6 .44:-14 .56:5", arms=".07:-22 .2:68 .32:12 .44:64 .56:-6",
                    tail=".2:60 .32:-10 .44:50 .56:0", ears=".07:20 .13:-20 .19:22 .25:-20 .32:18 .44:-20 .55:10", lids=".09:.3 .13:1 .5:1 .58:0"))


def startle(body):
    """Salta su dritto dalla palla, ci ricade dentro e resta accucciato."""
    return bare(act(body, FLINCH, (), up=".03:0 .12:22 .23:0", crouch=".03:5 .1:-16 .24:22 .34:12 .44:14", lean=".12:-24 .26:12 .42:4", trunk=".12:-6 .26:11 .42:7", head=".1:-18 .24:14 .42:5", arms=".08:62 .24:44 .42:32", tail=".1:76 .25:20 .42:20", ears=".08:-22 .24:38 .44:28", lids=".22:0 .26:1 .31:1 .38:0"))


def bare(clip):
    clip.pop("beats", None)
    return clip
