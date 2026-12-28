"""La scena dell'evoluzione, le tartarughe: il metallo le chiude, e loro lo aiutano.

Ferruga si tira dentro come sanno fare le tartarughe. Elmuga si spegne: i martinetti scendono una tacca per volta, clic, clic, e la
luce dell'occhio si abbassa. Esce riaccendendosi a scatti. Fortezzuga viene su coi pistoni, i portoni chiusi; poi li spalanca e
li richiude: la tagliola funziona."""

from rig_ferret_evolve import EMERGE, GATHER
from rig_turtle import act


def shut_in(r):
    """Ferruga: un morso all'aria, poi testa e coda dentro e giu' di pancia."""
    d = r.down
    return act(r, 1.0, None, x=".14:-3 .5:3 1.0:3", y=f".12:3 .3:0 .52:{-d - 1:.1f} .6:{-d + 3:.1f} .7:{-d:.1f} 1.0:{-d:.1f}", reach=".12:6 .3:-4 .56:-18 1.0:-17", head=".12:-9 .3:3 .56:10 1.0:9", nod=".4:0 .6:4 1.0:4", shut=".06:-1 .16:1 .24:-.6 .36:1 1.0:1", lid=".4:0 .54:.6 .7:1 1.0:1",
               tail=".14:14 .5:-20 .66:-14 1.0:-15", squash=".48:0 .54:.05 .64:.02 1.0:.02", crest=".14:12 .5:-14 1.0:-12")


def power_down(r):
    """Elmuga: scende a scatti, la bocca si chiude di colpo, l'occhio si spegne in tre volte."""
    d = r.down
    return act(r, 1.0, None, y=f"^.18:{-d * 0.3:.1f} ^.36:{-d * 0.62:.1f} ^.54:{-d:.1f} .6:{-d + 2:.1f} .66:{-d:.1f} 1.0:{-d:.1f}", head="^.1:-7 ^.28:0 ^.46:5 ^.66:9 1.0:9", reach="^.46:-6 ^.66:-10 1.0:-10", shut="^.1:-1.4 ^.28:1 1.0:1", lid="^.3:.35 ^.5:.7 ^.72:1 1.0:1",
               tail="^.1:16 ^.36:4 ^.54:-12 1.0:-12", squash=".52:0 .57:.04 .66:0 1.0:0")


def power_up(r):
    """Elmuga esce: l'occhio sfarfalla, i martinetti la alzano a scatti troppo su, la bocca prova due morsi, si assesta."""
    d = r.down
    return act(r, 1.05, None, y=f"0:{-d:.1f} .16:{-d:.1f} ^.26:{-d * 0.6:.1f} ^.38:{-d * 0.2:.1f} ^.5:6 .62:6 ^.72:0", head="0:9 .2:9 ^.3:4 ^.5:-12 .62:-12 ^.72:-3 ^.84:0", reach="0:-10 ^.38:-4 ^.5:4 ^.72:0", shut="0:1 ^.5:-1.6 ^.6:1 ^.7:-1.4 ^.8:1 ^.92:0",
               lid="0:1 ^.1:.3 ^.16:1 ^.24:.1 ^.3:.8 ^.38:0", tail="0:-14 ^.3:-14 ^.42:12 ^.54:32 ^.66:-14 ^.78:14 ^.9:0", squash="0:.02 .2:0")


def raise_gates(r):
    """Fortezzuga esce: i pistoni la portano su piano, i portoni chiusi, l'esca spenta giu'; la bocca si apre tutta, resta, e scatta."""
    d = r.down
    return act(r, 1.35, None, y=f"0:{-d:.1f} .1:{-d - 1:.1f} .5:-2 .58:2 .66:0 .94:3 1.02:-6 1.12:0", head="0:7 .5:4 .66:-3 .8:-12 .94:-12 1.02:7 1.16:0", reach="0:-8 .5:-4 .7:4 .94:6 1.02:-3 1.16:0", shut="0:1 .58:1 .78:-.2 .95:-.2 1.01:1 1.12:1 1.26:0", lid="0:1 .5:1 .6:0",
               lure1="0:16 .5:14 .72:-30 .9:-38 1.02:22 1.16:-8 1.28:0", lure2="0:8 .6:6 .8:-14 1.04:14 1.2:0", lure3="0:0 .7:-24 .86:14 1.06:28 1.18:-12 1.3:0", tail="0:-14 .5:-8 .7:10 .94:12 1.03:-8 1.18:3 1.3:0", squash="0:.03 .1:.05 .5:0 1.0:0 1.04:.04 1.14:0")
