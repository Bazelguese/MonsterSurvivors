"""Il cuculo, stadio 2: l'impostore. Recita la parte del rapace: petto in fuori, ali spalancate, passi solenni. Ma e' ancora un pulcino:
a meta' della posa l'ala gli scappa, saltella, frulla e chiede da mangiare. Poi si accorge che lo guardano e si rimette in posa."""

import numpy as np

from rig_four import TAU, book, curve, follow, gait, layers, rise
from rig_moves import wave

# Quanto gira ogni osso perche' l'ala, da spalancata com'e' nel disegno, si chiuda lungo il fianco.
FOLD = {"na": -44, "nb": -22, "n1": -43, "n2": -17, "n3": 5, "n4": 28, "n5": 34, "n6": 17, "n7": 11, "n8": 14, "n9": 12, "n10": 27}
FOLD_FAR = {"fa": -75, "f1": -35, "f2": -8, "f3": 14, "f4": 24}
# Chiudendosi si accorcia anche, perche' il gomito viene verso chi guarda.
SHORT = {"na_largo": -0.48, "na_lungo": -0.12, "nb_largo": -0.4, "nb_lungo": -0.4, "n2_largo": -0.3, "n2_lungo": -0.15, "n3_largo": -0.38, "n4_largo": -0.42, "n5_largo": -0.35, "n6_largo": -0.22, "n7_largo": -0.2}
SHORT_FAR = {"fa_lungo": -0.3, "f2_lungo": -0.2, "f3_largo": -0.2}
# Un colpo d'ala: la spalla comanda, le penne arrivano dopo.
BEAT = {"na": 1.0, "nb": 0.35, "n1": 0.1, "n2": 0.22, "n3": 0.22, "n4": 0.2, "n5": 0.18, "n6": 0.15, "n7": 0.12, "n8": 0.1}
BEAT_FAR = {"fa": 1.0, "f1": 0.1, "f2": 0.2, "f3": 0.25, "f4": 0.2}
# Le penne si aprono a ventaglio (piu') o si stringono (meno).
FAN = {"n1": 1.0, "n2": 0.7, "n3": 0.25, "n4": -0.2, "n5": -0.45, "n6": -0.5, "n7": -0.6, "n8": -0.7, "n9": -0.8, "n10": -1.0}
FAN_FAR = {"f1": 0.9, "f2": 0.3, "f3": -0.4, "f4": -0.8}


def turned(made):
    """Lo spostamento di un osso vale rispetto allo schermo: la mandibola che sale verso il becco va girata con la testa. Per ultimo."""
    for clip in made.values():
        t = clip["tracks"]
        if "jaw.y" in t:
            a = np.radians(sum(np.asarray(t.get(f"{b}.giro", 0.0)) for b in ("body", "chest", "head")))
            x, y = t.get("jaw.x", 0.0), t["jaw.y"]
            t["jaw.x"], t["jaw.y"] = x * np.cos(a) + y * np.sin(a), y * np.cos(a) - x * np.sin(a)
    return made


def clips(r):
    made, write = book(r)

    def wings(fold=0.0, far=None, beat=0.0, beat_far=None, fan=0.0, lag=0.012):
        """fold 0 = spalancate, 1 = chiuse; beat = gradi della spalla (piu' = su); far, beat_far = l'ala lontana, se fa altro."""
        return [follow(FOLD, fold, lag), follow(SHORT, fold, lag * 0.5), follow(FOLD_FAR, fold if far is None else far, lag), follow(SHORT_FAR, fold if far is None else far, lag), follow(BEAT, beat, lag * 1.5), follow(BEAT_FAR, beat if beat_far is None else beat_far, lag * 1.5), follow(FAN, fan, 0.004), follow(FAN_FAR, fan, 0.004)]

    def finish(clip, shut, loop, shake, rate):
        t = clip["tracks"]
        k = curve(clip["seconds"], shut, loop)
        t["jaw.giro"] = t.get("jaw.giro", 0.0) - 70.0 * k
        # Chiudendosi la mandibola sale contro il becco, e la gola sparisce.
        t["jaw.y"] = t.get("jaw.y", 0.0) + 7.0 * k
        t["jaw.x"] = t.get("jaw.x", 0.0) - 2.0 * k
        t["beak.giro"] = t.get("beak.giro", 0.0) + 8.0 * k
        if shake:
            much = curve(clip["seconds"], shake, loop)
            at = np.linspace(0, clip["seconds"], len(much))
            rate = max(round(rate * clip["seconds"]), 1) / clip["seconds"]
            for names, late in ((BEAT, 0.0), (BEAT_FAR, 1.4)):
                for i, (bone, share) in enumerate(names.items()):
                    t[f"{bone}.giro"] = t.get(f"{bone}.giro", 0.0) + share * much * np.sin(TAU * rate * at - late - 0.35 * i)

    def do(title, s=None, loop=False, shut=0.0, wing=(), shake=None, rate=8.0, more=(), **how):
        write(title, s, loop, **layers(how, *wing, *more))
        finish(made[title], shut, loop, shake, rate)

    def step(title, s, starts, ground, stride, high, curl=14.0, shut=0.0, wing=(), shake=None, rate=8.0, more=(), **how):
        made[title] = gait(r, s, starts, ground, stride, high, curl, **layers(how, *wing, *more))
        finish(made[title], shut, True, shake, rate)

    # Fermo: la posa del rapace, tutta tesa. Le ali cominciano a pesare, un'ala gli scappa giu'; e in un attimo e' un pulcino che frulla e chiede. Si accorge, e si rimette in posa di scatto.
    do("fermo", 5.6, loop=True, x="0:0 1.2:-1 2.2:1 2.62:4 3.5:4 3.86:-3 4.3:0 5.6:0", y="0:0 .9:2 1.8:1 2.3:-3 2.6:-8 2.8:-5 3.0:-8 3.2:-5 3.4:-8 3.6:-7 3.84:4 4.1:1 4.8:2 5.6:0", roll="0:0 1.0:-2 2.2:2 2.6:7 3.5:5 3.82:-8 4.1:-3 4.8:-2 5.6:0", puff="0:0 .9:.03 1.7:.02 2.4:-.03 3.6:-.03 3.85:.07 4.3:.03 4.9:.04 5.6:0", head="0:0 1.0:-3 1.7:2 2.2:7 2.62:-10 3.5:-14 3.8:6 4.0:-5 4.4:-2 5.6:0",
       shut="0:0 .5:.1 1.0:.65 1.7:.75 2.4:.85 2.6:.1 2.75:.45 2.9:.05 3.05:.45 3.2:.05 3.35:.45 3.5:.1 3.66:.95 3.82:.9 3.94:-.08 4.6:.05 5.6:0", wing=wings("0:0 1.2:.04 2.0:.2 2.2:.24 2.36:.7 2.6:.55 3.5:.5 3.68:.62 3.86:-.08 4.1:.03 5.6:0", far="0:0 1.2:.03 2.1:.12 2.5:.3 2.65:.5 3.5:.48 3.7:.6 3.88:-.08 4.12:.03 5.6:0", beat=wave(2.0, 0.1, 2), fan="0:0 1.6:2 3.7:-6 3.88:9 4.2:3 5.6:0", lag=0.02), shake="0:0 2.5:0 2.66:15 3.45:15 3.6:0 3.86:0 3.9:3 4.3:0 5.6:0", rate=8.0,
       tail="0:0 1.2:4 2.2:-5 2.65:9 3.5:7 3.86:-8 4.2:2 5.6:0", crest="0:0 1.2:3 2.3:-9 2.65:5 3.6:-6 3.86:16 4.2:5 5.6:0", ruff_lungo="0:0 1.0:.05 2.2:-.08 3.6:-.1 3.88:.16 4.3:.05 5.6:0", lid="0:0 1.3:0 1.38:1 1.46:1 1.56:0 2.0:.2 2.3:.3 2.5:0 3.6:0 3.66:1 3.76:1 3.84:.25 4.6:.1 5.6:0")
    # Cammina: passo da sovrano, ginocchio alto e petto avanti, ali tenute larghe; la testa arriva dopo, a scatti, come una gallina.
    step("cammina", 1.0, (0.0, 0.5), 0.62, 34.0, 20.0, 26.0, x=wave(2.0, 0.1, 2), y=wave(2.5, 0.05, 2), roll=wave(2.5, 0.25, 1, -7.0), head="0:-5 .16:7 .3:7 .4:-7 .5:-5 .66:7 .8:7 .9:-7 1.0:-5", head_x="0:-4 .16:4 .3:3 .42:-5 .5:-4 .66:4 .8:3 .92:-5 1.0:-4", shut=0.92, wing=wings(wave(0.06, 0.2, 2, 0.5), beat=wave(4.0, 0.1, 2, 6.0), lag=0.02), tail=wave(7.0, 0.4, 2, 6.0), crest=wave(5.0, 0.3, 2, 6.0), ruff_lungo=0.07, lid=wave(0.08, 0.0, 1, 0.22), puff=0.03)
    # Corre: finita la recita. Zampette svelte, collo teso, le ali che remano una per volta.
    step("corre", 0.36, (0.0, 0.5), 0.36, 44.0, 20.0, 30.0, x=wave(2.0, 0.0, 2, -4.0), y=wave(5.0, 0.1, 2, 3.0), roll=wave(4.0, 0.3, 1, 17.0), head=wave(5.0, 0.2, 2, -20.0), shut=wave(0.2, 0.4, 1, 0.3), wing=wings(wave(0.16, 0.0, 1, 0.42), far=wave(0.16, 0.5, 1, 0.42), beat=wave(24.0, 0.0, 1, 6.0), beat_far=wave(24.0, 0.5, 1, 6.0)), tail=wave(11.0, 0.3, 2, 13.0), crest=wave(9.0, 0.4, 2, -8.0))
    # Galoppa: vuole volare e non ci riesce: a ogni colpo d'ala disperato una falcata lunga, le zampe che annaspano sotto.
    step("galoppa", 0.32, (0.0, 0.5), 0.17, 38.0, 26.0, 24.0, x=wave(2.5, 0.2, 2, -2.0), y=wave(6.0, 0.18, 2, 4.0), roll=wave(3.0, 0.1, 2, 18.0), head=wave(6.0, 0.35, 2, -20.0), shut=wave(0.14, 0.1, 2, 0.12), wing=wings(wave(0.12, 0.3, 2, 0.16), beat=wave(40.0, 0.0, 2, 2.0), fan=wave(7.0, 0.3, 2), lag=0.009), tail=wave(9.0, 0.4, 2, 18.0), crest=wave(7.0, 0.5, 2, -12.0), ruff_lungo=-0.12)
    # Morde: prima la posa, enorme, da manifesto. Poi tre beccate isteriche da pulcino a cui portano via il verme, e una spallata d'ala per finire.
    do("morde", x=".12:-3 .3:-13 .36:-14 .455:24 .52:12 .59:28 .66:15 .74:30 .86:10 1.0:0", y=".12:-3 .28:7 .36:8 .46:-9 .52:-3 .59:-10 .66:-4 .74:-11 .88:3 1.05:0", roll=".12:4 .28:-13 .36:-15 .46:19 .52:9 .59:22 .66:11 .74:25 .88:-4 1.05:0", head=".28:-9 .36:-12 .455:22 .52:-10 .59:24 .66:-10 .74:26 .88:-5 1.05:0", shut=".1:.7 .24:.8 .3:-.1 .4:-.15 .455:1 .52:.1 .59:1 .66:.1 .74:1 .86:.3 1.0:0",
       wing=wings(".12:.35 .28:-.1 .37:-.12 .46:.62 .74:.6 .84:.1 1.0:0", far=".12:.3 .3:-.1 .37:-.12 .47:.55 .74:.55 .86:.1 1.02:0", beat=".28:16 .37:20 .46:-6 .52:8 .59:-8 .66:8 .74:-14 .84:6 1.0:0", fan=".3:9 .46:-8 .74:-8 .86:5 1.0:0"), tail=".28:-12 .36:-14 .46:16 .52:4 .59:18 .66:6 .74:22 .9:-4 1.05:0", crest=".28:14 .36:18 .46:-16 .52:6 .59:-16 .66:6 .74:-16 .9:8 1.05:0", ruff_lungo=".28:.18 .37:.2 .48:-.1 .74:-.1 .9:.05 1.05:0", lid=".12:.5 .3:.25 .38:.2 .455:1 .52:.1 .59:1 .66:.1 .74:1 .84:0", hn_x=".37:0 .44:10 .8:10 .95:0", hn_y=".37:0 .41:7 .45:0")
    # Piomba: decolla frullando come un tacchino, si mette in posa da aquila, picchiata... si scorda di frenare e atterra a pancia in giu'. Si rialza facendo finta di niente.
    do("piomba", x=".14:2 .3:-6 .5:-8 .6:2 .69:20 .84:24 1.0:8 1.2:0", y=".12:-12 .2:-9 .3:26 .4:42 .48:58 .57:56 .69:-15 .76:-11 .84:-15 .96:-12 1.1:4 1.24:0", roll=".12:10 .3:-14 .46:-19 .56:12 .64:46 .69:36 .76:22 .86:29 .98:16 1.1:-6 1.26:0", back=".2:0 .28:1 .62:1 .7:1 .96:1 1.06:0", shut=".12:.8 .24:.1 .34:.4 .42:.1 .5:-.1 .6:-.05 .68:.6 .74:1 .96:.9 1.08:.8 1.24:0", head=".12:8 .3:-10 .48:-13 .6:-24 .69:-30 .76:-16 .9:-22 1.0:-6 1.12:5 1.28:0",
       wing=wings(".12:.3 .22:.1 .46:0 .58:.35 .66:.45 .7:-.1 .84:0 .98:.4 1.1:.5 1.28:0", beat=".12:34 .2:-34 .26:32 .32:-34 .38:30 .44:-22 .52:26 .6:28 .69:-30 .76:-18 .86:-26 .96:-20 1.1:4 1.25:0", fan=".5:8 .6:-8 .7:12 .9:6 1.05:0"), tail=".12:10 .3:-16 .5:-10 .6:14 .7:26 .8:8 .9:16 1.05:-4 1.2:0", crest=".3:-8 .5:16 .64:-20 .7:24 .84:6 1.05:0", ruff_lungo=".48:.1 .64:-.15 .7:.22 .84:.1 1.0:0", lid=".5:.3 .6:.1 .68:1 .8:1 .88:.4 1.0:.5 1.12:.3 1.25:0",
       squash=".66:0 .7:.2 .77:.03 .86:.14 .98:0", hn_g=".28:0 .36:30 .5:34 .6:-24 .68:10 .9:14 1.02:0", hf_g=".28:0 .36:26 .5:30 .6:-24 .68:16 .9:18 1.02:0", hn_x=".3:0 .5:-6 .6:12 .7:-10 .94:-10 1.05:0", hf_x=".3:0 .5:-6 .6:14 .7:-6 .94:-6 1.05:0")
    # Soffia: lo strillo di guerra. Si raccoglie dietro le ali chiuse, poi le spalanca di colpo e urla tremando dalla testa alla coda; alla fine la voce gli si spezza.
    do("soffia", x=".14:-4 .28:-8 .33:-8 .37:12 .6:8 .8:1 1.0:0", y=".14:-6 .28:-10 .33:-10 .37:6 .5:4 .7:-3 .9:0", roll=[".14:9 .28:16 .33:17 .37:-10 .6:-6 .72:6 .9:0", ".38~.62:0:1.4:.028"], squash=".3:.08 .37:-.06 .55:-.03 .75:.03 .9:0", head=[".14:12 .3:22 .37:-13 .6:-10 .7:9 .84:-3 1.0:0", ".38~.62:0:2.6:.03"], shut=".12:.8 .3:1 .345:1 .37:-.24 .44:-.12 .5:-.24 .6:-.12 .66:.7 .71:.1 .76:.6 .86:.1 1.0:0",
       wing=wings(".14:.6 .28:.95 .335:.95 .375:-.16 .6:-.1 .7:.36 .85:.1 1.0:0", beat=".28:-6 .335:-8 .38:20 .6:14 .72:-6 .9:0", fan=".3:-6 .38:14 .6:9 .72:-4 .9:0", lag=0.004), shake=".37:0 .4:5 .6:5 .66:0", rate=15.0, tail=".28:-14 .33:-16 .38:20 .6:14 .72:-5 .9:0", crest=".28:-14 .38:26 .6:20 .72:-6 .9:0", ruff_lungo=".28:-.12 .33:-.12 .38:.34 .6:.26 .72:-.05 .9:0", lid=".12:.5 .28:.7 .37:0 .62:0 .67:.8 .78:.3 .9:0")
    # Posa: copre la preda col mantello delle ali, come i falchi: giu' a terra, tutto curvo; sbircia da una parte che nessuno guardi, e la lascia li'.
    do("posa", x=".12:-4 .3:8 .36:10 .6:9 .8:2 .95:0", y=".12:6 .24:4 .34:-13 .5:-14 .62:-12 .78:4 .95:0", dive=".12:-9 .24:-6 .34:15 .52:17 .62:14 .78:-4 .95:0", head=".12:-9 .34:16 .42:19 .47:-8 .55:-10 .6:14 .7:4 .84:-4 1.0:0", head_x=".4:0 .47:7 .55:7 .62:0", shut=".12:.4 .3:.95 .62:1 .76:.6 .95:0", wing=wings(".12:-.08 .24:-.08 .35:.44 .6:.46 .76:.05 .95:0", far=".12:-.08 .24:-.08 .35:-.1 .6:-.1 .76:0 .95:0", beat=".14:20 .24:24 .35:-34 .42:-29 .5:-36 .6:-33 .76:10 .95:0", beat_far=".14:16 .24:18 .36:52 .5:56 .6:52 .78:-6 .95:0", fan=".24:8 .36:12 .6:10 .8:0"),
       tail=".12:-8 .34:18 .5:14 .62:20 .8:-6 .95:0", crest=".34:-10 .47:14 .56:12 .62:-8 .8:4 .95:0", ruff_lungo=".12:.05 .35:.26 .6:.2 .8:0", lid=".3:.4 .42:.4 .46:0 .57:0 .62:.5 .8:0")
    # Chiama: indica il cielo con l'ala, teatrale, e aspetta il pubblico; al momento della nota alta la voce gli esce da pulcino e lui ci resta male.
    do("chiama", x=".14:3 .28:-7 .5:-9 .86:-6 1.05:2 1.2:0", y=".14:-7 .28:5 .5:7 .72:5 .84:8 .92:-7 1.05:-3 1.2:0", roll=".14:9 .28:-13 .5:-17 .72:-14 .85:-20 .93:8 1.05:4 1.2:0", head=".14:12 .3:-14 .5:-20 .7:-17 .85:-26 .92:16 1.05:12 1.2:0", shut=".12:.9 .3:.7 .42:.8 .5:-.05 .7:.05 .78:.5 .84:-.25 .91:1 1.06:.9 1.2:0", wing=wings(".14:.7 .3:-.08 .84:-.12 .93:.8 1.06:.75 1.22:0", far=".14:.5 .28:.9 .85:.8 .94:.9 1.06:.8 1.22:0", beat=".14:-8 .3:24 .5:34 .7:30 .84:40 .93:-14 1.06:-10 1.22:0", fan=".3:-5 .7:-6 .85:12 .95:-4 1.1:0", lag=0.018), shake=".82:0 .86:9 .9:0", rate=16.0,
       tail=".14:12 .3:-12 .5:-15 .85:-18 .94:10 1.1:0", crest=".14:-10 .3:16 .5:20 .85:26 .94:-20 1.08:-12 1.25:0", ruff_lungo=".28:.1 .5:.14 .84:.22 .93:-.14 1.08:-.08 1.25:0", lid=".14:.8 .28:.5 .48:.6 .8:.6 .85:0 .92:.2 1.0:1 1.05:1 1.12:.3 1.25:0")
    # Incita: dirige l'orchestra. Un'ala, l'altra, tutte e due; e l'inchino.
    do("incita", x=".14:-3 .3:5 .5:-5 .72:-3 .9:7 1.1:5 1.3:0", y=".12:-5 .24:4 .36:-3 .5:4 .62:-3 .74:8 .88:-8 1.08:-9 1.25:0", roll=".12:6 .24:-7 .36:4 .5:-7 .62:4 .74:-13 .9:24 1.08:26 1.28:0", head=".12:8 .24:-8 .36:7 .5:-8 .62:7 .74:-15 .9:20 1.08:23 1.28:0", shut=".1:.8 .2:.1 .3:.7 .46:.1 .58:.7 .72:-.12 .86:.9 1.1:.95 1.3:0", wing=wings(".12:.5 .24:-.05 .36:.5 .5:.55 .62:.5 .74:-.1 .9:.34 1.08:.36 1.28:0", far=".12:.5 .24:.55 .36:.5 .5:-.05 .62:.5 .74:-.1 .92:.6 1.1:.62 1.3:0", beat=".12:-10 .24:24 .36:-12 .62:-10 .74:28 .9:-26 1.08:-29 1.28:0", beat_far=".12:-6 .36:-8 .5:22 .62:-10 .74:24 .92:-8 1.3:0", fan=".24:8 .36:-3 .74:12 .9:6 1.1:6 1.3:0"),
       tail=".12:8 .24:-8 .36:6 .5:-8 .62:6 .74:-16 .92:20 1.1:22 1.3:0", crest=".24:12 .36:-6 .5:12 .62:-6 .74:20 .92:-14 1.1:-10 1.3:0", ruff_lungo=".24:.08 .5:.08 .74:.2 .92:0 1.3:0", lid=".12:.5 .7:.4 .76:0 .88:1 1.12:1 1.2:.2 1.32:0")
    # Colpito: le penne gli scoppiano da tutte le parti, si gira di la' e si ripara la testa con l'ala. Aspetta. Sbircia. Rialza la cresta come se niente fosse.
    do("colpito", 1.0, x=".06:-20 .14:-24 .5:-20 .66:-10 .82:0 1.0:0", y=".05:7 .14:-9 .22:-6 .5:-9 .64:-6 .8:3 .95:0", roll=[".06:-25 .14:-13 .26:-8 .5:-7 .64:-9 .8:-6 .95:0", ".2~.48:0:1.2:.05"], head=[".05:-22 .12:26 .22:30 .5:28 .6:8 .7:12 .8:-12 .9:-4 1.0:0", ".2~.48:0:1.6:.05"], shut=".05:-.2 .1:.2 .15:1 .74:.95 .82:.4 .95:0", wing=wings(".05:-.18 .1:0 .18:.3 .5:.3 .62:.4 .78:-.06 .95:0", far=".05:-.18 .12:.4 .2:.9 .62:.8 .8:-.05 .95:0", beat=".05:34 .12:70 .2:112 .5:114 .6:84 .67:92 .8:4 .95:0", beat_far=".05:30 .13:0 .95:0", fan=".05:22 .14:6 .22:-6 .6:-3 .8:6 .95:0", lag=0.004),
       tail=".06:28 .16:-12 .3:-8 .5:-10 .8:6 .95:0", crest=".05:34 .14:-18 .5:-20 .64:-8 .8:22 .95:0", ruff_lungo=".05:.4 .14:.2 .24:-.1 .5:-.1 .8:.18 .95:0", lid=".04:1 .52:1 .58:.35 .66:.3 .7:1 .76:1 .84:.2 .95:0", hn_x=".04:0 .12:-9 .7:-9 .84:0", hn_y=".04:0 .08:7 .12:0 .72:0 .78:6 .84:0")
    # Schiva: si avvolge nell'ala come un vampiro col mantello e gira su se stesso di lato; poi la riapre: tadan.
    do("schiva", x=".05:3 .13:-20 .28:-24 .38:-8 .55:0", y=".04:-5 .13:-4 .28:-6 .37:6 .47:-1 .55:0", roll=".05:8 .13:-15 .28:-13 .37:7 .47:-2 .55:0", body_largo=".05:0 .13:-.2 .28:-.22 .37:.08 .48:0", head=".05:8 .13:17 .28:19 .37:-12 .48:2 .55:0", shut=".05:.7 .12:1 .3:1 .37:-.1 .47:.05 .55:0", wing=wings(".04:.1 .13:.95 .28:1 .37:-.14 .47:.02 .55:0", beat=".05:14 .13:8 .28:10 .37:18 .47:-3 .55:0", fan=".13:-5 .28:-6 .37:12 .5:0", lag=0.004), tail=".05:-6 .13:20 .28:14 .37:-16 .5:3 .55:0", crest=".05:-6 .13:-20 .28:-20 .37:26 .5:3 .55:0", ruff_lungo=".13:-.14 .28:-.14 .37:.24 .5:0", lid=".06:.4 .13:.5 .3:.5 .37:0", hn_x=".05:0 .12:-13 .3:-13 .37:0", hf_x=".05:0 .1:-6 .3:-6 .36:0", hn_y=".05:0 .085:8 .12:0 .3:0 .34:7 .37:0")
    # Balza indietro: un frullo spaventato, zampe all'aria; atterra e ci mette una posa, in ritardo.
    do("balza", x="0:12 .1:4 .24:-4 .42:-6 .55:0 .7:0", y="0:-9 .06:-4 .13:22 .19:18 .25:26 .31:20 .42:-9 .5:4 .6:0 .7:0", roll="0:14 .1:-14 .2:-7 .3:-15 .42:9 .52:-9 .62:-4 .7:0", back="0:1 .36:1 .43:0", head="0:14 .1:-16 .22:-6 .32:-14 .42:14 .52:-10 .62:-3 .7:0", shut="0:.8 .08:-.1 .3:0 .41:.7 .48:.85 .56:.2 .7:0", wing=wings("0:.4 .08:.05 .36:.1 .43:.5 .52:-.1 .62:-.04 .7:0", beat="0:26 .07:-32 .13:34 .19:-32 .25:34 .31:-32 .38:24 .44:-10 .52:16 .62:4 .7:0", fan="0:4 .42:-4 .52:12 .7:0", lag=0.005), tail="0:16 .1:-16 .22:14 .32:-10 .43:18 .53:-10 .7:0", crest="0:-10 .1:18 .3:8 .42:-18 .52:18 .7:0", ruff_lungo="0:0 .1:.15 .4:-.1 .52:.22 .7:0", lid="0:.4 .06:0 .38:0 .42:.8 .47:.8 .53:.2 .7:0",
       hn_g="0:0 .1:26 .2:-12 .3:26 .4:0 .7:0", hf_g="0:0 .1:-12 .2:26 .3:-12 .4:0 .7:0", hn_x="0:0 .1:10 .2:-8 .3:10 .4:0 .7:0", hf_x="0:0 .1:-8 .2:10 .3:-8 .4:0 .7:0")
    # Cade: la morte dell'attore. Mano, cioe' ala, alla fronte; barcolla; si rialza per un'ultima posa; e crolla lungo disteso in avanti, ali aperte e coda a terra. Un ultimo sussulto della coda.
    do("cade", x=".1:-10 .24:-4 .34:-9 .5:14 .62:20 1.0:20", y=".1:3 .22:-6 .33:9 .5:-40 .57:-33 .66:-46 1.0:-46", roll=".1:-15 .22:7 .33:-19 .5:14 .58:5 .68:8 1.0:7", chest=".36:0 .5:20 .58:12 .68:20 1.0:19", back=".36:0 .46:1 1.0:1", tumble=".36:0 .5:.6 1.0:.6", squash=".4:0 .52:.3 .59:.1 .7:.22 1.0:.22", head=".1:-12 .22:20 .33:-24 .46:-14 .52:-16 .6:-28 .7:-16 1.0:-17", head_y=".4:0 .5:-12 .58:-8 .68:-20 1.0:-20", head_x=".4:0 .52:7 .7:9 1.0:9", shut=".1:-.1 .2:.8 .33:-.2 .46:-.1 .53:.9 .62:.72 .8:.95 1.0:.95",
       wing=wings(".1:.3 .22:.6 .33:-.12 .46:.05 .54:.42 1.0:.42", far=".1:-.05 .22:-.1 .33:-.1 .44:.5 .54:1 1.0:1", beat=".1:20 .22:-10 .33:24 .44:10 .52:-30 .59:-14 .67:-31 1.0:-30", beat_far=".1:30 .22:66 .3:60 .36:10 .46:0 1.0:0", fan=".33:12 .5:4 .56:12 .7:7 1.0:7"), tail=".1:14 .22:-10 .33:-14 .5:6 .58:-6 .68:-17 .76:-5 .84:-17 1.0:-17", crest=".1:20 .22:-10 .33:26 .46:8 .54:-22 .66:-12 .78:-20 1.0:-20", ruff_lungo=".1:.2 .33:.2 .52:.12 .7:-.3 1.0:-.3", lid=".08:1 .24:.6 .33:.1 .42:.5 .52:1 1.0:1",
       hn_g=".36:0 .5:86 .6:104 1.0:100", hf_g=".36:0 .5:80 .6:98 1.0:94", hn_x=".36:0 .52:-37 1.0:-37", hf_x=".36:0 .52:-33 1.0:-33", hn_y=".36:0 .5:18 .6:10 1.0:10", hf_y=".36:0 .5:18 .6:10 1.0:10")
    # Si rialza: prima apre un occhio per vedere se hanno applaudito. Poi si tira su sulle ali, si scrolla e saluta.
    made["si_rialza"] = rise(r, made["cade"], 1.4, (0.5, 0.78), **layers(dict(roll=".5:0 .7:-9 .86:7 .98:-7 1.14:0", y=".5:0 .68:5 .84:-5 1.0:4 1.16:0", head=".14:0 .22:-16 .34:-18 .42:-8 .6:-18 .8:12 .98:-10 1.2:0", tail=".5:0 .74:16 .92:-10 1.1:0", crest=".16:0 .24:16 .4:10 .8:-8 .98:20 1.2:0", ruff_lungo=".6:0 .82:.2 .98:.12 1.2:0"), *wings(".5:0 .7:.2 .84:.5 .98:-.1 1.16:0", beat=".4:0 .56:-8 .7:6 .84:-6 .98:20 1.18:0", fan=".8:0 .98:8 1.2:0")))
    finish(made["si_rialza"], ".6:0 .8:.3 .98:-.1 1.16:0", False, ".76:0 .84:9 .9:9 .96:0", 13.0)
    t = made["si_rialza"]["tracks"]
    t["lid_near.lungo"] = np.clip(curve(1.4, "0:1 .16:1 .24:.35 .38:.3 .44:1 .54:1 .66:.4 .82:.8 .96:0 1.2:0 1.26:1 1.3:1 1.36:0"), 0, 1)
    # Stanco: la posa ci prova ancora, ma le ali strisciano per terra e la testa ciondola; a meta' si addormenta in piedi e si riprende con uno scatto.
    do("stanco", 3.4, loop=True, x="0:2 .9:3 1.9:6 2.2:-1 3.4:2", y="0:-9 .5:-7 1.0:-10 1.5:-9 1.95:-14 2.15:-3 2.5:-6 3.0:-8 3.4:-9", roll="0:9 .9:11 1.95:18 2.16:2 2.5:5 3.4:9", head="0:13 .5:11 .9:16 1.5:22 1.95:30 2.14:-6 2.4:2 3.0:10 3.4:13", shut="0:.5 .5:.42 .9:.55 1.95:.8 2.14:0 2.4:.35 3.4:.5", wing=wings("0:.46 .9:.48 1.95:.56 2.16:.2 2.5:.36 3.4:.46", far="0:.7 1.95:.8 2.18:.4 2.6:.6 3.4:.7", beat="0:-25 .5:-23 1.0:-26 1.95:-30 2.16:0 2.5:-14 3.0:-22 3.4:-25", beat_far="0:-4 2.16:0 3.4:-4", fan="0:4 2.16:0 3.4:4", lag=0.03), tail="0:-9 .9:-11 1.95:-15 2.18:6 2.6:-3 3.4:-9", crest="0:-12 1.95:-20 2.16:14 2.6:-4 3.4:-12", ruff_lungo="0:-.1 1.95:-.14 2.16:.12 2.6:-.04 3.4:-.1", lid="0:.5 .5:.45 1.0:.65 1.5:.9 1.7:1 2.04:1 2.12:0 2.4:.2 3.0:.45 3.4:.5")
    # Teme: penne lisce, sottile sottile, l'ala davanti alla faccia; di tanto in tanto la abbassa e guarda.
    do("teme", 1.8, loop=True, x=lambda p: -9.0 + 0.8 * np.sin(TAU * 19 * p), y=wave(1.2, 0.0, 2, -10.0), roll=lambda p: -9.0 + 0.8 * np.sin(TAU * 19 * p + 1), body_largo=-0.09, head="0:20 .7:20 .84:2 1.15:0 1.3:20 1.8:20", shut=0.98, wing=wings(0.3, far=0.95, beat=[lambda p: 1.6 * np.sin(TAU * 17 * p), "0:114 .7:114 .84:84 1.15:84 1.3:114 1.8:114"], fan=-6.0, lag=0.0), tail=lambda p: -13.0 + 2.0 * np.sin(TAU * 18 * p), crest="0:-22 .7:-22 .84:4 1.15:2 1.3:-22 1.8:-22", ruff_lungo=-0.15, lid="0:.5 .7:.5 .8:0 1.0:0 1.04:1 1.1:0 1.2:0 1.3:.5 1.8:.5", hn_x=-7.0)
    # Pronto: acquattato da falco vero, sguardo fisso, le ali mezze alzate. Gli tremano le penne in punta, dall'emozione.
    do("pronto", 1.2, loop=True, x=wave(1.5, 0.1, 2, 2.0), y=wave(1.5, 0.0, 2, -10.0), roll=wave(1.2, 0.2, 2, 15.0), head=wave(1.5, 0.3, 2, -13.0), shut="0:.75 .5:.72 .56:.4 .62:.75 1.2:.75", wing=wings(0.3, beat=wave(3.0, 0.0, 2, 17.0), fan=wave(3.0, 0.0, 6, 4.0)), tail=wave(5.0, 0.0, 4, 9.0), crest=wave(3.0, 0.1, 2, 10.0), ruff_lungo=wave(0.03, 0.0, 2, 0.12), lid=0.28, hn_x=-7.0, hf_x=7.0)
    # Esulta: due saltelli da pulcino, frullando, col becco all'aria.
    do("esulta", x=".2:-3 .5:2 .64:0", y=".08:-9 .2:5 .31:-7 .43:5 .54:-7 .64:0", roll=".08:7 .2:-10 .31:4 .43:-12 .54:6 .65:0", head=".08:9 .2:-18 .31:-5 .43:-20 .54:7 .65:0", back=".1:0 .16:.5 .26:.4 .31:0 .36:.5 .48:.5 .54:0", shut=".07:.8 .16:-.1 .25:.4 .33:.5 .4:-.15 .5:.3 .65:0", wing=wings(".08:.6 .18:.4 .5:.4 .65:0", beat=".08:-8 .2:16 .31:0 .43:18 .54:-6 .65:0"), shake=".1:0 .16:20 .5:20 .58:0", rate=11.0, tail=".08:-8 .2:14 .31:-6 .43:15 .55:-6 .65:0", crest=".08:-10 .2:18 .31:-4 .43:20 .55:-6 .65:0", ruff_lungo=".2:.12 .43:.14 .6:0", lid=".12:.8 .5:.8 .58:0")
    # Trionfa: la posa piu' grande di tutte, tenuta per la fotografia; poi l'inchino, e risale a prendersi un altro applauso.
    do("trionfa", x=".12:3 .26:-5 .5:-6 .7:10 .84:10 1.0:0", y=".1:-9 .24:9 .32:6 .52:7 .7:-10 .84:-11 .98:3 1.1:0", roll=".1:9 .24:-16 .34:-13 .52:-15 .7:27 .84:29 .98:-5 1.1:0", head=".1:12 .24:-12 .34:-9 .52:-11 .7:20 .84:22 .97:-9 1.1:0", shut=".08:.8 .22:-.15 .34:.9 .52:.95 .7:.9 .86:.9 .97:-.1 1.1:0", wing=wings(".1:.7 .24:-.16 .52:-.14 .7:.3 .84:.3 .98:-.06 1.1:0", far=".1:.6 .24:-.16 .52:-.14 .72:.7 .86:.7 .99:-.05 1.1:0", beat=".1:-12 .25:27 .34:22 .52:24 .7:-30 .84:-32 .98:12 1.1:0", fan=".24:16 .52:13 .7:4 .98:6 1.1:0", lag=0.01), tail=".1:10 .25:-14 .52:-12 .7:22 .85:24 .98:-6 1.1:0", crest=".1:-12 .25:26 .52:20 .7:-14 .85:-10 .98:16 1.1:0", ruff_lungo=".1:-.08 .25:.36 .52:.3 .7:.04 .98:.12 1.1:0", lid=".1:.6 .26:0 .32:.6 .52:.6 .68:1 .87:1 .96:0")
    # Sussulta: si gonfia tutto come una spazzola, piume dritte, e si fa piccolo piccolo.
    do("sussulta", x=".06:-9 .2:-11 .4:-4 .58:0", y=".05:9 .17:-8 .36:-6 .56:0", roll=".06:-13 .2:-6 .4:-2 .56:0", head=".06:-17 .18:12 .38:7 .56:0", shut=".05:-.15 .15:.9 .4:.8 .58:0", wing=wings(".05:.1 .17:.8 .38:.7 .58:0", beat=".05:30 .17:8 .38:4 .58:0", fan=".05:20 .18:0 .5:0", lag=0.003), tail=".06:24 .2:-8 .4:-4 .56:0", crest=".05:32 .2:20 .4:4 .56:0", ruff_lungo=".05:.42 .2:.24 .4:.08 .56:0", lid=".1:0 .4:0 .44:1 .48:1 .54:0")
    return made
