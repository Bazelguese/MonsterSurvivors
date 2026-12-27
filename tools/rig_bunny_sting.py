"""Ghignaspina: l'amico che sta accanto, troppo vicino e troppo fermo. Il corpo non fa quasi niente: sta curvo, le braccia
lungo i fianchi, il sorriso addosso. Chi agisce e' la coda, che gli passa sopra la testa e punge al posto suo; lui intanto
continua a guardarti. Quando si sposta scivola, tutto alla stessa altezza. Ride con le spalle, senza un suono."""

import numpy as np

from rig_four import TAU, book, follow, gait, later, rise
from rig_moves import wave

# La coda sta in piedi dietro la schiena: + = si piega avanti, sopra la testa. La punta arriva dopo.
WHIP = {"tail1": 0.1, "tail2": 0.22, "tail3": 0.3, "tail4": 0.38}


def sting(how, lag=0.022):
    return follow(WHIP, how, lag)


def longer(text):
    """La coda che si distende mentre punge (vertebre che si aprono)."""
    return {f"tail{k}_lungo": text for k in (1, 2, 3)}


def arms(how):
    return {"an1": how, "af1": later(how, 0.03) if isinstance(how, str) else how}


def laugh(start, end, much=1.0, every=0.14):
    """Ride: le spalle a scatti, la testa ferma."""
    chest, y, head, at = [f"{start}:0"], [f"{start}:0"], [f"{start}:0"], start
    while at + every < end + 0.01:
        chest += [f"{at + 0.4 * every:.3f}:{-4 * much}", f"{at + every:.3f}:{1 * much}"]
        head += [f"{at + 0.4 * every:.3f}:{3.5 * much}", f"{at + every:.3f}:{-1 * much}"]
        y += [f"{at + 0.4 * every:.3f}:{2.5 * much}", f"{at + every:.3f}:{-1 * much}"]
        at += every
    return {"chest": " ".join(chest + [f"{at + 0.06:.3f}:0"]), "head": " ".join(head + [f"{at + 0.06:.3f}:0"]), "y": " ".join(y + [f"{at + 0.06:.3f}:0"])}


def clips(r):
    made, do = book(r)
    snake = lambda much, times, base=0.0, lag=0.09: {bone: (lambda p, s=share, d=lag * i: base * s + much * np.sin(TAU * (times * p - d))) for i, (bone, share) in enumerate(WHIP.items())}
    # Fermo: fermo davvero. La coda ondeggia da sola, come se guardasse in giro lei. Poi ride: tre colpi di spalle. E di nuovo fermo.
    do("fermo", 6.4, loop=True, **snake(5.5, 2), **{k: v for k, v in laugh(3.6, 4.1).items() if k != "head"}, head=[laugh(3.6, 4.1)["head"], "0:0 1.2:0 2.6:9 3.5:10 5.2:10 ^5.26:0"], reach="0:0 1.2:0 2.6:4 5.2:4 5.3:0", lid="0:0 .7:0 .75:1 .83:0 5.2:0 5.25:1 5.33:0", an3=wave(3.0, 0.0, 2), af3=wave(3.0, 0.3, 2), rump=wave(2.0, 0.1, 2))
    # Va: scivola. Passi lunghi e lisci, la testa sempre alla stessa altezza, le braccia che non si muovono.
    made["cammina"] = gait(r, 1.15, (0.0, 0.5), 0.6, 52.0, 9.0, curl=20.0, late=0.7, y=-3.0, rear=-3.0, head=2.0, reach=2.0, an1=4.0, af1=3.0, an3=wave(3.0, 0.1, 1, 4.0), af3=wave(3.0, 0.6, 1, 4.0), **snake(5.0, 1), rump=wave(3.0, 0.2, 1))
    made["corre"] = gait(r, 0.56, (0.0, 0.5), 0.44, 72.0, 15.0, curl=26.0, late=0.7, y=wave(1.0, 0.1, 2, -12.0), rear=-11.0, head=-8.0, reach=5.0, an1=20.0, af1=17.0, an2=8.0, af2=8.0, an3=wave(4.0, 0.1, 1, 14.0), af3=wave(4.0, 0.6, 1, 14.0), **snake(5.0, 1, 50.0), rump=wave(4.0, 0.2, 1, 6.0))
    made["galoppa"] = gait(r, 0.44, (0.0, 0.5), 0.28, 76.0, 22.0, curl=32.0, late=0.7, lift=lambda p: 2.0, y=wave(2.0, 0.1, 2, -13.0), rear=-17.0, head=-13.0, reach=8.0, an1=44.0, af1=40.0, an2=16.0, af2=14.0, an3=wave(4.0, 0.1, 1, 22.0), af3=wave(4.0, 0.6, 1, 22.0), **snake(4.0, 1, 52.0), rump=wave(4.0, 0.2, 1, 10.0), lid=0.25)
    # Colpisce: si china verso di te, gentile, come per dirti qualcosa. E la coda ti arriva da sopra. Due volte. Poi si raddrizza.
    do("morde", rear=".12:-4 .34:-17 .47:-21 .72:-19 1.02:0", y=".34:-7 .47:-10 .72:-9 1.0:0", x=".34:5 .47:8 .72:7 1.0:0", head=".12:-3 .34:-14 .47:-17 .72:-15 .95:0", reach=".34:4 .72:5 1.0:0", **sting(".12:14 .3:-52 .38:-60 .46:140 .53:100 .59:50 .65:148 .72:120 .88:-14 1.05:0", 0.012), **longer(".36:-.06 .46:.34 .54:.1 .59:0 .65:.36 .74:.1 .9:0"), rump=".34:-14 .46:16 .58:4 .65:16 .85:-4 1.0:0", **arms(".34:18 .47:26 .72:22 1.0:0"), an3=".34:12 .47:-20 .72:-14 .95:0", af3=".34:12 .47:-20 .72:-14 .95:0", lid=".3:.35 .7:.35 .85:0", hn_x=".1:0 .3:-6 .75:-6 1.0:0", hn_y=".08:0 .2:4 .3:0 .75:0 .88:4 1.0:0")
    # Piomba: si abbassa piano, piano... e sparisce verso l'alto, senza rincorsa, dritto come un palo. Atterra accucciato e la coda si pianta davanti.
    do("piomba", y=".28:-25 .3:-25 .42:26 .54:34 .67:-33 .74:-28 .9:-32 1.22:0", x=".3:-3 .54:5 .68:11 .92:9 1.25:0", rear=".28:-16 .36:4 .55:2 .68:-25 .8:-21 .92:-22 1.22:0", back=".3:0 .34:1 .65:1 .67:0", hn_g=".3:0 .42:36 .58:20 .66:0", hf_g=".3:0 .42:40 .58:24 .66:0", hn_y=".32:0 .5:14 .6:14 .67:0", hf_y=".32:0 .5:22 .6:18 .67:0", head=".28:10 .42:-6 .56:12 .68:-8 .92:-8 1.2:0", chest=".28:6 .4:-5 .68:7 .92:6 1.2:0", an1=".28:-18 .42:26 .55:20 .67:-66 .92:-60 1.2:0", af1=".28:-18 .42:26 .55:20 .67:-62 .92:-58 1.2:0", an2=".55:0 .67:38 .92:34 1.1:0", af2=".55:0 .67:8 .92:8 1.1:0", an3=".42:14 .55:10 .67:-66 .92:-60 1.15:0", af3=".42:14 .55:10 .67:-32 .92:-30 1.15:0", **sting(".28:34 .42:-64 .56:-50 .7:150 .78:128 .9:136 1.1:-18 1.3:0", 0.012), **longer(".6:0 .7:.36 .78:.24 .9:.26 1.05:0"), rump=".3:10 .42:-20 .7:16 .9:14 1.15:0", lid=".2:.5 .3:.5 .36:0")
    # Soffia: la coda si carica dietro la schiena, trema, e frusta sopra la testa: le spine partono dalla punta. Lui inclina la testa per lasciarle passare.
    do("soffia", **sting(".12:12 .26:-76 .31:-80 .36:88 .44:44 .52:68 .66:30 .84:-12 1.0:0", 0.012), **longer(".3:-.05 .36:.26 .46:.06 .56:.08 .7:0"), rump=".26:-18 .31:-20 .36:16 .56:8 .85:0", head=".12:2 .28:15 .56:16 .8:0", reach=".28:3 .56:3 .8:0", rear=".28:4 .31:5 .37:-8 .56:-5 .85:0", y=".28:-3 .37:-6 .56:-5 .85:0", **arms(".28:-6 .37:10 .56:7 .85:0"), lid=".34:0 .38:.5 .56:.5 .7:0")
    # Posa: si accovaccia lento e con un dito disegna qualcosa per terra; la coda sta su, di guardia.
    do("posa", rear=".12:-6 .34:-31 .62:-33 .9:-5 1.08:0", y=".34:-21 .62:-23 .9:-4 1.08:0", chest=".34:10 .62:11 .9:0", head=".34:-20 .62:-22 .9:0", af1=".14:-20 .34:-94 .42:-104 .5:-94 .58:-104 .66:-96 .88:-6 1.05:0", af2=".34:34 .42:42 .5:32 .58:42 .66:34 .85:0", af3=".34:10 .42:-6 .5:14 .58:-6 .66:10 .85:0", an1=".34:-46 .62:-48 .9:0", an2=".34:-4 .62:-4 .85:0", **sting(".34:44 .62:52 .9:-8 1.08:0", 0.04), rump=".34:16 .62:18 .9:0", lid=".34:.35 .62:.35 .76:0")
    # Chiama: apre le braccia, piano, come per un abbraccio. La coda sale dritta e fa il verso del serpente a sonagli.
    do("chiama", an1=".12:8 .34:-34 .86:-58 1.05:6 1.2:0", an2=".34:10 .86:22 1.05:0", an3=".34:-20 .86:-46 1.05:6 1.2:0", af1=".12:8 .36:-48 .86:-78 1.06:6 1.2:0", af2=".36:14 .86:28 1.06:0", af3=".36:-24 .86:-56 1.06:6 1.2:0", rear=".12:-6 .34:6 .86:12 1.05:-3 1.2:0", y=".12:-5 .34:2 .86:5 1.05:-3 1.2:0", chest=".34:-4 .86:-7 1.05:0", head=".12:6 .34:4 .86:12 1.05:0", **sting(".12:20 .34:-34 .86:-44 1.05:12 1.2:0"), tail4_y=".3~.92:0:2:.018", tail4_x=".3~.92:0:2:.019", rump=".34:-10 .86:-14 1.05:0", lid=".12:.6 .3:.6 .4:0")
    # Incita: ti chiama con un dito. Vieni. Vieni. E ride.
    do("incita", af1=".2:-60 .5:-66 1.1:-60 1.36:0", af2=".2:-10 .5:-14 1.1:-10 1.34:0", af3=".2:-40 .34:34 .46:-40 .6:34 .72:-40 .86:-10 1.1:0 1.3:0", rear=".2:-6 .8:-8 1.0:-4 1.36:0", x=".2:3 .8:4 1.3:0", y=[".2:-4 .8:-5 1.3:0", laugh(0.84, 1.26)["y"]], chest=laugh(0.84, 1.26)["chest"], head=[".2:8 .34:12 .46:7 .6:13 .72:8 .84:12 1.2:12 1.4:0", laugh(0.84, 1.26)["head"]], **sting(".2:20 .34:44 .46:16 .6:46 .72:20 .9:60 1.1:50 1.4:0", 0.03), rump=".34:5 .46:-3 .6:5 .72:-3 .9:6 1.3:0", an3=wave(4.0, 0.0, 2), lid=".2:0 .3:.35 .8:.35 .9:.6 1.2:.6 1.32:0")
    # Colpito: la testa va via col colpo. Il corpo no. La testa torna, adagio. La coda invece si e' offesa.
    do("colpito", 1.15, head="^.05:-34 .16:-29 .3:-30 .8:0", reach="^.05:-6 .3:-5 .8:0", chest=".06:-5 .3:-4 .7:0", x=".06:-5 .3:-4 .8:0", rear=".06:4 .3:3 .7:0", **sting(".06:-30 .18:46 .3:-24 .42:36 .56:-12 .72:14 .9:0", 0.014), rump=".08:-14 .2:12 .34:-8 .5:5 .7:0", **arms(".06:-8 .2:4 .36:0"), an3=".08:-20 .22:14 .36:0", af3=".08:-20 .22:14 .36:0", lid=".04:.8 .12:.8 .2:0")
    # Schiva: scivola all'indietro senza muovere un muscolo, coi piedi che strisciano; e scivola di nuovo al suo posto.
    do("schiva", x="^.1:-17 .32:-19 .5:0", back="0:1 .52:1 .55:0", rear=".08:-5 .14:2 .32:3 .44:-3 .54:0", y=".1:-4 .32:-4 .5:0", head=".1:5 .32:7 .46:0", **sting(".08:36 .18:-20 .32:-10 .44:18 .55:0", 0.015), rump=".08:10 .2:-6 .4:4 .52:0", an3=".08:-16 .2:12 .4:-8 .52:0", af3=".08:-16 .2:12 .4:-8 .52:0")
    do("balza", y="0:-26 .1:8 .22:16 .34:4 .43:-26 .54:-10 .66:0", back="0:0 .06:0 .08:1 .37:1 .42:0", hn_g=".06:0 .16:26 .34:12 .42:0", hf_g=".06:0 .16:30 .34:16 .42:0", hn_y=".08:0 .22:8 .36:0", hf_y=".08:0 .22:12 .36:0", rear="0:-10 .12:3 .34:2 .43:-12 .6:0", head="0:6 .12:-3 .34:-2 .43:8 .58:0", **sting("0:30 .12:-46 .28:-20 .43:70 .55:-10 .68:0", 0.014), rump="0:8 .12:-14 .43:12 .58:0", **arms("0:-10 .12:14 .34:6 .43:-16 .6:0"))
    # Cade: in ginocchio, dritto. Il sorriso non cambia. Poi la testa si piega, tutta, da un lato; e la coda gli crolla addosso, un pezzo alla volta.
    do("cade", y=".07:3 .3:-34 .34:-41 .4:-38 .46:-41 1.0:-41", x=".07:-5 .34:-2 .5:3 1.0:3", rear=".07:6 .3:0 .46:-8 .6:-7 .8:-15 1.0:-14", chest=".07:-6 .36:4 .5:2 .8:14 1.0:13", head=".07:-18 .2:4 .34:10 .42:3 .52:5 .74:34 .82:28 1.0:30", hn_x=".1:0 .3:-42 1.0:-42", hf_x=".12:0 .32:-34 1.0:-34", hn_y=".1:0 .2:14 .3:7 1.0:7", hf_y=".12:0 .22:14 .32:7 1.0:7", hn_g=".1:0 .3:44 1.0:44", hf_g=".12:0 .32:44 1.0:44", **sting(".08:-40 .2:30 .34:-30 .5:16 .64:-14 .8:128 .88:112 1.0:118", 0.03), rump=".08:-12 .34:10 .5:-4 .8:12 1.0:10", an1=".08:-14 .34:6 .5:-6 .8:-28 1.0:-26", an2=".34:0 .5:-10 .8:-34 1.0:-32", an3=".1:-20 .36:16 .5:-6 .8:-24 1.0:-22", af1=".08:-14 .36:6 .5:-8 .8:-34 1.0:-32", af2=".34:0 .5:-10 .8:-26 1.0:-24", af3=".1:-20 .38:16 .52:-6 .8:-26 1.0:-24", lid=".04:.7 .12:0 .5:0 .74:.6 .86:1 1.0:1")
    # Si rialza: la prima a svegliarsi e' la coda: si alza, si guarda intorno, lo tocca sulla testa: su. E lui si alza, sorridendo.
    made["si_rialza"] = rise(r, made["cade"], 1.6, (0.72, 1.12), **sting(".1:0 .36:-150 .46:-120 .54:-150 .62:-30 .68:-60 .76:-24 1.12:-18 1.4:0", 0.02), rump=".2:0 .36:-14 .6:4 .7:0", lid=".62:0 .67:-1 1.1:-1 1.12:0", head=".6:0 .68:-22 .8:-26 1.0:-14 1.2:0", chest=".7:0 .9:-10 1.1:-6 1.3:0", rear=".72:0 .95:6 1.12:4 1.3:0", y=".8:0 .95:3 1.15:3 1.28:-3 1.42:0", hn_y=".76:0 .9:12 1.05:4 1.14:0", hf_y=".84:0 .98:12 1.1:4 1.2:0", an3=".8:0 1.0:14 1.2:-8 1.4:0", af3=".8:0 1.0:14 1.22:-8 1.42:0")
    # Stanco: curvo, si appoggia alla coda. Impaurito: si fa piccolo e la coda si rizza sopra di lui. Pronto: basso, la coda gia' sopra la testa.
    do("stanco", 3.2, loop=True, y=wave(1.5, 0.0, 1, -11.0), rear=wave(1.2, 0.1, 1, -10.0), chest=wave(1.5, 0.15, 1, 8.0), head=wave(2.0, 0.2, 1, 12.0), lid="0:.4 1.4:.7 1.9:.9 2.1:.3", an1=-4.0, af1=-6.0, an2=-10.0, af2=-8.0, an3=wave(3.0, 0.1, 1), **snake(3.0, 1, -120.0), rump=-10.0)
    do("teme", 1.0, loop=True, x=lambda p: -5.0 + 0.6 * np.sin(TAU * 14 * p), y=-19.0, rear=-4.0, chest=10.0, head=6.0, reach=-5.0, an1=-20.0, an2=-60.0, an3=20.0, af1=-26.0, af2=-52.0, af3=20.0, lid="0:0 .6:0 .65:1 .74:0", **snake(1.2, 7, 66.0, 0.2), rump=12.0)
    do("pronto", 1.2, loop=True, y=wave(1.0, 0.0, 1, -13.0), rear=-12.0, head=-8.0, reach=4.0, chest=2.0, an1=-10.0, af1=-14.0, an2=-10.0, af2=-10.0, an3=wave(12.0, 0.0, 3, -10.0), af3=wave(12.0, 0.3, 3, -10.0), **snake(4.0, 2, 62.0), rump=8.0, lid=0.3)
    # Contento: ride. Vinto: ride di piu', si apre, e la coda fa un giro da ballerina.
    gay = laugh(0.06, 0.52, 1.3, 0.115)
    do("esulta", chest=gay["chest"], head=[gay["head"], ".1:10 .5:11 .62:0"], y=gay["y"], **sting(".1:30 .2:-16 .32:36 .44:-10 .6:0", 0.02), rump=".1:6 .22:-5 .34:6 .5:0", lid=".08:0 .13:.6 .5:.6 .58:0", an3=".1:-12 .24:10 .38:-10 .54:0", af3=".12:-12 .26:10 .4:-10 .56:0")
    big = laugh(0.42, 0.98, 1.7, 0.12)
    do("trionfa", chest=[big["chest"], ".12:6 .34:-7 .9:-6 1.06:0"], head=[big["head"], ".12:8 .34:-14 .5:12 .92:13 1.06:0"], y=[big["y"], ".12:-8 .34:4 .9:3 1.06:0"], rear=".12:-8 .34:10 .9:9 1.06:0", an1=".12:10 .34:-52 .9:-60 1.05:0", an2=".34:14 .9:18 1.04:0", an3=".34:-40 .9:-46 1.05:0", af1=".12:10 .36:-72 .9:-80 1.06:0", af2=".36:16 .9:20 1.04:0", af3=".36:-44 .9:-50 1.05:0", **sting(".12:40 .28:-70 .46:90 .64:-60 .82:60 1.04:0", 0.03), rump=".12:8 .28:-14 .46:12 .64:-10 .82:8 1.0:0", lid=".4:0 .46:.6 .94:.6 1.02:0")
    do("sussulta", head="^.05:-14 .14:-12 .4:0", y="^.05:3 .14:0", **sting("^.05:-46 .16:44 .3:-12 .44:0", 0.012), rump=".06:-10 .18:8 .32:0", lid=".08:0 .12:1 .2:0", an3=".06:-24 .18:12 .32:0", af3=".06:-24 .18:12 .32:0", chest=".05:-4 .2:0")
    return made
