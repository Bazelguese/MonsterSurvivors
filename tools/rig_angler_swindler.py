"""Rana pescatrice, stadio 2: il truffatore elettrico. Le due esche sono le sue mani: le strofina, fa schioccare la scintilla fra le punte come
uno schiocco di dita, ne porge una e tiene l'altra dietro la schiena. Colpisce avvicinando le punte davanti al muso: scocca l'arco, e lui
ci morde attraverso. Schiva lasciando li' le luci accese e tirando via il corpo. Quando sviene e' colpa sua: le punte si toccano, si da'
la scossa, si irrigidisce e casca di pancia con le esche flosce."""

import numpy as np

from rig_angler import GONE, bring, flicker, lights, placer, ride, tie, with_the_head
from rig_float import EVEN, afloat, lay_down, off_ground, stride
from rig_four import TAU, book, curve, layers, rise
from rig_moves import wave

LIMP_HIGH, LIMP_LOW = [150, 200, 246, 234, 190, 172, 178], [-40, -14, 0, 4, -4, -6, 4]       # le esche flosce a terra, contate dal terreno
LURES = [((110, 243), "under4"), ((98, 250), "under5"), ((84, 250), "under6"), ((66, 241), "under7"), ((33, 208), "under7"), ((50, 232), "under7"), ((32, 214), "under7"), ((35, 222), "under7"), ((41, 229), "under7"), ((16, 154), "high9"), ((26, 144), "high9"), ((26, 128), "high8"), ((9, 150), "high9"), ((22, 150), "high9"), ((8, 120), "high9")]      # l'orlo di fuori delle esche
BELLY = LURES + [((x, y), "body") for x, y in ((96, 194), (112, 189), (130, 184))] + [((62, 204), "jaw"), ((48, 203), "jaw"), ((80, 199), "head")]


def clips(r, strands, bones, picture, arcs):
    made, write = book(r)
    high, low = strands
    tips = [f"show_off_{n}" for n in (*high.names[-2:], *low.names[-2:])]

    wait = {}

    def lamp(clip, off="0:0", quiet="0:0", quiet_low="0:0", arc="0:0", glint=0.0, glint_low=0.0, bolt=0.0, sky=0.0, fat=1.0, aim=0.0, turn=0.0, sink=0.0):
        """off = le punte spente; quiet = i fulmini del disegno spenti (quiet_low = solo quello dell'esca bassa); arc = l'arco fra le due punte; glint, glint_low, bolt = quanto si
        vedono i luccichii e la scarica (0 = niente); aim = dove punta la scarica (0 = in avanti, -90 = in su)."""
        s, loop, t = clip["seconds"], clip["loop"], clip["tracks"]
        dark = lights(s, off, loop)
        for name in tips:
            t[f"{name}.lungo"] = dark
        hush = np.maximum(dark, lights(s, quiet, loop))
        n = np.arange(len(hush))
        for k, (wires, tracts) in enumerate(arcs):
            # I fulmini del disegno: accesi quasi sempre, ognuno salta un attimo per conto suo.
            blink = np.isin((n // 3 + 5 * k) % 17, (3, 9 + k)) & (n > 5) & (n < len(n) - 6)
            wait[(id(clip), k)] = (clip, wires, tracts, np.maximum.reduce([hush, blink.astype(float), lights(s, quiet_low, loop) * (k == 2)]))
        jump = lights(s, arc, loop) * (1 - dark) * ((n // 2) % 7 != 3)
        for bone in ("show_arc_a", "show_arc_b"):
            t[f"{bone}.lungo"] = jump
        for name, size in (("glint_a", glint), ("glint_b", glint_low)):
            size = np.clip(curve(s, size, loop), 0, None)
            t[f"{name}.lungo"] = flicker(np.maximum(size - 1, GONE), 0.0, 0.1, -0.07, 0.04)
            t[f"{name}.largo"] = EVEN * t[f"{name}.lungo"]
            t[f"{name}.giro"] = curve(s, turn, loop)
        long = np.clip(curve(s, bolt, loop), 0, None)
        t["bolt.lungo"] = np.maximum(long - 1, GONE)
        t["bolt.largo"] = flicker(np.maximum(np.where(long > 0.02, np.clip(long * 1.6, 0, 1) * fat, 0.0) - 1, GONE), 0.0, -0.4, 0.2, -0.2) + 0.4 * t["bolt.lungo"]
        clip["sink"] = float(sink)
        high_up = np.clip(curve(s, sky, loop), 0, None)      # la scarica di chiama: parte dalla punta dell'esca alta, dritta al cielo
        t["sky.lungo"] = np.maximum(high_up - 1, GONE)
        t["sky.largo"] = flicker(np.maximum(np.where(high_up > 0.02, np.clip(high_up * 1.4, 0, 1.1), 0.0) - 1, GONE), 0.0, -0.35, 0.15, -0.15) + 0.4 * t["sky.lungo"]
        t["bolt.giro"] = -90.0 + curve(s, aim, loop) - t["body.giro"] - t["head.giro"]

    def finish(clip, gape, fangs=0.42):
        s, loop, t = clip["seconds"], clip["loop"], clip["tracks"]
        t["jaw.giro"] = t.get("jaw.giro", 0.0) + curve(s, gape, loop)
        t["show_fangs.lungo"] = (t["jaw.giro"] > 30.0 * fangs).astype(float)
        for name in ("lid_near", "lid_far"):
            shut = np.asarray(t[f"{name}.lungo"], float)
            t[f"{name}.lungo"], t[f"{name}.largo"] = np.where(shut < 0.42, 0.0, shut), np.where(shut < 0.42, -0.99, 0.0)      # l'occhio e' storto: a un filo di palpebra non sta bene niente

    def do(title, s=None, loop=False, hi=(), lo=(), tilt=False, sway=None, sway_low=None, lag=None, gape=0.0, light=None, more=(), **how):
        turn = None
        if tilt:
            turn = [how.get("roll", 0.0), how.get("head", 0.0)]
        write(title, s, loop, **layers(how, *more))
        clip = made[title]
        s, t = clip["seconds"], clip["tracks"]
        for strand, moments, waves, tilts in ((high, hi, sway, turn), (low, lo, sway_low or sway, turn and turn[:1])):
            for name, values in strand.to(s, list(moments) or [(0, None)], loop, tilts, lag, waves).items():
                t[f"{name}.giro"] = values
        finish(clip, gape)
        lamp(clip, **(light or {}))

    swing = lambda much, times=1, late=0.09, start=0.0: lambda u, k: much * (k + 1) / 7 * np.sin(TAU * (times * u - late * k + start))
    close_up, close_low = [70, 92, 132, 178, 220, 250, 268], [-60, -90, -150, -186, -206, -212, -212]      # le punte si sfiorano davanti al muso

    # Fermo: nuota sul posto a esse e si strofina le mani: le punte si cercano, scocca lo schiocco, lui se la ride e le riapre come se niente fosse.
    do("fermo", 4.8, loop=True, y="0:0 1.3:4 2.3:-2 3.4:3 4.8:0", x="0:0 1.4:-3 2.2:4 3.2:0 4.8:0", roll="0:0 1.2:3 2.3:-4 3.5:2 4.8:0", head="0:0 1.1:-4 2.1:5 2.9:-3 3.8:2 4.8:0", tail=wave(10.0, 0.0, 3),
       hi=[(0, None), (1.0, [48, 48, 68, 106, 156, 204, 244]), (1.9, close_up), (2.1, [66, 90, 132, 180, 222, 246, 258]), (2.7, [50, 54, 78, 120, 172, 222, 262]), (3.7, [56, 66, 92, 134, 180, 224, 256])],
       lo=[(0, None), (0.9, [-60, -76, -112, -156, -196, -222, -236]), (1.9, close_low), (2.1, [-60, -92, -154, -190, -204, -206, -204]), (2.8, [-60, -78, -116, -164, -210, -240, -250])], sway=swing(4.0, 2), sway_low=swing(5.0, 2, 0.09, 0.3), lag=0.03,
       fin=wave(9.0, 0.2, 3), fin2=wave(9.0, 0.35, 3), finfar=wave(10.0, 0.6, 3), finback=wave(10.0, 0.4, 3), dorsal=wave(3.0, 0.2, 3), up=wave(5.0, 0.3, 3), low=wave(5.0, 0.3, 3), gape="0:0 1.7:0 2.05:7 2.5:2 3.0:0 4.8:0",
       lid="0:.2 1.4:.2 1.8:.34 2.1:.34 2.5:.2 3.6:.2 3.68:1 3.8:.2 4.8:.2", pupil_x="0:0 1.6:0 1.9:1.5 2.6:1.5 3.0:-.6 4.8:0", light=dict(arc="0:0 1.86:1 2.2:0", glint="0:0 1.8:0 1.9:.5 2.1:.7 2.24:0 4.8:0", glint_low="0:0 1.8:0 1.92:.5 2.12:.6 2.24:0 4.8:0"))
    # Cammina: il predatore che gironzola: testa da una parte e coda dall'altra, le esche molleggiano come mani in tasca.
    do("cammina", 1.5, loop=True, x=wave(2.0, 0.1, 1), y=wave(3.0, 0.0, 1), roll=wave(6.0, 0.0, 1), head=wave(8.0, 0.42, 1), tail=wave(34.0, 0.25, 1), sway=swing(11.0, 1, 0.12), sway_low=swing(12.0, 1, 0.12, 0.45), lag=0.0,
       fin=wave(14.0, 0.1, 1, 6.0), fin2=wave(12.0, 0.25, 1), finfar=wave(14.0, 0.6, 1), finback=wave(14.0, 0.4, 1), dorsal=wave(6.0, 0.3, 1), up=wave(10.0, 0.5, 1), low=wave(10.0, 0.5, 1), lid=0.2)
    # Corre: due colpi di coda e una scivolata, le esche tese in avanti come antenne che fiutano.
    do("corre", 0.9, loop=True, x="0:0 .15:8 .4:5 .65:-3 .9:0", y="0:0 .2:-3 .45:4 .7:2 .9:0", roll="0:7 .14:-6 .28:5 .42:-2 .65:0 .9:7", head="0:-7 .14:7 .28:-6 .42:3 .65:0 .9:-7", tail="0:-30 .13:34 .27:-32 .41:20 .55:-6 .7:0 .9:-30", up=wave(12.0, 0.4, 2), low=wave(12.0, 0.4, 2),
       hi=[(0, [56, 60, 88, 132, 178, 212, 232]), (0.45, [44, 40, 62, 104, 154, 198, 226])], lo=[(0, [-60, -84, -134, -176, -200, -204, -200]), (0.45, [-60, -74, -112, -156, -190, -204, -204])], sway=swing(7.0, 2), lag=0.02,
       fin="0:20 .28:26 .5:-8 .9:20", fin2="0:8 .5:-10 .9:8", finfar="0:-16 .5:10 .9:-16", finback="0:14 .28:18 .55:-10 .9:14", dorsal=wave(6.0, 0.2, 2, -6.0), gape=wave(4.0, 0.0, 1, 7.0), lid=0.14)
    # Galoppa: lo squalo: esche tirate indietro lungo i fianchi, bocca socchiusa, tutto il corpo che frusta.
    do("galoppa", 0.64, loop=True, x=wave(3.0, 0.1, 2), y=wave(4.0, 0.0, 1), roll=wave(8.0, 0.0, 2, 3.0), head=wave(10.0, 0.45, 2), tail=wave(46.0, 0.3, 2), up=wave(16.0, 0.55, 2), low=wave(16.0, 0.55, 2), squash=wave(0.03, 0.2, 2, 0.05),
       hi=[(0, [36, 14, 4, 0, -4, -6, -8])], lo=[(0, [-50, -30, -14, -6, -2, 0, 4])], sway=lambda u, k: 12.0 * (0.3 + k / 8) * np.sin(TAU * (2 * u - 0.12 * k)), sway_low=lambda u, k: 12.0 * (0.3 + k / 7) * np.sin(TAU * (2 * u - 0.13 * k + 0.4)), lag=0.0,
       fin=wave(8.0, 0.2, 2, 34.0), fin2=wave(8.0, 0.35, 2, 10.0), finfar=wave(8.0, 0.5, 2, 26.0), finback=wave(8.0, 0.4, 2, 20.0), dorsal=wave(4.0, 0.2, 2, -20.0), gape=wave(4.0, 0.0, 2, 14.0), lid=0.3, light=dict(quiet_low="0:1 .64:1"))
    # Colpisce: avvicina le due punte davanti al muso, scocca l'arco; poi spalanca, le esche si aprono come una tenda e morde attraverso.
    do("morde", x=".12:-10 .3:-26 .36:-30 .46:30 .56:26 .74:6 1.0:0", y=".14:2 .3:5 .46:-4 .6:0 1.0:0", roll=".14:4 .3:8 .37:-9 .46:7 .58:-3 .8:0", head=".3:10 .38:-20 .455:15 .52:8 .6:12 .78:-4 1.0:0", squash=".3:.07 .4:-.08 .47:.06 .6:0",
       hi=[(0.2, close_up), (0.34, [66, 90, 132, 180, 222, 246, 258]), (0.44, [40, 24, 30, 60, 110, 160, 200]), (0.6, [36, 24, 34, 70, 124, 176, 216]), (0.84, [50, 50, 74, 114, 166, 214, 256])], lo=[(0.2, close_low), (0.34, [-60, -92, -154, -190, -204, -206, -204]), (0.44, [-56, -54, -60, -86, -122, -154, -174]), (0.62, [-58, -60, -76, -108, -148, -178, -194]), (0.84, [-60, -76, -110, -152, -192, -214, -226])], lag=0.008,
       tail=".12:14 .3:-30 .37:-34 .46:40 .56:-16 .7:10 .95:0", up=".3:-12 .46:18 .6:-6 .8:0", low=".3:-12 .46:18 .6:-6 .8:0", fin=".14:-10 .3:-22 .46:32 .62:6 .9:0", fin2=".3:-12 .47:20 .7:0", finfar=".3:20 .47:-24 .75:0", finback=".3:-14 .47:22 .75:0", dorsal=".3:10 .46:-14 .7:0",
       gape=".18:0 .3:6 .365:12 .41:50 .435:52 .462:-3 .54:0 .6:7 .66:0", lid=".1:.2 .3:.4 .36:0 .46:.3 .7:.2 1.05:0", light=dict(arc=".17:1 .43:0", quiet=".17:1 .4:0", glint=".14:0 .2:.4 .34:1.0 .42:.5 .47:0", glint_low=".14:0 .2:.4 .34:1.0 .42:.5 .47:0", turn=".1:0 .5:40 1.15:40"))
    # Piomba: finge di andarsene in su con la coda, poi si rovescia e scende a piombo con le due esche davanti come i rebbi di una forca.
    do("piomba", x=".14:-10 .28:-16 .5:6 .66:18 .8:14 1.0:2 1.2:0", y=".14:-2 .24:4 .44:44 .56:58 .67:40 .76:24 .9:12 1.1:-2 1.25:0", roll=".14:-8 .28:-22 .44:20 .56:62 .67:74 .78:60 .95:12 1.1:-6 1.25:0", head=".28:-14 .44:16 .58:4 .68:-14 .8:-6 1.0:0", squash=".14:.06 .28:.1 .42:-.07 .6:-.07 .69:.15 .82:-.03 .95:0",
       hi=[(0.24, [60, 100, 150, 206, 250, 280, 300]), (0.42, [70, 86, 114, 150, 186, 204, 210]), (0.6, [96, 126, 156, 182, 196, 190, 178]), (0.69, [92, 118, 146, 174, 200, 206, 196]), (0.9, [50, 50, 72, 112, 164, 212, 250])], lo=[(0.24, [-60, -100, -170, -230, -262, -276, -280]), (0.42, [-60, -92, -146, -184, -196, -192, -186]), (0.6, [-60, -106, -160, -184, -182, -178, -176]), (0.69, [-60, -100, -150, -178, -190, -190, -186]), (0.92, [-60, -78, -114, -160, -204, -230, -240])], lag=0.006,
       tail=".14:-18 .28:26 .42:-34 .56:14 .68:36 .82:-18 1.0:8 1.2:0", up=".28:10 .44:-14 .7:16 .9:0", low=".28:10 .44:-14 .7:16 .9:0", fin=".28:-26 .44:34 .6:44 .7:-20 .9:8 1.1:0", fin2=".28:-10 .5:14 .7:-14 .9:0", finfar=".28:18 .5:-26 .7:20 .95:0", finback=".28:-14 .5:24 .7:-16 .95:0", dorsal=".5:-16 .7:10 .9:0",
       gape=".28:0 .46:16 .6:36 .67:44 .73:6 .9:0", lid=".2:.3 .34:.1 .66:.1 .7:.5 .8:.2 1.3:0", light=dict(quiet=".3:1 .8:0", arc=".5:1 .66:0", glint=".5:0 .6:.5 .675:.5 .78:.4 .9:0", glint_low=".5:0 .6:.5 .675:.5 .78:.4 .9:0", turn=".5:0 .8:50 1.4:50"))
    # Lancia: raccoglie le esche e le carica dietro la testa; poi le punta tutte e due in avanti e la scarica parte dritta dalla bocca, fra una punta e l'altra.
    do("soffia", x=".12:4 .25:14 .32:16 .37:-26 .5:-30 .7:-8 .95:0", y=".14:-3 .28:3 .37:5 .5:4 .8:0", roll=".14:-4 .3:-12 .37:2 .5:0 .7:3 .95:0", head=".28:-12 .33:-14 .37:8 .5:6 .7:-2 .95:0", puff=".1:0 .28:.09 .33:.1 .38:-.05 .55:0",
       hi=[(0.16, [50, 44, 50, 78, 126, 176, 220]), (0.29, [30, 14, 24, 62, 116, 172, 222]), (0.355, [50, 40, 60, 112, 176, 212, 184]), (0.5, [52, 44, 66, 118, 180, 212, 186]), (0.72, [48, 44, 64, 104, 158, 210, 250])], lo=[(0.16, [-60, -80, -120, -170, -220, -256, -276]), (0.29, [-60, -100, -164, -230, -276, -300, -310]), (0.355, [-60, -92, -152, -194, -210, -200, -182]), (0.5, [-60, -92, -154, -196, -212, -202, -184]), (0.74, [-60, -78, -114, -158, -200, -228, -240])], lag=0.004,
       tail=".28:24 .33:26 .38:-32 .52:12 .7:-6 .95:0", up=".28:10 .38:-16 .55:0", low=".28:10 .38:-16 .55:0", fin=".28:-24 .33:-26 .38:34 .52:26 .8:0", fin2=".28:-10 .38:16 .6:0", finfar=".28:18 .38:-26 .6:0", finback=".28:-12 .38:20 .6:0", dorsal=".28:12 .38:-16 .6:0", pupil_x=".14:1 .5:1.2 .8:0",
       gape=".28:4 .335:8 .36:38 .5:34 .58:8 .7:0", lid=".18:.2 .28:.45 .34:.45 .36:.05 .52:.1 .6:.4 .8:.2 1.1:0", light=dict(quiet=".14:1 .62:0", glint=".12:0 .2:.5 .3:1.2 .36:1.0 .5:.8 .54:0", glint_low=".33:0 .36:1.0 .5:.8 .54:0", fat=1.5, bolt=".335:0 .355:1.4 .48:1.5 .53:0", turn=".1:0 .5:70 1.15:70"))
    # Posa: tende il cavo: appoggia una punta a terra di qua e l'altra di la', e fra le due resta il filo acceso; si tira indietro sornione.
    do("posa", x=".16:6 .32:10 .5:8 .62:-10 .8:-4 1.0:0", y=".14:6 .32:40 .42:44 .5:42 .62:20 .8:0", roll=".14:-5 .32:20 .42:16 .5:21 .62:-8 .8:2 1.0:0", head=".14:-6 .32:10 .5:12 .64:-10 .85:0", tilt=True,
       hi=[(0.16, [60, 70, 104, 150, 196, 232, 262]), (0.33, [90, 122, 164, 208, 246, 264, 272]), (0.42, [84, 116, 158, 202, 240, 260, 270]), (0.5, [92, 124, 166, 210, 248, 266, 274]), (0.66, [44, 40, 58, 98, 152, 206, 256])], lo=[(0.16, [-60, -84, -126, -166, -196, -214, -222]), (0.33, [-64, -96, -128, -146, -146, -130, -112]), (0.42, [-62, -92, -124, -142, -144, -130, -114]), (0.5, [-64, -96, -128, -146, -146, -130, -112]), (0.68, [-60, -78, -116, -166, -216, -250, -266])], lag=0.008,
       tail=".14:-12 .32:22 .5:26 .63:-26 .8:8 1.0:0", up=".5:10 .64:-12 .85:0", low=".5:10 .64:-12 .85:0", fin=".32:20 .5:24 .64:-20 .9:0", fin2=".5:10 .64:-12 .9:0", finfar=".32:-14 .64:18 .9:0", finback=".5:14 .64:-14 .9:0", gape=".5:0 .62:12 .8:4 .95:0", lid=".1:.2 .6:.2 .66:.5 .86:.5 .95:.2 1.1:0", pupil_x=".14:1.5 .9:1.5 1.05:0",
       light=dict(quiet=".24:1 .9:0", arc=".34:1 .6:0", glint=".3:0 .36:.8 .43:.4 .5:.9 .6:.3 .66:0", glint_low=".3:0 .38:.7 .44:.4 .52:.65 .6:.3 .66:0", off=".61:1 .8:0"))
    # Chiama: si drizza in verticale con le esche tese come due antenne: l'arco sale fra le punte, e la scarica va al cielo.
    do("chiama", x=".14:-4 .3:-10 .84:-10 1.05:2 1.2:0", y=".14:-10 .3:0 .46:-4 .6:0 .72:-6 .84:-2 1.0:-4 1.2:0", roll=".14:12 .3:-44 .46:-36 .6:-46 .72:-38 .84:-46 1.0:6 1.18:0", head=".14:8 .3:-10 .84:-14 1.0:6 1.2:0", tilt=True,
       hi=[(0.14, [60, 84, 120, 164, 206, 238, 260]), (0.3, [2, -26, -24, 20, 100, 160, 112]), (0.62, [6, -22, -18, 26, 96, 154, 106]), (0.84, [10, -16, -12, 30, 92, 140, 96]), (1.02, [46, 46, 68, 110, 164, 214, 256])], lo=[(0.14, [-60, -84, -126, -170, -204, -224, -232]), (0.3, [-100, -140, -184, -222, -252, -266, -270]), (0.62, [-104, -144, -188, -226, -256, -268, -272]), (0.84, [-108, -150, -196, -234, -262, -272, -274]), (1.02, [-60, -78, -114, -160, -206, -236, -250])], sway=lambda u, k: 2.0 * k / 7 * np.sin(TAU * 8 * u) * (0.2 < u < 0.7), lag=0.01,
       tail=".14:-14 .3:26 .46:8 .6:28 .72:10 .84:32 1.0:-12 1.2:0", up=".3:10 .84:12 1.0:0", low=".3:10 .84:12 1.0:0", fin=".3:-30 .46:-14 .6:-32 .72:-16 .84:-38 1.0:10 1.2:0", fin2=".3:-10 .84:-14 1.0:0", finfar=".3:24 .84:30 1.0:0", finback=".3:-16 .84:-20 1.0:0", gape=".28:0 .36:14 .5:8 .7:12 .74:36 .88:38 .98:0", lid=".2:.2 .7:.2 .74:.6 .9:.6 1.0:.1 1.2:0",
       light=dict(quiet=".26:1 .96:0", arc=".32:1 .7:0", glint=".28:0 .34:.7 .5:.4 .62:.9 .74:1.1 .88:1.0 .95:0", glint_low=".28:0 .4:.7 .54:.4 .66:.9 .76:1.0 .88:.8 .95:0", sky=".7:0 .725:.8 .88:.88 .94:0", turn=".28:0 .9:80 1.3:80"))
    # Incita: porge un'esca come una mano da stringere, la agita su e giu'; l'altra la tiene dietro la schiena, a dita incrociate. Poi lo schiocco: affare fatto.
    do("incita", x=".16:-6 .34:8 .8:8 1.0:-6 1.3:0", y=".16:4 .34:-6 .48:2 .62:-6 .76:2 .92:-4 1.06:10 1.24:0", roll=".16:-6 .34:14 .8:12 1.0:-10 1.3:0", head=".16:-8 .34:10 .48:-2 .62:10 .76:-2 .9:8 1.04:-12 1.3:0",
       hi=[(0.2, [40, 28, 34, 60, 100, 140, 166]), (0.36, [24, 0, -10, -8, 6, 34, 66]), (0.8, [24, 0, -10, -6, 10, 40, 74]), (1.02, close_up), (1.14, [66, 90, 132, 180, 222, 246, 258])], lo=[(0.18, [-60, -80, -120, -166, -206, -232, -246]), (0.34, [-60, -96, -156, -194, -200, -190, -180]), (0.48, [-60, -92, -150, -198, -222, -220, -210]), (0.62, [-60, -96, -156, -192, -196, -186, -176]), (0.76, [-60, -92, -150, -198, -222, -220, -210]), (0.9, [-60, -96, -154, -190, -200, -196, -188]), (1.04, close_low), (1.14, [-60, -92, -154, -190, -204, -206, -204])], lag=0.01,
       tail=".16:12 .34:-18 .48:10 .62:-16 .76:10 .9:-10 1.06:26 1.3:0", up=".34:-8 1.06:10 1.3:0", low=".34:-8 1.06:10 1.3:0", fin=".34:16 .62:16 .8:10 1.04:-28 1.3:0", fin2=".34:8 1.04:-12 1.3:0", finfar=".34:-12 1.04:20 1.3:0", finback=".34:10 1.04:-14 1.3:0", gape=".3:0 .4:9 .8:9 .95:4 1.06:18 1.2:4 1.35:0", lid=".2:.2 .85:.2 .98:.2 1.04:1 1.12:1 1.18:.2 1.5:0", pupil_x=".2:1.5 .9:1.5 1.1:0",
       light=dict(glint=".98:0 1.05:1.4 1.18:1.1 1.28:0", glint_low=".3:0 .36:.6 .8:.5 .95:.4 1.05:1.4 1.18:1.1 1.28:0", arc="1.02:1 1.2:0", turn="0:0 .9:0 1.2:60 1.5:60"))
    # Colpito: va in corto: le esche sfuggono di mano, frustano per conto loro e si danno la scossa addosso.
    do("colpito", 0.95, x=".05:-14 .12:-34 .26:-26 .42:-14 .5:-20 .7:-4 .88:0", y=".06:6 .14:12 .26:24 .44:-2 .52:4 .8:0", roll=".05:-12 .13:-26 .26:16 .4:-6 .5:8 .66:-3 .85:0", head=".04:20 .1:26 .2:-18 .34:12 .48:-10 .66:4 .85:0", squash=".04:-.08 .1:-.12 .2:.07 .4:0",
       hi=[(0.09, [66, 100, 146, 190, 220, 236, 240]), (0.22, [30, 6, -4, 10, 50, 100, 150]), (0.36, [70, 100, 140, 180, 196, 190, 176]), (0.5, [36, 20, 24, 56, 110, 166, 214]), (0.68, [60, 70, 100, 144, 190, 230, 260])], lo=[(0.09, [-60, -110, -180, -226, -240, -236, -226]), (0.22, [-56, -44, -40, -56, -90, -130, -160]), (0.36, [-60, -110, -190, -250, -280, -290, -290]), (0.5, [-58, -60, -70, -100, -150, -200, -236]), (0.68, [-60, -80, -124, -176, -214, -232, -236])], lag=0.012,
       tail=".06:24 .15:-34 .3:28 .44:-16 .58:12 .8:0", up=".08:14 .2:-16 .36:8 .5:0", low=".08:14 .2:-16 .36:8 .5:0", fin=".05:-26 .14:36 .28:-20 .44:12 .7:0", fin2=".08:-12 .2:16 .4:0", finfar=".06:20 .16:-24 .32:10 .55:0", finback=".08:-14 .2:18 .4:0", gape=".04:34 .14:14 .3:4 .46:10 .6:0", lid=".03:1 .2:1 .27:.3 .47:.3 .5:1 .58:1 .68:.2 .9:0", light=dict(quiet=".04:1 .12:0 .2:1 .26:0 .5:1 .56:0", off=".04:1 .1:0", glint=".18:0 .23:.7 .3:0 .48:0 .52:.8 .6:0", glint_low=".3:0 .36:.7 .44:0"))
    # Schiva: lascia li' le luci accese, tese dove stava, e tira via il corpo da sotto: chi colpisce prende la lucina.
    do("schiva", x=".05:4 .14:-32 .3:-34 .42:-8 .52:0", y=".05:-4 .14:20 .3:22 .42:4 .52:0", roll=".05:6 .14:-28 .3:-24 .42:6 .52:0", head=".05:-6 .14:16 .3:14 .42:-4 .52:0", squash=".13:-.07 .3:-.05 .42:.04 .52:0",
       hi=[(0.08, [80, 110, 146, 178, 200, 216, 226]), (0.15, [100, 146, 186, 212, 224, 226, 222]), (0.3, [98, 142, 182, 208, 222, 226, 224]), (0.42, [60, 70, 100, 140, 184, 222, 250])], lo=[(0.08, [-60, -96, -144, -176, -190, -192, -190]), (0.15, [-66, -112, -156, -172, -168, -160, -154]), (0.3, [-66, -108, -152, -170, -168, -160, -156]), (0.42, [-60, -84, -128, -172, -204, -222, -230])], lag=0.0,
       tail=".05:-14 .14:34 .24:-14 .33:18 .44:-6 .52:0", up=".14:14 .32:-6 .46:0", low=".14:14 .32:-6 .46:0", fin=".06:16 .14:-36 .3:-26 .44:0", fin2=".14:-14 .3:-10 .46:0", finfar=".14:26 .3:20 .46:0", finback=".14:-18 .3:-12 .46:0", lid=".05:0 .12:.34 .36:.34 .48:0", pupil_x=".12:1.5 .36:1.5 .5:0", gape=".12:8 .3:8 .44:0", light=dict(glint=".08:0 .14:.6 .3:.7 .4:0", glint_low=".08:0 .14:.6 .3:.7 .4:0"))
    # Balza indietro: si arrotola a esse come una molla e si stende di colpo.
    do("balza", x="0:-10 .08:-14 .2:10 .34:4 .48:-3 .7:0", y="0:12 .16:4 .3:-8 .42:-6 .54:3 .68:0", roll="0:-20 .12:-26 .24:14 .4:6 .54:-4 .68:0", head="0:24 .1:28 .22:-16 .36:8 .5:-3 .66:0", squash="0:.05 .1:.08 .22:-.08 .42:.09 .54:-.02 .66:0",
       hi=[(0, [70, 110, 160, 214, 256, 286, 306]), (0.1, [72, 114, 166, 222, 264, 294, 314]), (0.24, [92, 120, 150, 176, 194, 204, 208]), (0.42, [48, 44, 60, 96, 146, 198, 242])], lo=[(0, [-60, -110, -180, -240, -280, -300, -310]), (0.1, [-60, -114, -188, -250, -290, -310, -320]), (0.24, [-60, -96, -140, -166, -176, -180, -180]), (0.42, [-60, -76, -108, -150, -194, -224, -238])], lag=0.008,
       tail="0:40 .1:46 .22:-40 .36:18 .5:-6 .66:0", up="0:12 .22:-14 .4:6 .55:0", low="0:12 .22:-14 .4:6 .55:0", fin="0:30 .1:36 .22:-34 .44:10 .62:0", fin2="0:12 .22:-14 .46:0", finfar="0:-20 .22:26 .5:0", finback="0:18 .22:-20 .5:0", lid="0:.3 .3:.2 .44:.6 .54:.2 .7:0")
    # Cade: le punte si toccano per sbaglio e la scossa se la prende lui: rigido come un palo, trema; poi le luci si spengono, casca di pancia e le esche gli flosciano davanti e di dietro.
    do("cade", x=".08:4 .34:0 .5:-8 1.0:-10", y=".1:10 .34:14 .47:-30 .54:-24 .62:-27 1.0:-27", roll=".08:-6 .12~.32:-12:3 .4:-16 .48:-4 .56:-14 .64:-10 1.0:-10", head=".08:-10 .12~.32:-14:4 .42:-8 .49:14 .56:2 .64:9 1.0:9", squash=".1:-.09 .34:-.08 .48:.12 .56:0 .64:.07 1.0:.07", tilt=True,
       hi=[(0.07, close_up), (0.14, [80, 88, 96, 100, 100, 98, 94]), (0.32, [82, 90, 98, 102, 102, 98, 92]), (0.46, [80, 96, 116, 136, 146, 146, 140]), (0.58, [120, 160, 200, 214, 206, 196, 190]), (0.68, [138, 184, 226, 218, 200, 196, 206]), (0.78, LIMP_HIGH), (1.0, LIMP_HIGH)], lo=[(0.07, close_low), (0.14, [-90, -110, -140, -170, -190, -196, -196]), (0.32, [-90, -110, -142, -174, -194, -200, -198]), (0.44, [-60, -60, -50, -30, 0, 26, 44]), (0.56, [-40, -20, 0, 14, 24, 30, 34]), (0.68, LIMP_LOW), (1.0, LIMP_LOW)], lag=0.004,
       tail=".08:20 .12~.32:26:5 .46:-24 .56:12 .68:-6 1.0:-6", up=".1:14 .34:14 .5:-14 .66:-6 1.0:-6", low=".1:14 .34:14 .5:-10 .66:4 1.0:4", fin=".08:-40 .32:-42 .48:36 .58:20 .68:34 1.0:34", fin2=".1:-16 .32:-16 .5:20 .66:14 1.0:14", finfar=".1:30 .32:30 .5:-24 .66:-14 1.0:-14", finback=".1:-20 .32:-20 .5:26 .66:32 1.0:32", dorsal=".1:14 .32:14 .5:-14 .68:-18 1.0:-18",
       gape=".06:0 .1:30 .32:34 .46:22 .54:4 .62:12 1.0:10", lid=".06:0 .34:0 .42:1 1.0:1", light=dict(quiet=".08:0 .1:0", off=".36:1 1.0:1", arc=".05:1 .34:0", glint=".04:0 .09:1.4 .14:.8 .3:1.0 .36:0", glint_low=".04:0 .09:1.4 .14:.8 .3:1.0 .36:0", turn="0:0 .4:90 1.0:90"))
    # Si rialza: prima una punta fa capolino e fa una scintilla, poi l'altra; si guarda in giro (l'ha visto qualcuno?) e si ricompone.
    clip = made["si_rialza"] = rise(r, made["cade"], 1.25, (0.34, 0.68), y=".2:0 .34:4 .5:34 .66:12 .82:8 1.0:-2 1.2:0", roll=".34:3 .52:-14 .7:6 .88:-4 1.05:0", head=".3:0 .46:-16 .58:12 .72:-12 .88:8 1.05:0", tail=".2:10 .34:-14 .5:26 .66:-20 .84:10 1.05:0", fin=".3:-10 .5:30 .66:-20 .86:8 1.05:0", finfar=".3:8 .5:-20 .7:14 .9:0", under5=".1:-30 .24:-40 .4:0", under6=".1:-34 .24:-44 .34:-20 .5:0", high6=".22:-24 .36:-36 .52:0", high7=".22:-26 .36:-34 .52:0")
    t = clip["tracks"]
    for lid in ("lid_near", "lid_far"):
        t[f"{lid}.lungo"] = np.clip(curve(1.25, "0:1 .3:1 .38:.3 .46:.9 .54:.2 .74:.25 .8:1 .88:.2 1.25:0"), 0, 1)
    t["jaw.giro"] = curve(1.25, "0:0 1.25:0")
    finish(clip, "0:10 .3:8 .46:2 .56:12 .7:0")
    lamp(clip, off="0:1 .2:0 .24:1 .36:0", quiet="0:1 .5:0 .58:1 .66:0", glint=".26:0 .37:.8 .46:0 .8:0 .9:.5 1.0:0", glint_low=".14:0 .21:.8 .26:0 .84:0 .94:.5 1.04:0")
    # Stanco: le esche penzolano, una fa scintille a vuoto; lui la scuote per farla ripartire e sbuffa.
    do("stanco", 3.4, loop=True, y="0:28 1.0:26 1.9:28 2.3:30 2.9:33 3.4:28", x="0:0 1.9:-2 2.2:2 3.4:0", roll="0:8 1.0:10 1.9:4 2.3:11 3.4:8", head="0:12 1.0:15 1.7:6 1.86:14 2.0:4 2.14:13 2.5:17 3.4:12", squash="0:.05 1.0:.08 1.9:0 2.35:.09 3.4:.05", tail=wave(7.0, 0.1, 1, -14.0),
       hi=[(0, [84, 118, 170, 224, 258, 268, 270]), (1.0, [86, 122, 176, 230, 262, 270, 270]), (1.75, [66, 88, 130, 180, 220, 246, 260]), (1.9, [76, 106, 154, 206, 240, 254, 258]), (2.05, [66, 86, 126, 174, 214, 240, 256]), (2.4, [90, 128, 184, 238, 266, 272, 270])], lo=[(0, [-62, -68, -80, -98, -122, -146, -160]), (1.7, [-60, -66, -78, -98, -126, -152, -168]), (2.4, [-64, -70, -80, -94, -114, -136, -150])], lag=0.03,
       up=-6.0, low=-6.0, fin="0:14 1.9:0 2.4:18 3.4:14", fin2=8.0, finfar=-12.0, finback=12.0, dorsal=-14.0, gape="0:8 1.0:12 1.8:3 2.3:16 3.4:8", lid="0:.5 1.0:.6 1.7:.3 2.1:.3 2.3:.9 2.6:.9 2.9:.5 3.4:.5", light=dict(quiet="0:1 .7:0 .76:1 1.8:0 2.0:1 2.1:0 2.2:1 3.4:1", off="0:0 .3:1 .5:0 1.1:1 1.8:0 2.3:1 2.9:0", glint="0:0 1.8:0 1.86:.5 1.96:0 2.06:.6 2.16:0 3.4:0"))
    # Impaurito: si raggomitola a esse con la coda sotto e si fa scudo con le esche incrociate davanti al muso.
    do("teme", 1.2, loop=True, x=lambda p: -16.0 + 0.9 * np.sin(TAU * 15 * p), y=wave(1.5, 0.0, 2, 2.0), roll=wave(2.0, 0.0, 1, -16.0), head=wave(2.0, 0.3, 1, 26.0), squash=0.08, tail=wave(4.0, 0.0, 3, 44.0), up=12.0, low=12.0,
       hi=[(0, [76, 112, 160, 208, 246, 276, 300])], lo=[(0, [-60, -100, -166, -216, -246, -262, -272])], sway=lambda u, k: 1.8 * np.sin(TAU * (13 * u + 0.2 * k)), lag=0.0,
       fin=wave(3.0, 0.0, 5, 34.0), fin2=14.0, finfar=wave(3.0, 0.3, 5, -22.0), finback=20.0, dorsal=-18.0, lid=0.55, pupil_x=wave(1.0, 0.0, 1, 0.5), gape=lambda p: 5.0 + 3.0 * np.sin(TAU * 12 * p), light=dict(quiet="0:1 1.2:1", off="0:1 .5:0 .56:1 1.2:1"))
    # Pronto: in guardia come un pugile, le punte che girano una attorno all'altra, un arco ogni tanto.
    do("pronto", 1.3, loop=True, x="0:-4 .3:2 .5:-5 .9:3 1.1:-5 1.3:-4", y="0:0 .25:3 .5:-3 .8:3 1.05:-3 1.3:0", roll="0:-7 .3:-3 .5:-9 .9:-2 1.1:-8 1.3:-7", head=wave(4.0, 0.3, 1, 8.0), tail=wave(16.0, 0.0, 2, 8.0), up=wave(8.0, 0.3, 2), low=wave(8.0, 0.3, 2),
       hi=[(0, [50, 44, 62, 104, 158, 206, 240]), (0.32, [62, 72, 104, 150, 198, 236, 262]), (0.65, [68, 88, 126, 172, 214, 244, 264]), (0.98, [54, 56, 82, 126, 176, 218, 246])], lo=[(0, [-60, -90, -146, -190, -214, -218, -214]), (0.32, [-60, -82, -124, -166, -196, -210, -216]), (0.65, [-60, -74, -106, -146, -184, -208, -218]), (0.98, [-60, -84, -128, -174, -208, -222, -224])], lag=0.0,
       fin=wave(10.0, 0.1, 2, -12.0), fin2=wave(8.0, 0.25, 2), finfar=wave(10.0, 0.4, 2, 10.0), finback=wave(8.0, 0.3, 2, -8.0), gape=wave(4.0, 0.0, 1, 8.0), lid=0.24, light=dict(arc="0:0 .3:1 .42:0 .94:1 1.04:0", glint=wave(0.12, 0.0, 2, 0.3), glint_low=wave(0.12, 0.5, 2, 0.3)))
    # Esulta: schiocca le dita: tac, tac.
    do("esulta", x=".12:4 .26:-4 .4:5 .55:0", y=".08:-4 .2:7 .3:0 .42:9 .56:0", roll=".1:6 .2:-10 .3:4 .42:-12 .58:0", head=".1:6 .2:-12 .3:8 .42:-14 .58:0", tail=".1:-14 .2:24 .32:-16 .44:22 .58:0", hi=[(0.12, close_up), (0.2, [44, 34, 44, 74, 122, 168, 202]), (0.3, close_up), (0.42, [40, 28, 38, 66, 112, 156, 190]), (0.55, [50, 52, 74, 114, 166, 212, 254])], lo=[(0.12, close_low), (0.2, [-60, -72, -104, -150, -200, -236, -256]), (0.3, close_low), (0.42, [-60, -70, -100, -150, -206, -246, -268]), (0.55, [-60, -76, -110, -152, -192, -218, -230])], lag=0.004,
       up=".2:8 .32:-6 .44:8 .58:0", low=".2:8 .32:-6 .44:8 .58:0", fin=".1:10 .2:-24 .3:6 .42:-28 .58:0", fin2=".2:-8 .42:-10 .58:0", finfar=".2:18 .3:-4 .42:22 .58:0", finback=".2:-12 .42:-14 .58:0", gape=".1:0 .2:14 .3:4 .42:20 .54:0", lid=".05:.2 .28:.2 .34:1 .46:1 .54:.2 .66:0", light=dict(arc=".09:1 .16:0 .27:1 .35:0", glint=".08:0 .12:1.1 .2:.2 .26:.2 .3:1.4 .44:.2 .5:0", glint_low=".08:0 .12:1.1 .2:.2 .26:.2 .3:1.4 .44:.2 .5:0", turn="0:0 .4:70 .66:70"))
    # Trionfa: l'inchino dell'imbonitore: si alza, allarga le esche come braccia, si piega fino a terra e risale con l'arco acceso sopra la testa.
    do("trionfa", x=".12:-4 .24:-8 .46:8 .6:8 .78:-4 1.05:0", y=".12:-6 .24:10 .44:-4 .58:-6 .76:16 .9:14 1.05:0", roll=".12:6 .24:-22 .44:24 .58:26 .76:-20 .9:-18 1.06:0", head=".12:6 .24:-14 .44:18 .58:20 .76:-16 .9:-14 1.06:0", tail=".12:-12 .24:22 .44:-26 .58:-22 .74:30 .86:6 .94:22 1.08:0",
       hi=[(0.24, [40, 26, 30, 50, 84, 110, 126]), (0.44, [24, 2, 0, 14, 44, 76, 100]), (0.58, [24, 2, 2, 18, 50, 84, 110]), (0.76, [50, 46, 60, 92, 132, 164, 186]), (0.92, [50, 48, 64, 96, 136, 168, 190])], lo=[(0.24, [-60, -76, -104, -128, -140, -140, -136]), (0.44, [-60, -92, -140, -170, -176, -170, -164]), (0.58, [-60, -92, -142, -174, -180, -172, -164]), (0.76, [-60, -96, -168, -226, -256, -268, -272]), (0.92, [-60, -96, -170, -230, -260, -272, -276])], lag=0.008,
       up=".24:8 .44:-10 .76:10 .92:8 1.08:0", low=".24:8 .44:-10 .76:10 .92:8 1.08:0", fin=".24:-30 .44:26 .6:26 .76:-36 .92:-30 1.08:0", fin2=".24:-10 .5:12 .76:-14 1.05:0", finfar=".24:22 .5:-18 .76:26 1.05:0", finback=".24:-14 .5:14 .76:-18 1.05:0", gape=".2:8 .4:0 .62:0 .74:24 .9:20 1.04:0", lid=".2:.2 .4:1 .62:1 .7:.2 .96:.2 1.1:0", light=dict(arc=".7:1 .98:0", glint=".2:.4 .5:.3 .66:.3 .76:1.5 .92:1.2 1.02:0", glint_low=".2:.4 .5:.3 .66:.3 .76:1.5 .92:1.2 1.02:0", turn="0:0 1.0:120 1.12:120"))
    # Sussulta: ritira le mani di scatto, come chi viene colto sul fatto.
    do("sussulta", x=".06:-6 .14:-10 .3:-3 .5:0", y=".06:-4 .15:6 .28:1 .46:0", roll=".06:6 .15:-9 .3:-3 .48:0", head=".06:-12 .16:8 .3:-4 .46:0", squash=".06:-.06 .18:.03 .4:0", hi=[(0.08, [50, 74, 124, 188, 246, 296, 330]), (0.26, [52, 72, 116, 174, 230, 280, 316]), (0.44, [52, 56, 78, 118, 164, 212, 250])], lo=[(0.08, [-60, -100, -176, -246, -296, -326, -340]), (0.26, [-60, -96, -164, -230, -280, -310, -326]), (0.44, [-60, -76, -112, -156, -194, -218, -230])], lag=0.0,
       tail=".07:26 .18:-10 .32:6 .48:0", up=".07:10 .25:0", low=".07:10 .25:0", fin=".07:-30 .24:-18 .46:0", fin2=".07:-10 .4:0", finfar=".07:22 .24:12 .46:0", finback=".07:-14 .3:0", gape=".05:16 .3:10 .45:0", pupil_x=".05:0 .1:-1.2 .24:1.5 .4:-1 .55:0", light=dict(quiet=".05:1 .4:0"))
    for clip in made.values():
        with_the_head(clip["tracks"], ("pupil",), ("body", "head"))
    afloat(made, 12.0)
    solid = [b for b in bones if not b[0].startswith(("show_arc", "bolt", "sky", "glint"))]
    ends = [((x, y), high.names[-1]) for x, y in ((15, 136), (15, 100))] + [((x, y), low.names[-1]) for x, y in ((48, 221), (48, 190))]
    off_ground(made, solid, picture, room=2.0, extra=BELLY + ends)
    lay_down(made, 0.0)
    for clip, wires, tracts, dark in wait.values():
        for wire, tract in zip(wires, tracts):
            ride(clip["tracks"], bones, wire, tract, dark)
    for clip in made.values():
        t = clip["tracks"]
        tie(t, bones, "show_arc_a", "show_arc_b", [(high.names[-1], (15, 136)), (low.names[-1], (48, 221))], 10.0)
        bring(t, bones, "glint_a", high.names[-1], (15, 136))
        bring(t, bones, "glint_b", low.names[-1], (48, 221))
        bring(t, bones, "bolt", "head", (15, 164), y=clip.pop("sink"))
        bring(t, bones, "sky", high.names[-1], (15, 143))
        place, _ = placer(t, bones, len(t["body.giro"]))
        t["sky.giro"] = 126.0 - np.degrees(place("body")[0])
    made["teme"]["slow"] = (0.4, [n for n in [b[0] for b in bones] if n.startswith(("high", "under", "wa", "wb", "wc"))] + ["glint_a", "glint_b", "bolt", "sky"])      # sono lunghe: si piegano piano
    return stride(made, cammina=66.0, corre=175.0, galoppa=430.0)
