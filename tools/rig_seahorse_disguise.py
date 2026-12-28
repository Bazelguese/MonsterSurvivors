"""Frondimare: fa l'alga. Ne e' convintissimo. Quando lo guardano sta fermo e si lascia dondolare dalla corrente come tutte le
altre, le fronde chiuse sul muso; quando nessuno guarda si sposta di nascosto, e si riblocca. Lo tradisce l'occhio, che non sta
mai fermo. I suoi colpi sono agguati: alga, alga, alga... e di colpo tutte le fronde si aprono e c'era un cavalluccio dentro."""

import numpy as np

from rig_float import afloat, stride
from rig_four import TAU, book, follow, layers, rise
from rig_moves import wave

COIL = {"c1": 0.6, "c2": 0.8, "c3": 0.9, "c4": 1.0}
# Le fronde: 1 = chiuse attorno al muso e alla pancia (il travestimento), -1 = spalancate.
HIDE = {"tuft_far": 18.0, "tuft_near": 14.0, "chest1": -9.0, "chest2": -13.0, "back": 20.0}
HAT = {"tuft_far_y": -17.0, "tuft_near_y": -21.0, "tuft_near_x": -2.0, "tuft_near_largo": 0.35, "tuft_far_largo": 0.15}
# Aprendosi, la foglia di sopra esce da sotto il mento invece di girarci dietro a pezzi.
OUT = {"chest1_x": 6.0, "chest1_y": 2.0}
SKIRT = {"leaf_l": 1.0, "leaf_m": 0.8, "leaf_s": 0.9, "leaf_r": 1.2}


def clips(r):
    made, do = book(r)
    coil = lambda how, lag=0.02: follow(COIL, how, lag)

    def hide(how, lag=0.012):
        """1 = i ciuffi calati sugli occhi come un cappello e le fronde chiuse; sotto zero si apre, ma i ciuffi non si staccano."""
        def only(sign):
            if isinstance(how, str):
                return " ".join(w if float(w.split(":")[1]) * sign > 0 else w.split(":")[0] + ":0" for w in how.split())
            return (lambda p: np.maximum(how(p) * sign, 0.0) * sign) if callable(how) else max(how * sign, 0.0) * sign
        return {**follow(HIDE, how, lag), **follow(HAT, only(1.0), lag), **follow(OUT, only(-1.0), lag)}
    skirt = lambda how, lag=0.03: follow(SKIRT, how, lag)
    # La corrente: passa su tutto, dalla coda ai ciuffi, piano.
    sea = lambda much, times=1, after=0.0: {name: (lambda p, m=m, d=d: much * m * np.sin(TAU * (times * p - d - after))) for name, m, d in (
        ("trunk", 0.35, 0.0), ("head", 0.25, 0.08), ("back", 0.9, 0.12), ("chest1", 0.8, 0.15), ("chest2", 0.7, 0.06), ("tuft_near", 1.0, 0.2), ("tuft_far", 1.0, 0.24), ("leaf_l", 0.8, 0.1), ("leaf_m", 0.7, 0.05), ("leaf_s", 0.8, 0.1), ("leaf_r", 1.0, 0.15))}
    # Fermo: un'alga. L'occhio va di qua... di la'... si accorge che lo vedono: palpebra giu', immobile.
    do("fermo", 6.4, loop=True, **layers(sea(8.0, 2), hide("0:.6 2.6:.6 3.1:-.1 4.3:-.1 4.42:1 5.4:1 6.0:.6"), {"head": "0:4 2.6:4 3.1:-5 4.3:-5 4.42:7 5.4:7 6.0:4"}), rear=wave(1.6, 0.0, 2), look_x="0:-1 .8:-1 .95:3 1.9:3 2.05:-3 3.3:-3 3.45:4 4.2:4 4.4:-1 6.4:-1", look_y="0:0 3.3:0 3.45:2 4.2:2 4.4:0 6.4:0", lid_near="0:0 2.5:0 2.58:1 2.68:0 4.36:0 4.46:1 5.2:1 5.3:.5 5.8:.5 5.95:0", **coil(wave(2.0, 0.2, 2), 0.04))
    # Va: le belle statuine. Un balzo svelto e basso... fermo: alga. Il corpo resta dov'e' mentre il passo della vetrina lo porta avanti.
    far, moving = 74.0, 0.46
    gone = lambda p: np.clip(p / moving, 0, 1) ** 2 * (3 - 2 * np.clip(p / moving, 0, 1))
    busy = lambda p: np.sin(np.pi * np.clip(p / moving, 0, 1))
    do("cammina", 1.5, loop=True, x=lambda p: far * (gone(p) - p), y=lambda p: 5.0 * np.abs(np.sin(TAU * 1.5 * np.clip(p / moving, 0, 1))), rear=lambda p: -9.0 * busy(p) + 5.0 * np.sin(np.pi * np.clip((p - moving) / 0.22, 0, 1)), **layers(hide(lambda p: 0.8 - 1.0 * busy(p)), sea(4.0, 3), {"head": lambda p: 5.0 - 9.0 * busy(p)}), look_x=lambda p: np.where((p > 0.62) & (p < 0.86), 4.0, -3.0), lid_near=lambda p: np.where((p > 0.5) & (p < 0.58), 1.0, 0.0), **coil(lambda p: 9.0 * np.sin(TAU * 3 * np.clip(p / moving, 0, 1)), 0.02))
    # Corre: scoperto, tanto vale: un'alga strappata dalla corrente, bassa e distesa, le fronde tutte indietro.
    do("corre", 0.7, loop=True, y=wave(4.0, 0.0, 1, 10.0), rear=wave(3.0, 0.1, 1, -20.0), trunk=wave(6.0, 0.0, 1, -4.0), head=wave(-7.0, 0.05, 1, 10.0), look_x=-3.0, tuft_far=wave(6.0, 0.3, 2, -26.0), tuft_near=wave(7.0, 0.35, 2, -30.0), fin=wave(6.0, 0.2, 2, -10.0), chest1=wave(6.0, 0.3, 2, 8.0), chest1_x=-5.0, chest2=wave(7.0, 0.2, 2, 20.0), back=wave(5.0, 0.3, 2, -16.0), **coil(wave(9.0, 0.3, 1, -12.0), 0.09), **skirt(wave(8.0, 0.4, 2, 12.0), 0.06))
    do("galoppa", 0.5, loop=True, y=wave(5.0, 0.0, 1, 16.0), rear=wave(4.0, 0.1, 1, -34.0), trunk=wave(8.0, 0.0, 1, -6.0), head=wave(-9.0, 0.05, 1, 20.0), look_x=-3.0, lid_near=0.25, tuft_far=wave(5.0, 0.3, 2, -40.0), tuft_near=wave(6.0, 0.35, 2, -44.0), fin=wave(6.0, 0.2, 2, -18.0), chest1=wave(6.0, 0.3, 2, 14.0), chest1_x=-6.0, chest2=wave(6.0, 0.2, 2, 34.0), back=wave(4.0, 0.3, 2, -26.0), **coil(wave(11.0, 0.3, 1, -20.0), 0.1), **skirt(wave(9.0, 0.4, 2, 22.0), 0.06))
    # Colpisce: alga. Alga. Le fronde si chiudono del tutto, l'occhio pure... e sbuca: aperto a stella, muso avanti. Poi si richiude, come se niente fosse.
    do("morde", **layers(hide(".16:1.1 .38:1.2 ^.45:-1.5 .6:-1.2 .8:.9 1.0:.7"), sea(3.0, 1), {"head": ".2:12 .4:13 .46:-12 .52:4 .62:0 .82:8 1.05:0", "trunk": ".3:-4 .4:-5 .47:9 .6:4 .8:0", "back": ".52~.7:0:7:.03"}, skirt(".36:-10 .47:20 .62:-10 .8:0")), x=".34:-4 .4:-5 .47:28 .6:16 .8:3 1.0:0", y=".4:0 .45:7 .54:5 .66:0", rear=".3:4 .4:5 .46:-19 .6:-9 .8:0", snout=".4:4 .455:-8 ^.48:10 .62:0", lid_near=".18:1 .39:1 .43:0 .84:0 .9:1 1.02:1 1.1:0", look_x=".44:-3 .74:-3 .8:3 1.0:0", **coil(".3:10 .4:12 .47:-20 .62:4 .8:-3 1.0:0"))
    # Piomba: si stacca e sale come un'alga portata su, girandosi piano; galleggia di qua e di la'... e all'improvviso cade a piombo, chiuso.
    do("piomba", y=".12:-3 .3:14 .44:46 .56:52 .67:-2 .72:0 .84:6 .96:0", x=".3:4 .42:-12 .54:12 .67:6 .9:4 1.2:0", rear=".3:-6 .42:15 .54:-14 .62:-4 .68:0 .74:-7 .9:4 1.1:0", **layers(hide(".3:-.3 .42:-1 .54:-1 .62:1.2 .68:1.2 ^.73:-1.3 .9:-.6 1.1:.5 1.25:0"), {"head": ".42:-8 .54:9 .67:16 .74:-6 .9:4 1.1:0", "trunk": ".42:6 .54:-6 .67:0 .74:8 .9:0"}), trunk_y=".66:0 .72:-12 .84:3 .96:0", **coil(".3:-14 .54:-18 .66:16 .74:-6 .9:8 1.1:0"), **skirt(".3:14 .42:-14 .54:14 .66:-22 .74:26 .9:-8 1.1:0"), look_x=".3:-3 .42:3 .54:-3 .7:-3 1.0:3 1.15:0", lid_near=".6:0 .66:1 .72:1 .78:0")
    # Soffia: scosta i ciuffi, caccia fuori il muso e schizza; l'occhio intanto guarda da tutt'altra parte: io? io no.
    do("soffia", snout_largo=".2:.24 .32:.34 .355:-.2 .44:0 .49:.24 .54:-.2 .68:0", snout_lungo=".32:-.12 .355:.24 .46:-.06 .54:.24 .7:0", snout=".3:-6 .36:7 .47:-3 .54:9 .7:0", x=".3:-3 .36:-6 .46:0 .55:-4 .75:0", **layers(hide(".14:.7 .3:-.8 .56:-.9 .74:1 .95:.6"), {"head": ".2:6 .32:-8 .36:6 .46:-4 .54:9 .7:4 .9:0", "trunk": ".32:-4 .36:5 .46:-2 .55:5 .75:0"}), rear=".3:5 .36:-5 .46:3 .55:-6 .75:0", look_x=".14:0 .22:4 .62:4 .7:-3 .85:0", look_y=".22:2 .62:2 .7:0", **coil(".3:9 .37:-8 .47:6 .55:-8 .75:0"), **skirt(".3:-8 .37:12 .47:-4 .56:10 .78:0"), lid_near=".72:0 .77:1 .84:0")
    # Posa: si scrolla come un ramo: le fronde in basso tremano e lasciano cadere un ciuffo; guarda giu', soddisfatto.
    do("posa", trunk_y=".2:-7 .34:3 .6:0 .8:0", rear=[".2:6 .34:-9 .62:-8 .9:0", ".34~.6:0:2.4:.03"], **layers(hide(".2:.8 .36:-.8 .62:-.6 .85:.4 1.0:0"), {"leaf_l": [".2:-18 .34:26 .62:20 .85:0", ".36~.62:0:14:.03"], "leaf_m": [".2:12 .34:-20 .62:-14 .85:0", ".38~.62:0:14:.03"], "chest2": ".36~.62:0:10:.03", "back": ".36~.62:0:8:.035", "head": ".2:-6 .36:14 .66:18 .84:-4 1.0:0"}), look_x=".3:-2 .8:-2 .95:0", look_y=".3:-3 .8:-3 .95:0", leaf_s=".34:10 .62:8 .85:0", leaf_r=[".2:-10 .36:12 .62:8 .85:0", ".4~.62:0:7:.035"], **coil(".2:9 .36:-6 .64:4 .85:0"), lid_near=".66:0 .72:.7 .82:.7 .9:0")
    # Chiama: si apre tutto a ventaglio, si allunga verso la superficie e frusciano una per una: chiede la pioggia.
    do("chiama", trunk_y=".14:-8 .3:7 .86:7 1.06:-5 1.2:0", rear=".3:4 .45:-3 .6:4 .75:-3 .9:0", **layers(hide(".14:1.1 .3:-1.3 .86:-1.4 1.0:.8 1.2:0", 0.03), {"tuft_far": ".34~.86:0:5:.06", "tuft_near": ".36~.86:0:5:.05", "back": ".38~.86:0:5:.055", "chest1": ".4~.86:0:5:.05", "head": ".14:12 .3:-20 .86:-22 1.02:6 1.2:0", "trunk": ".3:-4 .86:-5 1.04:3 1.2:0"}), **coil(".14:9 .3:-18 .86:-18 1.06:9 1.2:0"), **skirt(".14:-10 .3:22 .5:10 .7:22 .86:14 1.05:-6 1.2:0", 0.04), look_y=".3:3 .86:3 1.0:0", look_x=".4:3 .6:-3 .8:3 .95:0", snout=".3:-6 .86:-6 1.0:0")
    # Incita: i ciuffi come due ponpon: di qua, di la', di qua; poi tutti in fuori.
    do("incita", rear=".2:8 .4:-9 .6:9 .78:-6 .92:3 1.2:0", y=".22:0 .3:7 .4:0 .5:7 .6:0 .72:0 .88:14 1.0:0", trunk_y=".2:-6 .4:-5 .6:-6 .76:-10 .88:5 1.02:-6 1.2:0", **layers(hide(".7:0 .76:1.1 .88:-1.5 1.12:-1.2 1.35:0"), {"tuft_far": ".2:26 .4:-26 .6:26 .74:0", "tuft_near": ".22:26 .42:-26 .62:26 .76:0", "back": ".2:14 .4:-14 .6:14 .74:0", "chest1": ".2:-14 .4:20 .6:-14 .74:0", "head": ".2:-8 .4:9 .6:-8 .76:10 .88:-12 1.1:-8 1.3:0"}), **coil(".2:7 .4:-7 .6:7 .76:12 .88:-14 1.05:8 1.25:0"), **skirt(".2:14 .4:-14 .6:14 .76:-10 .88:22 1.05:-8 1.25:0"), look_x=".2:3 .4:-3 .6:3 .8:-3 1.2:0", lid_near=".84:0 .88:.7 1.1:.7 1.2:0")
    # Colpito: le fronde volano da una parte e si vede il cavalluccio, con l'occhio sgranato. Un attimo... e si richiude: alga.
    do("colpito", 1.0, x=".06:-10 .24:-7 .6:0", rear=".07:17 .2:-6 .34:3 .5:0", **layers(hide(".07:-1.7 .28:-1.3 .45:1.2 .72:1 .95:0", 0.008), {"back": ".07:-14 .2:8 .32:0", "head": ".05:-16 .18:7 .32:-3 .44:8 .72:6 .9:0", "trunk": ".07:7 .22:-4 .4:0"}), look_x=".06:0 .3:0 .34:-3 .42:3 .7:3 .85:0", look_y=".05:2 .4:2 .46:0", lid_near=".44:0 .48:1 .6:1 .66:0", **coil(".07:-14 .22:9 .38:-3 .5:0"), **skirt(".07:24 .22:-14 .36:6 .5:0"), snout=".06:-8 .3:-8 .42:0")
    # Schiva: giu': un mucchio d'alghe per terra, piatto. Passato? Un occhio. Passato.
    do("schiva", trunk_y=".04:3 .13:-26 .34:-26 .44:4 .53:0", rear=".13:12 .34:11 .45:0", trunk=".13:-14 .34:-13 .46:0", **layers(hide(".12:1.7 .34:1.6 .44:-.6 .54:0", 0.004), {"head": ".13:26 .34:25 .43:-5 .53:0"}), **coil(".13:15 .34:14 .45:0", 0.006), **skirt(".12:-12 .34:-10 .45:8 .54:0", 0.01), lid_near=".08:1 .24:1 .29:0", look_x=".28:4 .35:-3 .46:0", squash=".13:.08 .34:.08 .44:0")
    do("balza", trunk_y="0:-17 .08:6 .2:0 .44:-14 .55:3 .65:0", y=".04:0 .2:14 .32:10 .42:0", rear="0:6 .1:-15 .3:5 .44:-3 .58:0", **layers(hide("0:1 .1:-.9 .3:-1.2 .43:1.1 .56:0", 0.01), {"head": "0:12 .1:-10 .3:-3 .44:12 .56:0"}), **coil("0:15 .09:-20 .3:-18 .44:15 .57:-4 .67:0"), **skirt("0:-10 .1:-20 .3:22 .44:-14 .57:5 .67:0", 0.01), look_x=".05:-3 .5:-3 .6:0")
    # Cade: come un'alga tolta dall'acqua: niente la regge piu'. Si affloscia da sola, piega dopo piega, fino a un mucchietto molle.
    do("cade", y=".08:4 .24:0 1.0:0", x=".07:-6 .3:-4 .58:-34 1.0:-34", rear=".08:10 .24:-6 .4:-20 .58:-76 .66:-69 .76:-74 1.0:-74", trunk=".08:6 .3:-6 .44:10 .6:16 .7:4 1.0:7", **layers(hide(".07:-1.2 .24:.6 .5:0 .66:-1 1.0:-.8", 0.03), {"head": ".06:-14 .24:12 .46:26 .6:-14 .7:0 1.0:-4", "back": ".5:0 .62:20 .74:8 1.0:10"}), c1=".1:-7 .26:5 .5:-4 .6:-8 .74:-62 .84:-53 1.0:-57", c2=".13:-10 .29:6 .5:-6 .62:-6 .78:-58 .88:-44 1.0:-50", c3=".16:-11 .32:7 .5:-6 .64:0 .82:-50 .91:-34 1.0:-40", c4=".19:-12 .35:8 .5:-6 .66:4 .85:-30 .93:-14 1.0:-20", **skirt(".08:18 .3:-14 .5:-20 .66:12 .8:4 1.0:6", 0.04), lid_near=".04:.9 .14:.2 .4:.4 .56:1 1.0:1", look_x=".1:3 .2:-3 .4:0 1.0:0", snout=".5:0 .64:8 1.0:6")
    # Si rialza: faceva finta, dice. Un occhio: di qua, di la'. Poi la corrente lo tira su, dalla testa, e si scrolla.
    made["si_rialza"] = rise(r, made["cade"], 1.6, (0.62, 1.0), lid_near=".18:0 .24:-1 1.0:-1 1.12:0 1.6:0", look_x=".24:-3 .4:-3 .44:4 .58:4 .64:-2 .9:0", **layers(hide(".6:0 .9:.5 1.06:-1 1.24:.8 1.45:0", 0.02), {"head": ".6:0 .8:-16 1.0:6 1.14:-6 1.3:0", "back": "1.0~1.25:0:7:.03", "tuft_near": "1.02~1.28:0:9:.03", "tuft_far": "1.02~1.28:0:9:.035"}), y=".6:0 .86:14 1.04:0", rear=".6:0 .86:10 1.04:-5 1.2:3 1.35:0", trunk=".6:0 .8:12 1.0:-5 1.2:0", **coil(".6:0 .82:14 1.04:-10 1.22:4 1.4:0"), **skirt(".7:0 .92:-14 1.08:16 1.24:-6 1.42:0"))
    # Stanco: un'alga con la bassa marea. Impaurito: chiusissimo, trema tutto e si vede solo l'occhio che scappa. Pronto: alga, ma si sporge.
    do("stanco", 3.6, loop=True, trunk_y=wave(1.2, 0.0, 1, -9.0), rear=wave(1.0, 0.1, 1, -7.0), **layers(sea(3.0, 1), {"trunk": -5.0, "head": wave(2.0, 0.1, 1, 14.0), "tuft_far": 34.0, "tuft_near": -44.0, "chest1": 16.0, "chest2": 12.0, "back": -14.0}), lid_near="0:.5 1.4:.9 1.7:1 2.3:1 2.6:.5", look_y=-2.0, **coil(-6.0), snout=5.0)
    do("teme", 1.2, loop=True, trunk_y=lambda p: -13.0 + 0.7 * np.sin(TAU * 14 * p), x=-3.0, rear=7.0, trunk=-6.0, **layers(hide(lambda p: 1.45 + 0.07 * np.sin(TAU * 14 * p), 0.02), {"head": 15.0}), look_x="0:-3 .3:-3 .34:4 .66:4 .7:-3 .92:-3 .96:3 1.12:3 1.2:-3", lid_near="0:0 .5:0 .55:1 .62:0", **coil(13.0), **skirt(lambda p: -8.0 + 1.5 * np.sin(TAU * 14 * p), 0.02))
    do("pronto", 1.1, loop=True, trunk_y=wave(1.5, 0.0, 2, -5.0), rear=wave(1.5, 0.0, 1, -6.0), **layers(hide(1.05), sea(3.0, 1), {"head": 6.0}), look_x=-3.0, lid_near="0:.2 .5:.2 .55:.5 .8:.5 .85:.2", **coil(wave(2.0, 0.2, 2, 8.0)))
    # Contento: uno scoppio di fronde, puf puf. Vinto: esce dal travestimento, fa l'inchino, e tira su i ciuffi come una corona.
    do("esulta", y=".09:0 .18:12 .28:0 .36:0 .44:7 .52:0", trunk_y=".09:-9 .18:4 .3:-6 .42:3 .52:0", **layers(hide(".09:1 .18:-1.5 .32:.8 .43:-1.4 .58:0", 0.004), {"head": ".09:8 .18:-12 .32:6 .43:-9 .56:0"}), **coil(".09:10 .18:-14 .32:9 .43:-8 .56:0", 0.005), **skirt(".18:18 .32:-10 .43:14 .56:0", 0.008), look_x=".1:3 .28:-3 .46:3 .56:0", lid_near=".15:0 .2:.7 .44:.7 .52:0")
    do("trionfa", rear=".12:3 .3:-26 .46:-27 .62:5 .9:4 1.06:0", trunk=".3:-8 .46:-8 .62:-3 .9:0", **layers(hide(".12:.6 .3:-.4 .46:-.3 .58:-1.7 .9:-1.5 1.06:0", 0.012), {"head": ".12:-4 .3:12 .46:13 .6:-22 .72:-14 .9:-16 1.05:0", "tuft_far": ".6~.92:0:6:.05", "tuft_near": ".6~.92:0:6:.05", "chest1": ".62~.92:0:8:.05", "back": ".62~.92:0:6:.055"}), y=".48:0 .6:13 .72:0", trunk_y=".5:-6 .6:6 .74:-3 .84:4 .94:3 1.05:0", **coil(".12:8 .3:-8 .5:12 .62:-18 .9:-14 1.06:0"), **skirt(".3:-10 .5:-10 .62:22 .76:6 .9:18 1.06:0"), look_y=".56:0 .62:2 .92:2 1.02:0", lid_near=".22:0 .3:1 .46:1 .54:0 .78:0 .82:1 .88:0")
    do("sussulta", y=".05:4 .14:0", rear=".06:8 .2:3 .4:0", **layers(hide(".05:-1.4 .17:1.3 .42:1.2 .56:0", 0.003), {"head": ".05:-10 .15:9 .42:8 .56:0"}), look_x=".05:0 .16:4 .28:4 .32:-3 .44:-3 .54:0", look_y=".05:2 .14:0", lid_near=".14:0 .18:.5 .4:.5 .48:0", **coil(".06:-12 .16:9 .42:7 .56:0", 0.004), **skirt(".06:14 .16:-8 .4:-6 .56:0", 0.005))
    return stride(made, cammina=far, corre=190.0, galoppa=300.0)
