"""La planaria piccola: gommosa e affettuosa. Comanda la testa: si tira come un elastico, si appallottola, si gonfia, abbraccia coi lobi.
L'occhietto sul fianco pero' fa per conto suo: guarda da un'altra parte, ammicca in ritardo, si spalanca quando lei si nasconde. Se le
danno una botta trema come gelatina e per un attimo sono quasi in due. Sorride sempre. Svenendo si scioglie in una pozzetta."""

import numpy as np

import rig_flatworm as fw
import rig_squid
from rig_four import TAU, WHEN, curve, follow, layers
from rig_float import EVEN
from rig_moves import wave
from rig_squid import size

times = rig_squid.times
SHARES = (0.3, 0.26, 0.2, 0.14, 0.1)
FAR_SHARES = (0.22, 0.26, 0.24, 0.16, 0.12)
LIDS = {"near": (20.5, 19.0, 23.5, 20.2), "far": (8.8, 14.6, 19.2, 8.6), "bud": (9.6, 8.6, 11.2, 9.4)}


def droop(near, far=None, lag=0.03):
    """I lobi piegati alla radice, che pendono davanti alla faccia come orecchie bagnate."""
    far = near if far is None else far
    return layers(follow({f"ln{k + 1}": s for k, s in enumerate((0.6, 0.52, 0.06, -0.2, -0.26))}, near, lag), follow({f"lf{k + 1}": s for k, s in enumerate((0.6, 0.42, 0.1, -0.16, -0.26))}, far, lag))


def horns(near, far=None, lag=0.022):
    """I due lobi (gradi della punta, + = verso il muso)."""
    far = near if far is None else far
    return layers(follow({f"ln{k + 1}": s for k, s in enumerate(SHARES)}, near, lag), follow({f"lf{k + 1}": 0.75 * s for k, s in enumerate(FAR_SHARES)}, far, lag))


def curl(how, lag=0.03):
    """La codina (+ = si alza e si arriccia)."""
    return follow({"tail1": 0.22, "tail2": 0.28, "tail3": 0.28, "tail4": 0.22}, how, lag)


def look(x=0.0, y=0.0):
    """Dove guarda la faccia (pixel)."""
    return {"iris_near_x": x, "iris_near_y": y, "iris_far_x": times(x, 0.45), "iris_far_y": y}


def peek(x=0.0, y=0.0, big=0.0, wink=0.0):
    """L'occhietto sul fianco: dove guarda, quanto si gonfia, quanto e' chiuso."""
    return {"iris_bud_x": x, "iris_bud_y": y, **size("bud", big, EVEN), "lid_bud": wink}


def shut(how):
    return {"lid_near": how, "lid_far": how}


def oh(how):
    """La bocca tonda: 0 = il sorriso, 1 = una O (si vede da 0.3 in su)."""
    return {"mouth_open": how}


def clips(r, points, weights):
    made = {}
    write = fw.do_with(r, made, {**WHEN, "colpito": (1.0, None)})

    def do(title, s=None, loop=False, stretch=0.0, full=0.0, **how):
        """stretch = lungo e sottile (meno = schiacciato come una frittella); full = gonfio."""
        open_ = how.pop("mouth_open", 0.0)
        clip = write(title, s, loop, **how)
        t, s = clip["tracks"], clip["seconds"]
        a, b = curve(s, stretch, loop), curve(s, full, loop)
        for bone, much, round_ in (("body", 0.9, 0.8), ("hips", 0.85, 0.7), ("chest", 1.0, 1.0), ("head", 0.3, 0.3)):
            t[f"{bone}.lungo"] = t.get(f"{bone}.lungo", 0.0) + much * a + 0.45 * round_ * b
            t[f"{bone}.largo"] = t.get(f"{bone}.largo", 0.0) + much * np.where(a > 0, -0.3 * a, -0.95 * a) + 1.15 * round_ * b
        mouth = curve(s, open_, loop)
        t["mouth.via"] = np.where(mouth > 0.3, 1.0, 0.0)
        t["oh.via"] = 1.0 - t["mouth.via"]
        t["oh.lungo"], t["oh.largo"] = mouth - 1.0, 1.4 * (mouth - 1.0)
        return clip

    # Fermo: respira. L'occhietto si sveglia, si gonfia e guarda indietro per conto suo; lei non se ne accorge. Lei ammicca; lui, un attimo dopo.
    do("fermo", 5.2, loop=True, stretch=[wave(0.03, 0.0, 3), "0:0 2.0:0 2.5:.05 3.2:.04 3.8:0 5.2:0"], full=wave(0.018, 0.3, 3), x="0:0 1.8:0 2.5:3 3.3:3 4.0:0 5.2:0", head=[wave(1.6, 0.12, 3), "0:0 1.7:0 2.3:-7 3.2:-6 3.9:0 5.2:0"], chest_x=wave(1.5, 0.25, 3),
       **layers(horns(wave(9.0, 0.2, 3), wave(8.0, 0.32, 3)), horns("0:0 1.8:0 2.35:20 2.9:-8 3.4:4 3.9:0 5.2:0"), curl([wave(11.0, 0.35, 3), "0:0 .5:0 .9:24 1.6:18 2.2:0 5.2:0"])), **look("0:0 1.5:0 1.65:3.5 3.3:3.5 3.45:0 5.2:0", "0:0 1.5:0 1.65:1.5 3.3:1.5 3.45:0 5.2:0"),
       **shut("0:0 .3:0 .38:1 .46:0 3.5:0 3.58:1 3.68:0 5.2:0"), **peek("0:0 .55:0 .65:-3 1.5:-3 1.6:-3 2.0:-3 2.1:2.5 2.9:2.5 3.0:0 5.2:0", "0:0 .55:0 .65:1.5 1.5:1.5 2.0:1.5 2.1:-1 2.9:-1 3.0:0 5.2:0", "0:0 .45:0 .65:.42 .8:.32 2.9:.32 3.2:0 5.2:0", "0:0 .4:.5 .55:0 3.86:0 3.96:1 4.14:1 4.26:0 5.2:0"))
    # Cammina: a fisarmonica: il sedere si avvicina e la schiena fa la gobba, poi il davanti si allunga in avanti.
    clip = do("cammina", 1.16, loop=True, stretch=wave(0.1, 0.0, 1, 0.02), x=wave(3.0, 0.1, 1), y=wave(1.6, 0.35, 1, 1.0), hips_x=wave(13.0, 0.0, 1), hips_y=wave(3.0, 0.12, 1, 3.0), chest_x=wave(-11.0, 0.05, 1), chest_y=wave(4.0, 0.1, 1), reach=wave(-8.0, 0.1, 1), head=wave(5.0, 0.0, 1), **layers(horns(wave(17.0, 0.3, 1), wave(17.0, 0.36, 1)), curl(wave(15.0, 0.4, 1))), **look(2.5), **peek(0.0, 0.0, wave(0.08, 0.3, 1), 0.0))
    fw.paws(r, clip, {"sole5": 0.1, "sole4": 0.24, "sole3": 0.4, "sole2": 0.56, "sole1": 0.7}, 0.6, 34.0, {"sole1": 7.0, "sole2": 7.0, "sole3": 9.0, "sole4": 8.0, "sole5": 5.0}, 8.0)
    # Corre: la fisarmonica svelta svelta, buttato in avanti, i lobi che sventolano dietro.
    clip = do("corre", 0.5, loop=True, stretch=wave(0.17, 0.0, 1, 0.0), x=wave(5.0, 0.15, 1), y=wave(4.0, 0.2, 1, 3.0), roll=wave(2.5, 0.6, 1, 4.0), hips_x=wave(20.0, 0.0, 1), hips_y=wave(7.0, 0.12, 1, 6.0), chest_x=wave(-16.0, 0.05, 1, 4.0), chest_y=wave(6.0, 0.1, 1), reach=wave(-12.0, 0.1, 1, 5.0), head=wave(8.0, 0.0, 1, 2.0), **layers(horns(wave(22.0, 0.35, 1, -26.0), wave(22.0, 0.42, 1, -40.0)), curl(wave(24.0, 0.45, 1, -10.0))), **look(3.5), **shut(0.12), **peek(-2.0, 0.0, wave(0.12, 0.3, 1), 0.0))
    fw.paws(r, clip, {"sole5": 0.08, "sole4": 0.2, "sole3": 0.34, "sole2": 0.5, "sole1": 0.62}, 0.44, 48.0, {"sole1": 12.0, "sole2": 11.0, "sole3": 13.0, "sole4": 13.0, "sole5": 10.0}, 14.0)
    # Galoppa: una palla di gomma: si schiaccia, si spara avanti lungo lungo, rimbalza.
    clip = do("galoppa", 0.46, loop=True, carry="0:0 .05:0 .09:1 .39:1 .425:0 .46:0", y="0:-4 .04:-4 .1:10 .22:40 .34:20 .43:-2 .46:-4", x="0:0 .04:-12 .1:4 .22:10 .36:14 .43:10 .46:0", roll="0:8 .04:8 .11:-12 .24:-2 .38:12 .46:8", stretch="0:-.2 .04:-.24 .1:.24 .2:.16 .3:0 .38:.06 .46:-.2", chest_x="0:-8 .04:-12 .11:14 .25:6 .43:-2 .46:-8", reach="0:-8 .04:-10 .11:16 .25:6 .43:0 .46:-8", hips_x="0:12 .04:14 .12:-14 .25:-2 .43:4 .46:12", head="0:-8 .04:-10 .12:12 .25:0 .43:-4 .46:-8",
              **layers(horns("0:20 .05:26 .14:-62 .26:-46 .37:6 .46:20"), curl("0:16 .05:26 .14:-52 .28:-24 .46:16")), **look(3.0), **shut("0:.5 .04:.7 .1:0 .4:0 .46:.5"), **peek(0.0, 0.0, "0:.2 .04:.3 .16:-.1 .4:.1 .46:.2", 0.0))
    fw.paws(r, clip, {f"sole{k}": 0.94 for k in range(1, 6)}, 0.2, 94.0, 1.0, 4.0)
    # Colpisce: si tira indietro come la gomma di una fionda, la coda incollata a terra... e parte: tutto il davanti si allunga e la testa arriva coi lobi. Poi si riavvolge di scatto e trema.
    do("morde", carry=0.0, x=".14:-4 .32:-14 .39:-16 .46:12 .56:9 .68:-6 .8:3 .92:0", stretch=".12:.05 .32:-.2 .4:-.24 .455:-.04 .56:-.02 .67:-.2 .76:.12 .87:-.07 .98:.03 1.08:0", chest_x=".14:-6 .32:-18 .4:-20 .46:44 .56:38 .67:-12 .78:5 .9:0", reach=".14:-6 .32:-20 .4:-22 .455:62 .5:55 .57:49 .67:-14 .78:7 .9:-2 1.0:0", chest_y=".32:3 .4:4 .46:-4 .6:0", nod=".32:-3 .4:-5 .46:8 .56:6 .67:0", hips_x=".32:8 .4:10 .46:-6 .56:-2 .68:10 .8:-3 .92:0", roll=".32:-5 .4:-6 .46:5 .58:4 .7:-3 .85:0", head=".14:-6 .32:-26 .4:-30 .46:38 .52:30 .58:24 .68:-14 .8:7 .92:0",
       **layers(horns(".14:-10 .32:-44 .4:-50 .45:20 .49:104 .56:78 .66:-30 .78:26 .9:-10 1.04:0", ".14:-10 .32:-50 .4:-58 .45:10 .49:72 .56:54 .66:-34 .78:24 .9:-10 1.04:0", 0.008), curl(".32:30 .4:36 .48:-44 .6:-30 .72:30 .84:-14 1.0:0")), **shut(".2:0 .34:.35 .43:.35 .47:1 .58:1 .66:0"), **look(".1:0 .16:4 .42:4 .7:0"), **peek(".1:0 .16:-3 .44:-3 .5:3 .8:3 .92:0", 0.0, ".3:0 .4:.2 .47:.55 .66:.4 .9:0", ".96:0 1.02:1 1.08:0"),
       soles={"sole1": {"x": ".32:-10 .4:-12 .46:24 .57:20 .68:-6 .8:0", "y": ".4:0 .43:7 .46:0 .57:0 .62:6 .68:0"}, "sole2": {"x": ".32:-7 .4:-8 .46:14 .57:11 .68:-4 .8:0"}, "sole4": {"x": ".32:4 .46:-2 .6:0"}})
    # Piomba: si arrotola in una palla, coi lobi e la coda attorno; schizza su girando su se stesso e ricade: SPLAT, una frittella con gli occhi. Poi si ritira su tremando.
    do("piomba", carry=".24:0 .3:1 .64:1 .69:0", tumble=0.0, y=".12:-4 .27:-8 .4:62 .5:80 .58:66 .68:0 1.2:0", x=".27:-6 .5:12 .68:16 .95:12 1.25:0", roll=".12:4 .27:-12 .34:20 .62:352 .68:360 1.4:360", stretch=".12:-.1 .27:-.4 .34:.2 .4:-.2 .5:-.27 .58:-.24 .65:.16 .69:-.58 .78:-.46 .84:-.52 .96:-.42 1.04:.22 1.13:-.12 1.23:.05 1.33:0", full=".3:0 .42:.06 .56:.08 .66:0", head=".12:8 .27:26 .34:6 .41:34 .6:34 .66:4 .7:-8 .9:-6 1.02:8 1.14:-4 1.28:0", head_lungo=".6:0 .66:.1 .69:-.22 .78:-.14 .84:-.18 .96:-.12 1.04:.1 1.15:0", head_largo=".6:0 .69:.18 .78:.1 .84:.14 .96:.1 1.05:0", chest_x=".27:-6 .41:-14 .6:-12 .68:4 .9:2 1.1:0", reach=".27:-4 .41:-24 .6:-22 .68:10 .92:6 1.1:0", nod=".27:2 .41:22 .6:20 .66:4 .69:30 .78:22 .84:26 .96:20 1.05:-4 1.15:0", hips_x=".41:22 .6:20 .69:-8 .9:-6 1.1:0", hips_y=".44:10 .58:8 .68:0",
       **layers(horns(".12:14 .27:90 .32:70 .4:214 .6:206 .67:60 .72:-74 .82:-44 .93:-56 1.04:44 1.15:-16 1.3:0", ".12:14 .27:70 .32:60 .4:150 .6:146 .67:40 .72:76 .82:50 .93:60 1.04:36 1.15:-16 1.3:0", 0.012), curl(".27:44 .33:10 .41:120 .6:112 .67:10 .7:-46 .8:-30 .92:-36 1.05:30 1.16:-12 1.3:0")), **shut(".2:0 .28:1 .62:1 .67:.2 .7:0 .98:0 1.04:.8 1.12:0"), **look(".68:0 .74:3 .84:3 .88:-3 .97:-3 1.05:0", ".68:0 .74:-2 .97:-2 1.05:0"), **peek(".68:0 .72:0 .8:-3 .96:3 1.1:0", ".68:0 .74:2 1.0:2 1.1:0", ".3:0 .36:.3 .6:.3 .67:-.2 .72:.75 .95:.55 1.05:0", 0.0), **oh(".67:0 .69:1 .8:.7 .9:.2 1.0:0"))
    # Soffia: si riempie dal basso come un palloncino, a occhi chiusi, le guance piene... e sputa una bolla sola, enorme. Lui resta sgonfio, e l'occhietto la guarda andare via.
    do("soffia", carry=0.0, x=".12:-3 .3:-9 .36:-12 .42:12 .52:6 .7:-3 .9:0", full=".08:-.03 .2:.16 .3:.5 .36:.6 .42:.02 .5:-.13 .66:-.08 .8:.02 .95:0", stretch=".1:-.05 .3:.06 .36:.1 .42:-.2 .52:-.1 .62:-.2 .74:-.05 .86:.05 1.0:0", head=".12:6 .3:-18 .36:-24 .42:20 .52:12 .66:8 .8:-3 .95:0", head_lungo=".12:0 .3:.15 .36:.22 .41:-.12 .52:-.04 .7:0", head_largo=".12:0 .3:.3 .36:.42 .41:-.06 .52:0", chest_x=".3:-6 .36:-8 .42:16 .54:8 .75:0", reach=".12:2 .3:-10 .36:-14 .42:26 .5:18 .66:4 .85:0",
       **layers(horns(".12:12 .3:-34 .36:-42 .43:62 .52:34 .64:50 .78:12 .92:-6 1.05:0", ".12:12 .3:-30 .36:-36 .43:50 .52:30 .64:40 .78:10 .92:-6 1.05:0", 0.014), curl(".12:-10 .3:40 .36:50 .43:-40 .56:-20 .72:-26 .88:10 1.05:0")), **shut(".14:0 .26:1 .37:1 .4:.6 .5:0 1.0:0"), **peek(".36:0 .42:3 .9:3 1.0:0", ".4:0 .6:3 .9:2 1.0:0", ".1:0 .3:.3 .36:.4 .43:.1 .55:.5 .85:.4 1.0:0", 0.0), **look(".42:0 .5:4 .86:4 .96:0", ".5:0 .7:2 .86:2 .96:0"), **oh(".05:0 .1:1 .2:1 .25:0 .37:0 .4:1.5 .56:1.2 .66:.4 .74:0"),
       soles={"sole1": {"y": ".2:0 .3:5 .37:7 .42:0", "x": ".36:-3 .42:6 .7:0"}, "sole5": {"y": ".3:3 .36:4 .42:0"}})
    # Posa: si china e da' un bacio alla terra: le labbra restano incollate, lui tira, si allunga come un formaggio filante, e SCIOCK, si stacca.
    do("posa", carry=0.0, x=".12:-5 .3:10 .5:6 .62:-10 .7:-14 .76:-4 .88:2 1.0:0", stretch=".12:.12 .3:-.12 .4:-.16 .5:-.1 .7:0 .76:.24 .85:-.12 .95:.04 1.05:0", roll=".12:-5 .3:9 .5:8 .7:-2 .8:-6 .95:0", chest_x=".12:-4 .3:12 .5:12 .7:-6 .78:-6 .95:0", chest_y=".12:4 .3:-12 .5:-12 .7:-6 .78:6 .95:0", reach=".12:-6 .3:22 .5:22 .7:26 .75:-14 .86:5 .98:0", nod=".12:-6 .3:58 .5:62 .7:62 .75:-10 .86:0", head=".12:-14 .3:20 .4:24 .5:22 .7:12 .75:-20 .86:8 .98:0", head_lungo=".12:0 .32:-.1 .5:-.06 .7:.1 .75:-.06 .85:0", hips_y=".3:4 .5:6 .7:0", hips_x=".5:0 .7:-8 .8:4 .95:0",
       **layers(horns(".12:-20 .3:90 .42:70 .52:84 .7:60 .77:-60 .88:24 1.0:0", ".12:-20 .3:70 .42:52 .52:62 .7:44 .77:-60 .88:24 1.0:0", 0.016), curl(".12:20 .3:-24 .42:20 .5:-10 .58:24 .7:40 .78:-26 .9:10 1.05:0")), **shut(".2:0 .3:1 .72:1 .8:0"), **peek(".3:0 .36:-3 .5:3 .62:-3 .74:0", 0.0, ".3:0 .4:.4 .7:.4 .8:0", ".78:0 .84:1 .92:0"))
    # Chiama: si tira su in piedi, altissimo e sottile come uno spaghetto, e agita i lobi intrecciati come un'antenna; l'occhietto guarda il cielo piu' di tutti.
    do("chiama", carry=0.0, y=".12:-3 .3:0 .86:0 1.0:-3 1.15:0", x=".12:2 .3:-6 .45:4 .6:-6 .75:4 .9:-2 1.1:0", stretch=".13:-.26 .3:.4 .4:.32 .5:.38 .62:.33 .74:.4 .86:.34 .98:-.2 1.08:.08 1.2:0", chest_x=".3:-10 .45:6 .6:-12 .75:4 .9:-4 1.1:0", reach=".13:4 .3:-22 .45:-6 .6:-26 .75:-8 .9:-6 1.1:0", nod=".13:4 .3:-8 .8:-8 1.0:4 1.15:0", head=".13:12 .3:-24 .45:-14 .6:-28 .75:-14 .88:-10 1.0:10 1.14:0", hips_x=".3:4 .86:4 1.05:0",
       **layers(horns(".13:-24 .28:58 .4:34 .5:62 .6:36 .7:64 .8:40 .9:20 1.0:-22 1.12:8 1.25:0", ".13:-24 .28:-10 .4:10 .5:-14 .6:10 .7:-14 .8:8 .9:-10 1.0:-22 1.12:8 1.25:0", 0.018), curl(".13:-20 .3:50 .45:30 .6:52 .75:30 .88:40 1.0:-10 1.2:0")), **look(".2:0 .28:1 .88:1 1.0:0", ".2:0 .28:3.5 .88:3.5 1.0:0"), **peek(".2:0 .3:1.5 .88:1.5 1.0:0", ".2:0 .28:2 .88:2 1.0:0", ".13:-.2 .28:.8 .4:.6 .5:.85 .62:.65 .74:.9 .88:.6 1.05:0", 0.0), **oh(".2:0 .28:1 .38:.6 .48:1.1 .58:.6 .68:1.1 .8:.6 .88:0"), soles={"sole5": {"x": ".3:10 .86:10 1.0:0"}, "sole1": {"x": ".3:-10 .86:-10 1.0:0"}, "sole2": {"x": ".3:-6 .86:-6 1.0:0"}})
    # Incita: allarga i lobi, abbraccia l'aria davanti e stringe, due strizzate; poi li spalanca in avanti: vai!
    do("incita", carry=0.0, x=".14:-8 .32:12 .55:12 .7:6 .82:-8 .94:16 1.1:12 1.35:0", stretch=".14:.14 .32:-.04 .4:-.2 .48:-.04 .56:-.24 .66:-.06 .82:-.22 .94:.22 1.06:.1 1.2:-.1 1.36:0", chest_x=".14:-6 .32:12 .56:12 .82:-10 .94:20 1.1:14 1.35:0", reach=".14:-10 .32:14 .56:12 .82:-14 .94:26 1.1:18 1.35:0", head=".14:-16 .32:16 .4:20 .48:14 .56:22 .7:12 .82:-18 .94:10 1.1:4 1.35:0", nod=".32:6 .56:8 .82:-4 .94:0",
       **layers(horns(".14:-50 .32:120 .4:150 .48:126 .56:154 .68:124 .82:20 .94:96 1.08:80 1.2:92 1.4:0", ".14:-60 .32:64 .4:92 .48:70 .56:96 .68:70 .82:-30 .94:70 1.08:54 1.2:66 1.4:0", 0.016), curl(".14:30 .32:-20 .4:30 .48:0 .56:36 .7:10 .82:40 .94:-36 1.1:-14 1.35:0")), **shut(".22:0 .34:1 .66:1 .78:0 1.12:0 1.18:1 1.26:0"), **look(".7:0 .82:4 1.2:4 1.36:0"), **peek("0:0 .3:0 .36:3 .66:3 .8:0", 0.0, ".3:0 .4:.45 .48:.25 .56:.5 .7:.1 .94:.4 1.2:.2 1.4:0", "1.22:0 1.28:1 1.36:0"), **oh(".84:0 .92:1.2 1.06:.9 1.16:0"))
    # Colpito: la botta gli corre dentro come in un budino, e la testa si sdoppia: un'altra faccia scivola fuori da dietro, sorride anche lei, e viene risucchiata.
    clip = do("colpito", carry=0.0, x=".05:-16 .15:-6 .25:-20 .35:-4 .46:-12 .58:2 .7:0", roll=".05:-6 .14:7 .24:-6 .34:5 .45:-4 .56:2 .7:0", stretch=".04:-.34 .13:.26 .22:-.28 .32:.18 .42:-.16 .52:.1 .63:-.06 .75:.03 .88:0", chest_x=".05:-22 .13:12 .22:-14 .32:10 .42:-8 .54:5 .66:-2 .8:0", reach=".04:-34 .14:14 .24:-6 .34:14 .46:-8 .58:6 .72:-2 .86:0", head=".04:-28 .14:16 .25:-8 .36:12 .48:-8 .6:5 .74:0", hips_x=".05:-16 .14:18 .24:-10 .34:10 .46:-6 .6:3 .75:0", hips_y=".05:8 .15:0 .24:6 .34:0",
       **layers(horns(".04:60 .14:-58 .25:46 .36:-36 .48:24 .6:-14 .74:7 .9:0", ".04:50 .14:-58 .25:40 .36:-34 .48:22 .6:-14 .74:7 .9:0", 0.02), curl(".05:-50 .15:46 .26:-36 .38:26 .5:-16 .64:8 .8:0")), **shut(".02:1 .3:1 .38:.2 .5:0"), **look(".34:0 .4:-4 .54:-4 .6:4 .7:4 .78:0"), **peek(".05:0 .1:-3 .2:3 .3:-3 .4:3 .5:0", ".05:0 .15:2 .25:-2 .35:2 .45:0", ".04:.7 .16:.3 .26:.7 .4:.35 .6:.1 .8:0", ".6:0 .66:1 .74:0"))
    rig_squid.fly(clip, "twin", x=".05:-30 .13:-48 .22:-52 .32:-46 .43:-20 1.0:-20", y=".05:-10 .13:-8 .22:-16 .32:-8 .43:-20 1.0:-20", big=".05:-.16 .13:.02 .22:-.12 .32:.0 .43:-.24 1.0:-.24", turn=".03:0 .13:-10 .22:-4 .32:-12 .42:0 .5:4 1.0:0")
    # Schiva: si spalma: di colpo e' una pozzetta larga, con gli occhi che guardano passare il colpo sopra; poi torna su di scatto.
    do("schiva", carry=0.0, stretch=".05:.12 .13:-.54 .24:-.58 .35:-.54 .43:.26 .5:-.06 .55:0", x=".06:3 .13:-8 .24:-2 .35:-9 .43:4 .55:0", nod=".06:-3 .13:22 .35:23 .44:-4 .55:0", chest_y=".13:-6 .35:-6 .44:0", head=".06:-5 .13:-10 .35:-9 .44:4 .55:0", **layers(horns(".05:14 .13:-66 .24:-52 .35:-58 .45:36 .55:0", ".05:14 .13:-104 .24:-92 .35:-96 .45:36 .55:0", 0.006), curl(".05:16 .13:-60 .35:-52 .45:24 .55:0")), **look(".08:0 .14:4 .22:4 .3:-4 .36:-4 .44:0", ".08:0 .14:4 .36:4 .44:0"), **peek(".12:0 .16:3 .22:3 .3:-3 .36:-3 .44:0", ".12:0 .16:3 .36:3 .44:0", ".06:0 .13:.6 .35:.55 .45:0", 0.0))
    # Torna: il sedere schizza indietro per primo, la faccia resta la' davanti tirata come un elastico, e poi gli arriva addosso e fa BOING.
    do("balza", carry="0:0 .4:0 .7:0", x="0:14 .1:0 .2:-10 .3:-4 .42:-2 .7:0", y="0:4 .1:12 .22:10 .34:0 .7:0", stretch="0:.08 .14:-.08 .3:-.12 .36:-.04 .43:-.32 .52:.16 .6:-.06 .7:0", hips_x="0:-20 .12:-34 .22:-20 .34:4 .42:14 .52:-4 .62:0 .7:0", hips_y="0:4 .12:14 .24:4 .34:0 .7:0", chest_x="0:18 .14:26 .26:20 .37:-12 .46:-10 .55:5 .7:0", reach="0:18 .14:46 .26:38 .37:-18 .46:-10 .55:6 .7:0", head="0:10 .14:18 .26:12 .37:-24 .47:12 .57:-5 .7:0", nod="0:0 .14:-4 .3:-6 .42:6 .55:0 .7:0", **layers(horns("0:20 .14:36 .26:20 .38:-60 .47:44 .57:-14 .7:0", None, 0.012), curl("0:-30 .12:-50 .24:-20 .36:40 .48:-18 .6:6 .7:0")), **shut("0:0 .3:0 .36:1 .46:1 .52:0 .7:0"), **peek("0:0 .06:-3 .3:-3 .4:0 .7:0", 0.0, "0:.2 .2:.3 .42:.6 .55:.1 .7:0", "0:0 .56:0 .6:1 .66:0 .7:0"), **oh("0:0 .08:.9 .3:.7 .36:0 .7:0"),
       soles={"sole1": {"x": "0:16 .16:14 .26:0 .7:0", "y": "0:0 .16:0 .21:10 .27:0 .7:0"}, "sole2": {"x": "0:8 .16:6 .26:0 .7:0", "y": "0:0 .16:0 .21:10 .27:0 .7:0"}, "sole4": {"x": "0:-20 .1:-24 .3:0 .7:0", "y": "0:8 .08:16 .18:0 .7:0"}, "sole5": {"x": "0:-28 .1:-34 .32:0 .7:0", "y": "0:10 .08:18 .18:0 .7:0"}})
    # Cade: barcolla, sorride... e si scioglie: una pozzetta rosa, i lobi afflosciati davanti. L'occhietto e' l'ultimo a chiudersi.
    lying = do("cade", carry=0.0, x=".1:-8 .2:5 .32:-6 .5:-14 .62:-26 1.0:-26", stretch=".08:.12 .2:-.04 .32:.08 .5:-.34 .6:-.56 .7:-.44 .8:-.5 1.0:-.49", chest_x=".1:-10 .2:10 .32:-10 .5:14 .62:26 1.0:24", chest_y=".32:0 .6:-6 1.0:-6", reach=".1:-14 .2:14 .32:-14 .5:22 .62:42 .7:36 1.0:38", nod=".1:-2 .32:-4 .5:22 .6:48 .68:40 .76:46 1.0:46", head=".1:-16 .2:14 .32:-18 .5:8 .62:16 .72:6 1.0:9", head_lungo=".45:0 .6:-.26 .7:-.16 .8:-.2 1.0:-.2", head_largo=".45:0 .6:.18 1.0:.12", hips_x=".5:0 .62:-8 1.0:-8",
       **layers(droop(".1:-24 .2:34 .32:-24 .46:50 .62:184 .7:164 .8:176 1.0:174", ".1:-24 .2:34 .32:-24 .46:50 .64:150 .72:118 .82:134 1.0:132", 0.012), curl(".1:-14 .2:18 .34:0 .5:36 .66:-58 .76:-44 1.0:-50")), **shut(".08:0 .16:.5 .24:.2 .4:.6 .54:1 1.0:1"), **look(".1:-3 .2:3 .3:-2 .45:0 1.0:0"), **peek(".5:0 .6:3 .7:3 .74:-3 .84:-3 1.0:0", ".5:0 .6:2 .84:2 1.0:0", ".4:0 .6:.6 .8:.35 .92:0 1.0:0", ".8:0 .88:.5 .96:1 1.0:1"))
    rise = fw.rising(r, made, lying, 1.4, 0.46, 0.9)
    made["si_rialza"] = rise
    return finish(r, made, do, points, weights)


def finish(r, made, do, points, weights):
    return moods(r, made, do, points, weights)


def moods(r, made, do, points, weights):
    # Si rialza: l'occhietto si apre per primo, si guarda attorno, e tira su tutto il resto con uno schiocco.
    extra = do("prova", 1.4, stretch=".5:0 .7:.1 .9:.3 1.0:-.2 1.12:.1 1.25:0", nod=".74:0 .9:-8 1.0:6 1.12:0", **layers(horns(".5:0 .8:30 .95:-40 1.06:26 1.2:-8 1.34:0"), curl(".4:0 .5:16 .6:0 .8:30 1.0:-20 1.16:8 1.34:0")), **shut("0:1 .5:1 .58:.4 .66:1 .82:1 .94:0 1.16:0 1.22:1 1.3:0 1.4:0"), **peek("0:0 .16:0 .22:-3 .34:-3 .4:3 .5:3 .6:0 1.4:0", "0:0 .16:0 .22:2 .5:2 .6:0 1.4:0", "0:0 .1:0 .2:.45 .5:.45 .7:.2 1.0:0 1.4:0", "0:1 .1:1 .18:.3 .22:0 1.3:0 1.35:1 1.4:0"))
    made.pop("prova")
    t = made["si_rialza"]["tracks"]
    for name, values in extra["tracks"].items():
        t[name] = values if name.startswith(("lid", "oh", "mouth")) else t.get(name, 0.0) + values
    # Stanco: mezzo sciolto, i lobi gli cadono davanti agli occhi; prova a rimettersi in forma e si riaffloscia.
    do("stanco", 3.0, loop=True, stretch=["0:-.3 .7:-.36 1.3:-.3 1.7:-.12 2.0:-.18 2.3:-.42 2.6:-.32 3.0:-.3"], x="0:2 1.6:-2 2.3:5 3.0:2", reach="0:8 1.7:2 2.3:12 3.0:8", nod="0:16 .7:18 1.3:15 1.7:4 2.0:8 2.3:24 2.6:17 3.0:16", head="0:12 .7:14 1.3:12 1.7:0 2.0:4 2.3:20 2.7:12 3.0:12", **layers(droop("0:150 .7:158 1.3:148 1.72:80 2.0:104 2.34:176 2.65:146 3.0:150", "0:150 .7:158 1.3:148 1.72:60 2.0:90 2.34:170 2.65:142 3.0:150", 0.03), curl("0:-50 .8:-56 1.3:-48 1.75:-16 2.05:-30 2.36:-64 2.7:-50 3.0:-50")), **shut("0:.5 .6:.62 1.2:.5 1.65:.15 2.0:.35 2.25:1 2.6:1 2.8:.5 3.0:.5"), **look(1.0, -2.0), **peek("0:-2 1.4:-2 1.55:2 2.6:2 2.75:-2 3.0:-2", -1.0, wave(0.05, 0.0, 2), "0:.45 .4:.45 .5:1 .7:1 .85:.45 3.0:.45"))
    # Impaurito: si fa piccolo e si copre gli occhi coi lobi, tremando. L'occhietto invece e' spalancato e guarda tutto.
    do("teme", 1.6, loop=True, x=lambda p: -8.0 + 1.2 * np.sin(TAU * 20 * p), stretch=[wave(0.02, 0.0, 4), -0.16], chest_x=-8.0, reach=-8.0, nod=6.0, head=lambda p: 6.0 + 1.0 * np.sin(TAU * 27 * p), hips_x=10.0, **layers(droop(lambda p: 196.0 + 2.0 * np.sin(TAU * 20 * p), lambda p: 200.0 + 2.0 * np.sin(TAU * 20 * p), 0.0), curl(wave(4.0, 0.0, 4, 34.0))), **shut(1.0), **peek("0:-3 .5:-3 .56:3 .9:3 .96:-3 1.6:-3", "0:1 .5:1 .56:2 .9:2 .96:1 1.6:1", wave(0.05, 0.0, 4, 0.75), "0:0 1.24:0 1.29:1 1.35:0 1.6:0"))
    made["teme"]["slow"] = (0.75, [f"l{side}{k}" for side in "nf" for k in range(1, 6)])     # i lobi sono lunghi: si chiudono sugli occhi, non scattano
    # Pronto: una molla carica, molleggia basso coi lobi puntati avanti, e per una volta l'occhietto guarda dove guarda lei.
    do("pronto", 1.0, loop=True, stretch=wave(0.07, 0.05, 2, -0.16), x=wave(2.0, 0.2, 1, -2.0), roll=wave(1.6, 0.0, 1), reach=wave(2.0, 0.15, 2, 4.0), head=wave(3.0, 0.45, 2, 4.0), **layers(horns(wave(8.0, 0.25, 2, 48.0), wave(8.0, 0.3, 2, 34.0), 0.0), curl(wave(9.0, 0.3, 2, 26.0))), **look(4.0), **peek(3.0, 0.0, wave(0.06, 0.4, 2, 0.35), 0.0))
    # Contento: un salto a stella, tutto largo, coi lobi per aria.
    do("esulta", carry=".08:0 .12:1 .43:1 .5:0", y=".09:-4 .2:22 .32:20 .46:0 .66:0", stretch=".09:-.34 .17:.34 .27:-.1 .4:.1 .51:-.36 .59:.12 .66:0", full=".16:0 .27:.16 .4:.04 .5:0", roll=".09:3 .18:-7 .3:7 .42:-2 .5:0", head=".09:10 .17:-20 .28:6 .36:-10 .5:10 .6:0", hips_x=".09:0 .27:-10 .46:0", **layers(horns(".09:40 .18:-30 .28:44 .38:10 .5:46 .59:-14 .66:0", ".09:40 .18:-40 .28:-50 .38:-20 .5:40 .59:-14 .66:0", 0.01), curl(".09:30 .18:-40 .28:40 .5:-20 .66:0")), **shut(".13:0 .2:1 .42:1 .5:0"), **peek(0.0, 0.0, ".09:0 .2:.6 .4:.5 .5:.1 .66:0", ".5:0 .55:1 .62:0"), **oh(".14:0 .2:1.3 .4:1 .47:0"))
    # Trionfa: e' cosi' contento che si fa in due: le due facce si dondolano una di qua e una di la', e poi si riabbracciano.
    clip = do("trionfa", carry=0.0, stretch=".09:-.3 .2:.3 .32:.1 .45:-.1 .55:.14 .66:-.06 .77:.14 .9:-.3 1.0:.12 1.12:0", x=".2:0 .34:8 .8:8 .92:0", chest_x=".2:0 .34:12 .8:12 .92:-4 1.05:0", reach=".2:0 .34:16 .45:20 .55:12 .66:20 .77:12 .9:-8 1.02:0", head=".09:8 .2:-14 .34:10 .45:18 .55:-2 .66:18 .77:-2 .9:-10 1.02:4 1.12:0", **layers(horns(".09:30 .2:-34 .34:30 .45:-10 .56:34 .67:-10 .78:30 .92:70 1.02:-10 1.12:0", ".09:30 .2:-34 .34:30 .45:0 .56:34 .67:0 .78:30 .92:50 1.02:-10 1.12:0", 0.014), curl(".09:30 .2:-30 .34:40 .45:0 .56:40 .67:0 .78:40 .92:-10 1.12:0")), **shut(".3:0 .36:1 .84:1 .92:0"), **peek(".2:0 .3:-3 .44:-3 .5:3 .64:3 .7:-3 .84:0", ".2:0 .3:3 .84:3 .92:0", ".1:0 .24:.8 .4:.55 .6:.75 .84:.5 1.0:0", ".98:0 1.03:1 1.09:0"))
    rig_squid.fly(clip, "twin", x=".18:-4 .32:-50 .44:-54 .55:-46 .66:-54 .77:-46 .9:-6 1.12:0", y=".18:0 .32:10 .44:4 .55:14 .66:4 .77:14 .9:-10 1.12:-10", big=".18:-.05 .32:.06 .44:-.06 .55:.06 .66:-.06 .77:.06 .9:-.1 1.12:-.1", turn=".18:0 .32:-14 .44:-22 .55:-6 .66:-22 .77:-6 .9:0 1.12:0")
    # Trasale: scatta su sottile come un filo, gli occhi grandi; e l'occhietto si chiude stretto stretto.
    do("sussulta", carry=0.0, stretch=".06:.42 .16:.3 .28:-.24 .4:.08 .6:0", x=".06:-8 .18:-3 .3:-10 .45:3 .6:0", roll=".06:-5 .16:3 .28:0 .6:0", reach=".06:-10 .28:2 .6:0", head=".06:-18 .28:10 .42:-3 .6:0", **layers(horns(".06:-10 .12:40 .2:26 .3:-24 .44:10 .6:0", None, 0.01), curl(".06:60 .18:44 .3:-20 .44:8 .6:0")), **look(".05:0 .1:3 .3:3 .4:0"), **peek(0.0, 0.0, ".06:-.3 .28:-.2 .4:.2 .6:0", ".03:0 .07:1 .34:1 .44:0"), **oh(".03:0 .07:1.1 .24:.8 .32:0"))
    ball = made["soffia"]
    rig_squid.fly(ball, "bubble", x=".38:6 .42:22 .5:68 .7:118 .86:150 1.15:150", y=".38:0 .42:4 .5:-2 .7:6 .86:14 1.15:14", big=".38:-.88 .42:-.62 .48:-.1 .54:.3 .62:.18 .7:.3 .8:.24 .86:.28 1.15:.2", turn=".42:0 .56:8 .72:-6 .86:4 1.15:0")
    fw.only(made, ["bubble", "twin"], {"soffia": {"bubble": [(0.385, 0.87)]}, "colpito": {"twin": [(0.075, 0.43)]}, "trionfa": {"twin": [(0.19, 0.9)]}})
    rig_squid.lids(made, LIDS)
    fw.eyes_follow(made, {"near": ("head", ["iris_near"]), "far": ("head", ["iris_far"]), "bud": ("bud", ["iris_bud"])}, LIDS)
    fw.turned_with(made, ("chest", "hips", "head"))
    fw.chins(r, made, "head", "chest", never=("fermo", "cammina", "corre", "galoppa", "pronto"))
    fw.planted(r, made)
    fw.above(r, made, points, weights, lies={"cade": 0.0, "si_rialza": 0.0})
    fw.rest_on(r, made, points, weights)
    return fw.tidy(made)
