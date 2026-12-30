"""Il cactus genitore: lento, basso, tutto attenzione per il figlio che porta in punta alla coda. Il corpo fa le cose serie; il figlio si
guarda attorno, si sporge, si agita, e quando serve parte: la coda e' la sua fionda. Lui rimbalza e torna sempre a posto."""

import numpy as np

import rig_cactus
from rig_devil import Bloom, Rows
from rig_float import quicken
from rig_four import TAU, act, book, curve, gait, layers, rise
from rig_moves import wave
from rig_quills import snapped

ROW = {"nose1": 0, "nose2": 0, "chin1": 0, "chin2": 1, "crest1": 1, "crest2": 2, "crest3": 3, "crest4": 4, "crest5": 5}
TAIL = {"tail_a": 0, "tail_b": 1, "tail_c": 2, "tail_d": 2, "tail_e": 2, "tail_f": 3, "tail_g": 3}
TURNS = ("tail1", "tail2", "tail3", "kid")


def aimed(clip, recipe, *hows, lag=0.02):
    """La coda dice dove guarda ogni segmento nel mondo, comunque stia il corpo: quattro righe, i gradi in piu' del disegno per i tre
    segmenti e per il figlio (+ = verso la testa, passando di sopra). Un attimo dopo l'altro."""
    t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
    _, _, turn, _ = rig_cactus.frame(recipe, clip)
    before = np.asarray(turn["hips"], float)
    for bone, how in zip(TURNS, hows):
        now = curve(s, how, loop)
        t[f"{bone}.giro"] = now - before
        before = now


def clips(r, recipe):
    made, do = book(r)
    q = Rows([t for t in recipe.THORNS if t.name in ROW], (110, 190), ROW)
    p = Rows([t for t in recipe.THORNS if t.name in TAIL], (222, 110), TAIL)
    b = Bloom({n: tip for n, (tip, _) in recipe.PETALS.items()}, recipe.FLOWER, 116.0)
    shout = lambda how: {"show_mouth_lungo": how}
    cry = lambda how: {"show_shout_lungo": how}
    nod = lambda kid: {"lid_kid_near": kid, "lid_kid_far": kid}
    mine = lambda how: {"lid_near": how, "lid_far": how}
    fat = lambda how: {"kid_lungo": how, "kid_largo": ([rig(h) for h in how] if isinstance(how, list) else rig(how))}
    rig = lambda h: (lambda q: 1.4 * h(q)) if callable(h) else " ".join(f"{w.split(':')[0]}:{float(w.split(':')[1]) * 1.4:.3f}" for w in h.split()) if isinstance(h, str) else 1.4 * h
    tail = {}
    # Fermo: lui respira e quasi dorme. Il figlio guarda avanti, si volta indietro, si sporge a vedere cosa fa il genitore; lui apre un occhio, gli fa segno col muso, e il figlio si rimette dritto.
    do("fermo", 6.0, loop=True, y=wave(0.8, 0.0, 2), chest_giro=wave(0.8, 0.1, 2), head="0:0 2.9:0 3.3:-8 3.7:-5 3.9:-9 4.2:-4 5.0:0 6.0:0", **mine("0:0 .5:0 .55:1 2.6:1 2.65:0 5.2:0 5.25:1 5.35:0 6.0:0"), **nod("0:0 .9:0 .94:1 1.0:0 1.9:0 1.94:1 2.0:0 4.4:0 4.44:1 4.5:0 6.0:0"),
       **layers(b.closed("0:.1 .6:.45 2.4:.45 3.2:-.25 4.4:0 6.0:.1"), b.flutter(wave(2.0, 0.2, 2), 0.1), q.shaken(wave(1.4, 0.1, 2), 0.02), fat(wave(0.02, 0.0, 4))))
    tail["fermo"] = ([wave(1.6, 0.0, 2), "0:0 2.0:0 2.6:9 3.6:9 4.2:-4 4.7:0 6.0:0"], [wave(2.4, 0.1, 2), "0:0 .5:0 .8:-9 1.4:-9 2.0:0 2.6:16 3.6:18 4.2:-6 4.7:0 6.0:0"], [wave(3.0, 0.2, 2), "0:0 .5:0 .8:-16 1.4:-16 1.9:4 2.6:30 3.6:32 4.2:-10 4.7:0 6.0:0"],
                     [wave(3.0, 0.3, 2), "0:0 .5:0 .8:-22 1.1:-26 1.4:-20 1.9:6 2.6:26 2.9:18 3.2:30 3.6:22 4.15:-12 4.7:0 6.0:0"])
    # Va: striscia piano come una lucertola pesante, spalle e fianchi che si danno il cambio. Il figlio dondola lassu' come su un cammello.
    made["cammina"] = gait(r, 1.05, (0.0, 0.5, 0.55, 0.05), 0.62, 30.0, (11.0, 11.0), curl=(16.0, 14.0), late=0.7, y=lambda t: -3.0 + 1.4 * np.sin(TAU * (2 * t + 0.1)), x=lambda t: 1.8 * np.sin(TAU * (2 * t + 0.35)),
                           chest_giro=lambda t: 3.6 * np.sin(TAU * t), hips_giro=lambda t: -4.2 * np.sin(TAU * (t - 0.08)), head=lambda t: 4.0 * np.sin(TAU * (t + 0.3)), **layers(b.flutter(wave(3.0, 0.2, 2)), q.shaken(wave(2.5, 0.2, 1), 0.02)))
    tail["cammina"] = (wave(4.0, 0.1), wave(8.0, 0.2, 1, 2.0), wave(12.0, 0.32, 1, 4.0), wave(13.0, 0.5, 1))
    # Corre: ha fretta e si vede poco: basso, il muso avanti, le zampe che vanno. La coda si stende indietro e il figlio, in fondo, si tiene.
    made["corre"] = gait(r, 0.46, (0.0, 0.5, 0.5, 0.0), 0.45, 44.0, (15.0, 13.0), curl=(26.0, 20.0), late=0.7, y=lambda t: -4.0 + 3.0 * np.sin(TAU * (2 * t + 0.05)), x=lambda t: 3.0 * np.sin(TAU * (t + 0.6)),
                         chest_giro=lambda t: 5.0 * np.sin(TAU * t), hips_giro=lambda t: -6.0 * np.sin(TAU * (t - 0.08)), head=lambda t: -4.0 + 4.0 * np.sin(TAU * (t + 0.35)), **layers(b.closed(0.5), b.flutter(wave(4.0, 0.2, 2)), q.shaken(wave(3.0, 0.2, 2, -10.0), 0.02), fat(-0.04)))
    tail["corre"] = (wave(5.0, 0.1, 1, -30.0), wave(9.0, 0.2, 1, -62.0), wave(13.0, 0.32, 1, -120.0), wave(9.0, 0.45, 1, -14.0))
    # Galoppa: balza a due a due, la schiena che si chiude e si apre; la coda gli batte dietro il tempo e il figlio a ogni balzo vola un po' su, felice.
    made["galoppa"] = gait(r, 0.2833333, (0.0, 0.14, 0.52, 0.62), 0.23, 63.0, (24.0, 22.0), curl=(30.0, 30.0), late=0.7, ahead=(4.0, -16.0), y=lambda t: 12.0 + 11.0 * np.sin(TAU * (t + 0.62)), roll=lambda t: 9.0 * np.sin(TAU * (t + 0.86)), x=lambda t: 3.0 * np.sin(TAU * (2 * t + 0.2)),
                           chest_giro=lambda t: 9.0 * np.sin(TAU * (t + 0.02)), hips_giro=lambda t: -13.0 * np.sin(TAU * (t + 0.02)), head=lambda t: -8.0 * np.sin(TAU * (t + 0.9)), lift=lambda t: 0.0 * t, **layers(b.closed(0.7), q.shaken(wave(6.0, 0.2, 1, -14.0), 0.02), {"kid_y": lambda t: 7.0 + 8.0 * np.sin(TAU * (t + 0.35))}))
    tail["galoppa"] = (wave(14.0, 0.45, 1, -22.0), wave(18.0, 0.55, 1, -46.0), wave(20.0, 0.68, 1, -84.0), wave(14.0, 0.8, 1, -10.0))
    # Colpisce: la fionda. La coda va indietro fino a terra, il corpo si pianta; poi scatta tutta sopra la testa e molla il figlio, che si schianta davanti, rimbalza alto e torna sulla coda.
    do("morde", x=".12:6 .32:16 .38:18 .46:-22 .56:-18 .74:-4 1.0:0", y=".32:-5 .38:-6 .46:-8 .56:-8 .7:0 1.02:-4 1.1:0", dive=".3:0 .38:-7 .46:13 .56:12 .72:0", head=".32:-10 .38:-12 .46:18 .56:16 .7:-14 .9:-16 1.02:0", hips_giro=".32:-7 .38:-8 .45:14 .56:10 .7:0", hn_y=".4:0 .46:7 .56:5 .64:0", hf_y=".4:0 .46:9 .56:7 .64:0",
       **mine(".4:0 .43:1 .56:1 .6:0"), **nod(".3:0 .33:1 .4:1 .41:0 .5:0 .51:1 .6:1 .62:0"), **layers(b.closed(".3:.9 .4:.9 .47:-.8 .62:-.4 .85:0"), q.raised(".28:0 .4:.6 .46:1.1 .6:.4 .8:0", 0.006), cry(".4:0 .405:60 .5:60 .505:0"), fat(".36:-.1 .42:.05 .48:.55 .515:.5 .56:.3 .7:0 1.0:-.12 1.08:.06 1.15:0")))
    tail["morde"] = (".14:-20 .32:-52 .38:-56 .46:112 .56:120 .7:40 .84:-10 1.0:8 1.15:0", ".14:-30 .32:-100 .38:-106 .465:84 .56:104 .72:30 .86:-14 1.0:14 1.08:-12 1.15:0", ".14:-40 .32:-160 .38:-166 .47:10 .56:44 .74:10 .88:-20 1.0:12 1.08:-14 1.15:0", ".14:-20 .32:-50 .38:-52 .46:40 .56:120 .8:300 1.0:362 1.08:356 1.15:360")
    # Piomba: la coda si pianta dietro come una pertica e lo butta su; tutto quel corpo per aria a zampe larghe, e giu' di pancia. Il figlio arriva dopo, bonk, sulla sua testa.
    do("piomba", y=".16:-6 .3:-10 .4:40 .52:84 .6:70 .69:0 .8:0 .9:7 1.0:0", x=".3:-18 .5:-2 .69:14 .9:6 1.2:0", roll=".16:4 .3:10 .4:-30 .52:-22 .62:10 .69:4 .78:2 .95:0", front=".3:0 .35:1 .64:1 .7:0", back=".3:0 .37:1 .64:1 .7:0", fn_x=".36:0 .48:20 .66:26 .78:18 .95:0", ff_x=".36:0 .48:26 .66:30 .78:20 .95:0", hn_x=".36:0 .48:-18 .66:-24 .78:-14 .95:0", hf_x=".36:0 .48:-22 .66:-28 .78:-16 .95:0", fn_g=".36:0 .5:-24 .64:-10 .7:0", hn_g=".36:0 .5:30 .64:14 .7:0",
       chest_giro=".3:4 .45:-10 .6:12 .69:0", hips_giro=".3:-6 .45:12 .6:-14 .69:0 .8:0", head=".3:8 .45:-20 .6:14 .7:-10 .8:6 .885:20 .98:-6 1.15:0", squash=".3:.1 .36:-.08 .6:0 .7:.26 .77:.2 .88:-.05 1.0:.03 1.1:0", **mine(".6:0 .68:0 .7:1 .8:1 .84:0 .87:0 .885:1 1.0:1 1.04:0"), **nod(".4:0 .84:0 .87:1 .98:1 1.02:0"),
       **layers(b.closed(".3:.6 .6:.9 .7:-.9 .85:.2 1.0:0"), q.raised(".34:0 .5:.9 .75:.8 .95:0", 0.004), cry(".42:0 .425:60 .8:60 .805:0"), shout(".69:0 .7:60 .82:60 .825:0")))
    tail["piomba"] = (".16:-30 .3:-66 .38:-84 .46:-50 .6:-20 .7:10 .8:66 .885:100 1.0:60 1.12:-6 1.25:0", ".16:-40 .3:-96 .38:-122 .48:-60 .6:-10 .7:20 .8:62 .885:88 1.0:60 1.12:-8 1.25:0", ".16:-60 .3:-150 .38:-168 .5:-70 .62:0 .7:40 .8:-30 .885:-16 .96:-24 1.1:-6 1.25:0", ".3:-40 .4:-60 .55:20 .7:0 .8:40 .885:20 1.0:-14 1.12:6 1.25:0")
    # Soffia: il figlio e' la bocca del cannone. La coda lo porta sopra la testa, i segmenti si schiacciano uno sull'altro come una molla, lui si gonfia... e sputa una spina enorme. Il rinculo li manda indietro tutti e due.
    squeeze = ".14:0 .3:-.2 .355:-.26 .38:.16 .5:.04 .7:0"
    do("soffia", x=".12:4 .3:-6 .35:-8 .4:-26 .55:-22 .85:0", y=".3:-8 .36:-9 .42:-3 .6:0", head=".12:-4 .28:14 .36:17 .42:6 .6:-6 .85:0", rear=".34:0 .4:9 .52:5 .7:0", ff_y=".37:0 .41:9 .5:0", fn_y=".37:0 .41:6 .5:0", **mine(".3:0 .33:1 .46:1 .5:0"), **nod(".18:0 .22:1 .355:1 .36:0 .62:0 .65:1 .8:1 .84:0"),
       **layers({f"tail{k}_lungo": squeeze for k in (1, 2, 3)}, {f"tail{k}_largo": ".14:0 .3:.16 .355:.2 .38:-.1 .5:0" for k in (1, 2, 3)}, b.closed(".3:1.0 .37:1.0 .42:-.8 .6:-.4 .9:0"), q.raised(".2:0 .34:.9 .4:.2 .6:0", 0.008), p.raised(".2:0 .34:.9 .4:.2 .6:0"), fat(".12:0 .3:.4 .355:.55 .39:-.14 .5:-.1 .7:.05 .85:0"), cry(".36:0 .365:60 .56:60 .565:0"), {"show_dart_lungo": ".365:0 .37:60 .58:60 .585:0"}))
    tail["soffia"] = (".12:10 .3:42 .355:36 .4:27 .55:36 .8:0", ".12:20 .3:58 .355:54 .4:42 .55:46 .82:-4 .95:0", ".12:16 .3:20 .355:22 .4:2 .55:10 .84:-8 1.0:0", ".12:-10 .3:-12 .355:-14 .4:24 .52:14 .8:-8 1.0:0")
    # Posa: porta giu' il figlio davanti al muso, piano piano, e lo appoggia a terra; una carezza col naso. Il figlio batte i piedi, le radici prendono; poi la coda lo riporta su.
    do("posa", hn_x=".1:0 .2:-30 .72:-30 .84:0", hn_y=".1:0 .15:9 .2:0 .72:0 .78:9 .84:0", hf_x=".16:0 .27:-30 .78:-30 .9:0", hf_y=".16:0 .21:9 .27:0 .78:0 .84:9 .9:0", x=".1:-4 .3:-34 .62:-34 .9:0", y=".3:-3 .62:-3 .9:0", rear=".12:0 .28:6 .4:2 .62:2 .8:0", head=".12:-6 .28:-16 .4:-2 .46:9 .52:3 .58:10 .66:0 .9:0", **mine(".34:0 .38:1 .62:1 .66:0"), **nod(".28:0 .31:1 .36:0 .44:0 .47:1 .6:1 .63:0"), **layers(b.closed(".2:.2 .4:-.7 .62:-.6 .95:0"), fat(".26:0 .33:-.12 .4:.1 .46:0 .52:.08 .58:0 .72:.06 .9:0")))
    tail["posa"] = (".12:20 .31:112 .62:112 .8:20 .92:-6 1.05:0", ".12:30 .32:102 .62:102 .82:26 .95:-8 1.08:0", ".12:30 .33:66 .62:66 .84:20 .97:-10 1.1:0", ".12:10 .25:-12 .34:0 .41:9 .46:-9 .51:9 .56:-9 .62:0 .85:-8 1.0:4 1.1:0")
    # Chiama: il genitore spinge il figlio piu' in alto che puo', ritto su tutta la coda; e' lui che strilla per tutti e due. Al terzo strillo gli fa eco anche il muso di sotto.
    long = ".2:0 .34:.16 .44:.08 .54:.18 .62:.08 .72:.22 .9:.18 1.08:0"
    do("chiama", y=".12:-5 .32:2 .9:2 1.1:0", rear=".12:-3 .3:4 .62:4 .72:14 .88:12 1.08:0", head=".12:8 .3:0 .62:0 .7:-24 .9:-22 1.1:0", ff_y=".66:0 .74:9 .88:7 .97:0", **mine(".28:0 .32:1 .62:1 .65:0 .7:0 .73:1 .88:1 .92:0"), **nod(".3:0 .32:1 .41:1 .43:0 .5:0 .52:1 .59:1 .61:0 .68:0 .7:1 .88:1 .9:0"),
       **layers({f"tail{k}_lungo": long for k in (1, 2, 3)}, b.closed(".2:.5 .62:.5 .74:-1.1 .9:-1.0 1.15:0"), q.raised(".62:0 .74:.9 .9:.7 1.05:0", 0.01), p.raised(".24:0 .34:.9 .9:.9 1.05:0", 0.01), cry(".31:0 .315:60 .41:60 .415:0 .5:0 .505:60 .59:60 .595:0 .68:0 .685:60 .89:60 .895:0"), shout(".69:0 .695:60 .9:60 .905:0"), fat(".14:-.1 .3:.05 .35:.26 .43:.04 .54:.28 .61:.05 .73:.4 .88:.32 1.02:-.06 1.15:0")))
    tail["chiama"] = (".14:-14 .32:34 .43:28 .54:36 .62:30 .72:40 .9:38 1.08:-4 1.2:0", ".14:-20 .32:0 .43:-6 .54:4 .62:-5 .72:2 .9:0 1.1:-8 1.24:0", ".14:-10 .32:-84 .43:-76 .54:-88 .62:-78 .72:-92 .9:-88 1.1:8 1.26:0", ".14:10 .33:-14 .43:4 .54:-14 .62:4 .73:-20 .9:-16 1.1:6 1.26:0")
    # Incita: il figlio fa il tifo: si sporge sopra la testa del genitore, di qua, di la', di qua; lui sotto batte il tempo con una zampa e annuisce.
    do("incita", y=".15:-3 1.2:-3 1.4:0", head=".12:-6 .24:7 .38:-6 .52:7 .68:-6 .82:7 .96:-6 1.1:7 1.3:0", ff_y=".1:0 .17:12 .24:0 .45:0 .5:10 .55:0 .75:0 .8:10 .85:0 1.03:0 1.08:10 1.13:0", ff_x=".1:0 .2:6 1.15:6 1.3:0", **mine(".2:0 .24:1 1.1:1 1.14:0"),
       **layers(b.closed(".2:-.5 1.1:-.6 1.35:0"), b.flutter([".1~1.2:0:7:.28"]), cry(".22:0 .225:60 .34:60 .345:0 .5:0 .505:60 .62:60 .625:0 .78:0 .785:60 1.1:60 1.105:0"), {"kid_y": ".14:0 .24:14 .34:0 .4:0 .5:14 .62:0 .68:0 .79:16 .92:0 .97:0 1.07:14 1.18:0"}, fat(".14:-.08 .24:.1 .35:-.1 .5:.1 .63:-.1 .79:.12 .93:-.1 1.07:.1 1.2:0")))
    tail["incita"] = (".14:20 .25:72 .38:34 .52:80 .66:36 .8:78 .94:36 1.08:76 1.28:0", ".14:22 .25:66 .38:22 .52:74 .66:24 .8:70 .94:22 1.08:68 1.3:0", ".14:10 .25:-2 .38:-18 .52:4 .66:-16 .8:0 .94:-18 1.08:2 1.32:0", ".14:10 .25:34 .38:-34 .52:36 .66:-36 .8:36 .94:-34 1.08:30 1.32:0")
    # Colpito: il colpo gli gira il muso; d'istinto la coda si richiude e si stringe il figlio sulla schiena. Resta li' un attimo, a occhi chiusi, poi lo riapre: tutto intero? Il figlio ha la testa che gli gira.
    do("colpito", 1.0, hn_x="^.07:-18 .5:-18 .66:0", hn_y=".5:0 .58:8 .66:0", hf_x="^.07:-18 .6:-18 .76:0", hf_y=".6:0 .68:8 .76:0", x="^.05:-20 .14:-28 .5:-20 .9:0", y="^.05:4 .14:-10 .5:-9 .8:0", roll="^.05:-9 .16:4 .5:4 .8:0", head="^.05:-34 .16:14 .3:20 .55:18 .68:-8 .85:0", chest_giro="^.05:-10 .16:5 .5:4 .7:0", squash=".04:0 .15:.13 .5:.1 .7:0", **mine(".01:0 .02:1 .56:1 .59:0"), **nod(".12:0 .14:1 .6:1 .63:0 .74:0 .76:1 .82:0"), **layers(b.flutter("^.05:26 .18:-16 .32:8 .45:0"), b.closed(".08:0 .2:1.0 .55:1.0 .75:0"), q.raised("^.06:1.0 .3:1.1 .55:.9 .8:0", 0.004), shout("^.05:60 .13:60 .14:0"), cry(".03:0 .035:60 .15:60 .155:0"), fat(".1:0 .2:-.12 .55:-.1 .7:.05 .85:0")))
    tail["colpito"] = ("^.05:-24 .18:46 .24:42 .55:43 .74:-6 .88:0", "^.06:-40 .2:72 .27:66 .55:67 .76:-10 .9:0", "^.07:-60 .22:74 .28:66 .55:67 .78:-14 .92:0", "^.07:-40 .22:34 .3:20 .55:22 .66:-18 .74:16 .82:-12 .9:7 1.0:0")
    # Schiva: si spalma a terra, piatto come una stuoia, e tira giu' il figlio dietro di se' per un orecchio: il colpo passa sopra a tutti e due.
    do("schiva", y=".06:3 .14:-21 .3:-22 .4:2 .5:0", x=".14:-16 .3:-20 .42:-4 .52:0", squash=".06:-.03 .14:.2 .3:.22 .4:-.04 .5:0", head=".14:12 .3:14 .42:-8 .52:0", fn_x=".08:0 .15:22 .3:22 .42:0", ff_x=".08:0 .15:2 .3:2 .42:0", hn_x=".08:0 .16:-20 .3:-20 .42:0", hf_x=".08:0 .16:-22 .3:-22 .42:0", **mine(".1:0 .12:1 .26:1 .29:0"), **nod(".08:0 .1:1 .32:1 .35:0"), **layers(b.closed(".12:1.0 .3:1.0 .45:0"), q.lowered(".04:0 .12:1.0 .3:1.0 .42:0", 0.002), p.lowered(".04:0 .12:1.0 .3:1.0 .42:0"), fat(".1:0 .16:-.2 .3:-.2 .42:.06 .52:0")))
    tail["schiva"] = (".15:-50 .3:-52 .43:8 .53:0", ".155:-78 .3:-82 .44:12 .54:0", ".16:-150 .3:-154 .46:16 .55:0", ".16:-20 .3:-24 .45:10 .55:0")
    # Balza: un salto indietro a quattro zampe, come un gatto, il muso basso sempre verso il nemico; il figlio parte in ritardo, resta indietro col collo lungo e poi gli arriva addosso di rimbalzo.
    do("balza", x="0:-8 .1:10 .3:4 .42:-10 .56:3 .69:0", y="0:-9 .06:0 .18:30 .26:32 .42:0 .47:-6 .58:0", rear="0:-5 .14:12 .3:-6 .42:-8 .52:3 .64:0", front="0:0 .06:0 .09:1 .36:1 .42:0", back="0:0 .06:0 .09:1 .36:1 .42:0", fn_x="0:0 .16:-10 .36:14 .52:10 .66:0", ff_x="0:0 .16:-12 .36:16 .52:10 .66:0", hn_x="0:0 .16:14 .36:-8 .5:0", hf_x="0:0 .16:14 .36:-8 .5:0", head="0:10 .16:-8 .36:14 .47:18 .62:0", squash="0:.1 .08:-.06 .38:0 .46:.12 .56:0", **mine("0:0 .4:0 .42:1 .5:1 .53:0"), **nod("0:0 .3:0 .32:1 .5:1 .53:0"),
       **layers(b.closed("0:.6 .2:.8 .44:-.5 .6:0"), q.shaken("0:0 .12:-14 .3:10 .45:18 .56:-6 .66:0", 0.006), {"tail2_lungo": "0:0 .14:.16 .28:.05 .42:-.1 .55:0", "tail3_lungo": "0:0 .16:.22 .3:.05 .44:-.12 .56:0"}))
    tail["balza"] = ("0:-10 .14:34 .28:-10 .44:-34 .56:10 .67:0", "0:-14 .15:46 .3:-20 .46:-54 .58:14 .68:0", "0:-10 .16:40 .32:-50 .48:-80 .6:18 .69:0", "0:0 .16:24 .32:-30 .48:-40 .6:14 .69:0")
    # Cade: cede davanti, poi dietro, piano, e posa il muso a terra. La coda resta su: il figlio guarda giu', aspetta, gli da' due colpetti sulla testa... niente. Allora si affloscia anche lui, un segmento alla volta, dietro.
    do("cade", 1.9, x=".2:6 .5:-4 1.9:-4", y=".18:2 .34:-14 .5:-25 .6:-23 .7:-26 1.9:-26", kneel=".12:0 .3:9 .46:2 .56:0", squash=".3:0 .5:.16 .6:.12 .7:.17 1.9:.17", head=".14:-14 .3:10 .5:16 .6:11 .7:15 1.02:15 1.06:19 1.1:15 1.16:19 1.22:15 1.9:15", chest_giro=".3:0 .5:4 1.9:4", fn_x=".28:0 .5:26 1.9:26", ff_x=".24:0 .46:20 1.9:20", hn_x=".36:0 .56:-20 1.9:-20", hf_x=".36:0 .56:-22 1.9:-22", fn_g=".28:0 .5:10 1.9:10",
       **mine(".16:0 .2:1 .28:1 .3:0 .42:0 .46:1 1.9:1"), **nod(".6:0 .63:1 .68:0 1.24:0 1.27:1 1.34:0 1.42:0 1.45:1 1.9:1"), **layers(b.closed(".2:.4 .5:-.9 .8:-1.25 1.9:-1.25"), {"flower_giro": ".4:0 .6:22 .8:30 1.9:30", "flower_lungo": ".4:0 .7:-.2 1.9:-.2", "flower_largo": ".4:0 .7:-.15 1.9:-.15"}, q.lowered(".3:0 .55:.8 1.9:.8", 0.01), p.lowered("1.15:0 1.45:.8 1.9:.8"), shout(".12:0 .125:60 .3:60 .305:0"), fat("1.2:0 1.3:.05 1.48:-.12 1.9:-.09")))
    tail["cade"] = (".2:-12 .5:16 .66:44 .8:78 .98:76 1.2:66 1.36:-20 1.48:-61 1.9:-58", ".2:-16 .5:24 .66:42 .8:72 .98:68 1.2:58 1.36:-20 1.5:-109 1.9:-106", ".2:-10 .5:20 .66:20 .8:20 .95:10 1.02:34 1.09:10 1.16:34 1.24:10 1.38:-30 1.52:-174 1.9:-170", ".5:0 .66:22 .8:26 .98:16 1.05:30 1.1:16 1.17:30 1.26:10 1.38:-10 1.52:-68 1.9:-62")
    end = made["cade"]["tracks"]
    keep = {"tracks": {k: v for k, v in end.items() if k.split(".")[0] in ROW or k.split(".")[0] in TAIL or k.split(".")[0] in b.turn or k.startswith("flower")}}
    # Si rialza: il primo a svegliarsi e' il figlio. Tira la coda, tira, tira: il genitore si alza da dietro, a strattoni, e l'ultimo a staccarsi da terra e' il muso.
    made["si_rialza"] = rise(r, keep, 1.6, (0.5, 0.95), x="0:-4 .5:-4 .62:-10 .7:-6 .82:-12 1.1:0", y="0:-26 .5:-26 .6:-18 .7:-22 .84:-8 .96:-10 1.12:2 1.25:0", dive="0:0 .5:0 .62:9 .7:6 .86:15 .98:13 1.14:0", squash="0:.17 .5:.17 .9:.05 1.12:-.04 1.25:0", head="0:15 .5:15 .8:10 .98:8 1.12:-16 1.3:4 1.45:0", chest_giro="0:4 .6:4 1.0:0", fn_x="0:26 .86:26 .92:12 1.0:0", ff_x="0:20 .96:20 1.02:10 1.1:0", hn_x="0:-20 .56:-20 .64:0", hf_x="0:-22 .74:-22 .82:0", fn_g="0:10 .86:10 1.0:0", fn_y="0:0 .86:0 .93:9 1.0:0", ff_y="0:0 .96:0 1.03:9 1.1:0", hn_y="0:0 .56:0 .6:8 .64:0", hf_y="0:0 .74:0 .78:8 .82:0",
        **mine("0:1 .9:1 .93:0 1.0:0 1.03:1 1.08:0"), **nod("0:1 .14:1 .17:0 .24:0 .26:1 .3:0"), **layers(b.closed("1.1:0 1.25:-.6 1.5:0"), cry(".5:0 .505:60 .62:60 .625:0 .74:0 .745:60 .86:60 .865:0"), fat("0:-.09 .15:0 .5:-.08 .62:.08 .74:-.08 .86:.08 1.0:0")))
    tail["si_rialza"] = ("0:-58 .12:-58 .28:-20 .46:-24 .6:8 .7:-10 .84:16 .98:4 1.15:0", "0:-106 .1:-106 .28:-20 .46:-46 .6:6 .7:-26 .84:14 .98:0 1.2:6 1.35:0", "0:-170 .08:-170 .26:-10 .46:-74 .6:4 .7:-46 .84:10 1.0:-10 1.2:14 1.4:0", "0:-62 .06:-62 .2:10 .3:-16 .46:-40 .6:0 .7:-32 .84:4 1.0:0 1.2:16 1.45:0")
    # Stanco: la pancia quasi a terra, il muso che pende. La coda non ce la fa piu' a tenere su il figlio: lui sta seduto sulla schiena del genitore e gli fa ombra, sbadigliando.
    do("stanco", 3.6, loop=True, y=lambda t: -15.0 + 2.6 * np.sin(TAU * 2 * t), squash=lambda t: 0.1 - 0.025 * np.sin(TAU * 2 * t), head=["0:14 1.6:17 2.0:6 2.4:9 3.0:16 3.6:14"], fn_x=10.0, ff_x=9.0, hn_x=-8.0, hf_x=-8.0, x="0:0 1.7:-2 2.1:3 3.6:0", **mine("0:1 1.9:1 1.93:0 2.5:0 2.55:1 3.6:1"), **nod("0:0 .6:0 .64:1 1.4:1 1.44:0 2.9:0 2.94:1 3.0:0 3.6:0"), **layers(b.closed(wave(0.1, 0.1, 2, -1.0)), {"flower_giro": wave(3.0, 0.2, 2, 16.0)}, q.lowered(0.7), cry("0:0 .7:0 .705:60 1.35:60 1.355:0 3.6:0"), fat("0:-.03 .6:-.03 .95:.13 1.35:.1 1.6:-.04 3.6:-.03")))
    tail["stanco"] = (wave(2.0, 0.0, 2, 46.0), wave(2.5, 0.05, 2, 68.0), wave(3.0, 0.1, 2, 62.0), ["0:10 .6:8 1.0:-6 1.4:-4 1.8:16 2.6:22 3.6:10", wave(2.0, 0.2, 2)])
    # Impaurito: arretra, si schiaccia; la coda si e' chiusa sopra al muso e il figlio, stretto davanti, trema. Chi protegge chi?
    shiver = lambda size, late=0.0: lambda t: size * np.sin(TAU * 11 * t + late)
    do("teme", 1.0, loop=True, x=lambda t: -20.0 + shiver(1.0)(t), y=-10.0, squash=0.05, dive=-4.0, head=lambda t: 8.0 + shiver(1.0, 1.0)(t), fn_x=-8.0, ff_x=-8.0, hn_x=-4.0, hf_x=-4.0, **mine("0:0 .5:0 .53:1 .6:0 1.0:0"), **nod("0:1 .3:1 .32:0 .8:0 .82:1 1.0:1"), **layers(b.closed(1.1), {"flower_lungo": -0.2, "flower_largo": -0.2}, q.raised(lambda t: 0.9 + 0.08 * np.sin(TAU * 10 * t), 0.0), p.raised(0.8), fat(-0.13)))
    tail["teme"] = (98.0, lambda t: 92.0 + shiver(1.0, 0.5)(t), lambda t: 60.0 + shiver(1.5, 1.0)(t), lambda t: 24.0 + shiver(3.0, 2.0)(t))
    # Pronto: piantato, il muso basso, la coda carica all'indietro come un braccio di catapulta; in punta il figlio fa i saltelli, mira, non sta piu' nella pelle.
    do("pronto", 1.2, loop=True, y=wave(1.6, 0.0, 2, -6.0), x=wave(1.5, 0.1, 1, 4.0), dive=5.0, head=wave(2.0, 0.2, 2, 5.0), fn_x=6.0, ff_x=8.0, hn_x=-6.0, hf_x=-4.0, **mine(0.0), **layers(b.closed(0.8), q.raised(wave(0.12, 0.0, 2, 0.6), 0.03), p.raised(wave(0.12, 0.2, 2, 0.6)), {"kid_y": lambda t: 9.0 * np.abs(np.sin(TAU * 1.5 * t))}, fat(lambda t: 0.06 - 0.1 * np.abs(np.cos(TAU * 1.5 * t)) ** 6)))
    tail["pronto"] = (wave(3.0, 0.0, 2, -30.0), wave(4.0, 0.1, 2, -52.0), wave(5.0, 0.2, 2, -72.0), wave(8.0, 0.3, 1, -6.0))
    # Contento: un colpo di coda e su il figlio, un colpo e su il figlio; lui lo guarda da sotto, e gli occhi gli ridono.
    do("esulta", y=".08:-6 .18:4 .3:-3 .38:-6 .48:4 .62:0", head=".08:6 .22:-22 .34:-8 .52:-22 .66:0", rear=".08:-2 .22:5 .36:0 .52:5 .66:0", **mine(".14:0 .17:1 .56:1 .59:0"), **nod(".1:0 .13:1 .3:1 .33:0 .42:0 .44:1 .58:1 .6:0"), **layers(b.closed(".08:.3 .2:-1.0 .5:-1.0 .66:0"), b.flutter([".1~.56:0:7:.14"]), cry(".12:0 .125:60 .3:60 .305:0 .42:0 .425:60 .6:60 .605:0"), fat(".08:-.1 .16:.1 .3:0 .36:-.14 .46:.1 .6:0 .66:0")))
    tail["esulta"] = (".08:-24 .16:22 .3:4 .38:-24 .46:22 .6:0", ".08:-30 .17:26 .3:4 .38:-30 .47:26 .62:0", ".08:-34 .18:20 .3:6 .38:-32 .48:18 .63:0", ".1:-20 .2:60 .3:0 .4:20 .5:-60 .64:0")
    # Vinto: si impenna fiero e lancia il figlio altissimo: lui fa la ruota, strilla di gioia, e ricade giusto giusto in cima alla coda, che si piega e lo culla.
    do("trionfa", y=".1:-9 .22:3 .8:3 .96:-5 1.08:0", rear=".1:-5 .24:23 .72:21 .88:6 1.04:0", x=".1:4 .24:-8 .8:-6 1.0:0", head=".1:12 .24:-16 .5:-26 .72:-22 .9:0 1.05:0", front=".1:0 .16:.85 .76:.85 .9:0", fn_x=".16:0 .3:10 .42:-2 .54:10 .66:-2 .8:0", ff_x=".16:0 .3:-2 .42:10 .54:-2 .66:10 .8:0", **mine(".28:0 .31:1 .76:1 .8:0"), **nod(".82:0 .85:1 1.0:1 1.03:0"),
       **layers(b.closed(".1:.5 .26:-1.0 .8:-1.0 1.05:0"), q.raised(".16:0 .28:.7 .8:.6 1.0:0", 0.01), cry(".2:0 .205:60 .84:60 .845:0"), shout(".3:0 .305:60 .72:60 .725:0"), fat(".1:-.1 .2:.15 .8:.1 .88:-.2 .98:.08 1.08:0")))
    tail["trionfa"] = (".1:-40 .2:30 .34:14 .74:10 .84:12 .92:-16 1.02:6 1.12:0", ".1:-52 .21:12 .34:-20 .74:-26 .84:-22 .93:-30 1.03:8 1.12:0", ".1:-60 .22:-40 .34:-76 .74:-80 .84:-74 .94:-44 1.04:10 1.12:0", ".1:-20 .22:20 .84:0 .92:-14 1.02:8 1.12:0")
    # Sussulta: la coda scatta su dritta come un punto esclamativo, col figlio in cima a occhi sbarrati; il genitore fa mezzo passo indietro e gli si mette davanti.
    do("sussulta", x="^.05:-16 .3:-13 .56:0", y="^.05:9 .12:0 .3:-3 .56:0", rear="^.05:7 .14:-2 .3:0", head="^.05:-20 .2:-12 .56:0", fn_x="^.06:-8 .3:-8 .5:0", ff_x="^.06:-8 .3:-8 .5:0", fn_y="^.04:9 .1:0", ff_y="^.04:11 .1:0", **mine("0:0 .4:0 .43:1 .5:0"), **nod("0:0 .3:0 .33:1 .4:0"), **layers(b.closed("^.05:1.1 .3:.8 .56:0"), q.raised("^.05:1.2 .3:.8 .56:0", 0.0), p.raised("^.05:1.2 .3:.8 .56:0"), {f"tail{k}_lungo": "^.05:.14 .16:.06 .5:0" for k in (1, 2, 3)}, cry("^.05:60 .22:60 .225:0"), fat("^.05:.14 .16:-.04 .3:.03 .5:0")))
    tail["sussulta"] = ("^.05:36 .16:28 .34:20 .57:0", "^.055:4 .16:-6 .34:0 .58:0", "^.06:-86 .16:-72 .34:-40 .59:0", "^.06:-10 .16:6 .34:0 .59:0")
    for title, hows in tail.items():
        aimed(made[title], recipe, *hows)
    rig_cactus.grounded(made, recipe, recipe.EDGES, 0.0, {"cade": "0:0 .3:0 .55:1 1.9:1", "si_rialza": "0:1 .4:1 .6:0 1.6:0"}, 1.0)
    thrown(made, recipe)
    quicken(made, "cade", 1.25)      # chi lo guarda da nemico lo vede a terra poco piu' di un secondo: deve arrivarci
    made["teme"]["slow"] = (0.5, ["tail1", "tail2", "tail3", "kid"])      # la coda e' lunga: si chiude sul muso piano, senza scatti
    return snapped(made, half=False)


def thrown(made, recipe):
    """Il figlio quando vola per conto suo, e la spina che sputa."""
    fly = lambda *a: rig_cactus.flown(made, recipe, *a)
    fly("morde", "kid", ".44:0 .465:1 .84:1 .98:0", ".44:112 .485:150 .52:152 .62:120 .74:60 .86:0 1.0:-10", ".44:150 .485:56 .52:54 .62:200 .72:262 .84:236 .98:166", ".44:40 .485:150 .52:150 .8:320 .98:360")
    fly("soffia", "show_dart", "0:1 1.1:1", ".37:112 .42:146 .5:178 .58:206", "0:146", "0:0")
    fly("trionfa", "kid", ".2:0 .235:1 .82:1 .88:0", ".2:-20 .3:-24 .5:-30 .7:-42 .86:-48", ".2:206 .34:272 .5:294 .66:272 .82:220 .88:206", ".2:0 .5:-210 .8:0")
    fly("esulta", "kid", ".16:0 .19:1 .31:1 .35:0 .46:0 .49:1 .61:1 .65:0", ".16:-10 .34:-10 .46:-10 .64:-10", ".16:182 .25:226 .33:176 .46:182 .55:232 .63:176", ".16:0 .32:0 .34:0")
