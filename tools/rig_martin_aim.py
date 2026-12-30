"""Martin pescatore, stadio 2: l'allievo che impara a prendere la mira. La testa e' inchiodata nell'aria: il corpo dondola, si alza, gira, e
lei non si muove di un pelo; quando si sposta lo fa di scatto, tutta in una volta. Poi un colpo solo.
Fermo: il corpo in giro sotto la testa ferma. Colpisce: il corpo arretra piano e la testa no, e quando il collo e' tutto raccolto parte la
stoccata. Piomba: su con due battute, ali chiuse, giu' a freccia. Soffia: scuote l'acqua dalle ali, come un cane. Posa: la punta del becco
in un punto preciso, e il corpo ci gira attorno come un compasso. Chiama: il verso a raganella, a becco chiuso-aperto fittissimo.
Colpito: vola via tutto, ma la testa e' la prima a fermarsi. Schiva: ali chiuse, scivola indietro basso, la testa rientra di scatto.
Trionfa: lancia in aria il pesce, lo riprende e lo manda giu', e si vede passare nel collo."""

import numpy as np

import rig_martin
from rig_four import TAU, curve
from rig_moves import wave

SOIL = -116.0      # quanto scende la punta del becco per toccare terra
FOLD, LATE = (0.62, 0.24, 0.14), 0.018


def feather(clip, how):
    """wing = le due ali insieme (gradi, - = chiuse all'indietro, + = in avanti sopra la testa), apart = quanto la lontana se ne scosta."""
    t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
    n = len(t["body.giro"])
    both, apart = (np.resize(curve(s, how.get(k, 0.0), loop), n) for k in ("wing", "apart"))
    for side, value in (("w", both), ("v", both * 0.92 + apart)):
        for i, share in enumerate(FOLD):
            turn = rig_martin.later(value, LATE * i, s, loop)
            if not loop:
                turn = np.append(turn[:-1], value[-1])
            t[f"{side}{i + 1}.giro"] = np.asarray(t.get(f"{side}{i + 1}.giro", 0.0), float) + share * turn
    return clip


def split(how):
    return {k: how.pop(k) for k in ("wing", "apart") if k in how}


def beat(start, end, high, low, step=0.09, last=0.0):
    """Battute d'ala: giu' svelto, su piu' piano."""
    words, t, down = [], start, True
    while t < end:
        words.append(f"{t:.3f}:{high if down else low}")
        t, down = t + step * (0.8 if down else 1.2), not down
    return " ".join(words + [f"{end + 0.1:.3f}:{last}"])


def clips(r):
    """I movimenti, e i momenti in cui la testa (o la punta del becco) sta ferma nell'aria."""
    made, plain = rig_martin.book(r)
    holds = []

    def do(title, s=None, loop=False, **how):
        wings = split(how)
        plain(title, s, loop, **how)
        feather(made[title], wings)

    def gait(*args, **how):
        wings = split(how)
        return feather(rig_martin.gait(r, *args, **how), wings)
    nail = lambda title, much, what="head", **where: holds.append((title, dict(much=much, what=what, **where)))
    nod = lambda p: np.sin(TAU * 2 * p)

    # Fermo: il corpo gira piano sotto la testa, che resta li'. Poi la testa scatta altrove, e si riferma. Le ali tengono l'equilibrio.
    do("fermo", 5.0, loop=True, x="0:0 .6:-7 1.4:8 2.2:-8 3.0:7 3.8:-7 4.6:3", y="0:0 .3:3 .9:-7 1.8:4 2.6:-7 3.4:4 4.2:-6", rear="0:0 .6:6 1.4:-7 2.2:7 3.0:-6 3.8:6 4.6:-2", look="0:0 1.2:0 1.26:-15 1.33:-13 2.5:-13 2.56:13 2.63:11 3.7:11 3.76:-2 3.83:0", wing="0:0 .6:-24 1.4:-8 2.2:-34 3.0:-10 3.8:-26 4.6:-4", apart=wave(5.0, 0.2, 2), tail1="0:0 .6:-9 1.4:9 2.2:-9 3.0:9 3.8:-8",
       lid="0:0 1.21:0 1.26:1 1.32:0 2.51:0 2.56:1 2.62:0 3.71:0 3.76:1 3.82:0", crest="1.2:0 1.28:14 1.6:0 2.5:0 2.58:14 2.9:0 3.7:0 3.78:-12 4.0:0")
    nail("fermo", 1.0, x="0:0 1.2:0 1.26:-9 2.5:-9 2.57:8 3.7:8 3.77:0", y="0:0 1.2:0 1.26:5 2.5:5 2.57:-9 3.7:-9 3.77:0")
    # Va: la testa si pianta nell'aria, il corpo le passa sotto, e lei scatta avanti. Due volte a giro.
    jerk = lambda p: np.interp((2 * p) % 1.0, [0.0, 0.7, 0.86, 1.0], [15.0, -15.0, 16.0, 15.0])
    made["cammina"] = gait(0.86, (0.0, 0.5), 0.6, 34.0, 11.0, curl=18.0, x=-2.0, y=lambda p: 2.0 * np.sin(TAU * (2 * p + 0.05)) + 1.0, kneel=lambda p: 3.0 + 2.0 * nod(p + 0.3), wing=lambda p: -98.0 + 6.0 * nod(p + 0.1), look=0.0, tail1=lambda p: 7.0 * nod(p + 0.1))
    nail("cammina", 1.0, x=jerk, y=-5.0)
    # Corre: basso, collo teso davanti, ali strette; tutto si muove tranne la testa.
    made["corre"] = gait(0.44, (0.0, 0.5), 0.4, 46.0, 16.0, curl=34.0, x=2.0, y=lambda p: 4.0 * np.sin(TAU * (2 * p + 0.6)) + 1.0, kneel=lambda p: 14.0 + 4.0 * nod(p + 0.1), wing=lambda p: -106.0 + 9.0 * nod(p + 0.3), look=3.0, tall=0.12, tail1=lambda p: 12.0 + 8.0 * nod(p + 0.2), crest=-12.0)
    nail("corre", 1.0, x=30.0, y=-30.0)
    # Al galoppo si aiuta con le ali: una battuta a ogni passo, a pelo d'acqua.
    made["galoppa"] = gait(0.4, (0.0, 0.5), 0.17, 46.0, 20.0, curl=46.0, x=4.0, y=lambda p: 8.0 * np.sin(TAU * (2 * p + 0.52)) + 6.0, kneel=lambda p: 20.0 + 6.0 * nod(p + 0.2), wing=lambda p: -46.0 - 44.0 * np.sin(TAU * (2 * p + 0.1)), look=2.0, tall=0.12, tail1=lambda p: 14.0 + 9.0 * nod(p + 0.25), crest=-16.0)
    nail("galoppa", 1.0, x=34.0, y=-20.0)
    # Colpisce: la testa ferma, il corpo che arretra e si raccoglie dietro di lei; un istante in cui non si muove niente; e il collo parte
    # dritto, un colpo solo. Resta teso, vibra, e rientra.
    do("morde", x=".12:-6 .3:-20 .38:-21 .455:16 .56:15 .74:6 .9:-3 1.05:0", y=".12:3 .3:-9 .38:-10 .455:-5 .6:-6 .8:0", rear=".3:16 .38:17 .455:-15 .56:-13 .76:3 .95:0", fold=".3:26 .38:28 .45:-6 .6:-4 .78:0", lean=".38:-4 .455:58 .56:54 .76:8 .92:-5 1.05:0", look=".1:4 .38:4 .455:8 .6:7 .78:0", tall=".38:0 .455:.26 .56:.2 .74:0", wing=".1:-12 .3:-34 .38:-30 .47:-108 .6:-102 .8:-14 .95:6 1.08:0", hf_x=".38:0 .455:24 .66:24 .78:0", hf_y=".38:0 .42:9 .46:0 .66:0 .72:8 .78:0",
       head=".47~.62:0:2.5:.025", crest=".3:16 .38:20 .46:-18 .7:8 .9:0", tail1=".3:12 .455:-16 .62:-8 .85:0", lid=".14:0 .22:.35 .4:.35 .45:0 .8:0 .85:1 .92:0")
    nail("morde", "0:1 .38:1 .43:0")
    # Piomba: due battute e su; si gira, chiude le ali e viene giu' dritto come una freccia; il becco entra; e si tira fuori sbattendo.
    do("piomba", y=".14:-12 .26:-12 .42:78 .54:96 .66:52 .74:34 .88:46 1.04:12 1.16:-9 1.28:2 1.38:0", x=".26:-6 .45:-16 .56:-12 .68:26 .88:20 1.1:4 1.3:0", roll=".2:-14 .34:-22 .46:6 .56:62 .66:68 .76:60 .9:10 1.0:-16 1.14:-6 1.3:0", back=".3:0 .34:1 1.06:1 1.12:0", tumble=".34:0 .56:1 .8:1 1.0:0", fold=".14:14 .26:20 .4:0", lean=".26:0 .5:14 .64:46 .76:34 .92:-10 1.12:8 1.3:0", look=".26:-24 .44:-30 .54:44 .64:69 .76:66 .92:0 1.08:-12 1.3:0", tall=".5:0 .66:.18 .76:.06 .9:0",
       wing=".14:-20 .26:14 .34:-96 .42:20 .5:-60 .57:-152 .74:-152 .84:16 .93:-96 1.02:14 1.12:-60 1.24:8 1.38:0", hn_g=".34:0 .5:-30 .8:-30 1.0:20 1.1:0", hf_g=".34:0 .5:-24 .8:-24 1.0:26 1.1:0", tail1=".3:14 .45:-14 .62:6 .84:20 1.0:-14 1.2:0", lid=".6:0 .66:1 .78:1 .86:0", crest=".4:-10 .64:-26 .84:18 1.0:0", squash=".6:0 .66:-.06 .74:.05 .86:0")
    # Soffia: scrolla le ali, tre volte, e l'acqua vola tutta davanti. Il corpo si torce da una parte e dall'altra, la testa resta dov'e'.
    do("soffia", wing=".1:-20 .22:-90 .29:-94 .36:62 .43:-44 .5:52 .57:-34 .64:42 .74:-16 .88:6 1.0:0", apart=".29:0 .37:-26 .44:24 .51:-24 .58:20 .65:-16 .76:0", rear=".22:12 .29:14 .36:-12 .43:9 .5:-10 .57:7 .64:-7 .78:0", x=".22:-10 .29:-12 .36:12 .43:-3 .5:9 .57:-2 .64:6 .8:0", y=".22:-8 .29:-9 .36:3 .43:-4 .5:2 .57:-3 .66:1 .8:0", puff=".22:.06 .29:.07 .36:-.03 .43:.04 .5:-.03 .6:.03 .75:0", tail1=".22:-14 .31:-16 .38:22 .45:-20 .52:18 .59:-14 .7:0", crest=".22:18 .29:20 .36:-20 .43:16 .5:-14 .6:8 .75:0",
       lid=".18:0 .26:1 .66:1 .74:0", look=".29:0 .34:9 .7:6 .85:0", quill=".29:0 .33:16 .4:-10 .47:14 .54:-8 .7:0")
    nail("soffia", "0:1 1.1:1", x=".22:-4 .29:-4 .36:9 .66:6 .85:0", y=".22:0 .3:0 .36:-6 .66:-4 .85:0")
    # Posa: cala il becco, piano, su un punto preciso. La punta non si muove piu' e il corpo ci gira attorno.
    do("posa", lean=".24:44 .7:44 .88:0", curl=".24:16 .7:16 .88:0", look=".1:10 .24:56 .4:70 .52:40 .64:64 .72:58 .88:-6 1.0:0", x=".24:2 .4:26 .52:-16 .64:18 .74:4 .92:0", y=".24:-4 .34:8 .46:-6 .58:9 .7:-3 .88:0", rear=".24:-10 .4:-22 .52:4 .64:-18 .76:-6 .92:0", hn_x=".28:0 .38:16 .46:16 .54:-10 .6:-10 .68:0", hn_y=".28:0 .33:8 .38:0 .46:0 .5:8 .54:0 .6:0 .64:6 .68:0", hf_x=".34:0 .42:18 .5:18 .58:-6 .66:-6 .74:0", hf_y=".34:0 .38:8 .42:0 .5:0 .54:8 .58:0 .66:0 .7:6 .74:0",
       wing=".24:-60 .4:-84 .52:-40 .64:-78 .8:-20 .95:4 1.08:0", tail1=".24:12 .4:20 .52:-12 .64:16 .85:0", lid=".3:0 .34:.4 .68:.4 .78:0 .9:0 .94:1 1.0:0")
    nail("posa", "0:0 .14:0 .25:1 .7:1 .8:0", what="tip", x=-34.0, y=f".25:{SOIL + 8} .3:{SOIL} .7:{SOIL} .76:{SOIL + 14}")
    # Chiama: dritto, collo tutto su, e il verso secco a raganella: becco, collo e coda che battono insieme. Due volte.
    rattle = lambda a, b, much, step=0.034: f"{a}~{b}:{much}:{much}:{step}"
    do("chiama", lean=".14:14 .28:-34 .5:-30 .58:-22 .64:-36 .9:-32 1.06:6 1.2:0", fold=".14:20 .28:-14 .9:-14 1.06:0", tall=".14:0 .28:.12 .5:.08 .58:.02 .64:.15 .9:.1 1.04:0", look=".14:10 .28:-26 .5:-20 .58:-8 .64:-34 .9:-28 1.06:6 1.2:0", jaw=[rattle(0.27, 0.5, 11), rattle(0.63, 0.9, 12)], y=".14:-9 .28:6 .5:4 .57:-3 .64:8 .9:5 1.06:-4 1.2:0", rear=".14:-8 .28:10 .5:8 .57:2 .64:13 .9:11 1.06:-3 1.2:0",
       wing=".14:12 .28:-84 .5:-78 .57:-60 .64:-92 .9:-84 1.06:8 1.2:0", x=[".28:-4 .9:-6 1.1:0", ".28~.5:0:1.2:.034", ".64~.9:0:1.2:.034"], tail1=[".14:-10 .28:0 1.1:0", ".28~.5:0:14:.068", ".64~.9:0:16:.068"], crest=".14:-10 .28:22 .5:16 .57:0 .64:28 .9:20 1.1:0", lid=".2:0 .28:.45 .5:.45 .57:0 .63:1 .92:1 1.0:0")
    # Incita: si alza sulle punte e batte le ali tre volte, larghe, per spingere avanti gli altri; poi indica col becco: di la'.
    do("incita", y=".12:-10 .22:9 .34:-3 .46:12 .58:-2 .7:12 .84:-6 1.0:-2 1.2:0", rear=".12:-6 .22:14 .34:6 .46:16 .58:6 .7:15 .86:-14 1.06:-10 1.24:0", wing=".12:22 .22:-92 .34:26 .46:-96 .58:26 .7:-98 .84:18 1.06:10 1.24:0", apart=".22:-10 .34:0 .46:-10 .58:0 .7:-10 .84:0", lean=".22:-26 .74:-26 .88:44 1.06:40 1.26:0", look=".22:-8 .74:-8 .88:-10 1.06:-10 1.26:0", tall=".22:.05 .74:.05 .88:.18 1.06:.14 1.24:0", hf_y=".76:0 .82:8 .88:0 1.1:0 1.16:7 1.22:0", hf_x=".76:0 .88:18 1.1:18 1.22:0",
       jaw=".84:0 .89:16 1.02:12 1.1:0", tail1=".22:-14 .34:14 .46:-14 .58:14 .7:-14 .88:10 1.2:0", crest=".22:12 .8:10 .9:-16 1.2:0", lid=".86:0 .9:0 1.12:0 1.17:1 1.24:0")
    # Colpito: lo sbalza via, ali rovesciate in avanti, un giro d'occhi; poi la testa si blocca, da sola, mentre il resto trema ancora.
    do("colpito", 0.95, x=".06:-17 .16:-22 .3:-17 .42:-24 .54:-12 .7:-4 .85:0", rear=".06:16 .14:19 .26:-10 .38:6 .5:-7 .62:5 .78:0", y=".06:7 .16:-10 .28:3 .38:-2 .5:1 .7:0", lean=".06:-58 .13:-66 .26:20 .34:0", look=".06:-50 .12:-58 .22:36 .28:0", wing=".06:46 .14:62 .26:-104 .38:14 .5:-70 .62:0 .74:-22 .88:0", apart=".08:-40 .26:20 .4:-14 .55:0", jaw=".04:24 .16:8 .24:0", lid=".04:1 .22:1 .27:0 .33:0 .37:1 .42:0", hn_y=".05:0 .1:10 .17:0", hn_x=".05:0 .17:-16 .6:-16 .72:0", hf_y=".1:0 .17:14 .24:0", hf_x=".1:0 .24:-16 .72:-16 .84:0",
       crest=".06:30 .2:-22 .3:0", tail1=".06:-26 .2:24 .34:-20 .48:14 .64:0", quill=".05:22 .2:-10 .36:0")
    nail("colpito", ".22:0 .28:1 .7:1 .84:0", x=".28:-14 .5:-14 .7:-3 .84:0", y=".28:-6 .5:-6 .75:0")
    # Schiva: chiude le ali di colpo e scivola indietro, basso, sui piedi; la testa resta li' un attimo, poi rientra di scatto sul collo a
    # esse e si ferma di nuovo, con la mira gia' presa. Le ali si riaprono di botto.
    do("schiva", 0.58, x=".03:2 .13:-30 .32:-33 .42:-6 .54:0", y=".04:-6 .13:-22 .32:-24 .41:4 .5:-3 .56:0", roll=".13:16 .32:18 .41:-6 .54:0", fold=".08:0 .16:36 .32:38 .41:0", wing=".03:14 .1:-108 .15:-118 .33:-116 .4:34 .47:-16 .56:0", apart=".08:0 .14:-8 .33:-8 .4:0", look=".12:0 .17:-2 .32:-2 .44:0", hn_x=".03:0 .13:-34 .33:-34 .43:0", hf_x=".04:0 .14:-20 .35:-20 .46:0", hn_y=".33:0 .38:11 .43:0", hf_y=".35:0 .4:11 .46:0",
       tail1=".12:20 .3:14 .4:-16 .54:0", crest=".08:-18 .2:-14 .34:-10 .4:18 .54:0", quill=".1:-12 .33:-10 .4:14 .54:0", lid=".12:0 .16:.4 .32:.4 .37:0")
    nail("schiva", "0:1 .32:1 .42:0", x="0:0 .11:0 .16:-20 .32:-20 .42:0", y="0:0 .11:0 .16:-34 .32:-34 .42:0")
    # Balza: un colpo d'ali in avanti lo porta indietro; le zampe davanti a frenare.
    do("balza", y="0:-9 .08:4 .2:30 .3:24 .42:-10 .54:2 .64:0", back=".03:0 .06:1 .38:1 .42:0", rear="0:-8 .1:6 .22:22 .34:16 .44:-6 .58:0", wing="0:-110 .07:-116 .16:46 .26:30 .36:-80 .46:10 .6:0", lean="0:10 .12:40 .24:30 .42:-10 .56:0", look="0:6 .12:4 .3:-4 .44:12 .58:0", hn_g="0:0 .06:0 .18:40 .32:30 .42:0", hf_g=".06:0 .18:52 .32:36 .42:0", hn_x=".06:0 .2:8 .38:0", tail1="0:10 .12:22 .28:-16 .44:14 .6:0", crest="0:8 .14:-18 .3:10 .5:0", lid=".4:0 .45:1 .53:0")
    # Cade: prova ancora a prendere la mira, ma la testa scivola; un'ultima mezza battuta; giu' sulla pancia, collo e becco lunghi per terra, le ali aperte e molli.
    do("cade", lean=".08:-18 .16:-24 .26:16 .36:4 .5:30 .6:52 .68:44 .78:48 1.0:48", look=".1:-10 .16:-16 .26:22 .34:12 .5:14 .6:-2 .68:8 .78:0 1.0:0", x=".1:-7 .24:-2 .38:-10 .56:-28 1.0:-28", y=".1:4 .22:-4 .34:4 .44:2 .57:-17 .64:-15 .72:-20 1.0:-20", roll=".1:-10 .24:6 .36:-6 .56:42 .66:36 .74:40 1.0:40", wing=".1:18 .22:-60 .32:10 .42:-40 .58:-74 .68:-150 .8:-140 1.0:-142", apart=".5:0 .66:6 .8:-34 1.0:-36",
       hn_x=".38:0 .5:-22 .6:-34 1.0:-34", hf_x=".38:0 .5:-20 .6:-34 1.0:-34", hn_y=".4:0 .48:17 .58:9 1.0:7", hf_y=".4:0 .48:14 .58:8 1.0:6", hn_g=".4:0 .58:92 .68:80 1.0:82", hf_g=".4:0 .58:84 .68:70 1.0:72", lid=".08:.4 .16:.1 .26:.7 .34:.3 .46:1 1.0:1", jaw=".1:8 .24:0 .5:4 .58:0 .64:7 .76:2 1.0:2", n3=".56:0 .7:-14 1.0:-14", n4=".56:0 .7:-46 1.0:-46", crest=".1:14 .26:-10 .5:-18 .62:16 .74:-18 1.0:-14", quill=".56:0 .62:12 .74:-10 1.0:-10", tail1=".1:-12 .4:10 .58:-6 .64:18 .76:6 1.0:7")
    nail("cade", "0:0 .54:0 .68:1 1.0:1", x=28.0, y=-107.0)
    # Si rialza: prima apre gli occhi e la testa si mette in mira da sola, sul collo che trema; poi sotto di lei arriva il corpo, con due battute.
    made["si_rialza"] = feather(rig_martin.rise(r, made["cade"], 1.5, (0.62, 0.96), y=".5:0 .7:-4 .86:9 1.02:-7 1.16:0", x=".6:0 .8:8 1.02:-5 1.2:0", lid=".18:0 .22:-1 .3:-1 .34:0 .4:-1 .9:0 1.1:0 1.14:1 1.2:0", head=".36~.6:0:2.5:.03", crest="1.0:0 1.06:14 1.2:0", hn_y=".64:0 .74:10 .84:0", hf_y=".74:0 .84:10 .94:0", tail1=".6:0 .8:16 1.0:-12 1.2:0"),
                                dict(wing=".5:0 .62:58 .74:-20 .84:40 .94:-40 1.06:26 1.2:-8 1.34:0"))
    nail("si_rialza", "0:1 1.04:1 1.2:0", x="0:28 .3:28 .52:-2 1.04:0", y="0:-107 .3:-107 .48:-46 .7:-42 .95:-6 1.04:0")
    # Stanco: le ali a terra, il corpo che respira forte; la testa cala, cala... e di scatto torna in mira.
    do("stanco", 2.8, loop=True, y=wave(2.2, 0.0, 3, -11.0), kneel=wave(2.0, 0.1, 3, 11.0), x=4.0, puff=wave(0.035, 0.05, 3), wing=["0:-106 1.75:-109 1.86:-84 2.05:-112", wave(4.0, 0.1, 3)], apart=-14.0, lean="0:32 1.75:41 1.86:20 2.1:30", curl="0:10 1.75:26 1.86:0 2.1:8", look="0:14 .5:20 .62:26 1.1:32 1.22:36 1.75:38 1.86:-6 2.05:4 2.5:10", lid="0:.45 1.1:.5 1.66:.5 1.72:1 1.82:1 1.86:0 2.2:0 2.6:.4", jaw=wave(2.0, 0.1, 3, 4.0), tail1=wave(4.0, 0.2, 3, 8.0), crest="0:-12 1.75:-18 1.86:14 2.1:-10", quill=-10.0)
    # Impaurito: si copre la testa con l'ala, tutto tremante. Ogni tanto l'ala si alza e un occhio guarda.
    shake = lambda much, times: lambda p: much * np.sin(TAU * times * p)
    do("teme", 1.7, loop=True, wing=[shake(2.0, 24), "0:88 .75:88 .85:14 1.3:18 1.42:88"], apart=-20.0, w2=30.0, w3=20.0, fold=46.0, lean="0:14 .75:14 .85:12 1.3:12 1.42:14", look=[shake(1.0, 22), "0:14 .75:14 .86:-4 1.3:-2 1.42:14"], x=[shake(1.2, 23), -6.0], y=-13.0, kneel=10.0, puff=0.04, tail1=[shake(3.0, 22), 22.0], quill=[shake(3.0, 24), 14.0], crest=[shake(3.0, 24), 16.0], lid="0:1 .74:1 .84:0 1.05:0 1.09:1 1.14:0 1.3:0 1.4:1")
    # Pronto: la testa inchiodata, e sotto il corpo che cerca il punto giusto da cui partire, a scatti.
    do("pronto", 1.5, loop=True, x="0:-6 .3:-6 .4:8 .7:8 .8:-12 1.1:-12 1.2:-2 1.4:-2", y="0:-8 .3:-8 .4:-4 .7:-4 .8:-11 1.1:-11 1.2:-3 1.4:-3", rear="0:4 .3:4 .4:-10 .7:-10 .8:5 1.1:5 1.2:0 1.4:0", wing=["0:-40 .28:-40 .44:-20 .68:-20 .86:-52 1.08:-52 1.24:-28 1.4:-28", wave(2.0, 0.0, 3)], tail1="0:-8 .3:-8 .4:14 .7:14 .8:-14 1.1:-14 1.2:6 1.4:6", look=3.0, crest=10.0, quill=8.0, lid="0:.3 1.0:.3 1.05:.3")
    nail("pronto", 1.0, x=5.0, y=-12.0)
    # Contento: un frullo sul posto, e la testa che gira di scatto di qua e di la'. Preso!
    do("esulta", y=".08:-9 .2:24 .3:22 .42:-8 .52:2 .62:0", back=".1:0 .13:1 .36:1 .4:0", rear=".2:12 .32:8 .44:-5 .56:0", wing=".08:20 .14:-70 .2:26 .26:-66 .32:24 .38:-40 .48:6 .6:0", lean=".08:14 .2:-20 .32:-20 .44:12 .58:0", look=".08:6 .16:-34 .22:-34 .26:8 .32:8 .36:-20 .42:-20 .48:0", jaw=".14:0 .18:18 .24:0 .3:18 .36:0", hn_g=".12:0 .2:-30 .32:-20 .4:0", hf_g=".12:0 .2:-40 .32:-24 .4:0", tail1=".12:-16 .2:16 .28:-16 .36:14 .5:0", crest=".14:18 .4:16 .56:0", lid=".22:0 .24:1 .28:0")
    # Vinto: lancia il pesce, il becco lo aspetta spalancato, clac; e giu' per il collo, che si vede. Poi le ali larghe, fiero.
    lump = lambda t: f"{t - 0.07:.2f}:0 {t:.2f}:.42 {t + 0.08:.2f}:0"
    do("trionfa", lean=".08:30 .17:-30 .4:-34 .46:-24 .56:-36 .84:-20 .98:0", look=".08:34 .16:-64 .3:-72 .4:-74 .46:-52 .56:-66 .74:-40 .84:-10 1.0:0", tall=".08:0 .2:.12 .8:.1 .95:0", jaw=".1:0 .18:34 .4:38 .45:0 .5:8 .54:0", y=".08:-10 .17:8 .3:2 .43:12 .52:-4 .66:3 .84:6 .98:0", rear=".08:-8 .18:12 .7:12 .84:16 1.0:0", x=".08:3 .2:-6 .8:-6 1.0:0", n4_largo=lump(0.55), n3_largo=lump(0.62), n2_largo=lump(0.69), n1_largo=lump(0.76),
       wing=".08:-30 .2:-90 .42:-96 .56:-86 .7:-94 .8:34 .88:10 .95:30 1.08:0", lid=".44:0 .48:1 .84:1 .9:0", crest=".08:-10 .2:16 .44:-14 .6:8 .8:22 1.05:0", tail1=".1:12 .2:-12 .44:14 .6:-6 .8:-16 .9:12 1.05:0", puff=".78:0 .84:.07 .95:.03 1.08:0")
    # Sussulta: ali e aghi scattano, un saltino; la testa niente.
    do("sussulta", wing=".04:-30 .1:30 .2:-14 .32:6 .45:0", y=".05:13 .14:-7 .24:1 .36:0", x=".05:-7 .2:-5 .42:0", rear=".05:9 .16:-4 .3:0", hn_y=".02:0 .06:10 .13:0", hf_y=".02:0 .06:8 .13:0", quill=".04:28 .2:18 .4:0", crest=".04:32 .2:20 .4:0", tail1=".05:-22 .16:14 .3:0", lid=".1:0 .3:0 .34:1 .4:0", look=".05:0 .3:0")
    nail("sussulta", "0:1 .6:1", x="0:0", y="0:0")
    made["teme"]["slow"] = made["pronto"]["slow"] = (0.55, ["v1", "v2", "v3", "w1", "w2", "w3"])     # sono lunghe: arrivano piano, senza scatto
    return made, holds
