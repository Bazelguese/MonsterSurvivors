"""I gesti di Tifoclo: meta' uccello e meta' vento. La tromba d'aria fa quello che per gli altri fanno le zampe: spinge,
si gonfia, si pianta a terra come una trivella, si sgonfia. Le otto penne si muovono una per una."""

import numpy as np

from rig_bird import act
from rig_bird_needle import circle
from rig_four import curve
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import RATE

TAU = 2 * np.pi
FEATHERS = ("f1", "f2", "f3", "f4", "f5")
FRONT = ("g1", "g2", "g3")


def ring(clip, much, times, start, end):
    """Un'onda che gira per tutta la corona di penne, una dopo l'altra."""
    t = clip["tracks"]
    at = np.arange(len(t["body.x"])) / RATE
    on = np.clip((at - start) / 0.12, 0, 1) * np.clip((end - at) / 0.18, 0, 1)
    for i, bone in enumerate(FRONT[::-1] + FEATHERS):
        t[f"{bone}.giro"] = t[f"{bone}.giro"] + on * much * np.sin(TAU * (at * times - i / 8.0))
    return clip


def plain(clip, stride=None):
    del clip["beats"]
    if stride:
        clip["stride"] = stride
    return clip


def own(b):
    do = lambda *a, **how: act(b, *a, **how)
    made = {}
    # Nella partita: steso, le penne indietro, la tromba d'aria lo spinge da dietro.
    made["sfreccia"] = plain(do(0.6, (), 3.0, ".15:2 .45:-2", "0:32 .3:35", flap=0.8, rate=1.5, lift=16.0, head=-24.0, thrust=4.0, crest=-18.0, lid=0.2, spin=1.9, trail=26.0, loop=True), 560.0)
    # Da elite, che va a 1,6 unita' al secondo grande 2,8 (146 pixel del disegno): una tromba d'aria che ti ha visto. Avanza dritta,
    # pendola larga da una parte all'altra e si trascina dietro la punta; le penne sono tutte aperte, a raggiera, e le corre in mezzo il vento.
    made["incede"] = plain(do(1.3, (), "0:-3 .32:5 .65:3 .97:-5", "0:3 .32:-4 .65:3 .97:-4", "0:-3 .32:9 .65:11 .97:-1", flap=0.45, rate=1.1, lift="0:20 .32:12 .65:20 .97:12", head="0:5 .32:-7 .65:-9 .97:3", thrust="0:0 .4:3 .8:1", crest="0:9 .4:-4 .8:6", lid=0.25, spin=2.0, sink="0:-.12 .32:-.03 .65:-.12 .97:-.03", trail="0:26 .32:-6 .65:-14 .97:20", loop=True), 190.0)
    ring(made["incede"], 7.0, 1.0 / 1.3 * 2.0, -1.0, 9.0)
    # Una trivella: si pianta a terra dritto, scava girando, e risale.
    made["posa"] = do(1.15, (0.24, 0.34, 0.5, 0.95), ".2:-2 .36:3 .64:3 .95:0", ".2:12 .36:-23 .46:-20 .56:-24 .66:-22 .86:10 1.02:0", ".2:-10 .36:-13 .5:-9 .66:-13 .86:4 1.0:0", flap=[(0, 1), (0.36, 0.5), (0.66, 0.5), (0.8, 1.4), (1.15, 1)], lift=".2:-16 .36:40 .66:42 .84:-18 1.0:0", rate=[(0, 1), (0.36, 1.8), (0.68, 1.8), (1.15, 1)],
                      head=".2:-4 .36:22 .46:17 .56:23 .66:20 .86:-5 1.0:0", lid=".3:0 .38:.45 .62:.45 .78:0", crest=".36:12 .66:10 .9:0", spin=[(0, 1), (0.3, 2.4), (0.4, 3.6), (0.66, 3.6), (0.9, 1.4), (1.15, 1)], sink=".2:-.1 .36:.55 .46:.46 .56:.58 .66:.55 .84:-.14 1.0:0", trail=".2:8 .36:0")
    # Colpito: il vento si scompone, la tromba d'aria sbanda e si accorcia, le penne si arruffano.
    made["colpito"] = plain(do(0.7, (), ".07:-16 .25:-9 .48:1 .6:0", ".07:3 .2:-17 .36:4 .52:0", ".07:-26 .22:15 .37:-8 .52:2 .62:0", flap=[(0, 1), (0.06, 0.2), (0.2, 0.3), (0.34, 1.7), (0.7, 1)], lift=".07:46 .2:-34 .36:16 .56:0", rate=[(0, 1), (0.3, 1.5), (0.7, 1)], head=".06:20 .2:-14 .35:7 .5:-3 .62:0", lid=".04:1 .34:1 .45:0",
                               crest=".08:26 .24:-14 .42:6 .6:0", spin=[(0, 1), (0.1, 3.2), (0.35, 2.4), (0.7, 1)], sink=".07:.05 .2:.42 .36:-.12 .52:.04 .62:0", trail=".08:-34 .22:38 .38:-16 .52:5 .62:0"))
    ring(made["colpito"], 16.0, 5.0, 0.04, 0.6)
    # Schiva: si sgonfia di colpo, il colpo gli passa sopra, e si riforma.
    made["schiva"] = do(0.55, (0.13, 0.36), ".12:-13 .26:-8 .38:1 .48:0", ".04:3 .14:-38 .24:-34 .36:8 .47:0", ".13:12 .24:14 .36:-9 .48:0", flap=[(0, 1), (0.05, 0.4), (0.24, 0.4), (0.34, 1.6), (0.55, 1)], lift=".04:14 .13:-40 .24:-38 .36:26 .5:0", rate=[(0, 1), (0.15, 1.7), (0.55, 1)], head=".13:4 .24:2 .37:-7 .5:0", lid=".05:.5 .24:.45 .36:0", crest=".13:-20 .24:-18 .37:14 .5:0",
                        spin=[(0, 1), (0.13, 3.0), (0.36, 2.6), (0.55, 1)], sink=".03:-.05 .14:.85 .24:.8 .36:-.16 .47:.03 .52:0", trail=".13:14 .36:-10 .5:0")
    # Stanco: la tromba d'aria perde i colpi, si accorcia e lo lascia scendere; le penne pendono.
    made["stanco"] = plain(do(2.4, (), "0:0 .6:-2 1.2:0 1.8:2", "0:-12 .45:-9 .95:-24 1.2:-11 1.65:-9 2.12:-22 2.26:-16", "0:8 .6:6 .95:12 1.2:5 1.8:7 2.12:12", flap=[(0, 0.9), (0.95, 0.5), (1.15, 1.2), (2.12, 0.5), (2.4, 0.9)], lift="0:-28 .95:-36 1.18:-18 1.7:-28 2.12:-36", rate=0.8, head="0:14 .5:12 .97:21 1.2:10 1.7:14 2.12:20",
                              lid="0:.42 .85:.42 .97:1 1.12:1 1.26:.42 2.0:.42 2.12:1 2.18:1 2.3:.42", crest=-20.0, spin=[(0, 0.7), (0.95, 0.3), (1.15, 1.6), (1.6, 0.7), (2.12, 0.3), (2.26, 1.3), (2.4, 0.7)], sink="0:.2 .45:.14 .95:.42 1.2:.16 1.65:.14 2.12:.4 2.27:.26", trail="0:6 .95:10 1.2:-2 1.7:6 2.12:10", loop=True))
    # Pronto: basso e teso, la tromba d'aria gia' tirata indietro come una molla.
    made["pronto"] = plain(do(1.2, (), "0:-4 .3:-2 .6:-4 .9:-2", "0:-7 .3:-9 .6:-7 .9:-9", "0:15 .3:17 .6:15 .9:17", flap=0.45, lift=30.0, rate=1.5, head=-13.0, thrust=3.0, lid=0.34, crest=-14.0, spin=2.2, sink="0:.1 .3:.14 .6:.1 .9:.14", trail="0:16 .3:20 .6:16 .9:20", loop=True))
    made["trionfa"] = ring(plain(do(TRIUMPH, (), 0.0, ".09:-10 .21:6 .34:4 .53:-10 .66:18 .8:15 .97:-8 1.06:1", ".09:5 .21:-12 .36:3 .53:6 .66:-16 .8:-13 .97:5", flap=[(0, 1), (0.09, 0.4), (0.21, 0.6), (0.97, 0.7), (TRIUMPH, 1)], lift=".09:-28 .21:38 .36:12 .53:-34 .66:46 .8:42 .97:-14", rate=1.35, head=".09:9 .21:-14 .53:11 .66:-22 .8:-19 .97:7",
                                    lid=".12:.4 .18:1 .36:1 .46:0 .6:1 .84:1 .93:0", crest=".09:-12 .21:22 .53:-12 .66:24 .97:-8", spin=[(0, 1), (0.21, 2.4), (0.66, 3.2), (TRIUMPH, 1)], sink=".09:.18 .21:-.14 .36:0 .53:.24 .66:-.34 .8:-.28 .97:.16 1.06:-.02", trail=".09:6 .23:-12 .42:8 .68:-14 .9:6 1.05:0")), 20.0, 3.0, 0.56, 1.08)
    # Fermo: ondeggia sul suo vento come una barca all'ancora; ogni tanto una folata gli passa fra le penne.
    made["fermo"] = plain(do(3.0, (), "0:-3 .8:4 1.5:-1 2.2:-6 2.6:-4", "0:0 .5:5 1.1:0 1.5:-5 1.75:7 2.1:2 2.6:-2", "0:4 .8:-5 1.45:2 1.75:-7 2.2:6 2.6:5", flap=[(0, 1), (1.5, 0.6), (1.75, 1.3), (2.3, 1), (3.0, 1)], lift="1.4:-9 1.75:15 2.2:0", head="0:-3 .7:4 1.4:7 1.7:-8 2.2:-3",
                             lid=".4:0 .47:1 .52:1 .6:0 1.52:0 1.6:.9 1.72:.9 1.82:0", crest="1.45:-10 1.7:14 2.2:0", spin=[(0, 1), (1.45, 0.8), (1.7, 2.0), (2.3, 1), (3.0, 1)], sink="1.45:.08 1.75:-.12 2.2:0", trail="0:-6 .8:8 1.45:-4 1.75:12 2.2:-8 2.6:-7", loop=True))
    ring(made["fermo"], 9.0, 2.0, 1.55, 2.4)
    # Una lancia dal basso: si accuccia avvitandosi sul vento, parte in su col becco avanti e resta li' a trapanare.
    made["stoccata"] = do(1.15, (0.34, 0.46, 0.76, 1.05), ".26:-18 .36:-22 .46:38 .54:34 .6:39 .66:35 .74:38 .95:-3 1.08:0", ".26:-17 .36:-20 .46:16 .54:13 .74:14 .95:-6 1.08:0", ".26:15 .36:19 .46:12 .56:9 .74:11 .95:-9 1.08:0", flap=[(0, 1), (0.28, 0.5), (0.4, 0.15), (0.74, 0.25), (0.86, 1.3), (1.15, 1)],
                          lift=".28:46 .36:50 .46:-34 .74:-26 .92:20 1.05:0", rate=[(0, 1), (0.4, 1.8), (0.76, 1.8), (1.15, 1)], head=".26:14 .36:17 .46:-32 .54:-27 .6:-33 .66:-28 .74:-32 .95:6 1.08:0", thrust=".28:-5 .46:7 .74:7 .95:0", lid=".2:.35 .76:.35 .95:0", crest=".3:16 .46:-24 .74:-18 .95:0",
                          spin=[(0, 1), (0.34, 3.0), (0.5, 3.0), (0.76, 2.6), (1.15, 1)], trail=".28:-30 .37:-26 .5:38 .74:32 .95:-10 1.08:0", sink=".26:.34 .36:.4 .46:-.26 .74:-.2 .92:.08 1.05:0")
    # Sale a spirale, si rovescia e cade a punta in giu' con la tromba d'aria sopra di lui, come una cometa; poi il vento lo rimbalza via.
    made["picchiata"] = do(1.4, (0.3, 0.68, 0.88, 1.18), ".16:-14 .3:9 .44:-12 .56:2 .68:20 .78:12 .88:19 1.06:-14 1.28:0", ".14:-14 .3:8 .5:25 .58:22 .68:-10 .78:-4 .88:-11 1.04:19 1.22:-3 1.34:0", ".16:8 .3:-16 .44:-4 .56:42 .68:58 .78:52 .86:57 1.02:-22 1.2:6 1.32:0", flap=[(0, 1), (0.3, 1.5), (0.5, 0.6), (0.58, 0.08), (0.86, 0.15), (0.96, 1.6), (1.4, 1)],
                           lift=".14:-20 .3:20 .44:34 .58:46 .7:42 .86:32 .98:-28 1.15:8 1.3:0", rate=[(0, 1), (0.3, 1.4), (0.9, 1.4), (1.4, 1)], head=".16:12 .3:-14 .46:-4 .58:-16 .68:-20 .86:-16 1.05:10 1.25:0", thrust=".5:0 .68:6 .86:4 1.05:0", lid=".3:.3 .88:.35 1.0:0", crest=".45:8 .6:-26 .88:-16 1.05:14 1.3:0",
                           spin=[(0, 1), (0.3, 3.0), (0.9, 2.6), (1.4, 1)], trail=".16:14 .3:-18 .44:16 .6:30 .74:-20 .88:-14 1.06:18 1.25:0", sink=".14:.4 .34:-.2 .68:-.1 .88:.1 1.02:-.16 1.2:0")
    # La raffica. Respira: il vento gli si gonfia sotto e le ali vanno tutte indietro; trattiene; poi si stringe di colpo e tutto lui
    # va avanti, le penne spalancate. Il contraccolpo lo butta indietro, e il vento lo riprende.
    made["raffica"] = do(1.15, (0.24, 0.34, 0.5, 0.95), ".2:-34 .27:-38 .35:42 .5:35 .64:-20 .82:6 .97:0", ".12:-5 .2:24 .27:25 .35:-9 .5:-4 .64:16 .82:-5 .97:0", ".2:-36 .27:-40 .35:44 .5:38 .64:-22 .82:7 .97:0", flap=[(0, 1), (0.14, 0.1), (0.34, 0.1), (0.5, 0.3), (0.68, 1.4), (0.95, 1), (1.15, 1)], rate=[(0, 1), (0.4, 1.6), (0.75, 1.6), (1.15, 1)],
                         lift=".2:62 .27:64 .36:-54 .43:-42 .5:-46 .64:26 .82:-8 .97:0", head=".2:22 .27:25 .35:-32 .5:-26 .64:14 .82:-4 .97:0", thrust=".22:-7 .35:9 .5:7 .64:-3 .8:0", lid=".14:.5 .3:.7 .34:0 .5:.25 .6:1 .7:1 .8:0", crest=".22:-26 .35:30 .5:22 .66:-12 .9:0", spin=[(0, 1), (0.24, 3.4), (0.36, 2.0), (0.6, 3.0), (1.15, 1)],
                         trail=".2:34 .28:38 .4:-46 .52:-36 .68:24 .86:-8 1.0:0", sink=".12:.16 .22:-.55 .28:-.6 .35:.42 .5:.3 .64:-.22 .82:.07 .97:0")
    widen(made["raffica"], ".3:0 .37:26 .5:22 .7:0")
    ring(made["raffica"], 14.0, 5.0, 0.33, 0.6)
    # Chiama la tempesta: una trottola. Gira inclinato sulla punta, sempre piu' largo, finche' si raddrizza alto e il cielo risponde.
    s, on, turn = circle(1.3, 0.14, 0.8, 2.25)
    wider = np.clip((np.arange(len(on)) / RATE - 0.14) / 0.6, 0.35, 1) * on
    made["chiama"] = do(s, (0.28, 0.86, 1.1), 15.0 * wider * np.cos(turn), [".12:-10 .3:-4 .74:4 .87:26 .96:24 1.1:-5 1.22:0", 5.0 * wider * np.sin(turn)], [24.0 * wider * np.sin(turn), ".8:0 .88:-8 .97:-7 1.1:3 1.2:0"], flap=[(0, 1), (0.2, 0.3), (0.86, 0.2), (1.1, 1), (1.3, 1)], lift=".14:-40 .5:-24 .76:-34 .87:44 .97:38 1.12:-8 1.22:0", rate=[(0, 1), (0.3, 1.5), (0.86, 1.5), (1.3, 1)],
                        head=[-13.0 * wider * np.sin(turn - 0.5), ".12:12 .3:6 .76:8 .87:-24 .97:-20 1.1:5 1.2:0"], lid=".1:.6 .7:.7 .82:0 1.0:0 1.06:1 1.1:1 1.18:0", crest=".12:-16 .76:-10 .88:26 .97:22 1.1:-5 1.2:0", spin=[(0, 1), (0.25, 3.0), (0.84, 3.6), (1.0, 2.0), (1.3, 1)], sink=".12:.26 .4:.1 .76:.16 .87:-.38 .97:-.34 1.1:.08 1.22:0", trail=[-26.0 * wider * np.sin(turn - 0.9), ".8:0 .88:6 1.1:0"])
    ring(made["chiama"], 18.0, 3.0, 0.2, 1.05)
    # Per gli altri: prende aria tanto da diventare alto il doppio, poi si inchina davanti a loro con tutta la corona aperta.
    made["festa"] = do(1.5, (0.2, 0.55), ".2:-14 .44:-16 .56:16 .82:18 1.0:-4 1.2:0", ".2:15 .44:18 .56:-19 .68:-13 .84:-16 1.02:9 1.2:-3 1.36:0", ".2:-10 .44:-13 .56:35 .66:29 .84:33 1.04:-9 1.22:3 1.38:0", flap=[(0, 1), (0.2, 0.3), (0.5, 0.2), (0.9, 0.3), (1.2, 1.2), (1.5, 1)], lift=".2:56 .44:62 .56:-20 .84:-14 1.04:26 1.24:0", rate=[(0, 1), (0.7, 1.5), (1.1, 1.4), (1.5, 1)],
                       head=".2:-6 .44:-10 .56:20 .66:14 .84:18 1.04:-12 1.22:2 1.36:0", lid=".5:0 .58:1 .86:1 .96:0", crest=".2:-14 .44:-18 .57:30 .84:24 1.06:-6 1.3:0", spin=[(0, 1), (0.3, 2.6), (0.56, 1.2), (0.9, 1.4), (1.1, 2.6), (1.5, 1)], sink=".2:-.4 .44:-.5 .56:.42 .68:.3 .84:.36 1.04:-.2 1.22:.05 1.36:0", trail=".2:10 .46:14 .6:-34 .84:-28 1.06:12 1.25:0")
    widen(made["festa"], ".5:0 .6:20 .84:20 1.02:0")
    ring(made["festa"], 14.0, 2.6, 0.56, 1.35)
    # Balza: il vento sotto e' una molla. Ci si carica, si scaglia avanti e si ripianta frenando con tutte le penne.
    made["balza"] = do(0.7, (0.42,), "0:-8 .1:10 .26:9 .42:-8 .56:2", "0:-13 .1:12 .22:17 .42:-15 .53:5 .62:0", "0:-9 .1:27 .24:19 .42:-25 .55:8 .64:0", flap=[(0, 0.4), (0.26, 0.2), (0.42, 0.4), (0.5, 1.3), (0.7, 1)], lift="0:-26 .12:34 .26:28 .42:-40 .54:12 .64:0", rate=1.3, head="0:12 .1:-20 .24:-14 .42:18 .55:-5", lid=".08:.3 .3:.3 .4:.9 .48:.9 .56:0", crest="0:-14 .12:22 .3:14 .44:-22 .6:0",
                       spin=2.2, sink="0:.55 .1:-.34 .26:-.26 .42:.5 .53:-.12 .63:0", trail="0:0 .12:32 .28:22 .44:-30 .58:8")
    made["cade"] = fallen(b, do(1.0, (0.35,), ".08:-12 .2:-9 .36:4 .5:9 1.0:9", ".09:12 .2:2 .36:-56 .45:-50 .56:-65 .66:-62 .74:-64 1.0:-64", ".09:-24 .2:-14 .36:16 .46:14 .58:24 .68:21 1.0:22", flap=[(0, 1), (0.1, 1.4), (0.28, 0.3), (0.36, 0), (1.0, 0)], lift=".1:50 .3:56 .42:0", rate=[(0, 1), (0.12, 1.4), (0.4, 0.5), (1.0, 0.5)],
                                head=".09:20 .24:6 .36:-6 .58:-32 .68:-27 .78:-30 1.0:-30", lid=".05:1 .16:.5 .36:.5 .5:1 1.0:1", crest=".1:20 .36:24 .5:-20 .62:-6 1.0:-14", spin=[(0, 1), (0.1, 3.0), (0.36, 0.7), (0.66, 0.0), (1.0, 0.0)], sink=".1:-.2 .22:.35 .36:1.05 .47:.98 .58:1.12 1.0:1.12", trail=".1:-24 .24:26 .5:44 1.0:44"))
    # Ha paura: il vento gli si stringe sotto fino a un filo, e lui si chiude nelle penne come in un mantello. Ogni tanto sbircia.
    n = int(round(1.8 * RATE)) + 1
    beat = np.arange(n) / RATE
    quake = lambda much, shift=0.0: much * np.sin(TAU * (beat * 7.222222 + shift))
    made["teme"] = plain(do(1.8, (), [-13.0, quake(1.1)], "0:-15 .9:-15 1.1:-9 1.4:-9 1.62:-15", ["0:-12 .9:-12 1.1:-5 1.4:-5 1.62:-12", quake(0.9, 0.25)], flap=0.2, rate=1.6, lift=["0:-64 .9:-64 1.1:-44 1.4:-44 1.62:-64", quake(2.4, 0.1)], head=["0:31 .9:31 1.1:7 1.24:11 1.4:6 1.62:31", quake(1.5, 0.45)], thrust=-5.0,
                            lid="0:.8 .86:.8 1.0:0 1.42:0 1.56:.8", crest=["0:-26 .9:-26 1.1:20 1.4:20 1.62:-26", quake(3.0)], spin=2.6, sink="0:.34 .9:.34 1.1:.2 1.4:.2 1.62:.34", trail=quake(5.0, 0.6), loop=True))
    # Esulta: si avvita su se stesso e scatta alto, le penne come una girandola.
    made["esulta"] = ring(plain(do(JOY, (), ".12:9 .24:-7 .36:5 .5:-2", ".14:-13 .24:-3 .36:19 .44:15 .56:-4", ".12:17 .24:-19 .37:9 .5:-4", flap=[(0, 1), (0.1, 0.3), (0.3, 0.3), (JOY, 1)], lift=".13:-52 .26:-20 .36:46 .46:36 .57:-6", rate=1.35, head=".12:14 .24:12 .37:-26 .46:-20 .58:3", lid=".08:.8 .24:.8 .32:0", crest=".13:-20 .36:28 .56:-6",
                                   spin=[(0, 1), (0.14, 3.6), (0.4, 3.0), (JOY, 1)], sink=".14:.42 .26:.2 .36:-.42 .46:-.3 .57:.08", trail=".12:-20 .25:28 .38:-10 .54:4")), 20.0, 4.0, 0.26, 0.64)
    # Sussulta: il vento gli manca sotto, sprofonda, e risale con tutte le penne ritte.
    made["sussulta"] = plain(do(FLINCH, (), ".08:-6 .24:-13 .42:-7", ".09:-23 .24:13 .4:7", ".08:16 .22:-17 .42:-9", flap=[(0, 1), (0.07, 0.2), (0.24, 0.6), (FLINCH, 1)], lift=".08:-34 .22:44 .4:30", rate=1.5, head=".08:24 .22:-9 .42:-6", thrust=".08:-6 .22:2", lid=".04:1 .12:1 .18:0", crest=".08:-20 .2:30 .42:16", spin=[(0, 1), (0.1, 3.4), (0.3, 2.2), (FLINCH, 1)], sink=".09:.66 .24:-.24 .4:-.1", trail=".1:20 .26:-24 .44:-8"))
    return made


# Le penne posate a terra: dove puntano, a corpo gia' inclinato (gradi, 0 = dritto indietro, 180 = dritto avanti).
DRAWN = {"f1": 91.0, "f2": 69.0, "f3": 44.0, "f4": 21.0, "f5": 3.0, "g1": 120.0, "g2": 156.0, "g3": 177.0}
DOWN = {"f1": -4.0, "f2": -11.0, "f3": -17.0, "f4": -23.0, "f5": -29.0, "g1": 176.0, "g2": 190.0, "g3": 203.0}


def widen(clip, how):
    """Apre la corona: ogni penna si scosta dalla vicina (gradi, dal mezzo ai lati)."""
    t = clip["tracks"]
    much = curve(clip["seconds"], how)
    for bone, share in zip(FEATHERS, (0.5, 0.1, -0.3, -0.7, -1.0)):
        t[f"{bone}.giro"] = t[f"{bone}.giro"] + share * much
    for bone, share in zip(FRONT, (-0.4, 0.2, 0.9)):
        t[f"{bone}.giro"] = t[f"{bone}.giro"] + share * much
    return clip


def fallen(b, clip):
    """Il vento e' finito: la tromba d'aria si affloscia per terra dietro di lui, le penne gli cadono ai lati una dopo l'altra
    e la testa scivola giu' accanto al petto, col becco posato."""
    t = clip["tracks"]
    n = len(t["body.x"])
    at = np.arange(n) / RATE
    lean = float(t["body.giro"][-1])
    for i, (bone, rest) in enumerate(DOWN.items()):
        turn = (rest - DRAWN[bone] - lean + 180) % 360 - 180
        drop = np.clip((at - 0.34 - 0.02 * (i % 5)) / 0.24, 0, 1)
        drop = drop * drop * (3 - 2 * drop) - 0.1 * np.sin(np.pi * np.clip((at - 0.56 - 0.02 * (i % 5)) / 0.18, 0, 1))
        t[f"{bone}.giro"] = t[f"{bone}.giro"] * np.clip(1 - drop, 0, 1) + turn * drop
    slip = np.clip((at - 0.36) / 0.24, 0, 1)
    slip = slip * slip * (3 - 2 * slip)
    t["head.x"] = t["head.x"] + 20.0 * slip
    t["head.y"] = -24.0 * slip
    still = np.clip((at - 0.55) / 0.2, 0, 1)
    t["crest.giro"] = t["crest.giro"] * (1 - still) - 6.0 * still
    # Gli anelli di vento si spengono: rimpiccioliscono fin quasi a niente.
    out = np.clip((at - 0.3) / 0.3, 0, 1)
    for i in (1, 2, 3):
        for name, rest in ((f"gust{i}.largo", -0.62), (f"gust{i}.lungo", -0.78), (f"gust{i}.x", 0.0), (f"twist{i}.largo", -0.14)):
            t[name] = t[name] * (1 - out) + rest * out
    return clip
