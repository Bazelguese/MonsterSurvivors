"""Il pesce palla grande non si gonfia piu': caccia. Serpeggia lungo e basso, si raccoglie a esse e scatta. Prima di ogni colpo la
lava gli corre lungo il fianco verso dove colpira', e le creste si drizzano una a una come il pelo di un gatto."""

import numpy as np

from rig_float import EVEN, afloat, both, stride
from rig_four import TAU, book, curve, follow, layers, rise, scaled
from rig_moves import wave

SMOKES = ("c1", "c2", "c3", "c4", "c5", "c6", "c7", "d1")
FAN = {"c1": 0.55, "c2": 0.8, "c3": 1.0, "c4": 1.0, "c5": 1.0, "c6": 0.85, "c7": 0.8}


FLAT = {"c1": 0.5, "c2": 0.8, "c3": 1.0, "c4": 0.85, "c5": 0.6, "c6": 0.4, "c7": 0.35}      # schiacciate a terra: le piccole di meno, se no si accartocciano


def crest(how, lag=0.02, fan=FAN):
    """Le creste, una dopo l'altra dalla fronte alla coda: + = dritte (gradi), - = coricate sulla schiena."""
    return follow(fan, how, lag)


def smoke(how, sway=None, lag=0.0):
    """Le lingue di fumo: how = quanto si allungano (-0.985 = spente), sway = di quanto si piegano."""
    names = {f"smoke_{k}": 1.0 for k in SMOKES}
    made = {f"{k}_lungo": v for k, v in follow(names, how, lag).items()}
    made.update({f"{k}_largo": scaled(v, EVEN) if isinstance(v, str) else (lambda p, f=v: EVEN * f(p)) if callable(v) else EVEN * v for k, v in follow(names, how, lag).items()})
    return layers(made, follow(names, sway, lag)) if sway is not None else made


def clips(r, lava, skins):
    made, write = book(r)
    segments = list(lava)

    def do(title, s=None, loop=False, more=(), **how):
        write(title, s, loop, **layers(how, *more))

    def lit(line):
        return {f"show_{seg}_{bone}_lungo": line(k) for k, seg in enumerate(segments) for bone in lava[seg][1]}

    def run(*bursts):
        """La vampata: ogni scoppio e' (quando parte, quanto resta acceso ogni tratto, passo fra un tratto e l'altro, verso il muso?)."""
        def line(k):
            words = ["0:0"]
            for start, stay, step, ahead in bursts:
                at = start + step * (len(segments) - 1 - k if ahead else k)
                words += [f"{at:.3f}:0", f"{at + 0.005:.3f}:1", f"{at + stay:.3f}:1", f"{at + stay + 0.005:.3f}:0"]
            return " ".join(words)
        return lit(line)

    def chase(times, share=0.4, ahead=True):
        """La vampata che gira senza fermarsi."""
        return lit(lambda k: lambda p: ((p * times - 0.2 * (3 - k if ahead else k)) % 1.0 < share) * 1.0)

    def out(how, lag=0.0):
        """Tutto il fuoco spento: 1 spento, 0 acceso."""
        return {f"{k}_lungo": v for k, v in follow({f"show_{b}": 1.0 for b in skins}, how, lag).items()}

    flick = lambda much, times: {f"smoke_{name}": wave(much, 0.23 * k, times) for k, name in enumerate(SMOKES)}
    glow = lambda much, times: {k: v for i, name in enumerate(SMOKES) for k, v in both(f"smoke_{name}", wave(much, 0.31 * i, times), EVEN).items()}

    # Fermo: non sta mai fermo davvero. Un'onda lunga gli scende dal collo alla coda, le creste si aprono e si chiudono dietro di lei; una vampata sola gli percorre il fianco e lui socchiude gli occhi.
    do("fermo", 4.8, loop=True, x=wave(2.5, 0.1), y=wave(4.0, 0.3, 2), roll=wave(3.0, 0.0), head=wave(6.0, 0.45), mid=wave(6.0, 0.3), tail="0:9 1.2:-13 2.4:11 3.6:-13 4.8:9", up=wave(7.0, 0.5, 2), low=wave(-7.0, 0.55, 2), **crest(wave(9.0, 0.2, 2, 2.0), 0.045), **layers(flick(14.0, 5), glow(0.15, 4)), **run((2.3, 0.3, 0.13, False)),
       jaw="0:0 2.2:0 2.5:7 3.1:3 3.5:0 4.8:0", fin="0:0 .7:-13 1.6:7 2.6:-15 3.6:6 4.8:0", finfar="0:0 .9:11 1.8:-8 2.9:13 3.9:-6 4.8:0", lid="0:0 1.0:0 1.07:1 1.18:0 2.4:0 2.6:.4 3.1:.4 3.3:0 4.8:0")
    # Cammina: testa ferma sulla preda, il resto serpeggia dietro. Le creste mezze coricate: e' in agguato.
    do("cammina", 1.4, loop=True, x=wave(2.0, 0.2, 2), y=wave(3.0, 0.1), roll=wave(5.0, 0.0), head=wave(6.0, 0.48, 1, 2.0), mid=wave(12.0, 0.22), tail1=wave(17.0, 0.38), tail2=wave(20.0, 0.52), up=wave(10.0, 0.66), low=wave(10.0, 0.62), **crest(wave(8.0, 0.1, 1, -13.0), 0.06), **layers(flick(11.0, 2), glow(0.12, 2), {f"smoke_{k}": -10.0 for k in SMOKES}), fin=wave(16.0, 0.1, 1, 6.0), finfar=wave(14.0, 0.6, 1, 2.0), jaw=wave(2.5, 0.0, 1, 2.5), lid=0.3)
    # Corre: due colpi di coda secchi per giro, il petto che affonda e riemerge; la lava corre verso il muso.
    do("corre", 0.8, loop=True, x=wave(5.0, 0.0, 2), y=wave(6.0, 0.25), roll=wave(6.0, 0.05, 1, 5.0), head=wave(8.0, 0.5, 1, 3.0), mid=wave(13.0, 0.2), tail1=wave(20.0, 0.36), tail2=wave(24.0, 0.5), up=wave(15.0, 0.64), low=wave(15.0, 0.6), **crest(wave(8.0, 0.2, 1, -20.0), 0.05), **layers(flick(9.0, 3), glow(0.12, 2), {f"smoke_{k}": -20.0 for k in SMOKES}), **chase(1, 0.4), fin=wave(12.0, 0.1, 1, 26.0), finfar=wave(10.0, 0.6, 1, 18.0), jaw=wave(4.0, 0.0, 2, 5.0))
    # Galoppa: una freccia di fuoco. Pinne chiuse, creste appiattite, solo la coda frusta; bocca aperta che beve l'aria.
    do("galoppa", 0.6, loop=True, x=wave(3.0, 0.0, 2), y=wave(5.0, 0.2), roll=wave(4.0, 0.0, 1, 8.0), body_lungo=-0.05, head=wave(5.0, 0.5, 1, -1.0), mid=wave(9.0, 0.2, 1, -3.0), tail1=wave(18.0, 0.34, 1, -2.0), tail2=wave(27.0, 0.48), up=wave(15.0, 0.6, 1, -16.0), low=wave(15.0, 0.58, 1, 16.0), **crest(wave(5.0, 0.1, 2, -31.0), 0.04), **layers(flick(7.0, 3), glow(0.14, 2), {f"smoke_{k}": -30.0 for k in SMOKES}), **chase(2, 0.5), fin=wave(4.0, 0.0, 2, 52.0), finfar=wave(4.0, 0.2, 2, 46.0), jaw=wave(4.0, 0.2, 1, 15.0))
    # Morde: si raccoglie all'indietro a esse, la vampata gli sale dalla coda al muso; scatta tutto lungo, chiude la bocca e strappa scuotendo la testa due volte.
    do("morde", x=".12:-8 .3:-34 .35:-34 .46:46 .54:42 .74:26 .88:-4 1.05:0", y=".14:4 .3:8 .36:7 .46:-9 .6:-4 .74:4 .9:0", roll=".14:-6 .3:-17 .36:-18 .46:8 .56:4 .66:9 .76:-7 .92:0", head=".12:-7 .3:-24 .37:-27 .45:14 .52:22 .59:-20 .66:20 .74:-24 .88:5 1.0:0", mid=".14:14 .3:38 .36:40 .46:-10 .56:12 .68:-8 .84:6 1.0:0", tail1=".14:-10 .3:-40 .37:-42 .47:6 .58:-18 .7:14 .84:-8 1.0:0", tail2=".14:-16 .32:-46 .39:-40 .49:16 .6:-26 .72:20 .88:-8 1.05:0", up=".32:-16 .48:16 .62:-14 .8:6 1.0:0", low=".32:-16 .48:16 .62:-14 .8:6 1.0:0",
       **crest(".1:-14 .3:26 .37:28 .46:-30 .62:-12 .8:8 1.0:0", 0.012), **run((0.1, 0.36, 0.06, True)), jaw=".14:4 .3:20 .38:42 .45:46 .475:-3 .8:0 .86:6 1.0:0", fin=".3:-34 .38:-38 .46:44 .62:12 .8:-8 1.0:0", finfar=".3:-30 .46:38 .62:8 .8:-6 1.0:0", lid=".45:0 .48:.55 .7:.55 .8:0", **smoke(".3:.3 .46:-.5 .7:0", ".3:12 .46:-40 .6:14 .8:0"))
    # Piomba: sale dritto come una fiamma, in cima si piega su se' stesso e viene giu' a picco; il muso pianta, e la coda arriva dopo e schiocca oltre.
    do("piomba", y=".1:-8 .3:22 .5:64 .57:66 .68:-6 .76:-12 .9:4 1.02:-3 1.18:0", x=".12:4 .3:-8 .5:-4 .58:6 .68:20 .8:16 1.0:4 1.2:0", roll=".1:8 .3:-46 .46:-52 .56:-4 .64:54 .7:58 .78:50 .92:-8 1.06:4 1.2:0", head=".1:6 .3:-14 .46:-6 .54:26 .64:10 .69:-16 .8:-10 .94:6 1.1:0", mid=".1:-8 .3:12 .5:-14 .58:-34 .66:-8 .74:18 .88:26 1.0:-8 1.15:0", tail1=".1:12 .3:-22 .48:14 .6:-40 .69:-14 .79:34 .9:18 1.04:-10 1.2:0", tail2=".1:14 .3:-30 .48:20 .62:-46 .72:-18 .82:46 .92:8 1.06:-12 1.22:0", up=".3:-12 .6:-18 .82:26 .96:-8 1.1:0", low=".3:-12 .6:-18 .82:26 .96:-8 1.1:0",
       **crest(".1:-10 .3:8 .5:30 .6:-32 .7:-34 .8:22 .95:-8 1.1:0", 0.014), **run((0.32, 0.32, 0.06, True)), jaw=".48:0 .6:36 .67:40 .7:0 .9:0", fin=".3:30 .5:-36 .62:46 .7:-10 .82:-24 1.0:6 1.15:0", finfar=".3:24 .5:-28 .62:40 .7:-14 .85:-16 1.05:0", lid=".67:0 .69:.8 .8:.5 .92:0", **smoke(".3:.2 .5:.4 .64:-.4 .74:.4 .95:0", ".3:-26 .5:12 .64:44 .78:-18 1.0:0"))
    # Soffia: la gola e il petto si riempiono, la lava si accende tutta e resta; poi la testa in avanti e il getto, che lo spinge all'indietro e gli stende le creste.
    do("soffia", x=".12:4 .24:-12 .32:-14 .37:10 .48:-15 .64:-20 .8:-5 1.0:0", y=".12:-3 .3:7 .38:2 .6:4 .85:0", roll=".12:4 .3:-13 .38:5 .62:3 .8:-3 .95:0", head=".12:8 .24:-20 .32:-25 .37:14 .46:9 .54:12 .62:8 .8:-6 .98:0", body_largo=".1:0 .3:.09 .37:-.03 .6:0", mid=".12:-4 .3:16 .4:-8 .56:9 .72:-5 .95:0", tail1=".12:8 .3:-18 .4:16 .54:-11 .7:9 .95:0", tail2=".14:10 .32:-24 .42:24 .56:-18 .74:10 .98:0", up=".3:14 .42:-12 .6:8 .85:0", low=".3:-14 .42:12 .6:-8 .85:0", **crest(".08:-8 .24:28 .33:34 .4:-26 .6:-32 .8:8 1.0:0", 0.012), **run((0.06, 0.44, 0.05, True)),
       jaw=".12:0 .22:-3 .32:8 .37:46 .46:40 .54:47 .64:38 .74:0 .82:7 .95:0", fin=".3:-40 .38:26 .5:36 .64:20 .85:-6 1.0:0", finfar=".3:-30 .38:22 .5:30 .85:0", lid=".2:0 .3:.4 .36:0 .66:0 .76:.6 .88:0", **smoke(".3:.4 .4:-.3 .6:-.55 .9:0", ".3:10 .4:-38 .6:-32 .8:8 1.0:0"))
    # Posa: scende a pelo di terra e ci trascina la coda sotto di se', come chi firma: un solco avanti, un colpo secco indietro; la vampata va verso la coda e resta li'.
    do("posa", x=".14:-8 .34:6 .5:17 .6:14 .8:-3 1.0:0", y=".14:9 .3:-5 .42:-4 .5:-3 .7:12 .88:-2 1.05:0", roll=".14:7 .3:-15 .42:-20 .5:-23 .6:-12 .76:6 .92:-2 1.05:0", head=".14:-6 .32:16 .5:26 .64:8 .8:-6 1.0:0", mid=".14:14 .3:-20 .42:-28 .5:-34 .6:-4 .76:10 .95:0", tail1=".14:18 .3:-22 .4:-34 .5:-46 .58:8 .72:22 .88:-8 1.05:0", tail2=".14:20 .32:-14 .42:-30 .51:-48 .64:22 .76:22 .9:-10 1.08:0", up=".34:-16 .5:-18 .64:16 .84:0", low=".34:-12 .5:-14 .64:14 .84:0", **crest(".14:10 .34:-18 .5:-24 .62:24 .84:0", 0.016), **run((0.2, 0.4, 0.07, False)), jaw=".3:5 .5:9 .6:0", fin=".14:-20 .32:34 .5:46 .64:-18 .85:0", finfar=".14:-16 .32:30 .5:38 .64:-12 .85:0", lid=".28:0 .36:.45 .52:.45 .6:0", **smoke(".34:-.2 .6:.35 .9:0", ".34:12 .5:16 .62:-22 .85:0"))
    # Chiama: si abbassa, le creste si aprono una a una mentre alza la testa ad arco, e ruggisce al cielo con la gola che trema.
    do("chiama", x=[".16:-3 .4:-7 .54:3 .86:4 1.1:0", ".5~.86:0:1.0:.02"], y=".16:-8 .4:-4 .54:9 .86:10 1.02:-4 1.2:0", roll=".16:10 .3:6 .44:-10 .54:-22 .86:-25 1.02:4 1.2:0", head=[".16:14 .32:16 .46:-14 .54:-32 .64:-26 .74:-33 .86:-30 1.0:8 1.2:0", ".5~.86:0:1.6:.02"], mid=".16:-10 .34:-6 .54:24 .86:27 1.02:-6 1.2:0", tail1=".16:-12 .34:6 .54:22 .7:15 .86:24 1.02:-10 1.2:0", tail2=".18:-14 .36:10 .56:24 .72:12 .88:26 1.06:-10 1.25:0", up=".36:-8 .56:18 .86:16 1.05:-6 1.2:0", low=".36:8 .56:-14 .86:-12 1.05:6 1.2:0", **crest(".14:-26 .2:-26 .32:34 .86:38 1.04:-10 1.2:0", 0.035), **run((0.2, 0.7, 0.06, True)),
       jaw=".2:0 .44:12 .53:46 .62:38 .72:48 .84:40 .96:0 1.04:5 1.15:0", fin=".16:16 .4:-26 .54:-42 .86:-38 1.02:14 1.2:0", finfar=".16:14 .4:-20 .54:-34 .86:-30 1.02:10 1.2:0", lid=".16:.4 .34:.6 .5:.3 .86:.3 .98:0", **smoke(".16:-.4 .4:.2 .56:.7 .84:.6 1.05:0", ".4:0 .56:14 .7:-10 .86:12 1.05:0", 0.01))
    # Incita: due schiocchi di frusta. L'onda parte dal collo, gli attraversa il corpo e scoppia nel ventaglio della coda; al secondo si apre tutto.
    do("incita", x=".1:-5 .22:3 .4:-9 .56:10 .8:5 1.1:-2 1.4:0", y=".1:-3 .2:4 .4:-6 .55:9 .8:6 1.1:-3 1.4:0", roll=".1:-6 .2:7 .38:-13 .55:12 .75:5 1.0:-4 1.3:0", head=".08:-10 .17:12 .34:-18 .48:20 .62:6 .8:-8 1.0:-11 1.25:0", mid=".08:12 .15:-16 .34:22 .48:-26 .6:10 .78:12 1.0:4 1.3:0", tail1=".08:16 .16:-14 .22:22 .38:34 .5:-34 .58:26 .74:8 .95:14 1.2:-4 1.4:0", tail2=".09:20 .16:-18 .235:34 .4:46 .52:-46 .59:50 .72:-6 .9:16 1.2:-6 1.42:0", up=".16:-14 .24:24 .4:8 .51:-20 .61:34 .8:12 1.1:0", low=".17:-14 .23:-8 .4:10 .52:-24 .6:-20 .8:-10 1.1:0", **crest(".1:-10 .22:16 .38:-20 .57:38 .9:26 1.3:0", 0.014), **run((0.06, 0.1, 0.045, False), (0.38, 0.4, 0.05, False)),
       jaw=".12:0 .2:14 .3:0 .48:0 .57:30 .8:16 1.0:0", fin=".1:14 .22:-24 .4:26 .56:-40 .85:-20 1.2:0", finfar=".1:12 .22:-18 .4:20 .56:-32 .85:-14 1.2:0", lid=".3:0 .4:.5 .5:0", **smoke(".1:-.2 .23:.4 .4:-.3 .58:.8 .9:.3 1.3:0", ".1:10 .23:-16 .4:18 .58:-24 .8:12 1.1:0"))
    # Colpito: la botta lo piega in due come un ramo, il fuoco gli salta via per un attimo; poi si riapre frustando e torna in linea.
    do("colpito", 0.95, x=".05:-12 .13:-32 .28:-22 .46:-7 .64:2 .8:0", y=".06:8 .15:12 .3:-4 .5:2 .7:0", roll=".05:-10 .15:-24 .3:12 .46:-6 .62:3 .8:0", head=".05:20 .15:40 .26:26 .38:-16 .54:8 .72:0", mid=".05:-26 .15:-46 .27:-26 .4:18 .56:-9 .74:0", tail1=".05:-14 .17:-40 .29:-14 .43:28 .6:-12 .8:0", tail2=".06:18 .19:-34 .33:14 .46:34 .64:-14 .84:0", up=".08:20 .2:-20 .36:12 .56:0", low=".08:20 .2:-20 .36:12 .56:0", **crest(".05:24 .14:-36 .34:-28 .52:16 .75:0", 0.008), **out(".04:0 .045:1 .3:1 .305:0"), jaw=".05:34 .15:26 .28:0 .4:8 .6:0", fin=".07:-30 .18:36 .34:-12 .54:0", finfar=".07:-24 .18:30 .34:-10 .54:0", lid=".03:1 .24:1 .34:.4 .56:.4 .68:0", **smoke(".045:-.985 .32:-.985 .5:.3 .8:0", ".4:0 .54:12 .8:0", 0.0))
    # Schiva: un'anguilla. Il muso si tuffa sotto il colpo, il corpo gli passa dietro per la stessa curva, e riemerge piu' indietro.
    do("schiva", x=".05:4 .15:-20 .28:-22 .42:-5 .53:0", y=".06:-4 .15:-15 .24:-9 .36:9 .46:3 .55:0", roll=".05:-5 .13:31 .22:14 .33:-20 .45:-4 .53:0", head=".05:-9 .12:32 .2:-10 .3:-28 .42:8 .52:0", mid=".06:10 .14:-26 .22:28 .33:14 .44:-8 .54:0", tail1=".07:14 .15:12 .24:-36 .35:28 .46:-8 .54:0", tail2=".08:8 .16:38 .26:-24 .37:34 .48:-8 .55:0", up=".16:20 .27:-16 .38:14 .5:0", low=".16:20 .27:-16 .38:14 .5:0", **crest(".07:-34 .24:-36 .36:18 .52:0", 0.006), **run((0.05, 0.1, 0.05, False)), fin=".08:44 .22:48 .36:-16 .52:0", finfar=".08:40 .22:42 .36:-10 .52:0", lid=".08:.5 .2:.5 .28:0", **smoke(".08:-.4 .24:-.4 .38:.3 .54:0", ".08:-30 .24:-24 .38:14 .54:0"))
    # Balza indietro: arriva di coda, si comprime tutto come una molla contro l'aria, e si riapre con le creste alte.
    do("balza", x="0:12 .14:-3 .3:-12 .42:-9 .54:2 .7:0", y="0:-5 .14:14 .3:3 .42:-8 .54:3 .7:0", roll="0:14 .14:-14 .28:-26 .42:-9 .54:4 .7:0", head="0:-16 .14:18 .3:30 .42:16 .53:-12 .7:0", mid="0:16 .14:-10 .29:-36 .42:-28 .54:8 .7:0", tail1="0:18 .14:-26 .29:30 .42:40 .55:-10 .7:0", tail2="0:-12 .14:-34 .3:40 .43:46 .56:-12 .7:0", up="0:-14 .15:-18 .32:22 .45:18 .58:-6 .7:0", low="0:-14 .15:-18 .32:22 .45:18 .58:-6 .7:0", **crest("0:-28 .16:-30 .32:-8 .46:30 .58:12 .7:0", 0.01), **run((0.24, 0.24, 0.03, True)), jaw="0:12 .15:0 .4:0 .47:16 .6:0", fin="0:36 .14:-36 .3:-10 .43:-34 .57:6 .7:0", finfar="0:30 .14:-28 .3:-8 .43:-26 .57:4 .7:0", **smoke("0:-.3 .2:-.3 .44:.4 .66:0", "0:24 .15:30 .32:-12 .5:12 .68:0"))
    # Cade: un ultimo guizzo verso l'alto, poi il fuoco gli si spegne addosso dal muso alla coda; si rovescia in avanti, va giu' di schiena e il corpo ci si adagia sopra, lungo, un pezzo dopo l'altro. Le creste restano schiacciate sotto.
    do("cade", x=".12:-6 .3:4 .5:-4 .7:-8 1.0:-8", y=".12:10 .26:22 .4:-4 .52:-100 1.0:-100", roll=".12:-22 .22:-30 .34:44 .5:178 .6:168 .72:175 1.0:173", head=".12:-24 .24:-14 .38:32 .5:20 .58:-22 .68:-9 .8:-14 1.0:-13", mid=".12:26 .26:-10 .4:-30 .54:-14 .64:14 .76:7 1.0:8", tail1=".12:16 .26:-26 .42:-34 .58:-38 .69:-5 .8:-12 1.0:-10", tail2=".13:20 .28:-38 .44:-24 .6:-44 .73:22 .84:9 1.0:12", up=".28:-14 .6:-22 .74:18 1.0:12", low=".28:-14 .6:-20 .74:14 1.0:9", **crest(".12:26 .24:10 .4:-34 .52:-44 1.0:-42", 0.01, FLAT), **out(".2:0 .205:1 1.0:1"), jaw=".12:42 .26:30 .4:6 .52:26 .66:4 .76:7 .86:0 1.0:0", fin=".12:-36 .3:30 .5:-26 .64:52 .78:42 1.0:44", finfar=".12:-28 .3:26 .5:-20 .66:-50 .8:-40 1.0:-42", more=[{"d1": ".4:0 .56:-22 1.0:-20", "d2": ".4:0 .56:-20 1.0:-18", "d3": ".4:0 .56:-16 1.0:-14"}], lid=".08:.7 .16:.2 .28:.5 .44:1 1.0:1", **smoke(".1:.3 .2:-.985 1.0:-.985"))
    # Si rialza: la coda e' la prima a svegliarsi, si torce e lo rigira; la lava riparte, e per ultime si alzano le creste.
    made["si_rialza"] = rise(r, made["cade"], 1.25, (0.36, 0.64), y=".2:2 .4:16 .56:22 .74:-5 .9:6 1.1:-1 1.25:0", head=".24:-6 .42:18 .58:-24 .74:14 .9:-9 1.08:0", mid=".16:8 .34:-22 .5:26 .68:-18 .86:7 1.05:0", tail1=".12:14 .28:-30 .46:36 .64:-28 .82:14 1.0:-4 1.15:0", tail2=".1:20 .26:-40 .44:44 .62:-36 .8:20 1.0:-6 1.18:0", up=".12:14 .28:-16 .5:18 .7:-12 .9:0", low=".12:14 .28:-16 .5:18 .7:-12 .9:0", fin=".3:-20 .5:30 .7:-26 .9:10 1.1:0", jaw=".7:0 .84:24 1.0:4 1.12:0")
    track = made["si_rialza"]["tracks"]
    for lid in ("lid_near", "lid_far"):
        track[f"{lid}.lungo"] = np.clip(curve(1.25, "0:1 .36:1 .46:.5 .6:.4 .7:0 .96:0 1.02:1 1.1:0 1.25:0"), 0, 1)
    for bone in skins:
        track[f"show_{bone}.lungo"] = curve(1.25, "0:1 .7:1 .705:0 1.25:0")
    for name, line in run((0.7, 0.2, 0.06, True)).items():
        track[name.replace("_lungo", ".lungo")] = curve(1.25, line)
    for name, line in crest("0:0 .66:-10 .86:26 1.05:4 1.22:0", 0.03).items():
        track[f"{name}.giro"] = track[f"{name}.giro"] + curve(1.25, line)
    for name, line in smoke("0:-.985 .74:-.985 .92:.4 1.1:0 1.25:0").items():
        bone, _, what = name.rpartition("_")
        track[f"{bone}.{what}"] = curve(1.25, line)
    # Stanco: il lungo corpo gli pende a arco, muso e coda in giu', le creste flosce; si tira su a fatica e ricasca. Il fuoco e' spento: solo un filo di fumo quando prova a tirarsi su.
    do("stanco", 3.6, loop=True, x="0:-3 1.8:1 2.3:-5 3.6:-3", y="0:-2 1.0:-5 1.8:5 2.3:-6 3.6:-2", roll="0:5 1.0:7 1.8:-1 2.3:9 3.6:5", head="0:20 1.0:24 1.8:5 2.35:29 2.8:23 3.6:20", mid="0:-15 1.0:-18 1.85:-6 2.4:-22 3.6:-15", tail1="0:-17 1.05:-21 1.9:-7 2.5:-26 3.6:-17", tail2="0:-19 1.1:-24 1.95:-6 2.6:-29 3.6:-19", up="0:-10 1.9:4 2.6:-18 3.6:-10", low="0:-4 1.9:2 2.6:-8 3.6:-4", **crest("0:-32 1.0:-35 1.8:-10 2.3:-40 3.6:-32", 0.03), **out(lambda p: 1.0), jaw="0:12 .6:17 1.1:10 1.7:20 2.0:4 2.3:24 2.9:14 3.6:12", fin="0:10 1.0:14 1.8:-18 2.4:22 3.6:10", finfar="0:8 1.0:12 1.8:-14 2.4:18 3.6:8", lid="0:.6 1.0:.7 1.6:.4 1.9:.25 2.25:1 2.9:1 3.1:.6 3.6:.6",
       **smoke("0:-.985 1.6:-.985 2.0:-.55 2.3:-.985 3.6:-.985", wave(10.0, 0.0, 3)))
    # Impaurito: si ritrae all'indietro e si mette il corpo davanti a scudo, la coda ripiegata sotto; ringhia piano e le creste vibrano dritte.
    do("teme", 1.3, loop=True, x=lambda p: -17.0 + 0.9 * np.sin(TAU * 16 * p), y=wave(2.0, 0.0, 1, 6.0), roll=lambda p: -9.0 + 2.5 * np.sin(TAU * p) + 0.7 * np.sin(TAU * 16 * p + 1), head=wave(4.0, 0.15, 1, 27.0), mid=wave(3.0, 0.3, 1, -26.0), tail1=wave(3.0, 0.4, 1, -34.0), tail2=wave(4.0, 0.5, 1, -36.0), up=wave(3.0, 0.0, 2, -14.0), low=wave(3.0, 0.0, 2, -10.0), **crest(lambda p: 25.0 + 3.0 * np.sin(TAU * 13 * p), 0.017), jaw=wave(2.0, 0.0, 5, 8.0), fin=wave(5.0, 0.0, 6, -30.0), finfar=wave(5.0, 0.2, 6, -22.0), lid="0:0 .5:0 .57:.9 .65:0 .74:.9 .82:0 1.3:0", **layers(flick(9.0, 7), glow(0.12, 6), {k: v for n in SMOKES for k, v in both(f"smoke_{n}", -0.25, EVEN).items()}))
    # Pronto: raccolto a esse e basso, il muso che non si sposta di un dito; dietro il corpo si carica a onde e la lava gira senza smettere.
    do("pronto", 1.2, loop=True, x=wave(2.0, 0.25, 1, -5.0), y=wave(2.0, 0.0, 1, -3.0), roll=wave(3.0, 0.0, 1, -8.0), head=wave(3.0, 0.5, 1, 2.0), mid=wave(5.0, 0.2, 1, 20.0), tail1=wave(8.0, 0.35, 1, -22.0), tail2=wave(12.0, 0.5, 1, -20.0), up=wave(8.0, 0.6), low=wave(8.0, 0.62), **crest(wave(13.0, 0.0, 1, 14.0), 0.075), **chase(1, 0.4), jaw=wave(3.0, 0.0, 2, 8.0), fin=wave(10.0, 0.0, 2, -16.0), finfar=wave(9.0, 0.2, 2, -12.0), lid=0.35, **layers(flick(11.0, 3), glow(0.16, 2)))
    # Esulta: un salto da delfino, su di muso e giu' di muso, con la coda che dà un colpo in cima.
    do("esulta", x=".12:-4 .3:6 .5:3 .62:0", y=".1:-9 .28:20 .36:17 .52:-6 .62:0", roll=".1:9 .2:-27 .3:-12 .42:22 .54:4 .63:0", head=".1:10 .2:-18 .32:10 .44:16 .55:-4 .64:0", mid=".1:-14 .22:14 .32:-22 .44:-12 .56:4 .64:0", tail1=".1:-16 .23:20 .33:-28 .45:12 .57:-4 .65:0", tail2=".11:-20 .24:24 .34:-34 .46:26 .58:-5 .65:0", up=".24:-14 .35:22 .5:0", low=".24:14 .35:-16 .5:0", **crest(".1:-16 .24:30 .4:18 .58:0", 0.012), **run((0.12, 0.2, 0.04, False)), jaw=".12:0 .22:32 .36:18 .48:0", fin=".1:16 .22:-38 .4:20 .58:0", finfar=".1:12 .22:-30 .4:16 .58:0", lid=".14:0 .22:.45 .42:.45 .52:0", **smoke(".1:-.2 .25:.6 .45:.2 .62:0", ".1:8 .25:-26 .42:14 .6:0"))
    # Trionfa: si drizza sulla coda come una fiamma e ci balla, tre guizzi a esse con le creste spalancate; poi riabbassa il muso piano, da padrone.
    do("trionfa", x=".12:4 .3:-8 .7:-6 .9:2 1.1:0", y=".12:-9 .3:20 .5:29 .7:25 .9:-3 1.1:0", roll=".12:12 .3:-60 .46:-68 .6:-62 .74:-66 .92:6 1.02:-2 1.12:0", head=".12:14 .28:-12 .4:20 .52:-10 .64:20 .76:16 .92:-8 1.1:0", mid=".12:-14 .3:16 .42:-24 .54:20 .66:-22 .78:-4 .94:6 1.1:0", tail1=".12:-12 .3:-26 .44:30 .56:-30 .68:26 .8:-14 .96:6 1.1:0", tail2=".14:-10 .32:-34 .46:36 .58:-38 .7:32 .82:-16 .98:6 1.12:0", up=".32:-10 .46:16 .58:-14 .7:14 .9:0", low=".32:-10 .46:16 .58:-14 .7:14 .9:0", **crest(".12:-22 .28:20 .4:38 .78:34 .94:-8 1.1:0", 0.03), **run((0.2, 0.14, 0.05, True), (0.5, 0.26, 0.05, True)), jaw=".12:0 .32:10 .4:42 .5:34 .6:44 .74:20 .82:0", fin=".12:22 .3:-30 .46:-44 .7:-38 .9:12 1.1:0", finfar=".12:18 .3:-24 .46:-34 .7:-30 .9:8 1.1:0",
       lid=".3:0 .4:.35 .74:.35 .88:.6 1.0:.5 1.1:0", **smoke(".12:-.3 .32:.5 .5:.9 .74:.7 .95:0", ".12:10 .32:34 .46:18 .58:44 .72:26 .92:-12 1.1:0"))
    # Sussulta: le creste scattano dritte tutte insieme e la testa si ritrae sul collo; il resto del corpo la segue in ritardo.
    do("sussulta", x=".06:-10 .2:-6 .45:0", y=".06:5 .2:1 .42:0", roll=".06:-6 .2:2 .4:0", head=".05:-14 .1:-17 .24:4 .42:0", mid=".08:16 .2:-5 .38:0", tail1=".1:-20 .24:8 .42:0", tail2=".12:-26 .26:10 .45:0", up=".12:12 .28:0", low=".12:-12 .28:0", **crest(".03:0 .08:36 .28:20 .5:0", 0.003), **run((0.03, 0.1, 0.02, False)), jaw=".04:0 .08:16 .22:4 .36:0", fin=".08:-34 .28:-10 .48:0", finfar=".08:-26 .28:-8 .48:0", lid=".04:.8 .09:.8 .16:.2 .34:.2 .44:0", **smoke(".08:.6 .24:.1 .5:0", ".08:14 .2:-8 .4:0"))
    afloat(made, 12.0, spine=[("tail1", 2.0, 0.1), ("tail2", 3.0, 0.2)], waves={"": (1, 0.0)}, bob=0.0)
    return stride(made, cammina=70.0, corre=170.0, galoppa=300.0)
