"""Canocchia, stadio 3: il campione che non ha bisogno di picchiare. Sta piantato, si muove poco e piano, e parla col ventaglio: lo apre per
minacciare, lo chiude di scatto quando carica, gli si affloscia quando sta male. Il pugno e' UNO, corto, quasi senza muovere il corpo.
Fa il suo ingresso, mostra le clave alla folla con le bolle che gli girano attorno; le cose delicate le fa con le due manine che tiene piegate
sul petto. In corsa si appoggia sulle clave come su due stampelle. Quando sviene crolla di fianco, e il ventaglio gli cade addosso per ultimo."""

import numpy as np

import rig_mantis as m
from rig_ant import many, say
from rig_four import TAU, book, gait, layers, scaled
from rig_moves import wave

# Il ventaglio: di quanti gradi gira ogni raggio quando si chiude (1 = raccolto a poco piu' di un terzo, mai di piu': le penne si ammucchierebbero).
CLOSE = {"ray1": -50.0, "ray2": -30.0, "ray3": -18.0, "ray4": -7.0, "ray5": 0.0, "ray6": 8.0, "ray7": 22.0, "ray8": 39.0, "ray9": 55.0}
RAYS = list(CLOSE)
FEELERS = ()


def times(how, much):
    """Una riga, una funzione del giro o un numero, piu' forte o al contrario."""
    if callable(how):
        return lambda p: much * how(p)
    return scaled(how, much) if isinstance(how, str) else how * much


def fan(how, lag=0.006, first=5):
    """Il ventaglio che si chiude (1), sta com'e' (0) o si spalanca (sotto zero). first = da quale raggio comincia: gli altri vengono dietro."""
    return {ray: times(m.later_any(how, lag * abs(k + 1 - first)), much) for k, (ray, much) in enumerate(CLOSE.items())}


def ripple(much, turns=1, step=0.07, start=0.0):
    """Un'onda che corre da un capo all'altro del ventaglio (solo per i momenti che girano in tondo)."""
    return {ray: wave(much, start + step * k, turns) for k, ray in enumerate(RAYS)}


def quiver(start, end, much=2.4, beat=0.07):
    """Le penne che fremono: gli occhi del ventaglio sembrano sbattere."""
    return {ray: f"{start:.3f}~{end:.3f}:0:{much * (1 if k % 2 else -1):.2f}:{beat}" for k, ray in enumerate(RAYS)}


def orbit(name, start, end, turns, wide, tall, phase=0.0):
    """Una bolla che gira attorno a una clava: davanti se ne vede una, quando passa dietro l'altra."""
    way = lambda t: TAU * (phase + turns * (t - start) / (end - start))
    at = np.arange(start, end + 0.001, 0.035)
    line = lambda f: f"0:0 {start - 0.01:.3f}:{f(start):.1f} " + " ".join(f"{t:.3f}:{f(t):.1f}" for t in at)
    x, y = line(lambda t: wide * np.cos(way(t))), line(lambda t: -tall * np.sin(way(t)))
    marks = [start] + [t for t in (start + (k / 2.0 - phase) * (end - start) / turns for k in range(-1, int(2 * turns) + 3)) if start + 0.02 < t < end - 0.02] + [end]
    front, back = ["0:0"], ["0:0"]
    for a, b in zip(marks, marks[1:]):
        (front if np.sin(way((a + b) / 2)) >= 0 else back).append(f"{a - 0.002:.3f}:0 {a + 0.002:.3f}:1 {b - 0.004:.3f}:1 {b - 0.0025:.4f}:0")
    made = {}
    for k, on in ((1, front), (2, back)):
        made.update({f"show_{name}{k}_x": x, f"show_{name}{k}_y": y, f"show_{name}{k}_lungo": " ".join(on)})
    return made


def clips(r, shell, hull, hangs):
    made, write = book(r)
    do = lambda title, *parts, **how: say(write, title, *parts, **how)
    near = lambda how, bend=None: {"eye_near": how, "ball_near": how if bend is None else bend}      # gli occhi: + = in avanti
    far = lambda how, bend=None: {"eye_far": how, "ball_far": how if bend is None else bend}
    arm = m.arm                                           # braccio, clava, visti dal busto: penzolano; - = in avanti e in su (-90 = teso avanti), + = indietro
    tilt = lambda how: {"fan": how}                       # tutto il ventaglio: + = in avanti
    hands = lambda how, late=0.03: {"limb_near": how, "limb_far": m.later_any(how, late)}            # le manine: - = in avanti
    barb = lambda how: {"barb1": how, "barb2": m.later_any(how, 0.04)}
    flaps = lambda how, lag=0.03: {f"flap_{k}": m.later_any(how, lag * i) for i, k in enumerate("abc")}
    shake = lambda v, late=0.0, fast=18: lambda p: v * np.sin(TAU * fast * np.asarray(p) + late)
    # Fermo: respira largo. Il ventaglio ondeggia come una tenda, si raccoglie un poco e poi si apre piano, tutto, con gli occhi che fremono; l'antenna da' due colpetti; un occhio alla volta guarda in giro; a meta' le spalle si scrollano, le manine si strofinano.
    do("fermo", 4.8, loop=True, y=wave(2.2, 0.0, 2), lid_near="1.9:0 1.97:1 2.05:0 3.7:0 3.77:1 3.85:0", lid_far="1.94:0 2.01:1 2.09:0 3.2:0 3.27:1 3.35:0",
       *many({"chest": [wave(1.2, 0.1, 2), "2.5:0 2.75:-4 3.1:-4 3.4:0"]}, {"head": [wave(1.6, 0.3, 2), "2.5:0 2.8:-6 3.1:-6 3.4:0"]}, ripple(3.4, 1, 0.05), fan("0:0 .5:0 1.5:.42 1.9:.42 2.9:-.3 3.6:-.3 4.5:0 4.8:0"), quiver(3.0, 3.5, 1.8), tilt("0:0 .5:0 1.5:-9 1.9:-9 2.9:8 3.6:8 4.5:0 4.8:0"), near("0:0 .6:16 1.5:16 1.9:-6 2.6:-10 3.3:4 4.0:0 4.8:0"), far("0:0 .8:-14 1.6:-14 2.0:8 2.9:18 3.5:18 4.1:0 4.8:0"),
             arm("near", wave(2.0, 0.3, 2), wave(3.0, 0.4, 2)), arm("far", wave(2.0, 0.4, 2), wave(3.0, 0.5, 2)), hands([wave(4.0, 0.1, 2), "1.0:0 1.2:-14 1.35:-4 1.5:-14 1.65:-4 1.8:-12 2.0:0"]), {"pad_near": "2.5:0 2.7:7 2.85:-2 3.0:5 3.2:0", "pad_near_y": "2.5:0 2.7:4 2.85:0 3.0:3 3.2:0", "pad_far": "2.55:0 2.75:-6 2.9:2 3.05:-4 3.25:0"}, barb([wave(7.0, 0.2, 3), "0:0 .7:0 .78:-34 .88:12 .96:-30 1.08:8 1.2:0 4.0:0 4.08:-34 4.2:10 4.35:0 4.7:0"]), {"tail1": wave(1.5, 0.4, 2)}, flaps(wave(7.0, 0.0, 2))))
    # Cammina: il passo del padrone di casa: lento, le quattro zampe una dopo l'altra, alte e ben posate, le clave che dondolano come campane; il ventaglio resta indietro, arriva in ritardo e si apre a ogni passo.
    made["cammina"] = gait(r, 0.96, (0.0, 0.5, 0.75, 0.25), 0.66, 30.0, 17.0, curl=20.0, y=lambda p: 1.0 + 3.0 * np.sin(2 * TAU * (p - 0.1)), x=wave(2.0, 0.2, 2), roll=wave(3.6, 0.0, 1), **layers({"chest": wave(4.5, 0.3, 1)}, {"head": wave(5.0, 0.6, 1)}, fan(wave(0.3, 0.45, 1, 0.12)), ripple(4.2, 1, 0.06), tilt(wave(14.0, 0.4, 1)), near(wave(7.0, 0.3, 1)), far(wave(7.0, 0.7, 1)), arm("near", wave(13.0, 0.1, 1, -3.0), wave(18.0, 0.18, 1, -4.0)), arm("far", wave(13.0, 0.6, 1, -3.0), wave(18.0, 0.68, 1, -4.0)), hands(wave(5.0, 0.1, 2)), barb(wave(10.0, 0.2, 2)), {"tail1": wave(3.0, 0.4, 1)}, flaps(wave(10.0, 0.0, 1))))
    # Corre: la carica del toro: testa bassa, ventaglio chiuso e steso indietro, le due clave raccolte davanti al petto come un ariete.
    made["corre"] = gait(r, 0.4, (0.0, 0.5, 0.62, 0.12), 0.42, 36.0, 15.0, curl=24.0, y=lambda p: -3.0 + 4.0 * np.sin(2 * TAU * (p - 0.1)), x=4.0, roll=wave(3.0, 0.1, 2, 14.0), **layers({"chest": wave(3.0, 0.3, 2, 6.0)}, {"head": wave(3.0, 0.5, 2, -8.0)}, fan(0.86), ripple(2.0, 2, 0.05), tilt(wave(6.0, 0.2, 2, -46.0)), near(wave(6.0, 0.2, 2, 14.0)), far(wave(6.0, 0.4, 2, 16.0)), arm("near", wave(5.0, 0.0, 1, -34.0), wave(7.0, 0.1, 1, -100.0)), arm("far", wave(5.0, 0.5, 1, -20.0), wave(7.0, 0.6, 1, -84.0)), hands(wave(6.0, 0.1, 2, 10.0)), barb(wave(10.0, 0.1, 2, 24.0)), {"tail1": wave(4.0, 0.3, 2, 6.0)}, flaps(wave(12.0, 0.0, 2, -10.0))))
    # Incede: da élite: l'ingresso del campione: il ventaglio spalancato che ondeggia, il petto alto, e una clava alla volta portata avanti e mostrata, come per dire "questa e' per te".
    made["incede"] = gait(r, 0.66, (0.0, 0.5, 0.75, 0.25), 0.46, 44.0, 17.0, curl=22.0, y=lambda p: 1.0 + 3.6 * np.sin(2 * TAU * (p - 0.1)), x=wave(2.4, 0.2, 2, 2.0), roll=wave(3.0, 0.0, 1, -2.0), **layers({"chest": wave(4.0, 0.3, 1, -4.0)}, {"head": wave(4.0, 0.6, 1, 4.0)}, fan(wave(0.12, 0.45, 2, -0.16)), ripple(3.6, 1, 0.06), tilt(wave(8.0, 0.4, 1, 3.0)), near(wave(6.0, 0.3, 1, -4.0)), far(wave(6.0, 0.7, 1, -4.0)),
                          arm("near", wave(16.0, 0.1, 1, -22.0), wave(20.0, 0.18, 1, -30.0)), arm("far", wave(16.0, 0.6, 1, -18.0), wave(20.0, 0.68, 1, -26.0)), hands(wave(6.0, 0.1, 2)), barb(wave(10.0, 0.2, 2)), {"tail1": wave(4.0, 0.4, 1)}, flaps(wave(11.0, 0.0, 2))))
    # Galoppa: sulle stampelle: butta le clave avanti, TUM, ci pesa sopra e fa volare le quattro zampe fra l'una e l'altra; il ventaglio gli batte dietro come una vela.
    made["galoppa"] = gait(r, 0.46, (0.5, 0.56, 0.62, 0.68), 0.26, 56.0, 20.0, curl=30.0, y="0:6 .07:0 .14:4 .2:16 .27:10 .34:-4 .4:0 .46:6", x="0:4 .08:-2 .2:8 .3:4 .46:4", roll="0:16 .08:22 .2:2 .3:-2 .38:6 .46:16",
                           **layers({"chest": "0:8 .08:14 .2:0 .32:-4 .46:8"}, {"head": "0:-14 .08:-24 .2:-2 .32:-4 .46:-14"}, fan("0:.7 .08:.8 .2:.45 .3:.6 .46:.7", 0.004), tilt("0:-34 .08:-22 .2:-56 .32:-50 .46:-34"), near("0:8 .08:22 .2:-6 .32:4 .46:8"), far("0:10 .08:22 .2:-6 .32:4 .46:10"),
                                    arm("near", "0:-62 .06:-46 .14:-10 .2:34 .28:10 .36:-60 .46:-62", "0:-64 .06:-34 .14:2 .2:54 .28:-10 .36:-86 .46:-64"), arm("far", "0:-54 .06:-40 .14:-4 .2:30 .28:4 .36:-56 .46:-54", "0:-54 .06:-24 .14:8 .2:46 .28:-10 .36:-76 .46:-54"), hands("0:10 .08:-10 .2:26 .32:16 .46:10"), barb("0:14 .08:-14 .22:34 .34:20 .46:14"), {"tail1": "0:0 .08:-8 .22:14 .34:6 .46:0"}, flaps("0:0 .08:14 .2:-26 .32:-6 .46:0", 0.012)))
    # Morde: UN PUGNO SOLO. Il ventaglio si chiude di scatto, clic; la clava si arma dietro e trema; gli occhi sono gia' sul bersaglio; il corpo si raccoglie appena. TAC. Il ventaglio esplode aperto, TOC la bolla, con un passo e tutta la spalla dietro; e lui resta li', immobile, col braccio teso che fuma. Poi lo rimette giu' con calma.
    do("morde", x=".2:-6 .41:-10 .445:26 .52:29 .565:22 .66:25 .86:16 1.1:0", y=".2:-3 .41:-6 .45:-3 .56:-1 .7:-2 1.05:0", roll=".2:-3 .41:-6 .445:12 .52:13 .565:7 .66:10 .9:4 1.08:0", ff_x=".3:0 .4:-4 .445:30 .82:30 .98:0", ff_y=".4:0 .42:7 .45:0 .82:0 .9:8 .98:0", fn_x=".4:0 .445:22 .86:22 1.02:0", fn_y=".4:0 .42:6 .45:0 .86:0 .94:7 1.02:0", hn_x=".44:0 .5:12 .9:12 1.06:0", hn_y=".44:0 .47:5 .5:0 .9:0 .98:6 1.06:0", hf_x=".44:0 .5:12 .92:12 1.08:0", hf_y=".44:0 .47:5 .5:0 .92:0 1.0:6 1.08:0", lid=".2:0 .3:.36 .42:.36 .455:0 .54:0 .565:.7 .62:0",
       *many({"chest": ".2:-8 .41:-14 .445:22 .53:23 .565:15 .66:20 .9:6 1.08:0"}, {"head": ".2:5 .41:10 .445:-22 .53:-22 .565:-30 .66:-19 .9:-4 1.08:0"}, fan(".1:.1 .19:1 .42:1 .455:-.2 .56:-.12 .6:-.24 .8:-.1 1.05:0", 0.002), tilt(".12:-4 .2:8 .41:14 .455:-16 .54:-6 .6:-12 .8:-2 1.05:0"), near(".12:16 .28:26 .42:28 .45:-14 .56:-20 .64:14 .9:10 1.05:0"), far(".1:20 .24:30 .42:32 .45:-12 .56:-18 .66:16 .9:10 1.05:0"),
             arm("near", ".18:26 .36:50 .415:50 .445:-116 .53:-114 .565:-98 .64:-110 .84:-84 1.02:-10 1.12:0", [".18:50 .36:92 .415:92 .445:-118 .53:-115 .565:-88 .64:-108 .84:-74 1.02:-12 1.12:0", ".16~.41:0:4:.034", ".62~.84:0:2.4:.05"], x=".36:-3 .415:-3 .445:22 .66:20 .9:5 1.05:0"), arm("far", ".2:-10 .4:-16 .45:8 .6:6 .9:2 1.05:0", ".2:-16 .4:-22 .45:14 .6:10 .9:2 1.05:0"),
             m.pop("show_near", 0.45, 0.067, 0.067), hands(".2:-10 .41:-16 .46:22 .56:-10 .7:4 .95:0"), {"pad_near": ".2:-8 .41:-12 .45:12 .57:2 .66:8 .95:0", "pad_near_x": ".2:0 .41:-3 .445:7 .66:6 .95:0"}, barb(".2:14 .4:20 .46:-30 .57:20 .7:-8 .95:0"), {"tail1": ".2:4 .41:6 .46:-8 .58:4 .8:0"}, flaps(".2:10 .4:14 .47:-26 .58:14 .75:0", 0.012)))
    # Piomba: si alza in tutta la sua altezza col ventaglio che lo tiene in aria come un paracadute, le due clave alte sopra la testa, e le cala insieme: TUM. Le zampe saltano per il contraccolpo.
    do("piomba", x=".24:-6 .3:-4 .5:4 .7:10 .9:8 1.2:0", y=".22:-9 .28:-8 .4:10 .58:12 .69:-6 .76:3 .84:-3 1.0:-4 1.25:0", roll=".22:7 .28:7 .4:-8 .6:-8 .69:17 .76:11 .84:15 1.0:8 1.25:0", front=".29:0 .35:.9 .62:.9 .69:0", back=".29:0 .36:.9 .64:.9 .7:0", hn_y=".7:0 .74:9 .8:0", hf_y=".7:0 .735:7 .79:0", lid=".22:0 .28:.4 .34:0 .66:0 .69:1 .76:1 .82:0",
       *many({"chest": ".22:7 .28:7 .4:-9 .62:-10 .69:17 .8:12 1.0:7 1.25:0"}, {"head": ".22:-6 .4:8 .62:12 .69:-10 .76:-20 .86:-12 1.05:-4 1.25:0"}, fan(".18:.8 .28:.9 .38:-.2 .62:-.22 .69:.5 .78:.1 .9:.3 1.2:0"), tilt(".2:-16 .28:-18 .42:12 .62:16 .7:-30 .8:-6 .92:-14 1.2:0"), near(".2:12 .36:-16 .6:20 .7:-24 .8:14 1.0:6 1.2:0"), far(".2:12 .36:-16 .6:22 .7:-24 .82:14 1.0:6 1.2:0"),
             arm("near", ".2:18 .28:22 .4:-166 .62:-178 .685:-34 .78:-44 .86:-36 1.05:-16 1.28:0", ".2:26 .28:32 .4:-116 .62:-142 .685:-28 .78:-44 .86:-32 1.05:-12 1.28:0"), arm("far", ".2:14 .28:18 .4:-108 .62:-122 .685:-30 .78:-40 .86:-32 1.05:-14 1.28:0", ".2:20 .28:26 .4:-84 .62:-112 .685:-22 .78:-38 .86:-26 1.05:-8 1.28:0"),
             m.pop("show_near", 0.69, 0.067, 0.067), m.pop("show_far", 0.69, 0.05, 0.067), hands(".2:10 .4:-26 .62:-20 .7:26 .82:-6 1.0:0"), barb(".2:-14 .4:24 .62:30 .7:-34 .84:14 1.0:0"), {"tail1": ".22:-6 .42:12 .62:14 .7:-14 .82:4 1.0:0"}, flaps(".22:10 .4:-26 .62:-20 .71:26 .84:-8 1.05:0", 0.012)))
    # Soffia: lo sguardo del ventaglio: non tocca nessuno. Apre le braccia, il ventaglio si spalanca con tutti gli occhi, freme... e lo butta avanti tutto insieme, come uno schiaffo di vento.
    do("soffia", x=".18:-6 .23:-6 .27:7 .4:6 .8:2 1.0:0", y=".18:3 .23:4 .28:-4 .5:-3 .95:0", roll=".18:-6 .23:-7 .28:6 .5:5 .8:2 1.0:0", lid_near=".1:0 .16:.45 .23:.45 .26:0", lid_far=".1:0 .16:.45 .23:.45 .26:0",
       *many({"chest": ".18:-9 .23:-10 .275:8 .5:7 .85:0"}, {"head": ".18:-7 .23:-8 .28:10 .5:8 .85:0"}, fan(".06:.5 .16:-.26 .24:-.28 .3:-.16 .5:-.24 .7:-.12 1.0:0", 0.004), quiver(0.29, 0.62, 3.0, 0.066), tilt(".07:4 .17:-20 .235:-24 .28:24 .36:15 .52:18 .8:4 1.0:0"), near(".14:-20 .23:-22 .28:24 .52:20 .8:0"), far(".14:-20 .23:-22 .28:26 .52:22 .82:0"),
             arm("near", ".16:22 .23:26 .3:12 .55:14 .9:0", ".16:44 .23:50 .3:26 .55:30 .9:0"), arm("far", ".16:-34 .23:-38 .3:-22 .55:-26 .9:0", ".16:-46 .23:-52 .3:-32 .55:-36 .9:0"), hands(".16:10 .24:14 .29:-34 .5:-28 .85:0"), {"pad_near": ".16:9 .24:10 .3:-6 .8:0", "pad_far": ".16:-9 .24:-10 .3:6 .8:0"}, barb(".16:30 .24:34 .3:-24 .5:-10 .85:0"), {"tail1": ".18:8 .28:-6 .6:0"}, flaps(".18:-16 .28:20 .5:10 .85:0", 0.012)))
    # Posa: la cosa delicata: si inginocchia con le clave aperte ai lati, e le due manine portano una bolla fino a terra; la spingono via con un ditino. Il ventaglio si raccoglie per rispetto.
    do("posa", x=".16:-2 .34:6 .6:6 .85:0", y=".2:-8 .34:-15 .58:-15 .85:0", roll=".2:4 .34:13 .58:13 .85:0", lid=".3:0 .36:.5 .58:.5 .64:0",
       *many({"chest": ".2:6 .34:15 .58:15 .85:0"}, {"head": ".2:4 .34:8 .5:10 .6:0 .85:0"}, fan(".1:.2 .3:.72 .6:.72 .9:0", 0.008), tilt(".2:-10 .34:-22 .6:-22 .9:0"), near(".2:14 .34:26 .52:28 .62:-12 .85:0"), far(".2:14 .34:28 .52:30 .62:-12 .85:0"),
             arm("near", ".2:24 .34:42 .58:42 .88:0", ".2:26 .34:34 .58:34 .88:0"), arm("far", ".2:-40 .34:-62 .58:-62 .88:0", ".2:-34 .34:-46 .58:-46 .88:0"), {"limb_near": ".1:-20 .2:-38 .34:-8 .48:-6 .54:-34 .62:-20 .82:0", "limb_far": ".1:-26 .2:-44 .34:-18 .48:-16 .56:-6 .64:-12 .82:0", "limb_near_y": ".2:4 .34:-6 .5:-6 .8:0", "limb_far_y": ".2:4 .34:-4 .5:-4 .8:0"},
             {"show_orbc1_lungo": "0:0 .118:0 .12:1 .498:1 .5:0"}, barb(".2:-10 .34:-20 .55:16 .8:0"), {"tail1": ".2:-6 .34:-13 .58:-13 .85:0"}, flaps(".2:10 .34:18 .58:16 .85:0", 0.015)))
    # Chiama: l'ingresso del campione: prima una clava, poi l'altra, mostrate alla folla con calma; poi tutte e due larghe, il ventaglio che sboccia e le bolle che girano. Il mento alto.
    do("chiama", x=".2:3 .5:-3 .8:0 1.2:0", y=".12:-4 .3:3 .5:2 .62:-3 .74:4 1.0:4 1.2:0", roll=".12:3 .3:-3 .5:2 .62:3 .76:-5 1.0:-5 1.2:0", lid=".3:0 .36:.5 .54:.5 .6:0 .78:0 .84:1 1.0:1 1.06:0",
       *many({"chest": ".12:4 .3:-5 .5:4 .62:5 .76:-9 1.0:-9 1.2:0"}, {"head": ".12:6 .3:-6 .5:8 .62:6 .78:-14 1.0:-14 1.2:0"}, fan(".12:.3 .3:.5 .6:.85 .72:-.22 1.0:-.22 1.22:0", 0.01), quiver(0.82, 1.02, 2.2, 0.066), tilt(".12:4 .3:-8 .5:8 .62:10 .76:-10 1.0:-8 1.2:0"), near(".14:6 .28:26 .42:20 .54:-8 .7:0 .8:-20 1.0:-18 1.2:0"), far(".14:6 .28:-8 .42:10 .54:26 .7:4 .8:18 1.0:16 1.2:0"),
             arm("near", ".1:12 .26:-66 .42:-62 .58:-14 .74:40 .86:46 1.0:42 1.24:0", ".1:18 .26:-150 .42:-146 .58:-20 .74:118 .86:128 1.0:122 1.24:0"), arm("far", ".26:0 .34:12 .5:-70 .62:-60 .74:-84 .86:-88 1.0:-84 1.24:0", ".26:0 .34:18 .5:-136 .62:-110 .74:-140 .86:-150 1.0:-144 1.24:0"),
             orbit("orba", 0.26, 1.04, 2.5, 34.0, 9.0), orbit("orbb", 0.5, 1.04, 2.0, 32.0, 8.0, 0.25), hands(".2:-10 .5:-16 .74:20 1.0:16 1.2:0"), {"pad_near": ".12:4 .3:-10 .6:0 .76:8 1.0:7 1.2:0"}, barb(".2:-10 .5:14 .76:36 1.0:30 1.2:0"), {"tail1": ".3:4 .6:-4 .78:8 1.0:7 1.2:0"}, flaps(".12:10 .3:-10 .6:12 .78:-24 1.0:-18 1.2:0", 0.02)))
    # Incita: batte il tempo per gli altri: tre colpi di clava per terra, lenti, da tamburo; il ventaglio sventola da una parte all'altra come una bandiera.
    drum = lambda up, down: f".12:{up} .22:{down} .3:{down} .46:{up} .58:{down} .66:{down} .82:{up} .94:{down} 1.02:{down} 1.14:{0.5 * up:.0f} 1.36:0"
    do("incita", x=".12:-3 .22:3 .46:-3 .58:3 .82:-3 .94:3 1.2:0", y=".12:4 .22:-5 .34:-1 .46:4 .58:-5 .7:-1 .82:5 .94:-6 1.06:-1 1.3:0", roll=".12:-3 .22:5 .46:-3 .58:5 .82:-4 .94:6 1.2:0", ff_y=".1:0 .16:8 .22:0 .46:0 .52:8 .58:0 .82:0 .88:10 .94:0", ff_x=".1:0 .22:5 .46:5 .58:9 .82:9 .94:12 1.2:12 1.34:0",
       *many({"chest": ".12:-6 .22:8 .46:-6 .58:8 .82:-8 .94:10 1.2:0"}, {"head": ".12:-5 .22:7 .46:-5 .58:7 .82:-6 .94:8 1.2:0"}, fan(".12:.2 .22:-.1 .46:.2 .58:-.1 .82:.2 .94:-.2 1.3:0", 0.006), tilt(".14:-22 .26:20 .5:-22 .62:20 .86:-24 .98:22 1.12:-6 1.32:0"), near(".12:8 .24:-30 1.0:-28 1.2:0"), far(".12:8 .24:14 .46:-26 .7:16 .9:-26 1.2:0"),
             arm("near", drum(-64, -8), drum(-84, -8)), arm("far", drum(-14, 4), drum(-24, 6)), hands(".12:-20 .24:10 .46:-20 .6:10 .82:-20 .96:10 1.2:0"), barb(".12:16 .24:-18 .46:16 .6:-18 .82:16 .96:-20 1.2:0"), {"tail1": ".14:5 .24:-6 .48:5 .6:-6 .84:6 .96:-7 1.2:0"}, flaps(".14:-14 .24:18 .48:-14 .6:18 .84:-14 .96:20 1.2:0", 0.015)))
    # Colpito: il campione incassa: gli occhi e la testa scattano, il ventaglio si accartoccia tutto da una parte, un ginocchio cede e si appoggia alla clava per non cadere; poi si tira su e riapre le penne una alla volta.
    do("colpito", 0.95, x=".05:-7 .15:-17 .3:-15 .5:-6 .72:0", y=".05:1 .15:-9 .3:-12 .5:-6 .72:0", roll=".05:-7 .14:-17 .3:-13 .5:-4 .72:0", ff_x=".08:0 .16:-14 .56:-14 .7:0", ff_y=".08:0 .12:8 .16:0 .56:0 .63:7 .7:0", lid_near=".03:1 .3:1 .36:.4 .56:.3 .64:0", lid_far=".03:1 .4:1 .46:.4 .6:.3 .68:0",
       *many({"chest": ".05:-10 .14:-20 .3:-6 .44:10 .6:6 .8:0"}, {"head": ".04:-20 .12:-24 .26:14 .4:18 .56:8 .76:0"}, fan(".05:.3 .14:1 .34:.95 .5:.7 .84:0", 0.014, 1), tilt(".05:14 .14:34 .26:-22 .4:-34 .58:-14 .8:0"), near(".05:-34 .12:-44 .24:26 .36:34 .52:-10 .66:6 .8:0"), far(".05:-38 .13:-34 .26:34 .4:20 .54:-12 .68:6 .82:0"),
             arm("near", ".06:30 .15:46 .28:20 .46:14 .7:0", ".06:50 .15:76 .28:30 .46:22 .7:0"), arm("far", ".06:-50 .14:-84 .28:-8 .46:-2 .7:0", ".06:-60 .14:-120 .28:4 .46:6 .7:0"), hands(".05:-34 .14:-44 .3:12 .5:4 .7:0"), {"pad_near": ".06:-12 .15:-14 .32:8 .6:0", "pad_far": ".06:12 .15:14 .32:-6 .6:0"}, barb(".05:36 .14:44 .3:-26 .46:16 .7:0"), {"tail1": ".06:8 .16:14 .32:-8 .55:0"}, flaps(".06:-24 .16:-30 .32:20 .5:-6 .75:0", 0.012)))
    # Schiva: il torero: non si piega: un passo di lato secco, il ventaglio chiuso gli passa davanti come una cappa, e quando si riapre lui e' gia' dall'altra parte.
    do("schiva", x=".04:3 .13:-15 .3:-15 .42:-4 .54:0", y=".04:-4 .08:3 .14:-3 .3:-2 .4:2 .54:0", roll=".05:4 .13:-3 .3:3 .54:0", front=".04:0 .06:.9 .11:.9 .14:0 .31:0 .34:.9 .4:.9 .44:0", back=".05:0 .07:.9 .12:.9 .15:0 .32:0 .35:.9 .41:.9 .45:0", lid=".06:0 .1:.5 .28:.5 .34:0",
       *many({"chest": ".05:6 .13:-8 .28:-10 .4:4 .54:0"}, {"head": ".05:4 .13:8 .28:10 .42:-6 .54:0"}, fan(".05:.4 .12:1 .24:.9 .36:-.26 .54:0", 0.002), tilt(".05:-16 .13:64 .2:58 .34:-14 .44:4 .54:0"), near(".05:-6 .14:22 .28:24 .4:-8 .54:0"), far(".05:-6 .14:26 .28:28 .4:-8 .54:0"),
             arm("near", ".13:-34 .28:-30 .42:6 .54:0", ".13:-70 .28:-64 .42:10 .54:0"), arm("far", ".13:22 .28:20 .42:-14 .54:0", ".13:34 .28:30 .42:-20 .54:0"), hands(".13:14 .28:12 .4:-10 .52:0"), barb(".12:-26 .28:-10 .4:22 .52:0"), {"tail1": ".12:8 .3:6 .42:-6 .54:0"}, flaps(".12:20 .24:-10 .4:-20 .52:0", 0.006)))
    # Torna indietro: arretra senza voltarsi e senza fretta, a passetti di tutte e quattro le zampe; una clava tesa avanti che dice: resta li'.
    do("balza", x="0:9 .12:3 .24:-3 .4:-4 .58:0", y="0:-4 .08:1 .16:-2 .24:1 .32:-3 .42:-4 .54:0", roll="0:8 .14:-4 .3:-5 .44:2 .6:0", ff_y="0:0 .04:9 .09:0 .2:0 .25:8 .3:0", hf_y=".06:0 .11:8 .16:0 .26:0 .31:7 .36:0", fn_y=".03:0 .08:9 .13:0 .23:0 .28:8 .33:0", hn_y="0:0 .02:8 .06:0 .17:0 .22:8 .27:0", ff_x="0:-9 .09:4 .2:-3 .3:3 .5:0", hf_x="0:-9 .06:-9 .16:4 .26:-3 .36:3 .52:0", fn_x="0:-9 .03:-9 .13:4 .23:-3 .33:3 .5:0", hn_x="0:-9 .06:3 .17:-3 .27:3 .5:0",
       *many({"chest": "0:10 .12:-6 .34:-7 .5:3 .62:0"}, {"head": "0:-4 .12:8 .34:8 .5:-4 .62:0"}, fan("0:.7 .14:.2 .3:.3 .46:-.12 .62:0", 0.006), tilt("0:-26 .12:10 .22:-4 .32:8 .46:-6 .6:0"), near("0:4 .12:22 .36:22 .52:-4 .64:0"), far("0:4 .12:24 .36:24 .52:-4 .64:0"),
             arm("near", "0:14 .14:8 .4:6 .58:0", "0:22 .14:14 .4:10 .58:0"), arm("far", "0:-60 .12:-84 .36:-80 .5:-20 .64:0", "0:-70 .12:-98 .2:-90 .28:-100 .36:-92 .5:-24 .64:0"), hands("0:-12 .14:8 .36:6 .56:0"), barb("0:-16 .12:22 .3:10 .5:-10 .62:0"), {"tail1": "0:-4 .14:8 .36:6 .56:0"}, flaps("0:14 .14:-16 .3:8 .46:-10 .6:0", 0.01)))
    # Cade: non vuole cadere. Il ventaglio si chiude penna dopo penna, un ginocchio va, si aggrappa alla clava piantata in terra... la clava scivola, e crolla di fianco come una statua. La testa batte, gli occhi si afflosciano, e il ventaglio gli scende addosso per ultimo.
    do("cade", x=".08:-3 .2:3 .34:5 .46:8 .6:16 1.0:16", y=".08:2 .2:-7 .34:-11 .46:-6 1.0:0", roll=".08:-5 .2:7 .34:10 .44:20 .56:90 .64:83 .72:89 1.0:88", tumble=".38:0 .52:1 1.0:1", front=".38:0 .48:1 1.0:1", back=".38:0 .48:1 1.0:1", ff_x=".1:0 .18:-9 .34:-9 .4:0", lid_near=".06:.6 .14:.2 .24:.5 .34:.3 .48:.7 .56:1 1.0:1", lid_far=".06:.6 .14:.3 .26:.6 .36:.4 .46:.8 .54:1 1.0:1",
       *many({"chest": ".08:-8 .2:12 .34:16 .46:6 .57:-30 .66:-16 .76:-29 1.0:-28"}, {"head": ".08:-14 .2:14 .34:6 .46:-10 .57:52 .66:22 .76:45 1.0:44"}, fan(".06:-.1 .16:.4 .34:.8 .46:.7 .6:.55 .7:.95 .84:1 .92:1", 0.008, 1), tilt(".08:-14 .2:10 .34:-20 .46:-34 .58:-40 .72:30 .82:66 .89:58 .96:62 1.0:62"), near(".06:-24 .18:22 .3:30 .44:-14 .57:40 .67:8 .78:26 1.0:25", ".06:-24 .18:22 .3:30 .44:-14 .57:50 .67:14 .78:38 1.0:36"), far(".06:-26 .2:26 .32:18 .46:-16 .57:0 .68:-30 .8:-15 1.0:-17", ".06:-26 .2:26 .32:18 .46:-16 .57:26 .68:-8 .8:6 1.0:4"),
             arm("near", ".08:20 .22:-44 .34:-40 .42:-24 .56:-88 .66:-62 .76:-74 1.0:-73", ".08:34 .22:-10 .34:-6 .42:20 .56:-160 .66:-101 .78:-124 1.0:-122"), arm("far", ".08:-24 .22:10 .36:14 .5:-60 .6:-120 .7:-110 .8:-119 1.0:-118", ".08:-30 .22:16 .36:20 .5:-80 .6:-208 .7:-188 .8:-204 1.0:-203"), hands(".08:-30 .24:14 .4:0 .48:-70 .56:-134 .7:-122 .84:-132 .94:-130"), {"pad_near": ".08:-8 .24:6 .56:-10 .68:4 .8:0", "pad_far": ".08:8 .24:-6 .44:-10 .57:-84 1.0:-82"}, barb(".08:26 .22:-20 .4:14 .57:-40 .7:10 .84:-6 .92:-4"), {"tail1": ".08:6 .24:-6 .5:10 .6:-14 .72:6 .84:0"}, flaps(".08:-16 .24:14 .5:-20 .62:24 .74:-4 .88:8 .92:8", 0.012)))
    # Si rialza: un occhio si apre e si guarda intorno: mi hanno visto? Pianta una clava, poi l'altra, si solleva a braccia; raddrizza le spalle, e SBAM, il ventaglio si riapre tutto: non e' successo niente.
    do("si_rialza", 1.45, x="0:16 .3:16 .56:10 .8:4 1.0:0", y="0:0 .5:0 .72:-8 .86:-11 1.0:-6 1.1:3 1.24:0", roll="0:88 .3:88 .46:66 .54:70 .72:20 .82:12 .96:9 1.08:-5 1.22:0", tumble="0:1 .5:1 .72:0", front="0:1 .5:1 .7:0", back="0:1 .5:1 .7:0", lid_near="0:1 .12:1 .17:.1 .5:.1 .7:.4 .94:.3 1.02:0 1.2:0 1.25:1 1.32:0", lid_far="0:1 .3:1 .36:.2 .5:.2 .7:.5 .94:.4 1.02:0 1.2:0 1.25:1 1.32:0",
       *many({"chest": "0:-28 .3:-28 .48:-10 .6:4 .74:16 .9:18 1.08:-8 1.24:0"}, {"head": "0:44 .2:44 .32:0 .5:-8 .74:10 .9:14 1.06:-8 1.24:0"}, fan("0:1 .4:1 .6:.8 .8:.95 .98:1 1.06:-.26 1.2:-.2 1.36:0", 0.002), tilt("0:62 .3:62 .46:20 .62:-6 .8:-24 .98:-14 1.07:10 1.18:-8 1.34:0"), near("0:25 .14:25 .24:-20 .34:10 .46:-10 .7:16 .92:12 1.06:-16 1.24:0", "0:36 .14:36 .24:-16 .34:20 .46:-10 .7:16 .92:12 1.06:-16 1.24:0"), far("0:-17 .32:-17 .42:-22 .54:14 .72:14 .92:12 1.06:-14 1.24:0", "0:4 .32:4 .42:-14 .54:14 .72:14 .92:12 1.06:-14 1.24:0"),
             arm("near", "0:-73 .24:-73 .4:-76 .54:-64 .72:-30 .9:-14 1.06:20 1.2:6 1.36:0", "0:-122 .24:-122 .4:-124 .54:-84 .72:-12 .9:-4 1.06:36 1.2:10 1.36:0"), arm("far", "0:-118 .3:-118 .5:-90 .66:-44 .8:-10 .94:4 1.06:-26 1.2:-8 1.36:0", "0:-203 .3:-203 .5:-120 .66:-40 .8:4 .94:14 1.06:-40 1.2:-10 1.36:0"), hands("0:-130 .3:-130 .44:-120 .6:-20 .74:12 .94:10 1.06:-20 1.24:0"), {"pad_near": ".7:0 .84:-8 .98:-10 1.07:12 1.22:0", "pad_far": "0:-82 .3:-82 .56:-20 .7:0 .84:8 .98:10 1.07:-12 1.22:0"}, barb("0:-4 .24:-4 .4:16 .7:-20 .92:-14 1.06:36 1.26:0"), {"tail1": "0:0 .4:0 .54:8 .74:-8 1.0:-6 1.1:8 1.28:0"}, flaps("0:8 .4:8 .56:-12 .76:14 1.0:10 1.1:-24 1.3:0", 0.012)))
    # Stanco: le clave a terra, ci si appoggia sopra come su due bastoni; il ventaglio mezzo chiuso gli pende dietro; prova a riaprirlo, regge un attimo, e ricasca.
    do("stanco", 4.0, loop=True, x=[2.0, wave(1.0, 0.0, 1)], y=[wave(2.2, 0.0, 3, -13.0), "0:0 1.9:0 2.3:5 2.8:4 3.1:-2 3.5:0 4.0:0"], roll=[7.0, "0:0 1.9:0 2.3:-4 2.8:-3 3.1:3 3.5:0 4.0:0"], lid_near="0:.5 .9:.62 1.8:.5 2.2:.15 2.8:.2 3.1:1 3.5:.7 4.0:.5", lid_far="0:.6 .8:1 1.4:1 1.7:.6 2.2:.2 2.8:.3 3.1:1 3.6:.8 4.0:.6",
       *many({"chest": [lambda p: 15.0 - 5.0 * np.sin(TAU * 3 * p), "0:0 1.9:0 2.3:-10 2.8:-8 3.1:5 3.5:0 4.0:0"]}, {"head": [wave(3.0, 0.1, 3, 11.0), "0:0 1.9:0 2.3:-14 2.8:-10 3.1:6 3.5:0 4.0:0"]}, fan("0:.84 1.9:.84 2.3:.2 2.7:.26 3.0:.95 3.3:.8 4.0:.84", 0.02), ripple(1.4, 3, 0.04), tilt("0:-44 1.9:-46 2.35:-10 2.75:-14 3.05:-58 3.3:-40 3.6:-46 4.0:-44"), near("0:30 .9:38 1.8:32 2.25:-4 2.8:4 3.12:46 3.5:34 4.0:30"), far("0:-14 .8:-34 1.7:-24 2.25:8 2.8:2 3.12:-40 3.6:-22 4.0:-14"),
             arm("near", ["0:8 1.9:8 2.3:4 2.8:5 3.1:12 4.0:8", wave(2.0, 0.5, 3, -20.0)], ["0:0 4.0:0", wave(3.0, 0.5, 3, -14.0)]), arm("far", [wave(2.0, 0.5, 3, -24.0)], [wave(3.0, 0.5, 3, -12.0)]), hands(wave(5.0, 0.2, 3, 16.0)), {"pad_near": wave(3.0, 0.1, 3, 6.0), "pad_far": wave(3.0, 0.1, 3, -6.0)}, barb(wave(4.0, 0.2, 3, -28.0)), {"tail1": wave(2.0, 0.2, 3, -8.0)}, flaps(wave(5.0, 0.0, 3, 16.0))))
    # Impaurito: tutto il contrario di prima: il ventaglio e' uno stecchino, gli occhi tirati giu' fra le spalle, le clave strette davanti alla pancia, le zampe che battono. A meta' ci prova, apre il ventaglio di scatto: buu! e lo richiude subito.
    do("teme", 1.6, loop=True, x=[shake(0.9), -8.0], y=[-10.0, "0:0 .7:0 .8:7 .98:7 1.1:-2 1.3:0 1.6:0"], roll=[-6.0, "0:0 .7:0 .8:4 .98:4 1.1:-3 1.3:0 1.6:0"], lid_near="0:.75 .7:.75 .78:0 1.0:0 1.08:1 1.3:1 1.42:.75 1.6:.75", lid_far="0:.75 .7:.75 .78:0 1.0:0 1.08:1 1.24:1 1.36:.75 1.6:.75",
       *many({"chest": [9.0, shake(0.7, 1.0), "0:0 .7:0 .8:-12 .98:-12 1.1:3 1.3:0 1.6:0"]}, {"head": [8.0, shake(0.9, 2.0)], "head_y": "0:-7 .7:-7 .8:0 .98:0 1.1:-8 1.6:-7", "eye_near_y": "0:-15 .7:-15 .79:0 .98:0 1.09:-17 1.6:-15", "eye_far_y": "0:-15 .7:-15 .79:0 .98:0 1.09:-17 1.6:-15"}, fan("0:1 .7:1 .79:-.2 .98:-.24 1.09:1 1.6:1", 0.002), {ray: shake(1.3, k * 1.7) for k, ray in enumerate(RAYS)}, tilt(["0:10 .7:10 .8:-6 .98:-6 1.1:14 1.3:10 1.6:10", shake(1.0, 0.5)]), {"eye_near": "0:-8 .7:-8 .8:6 .98:6 1.1:-10 1.6:-8", "ball_near": "0:16 .7:16 .8:6 .98:6 1.1:18 1.6:16", "eye_far": "0:-6 .7:-6 .8:-4 .98:-4 1.1:-8 1.6:-6", "ball_far": "0:14 .7:14 .8:-4 .98:-4 1.1:16 1.6:14"},
             arm("near", ["0:-16 .7:-16 .8:10 .98:10 1.1:-18 1.6:-16", shake(1.2)], ["0:-34 .7:-34 .8:24 .98:24 1.1:-38 1.6:-34", shake(1.4)]), arm("far", ["0:16 .7:16 .8:-30 .98:-30 1.1:18 1.6:16", shake(1.2, 1.5)], ["0:40 .7:40 .8:-40 .98:-40 1.1:42 1.6:40", shake(1.4, 1.5)]), hands([-12.0, shake(4.0)]), {"pad_near": [-8.0, shake(1.0)], "pad_far": [8.0, shake(1.0)]}, barb([-16.0, shake(5.0)]), {"tail1": [-6.0, shake(0.8)]}, flaps([14.0, shake(4.0, 1.0)]), {"fn_x": shake(1.2, 1.0), "ff_x": [shake(1.2, 2.0), -5.0], "hn_x": [shake(1.0, 3.0), 4.0]}))
    # Pronto: immobile. Si muovono solo gli occhi del ventaglio, un'onda lenta; la clava vicina e' gia' armata e vibra piano, e le bolle le girano attorno; gli occhi puntano e non sbattono mai.
    spin = lambda name, turns, wide, tall, late=0.0: {**{f"show_{name}{k}_{axis}": (lambda p, a=axis: wide * np.cos(TAU * (turns * p + late)) if a == "x" else -tall * np.sin(TAU * (turns * p + late))) for k in (1, 2) for axis in "xy"},
                                                      f"show_{name}1_lungo": lambda p: (np.sin(TAU * (turns * p + late)) >= 0) * 1.0, f"show_{name}2_lungo": lambda p: (np.sin(TAU * (turns * p + late)) < 0) * 1.0}
    do("pronto", 1.4, loop=True, x=2.0, y=lambda p: -6.0 + 1.2 * np.sin(TAU * p), roll=3.0, lid=0.26,
       *many({"chest": wave(1.6, 0.1, 1, 6.0)}, {"head": wave(1.5, 0.3, 1, 4.0)}, fan(-0.1), ripple(6.0, 1, 0.09), tilt(wave(2.5, 0.2, 1, 4.0)), near(wave(2.0, 0.1, 1, 20.0)), far(wave(2.0, 0.3, 1, 22.0)), arm("near", wave(2.0, 0.0, 1, 34.0), [wave(3.0, 0.1, 1, 70.0), shake(0.8, 0.0, 14)]), arm("far", wave(3.0, 0.4, 1, -30.0), wave(4.0, 0.5, 1, -62.0)), spin("orba", 1, 27.0, 9.0), hands(wave(5.0, 0.2, 2, -8.0)), barb(wave(5.0, 0.2, 1, -8.0)), {"tail1": wave(1.5, 0.3, 1)}, flaps(wave(7.0, 0.0, 1))))
    # Contento: ride con le spalle: le clave appoggiate ai fianchi, le due manine che applaudono svelte svelte, le penne che frullano.
    clap = lambda one, two: " ".join(f"{0.07 + 0.075 * k:.3f}:{(one if k % 2 else two)}" for k in range(7)) + " .62:0"
    do("esulta", y=".07:3 .14:-2 .22:4 .3:-2 .38:4 .46:-2 .54:1 .63:0", roll=".1:-3 .5:-3 .63:0", lid=".08:0 .13:1 .46:1 .53:0",
       *many({"chest": ".07:-4 .14:3 .22:-5 .3:3 .38:-5 .46:2 .6:0"}, {"head": ".07:-8 .14:-2 .22:-10 .3:-3 .38:-10 .46:-2 .6:0"}, fan(".08:-.18 .5:-.18 .62:0", 0.003), quiver(0.1, 0.54, 4.6, 0.075), tilt(".08:6 .16:-6 .24:6 .32:-6 .4:6 .5:-3 .62:0"), near(".1:-16 .24:-6 .36:-16 .5:-4 .62:0"), far(".1:12 .24:4 .36:14 .5:2 .62:0"), {"limb_near": clap(-14, -46), "limb_far": clap(-34, -2)},
             arm("near", ".1:24 .5:22 .62:0", ".1:-22 .5:-20 .62:0"), arm("far", ".1:-30 .5:-28 .62:0", ".1:20 .5:18 .62:0"), {"pad_near_y": ".07:5 .14:0 .22:5 .3:0 .38:5 .46:0", "pad_far_y": ".07:5 .14:0 .22:5 .3:0 .38:5 .46:0"}, barb(".08:26 .18:6 .28:26 .38:6 .48:20 .6:0"), {"tail1": ".08:4 .16:-3 .24:4 .32:-3 .4:4 .5:0"}, flaps(".08:-14 .16:12 .24:-14 .32:12 .4:-14 .5:0", 0.008)))
    # Vinto: niente salti: alza una clava sola verso il cielo, piano, fino in cima; il ventaglio sboccia una penna alla volta attorno a lei; resta. Poi abbassa la testa: grazie, grazie.
    do("trionfa", x=".14:2 .4:-2 .8:3 1.05:0", y=".14:-6 .36:4 .66:4 .82:-4 .92:-4 1.08:0", roll=".14:4 .36:-4 .66:-4 .82:7 .92:7 1.08:0", lid=".3:0 .38:.5 .62:.5 .74:1 .94:1 1.0:0",
       *many({"chest": ".14:6 .38:-8 .66:-8 .82:14 .92:14 1.08:0"}, {"head": ".14:8 .38:-12 .66:-12 .82:16 .92:16 1.08:0"}, fan(".12:1 .2:1 .4:-.28 .68:-.26 .84:.3 1.0:0", 0.022), tilt(".14:-10 .4:4 .66:2 .82:-14 .92:-12 1.08:0"), near(".14:12 .34:-20 .66:-16 .82:24 .92:22 1.08:0"), far(".14:12 .36:-10 .66:-6 .82:24 .92:22 1.08:0"),
             arm("near", ".14:22 .24:-50 .4:-180 .66:-176 .82:-70 1.0:-10 1.09:0", ".14:30 .24:-60 .4:-146 .52:-136 .66:-146 .82:-90 1.0:-14 1.09:0", x=".24:0 .4:-8 .66:-8 .84:0"), arm("far", ".14:8 .4:-22 .66:-22 .82:26 .94:24 1.08:0", ".14:14 .4:-50 .66:-50 .82:74 .94:70 1.08:0"), orbit("orba", 0.36, 0.78, 2.0, 34.0, 9.0), hands(".14:10 .4:-20 .66:-18 .82:12 1.02:0"), {"pad_near": ".14:4 .4:-14 .66:-14 .82:2 1.02:0"}, barb(".14:-12 .4:30 .66:26 .82:-20 1.02:0"), {"tail1": ".14:-4 .4:7 .66:6 .82:-7 1.02:0"}, flaps(".14:12 .38:-22 .66:-16 .82:16 1.02:0", 0.015)))
    # Sussulta: il ventaglio gli scoppia aperto da solo, FLOP, le clave su; poi si accorge che non era niente, e lo richiude piano guardando di lato, imbarazzato.
    do("sussulta", x=".05:-7 .2:-6 .5:0", y=".05:6 .12:-3 .24:-2 .5:0", roll=".05:-6 .16:-3 .4:2 .54:0", lid=".12:0 .16:1 .2:0 .36:0 .4:.6 .5:.4 .56:0",
       *many({"chest": ".05:-11 .16:-6 .32:4 .52:0"}, {"head": ".05:-14 .14:-6 .3:8 .44:6 .56:0"}, fan(".05:-.32 .16:-.28 .24:-.2 .42:.62 .56:0", 0.001), quiver(0.07, 0.24, 3.4, 0.066), tilt(".05:-20 .13:4 .24:-4 .42:-12 .56:0"), near(".05:-20 .16:-24 .28:24 .42:30 .56:0"), far(".05:24 .16:20 .28:-22 .42:-26 .56:0"),
             arm("near", ".06:36 .16:30 .34:4 .54:0", ".06:84 .16:72 .34:8 .54:0"), arm("far", ".06:-54 .16:-46 .34:4 .54:0", ".06:-96 .16:-84 .34:8 .54:0"), hands(".05:-40 .16:-30 .32:-6 .42:-14 .54:0"), {"pad_near": ".05:10 .2:4 .4:-5 .54:0", "pad_far": ".05:-10 .2:-4 .4:5 .54:0"}, barb(".05:44 .14:20 .3:-14 .54:0"), {"tail1": ".05:10 .18:-4 .4:0"}, flaps(".05:-30 .16:14 .32:-4 .52:0", 0.008)))
    for name, line in made["cade"]["tracks"].items():      # da svenuto il ventaglio resta chiuso, e tutto il molle resta dov'e' caduto
        if name.startswith(("ray", "limb", "flap", "barb")):
            line[-6:] = line[-7]
    m.tuck(shell, made["cade"], hangs, ".38:0 .48:1 1.0:1")
    m.tuck(shell, made["si_rialza"], hangs, "0:1 .5:1 .7:0")
    m.tuck(shell, made["piomba"], hangs, ".29:0 .35:.95 .62:.95 .69:0")
    for title, clip in made.items():
        when, above = {"cade": (".4:0 .54:1 1.0:1", [(0, 0), (.5, 14), (.56, 2), (.62, 7), (.7, 3), (1, 3)]), "si_rialza": ("0:1 .52:1 .7:0", [(0, 3), (.4, 3), (.7, 8)])}.get(title, (None, None))
        m.ground(shell, clip, hull, hangs, r.legs, FEELERS, ("lid_near", "lid_far"), when, above, most=1.36 if clip.get("stride") else 1.22, top=1.34)
    for clip in made.values():                               # gli occhi sono piatti in cima: la palpebra appena calata non deve sporgere come un coperchio
        for lid in ("lid_near", "lid_far"):
            down, wide = (clip["tracks"].get(f"{lid}.{how}") for how in ("lungo", "largo"))
            if down is not None and wide is not None:
                clip["tracks"][f"{lid}.largo"] = (1.0 + wide) * np.clip(0.8 + 0.35 * np.asarray(down, float), 0.8, 1.0) - 1.0
    return made
