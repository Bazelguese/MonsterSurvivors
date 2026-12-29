"""L'istrice delle lame: un sonagliere in armatura. Sta dritto, impettito, e tutto quello che ha da dire lo dice con l'acciaio:
prima di colpire batte un piede e fa cantare le lame, poi le abbassa in avanti come una fila di picche. Le lame sono rigide:
scattano una dopo l'altra, dal muso alla coda, e non ondeggiano mai come il pelo."""

import numpy as np

from rig_four import TAU, book, follow, gait, layers, later, rise
from rig_moves import wave
from rig_quills import alone, even, gone, grounded, lines_of, snapped


def clips(r, recipe):
    made, do = book(r)
    spines, names = recipe.SPINES, recipe.NAMES
    order = {n: i for i, n in enumerate(names)}
    # Le figure che le lame sanno fare: la ruota aperta, le picche in avanti, la schiena piatta, il mazzo chiuso.
    WHEEL = lines_of(spines, lambda s, k: 158.0 - 176.0 * k)
    PIKES = {n: min(v, 118.0) for n, v in lines_of(spines, lambda s, k: 172.0 - 20.0 * k).items()}
    BACK = lines_of(spines, lambda s, k: 34.0 - 30.0 * k)
    SHUT = lines_of(spines, lambda s, k: 74.0 - 24.0 * k)

    def shape(figure, how, lag=0.012, rate=None):
        """how = quanto sono messe in quella figura (0-1); lag = il ritardo dall'una all'altra."""
        return follow(figure, how, lag)

    def rattle(when, force=5.0, hertz=22.0):
        """Il tintinnio: ogni lama va contro la vicina. when = '.3~.8'."""
        a, b = when.split("~")
        return {n: [f"{a}:0", f"{a}~{b}:0:{force if i % 2 else -force}:{1.0 / hertz:.3f}"] for i, n in enumerate(names)}

    def purr(force, turns, s):
        """Lo stesso, per i momenti che girano in tondo."""
        return {n: (lambda p, i=i: force * np.sin(TAU * turns * p + np.pi * (i % 2) + 0.35 * i)) for i, n in enumerate(names)}

    def tick(starts, high=9.0, s=6.0):
        """Una lama alla volta fa un colpetto: starts = {lama: quando}."""
        return {n: f"0:0 {t:.2f}:0 {t + 0.05:.2f}:{high} {t + 0.12:.2f}:{-high * 0.35:.2f} {t + 0.2:.2f}:0 {s}:0" for n, t in starts.items()}

    def shot(which, out, back, step=0.0):
        """Le lame partono (spariscono in un attimo) e ricrescono una alla volta."""
        made = {}
        for i, n in enumerate(which):
            a, b = out + step * i, back + 0.028 * i
            made.update(even([n], f"0:0 {a:.3f}:0 {a + 0.035:.3f}:-0.96 {b:.3f}:-0.96 {b + 0.13:.3f}:0.08 {b + 0.2:.3f}:0"))
        return made

    # Fermo: di guardia. Una lama alla volta fa tic, dal muso alla coda, come chi conta le armi; a meta' la coda suona da sola e lui gira l'orecchio.
    do("fermo", 6.0, loop=True, y=wave(1.0, 0.0, 2), head="0:0 .8:0 1.1:-4 2.6:-4 2.9:3 4.4:3 4.8:0 6:0", reach="0:0 2.6:0 3.0:4 4.4:4 4.8:0 6:0", chest_lungo=wave(0.014, 0.05, 2), lid="0:0 1.02:0 1.08:1 1.16:0 2.84:0 2.9:1 2.98:0 5.2:0 5.26:1 5.34:0 6:0",
       **layers(shape(WHEEL, wave(0.045, 0.0, 2), 0.07), tick({n: 0.5 + 0.13 * i for i, n in enumerate(names)}), tick({n: 4.95 - 0.05 * i for i, n in enumerate(names)}, -6.0)), tail2=["0:0 6:0", "3.1~3.9:0:15:.055"], tail1=["0:0 3.0:0 3.15:9 3.9:9 4.2:0 6:0"], ear_near="0:0 1.9:0 1.98:-16 2.1:0 3.15:0 3.25:-22 4.0:-22 4.15:0 6:0", ear_far="0:0 2.0:0 2.08:-14 2.2:0 6:0")
    # Va: passo di marcia, pesante; a ogni piede che tocca le lame battono una volta.
    clank = lambda p: np.maximum(np.sin(TAU * (2 * p - 0.02)), 0.0) ** 3
    made["cammina"] = gait(r, 0.86, (0.0, 0.5, 0.75, 0.25), 0.64, 40.0, (15.0, 11.0), curl=(26.0, 14.0), late=0.62, y=lambda p: 1.0 + 2.6 * np.sin(TAU * (2 * p - 0.16)), roll=wave(1.6, 0.0, 1), chest=wave(1.6, 0.2, 2), hips=wave(1.6, 0.45, 2), head=wave(2.2, 0.3, 2, -4.0), tail1=wave(5.0, 0.3, 1), tail2=wave(7.0, 0.4, 1), **layers(shape(WHEEL, lambda p: 0.13 * clank(p) - 0.03, 0.012), purr(1.3, 8, 0.86)), ear_near=wave(6.0, 0.35, 2), ear_far=wave(6.0, 0.4, 2))
    # Corre: al trotto, con le lame abbassate a meta' e strette fra loro.
    made["corre"] = gait(r, 0.44, (0.0, 0.5, 0.5, 0.0), 0.45, 66.0, (22.0, 17.0), curl=(38.0, 24.0), late=0.66, y=lambda p: 3.0 + 4.2 * np.sin(TAU * (2 * p - 0.1)), x=wave(1.4, 0.2, 1, 2.0), roll=lambda p: 3.0 + 1.5 * np.sin(TAU * p) + 0.8 * np.sin(TAU * (2 * p + 0.3)), chest=wave(2.2, 0.15, 2, 1.0), hips=wave(2.4, 0.4, 2), head=lambda p: -5.0 + 2.4 * np.sin(TAU * (2 * p + 0.35)) + 1.8 * np.sin(TAU * p), tail1=wave(5.0, 0.3, 2, 6.0), tail2=wave(8.0, 0.4, 2, 6.0), **layers(shape(SHUT, 0.42), shape(BACK, lambda p: 0.1 + 0.05 * np.sin(TAU * (2 * p + 0.2)), 0.01), purr(1.6, 6, 0.44)), ear_near=wave(6.0, 0.3, 2, -16.0), ear_far=wave(6.0, 0.35, 2, -14.0))
    # Galoppa: carica a testa bassa. Raccolto le lame si chiudono, disteso si aprono: come remi.
    made["galoppa"] = gait(r, 0.46, (0.06, 0.18, 0.6, 0.5), 0.3, 98.0, (28.0, 24.0), curl=(52.0, 34.0), late=0.68, lift=lambda p: 8.0 * np.maximum(np.sin(TAU * (p - 0.12)), 0), y=lambda p: 5.0 + 7.0 * np.sin(TAU * (p - 0.08)), x=4.0, roll=lambda p: 3.0 - 7.0 * np.sin(TAU * (p + 0.2)), chest=wave(6.0, 0.02, 1), hips=wave(7.0, 0.55, 1), head=lambda p: 6.0 * np.sin(TAU * (p - 0.05)) + 2.0, tail1=wave(9.0, 0.35, 1, 10.0), tail2=wave(12.0, 0.45, 1, 8.0), **layers(shape(BACK, lambda p: 0.5 + 0.22 * np.sin(TAU * (p + 0.1)), 0.008), purr(1.4, 5, 0.46)), ear_near=wave(6.0, 0.3, 1, -26.0), ear_far=wave(6.0, 0.35, 1, -24.0))
    # Colpisce: batte il piede e fa cantare le lame; poi le abbassa tutte in avanti, come picche, e affonda. Le ritira a scatti.
    do("morde", x=".12:-5 .3:-16 .36:-16 .46:30 .54:32 .7:13 .9:0", y=".12:3 .3:-5 .36:-7 .46:-13 .56:-12 .74:2 .9:0", roll=".3:-4 .46:9 .56:9 .74:-2 .9:0", head=".12:-6 .3:-12 .36:-6 .46:26 .56:24 .74:-5 .92:0", reach=".3:-7 .46:9 .56:8 .74:0", chest=".3:-4 .46:9 .56:8 .74:0", fn_y=".06:0 .13:22 .19:0", fn_x=".06:0 .13:6 .19:0 .36:0 .45:34 .66:34 .78:0", ff_x=".38:0 .47:26 .72:26 .84:0", ff_y=".38:0 .43:10 .47:0 .72:0 .78:9 .84:0", hn_x=".5:0 .56:14 .8:14 .92:0", hn_y=".5:0 .53:8 .56:0 .8:0 .86:8 .92:0",
       **layers(rattle(".2~.36", 6.0), shape(WHEEL, ".1:0 .2:.35 .34:.4 .44:0", 0.004), shape(PIKES, ".33:0 .45:1.0 .6:.98 .68:.5 .74:.55 .84:0", 0.004), rattle(".47~.62", 3.0)), lid=".28:0 .34:.42 .6:.42 .68:0", tail1=".3:14 .46:-8 .56:4 .74:0", tail2=[".3:10 .46:-12 .74:0", ".18~.36:0:14:.05"], ear_near=".3:-14 .46:-34 .6:-30 .8:0", ear_far=".3:-14 .46:-30 .6:-28 .8:0")
    # Piomba: salta aprendo la ruota piu' che puo', e cade con la ruota che si chiude di colpo in avanti, a mannaia.
    do("piomba", y=".12:-8 .28:-16 .36:20 .47:64 .55:66 .62:40 .68:-10 .74:-13 .88:3 1.06:0", x=".28:-10 .47:4 .68:16 .92:12 1.22:0", roll=".28:-5 .38:-14 .54:-10 .62:4 .68:11 .8:5 .98:0", front=".29:0 .37:1 .58:1 .68:0", back=".31:0 .4:1 .58:.6 .68:0", fn_x=".36:0 .58:26 .68:30 .98:30 1.12:0", fn_y=".98:0 1.05:8 1.12:0", ff_x=".36:0 .58:20 .68:22 1.06:22 1.2:0", ff_y=".58:14 .68:0 1.06:0 1.13:8 1.2:0", hn_x=".58:-6 .68:8 1.0:8 1.14:0", chest=".28:4 .54:-8 .68:12 .88:0", hips=".54:7 .68:-6 .88:0", head=".28:12 .4:-10 .54:-14 .64:10 .69:22 .86:2 1.05:0", reach=".28:-4 .68:7 .95:0",
       **layers(shape(BACK, ".14:.2 .28:.55 .36:.4 .46:0", 0.004), shape(WHEEL, ".34:0 .5:1.05 .6:1.0 .67:0", 0.006), shape(PIKES, ".6:0 .69:.86 .84:.8 .9:.4 .95:.45 1.06:0", 0.004), rattle(".69~.86", 5.0)), lid=".28:.4 .4:0 .6:.42 .84:.42 .92:0", tail1=".28:10 .4:-12 .56:16 .7:-8 .9:0", tail2=".28:8 .42:-14 .58:18 .72:-10 .92:0", ear_near=".28:-10 .4:-26 .6:-30 .72:8 .9:0", ear_far=".28:-10 .4:-26 .6:-30 .72:8 .9:0")
    # Soffia: si scrolla tutto, sempre piu' forte, e le lame partono in ogni direzione; ricrescono una alla volta, clic clic clic.
    flying = ["b2", "b4", "b6", "b8", "b10", "b12"]
    do("soffia", y=".1:-3 .22:-10 .3:-11 .36:7 .46:-3 .6:0", squash=".22:.05 .3:.06 .36:-.04 .48:0", roll=[".3:0", ".08~.33:0:3.2:.05", ".36:-4 .5:0"], head=[".22:16 .3:18 .36:-14 .5:-5 .7:0", ".08~.33:0:5:.05"], reach=".22:-6 .3:-7 .36:4 .6:0", nod=".22:4 .3:5 .38:0", chest=[".36:0", ".08~.33:0:2.6:.05"], hips=[".36:0", ".08~.33:0:-2.6:.05"], fn_x=".1:0 .2:12 .8:12 .92:0", fn_y=".1:0 .15:8 .2:0 .8:0 .86:8 .92:0", hf_x=".1:0 .2:-10 .86:-10 .98:0", hf_y=".1:0 .15:8 .2:0 .86:0 .92:8 .98:0",
       **layers(shape(SHUT, ".1:.3 .24:.8 .3:.85 .355:0", 0.0), rattle(".06~.33", 7.0, 20.0), shape(WHEEL, ".3:0 .37:1.1 .5:.75 .8:.5 1.0:0", 0.0), even([n for n in names if n not in flying], ".3:0 .36:.16 .5:0"), shot(flying, 0.345, 0.62)), lid=".16:0 .22:1 .33:1 .38:0", tail1=".24:10 .36:-12 .5:4 .66:0", tail2=[".36:0", ".08~.36:0:18:.05", ".36:-14 .52:0"], ear_near=[".24:-24 .36:10 .5:0", ".08~.33:0:8:.05"], ear_far=[".24:-24 .36:10 .5:0", ".08~.33:0:8:.05"])
    # Posa: pianta un paletto: si tira su con la zampa alta e la lama piu' lunga indietro, cala tutto insieme e la lascia li' piantata davanti a se', che vibra.
    do("posa", x=".1:-4 .24:-9 .34:12 .42:9 .56:0 .9:-2 1.05:0", y=".1:-4 .24:7 .34:-13 .42:-10 .56:3 .8:2 .95:0", rear=".1:-3 .24:20 .34:-2 .5:4 .8:3 .95:0", dive=".24:0 .34:16 .42:13 .56:0", chest=".24:-6 .34:8 .5:-3 .9:-2 1.05:0", head=".1:6 .24:-22 .34:28 .42:22 .58:-9 .85:-8 1.0:0", reach=".24:-6 .34:10 .44:6 .6:0", nod=".34:8 .44:4 .56:0",
       fn_x=".06:0 .24:14 .34:38 .5:38 .62:0", fn_y=".06:0 .24:46 .34:0 .5:0 .56:10 .62:0", fn_g=".06:0 .24:-30 .34:0", ff_x=".04:0 .16:16 .78:16 .9:0", ff_y=".04:0 .1:8 .16:0 .78:0 .84:8 .9:0", hn_x=".26:0 .34:-8 .7:-8 .84:0",
       **layers({"b2": ".1:-6 .24:-46 .34:112 .37:112 .5:0"}, shape({n: BACK[n] for n in names if n != "b2"}, ".1:.1 .24:.5 .34:-.2 .42:.12 .52:-.05 .62:0", 0.006), rattle(".35~.6", 5.0), even(["b2"], ".35:0 .36:-.97 .88:-.97 1.0:.08 1.08:0")), b7_x=".28:0 .34:-6 .44:-5 .54:0", b7_y=".28:0 .34:-22 .44:-17 .54:0", lid=".3:0 .34:1 .42:1 .46:.36 .8:.36 .88:0", tail1=".24:18 .34:-10 .5:14 .85:12 1.0:0", tail2=[".24:10 .34:-12 .5:4 .66:0", ".55~.9:0:12:.055"], ear_near=".24:-14 .34:16 .5:-6 .66:0", ear_far=".24:-14 .34:16 .5:-6 .66:0")
    # Chiama: batte i piedi, si impettisce e apre la ruota una lama alla volta; poi la fa brillare: un'onda la percorre avanti e indietro.
    do("chiama", y=".1:-4 .28:5 .84:5 1.0:-3 1.14:0", rear=".1:-3 .28:9 .84:9 1.0:0", chest=".1:3 .28:-7 .84:-7 1.02:0", head=".1:8 .28:-6 .84:-6 1.0:6 1.16:0", reach=".28:-4 .84:-4 1.04:0", chest_largo=".28:.06 .84:.06 1.0:0", fn_y=".3:0 .38:26 .44:0 .52:0 .58:24 .64:0 .7:0 .76:22 .82:0", fn_x=".3:0 .38:8 .44:0 .52:0 .58:8 .64:0 .7:0 .76:8 .82:0",
       **layers(shape(WHEEL, ".1:-.12 .2:.1 .32:1.05 .84:1.0 .98:-.15 1.1:0", 0.012), {n: f"{0.44 + 0.014 * i:.3f}:0 {0.49 + 0.014 * i:.3f}:9 {0.55 + 0.014 * i:.3f}:0 {0.62 + 0.014 * (12 - i):.3f}:0 {0.67 + 0.014 * (12 - i):.3f}:-9 {0.73 + 0.014 * (12 - i):.3f}:0" for i, n in enumerate(names)}, even(names, ".12:0 .34:.14 .84:.14 .98:0", 0.012)), lid=".1:0 .3:.4 .84:.4 .94:0", tail1=".28:16 .84:16 1.0:0", tail2=[".28:10 .84:10 1.0:0", ".3~.86:0:14:.05"], ear_near=".28:10 .84:10 1.0:0", ear_far=".28:10 .84:10 1.0:0")
    # Incita: come un re che fa cavaliere qualcuno: china la testa e cala la lama piu' lunga sulla spalla del compagno, prima di qua e poi di la'.
    do("incita", x=".2:6 .5:10 1.1:10 1.36:0", y=".2:-3 .45:-8 .7:-6 .95:-8 1.12:-5 1.36:0", head=".2:-5 .45:15 .66:6 .92:17 1.1:12 1.36:0", nod=".45:6 1.1:6 1.34:0", chest=".45:6 1.1:6 1.36:0", ff_x=".1:0 .24:16 1.16:16 1.3:0", ff_y=".1:0 .17:9 .24:0 1.16:0 1.23:9 1.3:0", b1=".16:0 .36:34 1.0:36 1.24:0", b2=".16:0 .3:-10 .5:66 .56:58 .62:60 .74:22 .94:68 1.0:59 1.08:60 1.28:-6 1.38:0", **layers(shape({n: SHUT[n] for n in names[2:]}, ".2:0 .5:.45 1.05:.45 1.32:0", 0.01), {n: [f".5:0", f".5~.66:0:{4 if i % 2 else -4}:.05", f".94~1.1:0:{4 if i % 2 else -4}:.05"] for i, n in enumerate(names) if i > 1}), lid=".34:0 .44:.42 .56:.42 .6:1 1.08:1 1.16:0", tail1=".45:10 1.1:10 1.36:0", tail2=".45:-6 1.1:-6 1.36:0", ear_near=".45:-12 1.1:-12 1.36:0", ear_far=".45:-12 1.1:-12 1.36:0")
    # Colpito: suona come una cassetta di posate caduta: ogni lama sbatte per conto suo. Resta su tre zampe, poi le rimette in riga con un colpo.
    noise = [-46, 58, -72, 40, -64, 66, -38, 60, -52, 44, -58, 36, -30]
    other = [34, -40, 48, -62, 30, -44, 56, -28, 46, -50, 26, -40, 32]
    do("colpito", 1.05, x="^.06:-19 .2:-13 .34:-17 .6:-9 .86:0", y=".06:6 .16:-13 .3:-7 .6:-6 .78:3 .9:0", roll=".06:-13 .2:7 .34:-3 .6:0", head=".05:-24 .16:18 .3:-9 .44:9 .62:8 .76:-8 .92:0", reach=".06:-6 .2:0 .4:-5 .62:-5 .8:0", chest=".06:-8 .2:7 .36:0", hips=".06:6 .2:-5 .36:0", fn_y=".08:0 .2:24 .34:16 .62:18 .74:0", fn_x=".08:0 .2:-4 .34:4 .62:0 .74:0", fn_g=".08:0 .2:-22 .62:-22 .74:0", hn_x=".04:0 .12:-15 .66:-15 .8:0", hn_y=".04:0 .08:9 .12:0 .66:0 .73:8 .8:0", hf_x=".06:0 .15:-12 .74:-12 .88:0", hf_y=".06:0 .1:9 .15:0 .74:0 .81:8 .88:0",
       **{n: [f".03:0 .1:{noise[i]} .2:{other[i]} .29:{noise[i] * 0.72:.0f} .36:{noise[i] * 0.6:.0f} {0.38 + 0.038 * i:.3f}:{noise[i] * 0.6:.0f} {0.43 + 0.038 * i:.3f}:{-noise[i] * 0.16:.0f} {0.49 + 0.038 * i:.3f}:0"] for i, n in enumerate(names)}, lid=".03:1 .2:1 .26:.42 .5:.42 .6:0", tail1=".06:-14 .2:14 .4:-4 .66:0", tail2=".06:-20 .2:18 .4:-6 .66:0", ear_near=".06:16 .2:-26 .62:-22 .78:0", ear_far=".06:16 .2:-26 .62:-22 .78:0")
    # Schiva: non si sposta: abbassa la visiera. Si acquatta e chiude tutte le lame davanti a se', a riccio, poi le riapre.
    do("schiva", y=".05:2 .13:-20 .32:-20 .44:3 .53:0", x=".13:-7 .32:-9 .46:0", roll=".13:-4 .22:-1 .32:-4 .46:2 .54:0", head=".13:15 .32:14 .46:-3 .54:0", reach=".13:-14 .32:-13 .46:0", nod=".13:4 .32:4 .46:0", fn_x=".02:0 .12:16 .35:16 .48:0", ff_x=".02:0 .12:20 .37:20 .5:0", hn_x=".02:0 .12:-8 .35:-8 .48:0", **layers(shape(PIKES, ".03:0 .13:.66 .32:.62 .44:-.05 .54:0", 0.003), rattle(".14~.32", 3.0)), lid=".06:0 .12:1 .32:1 .4:0", tail1=".13:-10 .32:-8 .48:0", tail2=".13:-16 .32:-12 .5:0", ear_near=".12:-34 .32:-32 .46:0", ear_far=".12:-34 .32:-32 .46:0")
    # Balza: all'indietro a zampe rigide, come un gatto davanti al cetriolo; quando tocca, le lame si richiudono con un colpo solo.
    do("balza", y="0:-12 .05:6 .16:31 .26:32 .36:12 .42:-9 .52:3 .64:0", roll="0:3 .1:-9 .26:-5 .38:6 .46:2 .6:0", front="0:0 .04:0 .1:.35 .34:.35 .42:0", back="0:0 .02:0 .08:.35 .34:.35 .42:0", fn_x="0:0 .1:8 .3:16 .42:12 .54:12 .64:0", ff_x="0:0 .1:4 .3:12 .42:8 .56:8 .66:0", hn_x="0:0 .1:16 .3:-10 .42:-6 .54:-6 .64:0", hf_x="0:0 .1:12 .3:-14 .42:-8 .56:-8 .66:0", chest="0:3 .14:-7 .3:5 .44:4 .58:0", hips="0:-3 .14:8 .3:-6 .44:-3 .58:0", head="0:7 .1:-12 .3:-4 .43:12 .55:0", **layers(shape(WHEEL, "0:-.1 .08:.3 .2:.8 .34:.7 .43:-.25 .5:.12 .6:0", 0.003), rattle(".42~.56", 5.0)), lid="0:0 .4:0 .44:1 .52:0", tail1="0:0 .1:-14 .28:14 .44:-8 .58:0", tail2="0:0 .1:-18 .28:20 .44:-12 .6:0", ear_near="0:0 .1:-26 .34:-20 .45:10 .58:0", ear_far="0:0 .1:-26 .34:-20 .45:10 .58:0")
    # Cade: le zampe davanti cedono e lui frana lungo disteso, la guancia per terra; le lame gli si coricano addosso una sull'altra come tessere
    # del domino. Due restano ritte ancora un attimo: poi giu' anche quelle, clang, clang.
    FLAT = lines_of(spines, lambda s, k: 14.0 - 34.0 * k)
    last = {"b4": 0.7, "b7": 0.8}
    def fall_line(i, n):
        t, v = last.get(n, 0.24 + 0.024 * i), FLAT[n]
        sway = f"{t - 0.24:.3f}:-7 {t - 0.1:.3f}:6" if n in last else f"{t:.3f}:{8 if i % 2 else 5}"
        return f".04:0 .1:{8 if i % 2 else 5} {sway} {t + 0.1:.3f}:{v * 1.05:.1f} {t + 0.13:.3f}:{v * 0.93:.1f} {t + 0.16:.3f}:{v:.1f} 1.0:{v:.1f}"
    do("cade", x=".08:-7 .24:4 .4:2 .6:14 .7:18 1.0:18", y=".08:3 .22:-4 .36:-10 .52:-34 .62:-52 .7:-48 .8:-54 1.0:-54", roll=".08:-7 .24:4 .4:10 .54:14 .64:3 .72:6 .82:4 1.0:4", squash=".3:0 .5:.08 .62:.36 .69:.26 .78:.33 1.0:.33", chest=".4:0 .56:8 .7:4 1.0:4", hips=".5:0 .66:-7 1.0:-7", head=".07:-14 .22:9 .36:-8 .5:20 .62:4 .69:-6 .78:5 1.0:4", reach=".4:0 .64:12 1.0:12", nod=".4:0 .56:16 .64:5 .7:0 .78:6 1.0:6",
       fn_x=".26:0 .4:24 .6:66 1.0:68", fn_y=".26:0 .33:8 .42:0", fn_g=".4:0 .62:8 1.0:8", ff_x=".3:0 .44:28 .62:80 1.0:82", ff_y=".3:0 .37:8 .46:0", ff_g=".4:0 .62:8 1.0:8", hn_x=".44:0 .62:-34 1.0:-36", hf_x=".48:0 .66:-44 1.0:-46",
       **{n: fall_line(i, n) for i, n in enumerate(names)}, b1_x=".3:0 .5:-9 1.0:-9", b2_x=".3:0 .5:-13 1.0:-13", b4_x=".6:0 .8:-8 1.0:-8", lid=".05:1 .12:0 .34:.42 .46:.42 .52:1 1.0:1", tail1=".08:12 .3:-6 .5:24 .66:10 .74:16 1.0:14", tail2=".08:16 .3:-8 .5:26 .66:-14 .76:-6 1.0:-8", ear_near=".08:14 .3:-14 .5:20 .66:-44 1.0:-40", ear_far=".08:14 .3:-14 .5:20 .66:-40 1.0:-36")
    # Si rialza: prima scattano su le lame, una per una; poi lui, sotto, con comodo. Un tintinnio, e di nuovo in riga.
    made["si_rialza"] = rise(r, made["cade"], 1.8, (0.7, 1.2), lid=".5:0 .58:-.6 .66:0 .74:-.8 .84:-.58 1.1:0", **{n: [f"{0.16 + 0.05 * i:.2f}:0 {0.22 + 0.05 * i:.2f}:{-FLAT[n] * 0.85 + 6:.1f} {0.3 + 0.05 * i:.2f}:{-FLAT[n] * 0.8:.1f} .98:{-FLAT[n] * 0.55:.1f} 1.24:0", f"1.42~1.64:0:{4 if i % 2 else -4}:.05"] for i, n in enumerate(names)}, head=".6:0 .8:-9 1.1:4 1.3:-5 1.5:0", roll=".7:0 .94:-6 1.14:3 1.3:0", y=".7:0 .92:3 1.2:-4 1.36:2 1.5:0", ear_near=".2:0 .3:18 .5:6 .9:0", tail2=[".9:0", "1.4~1.66:0:12:.05"])
    # Stanco: le lame gli pendono indietro; una scivola piu' giu' delle altre, lui la tira su, e lei riscivola.
    heavy = wave(0.03, 0.0, 2, 0.62)
    do("stanco", 3.6, loop=True, y=wave(2.4, 0.0, 2, -9.0), x=wave(1.6, 0.3, 1), roll="0:0 1.7:2.5 1.84:-2 2.1:1 2.6:0 3.6:0", chest=wave(1.8, 0.05, 2, 4.0), head=lambda p: 13.0 + 2.0 * np.sin(TAU * (2 * p + 0.1)) + 1.6 * np.sin(TAU * (p + 0.4)), nod=wave(2.0, 0.05, 2, 8.0), fn_x=10.0, ff_x=6.0, hn_x=-5.0, **layers(shape({n: v for n, v in BACK.items() if n != "b4"}, heavy, 0.05), {"b4": f"0:{BACK['b4'] * .62:.1f} 1.0:{BACK['b4'] * .75:.1f} 1.7:{BACK['b4'] * 1.15:.1f} 1.84:{BACK['b4'] * .2:.1f} 1.98:{BACK['b4'] * .45:.1f} 2.6:{BACK['b4'] * .55:.1f} 3.6:{BACK['b4'] * .62:.1f}"}), lid="0:.42 1.5:.45 1.78:.42 1.84:0 2.3:0 2.7:.42 3.6:.42", tail1=-8.0, tail2=wave(3.0, 0.2, 2, -12.0), ear_near=wave(3.0, 0.1, 2, -26.0), ear_far=wave(3.0, 0.15, 2, -24.0))
    # Impaurito: la testa sparisce fra le zampe e le lame si stringono sopra di lui; tremano, e si sente.
    do("teme", 0.8, loop=True, y=lambda p: -13.0 + 0.6 * np.sin(TAU * 9 * p), x=lambda p: -5.0 + 0.7 * np.sin(TAU * 9 * p + 1.0), chest=3.0, head=lambda p: 17.0 + 0.8 * np.sin(TAU * 9 * p + 2.0), reach=-14.0, nod=5.0, fn_x=8.0, ff_x=11.0, hn_x=6.0, hf_x=6.0, **layers(shape(PIKES, 0.4), purr(3.4, 9, 0.8)), lid="0:0 .3:0 .34:1 .42:0 .8:0", tail1=-10.0, tail2=lambda p: -18.0 + 3.0 * np.sin(TAU * 9 * p), ear_near=-34.0, ear_far=-32.0)
    # Pronto: batte il piede a tempo e a ogni battuta le lame rispondono, dal muso alla coda; la coda non smette mai.
    beat = lambda p: np.maximum(np.sin(TAU * (2 * p - 0.05)), 0.0) ** 2
    do("pronto", 1.0, loop=True, y=wave(1.2, 0.1, 2, -5.0), x=wave(1.8, 0.15, 1, 2.0), roll=wave(1.0, 0.55, 1), chest=2.0, head=lambda p: -3.0 + 1.6 * np.sin(TAU * (2 * p + 0.2)) + 1.6 * np.sin(TAU * (3 * p + 0.6)), reach=4.0, hn_x=-6.0, hf_x=-9.0, fn_y=lambda p: 17.0 * np.maximum(np.sin(TAU * (2 * p + 0.35)), 0.0), fn_x=lambda p: 5.0 + 4.0 * np.maximum(np.sin(TAU * (2 * p + 0.35)), 0.0), **layers(shape(WHEEL, lambda p: 0.24 + 0.3 * beat(p), 0.018), purr(1.6, 14, 1.0)), lid=0.36, tail1=14.0, tail2=lambda p: 10.0 + 11.0 * np.sin(TAU * 14 * p), ear_near=6.0, ear_far=6.0)
    # Contento: applaude con le lame: si chiudono a due a due, tre volte, mentre pesta i piedi davanti uno alla volta.
    clap = {n: f".06:0 .12:{-9 if i % 2 else 9} .19:{7 if i % 2 else -5} .26:{-9 if i % 2 else 9} .33:{7 if i % 2 else -5} .4:{-9 if i % 2 else 9} .48:0" for i, n in enumerate(names)}
    do("esulta", y=".06:-4 .14:5 .2:-3 .28:6 .34:-3 .42:4 .52:0", roll=".12:-4 .26:3 .4:-3 .52:0", head=".08:6 .16:-10 .22:-2 .3:-11 .36:-2 .44:-8 .58:0", fn_y=".04:0 .12:22 .18:0 .32:0 .4:20 .46:0", fn_x=".04:0 .12:8 .18:0 .32:0 .4:8 .46:0", ff_y=".18:0 .26:22 .32:0", ff_x=".18:0 .26:8 .32:0", **layers(clap, shape(WHEEL, ".08:.1 .2:.4 .42:.45 .6:0", 0.004)), lid=".08:0 .14:1 .42:1 .5:0", tail1=".12:14 .44:14 .58:0", tail2=[".12:8 .44:8 .58:0", ".08~.48:0:16:.06"], ear_near=".12:8 .2:-6 .28:8 .36:-6 .5:0", ear_far=".12:-6 .2:8 .28:-6 .36:8 .5:0")
    # Vinto: presentat'arm. Si impenna, le lame scattano dritte in alto tutte insieme, si aprono a ruota, e tornano in riga con un rullo.
    ATTENTION = lines_of(spines, lambda s, k: 96.0 - 14.0 * k)
    do("trionfa", y=".1:-8 .26:12 .56:12 .7:-3 .84:0", rear=".1:-5 .26:22 .56:23 .7:0", x=".26:-4 .56:-4 .74:0", front=".14:0 .24:1 .56:1 .68:0", chest=".1:3 .26:-6 .56:-6 .72:0", head=".1:9 .26:-16 .56:-15 .7:9 .84:0", fn_x=".18:0 .3:10 .56:12 .68:0", fn_y=".18:0 .3:16 .4:6 .5:18 .68:0", ff_x=".18:0 .3:8 .56:10 .68:0", ff_y=".18:0 .3:6 .4:18 .5:6 .68:0", **layers(shape(ATTENTION, ".1:-.15 .24:1.0 .36:1.0 .44:0", 0.0), shape(WHEEL, ".34:0 .48:1.05 .64:1.0 .7:.5 .86:.3 .98:0", 0.009), {n: f"{0.74 + 0.02 * i:.2f}:0 {0.79 + 0.02 * i:.2f}:10 {0.85 + 0.02 * i:.2f}:0" for i, n in enumerate(names)}), lid=".2:0 .28:1 .54:1 .64:0", tail1=".26:14 .56:14 .74:0", tail2=[".26:8 .56:8 .74:0", ".3~.6:0:14:.05"], ear_near=".26:-10 .56:-10 .72:8 .86:0", ear_far=".26:-10 .56:-10 .72:8 .86:0")
    # Sussulta: clac! tutte aperte in un colpo. Poi, piano, una alla volta, tornano giu'.
    do("sussulta", y="^.05:7 .13:-3 .24:0", x="^.05:-7 .36:-6 .54:0", head="^.05:-14 .16:-7 .4:-5 .56:0", reach="^.05:-6 .4:-5 .56:0", chest="^.05:-5 .2:-2 .5:0", **{n: f"^.045:{WHEEL[n] * 0.95:.1f} {0.12 + 0.024 * i:.3f}:{WHEEL[n] * 0.9:.1f} {0.19 + 0.024 * i:.3f}:-4 {0.25 + 0.024 * i:.3f}:0" for i, n in enumerate(names)}, lid=".22:0 .28:1 .34:0", tail1="^.05:18 .3:8 .52:0", tail2="^.05:22 .3:10 .54:0", ear_near="^.05:16 .3:10 .5:0", ear_far="^.05:16 .3:10 .5:0", fn_y=".02:0 .08:9 .14:0")
    grounded(made, recipe, recipe.EDGES, 3.0, {"cade": "0:0 .46:0 .62:1 1.0:1", "si_rialza": "0:1 .6:1 1.0:0 1.8:0"}, 3.0)
    alone(made, recipe, "posa", "lid_blade", "0:140 1.15:140", "0:9 1.15:9", ".35:0 .36:1 .94:1 1.03:0", [".36:-34 .41:16 .46:-2 .52:7 1.15:7", ".42~.8:0:7:.045"])
    alone(made, recipe, "posa", "lid_clod", "0:141 1.15:141", "0:5 1.15:5", ".345:0 .37:1.15 .42:1 .98:1 1.07:0")
    snapped(gone(made, names))
    # Socchiuso resta sopra il riflesso dell'occhio: piu' giu' sembrerebbe una bocca aperta.
    for clip in made.values():
        for lid in ("lid_near.lungo", "lid_far.lungo"):
            v = clip["tracks"][lid]
            clip["tracks"][lid] = np.where((v > 0) & (v < 0.5), v * 0.6, v)
    return made
