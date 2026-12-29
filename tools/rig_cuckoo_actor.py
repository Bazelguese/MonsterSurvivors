"""Il cuculo, stadio 2: l'impostore. Cresciuto troppo, recita: petto in fuori, becco chiuso, sguardo nobile, e con la coda dell'occhio
controlla chi lo guarda. Ma e' ancora un pulcino: la posa gli scappa, le ali gli tremano, spalanca il becco e chiede da mangiare. Poi si
accorge che lo guardano e si rimette in posa. L'ala vicina gira tutta intera alla spalla, dietro la mantellina; la lontana fa i gesti."""

import numpy as np

from rig_cuckoo_hang import clear, hang, screened, tread
from rig_float import off_ground
from rig_four import TAU, book, curve, follow, gait, layers, rise
from rig_moves import wave

NEAR, FAR = ("wn1", "wn2", "wn3", "wn4"), ("wm1", "wm2", "wm3", "wm4")
# L'ala alzata: comanda la spalla, la mano e le penne arrivano dopo.
LIFT = {"wa": 1.0, "wb": 0.12, "wp1": 0.06, "wp2": 0.08, "wp3": 0.1, "wp4": 0.12}
LIFT_FAR = {"wfa": -1.0, "wf1": -0.12, "wf2": -0.2}
# Le penne a ventaglio (piu' = aperte), e la coda.
FAN = {"wp1": 0.7, "wp2": 0.25, "wp3": -0.2, "wp4": -0.65}
FAN_FAR = {"wf1": -0.8, "wf2": 0.8}
FEATHERS = {"t1": 0.6, "t2": 0.35, "t3": -0.8}
TIPS = [("wp1", (223, 169)), ("wp2", (238, 197)), ("wp3", (230, 229)), ("wp4", (205, 245))]
TIPS_FAR = [("wf1", (52, 231)), ("wf2", (86, 231))]


def clips(r, bones, picture, legs):
    made, write = book(r)
    lying = {}

    def wings(up=0.0, far=None, fan=0.0, tail_fan=0.0, lag=0.012):
        """up = gradi della spalla vicina (piu' = l'ala si alza); far = la lontana (piu' = avanti e in su), se fa altro."""
        return [follow(LIFT, up, lag), follow(LIFT_FAR, up if far is None else far, lag), follow(FAN, fan, 0.005), follow(FAN_FAR, fan, 0.005), follow(FEATHERS, tail_fan, 0.008)]

    def finish(title, shut, shake, rate, droop=None):
        clip = made[title]
        t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
        k = curve(s, shut, loop)
        t["beak.giro"] = t.get("beak.giro", 0.0) + 14.0 * k
        # La mandibola gira alla commessura; solo alla fine sale a chiudersi sotto il becco, e la lingua resta dentro.
        t["jaw.giro"] = t.get("jaw.giro", 0.0) - 36.0 * k
        t["jaw.y"] = t.get("jaw.y", 0.0) + 26.0 * np.clip(k, 0, 1) ** 2
        t["tongue.lungo"] = t["tongue.largo"] = -0.4 * np.clip(k, 0, 1)
        t["tongue.via"] = (k > 0.76).astype(float)
        t["wm1.x"], t["wm1.y"] = t.get("wm1.x", 0.0) - 7.0 * np.clip(k, 0, 1), t.get("wm1.y", 0.0) + 3.0 * np.clip(k, 0, 1)
        if shake:
            much = curve(s, shake, loop)
            at = np.linspace(0, s, len(much))
            rate = max(round(rate * s), 1) / s
            for names, late in ((LIFT, 0.0), (LIFT_FAR, 1.4)):
                for i, (bone, share) in enumerate(names.items()):
                    t[f"{bone}.giro"] = t.get(f"{bone}.giro", 0.0) + share * much * np.sin(TAU * rate * at - late - 0.35 * i)
        made[title]["droop"] = curve(s, droop, loop) if droop else None

    def do(title, s=None, loop=False, shut=0.0, wing=(), shake=None, rate=8.0, droop=None, more=(), **how):
        write(title, s, loop, **layers(how, *wing, *more))
        finish(title, shut, shake, rate, droop)

    def step(title, s, starts, ground, stride, high, curl=14.0, shut=0.0, wing=(), shake=None, rate=8.0, more=(), **how):
        made[title] = gait(r, s, starts, ground, stride, high, curl, **layers(how, *wing, *more))
        finish(title, shut, shake, rate)

    # Fermo: strilla come nel disegno; poi si ricorda di chi e': chiude il becco, si drizza, chiude gli occhi, sbircia se lo guardano. Non regge: le ali tremano, chiede tre volte.
    do("fermo", 5.6, loop=True, x="0:0 .7:-3 1.6:-4 2.6:-3 3.1:0 3.4:5 4.4:5 4.8:1 5.6:0", y="0:0 .5:-2 .8:4 1.7:6 2.7:4 3.1:-2 3.36:-9 3.55:-5 3.75:-9 3.95:-5 4.15:-9 4.4:-6 4.8:1 5.6:0", roll="0:0 .7:-5 1.7:-6 2.7:-5 3.1:0 3.4:8 4.4:7 4.8:-1 5.6:0", puff="0:0 .5:-.02 .9:.05 1.8:.04 2.7:.05 3.2:-.02 4.4:-.02 5.0:.01 5.6:0", neck="0:0 .7:-3 2.7:-3 3.3:4 4.4:4 5.0:0 5.6:0", head="0:0 .4:-4 .7:12 1.7:14 2.7:12 3.1:4 3.36:-14 3.55:-7 3.75:-15 3.95:-7 4.15:-15 4.4:-8 4.9:2 5.6:0",
       shut="0:0 .3:-.05 .6:.95 2.9:1 3.15:.8 3.32:-.08 3.5:.5 3.7:-.08 3.9:.5 4.1:-.1 4.35:.3 4.7:0 5.6:0", wing=wings("0:0 .7:-3 1.8:-1 2.8:-3 3.2:6 3.4:22 4.3:22 4.7:5 5.1:-2 5.6:0", far="0:0 .7:-3 2.8:-3 3.4:26 4.3:26 4.8:3 5.6:0", fan="0:0 .8:-4 2.8:-5 3.4:8 4.3:8 5.0:0 5.6:0", tail_fan="0:0 .8:7 1.8:9 2.8:7 3.3:-6 4.3:-6 5.0:3 5.6:0", lag=0.02), shake="0:0 3.2:0 3.38:9 4.25:9 4.5:0 5.6:0", rate=9.0,
       tail="0:0 .8:8 1.8:5 2.8:9 3.4:-8 4.3:-7 4.9:4 5.6:0", crest1="0:0 .8:8 1.8:10 2.8:8 3.4:-10 4.3:-8 4.9:5 5.6:0", crest3="0:0 .8:6 2.8:6 3.4:-10 4.3:-8 5.0:4 5.6:0", ruff_lungo="0:0 .8:.05 2.8:.05 3.4:-.05 4.4:-.05 5.0:.02 5.6:0", mantle="0:0 .8:-3 2.8:-3 3.4:7 4.3:7 5.0:0 5.6:0", lid="0:0 .7:0 .86:1 1.5:1 1.62:.35 2.2:.35 2.3:1 2.9:1 3.1:0 5.6:0", pupil_x="0:0 1.5:0 1.62:-5 2.24:-5 2.36:0 5.6:0")
    # Cammina: passo da sovrano: ginocchio alto, becco chiuso, la testa va avanti a scatti e la coda fa lo strascico.
    step("cammina", 1.0, (0.0, 0.5), 0.6, 30.0, 17.0, 24.0, x=wave(1.5, 0.1, 2), y=wave(2.5, 0.05, 2, 1.0), roll=wave(3.0, 0.25, 1, -4.0), head="0:8 .16:15 .3:14 .42:5 .5:8 .66:15 .8:14 .92:5 1.0:8", neck="0:-6 .16:5 .3:4 .42:-7 .5:-6 .66:5 .8:4 .92:-7 1.0:-6", shut=0.97, wing=wings(wave(3.0, 0.2, 2, 3.0), far=wave(6.0, 0.7, 1, 5.0), tail_fan=wave(3.0, 0.2, 2, 8.0), lag=0.02), tail=wave(8.0, 0.4, 2, 6.0), crest1=wave(5.0, 0.3, 2, 6.0), crest3=wave(5.0, 0.4, 2, 4.0), ruff_lungo=wave(0.03, 0.1, 2, 0.04), lid=wave(0.08, 0.0, 1, 0.42), puff=0.03, mantle=wave(3.0, 0.2, 2))
    # Corre: finita la recita. Collo teso, zampette, le ali che remano una per volta, il becco spalancato.
    step("corre", 0.38, (0.0, 0.5), 0.36, 42.0, 18.0, 30.0, x=wave(2.0, 0.0, 2, -2.0), y=wave(4.0, 0.1, 2, 2.0), roll=wave(4.0, 0.3, 1, 17.0), neck=wave(4.0, 0.15, 2, 10.0), head=wave(5.0, 0.2, 2, -20.0), shut=wave(0.2, 0.4, 1, 0.25), wing=wings(wave(24.0, 0.0, 1, 24.0), far=wave(24.0, 0.5, 1, 22.0), fan=4.0, lag=0.01), tail=wave(10.0, 0.3, 2, -14.0), crest1=wave(9.0, 0.4, 2, -6.0), crest3=wave(8.0, 0.45, 2, -6.0), mantle=wave(6.0, 0.0, 1, 5.0))
    # Galoppa: vuole volare e non ci riesce: a ogni falcata un colpo d'ala disperato, da tutta alta a tutta giu'.
    step("galoppa", 0.34, (0.0, 0.5), 0.18, 38.0, 22.0, 24.0, x=wave(2.5, 0.2, 2, -2.0), y=wave(5.0, 0.18, 2, 1.0), roll=wave(3.0, 0.1, 2, 20.0), neck=wave(4.0, 0.3, 2, 12.0), head=wave(6.0, 0.35, 2, -24.0), shut=wave(0.14, 0.1, 2, 0.08), wing=wings(wave(40.0, 0.0, 2, 44.0), far=wave(38.0, 0.06, 2, 40.0), fan=wave(9.0, 0.3, 2, 4.0), lag=0.009), tail=wave(8.0, 0.4, 2, -16.0), crest1=wave(7.0, 0.5, 2, -10.0), crest3=wave(7.0, 0.55, 2, -8.0), mantle=wave(9.0, 0.02, 2, 9.0), ruff_lungo=-0.06)
    # Morde: prima il manifesto: enorme, ali e coda aperte. Poi tre beccate isteriche da pulcino a cui portano via il verme.
    do("morde", x=".12:-3 .3:-10 .36:-11 .455:24 .52:12 .59:28 .66:15 .74:30 .86:10 1.0:0", y=".12:-4 .28:7 .36:8 .46:-8 .52:-3 .59:-9 .66:-4 .74:-10 .88:3 1.05:0", roll=".12:4 .28:-12 .36:-14 .46:18 .52:9 .59:21 .66:11 .74:24 .88:-4 1.05:0", chest=".28:-5 .36:-6 .46:7 .52:0 .59:9 .66:2 .74:10 .9:0", neck=".28:-10 .36:-12 .455:16 .52:-4 .59:18 .66:-4 .74:20 .88:-4 1.05:0", head=".12:6 .28:-4 .36:-6 .455:12 .52:-14 .59:14 .66:-14 .74:14 .88:-4 1.05:0", shut=".1:.7 .24:.8 .3:-.1 .4:-.15 .455:1 .52:.05 .59:1 .66:.05 .74:1 .86:.3 1.0:0",
       wing=wings(".12:-4 .28:80 .37:86 .46:20 .52:34 .59:16 .66:30 .74:10 .86:12 1.02:0", far=".12:-4 .3:92 .37:98 .47:14 .74:4 .86:8 1.02:0", fan=".3:16 .37:18 .46:-4 .74:-4 1.0:0", tail_fan=".3:16 .37:18 .48:-8 .74:-8 .9:3 1.05:0", lag=0.008), tail=".28:-6 .36:-8 .46:12 .52:2 .59:14 .66:4 .74:18 .9:-4 1.05:0", crest1=".28:16 .36:20 .46:-14 .52:6 .59:-14 .66:6 .74:-14 .9:8 1.05:0", crest3=".28:16 .36:18 .46:-12 .52:6 .59:-12 .66:6 .74:-12 .9:6 1.05:0", ruff_lungo=".28:.12 .37:.14 .48:-.06 .74:-.06 .9:.04 1.05:0", mantle=".28:16 .37:18 .48:2 .8:2 1.0:0", lid=".12:.6 .28:.3 .38:.2 .455:1 .52:.1 .59:1 .66:.1 .74:1 .84:0", hn_x=".37:0 .44:10 .8:10 .95:0", hn_y=".37:0 .41:7 .45:0")
    # Piomba: decolla frullando come un tacchino, in aria fa la posa dell'aquila; si scorda di frenare, atterra di pancia e scivola. Si rialza facendo finta di niente.
    do("piomba", x=".14:2 .3:-6 .5:-8 .6:2 .69:22 .84:30 1.0:14 1.2:0", y=".12:-12 .2:-6 .3:24 .4:40 .48:54 .57:52 .69:-10 .76:-6 .84:-12 .96:-10 1.1:4 1.24:0", roll=".12:10 .3:-10 .46:-16 .56:8 .64:40 .69:42 .76:30 .86:36 .98:20 1.1:-6 1.26:0", back=".2:0 .28:1 .62:1 .7:1 .96:1 1.06:0", neck=".12:6 .46:-6 .6:10 .7:16 .86:14 1.0:6 1.2:0", head=".12:8 .3:-6 .48:4 .6:-20 .69:-38 .76:-24 .86:-32 1.0:-8 1.12:10 1.28:0", shut=".12:.8 .24:.1 .34:.4 .42:.6 .5:1 .56:.9 .62:-.1 .68:.6 .74:1 .96:.9 1.12:1 1.26:0",
       wing=wings(".12:-6 .2:66 .26:8 .32:72 .38:10 .46:80 .57:74 .64:20 .7:86 .84:60 .98:14 1.1:-3 1.26:0", far=".12:-4 .2:60 .26:6 .32:66 .38:8 .46:92 .57:86 .64:50 .7:92 .84:88 .98:40 1.12:0", fan=".46:20 .57:18 .66:-4 .72:16 .9:6 1.05:0", tail_fan=".46:16 .57:14 .68:-10 .74:14 .9:4 1.1:0", lag=0.007), tail=".12:8 .3:-14 .5:-8 .6:12 .7:-10 .8:-24 .9:-14 1.05:-4 1.2:0", crest1=".3:-8 .5:16 .64:-20 .7:24 .84:6 1.05:0", crest3=".3:-8 .5:14 .64:-16 .72:20 .86:4 1.05:0", ruff_lungo=".48:.08 .64:-.08 .7:.12 .84:.05 1.0:0", mantle=".2:12 .26:2 .32:14 .38:4 .46:18 .6:12 .7:16 .9:4 1.05:0", lid=".4:0 .46:.7 .56:.7 .62:0 .68:1 .84:1 .92:.4 1.02:.4 1.1:.9 1.2:.8 1.32:0", pupil_x=".86:0 .92:-5 1.02:-5 1.1:0",
       squash=".66:0 .7:.16 .77:.03 .86:.1 .98:0", hn_g=".28:0 .36:30 .5:34 .6:60 .68:92 .9:88 1.02:8 1.08:0", hf_g=".28:0 .36:26 .5:30 .6:66 .68:98 .9:92 1.02:8 1.08:0", hn_x=".3:0 .5:-6 .6:-14 .7:-32 .92:-32 1.05:0", hf_x=".3:0 .5:-6 .6:-12 .7:-28 .92:-28 1.05:0", hn_y=".56:0 .68:16 .92:14 1.05:0", hf_y=".56:0 .68:20 .92:18 1.05:0")
    # Soffia: lo strillo di guerra. Si raccoglie piccolo piccolo, poi si spalanca tutto insieme, bib gonfio, e urla tremando; alla fine la voce gli si spezza in un pigolio.
    do("soffia", x=".14:-4 .28:-8 .33:-8 .37:12 .6:8 .8:1 1.0:0", y=".14:-6 .28:-11 .33:-11 .37:6 .5:4 .7:-3 .9:0", roll=[".14:9 .28:15 .33:16 .37:-9 .6:-5 .72:6 .9:0", ".38~.62:0:1.2:.028"], squash=".3:.08 .37:-.05 .55:-.03 .75:.03 .9:0", chest_largo=".28:-.05 .37:.1 .6:.07 .75:0", neck=[".28:14 .33:15 .37:-10 .6:-7 .72:7 .9:0"], head=[".14:12 .3:20 .37:-8 .6:-5 .7:10 .84:-3 1.0:0", ".38~.62:0:2.4:.03"], shut=".12:.8 .3:1 .345:1 .37:-.2 .44:-.1 .5:-.2 .6:-.1 .66:.7 .71:.1 .76:.6 .86:.1 1.0:0",
       wing=wings(".14:-6 .28:-10 .335:-10 .375:90 .6:80 .7:24 .82:8 1.0:0", far=".14:16 .28:36 .335:36 .375:100 .6:90 .72:24 1.0:0", fan=".3:-8 .38:20 .6:15 .72:0 .9:0", tail_fan=".3:-14 .38:22 .6:17 .72:-3 .9:0", lag=0.004), shake=".37:0 .4:5 .6:5 .66:0", rate=15.0, tail=".28:-12 .33:-14 .38:12 .6:8 .72:-4 .9:0", crest1=".28:-14 .38:26 .6:20 .72:-6 .9:0", crest3=".28:-12 .38:22 .6:16 .72:-5 .9:0", ruff_lungo=".28:-.08 .33:-.08 .38:.22 .6:.17 .72:-.03 .9:0", mantle=".28:-4 .38:22 .6:17 .72:3 .9:0", lid=".12:.5 .28:.8 .345:.8 .37:.45 .6:.45 .67:.9 .78:.3 .9:0")
    # Posa: copre la preda come i falchi, tutto curvo, l'ala vicina a tenda; sbircia di qua e di la' che nessuno guardi, e la lascia li'.
    do("posa", x=".12:-4 .3:8 .36:10 .6:9 .8:2 .95:0", y=".12:5 .24:4 .34:-12 .5:-13 .62:-11 .78:4 .95:0", roll=".12:-7 .24:-5 .34:15 .52:17 .62:14 .78:-4 .95:0", chest=".34:6 .6:6 .78:0", neck=".12:-5 .34:20 .6:18 .78:-3 .95:0", head=".12:-6 .34:8 .42:10 .47:-14 .6:-13 .64:8 .7:3 .84:-4 1.0:0", shut=".12:.4 .3:.95 .62:1 .76:.6 .95:0", wing=wings(".12:-6 .24:52 .34:58 .5:50 .6:54 .76:8 .95:0", far=".12:0 .24:40 .36:62 .5:52 .6:58 .78:6 .95:0", fan=".24:8 .36:16 .6:14 .8:0", tail_fan=".24:4 .36:-14 .6:-12 .8:2 .95:0"),
       tail=".12:-8 .34:-20 .5:-16 .62:-22 .8:-2 .95:0", crest1=".34:-12 .47:14 .58:12 .64:-8 .8:4 .95:0", crest3=".34:-10 .47:12 .58:10 .64:-6 .8:4 .95:0", ruff_lungo=".12:.03 .35:.1 .6:.08 .8:0", mantle=".24:12 .35:16 .6:14 .8:2 .95:0", lid=".3:.6 .42:.6 .46:.1 .57:.1 .62:.6 .8:0", pupil_x=".44:0 .48:3 .515:3 .54:-5 .59:-5 .63:0")
    # Chiama: il tenore: ala lontana tesa al cielo, occhi chiusi, petto gonfio. Alla nota alta la voce gli esce da pulcino, e ci resta malissimo.
    do("chiama", x=".14:3 .28:-6 .5:-8 .86:-5 1.05:2 1.2:0", y=".14:-7 .28:5 .5:7 .72:5 .84:8 .92:-7 1.05:-3 1.2:0", roll=".14:8 .28:-9 .5:-12 .72:-10 .85:-14 .93:8 1.05:4 1.2:0", chest_largo=".14:-.03 .3:.07 .84:.09 .93:-.03 1.1:0", neck=".14:8 .3:-6 .84:-9 .93:10 1.05:8 1.2:0", head=".14:10 .3:6 .5:2 .7:4 .85:-12 .92:14 1.05:12 1.2:0", shut=".12:.95 .32:.95 .42:.4 .5:.3 .62:.5 .72:.3 .78:.5 .84:-.2 .91:1 1.06:1 1.2:0", wing=wings(".14:-5 .3:6 .84:12 .93:-6 1.06:-5 1.22:0", far=".14:8 .3:98 .5:118 .7:112 .84:128 .93:14 1.06:6 1.22:0", fan=".3:10 .5:16 .7:12 .85:20 .95:-6 1.1:0", tail_fan=".3:10 .5:14 .85:20 .94:-12 1.1:0", lag=0.018), shake=".82:0 .86:6 .9:0", rate=16.0,
       tail=".14:8 .3:-8 .5:-10 .85:-12 .94:6 1.1:0", crest1=".14:-10 .3:16 .5:20 .85:26 .94:-22 1.08:-14 1.25:0", crest3=".14:-8 .3:12 .5:16 .85:22 .94:-18 1.08:-10 1.25:0", ruff_lungo=".28:.07 .5:.1 .84:.16 .93:-.08 1.08:-.05 1.25:0", mantle=".3:6 .84:9 .93:-4 1.1:0", lid=".14:.8 .28:1 .8:1 .85:0 .92:0 1.0:1 1.05:1 1.12:.3 1.25:0", pupil_x=".9:0 .94:-4 1.0:-4 1.08:0")
    # Incita: dirige l'orchestra con l'ala lontana: uno, due, tutti; e poi l'inchino, coda al cielo.
    do("incita", x=".14:-3 .3:5 .5:-5 .72:-3 .9:7 1.1:5 1.3:0", y=".12:-5 .24:4 .36:-3 .5:4 .62:-3 .74:8 .88:-7 1.08:-8 1.25:0", roll=".12:6 .24:-6 .36:4 .5:-6 .62:4 .74:-11 .9:22 1.08:24 1.28:0", chest=".74:-3 .9:9 1.08:10 1.28:0", neck=".12:4 .24:-5 .36:4 .5:-5 .62:4 .74:-7 .9:20 1.08:22 1.28:0", head=".12:8 .24:0 .36:9 .5:0 .62:9 .74:-6 .9:14 1.08:16 1.28:0", shut=".1:.95 .62:.95 .72:-.1 .84:.9 1.1:1 1.3:0", wing=wings(".12:-4 .24:4 .36:-3 .5:6 .62:-3 .74:60 .9:4 1.08:-2 1.28:0", far=".12:20 .24:96 .36:44 .5:112 .62:44 .74:124 .9:64 1.08:70 1.3:0", fan=".24:12 .36:-6 .5:12 .62:-6 .74:18 .9:4 1.3:0", tail_fan=".24:8 .36:-4 .5:8 .62:-4 .74:16 .92:22 1.1:20 1.3:0", lag=0.009),
       tail=".12:6 .24:-6 .36:6 .5:-6 .62:6 .74:-10 .92:16 1.1:18 1.3:0", crest1=".24:12 .36:-6 .5:12 .62:-6 .74:20 .92:-14 1.1:-10 1.3:0", crest3=".24:10 .36:-5 .5:10 .62:-5 .74:16 .92:-12 1.1:-8 1.3:0", ruff_lungo=".24:.05 .5:.05 .74:.13 .92:0 1.3:0", mantle=".5:0 .74:16 .9:0", lid=".12:.4 .7:.4 .76:0 .88:1 1.12:1 1.2:.2 1.32:0")
    # Colpito: le penne gli scoppiano da tutte le parti, si gira di la' e nasconde la testa dietro l'ala lontana. Aspetta. Sbircia. Rialza la cresta come se niente fosse.
    do("colpito", 1.0, x=".06:-20 .14:-24 .5:-20 .66:-10 .82:0 1.0:0", y=".05:7 .14:-9 .22:-6 .5:-9 .64:-6 .8:3 .95:0", roll=[".06:-22 .14:-10 .26:-6 .5:-5 .64:-7 .8:-6 .95:0", ".2~.48:0:1.2:.05"], neck=".05:-16 .14:18 .24:24 .5:22 .62:6 .8:-6 .95:0", head=[".05:-14 .12:18 .22:26 .5:24 .6:4 .7:8 .8:-10 .9:-3 1.0:0", ".2~.48:0:1.6:.05"], shut=".05:-.2 .1:.2 .15:1 .74:.95 .82:.4 .95:0", wing=wings(".05:78 .13:30 .22:4 .5:2 .8:20 .95:0", far=".05:60 .12:120 .2:138 .5:136 .6:108 .67:112 .8:8 .95:0", fan=".05:26 .14:8 .22:-6 .6:-3 .8:8 .95:0", tail_fan=".05:28 .16:-14 .5:-14 .8:12 .95:0", lag=0.004),
       tail=".06:18 .16:-14 .3:-10 .5:-12 .8:6 .95:0", crest1=".05:34 .14:-18 .5:-20 .64:-8 .8:22 .95:0", crest3=".05:30 .14:-16 .5:-18 .64:-8 .8:18 .95:0", ruff_lungo=".05:.24 .14:.1 .24:-.06 .5:-.06 .8:.12 .95:0", mantle=".05:26 .14:6 .24:-4 .6:-2 .8:8 .95:0", lid=".04:1 .52:1 .58:.3 .68:.3 .72:1 .76:1 .84:.2 .95:0", pupil_x=".54:0 .6:-5 .67:-5 .72:0", hn_x=".04:0 .12:-9 .7:-9 .84:0", hn_y=".04:0 .08:7 .12:0 .72:0 .78:6 .84:0")
    # Schiva: la piroetta: si fa stretto stretto e gira di lato, coda e filamenti che gli vanno dietro; poi si riapre: tadan.
    do("schiva", x=".05:3 .13:-20 .28:-24 .38:-8 .55:0", y=".04:-5 .13:2 .28:0 .37:6 .47:-1 .55:0", roll=".05:8 .13:-14 .28:-10 .37:6 .47:-2 .55:0", body_largo=".05:0 .13:-.2 .28:-.24 .37:.06 .48:0", neck=".05:6 .13:-8 .28:-6 .37:4 .5:0", head=".05:8 .13:16 .28:18 .37:-8 .48:2 .55:0", shut=".05:.7 .12:1 .3:1 .37:-.1 .47:.05 .55:0", wing=wings(".04:4 .13:-10 .28:-12 .37:60 .47:12 .55:0", far=".05:10 .13:-20 .28:-22 .37:84 .47:10 .55:0", fan=".13:-10 .28:-12 .37:18 .5:0", tail_fan=".13:-20 .28:-22 .37:20 .5:0", lag=0.004), tail=".05:-6 .13:12 .28:8 .37:-10 .5:3 .55:0", crest1=".05:-6 .13:-20 .28:-20 .37:26 .5:3 .55:0", crest3=".05:-6 .13:-16 .28:-16 .37:22 .5:3 .55:0", ruff_lungo=".13:-.08 .28:-.08 .37:.14 .5:0", mantle=".13:-6 .28:-6 .37:18 .5:0", lid=".06:.4 .13:.9 .3:.9 .37:0", hn_x=".05:0 .12:-13 .3:-13 .37:0", hf_x=".05:0 .1:-6 .3:-6 .36:0", hn_y=".05:0 .085:8 .12:0 .3:0 .34:7 .37:0")
    # Balza indietro: un frullo spaventato, zampe all'aria; tocca terra, si guarda intorno e ci mette una posa, in ritardo.
    do("balza", x="0:12 .1:4 .24:-4 .42:-6 .55:0 .7:0", y="0:-9 .06:-4 .13:22 .19:18 .25:26 .31:20 .42:-9 .5:4 .6:0 .7:0", roll="0:14 .1:-12 .2:-6 .3:-13 .42:9 .52:-8 .62:-3 .7:0", back="0:1 .36:1 .43:0", neck="0:6 .1:-8 .3:-8 .42:10 .52:-5 .7:0", head="0:10 .1:-10 .22:-3 .32:-8 .42:10 .52:8 .62:4 .7:0", shut="0:.8 .08:-.1 .3:0 .41:.7 .48:1 .58:1 .7:0", wing=wings("0:4 .07:76 .13:10 .19:80 .25:12 .31:76 .38:14 .44:0 .52:24 .62:6 .7:0", far="0:4 .07:70 .13:8 .19:74 .25:10 .31:70 .38:10 .44:-6 .52:30 .62:6 .7:0", fan="0:4 .2:10 .42:-4 .52:14 .7:0", tail_fan="0:-6 .1:14 .3:14 .42:-12 .52:16 .7:0", lag=0.005), tail="0:10 .1:-12 .22:10 .32:-8 .43:10 .53:-6 .7:0", crest1="0:-10 .1:18 .3:8 .42:-18 .52:18 .7:0", crest3="0:-8 .1:14 .3:6 .42:-16 .52:15 .7:0", ruff_lungo="0:0 .1:.1 .4:-.06 .52:.12 .7:0", mantle="0:0 .07:16 .13:4 .19:17 .25:4 .31:16 .42:-3 .52:8 .7:0", lid="0:.4 .06:0 .38:0 .42:.8 .47:.8 .53:.4 .62:.4 .7:0",
       hn_g="0:0 .1:26 .2:-12 .3:26 .4:0 .7:0", hf_g="0:0 .1:-12 .2:26 .3:-12 .4:0 .7:0", hn_x="0:0 .1:10 .2:-8 .3:10 .4:0 .7:0", hf_x="0:0 .1:-8 .2:10 .3:-8 .4:0 .7:0")
    # Cade: la morte dell'attore. Ala alla fronte; barcolla; si raddrizza per un'ultima posa; e crolla lungo disteso in avanti. Un ultimo sussulto della coda.
    do("cade", x=".1:-10 .24:-4 .34:-9 .5:-4 .62:-8 1.0:-8", y=".1:3 .22:-6 .33:9 .46:-20 .53:-32 .6:-40 .67:-46 1.0:-46", roll=".1:-12 .22:7 .33:-15 .5:64 .58:56 .68:60 1.0:60", chest=".36:0 .5:6 .68:12 1.0:12", back=".36:0 .46:1 1.0:1", tumble=".36:0 .5:.5 1.0:.5", squash=".4:0 .52:.12 .59:.03 .7:.08 1.0:.08", neck=".1:-8 .22:12 .33:-10 .48:-20 .56:18 .64:7 .72:12 1.0:12", head=".1:-4 .22:16 .33:-10 .46:-30 .54:-60 .6:-36 .72:-39 1.0:-39", shut=".1:-.1 .2:.8 .33:-.2 .46:-.1 .53:.9 .62:.6 .8:.9 1.0:.9",
       wing=wings(".1:10 .22:4 .33:82 .42:76 .54:-30 .62:-22 .7:-40 1.0:-40", far=".1:120 .22:136 .3:120 .38:40 .47:-30 .56:-40 1.0:-40", fan=".33:16 .46:16 .58:-2 1.0:-4", tail_fan=".1:14 .22:-6 .33:18 .5:10 .6:-24 1.0:-26"), tail=".1:8 .22:-8 .33:-8 .48:10 .56:-70 .64:-84 .72:-76 .8:-92 1.0:-92", crest1=".1:20 .22:-10 .33:26 .46:20 .54:8 .66:20 .78:14 1.0:14", crest3=".1:16 .22:-8 .33:22 .46:14 .54:6 .66:16 1.0:12", ruff_lungo=".1:.12 .33:.12 .52:.05 .7:-.06 1.0:-.06", mantle=".1:10 .33:14 .55:-14 1.0:-14", lid=".08:1 .24:.6 .33:.1 .42:.5 .52:1 1.0:1", droop=".4:0 .56:-50 1.0:-62",
       hn_g=".36:0 .5:84 .6:100 1.0:98", hf_g=".36:0 .5:88 .6:104 1.0:102", hn_x=".36:0 .52:-30 1.0:-30", hf_x=".36:0 .52:-26 1.0:-26", hn_y=".36:0 .46:18 .6:12 1.0:12", hf_y=".36:0 .46:20 .6:14 1.0:14")
    # Si rialza: prima apre un occhio per vedere se hanno applaudito. Poi si tira su, si scrolla e saluta.
    made["si_rialza"] = rise(r, made["cade"], 1.4, (0.5, 0.78), **layers(dict(roll=".5:0 .7:-4 .86:6 .98:-6 1.14:0", y=".5:0 .68:5 .84:-5 1.0:4 1.16:0", neck=".5:0 .7:-6 .84:6 .98:-5 1.2:0", head=".14:0 .22:-9 .34:-10 .42:0 .6:-8 .8:12 .98:-4 1.2:0", tail=".5:0 .74:10 .92:-8 1.1:0", crest1=".16:0 .24:16 .4:10 .8:-8 .98:20 1.2:0", crest3=".16:0 .24:10 .4:6 .8:-6 .98:16 1.2:0", ruff_lungo=".6:0 .82:.1 .98:.08 1.2:0", mantle=".7:0 .98:14 1.16:0", pupil_x=".18:0 .24:-5 .4:-5 .46:0"), *wings(".5:0 .7:26 .84:4 .98:60 1.18:0", far=".5:0 .7:30 .84:6 .98:84 1.18:0", fan=".8:0 .98:16 1.2:0", tail_fan=".8:0 .98:18 1.2:0")))
    finish("si_rialza", ".6:0 .8:.3 .98:-.1 1.16:0", ".76:0 .84:7 .9:7 .96:0", 13.0, "0:-62 .4:-62 .7:-10 .9:0")
    t = made["si_rialza"]["tracks"]
    t["lid_near.lungo"] = np.clip(curve(1.4, "0:1 .16:1 .24:.3 .4:.3 .46:1 .56:1 .68:.4 .82:.8 .96:0 1.2:0 1.26:1 1.3:1 1.36:0"), 0, 1)
    # Stanco: la posa ci prova ancora, ma le ali strisciano e la testa ciondola; a meta' si addormenta in piedi e si riprende con uno scatto.
    do("stanco", 3.4, loop=True, x="0:2 .9:3 1.9:6 2.2:-1 3.4:2", y="0:-9 .5:-7 1.0:-10 1.5:-9 1.95:-13 2.15:-3 2.5:-6 3.0:-8 3.4:-9", roll="0:9 .9:11 1.95:17 2.16:1 2.5:5 3.4:9", neck="0:14 .9:17 1.95:27 2.15:-2 2.5:6 3.4:14", head="0:12 .5:10 .9:14 1.5:18 1.95:24 2.14:4 2.4:8 3.0:11 3.4:12", shut="0:.6 .5:.5 .9:.65 1.95:.9 2.14:0 2.24:1 2.6:.9 3.4:.6", wing=wings("0:4 1.95:0 2.16:24 2.5:6 3.4:4", far="0:6 1.95:2 2.16:22 2.5:8 3.4:6", fan="0:6 1.95:9 2.16:0 3.4:6", tail_fan="0:-14 1.95:-18 2.16:8 2.6:-6 3.4:-14", lag=0.03), tail="0:-22 .9:-25 1.95:-32 2.18:2 2.6:-12 3.4:-22", crest1="0:-14 1.95:-22 2.16:14 2.6:-4 3.4:-14", crest3="0:-12 1.95:-18 2.16:12 2.6:-4 3.4:-12", ruff_lungo="0:-.05 1.95:-.08 2.16:.08 2.6:-.02 3.4:-.05", mantle="0:-3 1.95:-4 2.16:6 3.4:-3", lid="0:.5 .5:.45 1.0:.65 1.5:.9 1.7:1 2.04:1 2.12:0 2.4:.4 3.0:.45 3.4:.5")
    # Teme: penne lisce, sottile sottile, alto come un palo; l'ala lontana davanti agli occhi, ogni tanto la abbassa e guarda.
    do("teme", 1.8, loop=True, x=lambda p: -9.0 + 0.8 * np.sin(TAU * 19 * p), y=wave(1.0, 0.0, 2, 3.0), roll=lambda p: -9.0 + 0.7 * np.sin(TAU * 19 * p + 1), body_largo=-0.13, neck="0:4 .7:4 .84:-4 1.15:-4 1.3:4 1.8:4", head="0:18 .7:18 .84:6 1.15:6 1.3:18 1.8:18", shut=1.0, wing=wings(-6.0, far=[lambda p: 1.6 * np.sin(TAU * 17 * p), "0:134 .7:134 .84:98 1.15:98 1.3:134 1.8:134"], fan=-9.0, tail_fan=-22.0, lag=0.0), tail=lambda p: -20.0 + 2.0 * np.sin(TAU * 18 * p), crest1="0:-22 .7:-22 .84:4 1.15:2 1.3:-22 1.8:-22", crest3="0:-18 .7:-18 .84:2 1.15:0 1.3:-18 1.8:-18", ruff_lungo=-0.08, mantle=-5.0, lid="0:.6 .7:.6 .8:0 1.0:0 1.04:1 1.1:0 1.2:0 1.3:.6 1.8:.6", pupil_x="0:0 .8:0 .9:-4 1.0:-4 1.1:2 1.2:2 1.3:0 1.8:0", hn_x=-7.0)
    # Pronto: acquattato da falco vero, sguardo fisso, l'ala mezza alzata. Gli tremano le penne in punta, dall'emozione, e un filo di becco si apre.
    do("pronto", 1.2, loop=True, x=wave(1.2, 0.1, 2, 2.0), y=wave(1.5, 0.0, 2, -11.0), roll=wave(1.2, 0.2, 2, 15.0), neck=14.0, head=wave(1.5, 0.3, 2, -8.0), shut="0:.95 .5:.92 .56:.5 .62:.95 1.2:.95", wing=wings(wave(3.0, 0.0, 2, 32.0), far=wave(3.0, 0.1, 2, -8.0), fan=wave(3.0, 0.0, 6, 8.0), tail_fan=wave(3.0, 0.0, 4, 10.0)), tail=wave(4.0, 0.0, 4, -8.0), crest1=wave(3.0, 0.1, 2, 12.0), crest3=wave(3.0, 0.15, 2, 10.0), ruff_lungo=wave(0.02, 0.0, 2, 0.06), mantle=wave(1.5, 0.0, 2, 9.0), lid=0.36, hn_x=-7.0, hf_x=7.0)
    # Esulta: due saltelli da pulcino, frullando, col becco all'aria.
    do("esulta", x=".2:-3 .5:2 .64:0", y=".08:-9 .2:5 .31:-7 .43:5 .54:-7 .64:0", roll=".08:7 .2:-9 .31:4 .43:-10 .54:6 .65:0", neck=".08:6 .2:-7 .31:3 .43:-8 .54:5 .65:0", head=".08:7 .2:-8 .31:0 .43:-10 .54:5 .65:0", back=".1:0 .16:.5 .26:.4 .31:0 .36:.5 .48:.5 .54:0", shut=".07:.8 .16:-.1 .25:.6 .33:.7 .4:-.15 .5:.3 .65:0", wing=wings(".08:-4 .18:62 .31:26 .43:68 .54:6 .65:0", far=".08:-4 .18:60 .31:30 .43:64 .54:6 .65:0", fan=".18:10 .5:8 .62:0", tail_fan=".08:-10 .2:16 .31:-4 .43:16 .55:-6 .65:0"), shake=".1:0 .16:16 .5:16 .58:0", rate=11.0, tail=".08:-6 .2:8 .31:-4 .43:8 .55:-4 .65:0", crest1=".08:-10 .2:18 .31:-4 .43:20 .55:-6 .65:0", crest3=".08:-8 .2:14 .31:-4 .43:16 .55:-5 .65:0", ruff_lungo=".2:.08 .43:.09 .6:0", mantle=".18:12 .5:12 .62:0", lid=".12:.9 .5:.9 .58:0")
    # Trionfa: la posa piu' grande di tutte, tenuta per la fotografia, con l'occhio che controlla; poi l'inchino, e risale a prendersi un altro applauso.
    do("trionfa", x=".12:3 .26:-5 .5:-6 .7:10 .84:10 1.0:0", y=".1:-9 .24:9 .32:6 .52:7 .7:-9 .84:-10 .98:3 1.1:0", roll=".1:9 .24:-13 .34:-11 .52:-12 .7:24 .84:26 .98:-5 1.1:0", chest=".55:0 .7:8 .84:9 1.0:0", chest_largo=".24:.09 .52:.08 .66:0", neck=".1:8 .24:-8 .52:-7 .7:18 .84:20 .97:-5 1.1:0", head=".1:10 .24:6 .52:8 .7:14 .84:16 .97:-6 1.1:0", shut=".08:.8 .2:-.15 .32:.95 .52:1 .7:.95 .86:.95 .97:-.1 1.1:0", wing=wings(".1:-6 .24:88 .52:82 .7:0 .84:-3 .98:40 1.1:0", far=".1:0 .24:124 .52:118 .7:66 .86:72 .99:60 1.1:0", fan=".24:24 .52:20 .7:2 .98:12 1.1:0", tail_fan=".24:24 .52:21 .7:18 .86:18 .98:10 1.1:0", lag=0.01), tail=".1:6 .25:-6 .52:-5 .7:14 .85:16 .98:-4 1.1:0", crest1=".1:-12 .25:26 .52:20 .7:-14 .85:-10 .98:16 1.1:0", crest3=".1:-10 .25:22 .52:17 .7:-12 .85:-8 .98:14 1.1:0", ruff_lungo=".1:-.05 .25:.2 .52:.17 .7:.02 .98:.08 1.1:0", mantle=".25:24 .52:20 .7:0 .98:10 1.1:0", lid=".1:.6 .24:0 .3:.7 .36:.7 .4:.25 .5:.25 .55:.7 .68:1 .87:1 .96:0", pupil_x=".36:0 .41:-5 .5:-5 .55:0")
    # Sussulta: si gonfia tutto come una spazzola, penne dritte, pupilla in mezzo; e si fa piccolo piccolo.
    do("sussulta", x=".06:-9 .2:-11 .4:-4 .58:0", y=".05:9 .17:-8 .36:-6 .56:0", roll=".06:-12 .2:-5 .4:-2 .56:0", neck=".06:-9 .18:9 .38:5 .56:0", head=".06:-7 .18:10 .38:6 .56:0", shut=".05:-.15 .15:.95 .4:.9 .58:0", wing=wings(".05:46 .16:-6 .38:-4 .58:0", far=".05:50 .16:-10 .38:-6 .58:0", fan=".05:26 .17:-8 .4:-4 .55:0", tail_fan=".05:28 .17:-18 .38:-10 .56:0", lag=0.003), tail=".06:14 .2:-12 .4:-6 .56:0", crest1=".05:32 .2:20 .4:4 .56:0", crest3=".05:28 .2:16 .4:4 .56:0", ruff_lungo=".05:.24 .2:.12 .4:.04 .56:0", mantle=".05:24 .17:-4 .5:0", lid=".1:0 .4:0 .44:1 .48:1 .54:0")
    ends = {}
    for title, clip in made.items():
        screened(clip, bones, ("jaw", "pupil", "wm1"))
        if title in ("cade", "si_rialza", "piomba"):
            tread(clip, bones, "hn3", [(107, 250), (120, 252), (166, 243)])
            tread(clip, bones, "hf3", [(64, 247), (82, 248), (118, 240)])
        off_ground({title: clip}, bones, picture, room={"cade": -4.0, "si_rialza": -10.0, "piomba": -8.0}.get(title, 0.0), legs=legs, extra=[((38, 149), "ruff"), ((36, 128), "chest")])
        # Col becco a terra resterebbe sollevato: si posa, e le zampe con lui.
        if title in ("cade", "si_rialza"):
            down = curve(clip["seconds"], ".56:0 .74:16 1.0:16" if title == "cade" else "0:22 .14:22 .24:6 .42:6 .6:0 1.4:0", False)
            clip["tracks"]["body.y"] = clip["tracks"]["body.y"] - down
            for foot in ("hn.y", "hf.y"):
                clip["tracks"][foot] = np.maximum(clip["tracks"][foot] - down, 0.0)
        clear(clip, bones, TIPS, "wa", 1.0)
        clear(clip, bones, TIPS_FAR, "wfa", 1.0 if title in ("cade", "si_rialza") else -1.0, 247.0)
        clear(clip, bones, [("t3", (254, 131)), ("t2", (252, 90))], "tail1", 1.0)
        for chain, late in ((NEAR, 11.0), (FAR, 10.2)):
            begin = ends.get(chain) if title == "si_rialza" else None
            last = hang(clip, bones, chain, start=begin, target=clip["droop"], end=title != "cade", speed=late)
            if title == "cade":
                ends[chain] = last
        clip.pop("droop")
    return made
