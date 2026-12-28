"""La scena dell'evoluzione, le talpe: come si raccolgono dentro la pietra e come ne escono.

Ciottolo torna un sasso: la testa rientra, le zampone si chiudono davanti al muso. Scavino pianta la trivella e si affonda nella terra
smossa. Esce scrollandosi di dosso i cocci, e i cristalli gli schizzano su. Drusore non si muove: i cristalli crescono uno a uno,
e solo alla fine apre gli occhi."""

import rig_mole
from rig_ferret_evolve import EMERGE, GATHER
from rig_float import EVEN, both
from rig_four import act


def sprout(name, at, less=0.97):
    """Un cristallo che spunta: quasi niente fino a quel momento, poi cresce di scatto, un filo troppo, e si assesta."""
    return both(name, f"0:-{less} {at:.2f}:-{less} {at + 0.13:.2f}:.12 {at + 0.24:.2f}:0", EVEN)


def pebble(r):
    """Ciottolo: annusa in giro, un dondolio, poi dentro tutto."""
    return act(r, 1.0, None, x=".14:-3 .3:3 .5:-2 .62:0 1.0:0", rear=".14:6 .3:0 .44:4 .56:0", kneel=".3:5 .44:0 .62:7 .74:4 1.0:4", y=".5:0 .64:-6 .74:-4 1.0:-4", head=".12:-8 .28:6 .4:-4 .62:15 .74:12 1.0:12", nod=".45:0 .64:13 1.0:12",
               reach=".4:0 .64:-15 1.0:-14", snout=".1:-12 .2:4 .3:-10 .42:4 .64:-20 1.0:-18", snout_lungo=".5:0 .66:-.15 1.0:-.15", squash=".58:0 .66:.05 .76:.03 1.0:.03", quill_top=".14:10 .3:-8 .64:-20 .78:-13 1.0:-14", quill_back=".14:-10 .3:8 .64:18 .78:12 1.0:12",
               fringe=".3:-8 .64:14 1.0:8", fn_x=".4:0 .66:4 1.0:4", fn_y=".4:0 .66:30 1.0:30", fn_g=".4:0 .66:-10 1.0:-10", ff_x=".46:0 .72:-14 1.0:-14", ff_y=".46:0 .72:34 1.0:34", ff_g=".46:0 .72:-10 1.0:-10", hn_g=".3:8 .64:-20 1.0:-20")


def burrow(r):
    """Scavino: punta la trivella, gira, e si pianta a terra a testa bassa, le zampe larghe."""
    clip = act(r, 1.0, None, x=".16:-7 .36:5 .6:7 1.0:7", rear=".16:7 .32:0", kneel=".16:0 .38:9 .6:13 1.0:13", y=".3:0 .5:-9 .66:-15 .76:-13 1.0:-13", head=".16:-13 .38:12 .62:19 1.0:18", nod=".3:0 .62:9 1.0:9", reach=".16:-6 .4:4 1.0:0",
               fn_x=".36:0 .56:12 1.0:12", fn_y=".32:0 .44:12 .56:0 1.0:0", ff_x=".44:0 .64:10 1.0:10", ff_y=".4:0 .52:12 .64:0 1.0:0", hn_x=".5:0 .7:-7 1.0:-7", crest=".16:10 .5:-14 1.0:-14", ruff=".16:8 .5:-10 1.0:-10",
               c1=".5:0 .74:-12 1.0:-12", c2=".5:0 .76:-10 1.0:-10", c3=".5:0 .78:-8 1.0:-8", c4=".5:0 .8:9 1.0:9", c5=".5:0 .82:14 1.0:14", c6=".5:0 .8:8 1.0:8", squash=".6:0 .7:.04 1.0:.03")
    return rig_mole.spin(clip, 0.2, 0.78) or clip


def shake_off(r):
    """Scavino esce: spinge con la schiena, si impenna, e si scrolla i cocci come un cane."""
    clip = act(r, 1.1, None, x="0:3 .12:4 .3:-6 .6:-2 1.1:0", y="0:-15 .1:-17 .24:6 .34:4 .46:-6 .56:0 1.1:0", kneel="0:11 .1:12 .22:0", rear=".14:0 .27:12 .38:8 .48:0", head="0:16 .12:18 .27:-16 .42:-6 .5:9 .57:-9 .64:8 .71:-7 .78:4 .9:0", nod="0:7 .2:0",
               front=".16:0 .26:.8 .38:.5 .47:0", squash="0:.04 .12:.05 .26:-.04 .46:.05 .56:0", crest="0:-14 .27:16 .5:-10 .6:8 .8:0", ruff="0:-10 .27:14 .5:-12 .58:12 .66:-10 .74:8 .9:0",
               **sprout("c1", 0.17, 0.6), **sprout("c2", 0.21, 0.6), **sprout("c6", 0.25, 0.6), **sprout("c3", 0.28, 0.6), **sprout("c4", 0.32, 0.6), **sprout("c5", 0.36, 0.6),
               c1=".5:6 .57:-6 .64:5 .71:-5 .8:0", c3=".52:4 .59:-4 .66:4 .73:-3 .82:0", c5=".5:-6 .57:6 .64:-5 .71:5 .8:0", hn_x="0:-6 .3:-4 .5:0")
    return rig_mole.spin(clip, 0.2, 0.62) or clip


def grow(r):
    """Drusore esce: fermo come una roccia, gli occhi chiusi; i cristalli gli crescono addosso uno a uno. Poi apre gli occhi."""
    return act(r, 1.3, None, y="0:-10 .5:-9 .84:-4 .96:3 1.1:0", kneel="0:7 .6:6 .9:0", head="0:9 .1:9 .2:7 .7:7 .86:9 1.0:-7 1.16:0", nod="0:6 .8:5 .98:0", x="0:2 .8:2 1.0:-2 1.2:0", lid="0:1 .86:1 .95:0", squash="0:.03 .8:.02 .96:-.02 1.1:0", ruff="0:-6 .9:-6 1.02:8 1.18:0",
               **sprout("c1", 0.12), **sprout("c2", 0.2), **sprout("c6", 0.28), **sprout("c3", 0.34), **sprout("c4", 0.42), **sprout("c5", 0.5), puff="0:0 .12:.012 .22:0 .34:.012 .46:0 .7:.02 .84:0")
