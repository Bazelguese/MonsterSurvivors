"""Chitone, stadio 1: un sasso affamato e fifone. Striscia piatto con le frange che ondeggiano e assaggia tutto con la lingua; se ha
paura si incolla a terra e non c'e' piu' niente da mordere, ne' occhi ne' denti; se si arrabbia si appallottola e rotola.
raschia = una leccata rasoterra, dal basso in alto, e una al ritorno; piomba = una ventosa che si stacca e fa SPLAT; soffia = si inarca, si abbatte, la lingua scatta;
posa = scalpella con i dentoni; chiama = nacchere, dritto in piedi; incita = si fa cupola; schiva = si alza di taglio come un
coperchio; balza = palla che rimbalza; cade = a pancia in su come una scodella; esulta = le placche saltano come coperchi.

  rear = si alza davanti, una fila dopo l'altra (gradi); hump = la schiena fa gobba (pixel); flat = schiacciato (0-1);
  tuck = occhi e denti spariscono sotto la prima placca (0-1); curl = si chiude a palla (0-1), poi ball = 1 e' la palla vera, che gira
  di spin; gape = la bocca (0-1); lick = quanto e' lunga la lingua, aim = dove punta nel mondo (90 = avanti, 180 = in giu'), bend = quanto si piega;
  open = le file si allontanano una dall'altra (pixel); wag = quanto ondeggiano le frange, waves = quante onde; sole = si vede il piede da sotto."""

import numpy as np

import rig_chiton
from rig_ant import turned
from rig_chiton import TIMES, each, last
from rig_float import stride
from rig_four import TAU, curve, layers
from rig_moves import wave

ROWS = ["head", "r2", "r3", "r4", "r5"]
FRINGE = ["k1", "k2", "k3", "k4", "k5"]
LICK = ["u1", "u2", "u3", "u4"]
SOLID = ROWS + FRINGE + ["mouth", "t1", "tf", "tn", "ef", "en"]


LOOSE_BALL, SHRINK = 1.42, 0.1      # quanto e' grande la palla appena chiusa, e in quanti secondi si stringe


def act(b, s, beats=None, loop=False, waves=2, parts=(), **how):
    how = layers(how, *parts)
    c = lambda name, base=0.0: curve(s, how.pop(name, base), loop)
    n = len(curve(s, 0.0, loop))
    p = np.linspace(0, 1, n)
    rear, hump, flat, tuck, curl, gape, open_ = (c(name) for name in ("rear", "hump", "flat", "tuck", "curl", "gape", "open"))
    lick, aim, bend, wag, ball, spin = c("lick"), c("aim", 118.0), c("bend"), c("wag", 1.6), c("ball"), c("spin")
    # Da palla tutto il resto e' nascosto e fermo al suo posto, col piede raccolto in mezzo: se no ne spunterebbe un filo.
    rolled = ball > 0.5
    rear, hump, flat, tuck, curl, gape, open_, lick = (np.where(rolled, 0.0, v) for v in (rear, hump, flat, tuck, curl, gape, open_, lick))
    lag = lambda v, d: np.interp((p - d / s) % 1.0 if loop else np.maximum(p - d / s, 0), p, v)
    add = lambda name, v: how.__setitem__(name, [how[name], v] if name in how else v)
    # Davanti si alza una fila dopo l'altra; la testa e' l'ultima.
    for bone, share, wait in (("r3", 0.26, 0.0), ("r2", 0.32, 0.015), ("head", 0.42, 0.03)):
        add(bone, -share * lag(rear, wait))
    for bone, up, ahead in (("r3", 1.0, 0.0), ("r2", -0.22, -0.06), ("head", -0.38, -0.12), ("r4", 0.68, 0.0), ("r5", -0.38, 0.12)):
        add(f"{bone}_y", up * hump)
        add(f"{bone}_x", ahead * hump)
    for bone, share, ahead in (("head", 0.30, 0.5), ("r2", 0.34, 0.5), ("r3", 0.36, 0.0), ("r4", 0.34, -0.6), ("r5", 0.26, -0.6)):
        add(f"{bone}_lungo", -share * flat)
        add(f"{bone}_largo", 0.02 * flat)
        add(f"{bone}_x", 6.0 * ahead * flat + ahead * 2.0 * open_)
    # Il piede resta per terra: si allunga sotto la gobba, si schiaccia con le placche.
    for bone, up in zip(FRINGE, (0.40, 0.78, 1.0, 0.68, 0.30)):
        add(f"{bone}_y", -up * hump)
        add(f"{bone}_lungo", np.maximum(0.011 * up * hump, 0.0) - 0.36 * flat - 0.25 * tuck * (bone == "k1"))
    add("head_y", -13.0 * tuck)
    add("head_x", -5.0 * tuck)
    add("head", 9.0 * tuck)
    add("head_lungo", 0.12 * tuck)
    for bone, turn, x, y in (("head", 34.0, -26.0, 10.0), ("r2", 26.0, -10.0, 12.0), ("r3", 6.0, 0.0, 10.0), ("r4", -14.0, 12.0, 6.0), ("r5", -36.0, 24.0, -2.0)):
        add(bone, turn * curl)
        add(f"{bone}_x", x * curl)
        add(f"{bone}_y", y * curl)
    add("lid", np.maximum(tuck, np.clip(curl * 2, 0, 1)))
    gone = np.maximum(tuck, np.clip(curl * 1.4 - 0.2, 0, 1))
    for tooth, way in (("tf", -1.0), ("tn", 1.0)):
        add(f"{tooth}_lungo", -0.95 * gone)
        add(f"{tooth}_largo", -0.4 * gone)
        add(tooth, 20.0 * way * gape)
        add(f"{tooth}_y", 5.0 * gape)
    add("mouth_lungo", 0.30 * np.minimum(gape, 1.2) - 0.95 * gone)
    add("mouth_largo", 0.10 * gape - 0.5 * gone)
    # Le frange: un'onda che corre da davanti a dietro, e non si ferma mai.
    for i, bone in enumerate(FRINGE):
        ripple = np.sin(TAU * (waves * p - 0.21 * i))
        add(f"{bone}_y", wag * (1.0 + ripple) + 5.0 * flat * (i == 0))
        add(f"{bone}_x", 1.4 * wag * np.sin(TAU * (waves * p - 0.21 * i - 0.25)))
    # La linguetta corta sparisce quando esce quella lunga.
    for bone, line in rig_chiton.tongue(LICK, lick * (1 - gone)).items():
        add(bone.replace(".", "_"), line)
    for bone in ("mouth", "tf", "tn"):      # chiusi del tutto non resta nemmeno il filo
        add(f"{bone}_via", (gone > 0.96).astype(float))
    add("t1_via", ((lick > 0.05) | (gone > 0.3)).astype(float))
    add("u1", aim + lag(rear, 0.02) - curve(s, how.get("turn", 0.0), loop))
    for i, bone in enumerate(LICK[1:]):
        add(bone, lag(bend, 0.012 * (i + 1)) / 3.0)
    whole = curve(s, how.get("roll", 0.0), loop) + curve(s, how.get("turn", 0.0), loop)
    for bone, home in zip(FRINGE, ("r3", "r3", "r3", "r4", "r4")):      # chi sta attaccato a un osso nascosto finisce sul perno di lui
        ahead, up = turned(b.at[home][0] - b.middle[0], b.middle[1] - b.at[home][1], whole)
        add(f"{bone}_x", ahead * rolled)
        add(f"{bone}_y", -up * rolled)
    for bone in SOLID + LICK + ["lid_near", "lid_far"]:
        old = how.pop(f"{bone}_via", 0.0)
        how[f"{bone}_via"] = np.maximum(curve(s, old, loop), rolled.astype(float))
    # Nel momento in cui si chiude la palla e' ancora grande come lui, poi si stringe; e prima di riaprirsi si gonfia: se no pare un altro.
    swell = np.zeros(n)
    if rolled.any() and not rolled.all():
        frame, every = np.arange(n), s / max(n - 1, 1)
        for k in np.nonzero(np.diff(rolled.astype(int)))[0]:
            far = (frame - k - 1) if rolled[k + 1] else (k - frame)      # quanti fotogrammi da dentro la chiusura
            near = np.clip(1.0 - far * every / SHRINK, 0, 1) * (far >= 0) * rolled
            swell = np.maximum(swell, near * near * (3 - 2 * near))
    grown = 1.0 + (LOOSE_BALL - 1.0) * swell
    how["ball_lungo"], how["ball_via"] = grown - 1.0, (~rolled).astype(float)
    add("ball_largo", 1.4 * (grown - 1.0))
    how["ball_y"] = 73.0 * (grown - 1.0)      # resta appoggiata: cresce dal suo mezzo
    how["ball"] = spin
    sole = np.where(rolled, 0.0, c("sole"))
    how["lid_sole"], how["lid_sole_largo"] = sole, -0.998 * (1.0 - np.clip(sole * 2.5, 0, 1))
    return rig_chiton.act(b, s, beats, loop, **how)


def clips(b):
    made = {}

    def do(title, s=None, loop=False, parts=(), **how):
        seconds, beats = TIMES.get(title, (s, None))
        made[title] = act(b, s or seconds, beats, loop, parts=parts, **how)
    breath = lambda much, times, lag=0.06: layers(each(ROWS, lambda p: much * np.sin(TAU * times * p), lag, channel="_lungo"), each(ROWS, lambda p: 30 * much * np.sin(TAU * times * p), lag, channel="_y"))
    clack = lambda at, v=9, gap=0.022: each(ROWS[::-1], f"{at:.3f}:0 {at + 0.04:.3f}:{v} {at + 0.09:.3f}:0", gap, channel="_y")
    # Fermo: respira una fila alla volta; la lingua esce, tasta la terra davanti e di fianco, rientra; un brivido gli corre sulle placche.
    do("fermo", 4.4, loop=True, waves=3, parts=(breath(0.022, 2), clack(3.3, 5, 0.05)), rear="0:0 .6:0 .95:9 1.3:5 1.7:8 2.2:6 2.7:0 4.4:0", lick="0:0 .85:0 1.05:.75 1.22:.5 1.4:.85 1.65:.55 1.85:.9 2.1:.7 2.3:0 4.4:0", aim="0:118 .85:118 1.05:128 1.4:150 1.65:120 1.85:98 2.1:112 2.4:118 4.4:118",
       bend="0:0 .9:0 1.05:50 1.22:-20 1.4:44 1.65:-30 1.85:50 2.1:-10 2.3:0 4.4:0", lid="2.42:0 2.5:1 2.6:0 3.9:0 3.97:1 4.07:0 4.4:0", gape="0:0 .8:0 .95:.4 2.2:.4 2.4:0 4.4:0")
    # Striscia: l'onda parte dalla coda e solleva una fila dopo l'altra; ogni tanto un assaggio, senza fermarsi.
    ripple = lambda much, lag: layers(each(ROWS[::-1], lambda p: much * np.maximum(np.sin(TAU * p), -0.25), lag, channel="_y"), each(ROWS[::-1], lambda p: 0.45 * much * np.sin(TAU * (p - 0.2)), lag, channel="_x"))
    do("cammina", 1.0, loop=True, waves=3, wag=3.0, parts=(ripple(9.0, 0.15),), rear=wave(8.0, 0.3, 1, 7.0), lick="0:0 .5:0 .62:.8 .74:.8 .86:0 1.0:0", aim=140.0, bend="0:0 .5:0 .64:-40 .76:50 .88:0 1.0:0", gape="0:0 .46:0 .6:.4 .8:.4 .9:0 1.0:0")
    # Corre: si allunga e si accorcia come una molla, le placche che sbattono, i denti gia' fuori.
    do("corre", 0.5, loop=True, waves=2, wag=4.5, parts=(ripple(10.0, 0.13),), rear=wave(7.0, 0.35, 1, 5.0), open=wave(5.0, 0.1, 1, 1.0), hump=wave(6.0, 0.6, 1, 6.0), gape=wave(0.3, 0.2, 1, 0.5), lick=0.8, aim=wave(14.0, 0.4, 1, 104.0), bend=wave(50.0, 0.6, 1, -14.0))
    # Galoppa: altro che galoppo: rotola.
    do("rotola", 0.3333, loop=True, ball=1.0, curl=1.0, spin=lambda p: 0.0, y=lambda p: 7.0 * np.maximum(np.sin(TAU * p), 0) ** 2 + 2.5 * np.maximum(np.sin(TAU * (p - 0.5)), 0), x=wave(2.0, 0.3, 1))
    made["rotola"]["tracks"]["ball.giro"] = np.linspace(0, 360, len(made["rotola"]["tracks"]["ball.giro"]))
    # Raschia: si raccoglie, annusa, e parte rasoterra con la lingua fuori: una leccata dal basso in alto, poi una seconda piu' corta al ritorno, e le placche che gli battono addosso dalla contentezza.
    do("raschia", parts=(clack(0.74, 8, 0.035),), rear=".08:4 .24:-9 .38:-10 .46:16 .54:24 .62:4 .7:16 .82:2 1.0:0", turn=".1:2 .3:6 .38:7 .46:-5 .56:-8 .72:0", x=".1:-6 .28:-22 .38:-25 .46:34 .56:28 .66:16 .84:2 1.0:0", hump=".1:4 .28:24 .38:27 .46:-6 .58:0", flat=".1:.06 .28:-.12 .38:-.14 .46:.3 .56:.08 .72:0", open=".2:-4 .38:-5 .46:7 .6:2 .8:0",
       gape=".2:0 .3:.4 .38:.6 .45:1.7 .6:1.5 .72:1.3 .8:.3 .95:0", lick=".36:0 .455:1.9 .52:2.1 .58:1.1 .62:1.0 .67:1.6 .73:1.3 .82:0", aim=".36:118 .45:112 .55:56 .61:96 .69:52 .8:100 1.0:118", bend=".4:0 .455:36 .54:-46 .61:30 .69:-40 .8:0", lid=".12:0 .2:.6 .4:.6 .44:0 .52:.8 .74:.8 .82:0", wag=".1:1.6 .3:5 .44:7 .6:1.6 1.15:1.6")
    # Piomba: si carica schiacciandosi, si stacca di colpo con un rumore di ventosa, vola largo col piede in avanti... SPLAT, e rosicchia.
    do("piomba", flat=".1:.2 .26:.62 .31:-.32 .45:-.14 .66:0 .71:.85 .8:.1 .88:.36 .97:0", y=".28:0 .36:46 .46:72 .58:54 .68:0", x=".12:-6 .28:-16 .5:10 .68:26 1.05:14 1.3:0", turn=".28:0 .38:-34 .5:-30 .62:4 .68:8 .74:0", open=".3:0 .4:7 .6:9 .7:12 .8:0", hump=".3:0 .42:12 .6:-4 .7:0", wag=".3:1.6 .4:6 .64:6 .72:1.6 1.4:1.6",
       tf=".74:0 .8:-30 .85:16 .92:-30 .97:16 1.04:-30 1.09:16 1.16:0", tn=".72:0 .74:30 .79:-16 .86:30 .91:-16 .98:30 1.03:-16 1.12:0", gape=".3:0 .4:.9 .64:1 .72:0 .78:.8 1.08:.8 1.18:0", rear=".74:0 .8:16 .85:0 .92:14 .97:0 1.04:14 1.1:-2 1.24:0", lick=".32:0 .42:.8 .6:.9 .68:0", aim=92.0, bend=".32:0 .5:-60 .68:0", lid=".68:0 .71:1 .78:0")
    # Soffia: si inarca, tutto il davanti staccato da terra col piede scuro in mostra e le file aperte; poi si abbatte e la lingua scatta lunga.
    lump = each(ROWS[::-1], ".02:0 .08:.11 .15:0", 0.03, channel="_lungo")
    do("soffia", parts=(lump, clack(0.72, 9, 0.035)), rear=".08:-8 .22:70 .3:82 .345:-8 .42:-3 .56:-3 .72:4 .86:0", turn=".08:6 .22:-24 .3:-32 .345:4 .42:1 .56:2 .7:0", x=".08:8 .22:-14 .3:-22 .345:30 .42:18 .56:14 .8:0", y=".3:0 .32:10 .345:0", hump=".08:-4 .22:16 .3:20 .345:-4 .5:0", flat=".08:.34 .2:-.1 .31:-.12 .35:.6 .44:.2 .6:.12 .74:0", open=".08:-4 .22:11 .3:16 .35:4 .6:3 .7:0",
       gape=".14:0 .24:.7 .31:1.1 .35:1.9 .56:1.6 .7:0", lick=".31:0 .35:2.1 .4:1.85 .5:2.0 .58:1.3 .68:0", aim=".3:70 .35:86 .42:80 .5:90 .7:112 1.15:118", k1_x=".12:0 .22:14 .3:18 .345:0", k1_y=".12:0 .22:-6 .3:-4 .345:0", k2_x=".12:0 .22:10 .3:14 .345:0", k2_y=".12:0 .22:-8 .3:-8 .345:0", bend=".31:0 .35:-8 .41:34 .48:-30 .56:20 .68:0", lid=".1:0 .15:.7 .22:.7 .27:0 .3:0 .33:.8 .38:0", wag=".1:1.6 .24:6 .32:6 .4:1.6 1.15:1.6")
    # Posa: punta il sedere in aria e scalpella con i dentoni, tac tac tac; poi si tira indietro a guardare.
    chip = " ".join(f"{t:.3f}:20 {t + 0.035:.3f}:11" for t in (0.34, 0.41, 0.48, 0.55))
    do("posa", turn=f".1:-5 .24:18 {chip} .66:-4 .8:2 .95:0", rear=".12:14 .26:-12 .6:-10 .7:14 .9:0", x=".12:-6 .28:8 .6:8 .72:-12 .95:0", tf=" ".join(f"{t:.3f}:-24 {t + 0.035:.3f}:6" for t in (0.34, 0.48)) + " .62:0", tn=" ".join(f"{t:.3f}:24 {t + 0.035:.3f}:-6" for t in (0.41, 0.55)) + " .64:0", gape=".2:0 .28:.6 .6:.6 .68:0", lid=".3:0 .34:.7 .58:.7 .64:0", hump=".24:8 .6:8 .7:0", y=".2:0 .3:6 .6:6 .7:0", lick=".68:0 .78:.6 .9:0", aim=130.0, bend=".7:0 .8:40 .92:0")
    # Chiama: si tira su dritto attaccato per la coda e fa le nacchere con le placche, la lingua che sventola come una bandierina.
    do("chiama", parts=(clack(0.32, 13), clack(0.48, 13), clack(0.64, 13), clack(0.78, 13)), rear=".1:-10 .26:92 .36:80 .44:90 .6:82 .74:92 .88:84 1.0:-12 1.1:4 1.2:0", turn=".1:3 .28:-14 .86:-14 1.0:3 1.12:0", x=".1:4 .28:-6 .86:-6 1.02:0", gape=".2:0 .3:1.2 .88:1.2 1.0:0", lick=".22:0 .3:1.2 .88:1.15 .98:0", aim=".2:90 .3:64 .44:20 .58:66 .72:20 .86:64 1.0:100 1.3:118", bend=".22:0 .34:-50 .48:60 .62:-60 .76:60 .88:-40 1.0:0",
       flat=".98:0 1.03:.4 1.12:0", lid="1.0:0 1.04:1 1.12:0")
    # Incita: "sotto di me!": si fa cupola, alto piu' che puo', la tiene, poi richiude le placche a scatto e strizza l'occhio.
    do("incita", parts=(clack(0.98, 10, 0.03),), hump=".1:-6 .24:34 .55:40 .78:36 .92:-4 1.06:0", curl=".1:0 .26:.34 .55:.38 .78:.34 .92:0", flat=".08:.25 .2:-.16 .55:-.2 .78:-.16 .92:.35 1.04:0", open=".1:0 .26:9 .78:9 .92:0", wag=".2:1.6 .3:5 .78:5 .95:1.6 1.5:1.6", lid=".1:0 .26:-.7 .78:-.76 .92:0", lid_near="1.12:0 1.17:1 1.32:1 1.38:0", rear=".9:0 1.0:0 1.14:14 1.34:12 1.46:0", lick="1.1:0 1.18:.7 1.34:.7 1.42:0", aim="1.1:118 1.18:90 1.34:98 1.5:118")
    # Colpito: preso! Sbanda, e si serra di colpo a terra: niente occhi, niente denti, solo sasso che trema; poi sbircia, un occhio solo, e si riapre.
    do("colpito", 0.95, x=".05:-20 .14:-32 .24:-46 .34:-40 .5:-34 .62:-30 .74:6 .9:0", turn=".05:-22 .13:12 .23:-24 .33:13 .42:-10 .5:4 .57:0 .66:5 .74:-8 .84:0", y=".05:11 .13:0", tuck=".05:0 .13:1 .44:1 .52:.45 .6:.45 .66:0", flat=".05:-.16 .14:.7 .23:.16 .33:.5 .42:.3 .52:.45 .6:.5 .69:-.22 .8:.12 .9:0", parts=(each(ROWS, ".16~.5:0:2.4:.03", 0.01, channel="_x"), clack(0.68, 8, 0.02)), gape=".03:.8 .1:0", lid_near=".4:0 .46:-.9 .6:-.9 .66:0", open=".05:10 .13:-3 .58:-3 .72:4 .86:0", wag=".12:0 .6:0 .75:1.6 .95:1.6")
    # Schiva: si alza di taglio come il coperchio di una pentola, resta in bilico sulla coda, e ricade: plop.
    do("schiva", turn=".04:4 .13:-62 .24:-68 .33:-52 .41:5 .47:-3 .52:0", x=".13:-8 .3:-6 .42:0", rear=".05:0 .13:-12 .3:-10 .4:6 .5:0", wag=".05:1.6 .13:6 .34:6 .42:1.6 .55:1.6", tuck=".04:0 .1:.5 .32:.5 .4:0", flat=".39:0 .43:.45 .5:0", open=".05:0 .14:5 .34:5 .42:0", lick=".4:0 .44:.5 .52:0")
    # Balza: torna indietro rimbalzando chiuso a palla; atterra gia' aperto, un po' stordito.
    do("balza", curl="0:0 .06:0 .12:.8 .14:1 .3:1 .39:.35 .46:-.1 .56:0", ball="^.135:1 .37:1 ^.39:0", spin="0:0 .135:0 .38:-370 .7:-370", y="0:0 .08:0 .14:40 .22:34 .3:2 .33:16 .38:12 .43:0", flat="0:0 .06:.55 .12:-.15 .135:0 .4:0 .45:.5 .53:-.08 .62:0", open=".4:0 .47:8 .6:0", lid=".42:0 .47:1 .56:0", rear=".44:0 .54:10 .66:0", ball_largo=".26:0 .3:.12 .34:0")
    # Cade: perde la presa: si drizza, si ribalta sulla schiena, dondola come una scodella; il piede si affloscia e la lingua penzola.
    do("cade", roll=".08:4 .2:-22 .3:-60 .42:-190 .52:-212 .62:-166 .72:-190 .82:-176 .9:-181 1.0:-180", stick=".08:0 .2:1 1.0:1", above=".3:0 .38:14 .46:0 1.0:0", rear=".08:-8 .22:34 .36:20 .5:0 1.0:0", x=".08:-4 .3:-14 .5:-6 1.0:-4", sole=".36:0 .46:1 1.0:1", gape=".06:.8 .2:.2 .3:.9 .5:.7 1.0:.6", lid=".1:0 .14:.8 .2:0 .4:.3 .52:1 1.0:1", lick=".4:0 .54:.8 .66:.95 1.0:.9", aim=".4:60 .52:20 .64:-34 .74:-4 .84:-26 1.0:-18", bend=".4:0 .56:40 .68:-60 .8:-30 1.0:-46",
       wag=".2:3 .4:5 .7:1.5 .86:0 1.0:0", flat=".4:0 .5:.18 .7:.1 1.0:.12", open=".4:0 .5:8 1.0:4")
    low = last(made["cade"])
    # Si rialza: dondola, prende la rincorsa, si chiude a palla, gira dalla parte giusta e si riapre con uno scatto.
    made["si_rialza"] = act(b, 1.4, (), roll="0:-180 .12:-180 .24:-160 .36:-206 .5:-140 .54:-140 .66:0", stick="0:1 .6:1 .7:0", above="0:0 .5:0 .58:13 .72:5 .8:0", x="0:-4 .24:0 .4:-12 .6:6 .9:0", sole="0:1 .44:1 .52:0", lid="0:1 .16:1 .22:0 .3:0 .8:0 .84:1 .92:0", gape="0:.6 .2:.6 .4:0 .9:0 1.0:.6 1.15:0", lick="0:.9 .16:.9 .3:0 .92:0 1.02:.8 1.12:.6 1.22:0", aim="0:-18 .16:-18 .3:20 .8:118 1.02:80 1.12:140 1.4:118", bend="0:-46 .16:-46 .3:0 .92:0 1.02:-40 1.12:60 1.24:0",
                            curl=".4:0 .52:1 .64:1 .74:.35 .82:-.12 .92:0", ball="^.49:1 .72:1 ^.74:0", spin="0:0 .5:0 .74:300 1.4:300", flat="0:.12 .3:0 .76:0 .82:.35 .92:0", open="0:4 .3:0 .76:0 .84:8 .96:0", wag="0:0 .16:0 .3:4 .6:1.6 1.4:1.6", parts=(clack(0.98, 7, 0.03),))
    # Stanco: le file si sono allargate e pendono, la bocca aperta, la lingua per terra che va su e giu' col fiato.
    do("stanco", 2.8, loop=True, waves=2, wag=0.8, flat=lambda p: 0.36 - 0.12 * np.sin(TAU * 2 * p), open=lambda p: 7.0 + 2.5 * np.sin(TAU * 2 * p), rear=wave(2.0, 0.1, 2, -4.0), gape=wave(0.15, 0.1, 2, 0.9), lick=wave(0.06, 0.2, 2, 1.0), aim=wave(4.0, 0.2, 2, 121.0), bend=wave(8.0, 0.4, 2, -46.0), lid_far="0:.55 1.5:.8 1.7:1 1.95:1 2.2:.55 2.8:.55", lid_near="0:.6 1.4:.8 1.65:1 1.95:1 2.25:.6 2.8:.6", parts=(each(ROWS, wave(3.0, 0.0, 1), 0.08),))
    # Teme: sono un sasso, non c'e' nessuno: incollato, tutto dentro, trema; ogni tanto un occhio sbircia e rientra.
    shake = lambda v, late=0.0, times=20: lambda p: v * np.sin(TAU * times * np.asarray(p) + late)
    do("teme", 1.6, loop=True, wag=0.0, x=[-6.0, shake(1.4)], tuck=1.0, flat=[0.5, shake(0.02, 0.6)], open=[-3.0, shake(0.8, 1.0)], lid_near="0:0 .5:0 .56:-1 .95:-1 1.0:0 1.6:0", head_y="0:0 .5:0 .58:5 .94:5 1.02:0 1.6:0", parts=(each(ROWS, shake(1.0, 0.0), 0.02, channel="_x"),))
    # Pronto: alzato davanti, mastica l'aria coi dentoni e si dondola, la lingua che prende la mira.
    do("pronto", 1.2, loop=True, waves=4, wag=3.0, rear=wave(5.0, 0.0, 2, 26.0), x=wave(3.0, 0.1, 2, 3.0), hump=wave(4.0, 0.3, 2, 2.0), gape=lambda p: 0.45 + 0.45 * np.sin(TAU * 4 * p), tf=wave(9.0, 0.0, 4), tn=wave(9.0, 0.5, 4), lick=wave(0.14, 0.2, 2, 0.75), aim=wave(18.0, 0.1, 2, 100.0), bend=wave(50.0, 0.3, 2), parts=(each(ROWS[::-1], lambda p: 4.0 * np.maximum(np.sin(TAU * 2 * p), 0.0), 0.06, channel="_y"),))
    # Esulta: salta e le placche saltano tutte come coperchi di pentole, una dopo l'altra; la lingua fuori.
    do("esulta", y=".08:0 .2:36 .3:32 .42:0", flat=".08:.6 .17:-.22 .34:-.1 .44:.6 .53:-.08 .62:0", parts=(each(ROWS[::-1], ".1:0 .2:17 .32:10 .43:0", 0.018, channel="_y"), each(ROWS, ".1:0 .2:-16 .32:-10 .43:0", 0.012)), open=".1:0 .2:9 .34:8 .44:0", rear=".08:-6 .2:18 .34:8 .45:-5 .56:0", gape=".08:0 .16:1.2 .38:1 .48:0", lick=".08:0 .17:1.1 .36:1 .5:0", aim=".08:118 .18:62 .28:120 .38:66 .55:118", bend=".1:0 .2:-50 .3:60 .4:-40 .52:0", wag=".08:1.6 .2:7 .36:7 .46:1.6 .66:1.6")
    # Trionfa: un saltino, poi si chiude e in aria fa la trottola; atterra aperto a ventaglio, dritto, con la lingua al vento.
    do("trionfa", y=".08:0 .16:16 .24:12 .32:0 .4:0 .56:58 .66:54 .8:0", flat=".08:.4 .16:-.1 .33:.55 .42:0 .8:0 .85:.45 .94:-.05 1.02:0", curl=".34:0 .44:1 .66:1 .76:.35 .84:-.12 .94:0", ball="^.41:1 .74:1 ^.76:0", spin=".43:0 .76:1080 1.12:1080", rear=".8:0 .9:64 .98:56 1.1:0", open=".78:0 .86:12 .98:10 1.08:0", gape=".1:.6 .3:0 .8:0 .88:1.2 1.0:1 1.1:0", lick=".8:0 .88:1.2 1.0:1 1.08:0", aim=".8:90 .88:30 .94:70 1.0:30 1.1:90 1.12:118", bend=".82:0 .9:-60 .97:60 1.04:-40 1.1:0")
    # Sussulta: le placche gli si chiudono addosso con uno scatto, da davanti a dietro: clac-clac-clac.
    do("sussulta", x=".05:3 .1:-10 .2:-8 .25:-18 .34:-15 .46:-4 .58:0", y=".04:0 .1:13 .17:0 .2:0 .24:8 .28:0", turn=".04:0 .1:-7 .17:5 .24:-9 .3:6 .38:-2 .46:0", tuck=".06:0 .14:.9 .34:.9 .46:0", flat=".05:-.1 .1:-.2 .18:.66 .24:.05 .3:.62 .38:.35 .46:-.08 .56:0", open=".1:9 .18:-4 .36:-4 .46:0", parts=(each(ROWS, ".06:0 .1:10 .16:0", 0.03, channel="_y"),), gape=".04:0 .08:1 .14:0", lid_near=".3:0 .34:-.9 .46:0", wag=".08:6 .18:0 .4:0 .5:1.6 .6:1.6")
    return stride(made, cammina=60.0, corre=120.0, rotola=459.0)      # rotolando fa un giro di circonferenza
