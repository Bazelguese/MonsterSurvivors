"""Bruco di ferro, stadio 1: uno stomaco con gli occhi. Tutto finisce in bocca: morde ingoiando, si gonfia, mastica svelto svelto, e il
boccone gli scende lungo il corpo un anello dopo l'altro finche' il corno fa boing. Cammina a onda, dal sedere alla testa, che arriva
sempre dopo. I due occhi vanno ognuno per conto suo e si accorgono delle cose in ritardo; il corno molle e' l'ultimo a fermarsi.

Le ossa: s1-s3 gli anelli (davanti, mezzo, dietro), gola, head, c1-c4 il corno, p1-p4 i piedini di qua e q1, q2 di la', un e uf le pupille.
Si scrive come in rig_four, coi nomi di questo corpo:
  rear = si alza davanti, un anello dopo l'altro; rump = si alza dietro; pile = a fisarmonica (raccolto, sotto zero disteso); flat = schiacciato;
  roll = rotola attorno al suo mezzo; mouth = la bocca (0-1); horn = il corno intero (gradi, + = in avanti), curl = solo la punta, base = solo la radice;
  near, far = le pupille (pixel, + = verso il muso), near_v, far_v in su; front, mid, back = quanto i piedini seguono il corpo (0-1);
  stick = 1: il punto piu' basso del corpo sta a terra."""

import numpy as np

from rig_ant import touch, turned
from rig_four import TAU, WHEN, curve, follow, layers
from rig_moves import paw, wave

TALL = 256.0
MID = (142.0, 170.0)
H2, H3 = (140.0, 236.0), (190.0, 230.0)      # dove si piega fra un anello e l'altro
AT = {"body": (140.0, 238.0), "s1": (112.0, 238.0), "s2": (166.0, 234.0), "s3": (214.0, 224.0)}
FEET = {"p1": ("s1", (122, 230)), "q1": ("s1", (42, 228)), "q2": ("s1", (66, 230)), "p2": ("s2", (160, 230)), "p3": ("s3", (198, 222)), "p4": ("s3", (228, 212))}
LOW = {"p1": 0.0, "p2": 4.0, "p3": 12.0, "p4": 22.0, "q1": 4.0, "q2": 6.0}      # quanto manca a ogni piedino, da fermo, per toccare terra
HORN = {"c1": 0.22, "c2": 0.26, "c3": 0.27, "c4": 0.25}
CURL = {"c3": 0.45, "c4": 0.55}
TIMES = {**WHEN, "ingoia": WHEN["morde"]}


def swung(point, hinge, degrees, moved):
    """Dove va un punto se gira attorno a un perno che intanto si e' spostato di moved (tutto in su = +)."""
    x, y = turned(point[0] - hinge[0], hinge[1] - point[1], degrees)
    return hinge[0] + moved[0] + x - point[0], (hinge[1] - point[1]) * -1 + moved[1] + y


def act(shell, hull, s, beats=None, loop=False, mouth=0.0, horn=0.0, curl=0.0, stick=None, above=None, **how):
    c = lambda name: curve(s, how.pop(name, 0.0), loop)
    n = len(curve(s, 0.0, loop))
    zero = np.zeros(n)
    t = {}
    roll, rear, rump, pile, flat = c("roll"), c("rear"), c("rump"), c("pile"), c("flat")
    dx, dy = turned(MID[0] - AT["body"][0], AT["body"][1] - MID[1], roll)
    t["body.x"] = c("x") + dx - (MID[0] - AT["body"][0])
    t["body.y"] = c("y") - dy + (AT["body"][1] - MID[1])
    t["body.giro"] = roll
    # Gli anelli: davanti si alza un pezzo dopo l'altro, e cosi' dietro.
    two, one, three = -0.42 * rear + 0.4 * rump, -rear, rump
    b2 = swung(AT["s2"], H3, two, (zero, zero))
    knee = swung(H2, H3, -0.42 * rear, (zero, zero))
    b1 = swung(AT["s1"], H2, one, knee)
    back = swung(H3, H2, 0.4 * rump, (zero, zero))
    b3 = swung(AT["s3"], H3, three, back)
    b2 = tuple(a + b for a, b in zip(b2, swung(AT["s2"], H2, 0.4 * rump, (zero, zero)))) if np.abs(rump).any() else b2
    for bone, (mx, my), turn, x, y in (("s1", b1, one, -9.0, 0.0), ("s2", b2, two, 0.0, 6.0), ("s3", b3, three, 10.0, 1.0)):
        gone, risen = turned(mx - x * pile, my + y * np.maximum(pile, 0.0), roll)      # gli spostamenti non girano col corpo: si girano qui
        t[f"{bone}.x"], t[f"{bone}.y"], t[f"{bone}.giro"] = -gone, risen, turn
        t[f"{bone}.lungo"] = 0.08 * pile - flat
        t[f"{bone}.largo"] = -0.07 * pile - 0.1 * flat + 0.4 * flat * (bone != "s2")
    t["head.giro"], t["head.x"], t["head.y"] = c("head"), c("reach"), c("up")
    open_ = np.clip(curve(s, mouth, loop), 0.0, 1.0)
    t["lid_mouth.lungo"], t["lid_mouth.largo"] = open_, -0.5 * (1 - open_) ** 2
    lid = c("lid")
    for side in ("near", "far"):
        shut = np.clip(lid + c(f"lid_{side}"), 0, 1)
        t[f"lid_{side}.lungo"] = shut
        t[f"lid_{side}.largo"] = np.sqrt(np.clip(1 - (1 - 1.24 * np.minimum(shut, 0.8)) ** 2, 0.02, 1)) - 1       # larga quanto l'occhio a quell'altezza
        t[f"lid_low_{side}.lungo"] = np.clip((shut - 0.62) / 0.38, 0, 1)
    # Le pupille non escono mai dal bianco: quella di qua gira in un cerchio, quella di la' in una fessura.
    gx, gy = c("near") - 7.8, c("near_v")
    keep = np.minimum(1.0, 10.6 / np.maximum(np.hypot(gx, gy), 1e-6))
    far_v = np.clip(c("far_v"), -9.0, 9.0)
    far = np.clip(c("far"), -7.4 + 0.4 * np.abs(far_v), 0.0)
    for bone, x, y in (("un", gx * keep + 7.8, gy * keep), ("uf", far, far_v)):
        gone, t[f"{bone}.y"] = turned(-x, y, roll + one + t["head.giro"])
        t[f"{bone}.x"] = -gone
    base = c("base")
    for bone, line in layers(follow(HORN, horn, 0.03), follow(CURL, curl, 0.03)).items():
        t[f"{bone}.giro"] = curve(s, line, loop) + base * (bone == "c1")
    share = {"p1": c("front"), "p2": c("mid"), "p3": c("back")}
    share.update(q1=share["p1"], q2=share["p1"], p4=share["p3"])
    own = {f"{foot}.{axis}": c(f"{foot}_{axis}") for foot in FEET for axis in ("x", "y", "g")}
    for name in list(how):
        bone, _, channel = name.rpartition("_")
        t[f"{bone}.{channel}"] = t.get(f"{bone}.{channel}", 0.0) + curve(s, how.pop(name), loop)
    clip = {"seconds": s, "loop": loop, "tracks": t}
    if beats is not None:
        clip["beats"] = beats
    touch(shell, clip, hull, stick, floor=5.0, above=None if above is None else curve(s, above, loop))
    # I piedini, dopo: quanto seguono il loro anello; mai sotto il terreno, ognuno dalla sua altezza.
    done = shell.pose(clip)
    for foot, (ring, at) in FEET.items():
        px, py = shell.where(done, ring, at)
        t[f"{foot}.x"] = share[foot] * (at[0] - px) + own[f"{foot}.x"]
        t[f"{foot}.y"] = np.maximum(share[foot] * (py - (TALL - at[1])) + own[f"{foot}.y"], -LOW[foot])
        t[f"{foot}.giro"] = share[foot] * done[ring][2] + own[f"{foot}.g"]
    return clip


STARTS = {"p4": 0.0, "p3": 0.16, "p2": 0.34, "p1": 0.54, "q1": 0.62, "q2": 0.46}


def crawl(shell, hull, s, ground, stride, high, hump, delay=0.17, **how):
    """L'onda: parte dal sedere, passa per la pancia, arriva davanti; per ultima la testa. Ogni piedino si alza quando sotto di lui passa l'onda."""
    lifted = lambda start: (start + ground + 0.5 * (1 - ground)) % 1.0       # quando il piedino e' in aria
    peak = lambda at: (lambda p: np.exp(-(((p - at + 0.5) % 1.0 - 0.5) / 0.15) ** 2))
    rings = {"s3": lifted(0.08), "s2": lifted(0.08 + delay * 1.5), "s1": lifted(0.08 + delay * 3.0)}
    extra = {}
    for bone, at in rings.items():
        up, ahead = peak(at), peak((at + 0.12) % 1.0)
        extra[f"{bone}_y"] = lambda p, f=up: hump * f(p)
        extra[f"{bone}_x"] = lambda p, f=ahead: 0.42 * hump * (f(p) - 0.26)
        extra[f"{bone}_lungo"] = lambda p, f=up: 0.007 * hump * f(p)
        extra[f"{bone}_largo"] = lambda p, f=up: -0.005 * hump * f(p)
    for name, line in extra.items():
        how[name] = [line, how[name]] if name in how else line
    clip = act(shell, hull, s, None, True, **how)
    for foot, start in STARTS.items():
        for what, values in paw(s, start, ground, stride, high, 12.0, 0.9).items():
            clip["tracks"][f"{foot}.{what}"] = values
    clip["stride"] = stride / ground
    return clip


def chew(start, end, step, wide=0.55, shut=0.0):
    """Mastica: apre e chiude svelto."""
    words, t = [f"{start:.3f}:{shut}"], start
    while t + step <= end + 1e-6:
        words += [f"{t + 0.5 * step:.3f}:{wide}", f"{t + step:.3f}:{shut}"]
        t += step
    return " ".join(words)


def gulp(start, much=1.0, step=0.11):
    """Il boccone che scende: la gola si gonfia, poi un anello dopo l'altro."""
    lump = lambda at, v: f"{at - 0.09:.3f}:0 {at:.3f}:{v * much:.3f} {at + 0.12:.3f}:0"
    return {"gola_largo": lump(start, 0.16), "s1_lungo": lump(start + 0.4 * step, 0.05), "s1_largo": lump(start + 0.5 * step, 0.08), "s2_lungo": lump(start + 1.5 * step, 0.15), "s2_largo": lump(start + 1.5 * step, 0.12),
            "s3_lungo": lump(start + 2.6 * step, 0.12), "s3_largo": lump(start + 2.6 * step, 0.09)}


def many(*parts):
    """Piu' cose insieme: chi parla dello stesso osso si somma."""
    return layers(*parts)


def clips(shell, hull):
    made = {}

    def do(title, s=None, loop=False, parts=(), **how):
        seconds, beats = TIMES.get(title, (s, None))
        made[title] = act(shell, hull, s or seconds, beats, loop, **many(how, *parts))
    # Fermo: rumina. Un occhio va per conto suo, l'altro lo segue tardi; manda giu', il boccone gli attraversa tutto il corpo, e il corno fa boing.
    do("fermo", 4.6, loop=True, parts=(gulp(2.55, 1.0),), pile=wave(0.22, 0.0, 2), up=wave(1.2, 0.1, 2), head="0:0 .5:2 1.5:-2 2.2:-5 2.42:-9 2.58:5 2.9:1 3.5:-3 4.6:0", y=0.0,
       mouth=[chew(0.35, 1.0, 0.13, 0.32), chew(1.3, 2.08, 0.13, 0.34), "2.3:0 2.42:.55 2.52:0 4.6:0"], gola_y=[chew(0.35, 1.0, 0.13, 1.6), chew(1.3, 2.08, 0.13, 1.6)],
       near="0:0 .4:0 .55:17 1.7:17 1.85:8 2.6:8 3.0:0 4.6:0", near_v="0:0 .4:0 .55:-7 1.2:-7 1.35:5 1.7:5 1.9:0 2.7:0 2.85:10 3.1:0 4.6:0", far="0:0 .95:0 1.1:-7 2.3:-7 2.9:-7 3.05:0 4.6:0", far_v="0:0 .95:0 1.1:5 1.9:5 2.05:-6 2.7:-6 3.0:0 4.6:0",
       lid_near="2.42:0 2.5:1 2.6:0 4.1:0 4.17:1 4.26:0", lid_far="2.5:0 2.58:1 2.7:0 3.7:0 3.77:1 3.86:0", horn=["0:0 1.2:6 2.2:-4 2.7:-6 2.86:30 3.02:-20 3.18:16 3.36:-9 3.56:4 4.6:0", wave(3.0, 0.2, 2)], curl="2.8:0 2.92:26 3.1:-22 3.3:14 3.5:-6 3.8:0")
    # Cammina: l'onda dal sedere alla testa; la testa arriva dopo, ciondolando, e cerca da mangiare.
    made["cammina"] = crawl(shell, hull, 0.92, 0.6, 26.0, 11.0, 13.0, head="0:-2 .2:-4 .36:-5 .5:7 .62:2 .74:5 .92:-2", up=wave(3.0, 0.05), reach=wave(4.0, 0.2), horn=wave(13.0, 0.45), curl=wave(14.0, 0.6), near=wave(4.0, 0.2, 1, 12.0), near_v=-6.0, far=-2.0, far_v=wave(4.0, 0.5))
    # Corre: ha visto qualcosa di buono: la bocca gia' aperta.
    made["corre"] = crawl(shell, hull, 0.46, 0.46, 36.0, 14.0, 15.0, head=[wave(5.0, 0.3, 1, 4.0), wave(4.0, 0.55, 2)], up=wave(3.0, 0.05), reach=wave(5.0, 0.2, 1, 3.0), horn=wave(20.0, 0.45, 1, -10.0), curl=wave(20.0, 0.6), mouth=wave(0.16, 0.3, 1, 0.45), near=18.0, near_v=wave(5.0, 0.2), far=0.0, far_v=wave(5.0, 0.6))
    # Galoppa: un aspirapolvere: bocca spalancata rasoterra, il corpo dietro che ribolle, il corno che sventola.
    made["galoppa"] = crawl(shell, hull, 0.2333, 0.26, 50.0, 18.0, 17.0, y=wave(4.5, 0.1, 1, 4.5), rear=-3.0, head=[wave(6.0, 0.3, 1, 9.0), wave(4.5, 0.55, 2)], up=wave(4.0, 0.05, 1, 2.0), reach=wave(5.0, 0.2, 1, 7.0), horn=wave(24.0, 0.45, 1, -34.0), curl=wave(26.0, 0.6, 1, -6.0), mouth=wave(0.08, 0.3, 1, 0.24), near=wave(3.0, 0.1, 1, 16.0), near_v=wave(8.0, 0.2), far=-3.0, far_v=wave(8.0, 0.7), gola_largo=wave(0.06, 0.2, 1, 0.04))
    # Ingoia: si drizza piu' che puo', la bocca diventa tutta la faccia... GNAM, ci casca sopra; mastica come una macchina, e manda giu'.
    do("ingoia", parts=(gulp(0.93, 1.3, 0.05),), rear=".1:-5 .32:32 .39:35 .46:-7 .54:-4 .62:-6 .86:-3 .95:7 1.08:0", head=".1:6 .3:-10 .39:-14 .46:18 .52:16 .6:20 .72:14 .84:10 .92:-12 1.02:3 1.12:0", up=".3:6 .39:8 .46:-6 .6:-4 .9:0", x=".12:-3 .34:-14 .4:-14 .46:22 .6:18 .84:12 1.08:0", reach=".34:-2 .46:12 .6:8 .9:0",
       pile=".12:.3 .36:.9 .46:-1.0 .58:-.5 .8:0 .92:.5 1.05:0", mouth=[".12:0 .32:1 .42:1 .47:.05 .52:0", chew(0.54, 0.86, 0.064, 0.5)], front=".16:0 .24:.9 .41:.9 .46:0", flat=".45:0 .48:.13 .56:.02 .66:0",
       near=".1:0 .2:18 .6:18 .8:2 1.0:0", near_v=".2:-4 .36:-10 .5:4 .62:-8 .74:9 .86:0", far=".1:0 .2:0 .46:0 .56:-6 .8:-6 1.0:0", far_v=".2:4 .36:-7 .5:7 .66:-6 .8:5 .95:0", lid=".44:0 .475:1 .55:.6 .84:.6 .9:1 .98:0", horn=".12:10 .34:-34 .42:-42 .49:52 .58:-24 .68:16 .78:-9 .97:26 1.06:-14 1.14:0", curl=".34:-26 .5:54 .6:-34 .72:20 .84:-10 1.0:16 1.12:0")
    # Piomba: il corno e' una molla: ci si siede sopra, lo schiaccia, BOING; per aria tutto disteso, atterra di pancia e ondeggia come un budino.
    do("piomba", rear=".14:4 .27:9 .32:20 .44:6 .58:-10 .67:-14 .72:3 .84:9 .96:-4 1.1:2 1.25:0", rump=".16:-3 .28:-5 .33:14 .5:4 .67:6 .78:-3 .92:3 1.05:0", y=".3:0 .42:40 .52:50 .6:34 .68:0", x=".14:-6 .28:-14 .42:2 .68:14 1.0:9 1.25:0", roll=".3:0 .4:-16 .54:6 .67:3 .72:0", pile=".14:.5 .28:1.4 .35:-2.6 .5:-2.0 .6:-1.4 .68:.2 .73:-1.0 .85:.8 .98:-.4 1.12:0",
       flat=".14:.05 .28:.14 .33:-.05 .66:0 .71:.34 .79:-.1 .88:.14 .98:-.05 1.1:.03 1.2:0", front=".08:0 .16:1 .66:1 .7:0", mid=".08:0 .16:1 .66:1 .7:0", back=".08:0 .16:1 .67:1 .7:0", head=".14:8 .28:-14 .4:14 .58:-14 .68:18 .75:-12 .87:8 1.0:-5 1.15:0", mouth=".3:0 .36:.8 .62:.7 .7:0 .78:.35 .9:0",
       base=".07:0 .18:-126 .28:-138 .32:-120 .39:16 .5:0", horn=".14:-30 .22:-72 .28:-60 .32:-70 .39:34 .46:40 .56:-20 .7:56 .8:-42 .92:26 1.05:-14 1.2:0", curl=".14:-20 .22:-56 .28:-10 .33:-60 .38:-40 .46:20 .6:-10 .71:50 .83:-40 .95:24 1.1:-10 1.25:0", near=".3:0 .42:14 .68:18 .78:2 .9:10 1.1:0", near_v=".28:0 .42:-11 .56:-4 .71:11 .84:-9 .97:6 1.1:0", far=".4:0 .5:-7 .8:-7 1.0:0", far_v=".3:8 .46:-8 .72:8 .86:-7 1.0:4 1.15:0", lid=".2:.4 .3:0 .67:0 .71:1 .78:0")
    # Soffia: risucchia, la gola diventa un pallone, gli occhi escono di strabismo... PUFF: si svuota di colpo e rincula sul sedere.
    do("soffia", gola_largo=".06:-.08 .16:.22 .24:.42 .3:.46 .345:-.1 .5:-.06 .7:0", gola_lungo=".16:.14 .24:.28 .3:.3 .345:-.06 .5:0", s1_largo=".16:.06 .28:.16 .345:-.06 .5:0", s1_lungo=".16:.04 .28:.1 .345:-.04 .5:0", head_largo=".16:.02 .28:.07 .35:-.05 .46:0", rear=".12:-2 .28:12 .35:-3 .5:3 .7:0", head=".08:-8 .24:-18 .3:-22 .35:20 .44:14 .6:6 .8:0", reach=".24:-6 .3:-7 .35:14 .5:9 .75:0", up=".28:8 .36:-4 .55:0",
       x=".28:4 .36:-8 .48:-15 .66:-9 .92:0", pile=".28:.7 .36:-.9 .5:.7 .66:-.2 .8:0", mouth=".04:.6 .1:.7 .15:0 .32:0 .35:.72 .5:.6 .66:0", near=".12:0 .28:20 .36:16 .6:0", near_v=".12:0 .28:4 .37:-8 .5:6 .66:0", far=".12:0 .28:-8 .4:-8 .6:0", far_v=".28:-3 .37:7 .52:-5 .7:0", lid=".33:0 .36:1 .48:.8 .56:0", front=".22:0 .28:.5 .34:0", horn=".24:-22 .3:-30 .37:38 .48:-26 .6:16 .74:-8 .9:0", curl=".24:-30 .3:-44 .38:60 .5:-34 .64:20 .8:-8 .95:0")
    # Posa: la goccia di miele: si pianta sulle zampe davanti, alza tutto il sedere e il corno arriva davanti al muso; lo scuote finche' la goccia cade, e se la vorrebbe mangiare.
    do("posa", rump=".1:-6 .27:26 .36:22 .44:26 .56:23 .66:-5 .78:3 .9:0", rear=".1:4 .26:-3 .6:-3 .7:7 .85:0", roll=".12:-2 .27:6 .56:6 .66:-2 .8:0", base=".08:-14 .24:24 .33:31 .56:30 .66:-20 .76:8 .88:0", horn=".08:-16 .26:-24 .33:4 .39:-22 .45:4 .51:-22 .57:-4 .68:-26 .78:16 .9:-6 1.02:0", curl=".08:-20 .26:-60 .34:8 .4:-56 .46:10 .52:-56 .58:0 .7:-34 .8:18 .92:-6 1.04:0",
       back=".1:0 .2:1 .56:1 .64:0", mid=".12:0 .24:.55 .54:.55 .62:0", head=".1:-6 .27:-12 .4:-15 .56:-12 .64:12 .74:-8 .84:4 .97:0", up=".12:2 .27:-6 .56:-6 .66:3 .82:0", x=".1:-5 .28:9 .56:9 .67:-3 .82:0", reach=".27:-10 .56:-10 .66:8 .82:0",
       near=".1:0 .26:14 .5:14 .58:20 .85:0", near_v=".12:0 .24:14 .44:14 .52:-12 .7:-12 .9:0", far=".24:0 .36:-6 .56:-6 .64:0", far_v=".24:0 .36:9 .52:9 .6:-7 .75:-7 .9:0", mouth=".5:0 .58:.5 .63:.7 .68:.05 .74:.4 .8:0", lid=".64:0 .68:1 .74:0")
    # Chiama: si tira su dritto come un periscopio e strilla; gli occhi girano uno di qua e uno di la', il corno batte il tempo.
    do("chiama", rear=".1:-7 .28:46 .4:39 .52:48 .66:39 .78:48 .88:41 1.0:-7 1.12:3 1.22:0", head=".1:12 .28:18 .4:30 .52:16 .66:30 .78:16 .88:24 1.0:12 1.12:-3 1.22:0", pile=".1:.6 .28:-.9 .86:-.9 1.0:.7 1.12:0", front=".12:0 .2:1 .9:1 .98:0", mid=".16:0 .26:.55 .86:.55 .95:0", back=".16:0 .26:.8 .86:.8 .95:0", x=".1:3 .28:-12 .86:-12 1.0:2 1.15:0", mouth=".22:0 .29:.85 .38:.3 .52:.95 .64:.3 .78:.95 .9:0",
       near=[".14:0 .3:10 .86:10 1.0:0", lambda p: 9.0 * np.sin(TAU * 4 * p) * np.clip(4 * np.minimum(p - 0.2, 0.68 - p), 0, 1)], near_v=lambda p: 10.0 * np.cos(TAU * 4 * p) * np.clip(6 * np.minimum(p - 0.2, 0.68 - p), 0, 1),
       far=[".14:0 .3:-4 .86:-4 1.0:0", lambda p: 3.5 * np.sin(-TAU * 3 * p) * np.clip(4 * np.minimum(p - 0.2, 0.68 - p), 0, 1)], far_v=lambda p: 8.0 * np.cos(TAU * 3 * p + 1) * np.clip(6 * np.minimum(p - 0.2, 0.68 - p), 0, 1),
       horn=".1:20 .28:-24 .4:26 .52:-28 .66:26 .78:-28 .9:20 1.02:-12 1.16:0", curl=".28:-30 .42:34 .54:-34 .68:34 .8:-34 .92:26 1.06:-14 1.2:0", flat=".98:0 1.02:.12 1.1:0", lid=".98:0 1.02:1 1.1:0")
    # Incita: la ola: una gobba alta gli corre dal sedere alla testa, e la testa la lancia in aria; due volte, la seconda e' un salto.
    hill = lambda *at: " ".join(f"{a - 0.13:.2f}:0 {a:.2f}:{v} {a + 0.13:.2f}:0" for a, v in at)
    do("incita", front=".94:0 1.0:.9 1.08:.9 1.14:0", s3_y=hill((0.16, 22), (0.72, 30)), s2_y=hill((0.29, 26), (0.85, 36)), s1_y=hill((0.42, 15), (0.98, 26)), s3_lungo=hill((0.16, 0.12), (0.72, 0.2)), s2_lungo=hill((0.29, 0.14), (0.85, 0.22)), s1_lungo=hill((0.42, 0.08), (0.98, 0.14)), rear=".3:-4 .46:13 .58:-5 .86:-9 1.02:26 1.14:-6 1.28:3 1.4:0",
       head=".28:14 .46:-24 .6:10 .84:18 1.02:-34 1.15:14 1.28:-4 1.42:0", up=".3:-5 .47:14 .6:0 .86:-7 1.03:22 1.16:-3 1.3:0", mouth=".36:0 .46:.8 .58:0 .92:0 1.02:1 1.12:.9 1.22:0", horn="0:0 .08:22 .2:-34 .34:20 .5:-10 .62:30 .76:-46 .9:30 1.04:-16 1.18:26 1.32:-10 1.45:0", curl=".2:-40 .34:30 .5:-10 .64:30 .76:-54 .92:40 1.08:-20 1.22:20 1.4:0",
       p4_y=hill((0.16, 12), (0.72, 18)), p3_y=hill((0.2, 12), (0.76, 20)), p2_y=hill((0.29, 14), (0.85, 22)), p1_y=hill((0.42, 10)), q1_y=hill((0.44, 10)), q2_y=hill((0.4, 10)), near=".3:0 .46:12 .9:12 1.04:18 1.3:0", near_v=".3:-6 .47:12 .62:0 .86:-10 1.03:14 1.2:-4 1.35:0", far=".3:0 .5:-6 1.1:-6 1.3:0", far_v=".34:-6 .52:9 .66:0 .9:-8 1.08:9 1.3:0", lid=".5:0 .55:1 .62:0 1.12:0 1.17:1 1.26:0", flat="1.12:0 1.16:.12 1.26:0")
    # Colpito: si chiude a fisarmonica, un anello contro l'altro, resta li' tutto pieghe con gli occhi che sbattono... e si riapre a molla.
    do("colpito", 0.95, x=".06:-14 .16:-24 .32:-20 .44:-4 .56:-10 .8:0", s1_x=".05:-22 .16:-30 .32:-26 .42:14 .54:-7 .68:3 .8:0", s2_x=".08:-6 .18:-12 .32:-10 .44:8 .56:-4 .7:0", s1_y=".08:5 .2:9 .32:7 .44:0", s2_y=".08:8 .2:17 .32:14 .43:-1 .56:4 .7:0", s1_lungo=".06:.1 .2:.16 .32:.14 .44:-.08 .56:.03 .7:0", s2_lungo=".1:.1 .2:.2 .32:.18 .44:-.08 .58:.03 .7:0", s1_largo=".08:-.12 .3:-.14 .44:.05 .6:0", s2_largo=".1:-.14 .32:-.16 .44:.05 .6:0",
       head=".04:-20 .12:16 .24:20 .32:16 .42:-16 .54:8 .66:-3 .8:0", reach=".05:-10 .2:-14 .32:-10 .43:12 .56:-3 .7:0", head_largo=".05:-.1 .2:-.06 .42:.04 .56:0", rump=".08:6 .2:-3 .42:4 .56:0", mouth=".04:.9 .14:.35 .3:.3 .42:.7 .52:0", near=".04:0 .08:20 .18:-3 .27:20 .37:-3 .46:18 .56:2 .72:0", near_v=".05:10 .14:-10 .23:9 .32:-8 .42:6 .55:0", far=".08:-9 .17:0 .26:-9 .36:0 .46:-7 .6:0", far_v=".05:-8 .14:8 .23:-8 .33:7 .44:-4 .56:0",
       horn=".05:54 .16:-40 .28:30 .4:-30 .52:34 .64:-18 .76:9 .88:0", curl=".05:60 .17:-56 .29:40 .41:-40 .54:36 .66:-20 .8:8 .92:0", lid_near=".62:0 .67:1 .75:0", lid_far=".7:0 .75:1 .83:0", p1_x=".04:-18 .15:-44 .32:-42 .43:2 .54:-10 .7:0", q1_x=".04:-18 .15:-40 .32:-38 .43:4 .54:-10 .7:0", q2_x=".04:-18 .15:-42 .32:-40 .43:4 .54:-10 .7:0", p2_x=".06:-12 .17:-28 .32:-26 .44:2 .55:-10 .7:0", p3_x=".08:-6 .18:-18 .32:-16 .46:-4 .6:0", p4_x=".1:-4 .2:-14 .34:-12 .5:0")
    # Schiva: una frittella: si sgonfia e si spiaccica, il corno sdraiato indietro; il colpo passa sopra, e un occhio lo guarda passare.
    do("schiva", flat=".04:-.06 .12:.5 .28:.52 .37:-.14 .45:.06 .53:0", head_lungo=".04:.03 .12:-.36 .28:-.38 .37:.1 .46:-.03 .54:0", head_largo=".12:.12 .28:.13 .38:-.04 .5:0", x=".12:-6 .28:-7 .42:0", up=".12:-6 .28:-7 .38:6 .5:0", head=".12:5 .28:4 .4:-6 .54:0", horn=".05:14 .12:-84 .26:-92 .37:30 .46:-14 .54:0", curl=".12:-30 .26:-20 .38:40 .48:-14 .55:0", near=".06:0 .12:0 .28:18 .42:0", near_v=".1:0 .15:11 .28:11 .4:0", far=".1:0 .16:-6 .28:0 .4:0", far_v=".12:0 .18:8 .28:8 .4:0",
       p1_x=".12:9 .28:9 .4:0", q1_x=".12:12 .28:12 .4:0", p4_x=".12:-12 .28:-12 .4:0", p3_x=".12:-5 .28:-5 .4:0", s1_y=".12:-2 .28:-2 .38:0", s2_y=".12:-3 .28:-3 .38:0", lid_far=".04:0 .08:1 .14:0")
    # Balza: una molla da scale: il sedere parte per primo, la testa arriva quando lui e' gia' a terra, e per poco non lo scavalca.
    do("balza", y="0:0 .07:14 .2:30 .32:18 .42:0", s3_x="0:8 .1:-26 .24:-20 .4:0 .5:4 .62:0", s3_y="0:0 .08:14 .2:4 .32:-8 .42:0", s2_x="0:4 .12:-12 .26:-8 .4:0", s2_y="0:0 .1:12 .22:12 .36:0", s1_x="0:6 .1:10 .22:-2 .34:12 .44:-14 .54:4 .66:0", rear="0:-8 .12:-4 .3:12 .42:16 .48:-8 .58:4 .68:0", pile="0:1.2 .1:-1.2 .24:-.4 .36:-1.0 .46:1.4 .56:-.5 .67:0", roll="0:0 .12:6 .28:-10 .42:0", front=".04:0 .1:1 .4:1 .46:0", mid=".03:0 .08:1 .39:1 .43:0", back="0:0 .05:1 .38:1 .42:0",
       head="0:10 .12:20 .28:-14 .44:-20 .5:22 .6:-7 .69:0", mouth=".04:0 .12:.6 .38:.5 .46:0", horn="0:-20 .1:44 .24:-34 .38:-46 .47:44 .57:-20 .69:0", curl="0:-20 .12:50 .26:-40 .4:-30 .49:54 .6:-18 .7:0", near="0:0 .12:16 .4:18 .5:0", near_v="0:0 .12:-10 .28:10 .45:-9 .56:5 .68:0", far_v="0:0 .14:9 .3:-8 .47:8 .6:0", far=".1:0 .16:-6 .44:-6 .56:0", flat=".4:0 .44:.16 .52:-.04 .62:0", lid=".42:0 .46:1 .53:0")
    # Cade: gli occhi girano a vuoto, si drizza ubriaco, si ribalta sulla schiena; dondola, i piedini si agitano, e poi piu' niente.
    limp = lambda v, w: f".4:0 .5:{v} .57:{-v} .64:{0.7 * v:.0f} .72:{w} 1.0:{w}"
    do("cade", x=".08:-6 .24:-14 .4:-10 .6:-6 1.0:-6", rear=".06:12 .14:-2 .27:34 .36:36 .48:8 .56:-4 .66:0 1.0:0", roll=".2:0 .3:-26 .38:-80 .48:-186 .56:-206 .65:-178 .74:-198 .84:-188 .92:-191 1.0:-190", stick=".3:0 .42:1 1.0:1", above=".34:0 .46:9 .58:0", front=".1:0 .2:1 1.0:1", mid=".22:0 .32:1 1.0:1", back=".28:0 .36:1 1.0:1", base=".36:0 .48:-84 .6:-66 .72:-86 1.0:-84", pile=".08:.4 .3:-.4 .48:.9 .6:.1 .8:.2 1.0:.2", head=".08:-10 .18:12 .3:-20 .44:26 .54:8 .64:16 .8:6 1.0:6",
       mouth=".06:.5 .2:.1 .32:.7 .46:.8 .6:.25 .78:.34 1.0:.34", near=".04:0 .1:18 .18:0 .26:18 .34:4 .5:8 1.0:8", near_v=".04:0 .1:0 .14:-10 .22:10 .3:-10 .4:0 1.0:0", far=".08:-8 .16:0 .24:-8 .34:-3 1.0:-3", far_v=".06:8 .14:-8 .22:8 .3:-6 .4:0 1.0:0", lid_near=".5:0 .54:1 .6:.3 .7:.5 .8:1 1.0:1", lid_far=".5:0 .54:1 .62:.4 .72:1 1.0:1",
       horn=".06:30 .18:-26 .3:-10 .4:-10 .5:-60 .6:-30 .72:-52 .84:-44 1.0:-45", curl=".1:20 .3:-10 .4:-20 .5:-40 .62:20 .78:-14 1.0:-10", p1_g=limp(30, 14), p2_g=limp(-30, -10), p3_g=limp(28, 12), p4_g=limp(-26, -14), q1_g=limp(-24, -8), q2_g=limp(26, 8), flat=".46:0 .5:.1 .58:-.03 .7:.04 1.0:.06", gola_largo=".5:0 .6:.05 .8:-.04 1.0:-.04")
    made["si_rialza"] = rise(shell, hull, made["cade"])
    # Stanco: vuoto. La pancia brontola (un bozzo che gira), il corno gli e' caduto sugli occhi, la bocca aperta chiede ancora.
    do("stanco", 3.0, loop=True, flat=lambda p: 0.2 + 0.035 * np.sin(TAU * 2 * p), head="0:15 1.1:18 1.7:17 1.95:9 2.2:13 3.0:15", up=wave(1.6, 0.1, 2, -7.0), head_lungo=-0.05, rear=-3.0, base="0:50 1.2:54 1.75:53 1.95:36 2.15:58 2.35:46 2.6:52 3.0:50", horn="0:2 1.75:4 1.95:-10 2.15:12 2.35:-4 2.6:3 3.0:2", curl="0:8 1.75:9 2.0:-10 2.2:26 2.4:2 3.0:8", mouth="0:.35 .4:.5 .75:.32 1.15:.5 1.5:.35 1.9:.62 2.3:.4 3.0:.35", lid_near="0:.5 1.5:.72 1.7:.75 1.85:.2 2.3:.35 3.0:.5", lid_far="0:.7 1.2:.8 1.95:.82 2.1:.3 2.5:.5 3.0:.7",
       near="0:4 1.7:4 1.9:14 2.4:14 3.0:4", near_v="0:-9 1.7:-9 1.9:0 2.3:-4 3.0:-9", far_v="0:-7 2.0:-7 2.15:3 2.5:-4 3.0:-7", far=-2.0, s2_lungo="1.5:0 1.68:.12 1.8:.02 1.95:.14 2.1:0", s2_largo="1.5:0 1.68:.1 1.8:-.02 1.95:.1 2.1:0", s3_lungo="1.62:0 1.8:.1 1.95:0", gola_largo=lambda p: 0.05 * np.sin(TAU * 2 * p), p1_x=5.0, q1_x=6.0, p4_x=-6.0)
    # Teme: si appiattisce a terra piu' che puo', il corno gli cade molle dietro; gli occhi sbarrati, le pupille due puntini che scattano di qua e di la'. Trema tutto.
    shake = lambda v, late=0.0, times=18: lambda p: v * np.sin(TAU * times * np.asarray(p) + late)
    wide = {f"{eye}_{channel}": v for eye in ("en", "ef") for channel, v in (("lungo", 0.1), ("largo", 0.14 if eye == "en" else 0.05))}
    tiny = {f"{pupil}_{channel}": v for pupil in ("un", "uf") for channel, v in (("lungo", -0.34), ("largo", -0.42))}
    do("teme", 1.5, loop=True, x=[-8.0, shake(1.3)], flat=[0.27, shake(0.014, 0.4)], pile=[0.7, wave(0.12, 0.0, 2)], reach=[-9.0, shake(1.0, 1.0)], up=[-9.0, shake(0.8, 2.0)], head=[6.0, wave(1.5, 0.2)], head_lungo=-0.1, head_largo=0.02, base=[-20.0, shake(1.2)], horn=[-262.0, shake(5.0, 0.5)], curl=[-4.0, shake(6.0, 1.0)],
       near="0:17 .42:17 .47:-3 .8:-3 .85:17 1.5:17", near_v="0:2 .42:2 .47:5 .8:5 .85:2 1.2:2 1.25:-3 1.5:2", far="0:0 .44:0 .49:-6 .82:-6 .87:0 1.5:0", far_v=[1.0, wave(2.0, 0.3)], mouth=[0.12, shake(0.05)], p1_x=[4.0, shake(0.8)], q1_x=[6.0, shake(0.8, 2.0)], p4_x=-9.0, p3_x=-3.0, **wide, **tiny)
    # Pronto: ha fame adesso: saltella sui piedini davanti, batte la bocca, e il corno gira come un lazo.
    do("pronto", 1.2, loop=True, rear=wave(3.0, 0.0, 3, 7.0), pile=wave(0.4, 0.1, 3, 0.3), head=wave(4.0, 0.15, 3, -7.0), up=wave(2.0, 0.1, 3, 2.0), front=0.0, x=wave(2.0, 0.1, 3, 3.0), p1_y=lambda p: 7.0 * np.maximum(np.sin(TAU * 3 * p), 0), q1_y=lambda p: 7.0 * np.maximum(-np.sin(TAU * 3 * p), 0), q2_y=lambda p: 4.0 * np.maximum(np.sin(TAU * 3 * p), 0),
       mouth=lambda p: 0.15 - 0.15 * np.cos(TAU * 6 * p), horn=lambda p: -8.0 + 34.0 * np.sin(TAU * 2 * p), curl=lambda p: 42.0 * np.cos(TAU * 2 * p), near=lambda p: 14.0 + 4.0 * np.sin(TAU * p), near_v=lambda p: 5.0 * np.cos(TAU * p), far=-1.0, far_v=wave(5.0, 0.3, 2), gola_y=wave(1.4, 0.2, 6))
    # Esulta: rimbalza come una palla, tutto tondo, la bocca che ride e gli occhi che non sanno dove guardare.
    do("esulta", y=".08:0 .22:36 .3:32 .42:0", pile=".08:-.6 .2:1.3 .32:.8 .43:-.8 .54:.4 .65:0", flat=".08:.26 .16:-.1 .36:0 .44:.24 .53:-.05 .63:0", rear=".08:-6 .2:12 .34:4 .45:-6 .56:2 .65:0", roll=".04:3 .1:0 .2:-9 .29:8 .37:-6 .46:0 .52:3 .6:0", front=".08:0 .12:1 .4:1 .44:0", mid=".08:0 .12:1 .4:1 .44:0", back=".08:0 .12:1 .4:1 .44:0", head=".08:12 .2:-6 .34:2 .45:14 .56:-5 .65:0", mouth=".06:0 .14:1 .36:.9 .46:.2 .54:.4 .62:0",
       horn=".08:-40 .18:46 .3:-34 .44:50 .54:-22 .65:0", curl=".08:-40 .2:56 .32:-46 .46:56 .56:-20 .65:0", near=".08:0 .16:18 .28:0 .38:18 .5:0", near_v=".08:-10 .18:11 .3:-10 .42:-8 .52:8 .63:0", far=".1:-8 .2:0 .3:-8 .42:0", far_v=".08:8 .2:-7 .32:8 .46:-7 .6:0")
    # Trionfa: inghiotte tutto il cielo, si gonfia come un pallone, tentenna... e fa un rutto che lo sbatte seduto.
    do("trionfa", rear=".12:-6 .26:33 .36:30 .46:4 .7:2 .8:22 .9:-6 1.0:3 1.1:0", head=".12:12 .26:-10 .36:4 .48:14 .68:16 .74:-6 .8:-16 .92:12 1.02:-3 1.1:0", mouth=".12:0 .24:1 .33:1 .38:0 .74:0 .79:1 .88:.8 .96:0", front=".14:0 .22:1 .36:1 .44:0 .74:0 .79:.8 .84:.8 .9:0", s1_lungo=".36:0 .46:.14 .74:.2 .8:-.05 .92:0", s2_lungo=".4:0 .52:.26 .75:.34 .82:-.06 .94:0", s3_lungo=".44:0 .56:.22 .75:.3 .83:-.05 .95:0",
       s1_largo=".36:0 .46:.12 .74:.16 .8:-.06 .92:0", s2_largo=".4:0 .52:.22 .75:.3 .82:-.06 .94:0", s3_largo=".44:0 .56:.18 .75:.26 .83:-.05 .95:0", gola_largo=".34:0 .4:.3 .5:.12 .66:.16 .75:.34 .8:-.12 .9:0", x=".26:-12 .4:0 .7:0 .8:-14 .9:-16 1.1:0", roll=".5:0 .58:-4 .67:4 .75:-2 .8:-9 .92:3 1.02:0", up=".26:8 .4:0 .74:5 .8:12 .9:-3 1.0:0",
       horn=".12:30 .26:-40 .4:30 .52:-14 .62:16 .74:-20 .81:58 .9:-38 1.0:20 1.1:0", curl=".26:-40 .4:40 .54:-20 .74:-20 .82:64 .92:-40 1.02:16 1.11:0", near=".16:18 .36:18 .5:4 .7:4 .78:18 .95:0", near_v=".16:10 .34:6 .5:-8 .64:7 .74:-8 .82:11 .95:0", far=".16:-4 .5:-8 .74:0 .82:-8 1.0:0", far_v=".16:8 .4:-7 .58:7 .72:-7 .82:8 1.0:0", lid=".36:0 .4:1 .5:.4 .7:.4 .77:0 .9:0 .94:1 1.02:0", flat=".88:0 .92:.14 1.02:0")
    # Sussulta: il corno si raddrizza di colpo come un pelo; un occhio se ne accorge, l'altro ci mette un po'.
    do("sussulta", x=".05:2 .1:-11 .26:-12 .44:-4 .58:0", y=".04:0 .1:11 .17:0", front=".04:0 .08:1 .13:1 .17:0", mid=".04:0 .08:1 .13:1 .17:0", back=".04:0 .08:1 .13:1 .17:0", pile=".04:.3 .1:-.7 .2:1.0 .36:.8 .5:0", head=".1:-18 .24:-10 .4:6 .57:0", reach=".1:4 .22:-10 .4:-7 .56:0", horn=".04:8 .1:-46 .26:-40 .38:20 .48:-8 .58:0", curl=".04:0 .1:-84 .26:-74 .4:30 .5:-10 .58:0",
       near=".05:0 .09:18 .4:18 .54:0", near_v=".09:0 .3:2 .54:0", far=".26:0 .31:-6 .38:0 .5:0", far_v=".26:0 .31:7 .4:0", lid_far=".2:0 .25:1 .3:0", mouth=".06:0 .1:.5 .22:.3 .34:0", flat=".16:0 .2:.09 .3:0")
    return made


def rise(shell, hull, lying):
    """Si dondola sulla schiena, una, due, tre: gira, casca sui piedini, si scrolla e per prima cosa mastica a vuoto."""
    s = 1.45
    last = {name: float(np.asarray(v)[-1]) for name, v in lying["tracks"].items()}
    ease = lambda v, a, b: f"0:{v} {a}:{v} {b}:0"
    out = "0:1 .62:1 .7:0"
    kick = lambda v, w: f"0:{w} .14:{w} .2:{v} .27:{-v} .34:{v} .41:{-v} .48:{v} .55:{-v} .64:0"
    return act(shell, hull, s, (), roll="0:-190 .12:-190 .22:-168 .34:-216 .48:-150 .56:-96 .64:-18 .7:7 .78:-3 .86:0", stick="0:1 .64:1 .7:0", above=".34:0 .46:42 .52:42 .6:12 .67:0", x="0:-6 .2:0 .34:-12 .5:10 .66:4 .9:0", pile="0:.2 .22:.6 .34:.2 .48:1.0 .66:-.5 .74:.9 .86:-.4 .96:.2 1.06:0", rear=".5:0 .62:10 .7:-8 .8:4 .9:0", flat="0:.06 .14:.04 .5:0 .68:0 .73:.22 .82:-.06 .92:.03 1.0:0",
               head="0:6 .14:6 .24:-10 .34:14 .48:-14 .66:-16 .74:16 .84:-8 .92:7 1.0:-5 1.08:3 1.16:0", mouth=["0:.34 .16:.34 .26:0 .66:0 .74:.5 .8:0", chew(1.02, 1.32, 0.1, 0.36)], lid_near="0:1 .14:1 .2:0 .7:0 .74:1 .8:0", lid_far="0:1 .3:1 .36:0 .72:0 .76:1 .84:0", near="0:8 .2:16 .6:16 .8:0", near_v="0:0 .3:9 .5:-9 .72:8 .86:0", far="0:-3 .7:-3 .85:0", far_v="0:0 .4:-7 .6:7 .78:-6 .92:0",
               base="0:-84 .14:-84 .24:-70 .34:-88 .47:-84 .57:0", horn="0:-45 .14:-45 .24:-30 .34:-60 .48:-14 .58:-20 .68:36 .78:-34 .88:24 .98:-14 1.1:7 1.25:0", curl="0:-10 .3:-6 .5:0 .62:-20 .7:56 .8:-44 .9:28 1.02:-14 1.16:0", front=out, mid=out, back=out, p1_g=kick(30, 14), p2_g=kick(-30, -10), p3_g=kick(28, 12), p4_g=kick(-26, -14), q1_g=kick(-24, -8), q2_g=kick(26, 8), gola_largo="0:-.04 .3:0")
