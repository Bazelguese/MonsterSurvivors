"""Incudone: un'incudine. Tutto quello che fa e' peso: si alza piano, resta un attimo appeso, e cade. Non ondeggia, non
rimbalza, non si scansa: quando tocca terra si ferma e basta, e a tremare sono le pinne. I due reattori servono solo a
tirarlo su, e si sente la fatica: spingono a lungo, tacciono, spingono ancora. Chi lo colpisce fa male a se stesso."""

import numpy as np

from rig_float import afloat, stride
from rig_four import TAU, book, later, rise
from rig_moves import wave
from rig_shark_jet import jet, jets, settle


def ring_out(at, much=2.4, long=0.32, step=0.03):
    """Le lamiere che tremano dopo un colpo, sempre meno."""
    words, k = [f"{at:.2f}:0"], 0
    while at + step * (k + 1) < at + long:
        words.append(f"{at + step * (k + 1):.3f}:{much * (1 - step * k / long) * (1 if k % 2 else -1):.2f}")
        k += 1
    return " ".join(words + [f"{at + long:.2f}:0"])


def clips(r):
    made, do = book(r)
    blades = lambda text: {"fin": text, "fin_far": later(text, 0.02) if isinstance(text, str) else text, "vent": text}
    clang = lambda at, much=2.4, long=0.32: {"sail": ring_out(at, much, long), "tail": ring_out(at + 0.03, 1.6 * much, long + 0.06)}
    # Fermo: i reattori lo tengono su a fatica: spinta lunga, sale; tacciono, cala. La testa non si muove: ti guarda.
    do("fermo", 5.6, loop=True, y="0:0 .5:-1 2.0:7 2.6:7 3.4:-3 4.0:-4 5.0:0", roll="0:0 2.0:-1.5 2.8:0 3.5:1.5 4.4:0", head="0:0 2.0:1.5 3.5:-1.5 4.6:0", **jets("0:.1 .4:.4 1.8:.5 2.2:-.6 2.6:-.8 3.4:-.8 3.8:.6 4.3:.2 5.0:.05", 0.05), lid="2.5:0 2.62:1 2.85:1 3.0:0", c1=wave(1.2, 0.1, 1), tail=wave(3.0, 0.2, 1), **blades(wave(1.5, 0.3, 1)))
    # Va come una nave: dritto, il muso basso, una spinta alla volta.
    do("cammina", 2.0, loop=True, roll=wave(1.0, 0.1, 1, 3.0), y=wave(2.5, 0.0, 1), x="0:0 .3:4 1.0:0", head=-2.0, c1=wave(1.5, 0.2, 1), tail=wave(5.0, 0.3, 1), **jets("0:.1 .12:1.1 .5:.6 1.2:.1"), **blades(-4.0))
    do("corre", 1.0, loop=True, roll=wave(0.8, 0.1, 1, 6.0), y=wave(2.0, 0.0, 1), x=wave(1.5, 0.0, 1, 2.0), head=-4.0, c1=wave(1.0, 0.2, 1), tail=wave(4.0, 0.3, 1), **jets(wave(0.2, 0.0, 2, 0.9)), **blades(-8.0))
    do("galoppa", 0.6, loop=True, roll=wave(0.6, 0.1, 1, 9.0), y=lambda p: 0.8 * np.sin(TAU * 4 * p), x=3.0, head=-6.0, c1=0.0, tail=wave(2.5, 0.3, 2), **jets(wave(0.2, 0.0, 3, 1.4)), lid=0.3, **blades(-12.0))
    # Colpisce: alza la testa come si alza un maglio, piano... sempre piu' piano... e la lascia andare. Una volta sola. Resta li'.
    do("morde", rear=".34:19 .41:20 .46:-8 .74:-6 1.0:0", neck=".34:-10 .41:-11 .46:13 .74:10 1.0:0", head=".34:-7 .41:-8 .46:9 .74:7 1.0:0", x=".34:-8 .41:-8 .46:13 .76:11 1.04:0", y=".34:7 .41:7 .46:-5 .74:-5 1.0:0", squash=".45:0 .48:.05 .56:0", lid=".34:.35 .44:.35 .47:1 .62:.6 .8:0", **jets(".1:.6 .34:.9 .38:-1.6 .7:-1.6 .82:.8 1.0:0"), c1=".34:-5 .46:4 .8:3 1.0:0", **clang(0.47, 3.0), fin=".34:8 .46:-8 .5:0", fin_far=".34:8 .46:-7 .5:0")
    # Piomba: i reattori lo portano su, su, si spengono. Resta appeso un istante, di piatto... e viene giu' di pancia, tutto intero. Non rimbalza.
    do("piomba", y=".12:-4 .3:3 .46:26 .56:29 .6:27 .68:-22 .9:-21 1.16:3 1.3:0", roll=".3:-7 .5:-3 .58:4 .68:0 1.0:0 1.12:-4 1.28:0", x=".3:-3 .68:4 .9:4 1.2:0", squash=".6:-.03 .67:-.06 .7:.13 .8:.05 .9:.05 1.05:0", neck=".58:-4 .68:6 .9:4 1.1:0", head=".3:4 .58:-3 .69:5 .9:3 1.1:0", lid=".5:0 .56:.6 .68:1 .84:1 .98:0", **jets(".1:.8 .28:1.7 .44:1.4 .5:-1.6 .9:-1.6 .98:1.9 1.15:1.0 1.35:0"), c1=".5:-5 .6:-8 .69:7 .8:2 1.0:0", **clang(0.7, 4.0, 0.4), fin=".5:14 .62:22 .69:-10 .76:4 .84:0", fin_far=".5:10 .62:16 .69:-8 .76:3 .84:0")
    # Soffia: abbassa la testa come uno scudo e apre i reattori: non arretra di un palmo, e' l'aria che si sposta.
    do("soffia", neck=".24:9 .56:9 .85:0", head=".24:7 .34:9 .56:8 .85:0", dive=".24:4 .56:4 .9:0", y=[".24:-4 .56:-5 .9:0", ".34~.58:0:.8:.022"], x=".34:0 .38:-3 .56:-3 .9:0", **jets(".1:-.8 .28:-1.2 .35:2.0 .56:1.8 .66:-.6 .9:0"), tn=".24:-8 .36:16 .56:14 .8:0", tf=".24:-6 .36:14 .56:12 .8:0", lid=".2:.5 .6:.5 .75:0", c1=".36:-4 .56:-4 .8:0", sail=".34~.58:0:1.8:.028", tail=".34~.58:-4:2.5:.03", fin=".34~.58:3:1.6:.03", fin_far=".34~.58:3:1.6:.03", jaw=".3:0 .36:5 .56:5 .7:0")
    # Posa: si posa. Appoggia tutto il suo peso, aspetta, e quando si toglie qualcosa e' rimasto schiacciato li' sotto.
    do("posa", y=".16:6 .32:-19 .36:-20 .64:-20 .92:2 1.08:0", squash=".32:0 .36:.05 .5:.02 .64:.02 .8:0", roll=".16:-2 .34:0 .64:0 .85:-3 1.05:0", **jets(".12:.4 .2:-1.0 .32:-1.6 .6:-1.6 .7:1.6 .95:.3 1.1:0"), lid=".3:.3 .36:1 .58:1 .7:0", neck=".34:4 .64:4 .85:0", **clang(0.36, 1.6, 0.2), fin=".2:8 .34:-6 .42:0", fin_far=".2:6 .34:-5 .42:0")
    # Chiama: la testa batte sull'incudine che e' lui: tre rintocchi lenti, e dopo ognuno le lamiere suonano.
    do("chiama", neck=".1:-9 .26:9 .32:7 .44:-9 .54:9 .6:7 .72:-10 .84:11 .94:7 1.12:0", head=".1:-7 .26:8 .44:-7 .54:8 .72:-8 .84:9 .94:5 1.12:0", y=".1:3 .26:-3 .44:3 .54:-3 .72:4 .84:-5 1.0:-2 1.15:0", lid=".22:0 .27:1 .38:0 .5:0 .55:1 .66:0 .8:0 .85:1 1.0:0", **jets(".1:.4 .26:-.7 .44:.4 .54:-.7 .72:.6 .84:-.9 1.05:.3 1.2:0"), sail=[ring_out(0.27, 2.6, 0.15), ring_out(0.55, 2.6, 0.15), ring_out(0.85, 3.4, 0.3)], tail=[ring_out(0.3, 4.0, 0.14), ring_out(0.58, 4.0, 0.14), ring_out(0.88, 5.5, 0.3)], **blades(".26:3 .44:-2 .54:3 .72:-2 .84:4 1.1:0"))
    # Incita: si solleva e si lascia cadere sul posto. Basta questo.
    do("incita", y=".2:-5 .5:-7 .66:11 .74:12 .82:-20 1.0:-19 1.24:2 1.38:0", roll=".5:2 .68:-7 .76:-4 .82:0 1.1:0 1.24:-3 1.4:0", squash=".2:.02 .5:.03 .66:-.02 .8:-.03 .84:.1 .94:.03 1.1:0", **jets(".2:-.8 .48:-1.0 .56:1.9 .7:1.2 .75:-1.6 1.0:-1.6 1.1:1.2 1.3:.2"), neck=".2:4 .5:6 .68:-8 .83:7 1.0:4 1.2:0", head=".5:5 .68:-7 .83:7 1.0:3 1.2:0", lid=".2:.5 .5:.6 .6:0 .82:1 .98:1 1.1:0", **clang(0.84, 3.6, 0.36), jaw=".6:0 .68:7 .82:0", fin=".68:14 .83:-8 .92:0", fin_far=".68:10 .83:-6 .92:0")
    # Colpito: CLANG. Non si sposta: vibra. Poi gira gli occhi su chi e' stato.
    do("colpito", 0.95, x=[".05:-4 .3:-3 .6:0", ".06~.34:0:1.4:.02"], y=".06~.3:0:.9:.024", roll=".06:-2.5 .3:-1 .5:0", lid=".04:.7 .1:.7 .3:.45 .7:.45 .82:0", head=".06:-3 .34:-2 .44:6 .72:6 .88:0", neck=".44:3 .72:3 .88:0", **clang(0.05, 5.0, 0.5), **jets(".06:-.9 .2:.9 .4:0"), fin=ring_out(0.05, 4.0, 0.3), fin_far=ring_out(0.05, 3.5, 0.3))
    # Schiva: non schiva. Abbassa il martello e ci fa sbattere contro: un gradino in giu', secco.
    do("schiva", y="^.09:-13 .32:-13 .5:0", neck="^.09:12 .32:12 .48:0", head="^.09:10 .32:10 .48:0", x=".09:3 .32:3 .5:0", lid="^.09:1 .3:1 .4:0", **jets(".05:-1.4 .3:-1.4 .4:1.0 .52:0"), squash=".09:.05 .3:.04 .45:0", fin="^.1:-9 .3:-9 .46:0", fin_far="^.1:-8 .3:-8 .46:0", tail="^.1:-10 .3:-9 .48:0", sail=ring_out(0.12, 1.8, 0.18))
    do("balza", y="0:-9 .14:9 .26:11 .32:9 .42:-13 .54:-9 .64:0", squash="0:.05 .14:-.03 .42:.1 .52:.02 .62:0", roll="0:2 .14:-6 .3:2 .42:0", **jets("0:1.2 .1:1.8 .22:.4 .28:-1.4 .5:-1.0 .6:.4"), neck="0:4 .14:-4 .42:6 .56:0", lid=".36:0 .43:1 .54:0", tail="0:-5 .2:-8 .42:10 .5:-4 .6:0", fin="0:6 .2:10 .42:-8 .52:0", fin_far="0:5 .2:8 .42:-7 .52:0")
    # Cade: manca la corrente. I reattori muoiono, e lui smette di volare: giu', dritto, di colpo. Poi la testa si posa per ultima, piano.
    do("cade", **jets(".06:.8 .1:-.6 .15:.5 .2:-1.9 1.0:-1.9"), y=".08:3 .2:4 .34:-24 1.0:-24", roll=".08:-4 .2:-2 .34:0 1.0:0", x=".08:-4 .3:0 1.0:0", squash=".3:-.05 .35:.13 .46:.04 1.0:.05", neck=".2:-4 .35:3 .5:-3 .74:6 1.0:6", head=".08:-5 .2:-3 .35:5 .5:-6 .76:6 1.0:6", jaw=".5:3 .76:0 1.0:0", lid=".05:.8 .14:.2 .3:.2 .36:1 .46:.5 .78:1 1.0:1", c1=".2:-5 .36:6 .5:1 1.0:0", sail=ring_out(0.36, 4.5, 0.34), tail=[ring_out(0.38, 6.0, 0.36), ".36:0 .8:-6 1.0:-6"], fin=".2:16 .36:-6 .46:3 1.0:2", fin_far=".2:12 .36:-5 .46:2 1.0:2")
    # Si rialza: i reattori spingono a vuoto, a lungo, e lui niente; tremano le lamiere; poi si stacca, un dito alla volta.
    made["si_rialza"] = rise(r, made["cade"], 1.6, (0.62, 1.2), **jets(".12:0 .2:1.9 .34:1.5 .44:2.6 .62:3.0 .84:2.6 1.2:.8 1.45:0"), x=".26~.72:0:1.2:.022", y=[".26~.72:1:1.0:.026", ".7:0 1.2:5 1.45:0"], lid=".3:0 .46:-.5 .62:-.4 .8:0 1.2:0 1.27:1 1.36:0", sail=".26~.8:0:2.4:.028", tail=".26~.8:0:3.0:.03", neck=".5:0 .7:-9 1.0:-4 1.3:0", head=".5:0 .7:-8 1.0:-3 1.3:0", roll=".62:0 .8:-4 1.05:3 1.3:0", fin=".6:0 .8:10 1.1:-4 1.3:0", fin_far=".6:0 .8:8 1.1:-3 1.3:0")
    # Stanco: quasi per terra, i reattori a singhiozzo. Impaurito: chiuso dietro la testa, un blocco. Pronto: alto, fermo, sta per cadere.
    do("stanco", 4.0, loop=True, y="0:-9 .5:-10 .7:-4 1.6:-11 2.4:-12 2.7:-5 3.4:-9", roll=wave(1.0, 0.1, 1, 3.0), neck=wave(1.5, 0.1, 1, 6.0), head=wave(1.5, 0.2, 1, 6.0), lid="0:.5 1.4:.7 1.8:1 2.4:1 2.6:.4", **jets("0:-1.2 .45:-1.2 .55:1.2 .9:-1.0 2.4:-1.4 2.5:1.4 2.9:-.8"), tail=wave(2.0, 0.2, 1, -8.0), c1=-2.0, **blades(wave(1.5, 0.2, 1, 5.0)))
    do("teme", 1.2, loop=True, y=-13.0, x=lambda p: -4.0 + 0.4 * np.sin(TAU * 18 * p), neck=11.0, head=11.0, reach=-3.0, lid="0:.5 .5:.5 .56:1 .66:.5", squash=0.05, c1=4.0, tail=lambda p: 10.0 + 1.2 * np.sin(TAU * 15 * p), sail=lambda p: 1.0 * np.sin(TAU * 18 * p), **jets(-1.0), **blades(-10.0))
    do("pronto", 1.6, loop=True, y=wave(1.5, 0.0, 1, 10.0), roll=-4.0, neck=-7.0, head=-5.0, lid=0.35, **jets(wave(0.25, 0.0, 4, 1.1)), sail=lambda p: 0.5 * np.sin(TAU * 20 * p), c1=-3.0, tail=wave(2.0, 0.1, 1, -6.0), **blades(wave(1.0, 0.0, 1, 8.0)))
    # Contento: un colpo di testa, secco: approvato. Vinto: due, e il secondo fa tremare tutto.
    do("esulta", neck=".12:-12 .24:12 .36:9 .54:0", head=".12:-9 .24:10 .36:7 .54:0", y=".12:5 .24:-5 .36:-4 .54:0", lid=".2:0 .25:1 .4:1 .5:0", **jets(".1:.9 .22:-1.0 .36:.6 .55:0"), **clang(0.25, 3.0, 0.28), fin=".12:6 .25:-6 .34:0", fin_far=".12:5 .25:-5 .34:0")
    do("trionfa", neck=".12:-9 .24:10 .38:-12 .52:-14 .62:14 .82:10 1.04:0", head=".12:-7 .24:8 .38:-9 .52:-10 .62:11 .82:8 1.04:0", rear=".38:8 .54:15 .62:0", y=".12:4 .24:-4 .4:6 .54:12 .63:-19 .84:-18 1.04:0", squash=".6:-.03 .65:.1 .76:.03 .9:0", lid=".2:0 .25:1 .34:0 .58:0 .63:1 .84:1 .96:0", jaw=".4:0 .52:7 .62:0", **jets(".1:.9 .22:-.8 .32:1.2 .5:1.8 .56:-1.6 .82:-1.4 .92:1.2 1.06:0"), sail=[ring_out(0.25, 2.4, 0.16), ring_out(0.64, 4.0, 0.3)], tail=[ring_out(0.28, 3.5, 0.16), ring_out(0.66, 6.0, 0.32)], fin=".4:4 .54:14 .64:-8 .74:0", fin_far=".4:3 .54:10 .64:-6 .74:0")
    do("sussulta", y="^.06:-8 .3:-7 .55:0", neck=".07:7 .3:5 .5:0", head=".07:7 .3:5 .5:0", lid=".06:.8 .14:.8 .3:.3 .5:0", **jets(".05:-1.2 .2:.6 .4:0"), **clang(0.06, 3.0, 0.3))
    settle(made, 1.0)
    afloat(made, 14.0)
    return stride(made, cammina=120.0, corre=220.0, galoppa=380.0)
