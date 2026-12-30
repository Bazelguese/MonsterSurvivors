"""La lucciola che inganna: sta ferma nel buio, quasi non batte le ali, e lascia che a muoversi sia la lampada. L'occhio li' dentro guarda in giro da
solo: cerca, fissa, ammicca. La luce va avanti a chiamare, e quando la luce si spegne arrivano le braccia. Le ali battono lente e fonde, da grande
falena; di quello che le succede si preoccupa per la lampada prima che per se'."""

import numpy as np

from rig_firefly import LEVELS, shine
from rig_float import afloat
from rig_four import TAU, book, curve, follow, layers, rise
from rig_moves import wave

HOVER = 12.0
RINGS = ("ring1", "ring2", "ring3")


def horns(how, lag=0.03):
    """Le antenne (+ = in avanti)."""
    return layers(follow({"ear_near": 0.55, "ear_near2": 0.5}, how, lag), follow({"ear_far": 0.5, "ear_far2": 0.45}, how, lag))


def legs(how, lag=0.03):
    """Le zampette che pendono (+ = all'indietro)."""
    return {bone: line for k, chain in enumerate(({"lf": 1.0}, {"lm": 0.9}, {"lh1": 0.6, "lh2": 0.5}, {"lb": 0.9})) for bone, line in follow(chain, how, lag * (1 + 0.4 * k)).items()}


def arms(near, claw, far=None, far_claw=None):
    """Le braccia da rapace (+ = giu' e verso di se', - = su e in avanti): il braccio, e la chela sul suo polso."""
    return {"an1": near, "an2": claw, "af1": far or near, "af2": far_claw or claw}


def sails(s, beats, deep="0:1", fold="0:0", show="0:0", loop=False):
    """Ali ed elitre. beats = battiti nel momento, deep = quanto sono fondi, fold = quanto sono chiuse sul dorso, show = quanto si spalancano."""
    n = len(curve(s, "0:0", loop))
    at = np.linspace(0, 1, n)
    line = lambda how: np.asarray(curve(s, how, loop), float)
    much, shut, wide = line(deep), line(fold), line(show)
    much = much * (1 - 0.8 * np.clip(shut, 0, 1))
    beat = lambda late: np.sin(TAU * beats * at - late) + 0.18 * np.sin(2 * TAU * beats * at - 2 * late)
    return {"ely": 9.0 * much * beat(0.0) - 54.0 * shut + 24.0 * wide, "wing": 20.0 * much * beat(0.7) - 18.0 * shut + 20.0 * wide,
            "elyf": 8.0 * much * beat(0.15) - 84.0 * shut + 34.0 * wide, "wingf": 17.0 * much * beat(0.85) - 62.0 * shut + 22.0 * wide}


def clips(r):
    made, do = book(r)
    # Fermo: lei una statua, la lampada un pendolo. L'occhio cerca di qua, cerca di la', trova qualcosa e lo fissa: allora la luce cresce, piano.
    # Verso la fine si passa una chela sull'altra, come chi affila.
    do("fermo", 6.0, loop=True, y=wave(2.2, 0.1, 9), rear=wave(0.8, 0.0, 2), abd=wave(3.0, 0.45, 2), lamp=[wave(10.0, 0.5, 2), "0:0 2.0:0 2.5:-7 3.6:-7 4.2:0 6.0:0"], head="0:0 2.3:0 2.7:4 3.7:4 4.2:7 5.4:7 6.0:0", iris_x="0:0 .6:0 .72:-6 1.4:-6 1.54:8 2.1:8 2.24:-5 3.7:-5 3.9:0 4.6:0 4.72:5 5.3:5 5.45:0 6.0:0", iris_y="0:0 .6:0 .72:-1.5 1.4:-1.5 1.54:-1 2.1:-1 2.24:0 6.0:0",
       **arms("0:0 4.1:0 4.35:-13 4.6:-4 4.85:-14 5.1:-4 5.4:0 6.0:0", "0:0 4.1:0 4.35:-16 4.6:12 4.85:-16 5.1:10 5.4:0 6.0:0", "0:0 4.1:0 4.35:7 4.6:-4 4.85:8 5.1:-4 5.4:0 6.0:0", "0:0 4.1:0 4.35:15 4.6:-6 4.85:15 5.1:-6 5.4:0 6.0:0"), **sails(6.0, 9, loop=True), **legs(wave(6.0, 0.55, 2)), **horns(wave(4.0, 0.3, 2)), lid="3.0:0 3.08:1 3.2:0 5.5:0 5.58:1 5.7:0")
    # Cammina: prima va la lampada. Si allunga avanti, si ferma, e lei la raggiunge scivolandole sopra: chi guarda la luce non vede chi la porta.
    do("cammina", 1.3, loop=True, x="0:7 .3:-3 .55:-8 .85:3 1.05:9 1.3:7", y=lambda p: 3.0 * np.sin(TAU * (2 * p + 0.2)), dive="0:8 .5:1 .95:11 1.3:8", abd="0:6 .4:-20 .6:-22 .95:6 1.3:6", lamp="0:18 .36:-34 .6:-40 .95:6 1.12:22 1.3:18", head="0:-5 .5:4 .95:-7 1.3:-5", iris_x="0:0 .3:-5 .8:-5 1.05:2 1.3:0", **arms("0:6 .5:-6 .95:8 1.3:6", "0:10 .55:-8 1.0:12 1.3:10"), **sails(1.3, 2, "0:1 .5:.7 .8:1.4 1.3:1", loop=True), **legs("0:14 .5:-4 1.0:20 1.3:14"), **horns("0:-6 .5:6 1.0:-10 1.3:-6"))
    # Corre: remate lunghe, il corpo inclinato, la lampada tenuta stretta sotto il ventre e l'occhio dritto davanti.
    # Incede: da élite: la lampada dondola piano e s'accende e si smorza come un'esca; lei avanza bassa, le braccia aperte, pronte.
    do("incede", 1.2, loop=True, x=wave(3.5, 0.1, 1, 2.0), y=lambda p: 4.0 * np.sin(TAU * (2 * p + 0.2)), dive=wave(3.0, 0.2, 1, 12.0), abd=wave(5.0, 0.3, 1, 30.0), lamp=wave(13.0, 0.45, 1, 58.0), head=wave(3.0, 0.0, 1, -8.0), iris_x="0:-6 .5:-6 .62:4 1.0:4 1.12:-6 1.2:-6", **arms(wave(6.0, 0.2, 1, -14.0), wave(8.0, 0.3, 1, 8.0)), **sails(1.2, 2, "0:1.2 1.2:1.2", loop=True), **legs(wave(6.0, 0.3, 1, 18.0)), **horns(wave(6.0, 0.3, 2, -14.0)))
    do("corre", 0.72, loop=True, x=wave(6.0, 0.15, 2), y=lambda p: 7.0 * np.sin(TAU * (2 * p + 0.35)), dive=lambda p: 17.0 + 5.0 * np.sin(TAU * (2 * p + 0.1)), abd=wave(6.0, 0.3, 2, -4.0), lamp=wave(12.0, 0.45, 2, 6.0), head=wave(4.0, 0.2, 2, -12.0), iris_x=-4.0, **arms(wave(6.0, 0.3, 2, 14.0), wave(9.0, 0.4, 2, 18.0)), **sails(0.72, 2, "0:1.7 .72:1.7", "0:.12 .72:.12", loop=True), **legs(wave(8.0, 0.3, 2, 30.0)), **horns(wave(7.0, 0.3, 2, -26.0)))
    # Galoppa: una lancia. Le due braccia tese davanti, il corpo disteso, e dietro la lampada che vola come la testa di una cometa al contrario.
    do("galoppa", 0.5, loop=True, x=wave(5.0, 0.1, 2), y=lambda p: 7.0 * np.sin(TAU * (2 * p + 0.3)), dive=lambda p: 36.0 + 6.0 * np.sin(TAU * (2 * p)), abd=wave(7.0, 0.25, 2, 12.0), lamp=wave(13.0, 0.4, 2, 34.0), head=wave(5.0, 0.2, 2, -28.0), iris_x=-5.0, **arms(wave(5.0, 0.2, 2, -62.0), wave(6.0, 0.3, 2, -14.0), wave(5.0, 0.2, 2, -26.0), wave(6.0, 0.3, 2, -4.0)), **sails(0.5, 2, "0:2.0 .5:2.0", "0:.3 .5:.3", loop=True), **legs(wave(7.0, 0.3, 2, 52.0)), **horns(wave(8.0, 0.3, 2, -44.0)))
    # Colpisce: si spegne, chiude le ali e si tira su con le braccia spalancate in alto, una davanti e una dietro la testa. Poi il fendente incrociato: le ali
    # scattano e le due braccia tese attraversano il davanti da cima a fondo; resta li' un istante, con le chele basse. La luce torna quando e' gia' finita.
    do("morde", x=".14:-8 .34:-24 .43:-27 .5:24 .56:32 .74:30 .92:6 1.1:0", y=".14:4 .34:12 .43:14 .5:2 .56:2 .74:3 .92:5 1.1:0", dive=".14:-10 .34:-26 .43:-28 .5:14 .56:26 .74:24 .9:-4 1.05:0", abd=".14:8 .34:18 .43:20 .5:-10 .57:14 .74:12 .92:-8 1.08:0", lamp=".14:14 .34:30 .43:32 .5:-14 .58:44 .7:36 .76:38 .92:-12 1.1:0", head=".14:6 .34:22 .43:24 .5:2 .56:-20 .74:-18 .92:4 1.08:0", iris_x=".08:-5 .5:-5 .7:3 .95:0", eyelid=".04:0 .12:1 .74:1 .84:0",
       an1=".12:20 .2:-60 .32:-164 .43:-170 .5:-108 .56:-66 .6:-73 .74:-70 .92:6 1.1:0", an2=".12:-20 .32:44 .43:36 .5:54 .57:44 .74:42 .92:-8 1.1:0", an1_lungo=".14:0 .32:.75 .43:.8 .56:.5 .74:.5 .9:0", an2_lungo=".14:0 .32:.5 .5:.5 .74:.4 .9:0", an2_largo=".14:0 .32:.2 .74:.2 .9:0",
       af1=".12:10 .32:-54 .43:-59 .5:-26 .56:50 .6:43 .74:46 .92:4 1.1:0", af2=".12:10 .32:-16 .43:-24 .5:4 .57:22 .74:18 .92:-6 1.1:0", af1_lungo=".14:0 .32:1.1 .43:1.15 .56:.4 .74:.4 .9:0", af2_lungo=".14:0 .32:.5 .5:.5 .74:.3 .9:0", af2_largo=".14:0 .32:.2 .74:.2 .9:0",
       **sails(1.15, 2, "0:1 .12:.5 .3:.1 .74:.1 .86:1.4 1.15:1", "0:0 .12:.2 .3:1.0 .43:1.05 .49:0", "0:0 .43:0 .51:1.3 .74:1.15 .88:0"), **legs(".34:-22 .43:-24 .52:46 .58:36 .74:38 .9:-6 1.08:0"), **horns(".14:-14 .34:-4 .43:2 .52:-40 .6:-14 .74:-18 .9:8 1.08:0"))
    # Piomba: si spegne sotto gli occhi di tutti e sparisce in alto. Di lei si sa di nuovo solo quando arriva: a testa in giu', braccia avanti, la lampada
    # che la segue dall'alto.
    do("piomba", y=".1:-4 .24:10 .44:56 .52:60 .6:36 .68:-4 .78:6 .92:10 1.08:3 1.25:0", x=".1:0 .3:-10 .5:-8 .6:12 .68:30 .8:30 1.0:16 1.25:0", dive=".12:0 .3:-22 .44:-16 .52:16 .6:62 .67:66 .76:22 .88:-8 1.02:3 1.18:0", abd=".12:-10 .3:16 .46:-20 .56:-10 .67:22 .76:30 .88:-12 1.04:4 1.2:0", lamp=".12:-14 .3:26 .46:-34 .56:-20 .67:30 .77:44 .9:-20 1.06:8 1.22:0", head=".3:8 .46:16 .56:-10 .67:-22 .78:-4 .9:6 1.1:0", eyelid=".06:1 .62:1 .7:0", iris_x=".7:-6 1.0:-6 1.12:4 1.3:0",
       **arms(".2:10 .44:30 .54:26 .61:-70 .68:-66 .76:-20 .9:-28 1.06:4 1.25:0", ".2:-12 .44:-56 .54:-58 .61:-6 .68:8 .76:-34 .9:-14 1.06:6 1.25:0", ".2:14 .44:40 .54:36 .61:-34 .68:-30 .76:6 .9:-10 1.06:4 1.25:0", ".2:-12 .44:-60 .54:-62 .61:-4 .68:8 .76:-34 .9:-12 1.06:6 1.25:0"),
       **sails(1.4, 3, "0:1 .16:2.0 .44:1.6 .52:.3 .66:.2 .74:1.8 1.0:1.2 1.4:1", "0:0 .5:0 .57:.8 .66:.75 .72:0", "0:0 .7:0 .76:1.0 .92:.4 1.1:0"), **legs(".3:18 .46:-16 .6:44 .68:40 .78:-24 .94:6 1.15:0"), **horns(".3:-16 .46:10 .58:-44 .68:-40 .78:26 .94:-4 1.15:0"))
    # Soffia (abbaglia): la lampada chiude l'occhio e va indietro, spenta; poi sale davanti a lei, si spalanca, e la passa addosso a tutti da sinistra a destra.
    do("soffia", x=".24:8 .3:9 .36:-10 .5:-7 .75:-5 1.0:0", y=".24:-4 .3:-4 .37:10 .5:7 .75:6 1.0:0", rear=".24:-7 .3:-8 .37:22 .48:18 .72:20 .88:4 1.05:0", abd=".22:22 .3:25 .37:-26 .48:-20 .72:-22 .88:-4 1.05:0", lamp=".22:30 .3:36 .37:-58 .44:-42 .52:-54 .7:-34 .8:-28 .92:8 1.08:0", lamp_lungo=".3:-.03 .37:.05 .5:0", head=".24:7 .3:9 .38:-10 .5:-4 .72:-2 .9:0", eyelid=".08:0 .2:1 .3:1 .345:0", iris_x=".32:0 .36:-6 .46:-6 .7:10 .8:10 .95:0", iris_lungo=".33:0 .37:-.3 .74:-.26 .9:0", iris_largo=".33:0 .37:-.3 .74:-.26 .9:0",
       **arms(".24:12 .3:14 .38:-34 .5:-28 .74:-30 .94:4 1.08:0", ".24:10 .3:14 .38:-18 .5:-10 .74:-12 .94:4 1.08:0", ".24:12 .3:14 .38:0 .5:5 .74:3 .94:4 1.08:0", ".24:10 .3:14 .38:-42 .5:-34 .74:-36 .94:4 1.08:0"), **sails(1.15, 2, "0:1 .3:.3 .4:.7 .75:.7 1.15:1", "0:0 .22:.5 .3:.55 .36:0", "0:0 .34:0 .4:1.15 .72:1.0 .9:.2 1.05:0"), **legs(".28:-14 .4:22 .6:14 .85:-6 1.05:0"), **horns(".28:18 .39:-26 .55:-14 .75:-18 .95:4"), lid=".32:0 .36:.55 .74:.55 .84:0")
    # Posa: si piega in avanti, passa la lampada sotto di se' e la appoggia a terra davanti, come un'esca. Si tira un po' indietro e la guarda dondolare da sola,
    # con l'occhio che ammicca; poi la riprende con uno strattone.
    do("posa", y=".12:12 .34:-20 .62:-20 .76:20 .92:5 1.08:0", x=".12:10 .34:-20 .5:-26 .64:-24 .78:-6 1.0:0", dive=".12:-14 .34:2 .5:-4 .62:-2 .74:-18 .9:4 1.05:0", abd=".12:14 .34:-66 .62:-66 .74:12 .9:-4 1.05:0", lamp=".12:22 .34:30 .42:62 .5:32 .58:56 .66:44 .77:30 .92:-10 1.08:0", lamp_x=".16:0 .34:38 .64:38 .75:0", lamp_y=".16:0 .34:21 .64:21 .75:0", head=".12:-8 .34:22 .5:25 .62:22 .76:-12 .92:3 1.05:0", eyelid=".2:0 .28:.6 .36:0 .48:0 .53:1 .58:0", iris_x=".34:0 .38:-6 .46:6 .56:-4 .7:0",
       **arms(".12:16 .34:-44 .42:-62 .62:-60 .76:16 .92:-3 1.08:0", ".12:16 .34:20 .42:12 .62:14 .76:-14 .92:3 1.08:0", ".12:10 .34:-2 .42:-14 .62:-12 .76:10 .92:-3 1.08:0", ".12:8 .34:16 .42:-10 .62:-8 .76:-10 .92:3 1.08:0"), **sails(1.15, 3, "0:1 .3:.5 .62:.5 .74:1.7 1.15:1", show="0:0 .12:-.2 .34:1.2 .62:1.2 .76:0"), **legs(".12:-14 .34:30 .62:32 .76:-18 .95:0"), **horns(".12:12 .34:-30 .42:-18 .5:-34 .62:-26 .76:18 .95:0"))
    # Chiama: il pendolo. Ali e braccia spalancate, ferma come un disegno, e la lampada va, viene, va: gli occhi di chi guarda le vanno dietro, e il suo invece fissa te.
    do("chiama", y=".12:6 .3:12 .95:12 1.15:2 1.3:0", rear=".14:8 .3:13 .95:13 1.15:1 1.3:0", abd=".12:12 .28:-20 .5:16 .72:-20 .92:14 1.1:-4 1.3:0", lamp=".1:14 .26:-52 .48:46 .7:-52 .9:40 1.08:-12 1.22:4 1.3:0", head=".2:-8 .4:-5 .62:-9 .84:-5 1.1:0", iris_x=".1:-3 .26:8 .48:-6 .7:8 .9:-5 1.1:0", lid=".22:0 .34:.5 .95:.5 1.08:0",
       **arms(".16:-34 .3:-44 .6:-40 .95:-44 1.15:3 1.28:0", ".16:14 .3:26 .6:20 .95:26 1.15:-4 1.28:0", ".16:-24 .3:-32 .6:-28 .95:-32 1.15:3 1.28:0", ".16:14 .3:28 .6:22 .95:28 1.15:-4 1.28:0"), **sails(1.3, 2, "0:1 .2:.3 .95:.3 1.3:1", show="0:0 .2:1.2 .32:1.5 .95:1.4 1.14:.1 1.25:0"), **legs(".12:-8 .3:12 .5:-10 .72:12 .94:-8 1.15:0"), **horns(".16:14 .3:22 .6:16 .95:22 1.15:0"))
    # Incita: prende la lampada fra le chele, se la alza davanti e la scalda col fiato delle ali: la luce sale piano, senza lampi, e vale per tutti.
    do("incita", y=".16:-5 .4:8 .62:12 .84:10 1.04:13 1.24:3 1.46:0", x=".2:-6 .5:-4 1.0:-4 1.35:0", rear=".16:-6 .4:20 .7:25 1.05:25 1.28:2 1.46:0", abd=".16:8 .4:-44 .7:-52 1.05:-52 1.28:4 1.46:0", lamp=".16:12 .42:-64 .62:-74 .84:-68 1.05:-74 1.26:14 1.42:-3 1.5:0", head=".16:-3 .42:12 .7:16 1.05:14 1.28:2 1.46:0", eyelid=".2:0 .32:1 .56:1 .68:0", iris_x=".68:0 .78:-6 .9:-6 1.0:6 1.14:6 1.3:0", lid=".5:0 .62:1 .98:1 1.1:0",
       **arms(".16:6 .4:-26 .62:-22 .84:-26 1.05:-22 1.26:4 1.45:0", ".16:8 .4:46 .62:52 .84:46 1.05:52 1.26:-6 1.45:0", ".16:6 .4:16 .62:20 .84:16 1.05:20 1.26:4 1.45:0", ".16:8 .4:-26 .62:-18 .84:-24 1.05:-18 1.26:-6 1.45:0"), **sails(1.5, 4, "0:1 .4:.8 .6:1.5 1.05:1.5 1.5:1", show="0:0 .4:.5 1.05:.5 1.26:0"), **legs(".2:-10 .44:24 .8:20 1.1:24 1.3:-8 1.46:0"), **horns(".18:-8 .44:14 .7:20 1.05:14 1.28:-6 1.45:0"))
    # Colpita: non para se', para la lampada. Ci si arrotola attorno, la stringe fra le chele, le ali chiuse sopra. Poi l'occhio sbircia fuori: passata?
    do("colpito", 1.05, x=".07:-20 .2:-28 .5:-22 .72:-8 .95:0", y=".07:10 .18:-2 .3:-8 .55:-6 .72:4 .9:0", roll=".07:-28 .18:-18 .3:-10 .52:-8 .68:3 .84:0", abd=".08:-20 .18:-54 .5:-56 .66:-14 .8:6 .96:0", lamp=".08:-34 .18:-76 .3:-68 .5:-72 .66:-18 .8:10 .98:0", head=".07:-14 .18:34 .5:36 .66:8 .82:-3 .96:0", nod=".18:6 .5:6 .66:0", eyelid=".05:1 .4:1 .48:.4 .6:.4 .7:0", iris_x=".4:0 .48:-6 .56:-6 .64:7 .74:7 .9:0", lid=".04:1 .44:1 .54:.3 .64:0",
       **arms(".07:-24 .18:16 .5:18 .66:6 .85:0", ".07:-20 .18:54 .5:56 .66:8 .85:0", ".07:-4 .18:28 .5:30 .66:8 .85:0", ".07:-44 .18:44 .5:46 .66:8 .85:0"), **sails(1.05, 2, "0:1 .06:1.6 .18:.2 .5:.2 .66:1.6 1.05:1", "0:0 .08:0 .19:1.0 .5:1.0 .64:0", "0:0 .06:.9 .14:0 .62:0 .7:.4 .86:0"), **legs(".07:26 .18:-34 .5:-30 .68:12 .86:0"), **horns(".07:38 .2:-46 .5:-42 .68:12 .88:0"))
    # Schiva: la lampada resta dov'era, accesa, a farsi colpire; lei le gira sopra e dietro come un'anta, e solo dopo la richiama con uno strattone.
    do("schiva", x=".05:6 .14:-30 .24:-40 .36:-34 .54:0", y=".05:-3 .14:18 .24:24 .36:12 .54:0", rear=".05:-6 .14:36 .24:46 .34:18 .45:-6 .54:0", abd=".14:-22 .24:-26 .34:14 .45:4 .54:0", lamp=".06:4 .14:-48 .24:-62 .33:8 .42:26 .5:-4 .55:0", head=".14:-18 .24:-24 .36:-4 .54:0", iris_x=".08:-6 .26:-6 .34:8 .5:0", eyelid=".28:0 .32:1 .4:0", **arms(".06:8 .14:30 .24:34 .38:-6 .54:0", ".06:4 .14:-34 .24:-40 .38:6 .54:0"), **sails(0.55, 1, "0:1 .1:2.2 .3:1.2 .55:1", "0:0 .1:.35 .2:.3 .3:0", "0:0 .26:0 .34:.7 .48:0"), **legs(".07:-10 .16:26 .28:-14 .42:6 .54:0"), **horns(".07:-8 .15:-26 .28:18 .42:-4 .54:0"))
    # Balza indietro: una remata sola, larga, e si ritira nel buio come chi chiude una tenda; la lampada fa l'arco sotto e saluta per ultima.
    do("balza", y="0:0 .08:-8 .22:22 .34:28 .48:16 .6:-3 .68:0", x="0:0 .1:4 .24:-3 .5:2 .66:0", rear="0:0 .08:-9 .22:20 .36:14 .5:2 .6:-4 .68:0", abd="0:0 .1:10 .24:-26 .4:-10 .54:10 .66:0", lamp="0:0 .1:18 .24:-50 .36:-34 .5:28 .6:-7 .68:0", head="0:0 .1:8 .24:-10 .42:-2 .56:7 .68:0", iris_x="0:0 .14:-6 .44:-6 .54:0", eyelid="0:0 .44:0 .5:1 .58:0", **arms("0:0 .1:-16 .22:28 .38:24 .54:-6 .66:0", "0:0 .1:10 .22:-40 .38:-30 .54:8 .66:0"), **sails(0.7, 1, "0:.4 .7:.4", "0:0 .06:0 .2:.75 .34:.55 .5:0", "0:0 .07:1.2 .16:.2 .24:0 .4:0 .52:.6 .66:0"), **legs("0:0 .1:12 .24:-24 .42:-8 .56:12 .68:0"), **horns("0:0 .1:-12 .24:20 .42:4 .56:-10 .68:0"))
    # Cade: la lampada si spegne per prima, chiude l'occhio e va giu' come un sasso; rotola dietro di lei e la trascina a terra. Le ali le si posano sopra, le braccia
    # restano allungate davanti, vuote.
    do("cade", x=".1:-6 .3:-8 .5:-2 .7:4 1.0:4", y=".08:6 .2:-2 .34:-8 .5:-26 .64:-56 .74:-68 .84:-73 1.0:-73", rear=".08:-6 .2:16 .36:26 .5:16 .66:-10 .76:-3 .86:-6 1.0:-6", abd=".1:-12 .24:14 .4:4 .56:26 .7:36 .82:30 1.0:32", lamp=".1:-24 .24:18 .36:-10 .5:36 .64:74 .74:60 .86:66 1.0:65", head=".1:-10 .22:10 .36:-14 .52:-18 .66:30 .76:16 .86:22 1.0:21", squash=".6:0 .67:.08 .78:.0", eyelid=".08:.6 .16:.2 .28:.7 .38:1 1.0:1", iris_y=".2:0 .36:3 1.0:3", lid=".06:.7 .16:.3 .34:.6 .52:1 1.0:1",
       **arms(".08:-24 .22:10 .36:-20 .52:-24 .66:-6 .76:14 .88:9 1.0:10", ".08:-10 .22:-26 .36:-6 .52:12 .66:-20 .76:-56 .88:-47 1.0:-49", ".08:-20 .22:14 .36:-14 .52:10 .66:90 .76:140 .88:134 1.0:135", ".08:-10 .22:-26 .36:-4 .52:20 .66:30 .76:6 .88:12 1.0:10"),
       **sails(1.0, 2, "0:1.4 .2:1.2 .4:.5 .55:0 1.0:0", "0:0 .14:.3 .3:.1 .46:0 .6:-.2 .74:.8 .84:1.04 .92:.96 1.0:.98", "0:0 .4:.3 .56:.7 .7:0"), **legs(".1:-12 .24:20 .4:-10 .54:20 .68:64 .8:56 1.0:58"), **horns(".1:14 .24:-20 .4:-6 .54:-34 .66:-20 .78:88 .88:72 1.0:76"))
    # Si rialza: prima si sveglia l'occhio. Guarda di qua, di la', nessuno: allora si accende, e tira su lei, che apre le ali una falda alla volta.
    made["si_rialza"] = rise(r, made["cade"], 1.7, (0.8, 1.08), y=".5:0 .66:3 .74:0 .86:6 1.02:26 1.16:16 1.32:-3 1.46:2 1.6:0", rear=".5:0 .66:4 .76:0 .9:-10 1.06:16 1.2:-6 1.34:3 1.5:0", lamp=".3:0 .4:-7 .5:3 .6:-3 .72:0 .92:-26 1.08:-46 1.22:16 1.38:-6 1.54:0", abd=".84:0 1.0:-22 1.18:8 1.36:0", head=".52:0 .66:-14 .76:-4 .96:-16 1.12:8 1.28:-5 1.44:0", eyelid=".12:0 .22:-.7 .5:-.6 .56:0 .62:-.9 .9:-.4 1.04:0", iris_x=".2:0 .26:-6 .36:-6 .42:8 .52:8 .62:0 .7:-5 .9:-5 1.05:0", lid=".5:0 .62:-.7 .7:-.1 .84:-.8 1.02:0",
        an1=".56:0 .7:-20 .82:-12 1.0:0", an2=".56:0 .7:-24 .84:-14 1.0:0", af1=".56:0 .72:14 .84:8 1.0:0", af2=".56:0 .72:-20 .86:-10 1.0:0", ely=".62:0 .74:14 .84:4 1.0:26 1.14:34 1.3:-8 1.46:0", wing=".66:0 .8:8 1.0:30 1.14:-26 1.3:12 1.46:0", elyf=".6:0 .74:20 .86:6 1.02:30 1.16:20 1.32:-6 1.48:0", wingf=".66:0 .82:10 1.02:28 1.16:-22 1.32:10 1.48:0", **legs(".84:0 1.02:22 1.18:-14 1.36:4 1.5:0"), **horns(".5:0 .62:-26 .76:-10 .96:-26 1.14:14 1.32:-4 1.5:0"))
    # Stanca: per una volta la luce non recita. L'occhio e' mezzo chiuso, la lampada striscia quasi a terra, lei le sta curva sopra con le braccia che pendono; tre
    # remate faticose e si ricomincia a scendere.
    do("stanco", 3.8, loop=True, y="0:-3 .8:-6 1.6:-9 2.1:-10 2.45:2 2.8:-3 3.1:0 3.8:-3", dive="0:13 1.2:17 2.1:21 2.5:8 2.9:13 3.8:13", abd="0:-9 1.2:-13 2.1:-17 2.5:4 2.9:-8 3.8:-9", lamp=[wave(6.0, 0.1, 1), "0:-6 1.2:-8 2.1:-8 2.55:6 3.0:-10 3.8:-6"], head="0:16 1.2:21 2.1:29 2.5:9 2.9:15 3.8:16", nod="0:3 2.1:6 2.5:1 3.8:3", eyelid="0:.5 1.0:.62 1.8:.85 2.2:1 2.42:.3 2.9:.42 3.8:.5", iris_x="0:-3 .9:-3 1.1:3 2.3:3 2.5:-3 3.8:-3", iris_y="0:2 3.8:2", lid="0:.5 1.2:.65 2.0:.9 2.2:1 2.42:.25 2.9:.4 3.8:.5",
       **arms("0:16 1.2:20 2.1:26 2.5:6 2.9:16 3.8:16", "0:50 1.2:56 2.1:62 2.55:34 3.0:52 3.8:50", "0:44 1.2:50 2.1:56 2.5:32 2.9:44 3.8:44", "0:26 1.2:30 2.1:36 2.55:14 3.0:28 3.8:26"), **sails(3.8, 6, "0:.6 1.8:.5 2.2:1.6 3.0:1.3 3.4:.7 3.8:.6", "0:.34 1.2:.42 2.1:.54 2.45:.05 2.9:.24 3.8:.34", loop=True), **legs("0:-10 2.1:-15 2.5:14 2.9:-12 3.8:-10"), **horns("0:26 1.2:32 2.1:42 2.5:6 2.9:20 3.8:26"))
    # Impaurita: tiene la lampada stretta e le tappa la luce con le chele; trema tutta, le ali chiuse addosso. Da sotto, l'occhio spalancato guarda dappertutto.
    do("teme", 1.8, loop=True, x=[lambda p: 1.3 * np.sin(TAU * 22 * p), "0:-9 .8:-9 .95:-14 1.3:-12 1.8:-9"], y=[wave(1.6, 0.0, 2), "0:0 .8:0 .95:-5 1.3:-2 1.8:0"], rear="0:10 .8:10 .95:15 1.3:12 1.8:10", abd="0:-46 .8:-46 .95:-52 1.8:-46", lamp=["0:-62 .8:-62 .95:-70 1.3:-64 1.8:-62", lambda p: 1.2 * np.sin(TAU * 22 * p + 2)], head=["0:26 .8:26 .95:32 1.3:28 1.8:26", lambda p: 1.0 * np.sin(TAU * 22 * p + 1)], reach="0:-5 1.8:-5", iris_x="0:-6 .3:-6 .38:9 .74:9 .82:-6 1.1:-6 1.2:4 1.5:4 1.6:-6 1.8:-6", iris_lungo="0:-.24 1.8:-.24", iris_largo="0:-.24 1.8:-.24", eyelid="0:0 .9:0 .96:1 1.08:1 1.16:0 1.8:0",
       **arms("0:10 .95:16 1.8:10", "0:54 .95:60 1.8:54", "0:24 .95:30 1.8:24", "0:42 .95:48 1.8:42"), **sails(1.8, 5, "0:1.6 1.8:1.6", "0:.84 .8:.84 .95:1.0 1.3:.88 1.8:.84", loop=True), **legs("0:-26 .95:-34 1.8:-26"), **horns([lambda p: 2.0 * np.sin(TAU * 22 * p), "0:-46 .95:-54 1.8:-46"]), lid="0:0 .9:0 .96:1 1.2:1 1.3:0 1.8:0")
    # Pronta: la lampada e' nascosta, fioca e a occhio socchiuso, tenuta in alto dietro le ali; davanti restano le braccia, aperte ad artiglio, che si allargano una dopo
    # l'altra. Le ali non battono: vibrano.
    do("pronto", 1.4, loop=True, x="0:3 .35:7 .7:2 1.05:8 1.4:3", y=wave(2.0, 0.1, 2, -2.0), dive=wave(2.5, 0.2, 1, 13.0), abd=wave(3.0, 0.3, 1, 38.0), lamp=wave(5.0, 0.4, 1, 80.0), head=wave(2.0, 0.0, 1, -6.0), eyelid=.5, iris_x="0:-6 1.4:-6",
       an1="0:-62 .35:-54 .7:-64 1.05:-68 1.4:-62", an2="0:40 .25:28 .5:58 .7:40 1.4:40", an1_lungo=.45, an2_lungo=.35, an2_largo=.2, af1="0:-46 .35:-42 .7:-48 1.05:-57 1.4:-46", af2="0:-6 .7:-6 .95:-26 1.2:8 1.4:-6", af1_lungo=.95, af2_lungo=.4, af2_largo=.2, **sails(1.4, 14, "0:.55 1.4:.55", show="0:.5 .7:.65 1.4:.5", loop=True), **legs(wave(4.0, 0.4, 1, 32.0)), **horns(wave(5.0, 0.2, 2, -34.0)))
    # Contenta: fa girare la lampada, un giro intero dietro la schiena, come una lanterna in cima a una corda, e la riprende al volo.
    do("esulta", y=".08:-6 .2:12 .36:16 .5:4 .6:-2 .66:0", rear=".08:-8 .22:12 .38:10 .54:-4 .64:0", abd=".08:14 .24:-14 .42:12 .54:-6 .64:0", lamp=".08:26 .14:0 .3:-190 .44:-344 .5:-372 .58:-356 .64:-360 .66:-360", head=".1:8 .24:-10 .4:-6 .54:6 .64:0", iris_x=".1:0 .2:-5 .5:-5 .6:0", eyelid=".4:0 .5:1 .58:1 .64:0", lid=".12:0 .18:1 .46:1 .54:0", **arms(".08:12 .22:-40 .38:-34 .54:6 .64:0", ".08:8 .22:-20 .3:16 .38:-20 .46:16 .56:0", ".08:12 .22:-28 .38:-22 .54:6 .64:0", ".08:8 .22:20 .3:-16 .38:20 .46:-14 .56:0"), **sails(0.66, 2, "0:1 .2:1.6 .5:1.6 .66:1", show="0:0 .2:.8 .42:.7 .58:0"), **legs(".08:-12 .22:20 .4:14 .56:-6 .65:0"), **horns(".08:-12 .22:18 .4:12 .56:-6 .65:0"))
    # Vinto: il sipario. Si raccoglie nelle sue ali, buia; poi le apre tutte, braccia larghe, e porge la lampada in avanti, che fa l'occhiolino con calma. L'inchino e' suo.
    do("trionfa", y=".1:-7 .2:-8 .34:20 .5:24 .82:22 .96:6 1.08:0", x=".2:3 .34:-6 .82:-6 1.0:0", rear=".1:-6 .2:-8 .34:27 .5:30 .66:28 .82:30 .98:-3 1.1:0", abd=".1:10 .2:14 .34:-30 .5:-42 .82:-40 .98:4 1.1:0", lamp=".1:18 .2:24 .32:-30 .44:-72 .6:-62 .8:-70 .96:14 1.08:0", head=".2:18 .34:-6 .5:-10 .6:4 .74:6 .86:-6 1.0:3 1.1:0", eyelid=".1:0 .18:1 .3:1 .38:0 .56:0 .64:1 .74:1 .82:0", iris_x=".36:0 .44:-6 .86:-6 1.0:0", lid=".12:0 .18:1 .28:1 .34:0 .54:0 .62:.55 .8:.55 .88:0",
       **arms(".1:14 .2:26 .34:-22 .5:-30 .66:-24 .82:-30 .98:5 1.1:0", ".1:20 .2:44 .34:-4 .5:8 .66:0 .82:8 .98:-4 1.1:0", ".1:16 .2:38 .34:-50 .5:-58 .66:-52 .82:-58 .98:5 1.1:0", ".1:14 .2:30 .34:6 .5:20 .66:12 .82:20 .98:-4 1.1:0"), **sails(1.12, 2, "0:1 .2:.2 .4:.6 .8:.5 1.12:1", "0:0 .1:.5 .2:.95 .26:.8 .32:0", "0:0 .28:0 .36:1.45 .46:1.2 .8:1.3 .96:.1 1.08:0"), **legs(".1:-10 .2:-18 .36:22 .6:16 .82:20 1.0:-6 1.1:0"), **horns(".1:-14 .2:-28 .36:22 .5:26 .66:16 .82:24 1.0:-6 1.1:0"))
    # Sussulta: la lampada chiude l'occhio di colpo e le scappa sotto la pancia; lei allarga tutto per sembrare piu' grande, un attimo, e la cerca con lo sguardo.
    do("sussulta", y=".07:15 .16:12 .28:-2 .42:0", x=".07:-10 .2:-14 .4:-6 .58:0", rear=".07:16 .18:12 .3:2 .46:0", abd=".07:18 .18:8 .32:-3 .5:0", lamp=".06:44 .16:22 .26:32 .4:-6 .54:0", head=".07:-14 .17:-4 .24:24 .36:22 .5:0", eyelid=".04:1 .28:1 .34:.4 .42:.4 .5:0", iris_x=".28:0 .34:-6 .4:7 .5:0", **arms(".07:-40 .18:-34 .32:4 .5:0", ".07:26 .18:20 .32:-4 .5:0", ".07:-30 .18:-24 .32:4 .5:0", ".07:28 .18:20 .32:-4 .5:0"), **sails(0.6, 1, "0:1 .06:.2 .24:.4 .6:1", show="0:0 .06:1.4 .17:1.1 .3:.1 .46:0"), **legs(".07:28 .18:16 .3:-6 .46:0"), **horns(".07:30 .18:-14 .3:12 .48:0"))
    afloat(made, HOVER, lost=0.56, found=(0.6, 0.8))
    for title, pixels in (("cammina", 62.0), ("incede", 177.0), ("corre", 180.0), ("galoppa", 285.0)):
        made[title]["stride"] = pixels
    lights = {
        "fermo": "0:1 1.4:.9 2.2:.9 2.8:1.32 3.6:1.32 4.2:1 6.0:1", "cammina": "0:1 .3:1.2 .7:1.2 1.0:1 1.3:1", "incede": "0:1.2 .3:1.45 .6:1.2 .9:1.45 1.2:1.2", "corre": 1.0, "galoppa": 1.0,
        "morde": "0:1 .08:.5 .14:.05 .72:.05 .82:.6 .94:1 1.15:1", "piomba": "0:1 .08:.3 .14:.05 .6:.05 .68:.6 .72:1.6 .95:1.5 1.12:1 1.4:1",
        "soffia": "0:1 .1:.6 .2:.1 .31:.1 .36:1.8 .74:1.8 .86:1 1.15:1", "posa": "0:1 .12:.6 .32:.6 .4:1.35 .62:1.35 .72:.7 .9:1 1.15:1", "chiama": "0:1 .12:.9 .26:1.45 .95:1.45 1.12:1 1.3:1",
        "incita": "0:1 .2:.7 .42:.6 .56:.85 .72:1.2 .9:1.6 1.08:1.6 1.28:1 1.5:1", "colpito": "0:1 .05:.5 .1:.2 .5:.2 .62:.5 .76:.7 .9:1 1.05:1", "schiva": "0:1 .06:1.4 .26:1.4 .34:.7 .46:1 .55:1", "balza": "0:1 .2:.7 .36:.4 .48:.4 .6:1 .7:1",
        "cade": "0:1 .08:.6 .18:.7 .28:.4 .38:.2 .48:.0 1.0:.0", "si_rialza": "0:0 .16:0 .26:.3 .56:.3 .62:.05 .72:.05 .84:.5 1.0:.8 1.12:1.35 1.3:1.3 1.46:1 1.7:1",
        "stanco": .4, "teme": "0:.3 .84:.3 .95:.0 1.1:.0 1.25:.3 1.8:.3", "pronto": .3, "esulta": "0:1 .12:1.4 .5:1.5 .62:1 .66:1", "trionfa": "0:1 .1:.4 .2:.05 .28:.05 .4:1.7 .6:1.6 .7:1.3 .86:1.6 1.0:1 1.12:1", "sussulta": "0:1 .03:.1 .28:.1 .38:.5 .5:1 .6:1"}
    lidded(made)
    # La lampada è lontana dal corpo: arriva piano, e l'occhio con lei.
    lamp = ["abd", "lamp", "iris", "eyelid"] + [f"glow_{level}{part}" for level in LEVELS for part in ("", "_iris", "_rim", "_lid")] + ["glow_lit"]
    made["teme"]["slow"] = (0.45, lamp + ["ear_near", "ear_near2", "ear_far", "ear_far2"])
    made["pronto"]["slow"] = (0.6, lamp)
    shine(made, lights, rays=RINGS, burst=0.26, reach=0.42, even=True, swell=0.05, more={"_iris": "iris", "_rim": "lamp", "_lid": "eyelid"})
    for clip in made.values():
        # Accesa com'e' nel disegno, ma via da sotto le zampe: si passa alla lampada dipinta, che non ne ha i resti.
        t = clip["tracks"]
        zero = np.zeros(len(np.asarray(t["body.y"])))
        far = sum(np.abs(np.asarray(t.get(f"{name}", zero), float)) for name in ("lamp.giro", "abd.giro", "lamp.x", "lamp.y"))
        other = np.min([np.asarray(t[f"glow_{name}.via"], float) for name, *_ in LEVELS], 0)
        t["glow_lit.via"] = np.where((far > 14.0) & (other > 0.5), 0.0, 1.0)
        for what in ("lungo", "largo"):
            t[f"glow_lit.{what}"] = np.asarray(t.get(f"lamp.{what}", zero), float)
    for ring in RINGS[1:]:      # posata a terra: gli archi di sotto finirebbero nel terreno
        made["posa"]["tracks"][f"{ring}.via"] = np.ones_like(made["posa"]["tracks"][f"{ring}.via"])
    return made


def lidded(made):
    """La palpebra della lampada: nelle righe 0 = aperta e 1 = chiusa, nelle ossa e' una misura (0 = chiusa come nel disegno)."""
    for clip in made.values():
        t = clip["tracks"]
        shut = np.clip(np.asarray(t.pop("eyelid.giro", np.zeros(len(np.asarray(t["body.y"])))), float), 0, 1)
        # A meta' strada e' larga quanto l'occhio li' (una mandorla), se no il suo orlo uscirebbe dagli angoli.
        t["eyelid.largo"] = np.clip(shut / 0.72, 0.05, 1) ** 0.75 - 1.0
        t["eyelid.lungo"], t["eyelid.via"] = shut - 1.0, np.where(shut < 0.2, 1.0, 0.0)
