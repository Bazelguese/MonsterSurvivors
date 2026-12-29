"""Erosfinge: la sfinge consumata. La pietra e' piena di buchi e quello che la tiene su e' il vento: posa le zampe come chi non
ne ha bisogno, e appena puo' le lascia pendere e si fa portare dalle ali. Lenta, alta, lo sguardo dall'alto in basso; le ali
fanno tutto, il corpo quasi niente."""

from rig_four import TAU, act, book, gait, rise, scaled
from rig_moves import wave

import numpy as np


def wings(text, late=0.0):
    """Le due ali di vento, un tratto dopo l'altro: + = alzate."""
    def later(words, by):
        out = []
        for w in words.split():
            head, *rest = w.split(":")
            jump, head = ("^", head[1:]) if head[0] == "^" else ("", head)
            if "~" in head:
                out.append(w)
            else:
                out.append(":".join([f"{jump}{float(head) + by:.3f}"] + rest))
        return " ".join(out)
    return {"wn1": text, "wn2": later(scaled(text, 0.65), 0.03), "wn3": later(scaled(text, 0.6), 0.06), "wf1": later(scaled(text, 0.85), 0.015), "wf2": later(scaled(text, 0.55), 0.045), "wf3": later(scaled(text, 0.5), 0.075)}


def beat(times, much, middle=0.0):
    out = {}
    for name, share, late in (("wn1", 1.0, 0.0), ("wn2", 0.7, 0.12), ("wn3", 0.65, 0.24), ("wf1", 0.85, 0.04), ("wf2", 0.6, 0.16), ("wf3", 0.55, 0.28)):
        out[name] = wave(share * much, -late, times, share * middle)
    return out


HANG = dict(front=1.0, back=1.0)


def hang(much=1.0, swing=1.0):
    """Le zampe che pendono, rilassate, all'indietro: a ogni battuta d'ali dondolano, una dopo l'altra."""
    out = {}
    for foot, x, y, turn, late in (("fn", -9.0, 5.0, 14.0, 0.3), ("ff", -5.0, 3.0, 11.0, 0.42), ("hn", -16.0, 9.0, 30.0, 0.5), ("hf", -12.0, 8.0, 26.0, 0.62)):
        out[foot + "_x"] = wave(6.0 * swing, -late, 1, x * much)
        out[foot + "_y"] = wave(2.5 * swing, 0.25 - late, 1, y * much)
        out[foot + "_g"] = wave(9.0 * swing, -late - 0.08, 1, turn * much)
    return out


def clips(r):
    d = r.down
    made, do = book(r)
    # Ferma: non respira, non batte ciglio. Si muovono solo le ali e la sabbia. Una volta gira piano lo sguardo, e torna.
    do("fermo", 5.0, loop=True, y="0:-.8 .9:.9 1.8:-.8 2.6:1.4 3.7:1.2 4.4:-.9 5.0:-.8", head="1.2:0 2.2:6 3.6:6 4.6:0", nod="1.2:0 2.2:2 3.6:2 4.6:0", lid="2.4:0 2.7:.45 3.3:.45 3.6:0", cloth=wave(2.5, 0.1, 2), scarf=wave(3.5, 0.2, 2), tail=wave(12.0, 0.0, 1, 4.0), **beat(2, 7.0, 0.0))
    # Cammina: passi lunghissimi, il piede resta in aria un attimo prima di posarsi, come se decidesse lei dov'e' il terreno.
    made["cammina"] = gait(r, 1.3, (0.0, 0.5, 0.76, 0.26), 0.62, 46.0, 22.0, curl=20.0, late=0.95, y=lambda p: 2.0 + 2.2 * np.sin(TAU * 2 * (p + 0.1)) + 1.1 * np.sin(TAU * 4 * (p + 0.05)), dive=wave(1.4, 0.32, 2), head=wave(-1.4, 0.32, 2, 3.0), cloth=wave(4.0, 0.0, 2), scarf=wave(5.0, 0.1, 2), tail=wave(12.0, 0.1, 1, 10.0), **beat(1, 12.0, 6.0))
    # Da elite, che va a 1,6 unita' al secondo grande 2,8 (146 pixel del disegno): la falcata di chi ha gia' deciso. Le ali mezze aperte la
    # tengono, le zampe sfiorano: ognuna resta appesa in alto, davanti, e si posa senza rumore. Lo sguardo non si abbassa.
    made["incede"] = gait(r, 1.0, (0.0, 0.5, 0.76, 0.26), 0.5, 73.0, (30.0, 24.0), curl=(34.0, 30.0), late=1.1, lift=lambda p: 3.0, y=lambda p: 5.0 + 3.6 * np.sin(TAU * 2 * (p + 0.12)) + 1.2 * np.sin(TAU * 4 * (p + 0.05)), dive=wave(2.0, 0.32, 2, -1.0), head=wave(-2.0, 0.32, 2, -5.0), reach=wave(2.0, 0.1, 2, 2.0), cloth=wave(6.0, 0.0, 2, 3.0), scarf=wave(7.0, 0.1, 2, 3.0), tail=wave(16.0, 0.1, 1, 14.0), **beat(2, 13.0, 22.0))
    # Corre a balzi lunghissimi: una spinta sola di tutte e quattro le zampe, e il resto lo fa planando, stesa, ad ali aperte; ogni volta che
    # tocca terra le ali si chiudono, e si riaprono di colpo.
    made["corre"] = gait(r, 1.1, (0.5, 0.6, 0.02, 0.12), 0.3, 78.0, (26.0, 24.0), curl=(30.0, 44.0), lift=lambda p: 7.0 + 7.0 * np.sin(TAU * (p - 0.02)), y=lambda p: 7.0 + 9.0 * np.sin(TAU * (p - 0.02)) + 2.0 * np.sin(TAU * 2 * p), dive=lambda p: 1.0 + 8.0 * np.sin(TAU * (p - 0.36)), x=wave(4.0, 0.3, 1), head=lambda p: -4.0 - 6.0 * np.sin(TAU * (p - 0.36)), reach=wave(5.0, 0.2, 1, 3.0), cloth=wave(9.0, 0.8, 1, 10.0), scarf=wave(10.0, 0.7, 1, 8.0), tail=wave(16.0, 0.1, 1, 18.0), **beat(1, 40.0, -2.0))
    # A tutta velocita' la terra non la tocca proprio piu': plana a un palmo, le zampe che pendono, e quasi non batte le ali.
    how = hang(1.25)
    made["galoppa"] = act(r, 0.7, loop=True, y=wave(5.0, 0.1, 1, 22.0), dive=wave(1.6, 0.35, 1, 9.0), x=wave(3.0, 0.4, 1), head=wave(-1.6, 0.35, 1, -5.0), reach=3.0, cloth=wave(4.0, 0.2, 2, 18.0), scarf=wave(5.0, 0.3, 2, 16.0), tail=wave(6.0, 0.2, 1, 34.0), **HANG, **how, **beat(1, 34.0, 4.0))
    made["galoppa"]["stride"] = 620.0
    # Colpisce con l'ala, non con la zampa: si alza di lato, l'ala vicina cala davanti a lei come una lama di sabbia.
    do("morde", x=".3:-8 .38:-8 .46:9 .74:7 1.05:0", y=".12:-3 .3:3 .46:-6 .74:-4 1.0:0", rear=".3:7 .38:8 .46:0", dive=".42:0 .47:5 .74:3 .95:0", head=".3:4 .38:4 .47:6 .74:4 1.0:0", lid=".2:.4 .42:.4 .46:0", fn_x=".38:0 .46:14 .76:14 .98:0", fn_y=".38:0 .42:8 .46:0 .76:0 .88:10 .98:0", cloth=".3:7 .47:-14 .6:6 .8:0", scarf=".3:8 .48:-14 .62:6 .8:0", tail=".3:22 .48:-14 .7:8 .95:0", **wings(".26:44 .355:48 .46:-48 .54:-56 .7:-30 .95:0"))
    # Piomba: un colpo d'ali e sale dritta, si ferma lassu' ad ali spalancate, e scende sulle quattro zampe col vento addosso.
    do("piomba", y=f".22:-14 .3:-12 .42:8 .58:6 .68:-14 .78:-5 .88:-8 1.15:0", rear=".3:0 .42:14 .56:8 .66:0", dive=".6:0 .69:6 .85:3 1.1:0", x=".22:-6 .42:4 .7:7 1.0:6 1.3:0", head=".22:8 .42:-8 .58:8 .7:6 .9:0", front=".3:0 .36:1 .6:1 .67:0", back=".3:0 .37:1 .61:1 .68:0", fn_g=".3:0 .42:26 .56:20 .67:0", ff_g=".3:0 .42:22 .56:16 .67:0", hn_g=".3:0 .42:34 .6:10 .68:0", hf_g=".3:0 .42:30 .6:10 .68:0", hn_x=".34:0 .46:-14 .62:-4 .69:0", hf_x=".34:0 .46:-10 .62:-4 .69:0",
       lid=".6:0 .68:.6 .9:0", cloth=".3:-6 .44:-12 .6:10 .72:-14 .85:5 1.0:0", scarf=".44:-14 .6:12 .73:-16 .87:6 1.0:0", tail=".3:-10 .44:-24 .6:26 .72:-16 .9:10 1.2:0", **wings(".12:32 .22:42 .34:-42 .44:-30 .54:46 .62:50 .7:-24 .82:14 1.05:0"))
    # Il vento del deserto: ali alte, lente; poi una sola battuta in avanti. Lei resta ferma, e' il resto che si sposta.
    do("soffia", x=".3:-4 .36:5 .6:3 .9:0", y=".28:4 .36:-4 .6:0", head=".28:-5 .36:6 .6:3 .9:0", lid=".24:.3 .33:0", cloth=".28:4 .37:-20 .5:-10 .6:-16 .85:0", scarf=".28:6 .38:-22 .52:-10 .64:-18 .88:0", tail=".28:10 .38:-26 .6:-10 .9:0", **wings(".2:42 .27:46 .36:-40 .44:-48 .56:-28 .66:-34 .95:0"))
    # Posa: abbassa il capo fino a terra, piano, e il vento le esce dai buchi verso il basso.
    do("posa", rear=".14:6 .26:0", kneel=".14:0 .36:12 .5:8 .64:12 .98:0", x=".14:-6 .36:4 .5:6 .64:3 .8:-3 1.0:0", y=".14:4 .36:-13 .5:-9 .64:-13 .98:0", head=".14:-8 .24:-6 .38:18 .5:9 .64:16 .84:-5 1.02:0", nod=".34:8 .62:8 .92:0", lid=".2:.7 .62:.7 .8:0", cloth=".34:-10 .6:-6 .95:0", scarf=".34:-12 .6:-7 .95:0", tail=".34:26 .62:20 .95:0", fn_x=".22:0 .34:10 .66:10 .9:0", fn_y=".2:0 .27:8 .34:0 .66:0 .78:8 .9:0", **wings(".24:18 .34:-26 .5:-18 .62:-24 .92:0"))
    # Chiama: si solleva da terra senza saltare, ali immense, e resta sospesa finche' il deserto non risponde.
    do("chiama", y=".1:-8 .27:14 .42:9 .6:22 .74:15 .88:20 1.06:-7 1.2:0", x=".12:3 .28:-6 .44:1 .62:-7 .86:-3 1.1:0", rear=".28:9 .44:3 .62:10 .84:8 1.02:0", head=".12:8 .28:-9 .44:5 .62:-7 .84:-5 1.0:10 1.2:0", front=".1:0 .16:1 1.0:1 1.05:0", back=".1:0 .18:1 .98:1 1.04:0", fn_g=".14:0 .3:24 .84:24 1.02:0", ff_g=".14:0 .3:20 .84:20 1.02:0", hn_g=".14:0 .3:30 .84:30 1.02:0", hf_g=".14:0 .3:26 .84:26 1.02:0", hn_x=".14:0 .3:-12 .84:-12 1.02:0", hf_x=".14:0 .3:-9 .84:-9 1.02:0", cloth=".2:-10 .4:9 .6:-3 .84:9 1.08:-10 1.24:0", scarf=".2:-10 .42:10 .62:-4 .84:10 1.1:-12 1.24:0", tail=".3:26 .56:12 .84:26 1.08:-10 1.24:0", **wings(".08:30 .22:-40 .36:44 .5:26 .64:46 .84:40 .98:-20 1.12:8 1.24:0"))
    # Incita: apre le ali sopra tutti, come una tenda, e abbassa gli occhi su di loro.
    do("incita", y=".2:-4 .55:4 .95:4 1.25:0", head=".2:-6 .55:10 .95:10 1.25:0", nod=".55:4 .95:4 1.2:0", lid=".3:0 .5:.5 .95:.5 1.1:0", cloth=".55:6 .8:0 .95:6 1.2:-4 1.35:0", scarf=".55:8 .8:0 .97:8 1.2:-5 1.35:0", tail=".55:24 .95:24 1.25:0", **wings(".2:-16 .55:54 .7:46 .82:54 .95:50 1.25:0"))
    # Colpita: il colpo la spinge indietro a zampe tese e le strappa via un'ala di sabbia. Non e' finita: la pietra traballa, le zampe davanti
    # cedono, le ali si buttano aperte a reggerla; scrolla via la polvere, le richiude una alla volta, e torna su.
    do("colpito", 0.95, x="^.06:-20 .16:-26 .28:-24 .46:-17 .6:-13 .9:0", front=".04:.9 .24:.8 .34:.25 .5:0", back=".04:.9 .26:.8 .4:.3 .54:0", rear="^.06:13 .17:4 .26:0", kneel=".24:0 .36:13 .44:14 .58:0", y=".24:0 .36:-13 .45:-14 .58:2 .68:-3 .8:0", head=["^.06:-24 .18:12 .34:20 .45:15 .57:-9 .82:-3 .92:0", ".56:0 .61:13 .67:-11 .73:9 .79:-6 .85:0"], nod=".18:4 .36:12 .46:10 .57:0", reach=".06:-9 .22:0", lid=".05:1 .24:.3 .34:1 .5:1 .56:.3 .6:1 .8:1 .87:0",
       cloth=["^.07:30 .2:-18 .36:-8 .5:6", ".56:0 .63:-22 .69:20 .75:-15 .82:8 .9:0"], scarf=["^.08:28 .22:-18 .4:8 .56:0", ".57:0 .64:-16 .7:16 .77:-10 .86:0"], tail=".07:44 .22:-14 .36:26 .5:34 .64:-18 .74:16 .9:0", **wings("^.07:58 .18:-34 .3:-20 .4:62 .5:54 .62:-14 .7:26 .78:-8 .9:0"))
    # Schiva: una battuta e la terra non c'e' piu'. Ridiscende dov'era, senza fretta.
    do("schiva", y=".06:-8 .15:22 .3:20 .43:0 .48:-4", x=".15:-3 .4:0", rear=".15:4 .36:0", front=".07:0 .1:1 .37:1 .42:0", back=".07:0 .1:1 .37:1 .42:0", fn_g=".1:0 .2:26 .38:0", ff_g=".1:0 .2:22 .38:0", hn_g=".1:0 .2:32 .38:0", hf_g=".1:0 .2:28 .38:0", hn_x=".1:0 .2:-10 .38:0", head=".06:5 .16:-6 .44:4 .54:0", cloth=".08:8 .18:-14 .42:8 .54:0", scarf=".1:8 .2:-14 .44:9 .54:0", tail=".16:-22 .4:12 .54:0", **wings(".07:32 .18:-40 .3:30 .43:-10 .54:0"))
    do("balza", y="0:-9 .12:4 .3:5 .42:-6 .52:-2 .68:0", rear="0:0 .12:8 .3:1 .4:0", head="0:6 .14:-6 .44:5 .6:0", front="0:0 .06:1 .36:1 .42:0", back="0:0 .08:1 .37:1 .43:0", fn_g="0:0 .15:24 .38:0", ff_g="0:0 .15:20 .38:0", hn_g="0:0 .15:30 .38:0", hf_g="0:0 .15:26 .38:0", cloth="0:0 .15:-10 .44:8 .6:0", scarf="0:0 .15:-10 .45:9 .62:0", tail="0:0 .15:-18 .45:14 .64:0", **wings("0:30 .13:-34 .3:30 .43:-16 .64:0"))
    # Cade: il vento la lascia. Un ultimo colpo d'ali a vuoto, le ali si svuotano, le zampe davanti cedono, poi il resto; e la testa di pietra,
    # pesante, va giu' fra le zampe, tonf, e li' resta. Le ali le si posano addosso come un telo.
    do("cade", y=f".08:4 .16:0 .35:-24 .42:-20 .58:{-d - 2} .64:{-d + 4} .7:{-d - 2} 1.0:{-d - 2}", kneel=".14:0 .34:17 .44:14 .58:2 1.0:2", rear=".07:9 .15:0", x=".07:-8 .35:4 1.0:4", head=".07:-18 .2:6 .34:-10 .5:4 .7:52 .77:40 .84:50 1.0:48", nod=".5:0 .7:62 .77:52 .84:61 1.0:60", reach=".45:0 .7:-18 1.0:-18", lid=".06:.5 .16:.2 .3:.4 .5:.5 .68:1 1.0:1", fn_x=f".14:0 .34:{r.splay[0]} 1.0:{r.splay[0]}", ff_x=f".14:0 .34:{r.splay[1]} 1.0:{r.splay[1]}", hn_x=f".42:0 .58:{r.splay[2]} 1.0:{r.splay[2]}", hf_x=f".42:0 .58:{r.splay[3]} 1.0:{r.splay[3]}",
       cloth=".07:22 .36:-14 .56:8 .71:-18 .8:0 1.0:-6", scarf=".08:20 .38:-14 .72:-10 1.0:-3", tail=".08:34 .3:-10 .5:22 .7:-28 1.0:-24", wn1=".07:56 .2:-20 .32:36 .48:4 .7:-39 .8:-34 1.0:-38", wn2=".1:34 .23:-14 .35:22 .52:0 .74:-26 .84:-20 1.0:-24", wn3=".13:28 .26:-12 .38:18 .56:0 .78:-20 1.0:-14", wf1=".08:46 .21:-18 .33:30 .5:0 .72:-78 .82:-72 1.0:-76", wf2=".11:26 .24:-10 .36:16 .54:0 .76:-14 1.0:-10", wf3=".14:22 .27:-8 .39:12 .58:0 .8:-8 1.0:-6")
    # Si rialza: non fa forza con le zampe. Le ali si gonfiano, battono due volte e la tirano su loro; la testa e' l'ultima, e ciondola.
    made["si_rialza"] = rise(r, made["cade"], 1.35, (0.36, 0.78), y=".34:0 .56:3 .66:-2 .78:8 .94:-6 1.06:3 1.18:0", head=".12:0 .24:-8 .34:0 .5:4 .7:12 .84:-6 .96:-14 1.08:4 1.25:0", nod=".12:0 .24:-7 .34:0 .6:0", lid=".1:0 .22:-.6 .32:-.5 .38:0 .5:0 .6:-.8 .8:-.1 .9:0", cloth=".4:8 .56:-12 .8:10 .98:-14 1.1:6 1.25:0", scarf=".42:8 .58:-12 .82:10 1.0:-10 1.2:0", tail=".5:14 .9:24 1.2:0", **wings(".14:0 .34:46 .5:-6 .62:60 .76:-24 .88:44 1.0:-10 1.14:12 1.3:0"))
    # Stanca: le ali le pendono ai lati. Impaurita: ci si chiude dentro a occhi chiusi, sbircia fuori e ci torna. Pronta: e' gia' sollevata.
    do("stanco", 4.0, loop=True, y="0:-11 1.0:-9 2.0:-13 2.7:-15 3.0:-8 3.4:-10 4.0:-11", kneel="0:3 2.0:4 2.7:7 3.0:2 4.0:3", head="0:12 1.4:19 1.9:16 2.7:27 3.0:7 3.4:9 4.0:12", nod="0:5 2.7:12 3.0:3 4.0:5", lid="0:.5 2.0:.9 2.8:.9 3.2:.4", cloth=wave(2.0, 0.1, 1, -5.0), scarf=wave(2.0, 0.2, 1, -5.0), tail=-20.0, fn_x=5.0, hn_x=-5.0, **beat(1, 4.0, -46.0))
    do("teme", 1.8, loop=True, x=lambda p: -7.0 + 0.7 * np.sin(TAU * 16 * p), y=wave(1.2, 0.0, 1, -17.0), kneel=5.0, head=".7:20 .95:9 1.25:9 1.5:20", nod=".7:13 .95:5 1.25:5 1.5:13", reach=-7.0, lid=".7:1 .9:.25 1.3:.25 1.5:1", fn_x=-4.0, hn_x=6.0, cloth=lambda p: 6.0 + 2.5 * np.sin(TAU * 8 * p), scarf=4.0, tail=-34.0, **beat(8, 3.0, -52.0))
    do("pronto", 1.2, loop=True, y=lambda p: 10.0 + 3.6 * np.sin(TAU * p) + 1.8 * np.sin(TAU * 2 * (p + 0.1)), x=wave(4.0, 0.2, 1), dive=wave(2.0, 0.6, 1, 4.0), head=wave(3.0, 0.45, 2, -3.0), lid=0.2, fn_g=wave(3.0, 0.1, 1, 18.0), ff_g=wave(3.0, 0.2, 1, 15.0), hn_g=wave(3.0, 0.3, 1, 24.0), hf_g=wave(3.0, 0.4, 1, 20.0), hn_x=-8.0, hf_x=-6.0, cloth=wave(5.0, 0.1, 2, 5.0), scarf=wave(6.0, 0.2, 2, 5.0), tail=wave(8.0, 0.0, 1, 24.0), **HANG, **beat(1, 30.0, 6.0))
    # Contenta: si gonfia di vento e basta. Vinto: sale, gira lo sguardo, si posa a capo alto con le ali che restano aperte.
    do("esulta", x=".14:4 .3:-6 .48:3 .64:0", y=".1:-7 .22:12 .33:6 .45:15 .58:-5", front=".12:0 .17:1 .5:1 .56:0", back=".12:0 .17:1 .5:1 .56:0", fn_g=".14:0 .28:22 .52:0", ff_g=".14:0 .28:18 .52:0", hn_g=".14:0 .28:28 .52:0", hf_g=".14:0 .28:24 .52:0", head=".1:7 .22:-10 .34:5 .46:-12 .58:6 .66:0", cloth=".28:-9 .5:7 .64:0", scarf=".3:-10 .52:8 .64:0", tail=".3:26 .6:6", **wings(".1:32 .23:-34 .36:50 .5:40 .64:0"))
    do("trionfa", y=".1:-7 .3:14 .6:13 .84:-5 .96:0", front=".12:0 .18:1 .74:1 .82:0", back=".12:0 .18:1 .74:1 .82:0", rear=".3:6 .6:6 .8:0", fn_g=".16:0 .32:24 .7:20 .8:0", ff_g=".16:0 .32:20 .7:16 .8:0", hn_g=".16:0 .32:30 .7:24 .8:0", hf_g=".16:0 .32:26 .7:20 .8:0", head=".1:6 .32:-8 .5:6 .66:-2 .86:7 1.0:-8", lid=".86:0 .96:.6 1.05:.6", cloth=".3:-10 .5:8 .84:-10 1.0:4", scarf=".32:-12 .52:9 .86:-12 1.0:4", tail=".34:28 .6:14 .86:-8 1.05:20", **wings(".1:34 .23:-38 .36:50 .5:20 .64:52 .82:-16 .98:54"))
    do("sussulta", x=".06:-9 .2:-4 .3:-7 .5:0", rear=".05:7 .16:0", y=".06:10 .17:-4 .3:3 .45:0", front=".04:.8 .16:0", back=".04:.8 .16:0", head=".06:-16 .18:10 .3:-5 .4:3 .52:0", lid=".05:-.1 .2:-.1 .3:.8 .45:0", cloth=".08:16 .24:-8 .45:0", scarf=".08:16 .26:-9 .45:0", tail=".07:36 .3:10 .5:0", **wings(".1:46 .3:28 .5:0"))
    return made
