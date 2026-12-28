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
    do("morde", rear=".12:-6 .34:-20 .42:-22 .47:-33 .58:-29 .65:-35 .76:-30 1.02:0", y=".12:-4 .34:-10 .47:-16 .58:-12 .65:-17 .76:-12 1.0:0", x=".3:-6 .41:-8 .47:14 .58:9 .65:17 .78:11 1.02:0", head=".12:-3 .34:-17 .47:-26 .58:-22 .65:-27 .78:-20 .95:0", reach=".34:5 .72:6 1.0:0", **sting(".12:14 .28:-84 .38:-96 .46:176 .54:70 .59:46 .65:186 .74:150 .9:-26 1.08:0", 0.012), **longer(".36:-.08 .46:.42 .54:.06 .59:0 .65:.44 .74:.12 .9:0"), rump=".34:-18 .46:20 .58:4 .65:20 .85:-6 1.0:0", **arms(".34:26 .47:36 .72:32 1.0:0"), an3=".34:14 .47:-22 .72:-14 .95:0", af3=".34:14 .47:-22 .72:-14 .95:0", lid=".3:.35 .7:.35 .85:0", hf_x=".36:0 .46:16 .8:16 .98:0", hf_y=".34:0 .41:6 .46:0 .82:0 .9:6 .98:0")
    # Piomba: si abbassa piano, piano... e sparisce verso l'alto, senza rincorsa, dritto come un palo. Atterra accucciato e la coda si pianta davanti.
    do("piomba", y=".26:-36 .31:-37 .42:36 .54:52 .67:-28 .74:-24 .9:-32 1.24:0", x=".3:-6 .54:10 .68:22 .95:17 1.28:0", rear=".26:-18 .36:5 .55:3 .68:-30 .8:-25 .92:-27 1.24:0", back=".3:0 .34:1 .65:1 .67:0", hn_g=".3:0 .42:40 .58:20 .66:0", hf_g=".3:0 .42:44 .58:24 .66:0", hn_y=".32:0 .46:-6 .6:16 .67:0", hf_y=".32:0 .46:-4 .6:20 .67:0", head=".26:12 .42:-6 .56:14 .68:-10 .92:-10 1.2:0", chest=".26:8 .4:-5 .68:7 .92:6 1.2:0", an1=".26:54 .32:56 .42:32 .55:26 .67:-70 .92:-64 1.2:0", af1=".26:50 .32:54 .42:32 .55:0 .64:-78 .67:-78 .92:-62 1.2:0", an2=".55:0 .67:38 .92:34 1.1:0", af2=".55:0 .67:8 .92:8 1.1:0", an3=".42:14 .55:10 .67:-66 .92:-60 1.15:0", af3=".42:14 .55:10 .67:-32 .92:-30 1.15:0", **sting(".26:50 .3:54 .42:-130 .56:-104 .69:176 .78:142 .9:158 1.12:-24 1.32:0", 0.012), **longer(".3:0 .4:.2 .52:0 .6:0 .69:.44 .78:.24 .9:.3 1.05:0"), rump=".26:12 .42:-26 .69:20 .9:16 1.15:0", lid=".18:.5 .3:.5 .36:0")
    # Soffia: la coda si carica dietro la schiena, trema, e frusta sopra la testa: le spine partono dalla punta. Lui inclina la testa per lasciarle passare.
    do("soffia", **sting(".12:22 .25:-128 .31:-136 .36:134 .43:56 .5:104 .57:72 .68:30 .86:-20 1.02:0", 0.012), tail4_y=".2~.32:0:2:.03", **longer(".24:-.06 .3:-.08 .36:.42 .44:.05 .5:.16 .6:0"), rump=".25:-26 .31:-28 .36:24 .56:12 .85:0", head=".12:4 .26:-10 .32:-10 .37:22 .56:20 .8:0", reach=".28:-3 .37:6 .56:5 .8:0", rear=".12:-3 .25:9 .31:11 .37:-19 .56:-14 .85:0", y=".25:-8 .31:-9 .37:-15 .56:-12 .85:0", x=".28:-8 .37:9 .56:7 .88:0", chest=".28:-4 .37:6 .56:4 .8:0", **arms(".26:-22 .32:-24 .38:32 .56:24 .72:-6 .9:0"), an3=".28:-20 .4:20 .6:-6 .8:0", af3=".28:-20 .4:20 .6:-6 .8:0", hf_x=".32:0 .37:10 .7:10 .84:0", hf_y=".31:0 .34:5 .37:0 .72:0 .78:5 .84:0", lid=".34:0 .38:.5 .56:.5 .7:0")
    # Posa: si accovaccia lento e con un dito disegna qualcosa per terra; la coda sta su, di guardia.
    do("posa", rear=".12:-6 .34:-31 .62:-33 .9:-5 1.08:0", y=".34:-21 .62:-23 .9:-4 1.08:0", chest=".34:10 .62:11 .9:0", head=".34:-20 .62:-22 .9:0", af1=".14:-20 .34:-94 .42:-104 .5:-94 .58:-104 .66:-96 .88:-6 1.05:0", af2=".34:34 .42:42 .5:32 .58:42 .66:34 .85:0", af3=".34:10 .42:-6 .5:14 .58:-6 .66:10 .85:0", an1=".34:-46 .62:-48 .9:0", an2=".34:-4 .62:-4 .85:0", **sting(".34:44 .62:52 .9:-8 1.08:0", 0.04), rump=".34:16 .62:18 .9:0", lid=".34:.35 .62:.35 .76:0")
    # Chiama: apre le braccia, piano, come per un abbraccio. La coda sale dritta e fa il verso del serpente a sonagli.
    do("chiama", an1=".12:8 .34:-34 .86:-58 1.05:6 1.2:0", an2=".34:10 .86:22 1.05:0", an3=".34:-20 .86:-46 1.05:6 1.2:0", af1=".12:8 .36:-48 .86:-78 1.06:6 1.2:0", af2=".36:14 .86:28 1.06:0", af3=".36:-24 .86:-56 1.06:6 1.2:0", rear=".12:-6 .34:6 .86:12 1.05:-3 1.2:0", y=".12:-5 .34:2 .86:5 1.05:-3 1.2:0", chest=".34:-4 .86:-7 1.05:0", head=".12:6 .34:4 .86:12 1.05:0", **sting(".12:20 .34:-34 .86:-44 1.05:12 1.2:0"), tail4_y=".3~.92:0:2:.018", tail4_x=".3~.92:0:2:.019", rump=".34:-10 .86:-14 1.05:0", lid=".12:.6 .3:.6 .4:0")
    # Incita: ti chiama con un dito. Vieni. Vieni. E ride.
    do("incita", af1=".2:-60 .5:-66 1.1:-60 1.36:0", af2=".2:-10 .5:-14 1.1:-10 1.34:0", af3=".2:-40 .34:34 .46:-40 .6:34 .72:-40 .86:-10 1.1:0 1.3:0", rear=".2:-6 .8:-8 1.0:-4 1.36:0", x=".2:3 .8:4 1.3:0", y=[".2:-4 .8:-5 1.3:0", laugh(0.84, 1.26)["y"]], chest=laugh(0.84, 1.26)["chest"], head=[".2:8 .34:12 .46:7 .6:13 .72:8 .84:12 1.2:12 1.4:0", laugh(0.84, 1.26)["head"]], **sting(".2:20 .34:44 .46:16 .6:46 .72:20 .9:60 1.1:50 1.4:0", 0.03), rump=".34:5 .46:-3 .6:5 .72:-3 .9:6 1.3:0", an3=wave(4.0, 0.0, 2), lid=".2:0 .3:.35 .8:.35 .9:.6 1.2:.6 1.32:0")
    # Colpito: la testa va via col colpo. Il corpo no. La testa torna, adagio. La coda invece si e' offesa.
    do("colpito", 1.15, head="^.05:-40 .16:-32 .5:-29 ^.6:7 .7:-3 .82:0", reach="^.05:-8 .5:-5 .62:0", chest=".06:-8 .3:-4 .7:0", x="^.06:-18 .2:-15 .5:-13 .95:0", rear=".06:10 .2:4 .5:3 .7:0", y=".06:3 .2:-6 .5:-4 .7:0", **sting(".06:-64 .18:84 .3:-46 .42:58 .56:-24 .72:22 .88:-6 1.02:0", 0.014), rump=".08:-20 .2:18 .34:-12 .5:8 .7:0", **arms(".07:-42 .2:22 .34:-10 .48:4 .6:0"), an3=".08:-34 .22:26 .36:-12 .5:0", af3=".08:-34 .22:26 .36:-12 .5:0", lid=".04:.8 .14:.8 .22:0")
    # Schiva: la coda si pianta dietro e lo tira via, rigido come un palo, coi talloni che strisciano; e poi lo rimanda al suo posto.
    # Balza: la coda fa da molla: spinge per terra e lui parte dritto in su, senza cambiare faccia.
    do("schiva", x="^.1:-30 .17:-39 .3:-37 .5:0", back="0:1 .52:1 .55:0", hn_g=".03:0 .1:-9 .28:-6 .36:7 .5:0", hf_g=".03:0 .1:-9 .28:-6 .36:7 .5:0", rear=".04:-5 .1:17 .28:14 .38:-9 .53:0", y=".05:-9 .16:-14 .3:-12 .5:0", head=".05:4 .1:-15 .28:-13 .38:9 .53:0", **sting(".05:20 .12:-150 .3:-140 .42:40 .54:0", 0.008), **longer(".04:0 .12:.24 .3:.2 .4:0"), rump=".05:6 .12:-26 .3:-22 .42:8 .54:0", **arms(".04:0 .11:-46 .28:-34 .4:20 .53:0"), an3=".1:-26 .22:12 .4:-10 .53:0", af3=".1:-26 .22:12 .4:-10 .53:0")
    do("balza", y="0:-34 .09:10 .2:36 .3:28 .42:-28 .5:-14 .62:0", back="0:0 .05:0 .07:1 .37:1 .42:0", hn_g=".05:0 .15:30 .34:10 .42:0", hf_g=".05:0 .15:34 .34:14 .42:0", hn_y=".06:0 .2:12 .36:0", hf_y=".06:0 .2:18 .36:0", rear="0:-14 .1:4 .3:0 .43:-15 .6:0", head="0:10 .1:-4 .3:-2 .43:10 .58:0", **sting("0:-120 .05:-150 .14:-170 .24:-90 .33:-20 .43:96 .53:-16 .66:0", 0.01), **longer("0:-.1 .08:.4 .18:.1 .3:0"), rump="0:-20 .08:-28 .24:-8 .43:16 .58:0", **arms("0:-16 .1:22 .3:12 .43:-24 .6:0"), an3="0:0 .1:18 .43:-26 .6:0", af3="0:0 .1:18 .43:-26 .6:0")
    # Cade: in ginocchio, dritto. Il sorriso non cambia. Dondola... e viene giu' di faccia, tutto intero. La coda gli crolla addosso per ultima, un pezzo alla volta.
    do("cade", y=".07:3 .3:-34 .34:-41 .4:-38 .46:-41 .56:-30 .64:-28 .72:-46 .78:-41 .84:-49 1.0:-49", x=".07:-8 .34:-2 .5:-6 .72:22 1.0:24", rear=".07:10 .3:0 .42:4 .5:8 .58:0 .7:0 1.0:0", roll=".5:0 .58:12 .72:88 .78:80 .84:86 1.0:86", tumble=".52:0 .66:1 1.0:1", front=".52:0 .66:1 1.0:1", back=".52:0 .66:1 1.0:1", chest=".07:-8 .36:4 .5:-4 .72:-6 1.0:-4", head=".07:-26 .2:6 .34:12 .42:-2 .52:-8 .7:-22 .78:-8 .86:-14 1.0:-14", hn_x=".1:0 .3:-42 .56:-42 .72:-12 1.0:-12", hf_x=".12:0 .32:-34 .56:-34 .72:0 1.0:0", hn_y=".1:0 .2:14 .3:7 .56:12 .64:12 .76:-46 1.0:-48", hf_y=".12:0 .22:14 .32:7 .56:12 .7:14 1.0:14", hn_g=".1:0 .3:44 .56:44 .72:20 1.0:20", hf_g=".12:0 .32:44 .56:44 .72:24 1.0:24", **sting(".08:-60 .2:40 .34:-40 .5:30 .64:-60 .76:-20 .84:20 .92:60 1.0:60", 0.02), rump=".08:-16 .34:12 .5:-6 .8:10 1.0:10", an1=".08:-26 .34:8 .5:-10 .7:-40 .78:-16 1.0:-16", an2=".34:0 .5:-10 .74:10 1.0:10", an3=".1:-26 .36:18 .5:-6 .76:-20 1.0:-20", af1=".08:-26 .36:8 .48:-12 .57:30 .67:62 .8:8 1.0:6", af2=".34:0 .5:-10 .74:24 1.0:24", af3=".1:-26 .38:18 .52:-6 .76:-10 1.0:-10", lid=".04:.7 .12:0 .72:0 .84:.6 .93:1 1.0:1")
    # Si rialza: la prima a svegliarsi e' la coda: si alza, si guarda intorno, lo tocca sulla testa: su. E lui si alza, sorridendo.
    made["si_rialza"] = rise(r, made["cade"], 1.6, (0.72, 1.12), **sting(".1:0 .36:-150 .46:-120 .54:-150 .62:-30 .68:-60 .76:-24 1.12:-18 1.4:0", 0.02), rump=".2:0 .36:-14 .6:4 .7:0", lid=".62:0 .67:-1 1.1:-1 1.12:0", head=".6:0 .68:-22 .8:-26 1.0:-14 1.2:0", chest=".7:0 .9:-10 1.1:-6 1.3:0", rear=".72:0 .95:6 1.12:4 1.3:0", y=".8:0 .95:3 1.15:3 1.28:-3 1.42:0", af1=".72:0 .84:50 1.0:10 1.2:-6 1.4:0", hn_y=".76:0 .9:12 1.05:4 1.14:0", hf_y=".84:0 .98:12 1.1:4 1.2:0", an3=".8:0 1.0:14 1.2:-8 1.4:0", af3=".8:0 1.0:14 1.22:-8 1.42:0")
    # Stanco: curvo, si appoggia alla coda come a un bastone; scivola giu', e lei lo rimette su. Impaurito: si fa piccolo sotto la coda che trema; sbircia. Pronto: basso, la coda gia' sopra la testa, che fa finta di pungere.
    do("stanco", 3.4, loop=True, y="0:-13 1.5:-20 2.0:-21 2.35:-7 2.6:-12", rear="0:-13 1.5:-24 2.0:-25 2.35:-6 2.65:-13", chest="0:8 1.5:13 2.0:13 2.35:4 2.7:8", head="0:12 1.5:24 2.0:25 2.3:8 2.7:12", lid="0:.4 1.3:.95 2.05:1 2.25:.1 2.7:.4", an1="0:-6 1.5:-22 2.0:-22 2.4:4 2.8:-6", af1="0:-8 1.5:-44 2.0:-44 2.42:2 2.8:-8", an2=-12.0, af2=-16.0, an3=wave(5.0, 0.1, 2), af3=wave(5.0, 0.3, 2), **sting("0:-150 1.5:-128 2.0:-128 2.3:-172 2.7:-150", 0.05), rump="0:-12 1.5:-6 2.0:-6 2.3:-20 2.7:-12")
    do("teme", 1.2, loop=True, x=lambda p: -10.0 + 1.5 * np.sin(TAU * 14 * p), y="0:-34 .55:-34 .64:-26 1.02:-26 1.12:-34", rear="0:-8 .55:-8 .64:-2 1.02:-2 1.12:-8", chest=11.0, head="0:12 .55:12 .62:-4 .8:-4 .86:6 1.02:6 1.12:12", reach=-6.0, an1=lambda p: -30.0 + 3.0 * np.sin(TAU * 14 * p), an2=-74.0, an3=26.0, af1=lambda p: -38.0 - 3.0 * np.sin(TAU * 14 * p), af2=-62.0, af3=26.0, lid="0:.9 .55:.9 .6:0 1.02:0 1.1:.9", **snake(7.0, 7, 104.0, 0.12), rump=16.0)
    do("pronto", 1.4, loop=True, y="0:-15 .3:-17 .62:-13 1.0:-20 1.12:-20", rear="0:-15 .3:-17 .62:-13 1.0:-22 1.12:-22", head="0:-13 .3:-15 .62:-11 1.0:-19 1.12:-19", reach=5.0, chest=3.0, x="0:0 .62:-3 1.02:8 1.12:8", an1=-14.0, af1=-20.0, an2=-14.0, af2=-14.0, an3=wave(16.0, 0.0, 3, -12.0), af3=wave(16.0, 0.3, 3, -12.0), **sting("0:58 .3:78 .62:34 .86:20 1.0:118 1.1:104 1.26:50", 0.012), rump="0:8 .3:10 .62:2 1.0:16 1.2:8", lid=.3)
    # Contento: ride. Vinto: ride di piu', si apre, e la coda fa un giro da ballerina.
    gay = laugh(0.06, 0.52, 2.4, 0.115)
    do("esulta", chest=gay["chest"], head=[gay["head"], ".1:10 .5:11 .62:0"], y=gay["y"], **sting(".1:50 .2:-44 .32:62 .44:-36 .54:12 .64:0", 0.02), rump=".1:6 .22:-5 .34:6 .5:0", lid=".08:0 .13:.6 .5:.6 .58:0", an3=".1:-12 .24:10 .38:-10 .54:0", af1=".04:0 .15:-88 .5:-86 .63:0", af2=".04:0 .15:-34 .5:-34 .62:0", af3=".08:-20 .16:40 .5:40 .62:0", rear=".08:-6 .16:5 .5:4 .62:0")
    big = laugh(0.42, 0.98, 1.7, 0.12)
    do("trionfa", chest=[big["chest"], ".12:6 .34:-7 .9:-6 1.06:0"], head=[big["head"], ".12:8 .34:-14 .5:12 .92:13 1.06:0"], y=[big["y"], ".12:-8 .34:4 .9:3 1.06:0"], rear=".12:-8 .34:10 .9:9 1.06:0", an1=".12:10 .34:-52 .9:-60 1.05:0", an2=".34:14 .9:18 1.04:0", an3=".34:-40 .9:-46 1.05:0", af1=".12:10 .36:-72 .9:-80 1.06:0", af2=".36:16 .9:20 1.04:0", af3=".36:-44 .9:-50 1.05:0", **sting(".12:40 .28:-70 .46:90 .64:-60 .82:60 1.04:0", 0.03), rump=".12:8 .28:-14 .46:12 .64:-10 .82:8 1.0:0", lid=".4:0 .46:.6 .94:.6 1.02:0")
    do("sussulta", head="^.05:-14 .14:-12 .4:0", y="^.05:3 .14:0", **sting("^.05:-46 .16:44 .3:-12 .44:0", 0.012), rump=".06:-10 .18:8 .32:0", lid=".08:0 .12:1 .2:0", an3=".06:-24 .18:12 .32:0", af3=".06:-24 .18:12 .32:0", chest=".05:-4 .2:0")
    return made
