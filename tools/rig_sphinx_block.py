"""Scolpino: un blocco di pietra con la testa e le zampe di un leoncino. La pietra non respira, non si piega e non molleggia:
o scivola, o si inclina su uno spigolo e ricade tutta intera, tonf. Di vivo ci sono la testa, che quando ha paura rientra nel
blocco, gli occhi, la coda, e quattro zampette che vanno svelte sotto."""

from rig_four import TAU, book, gait, rise, scaled
from rig_moves import wave

import numpy as np


def clips(r):
    d = r.down
    made, do = book(r)
    # Fermo: e' una statua. Chiude gli occhi, dorme; poi ne apre uno solo, controlla, e richiude.
    do("fermo", 6.0, loop=True, head="2.6:0 3.4:4 4.9:4 5.3:-3 5.6:0", nod="2.6:0 3.4:3 4.9:3 5.3:0", lid=".9:0 1.0:1 1.1:0 2.6:0 3.2:1 5.2:1 5.3:0", lid_near_lungo="4.0:0 4.12:-1 4.7:-1 4.8:0", ears="4.1:0 4.2:14 4.35:0 5.2:0 5.3:-12 5.5:0", tail="0:0 1.5:14 3.0:-4 4.2:-4 4.3:12 5.0:0")
    # Cammina: il blocco scorre dritto e in piano, come se il vento lo spingesse; le zampette fanno tutto il lavoro.
    made["cammina"] = gait(r, 0.5, (0.0, 0.5, 0.52, 0.02), 0.6, 20.0, 8.0, curl=16.0, x=wave(1.4, 0.0, 2), head=wave(1.6, 0.1, 2, -2.0), ears=wave(6.0, 0.0, 2, 6.0), tail=wave(9.0, 0.2, 1, 12.0))
    # Corre: pende in avanti, e gratta con lo spigolo davanti.
    made["corre"] = gait(r, 0.3, (0.0, 0.5, 0.52, 0.02), 0.44, 30.0, 11.0, curl=22.0, y=1.0, dive=wave(1.2, 0.0, 2, 4.0), x=wave(1.6, 0.0, 2), head=wave(2.4, 0.2, 2, -6.0), reach=3.0, ears=wave(8.0, 0.0, 2, 14.0), tail=wave(10.0, 0.2, 1, 20.0))
    # A tutta velocita': il blocco vola in piano, immobile, e sotto c'e' un turbine di zampe.
    made["galoppa"] = gait(r, 0.2, (0.0, 0.5, 0.52, 0.02), 0.32, 54.0, 14.0, curl=30.0, y=wave(1.0, 0.0, 2, 4.0), dive=3.0, head=-5.0, reach=4.0, nod=wave(1.2, 0.2, 2), ears=wave(5.0, 0.0, 2, 20.0), tail=wave(6.0, 0.2, 2, 26.0))
    # Colpisce col suo peso: si tira su sullo spigolo di dietro e lascia cadere quello davanti. Un rimbalzo, e basta.
    do("morde", x=".3:-5 .38:-4 .46:9 .8:8 1.05:0", rear=".12:0 .3:15 .39:17 .46:0 .53:5 .59:0 .64:1.5 .68:0", front=".12:0 .2:1 .44:1 .46:0 .47:0 .5:1 .57:1 .6:0", y=".45:0 .47:-4 .53:0 .59:-2 .66:0", head=".12:4 .3:8 .4:4 .47:10 .56:-4 .64:3 .75:0", nod=".45:0 .48:6 .56:0 .6:3 .68:0", lid=".38:0 .44:1 .6:1 .7:0", ears=".3:-14 .48:20 .56:-10 .7:0", tail=".3:-16 .4:-20 .48:30 .56:0 .62:14 .75:0")
    # Il salto: su dritto, gira appena, e viene giu' come un masso: le zampe spariscono sotto. Resta li', poi si rimette in piedi.
    do("piomba", y=f".22:-8 .3:-9 .42:3 .6:4 .68:{-d + 3} .73:{-d + 7} .77:{-d + 3} .98:{-d + 3} 1.2:0", x=".6:0 .68:4 1.0:4 1.2:0", rear=".3:0 .42:9 .56:-4 .66:0", front=".3:0 .36:1 .6:1 .67:0", back=".3:0 .36:1 .6:1 .67:0", fn_x=f".6:0 .68:{r.splay[0]} 1.0:{r.splay[0]} 1.18:0", ff_x=f".6:0 .68:{r.splay[1]} 1.0:{r.splay[1]} 1.18:0", hn_x=f".6:0 .68:{r.splay[2]} 1.0:{r.splay[2]} 1.18:0", hf_x=f".6:0 .68:{r.splay[3]} 1.0:{r.splay[3]} 1.18:0",
       head=".22:6 .42:-8 .6:-4 .69:12 .78:2 1.0:4 1.12:-5 1.25:0", nod=".66:0 .7:7 .8:2 1.1:0", lid=".55:0 .66:1 .9:1 1.0:0", ears=".42:16 .6:16 .7:-18 .8:6 .95:0", tail=".42:-20 .62:-24 .7:30 .8:6 1.1:0")
    # La scheggia: trema tutto finche' un pezzo non parte, e il contraccolpo lo sposta indietro. Lui non si scompone.
    do("soffia", x=".08~.32:0:2.2:.03 .345:-9 .5:-8 .9:0", front=".33:0 .35:.6 .5:.6 .7:0", back=".33:0 .35:.6 .5:.6 .7:0", rear=".33:0 .36:4 .48:0", head=".1:3 .3:5 .36:-10 .5:-6 .8:0", reach=".3:-7 .36:8 .55:5 .85:0", lid=".08:.6 .3:.7 .34:0", ears=".1~.3:0:5 .36:-18 .5:0", tail=".1~.32:10:7 .36:-20 .55:10 .8:0")
    # Si appoggia: scende piano, tutto pari, preme la terra con la pancia, e risale piano.
    do("posa", y=f".3:{-d + 5} .34:{-d + 2} .6:{-d + 2} .98:0", head=".3:6 .36:12 .6:10 .9:0", nod=".34:6 .6:6 .9:0", lid=".14:1 .66:1 .8:0", squash=".32:0 .36:.02 .46:0", tail=".3:-14 .37:12 .6:0", fn_x=".3:12 .62:12 .95:0", ff_x=".3:9 .62:9 .95:0", hn_x=".3:-6 .62:-6 .95:0", hf_x=".3:-5 .62:-5 .95:0")
    # Chiama: bussa. Tre colpi con lo spigolo davanti, come a una porta, e gli occhi spalancati ad aspettare.
    knock = ".14:0 .27:9 .35:0 .41:0 .5:9 .58:0 .64:0 .76:14 .86:0 .91:3 .95:0"
    do("chiama", rear=knock, front=".14:0 .17:1 .33:1 .36:0 .41:0 .44:1 .56:1 .59:0 .64:0 .67:1 .84:1 .87:0", y=".35:-3 .4:0 .58:-3 .63:0 .86:-5 .95:0", head=scaled(knock, 0.8), nod=".3:0 .36:4 .42:0 .53:0 .59:4 .65:0 .8:0 .87:7 1.0:0", lid=".1:-.1 1.1:-.1", ears=".27:8 .36:-14 .5:8 .59:-14 .76:10 .87:-20 1.0:0", tail=scaled(knock, -1.4))
    # Incita: un solo cenno, lento e solenne, a occhi chiusi. Il guardiano ha detto si'.
    do("incita", head=".2:-9 .55:16 .9:16 1.2:0", nod=".2:-4 .55:10 .9:10 1.2:0", reach=".2:0 .55:5 .9:5 1.2:0", lid=".22:0 .45:1 1.0:1 1.15:0", ears=".2:6 .55:-8 .9:-8 1.2:0", tail=".5:0 .7:24 .9:6 1.05:24 1.25:0")
    # Colpito: il blocco striscia indietro senza piegarsi; la testa si infila dentro, e poi un occhio guarda se e' finita.
    do("colpito", 0.85, x=".07:-11 .3:-11 .75:0", front=".05:1 .3:1 .5:0", back=".05:1 .3:1 .5:0", reach=".06:-15 .5:-13 .72:0", head=".06:5 .5:4 .62:-5 .75:0", nod=".06:5 .5:4 .7:0", lid=".05:1 .55:1 .68:0", lid_near_lungo=".38:0 .44:-1 .55:-1 .56:0", ears=".07:22 .5:16 .7:0", tail=".08:30 .25:8 .5:0")
    # Schiva: si inclina sullo spigolo, il colpo passa, e torna giu' con un tonfo.
    do("schiva", rear=".1:14 .3:16 .42:0 .47:2 .51:0", front=".02:0 .06:1 .4:1 .43:0", head=".1:9 .3:10 .43:6 .5:0", y=".41:0 .44:-3 .5:0", lid=".3:0 .42:1 .5:0", tail=".1:-20 .3:-22 .45:20 .54:0", ears=".1:12 .3:12 .44:-14 .54:0")
    do("balza", y="0:-6 .1:2 .3:2 .42:-7 .49:0", rear="0:0 .1:6 .3:-3 .41:0 .46:3 .52:0", front="0:0 .06:1 .36:1 .42:0", back="0:0 .06:1 .36:1 .42:0", head="0:4 .14:-6 .34:-2 .44:9 .55:0", ears="0:0 .15:16 .44:-16 .56:0", tail="0:0 .16:-18 .44:24 .58:0")
    # Cade: cedono le zampe davanti, tonf, poi quelle dietro, tonf. E' di nuovo una pietra: gli occhi si spengono.
    do("cade", y=f".12:0 .33:-9 .4:-8 .58:{-d} .63:{-d + 4} .68:{-d} 1.0:{-d}", dive=".12:0 .33:9 .39:7 .46:8 .58:0", x=".06:-4 .33:3 1.0:3", head=".07:-8 .33:14 .4:8 .6:14 1.0:12", nod=".3:0 .36:7 .6:9 1.0:9", reach=".5:0 .7:-7 1.0:-7", lid=".3:.2 .45:.4 .7:.7 .9:1 1.0:1", fn_x=f".15:0 .33:{r.splay[0]} 1.0:{r.splay[0]}", ff_x=f".15:0 .33:{r.splay[1]} 1.0:{r.splay[1]}", hn_x=f".44:0 .58:{r.splay[2]} 1.0:{r.splay[2]}", hf_x=f".44:0 .58:{r.splay[3]} 1.0:{r.splay[3]}", ears=".07:18 .36:-20 .5:0 .62:-14 1.0:-10", tail=".1:20 .4:24 .6:-18 .7:-8 1.0:-14")
    # Si rialza uno spigolo alla volta: prima dietro, poi davanti.
    made["si_rialza"] = rise(r, made["cade"], 1.25, (0.2, 0.62), dive=".16:0 .42:9 .62:8 .84:0 .9:0", y=".42:-5 .62:-6 .84:0 .88:-3 .95:0", head=".3:-6 .6:6 .82:-9 .9:7 1.05:0", lid=".2:-.3 .4:0", ears=".84:0 .9:-14 1.0:0", tail=".42:20 .62:14 .88:20 1.05:0")
    # Stanco e' seduto sulla pancia; impaurito fa finta di essere un sasso qualunque; pronto scivola avanti e indietro.
    do("stanco", 4.0, loop=True, y=-d + 8.0, head=wave(1.5, 0.0, 1, 11.0), nod=wave(1.5, 0.0, 1, 8.0), lid="0:.7 1.4:.7 1.6:1 2.6:1 2.8:.7", ears=-8.0, tail=-16.0, fn_x=12.0, ff_x=9.0, hn_x=-5.0, hf_x=-4.0)
    do("teme", 1.8, loop=True, y=-d + 5.0, reach=-15.0, head=6.0, nod=7.0, lid=1.0, lid_near_lungo=".9:0 .96:-1 1.3:-1 1.36:0", ears=20.0, tail=lambda p: -10.0 + 2.5 * np.sin(TAU * 20 * p), fn_x=13.0, ff_x=10.0, hn_x=-6.0, hf_x=-5.0)
    do("pronto", 1.4, loop=True, x=wave(5.0, 0.0, 1), y=-5.0, dive=3.0, head=wave(2.0, 0.3, 1, -6.0), reach=5.0, ears=-8.0, tail=wave(16.0, 0.0, 2, 14.0), fn_x=5.0)
    # Contento dondola da uno spigolo all'altro. Quando si vince lo fa tre volte e si posa, soddisfatto, a occhi chiusi.
    rock = lambda text: dict(rear=" ".join(f"{w.split(':')[0]}:{max(float(w.split(':')[1]), 0)}" for w in text.split()), dive=" ".join(f"{w.split(':')[0]}:{max(-float(w.split(':')[1]), 0)}" for w in text.split()), front=1.0, back=1.0)
    do("esulta", **rock(".12:9 .22:0 .32:-7 .42:0 .5:5 .58:0"), head=".12:4 .22:-6 .32:-4 .42:6 .5:0", lid=".1:.9 .5:.9 .6:0", ears=".12:12 .32:-12 .5:8 .62:0", tail=".12:-20 .32:26 .5:-10 .62:0")
    do("trionfa", **rock(".14:12 .25:0 .37:-9 .48:0 .6:14 .72:0 .78:3 .84:0"), y=".7:0 .74:-6 .9:-4 1.0:-4", head=".14:6 .26:-6 .37:-5 .48:5 .6:8 .74:10 .9:-6 1.0:-6", lid=".62:0 .72:1 1.05:1", ears=".14:12 .37:-12 .6:12 .75:-18 .9:0", tail=".14:-20 .37:26 .6:-24 .76:30 .9:14 1.05:14")
    do("sussulta", reach=".05:-15 .34:-13 .5:0", head=".05:6 .34:4 .5:0", nod=".05:5 .34:4 .5:0", lid=".04:1 .3:1 .4:0", ears=".06:24 .34:14 .5:0", tail=".06:34 .2:10 .4:0")
    return made
