"""Drusore, il geode: tutto pietra. Pesa, e la pietra suona: ogni zampa che posa fa vibrare la fila di cristalli, uno dopo l'altro, e
la nota si vede perche' si accendono. Non ha fretta e non arretra. Prima di ogni colpo si carica a lungo; dopo, tutto il corpo
cede sotto il suo peso. Si difende ritirando la testa sotto il cappuccio di roccia e mettendo davanti gli artigli. Se lo
colpiscono i cristalli si spengono di colpo e tornano uno alla volta. Quando comanda, indica col braccio."""

import numpy as np

from rig_four import act, curve, gait, rise
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import RATE, cycle, keys, square, wave

TAU = 2 * np.pi
# I cristalli dal muso alla coda, quanto ognuno trema (i grandi meno) e la sua nota (volte al secondo).
ROW = ("c7", "c1", "c2", "c8", "c3", "c9", "c4", "c10", "c5", "c6")
SHAKE = (1.5, 1.2, 0.8, 1.2, 0.6, 1.0, 0.7, 1.4, 1.1, 1.3)
NOTE = (10.0, 9.0, 7.5, 9.5, 6.5, 8.5, 7.0, 10.0, 9.0, 9.5)


def clock(clip):
    return np.arange(int(round(clip["seconds"] * RATE)) + 1) / RATE


def ring(clip, *hits, much=3.0, late=0.02, back=False, glow=1.0, fade=0.26):
    """Suonano: a ogni colpo (secondi) tremano e si accendono, uno late secondi dopo l'altro, dal muso alla coda (back = al contrario).
    glow = quanto si accendono, fade = in quanto si spengono."""
    t, s = clock(clip), clip["seconds"]
    for k, name in enumerate(ROW):
        turn = len(ROW) - 1 - k if back else k
        total, light = np.zeros(len(t)), np.zeros(len(t))
        for hit in hits:
            since = t - hit - late * turn
            on = np.maximum(since, 0)
            total += np.where(since > 0, much * SHAKE[k] * np.exp(-5.0 * on) * np.sin(TAU * NOTE[k] * on) * (1 if k % 2 else -1), 0.0)
            light = np.maximum(light, np.where(since >= 0, glow * np.clip(1.15 - on / fade, 0, 1), 0.0))
        clip["tracks"][f"{name}.giro"] = clip["tracks"].get(f"{name}.giro", 0.0) + total * np.clip((s - t) / 0.12, 0, 1)
        lit = clip.setdefault("light", {})
        lit[name] = np.maximum(lit.get(name, 0.0), light)


def shine(clip, text, late=0.0, back=False, only=None):
    """La luce scritta a mano, in una riga: 1 = accesi, 0,5 = si scaldano, 0 = come nel disegno, -1 = spenti. In ritardo uno dall'altro."""
    t, s = clock(clip), clip["seconds"]
    lead = np.asarray(curve(s, text, clip["loop"]), float)
    for k, name in enumerate(ROW):
        if only and name not in only:
            continue
        since = t - late * (len(ROW) - 1 - k if back else k)
        own = np.interp(since % s if clip["loop"] else np.maximum(since, 0), t, lead)
        if not clip["loop"]:
            own[-1] = lead[-1]
        clip.setdefault("light", {})[name] = own


def hum(clip, much=1.4, times=12, late=0.17):
    """Tremano sempre, in un movimento che gira in tondo."""
    for k, name in enumerate(ROW):
        clip["tracks"][f"{name}.giro"] = clip["tracks"].get(f"{name}.giro", 0.0) + cycle(clip["seconds"], wave(much * SHAKE[k], late * k, times))


def lean(clip, text, late=0.008):
    """La fila intera si piega (+ = in avanti, come aculei), i davanti per primi."""
    t = clock(clip)
    lead = np.asarray(curve(clip["seconds"], text, clip["loop"]), float)
    for k, name in enumerate(ROW):
        clip["tracks"][f"{name}.giro"] = clip["tracks"].get(f"{name}.giro", 0.0) + np.interp(np.maximum(t - late * k, 0), t, lead)


def drill(clip, *spans, out=None):
    """La trivella gira, a tratti (da, a, giri al secondo). out = quanto rientra e sporge dal suo collare."""
    t, s = clip["tracks"], clip["seconds"]
    show = [sum(square(s, on, off, rate, turn) for on, off, rate in spans) for turn in range(3)]
    t["drill.via"] = np.minimum(sum(show), 1.0)
    for turn, name in enumerate("abc"):
        t[f"show_{name}.lungo"] = np.minimum(show[turn], 1.0)
    if out is not None:
        for name in ("drill", "show_a", "show_b", "show_c"):
            t[f"{name}.x"] = curve(s, out, clip["loop"])


def teeth(clip, start, end):
    """La fessura sotto l'occhio si accende."""
    t = clock(clip)
    clip["tracks"]["show_rage.lungo"] = np.where((t >= start) & (t <= end), 1.0, 0.0)


def lights(made):
    """Dalla luce di ogni cristallo al disegno di ricambio che si vede."""
    for clip in made.values():
        n = len(clock(clip))
        for name in ROW:
            light = np.broadcast_to(clip.get("light", {}).get(name, 0.0), n)
            for how, low, high in (("d", -9.0, -0.5), ("l", 0.32, 0.72), ("h", 0.72, 9.0)):
                clip["tracks"][f"show_{name}{how}.lungo"] = np.where((light > low) & (light <= high), 1.0, 0.0)
    return made


def swim():
    """Nuota nella terra: il corpo e' sepolto fin sotto il cappuccio. Le zampe davanti si danno il cambio: gli artigli bucano il terreno davanti,
    si piantano e tirano indietro sotto, e lui avanza a ogni strappo. La trivella apre la strada."""
    s = 0.56
    c = lambda f: cycle(s, f)
    pull = lambda p, k: np.sin(TAU * (2 * p - k))
    t = {
        "body.x": c(lambda p: 4.0 * pull(p, 0.2)), "body.y": c(lambda p: 5.0 * pull(p, 0.05)), "body.giro": c(lambda p: -4.0 + 3.5 * pull(p, 0.0) + 2.5 * np.sin(TAU * p)),
        "chest.y": c(wave(3.0, 0.1, 1)), "chest.x": c(wave(3.0, 0.05, 1)), "hips.y": c(lambda p: 3.0 * pull(p, 0.35)), "hips.giro": c(lambda p: 3.0 * pull(p, 0.3)),
        "head.giro": c(lambda p: -2.0 + 4.5 * pull(p, 0.22) - 2.0 * np.sin(TAU * p)), "head.x": c(lambda p: 3.0 + 4.0 * pull(p, 0.3)), "head.y": c(lambda p: 2.0 + 2.0 * pull(p, 0.15)),
        "brow.y": c(lambda p: -1.5), "lid_near.lungo": c(lambda p: 0.3),
    }
    clip = {"seconds": s, "loop": True, "stride": 470.0, "tracks": t}
    drill(clip, (0.0, s, 5 / s))
    hum(clip, 1.5, 3, 0.1)
    clip["light"] = {name: cycle(s, lambda p, k=k: 0.5 * float(((p + 0.09 * k) % 1.0) < 0.2)) for k, name in enumerate(ROW)}
    for name, start, front, back, high in (("fn", 0.0, 62.0, -14.0, 58.0), ("ff", 0.5, 30.0, -26.0, 60.0)):
        def stroke(p, k=start):
            """0-0,5 tira sotto terra; 0,5-1 torna avanti e sbuca con gli artigli in alto."""
            q = (p - k) % 1.0
            return (0.5 + 0.5 * np.cos(TAU * q), max(np.sin(TAU * (q - 0.56)), -0.35))
        t[f"{name}.x"] = c(lambda p, f=stroke, a=front, b=back: b + (a - b) * f(p)[0])
        t[f"{name}.y"] = c(lambda p, f=stroke, h=high: 6.0 + h * max(f(p)[1], -0.1))
        t[f"{name}.giro"] = c(lambda p, k=start: -46.0 - 54.0 * np.sin(TAU * ((p - k) % 1.0 - 0.62)))
    for name, shift in (("hn", 0.0), ("hf", 0.5)):
        t[f"{name}.x"] = c(wave(10.0, shift, 1, -4.0))
    return clip


def clips(r):
    d = r.down
    made = {}

    def do(title, s, beats=None, loop=False, **how):
        made[title] = act(r, s, beats, loop, **how)
        return made[title]

    # Fermo: una montagna che respira. Una nota passa piano dalla coda al muso; ne passa un'altra, dal muso alla coda.
    c = do("fermo", 5.2, loop=True, y=wave(1.0, 0.0, 2), puff=wave(0.008, 0.05, 2), head="0:0 1.4:0 1.9:4 2.9:4 3.4:-4 4.3:-4 4.9:0", nod="0:0 1.4:0 1.9:2 2.9:2 3.4:-1 4.9:0", reach="0:0 1.4:0 1.9:-3 2.9:-3 3.4:3 4.3:3 4.9:0",
           lid="0:0 1.4:0 1.5:1 1.62:1 1.76:0 4.3:0 4.42:1 4.54:1 4.68:0", brow_y="0:0 1.4:0 1.6:-1.5 1.9:-1 3.0:-1 3.4:1.5 4.3:1.5 4.9:0", hips_giro=wave(0.7, 0.2, 1))
    ring(c, 0.4, much=1.0, late=0.15, back=True, glow=0.62, fade=0.4)
    first = {n: c["light"][n].copy() for n in ROW}
    ring(c, 3.0, much=1.0, late=0.12, glow=0.6, fade=0.3)
    for n in ROW:
        c["light"][n] = np.maximum(first[n], c["light"][n])
    # Cammina: ogni artiglio si pianta e la corona suona. Il corpo cade su ogni passo davanti e si rialza con fatica.
    knock = lambda q, rate: min(q / 0.14, 1.0) * np.exp(-rate * max(q - 0.14, 0.0)) * min((1.0 - q) / 0.1, 1.0)
    drop = lambda p: knock((2 * p) % 1.0, 5.0)
    sway = lambda p: np.sin(TAU * (p - 0.1))
    c = made["cammina"] = gait(r, 1.3, (0.0, 0.5, 0.75, 0.25), 0.72, 42.0, (26.0, 13.0), curl=(-26.0, 14.0), late=1.3, ahead=(-3.0, 0.0), x=lambda p: 3.0 * np.sin(TAU * (2 * p - 0.3)), y=lambda p: 1.0 - 6.0 * drop(p), dive=lambda p: 3.5 * drop(p) - 0.5, head=lambda p: 5.0 * knock((2 * p - 0.1) % 1.0, 3.5) - 2.0,
                               nod=lambda p: 4.0 * knock((2 * p - 0.08) % 1.0, 3.5), reach=lambda p: 3.0 * np.sin(TAU * (2 * p - 0.55)), squash=lambda p: 0.02 * drop(p), lid=0.1, brow_y=-0.8, chest_y=lambda p: 2.5 * sway(p), hips_giro=lambda p: 2.0 * np.sin(TAU * (2 * p - 0.4)), hips_y=lambda p: 2.0 * np.sin(TAU * (p - 0.35)))
    for k, name in enumerate(ROW):
        since = lambda p, k=k: (2 * p - 0.045 * k) % 1.0
        c["tracks"][f"{name}.giro"] = cycle(1.3, lambda p, k=k: 2.4 * SHAKE[k] * np.exp(-5.0 * since(p)) * np.sin(TAU * 6 * since(p)) * (1 if k % 2 else -1))
        c.setdefault("light", {})[name] = cycle(1.3, lambda p: 0.6 * float(since(p) < 0.13))
    # Corre: una frana. Gli artigli davanti insieme, il peso che li schiaccia, e di nuovo.
    c = made["corre"] = gait(r, 0.56, (0.44, 0.52, 0.0, 0.08), 0.46, 48.0, (24.0, 15.0), curl=(-40.0, 22.0), ahead=(-4.0, 0.0), y=lambda p: -3.0 + 5.5 * np.sin(TAU * (p - 0.1)), dive=lambda p: 2.0 + 7.0 * np.sin(TAU * (p - 0.32)), head=lambda p: 1.0 - 5.5 * np.sin(TAU * (p - 0.26)), nod=lambda p: 3.0 + 3.0 * np.sin(TAU * (p - 0.38)),
                             reach=lambda p: 2.0 + 6.0 * np.sin(TAU * (p - 0.2)), lid=0.25, brow_y=-1.6, squash=lambda p: 0.026 * np.sin(TAU * (p - 0.72)), hips_giro=lambda p: 5.0 * np.sin(TAU * (p - 0.5)))
    hum(c, 1.6, 6)
    c["light"] = {name: cycle(0.56, lambda p, k=k: 0.6 * float((p - 0.46 - 0.03 * k) % 1.0 < 0.24)) for k, name in enumerate(ROW)}
    # Il passo della partita (in sella): la stessa frana, a valanga, con la trivella in moto.
    c = made["galoppa"] = gait(r, 0.36, (0.38, 0.5, 0.0, 0.1), 0.28, 58.0, (26.0, 20.0), curl=(-46.0, 30.0), ahead=(-4.0, 0.0), lift=lambda p: 4.0, y=lambda p: 6.0 * np.sin(TAU * (p - 0.05)), dive=lambda p: 1.0 + 7.0 * np.sin(TAU * (p - 0.28)), head=lambda p: 1.0 - 7.0 * np.sin(TAU * (p - 0.22)), nod=lambda p: 3.0 + 3.0 * np.sin(TAU * (p - 0.34)),
                               reach=lambda p: 4.0 + 6.0 * np.sin(TAU * (p - 0.16)), lid=0.3, brow_y=-2.0, squash=lambda p: 0.03 * np.sin(TAU * (p - 0.66)), hips_giro=lambda p: 6.0 * np.sin(TAU * (p - 0.46)))
    drill(c, (0.0, 0.36, 3 / 0.36))
    hum(c, 1.8, 4)
    c["light"] = {name: cycle(0.36, lambda p, k=k: 0.6 * float((p - 0.4 - 0.03 * k) % 1.0 < 0.3)) for k, name in enumerate(ROW)}

    # Trapana. Si siede sul bacino e rientra nel cappuccio; i cristalli si caricano uno a uno, dalla coda al muso; poi tutta la massa va
    # in avanti, gli artigli si piantano e la trivella spinge.
    c = do("trapana", 1.4, (0.44, 0.56, 0.94, 1.26, 0.03, 0.05), x=".12:4 .34:-17 .44:-20 .56:24 .66:19 .94:24 1.1:5 1.24:-4", y=".12:-5 .34:1 .44:2 .565:-11 .66:-7 .94:-10 1.1:2 1.24:-5", rear=".1:0 .34:15 .44:18 .53:5 .58:0", dive=".5:0 .57:8 .94:9 1.08:0 1.2:3",
           head=".34:10 .44:14 .555:-5 .6~.92:-3:3:.05 1.08:6 1.24:-2", reach=".12:5 .34:-13 .44:-16 .555:13 .94:14 1.12:-5 1.28:0", front=".12:0 .32:1 .46:1 .54:0", squash=".54:0 .575:.06 .68:.015 .92:.02 1.05:-.01 1.2:.03",
           fn_x=".32:4 .44:10 .55:34 .98:34 1.1:14 1.22:0", fn_y=".32:12 .44:28 .555:0 .98:0 1.08:14 1.2:0", fn_g=".32:-24 .44:-52 .55:8 .98:8 1.08:-18 1.2:0", ff_x=".44:6 .54:18 1.03:18 1.2:0", ff_y=".32:8 .44:22 .545:0 1.03:0 1.12:10 1.22:0", ff_g=".32:-18 .44:-44 .54:6 1.03:6 1.12:-14 1.22:0",
           hn_g=".46:0 .56:14 .94:14 1.06:0", hn_y=".46:0 .56:3 .94:3 1.06:0", brow_y=".3:-3 .94:-3 1.12:0", lid=".3:.25 .56:.4 .94:.35 1.12:0", hips_giro=".34:-5 .44:-6 .56:6 .94:5 1.12:0")
    drill(c, (0.14, 0.4, 5.0), (0.401, 1.08, 10.0), out=".4:-5 .56:6 .6~.92:2:4:.04 1.08:0")
    teeth(c, 0.44, 0.98)
    ring(c, 0.56, 0.68, 0.8, 0.92, much=2.6, late=0.006, glow=0.0)
    shine(c, ".08:0 .14:.6 .24:.6 .3:1 .5:1 .66:1 .7:.5 .76:1 .8:.5 .86:1 .9:1 1.0:.5 1.12:.4 1.16:0", late=0.014, back=True)

    # Il salto: si tira su sul bacino, artigli in alto, e si lascia cadere. La terra lo restituisce, ricade, e solo allora si rimette in piedi.
    c = do("piomba", 1.4, (0.3, 0.68, 0.88, 1.18), x=".28:-12 .5:6 .68:18 .9:17 1.18:5", y=".12:-5 .28:-17 .4:2 .54:24 .62:12 .685:-24 .76:-9 .84:-20 .94:-14 1.12:-3 1.24:-6", rear=".26:0 .42:18 .56:25 .63:12 .68:0", dive=".62:0 .69:7 .76:0 .84:4 1.0:0",
           head=".28:12 .48:-14 .6:-8 .69:12 .77:-6 .86:6 1.05:0", reach=".28:-13 .5:7 .66:10 .76:-6 .9:3 1.05:0", nod=".66:0 .7:5 .8:0", front=".3:0 .4:1 .6:1 .68:0", back=".34:0 .42:1 .6:1 .67:0", squash=".27:.06 .42:-.03 .6:-.02 .67:0 .695:.11 .77:-.01 .85:.05 .96:0",
           fn_x=".32:0 .54:22 .68:36 1.0:36 1.14:0", fn_y=".32:0 .54:34 .6:32 .685:0 1.0:0 1.07:12 1.14:0", fn_g=".32:0 .5:-78 .6:-62 .685:8 1.0:8 1.07:-14 1.14:0", ff_x=".32:0 .54:12 .68:20 .94:20 1.08:0", ff_y=".32:0 .54:34 .6:30 .68:0 .94:0 1.01:10 1.08:0", ff_g=".32:0 .5:-70 .6:-56 .68:6 .94:6 1.01:-12 1.08:0",
           hn_x=".36:0 .52:-8 .67:-6 1.12:-6 1.24:0", hn_y=".67:0 1.12:0 1.18:6 1.24:0", lid=".28:.3 .6:.1 .67:.3 .7:1 .8:.5 1.0:.1 1.2:0", brow_y=".28:-2 .5:1.5 .67:-3 1.0:-1 1.2:0", hips_giro=".3:4 .5:-6 .69:6 .78:-3 .9:0")
    drill(c, (0.34, 0.9, 8.0))
    teeth(c, 0.4, 0.8)
    ring(c, 0.69, much=5.0, late=0.012, fade=0.3)
    ring(c, 0.84, much=3.0, late=0.014, glow=0.7)

    # La risonanza: si chiude nel cappuccio, la nota sale dalla coda al muso, e quando arriva in cima butta fuori tutto: la fila di cristalli
    # si piega in avanti e il corpo si apre dietro alla nota. Poi si spengono uno a uno.
    c = do("soffia", 1.15, (0.24, 0.34, 0.5, 0.95), x=".2:-12 .29:-14 .36:16 .46:10 .66:10 .86:-3 1.0:0", y=".2:-17 .29:-20 .36:2 .44:-7 .66:-5 .86:-9 1.0:0", dive=".2:8 .29:10 .35:0", rear=".3:0 .36:12 .48:7 .66:7 .82:0", head=".2:12 .29:15 .35:-13 .46:-6 .5~.66:-6:1.6:.04 .84:5 1.0:0",
           reach=".2:-16 .29:-18 .355:14 .46:9 .66:9 .84:-3 1.0:0", squash=".22:.05 .29:.06 .355:-.04 .46:0", puff=".34:0 .37:.03 .66:.015 .8:0", ff_x=".31:0 .37:14 .66:12 .8:0", ff_y=".31:0 .37:30 .6:24 .76:0", ff_g=".31:0 .37:-52 .6:-44 .76:0", fn_x=".3:0 .36:8 .66:8 .8:0", fn_g=".3:0 .355:0", hn_g=".3:0 .36:12 .6:10 .8:0",
           lid=".14:.6 .28:1 .345:0 .66:0 .78:.4 .95:0", brow_y=".28:-2 .36:2.5 .66:2 .84:-1 1.0:0", hips_giro=".29:5 .36:-5 .6:-3 .8:0")
    lean(c, ".24:-7 .3:-8 .355:15 .44:9 .64:9 .86:-2 1.0:0")
    ring(c, 0.35, 0.47, 0.6, much=2.6, late=0.006, glow=0.0)
    shine(c, ".02:0 .05:1 .5:1 .56:.5 .6:.9 .66:.9 .74:.4 .8:0", late=0.022, back=True)
    teeth(c, 0.33, 0.66)

    # Posa: un braccio solo, alto come lui. Il piccone scende, morde, e fa leva: la roccia la tira su con gli artigli.
    c = do("posa", 1.15, (0.24, 0.34, 0.5, 0.95), x=".22:-9 .345:11 .48:9 .6:-8 .74:-6 .95:0", y=".1:-4 .22:3 .345:-14 .48:-12 .6:3 .76:-4 .95:0", rear=".08:0 .22:10 .28:10 .34:0 .5:0 .6:9 .74:5 .9:0", dive=".29:0 .35:8 .48:8 .58:0", head=".22:-7 .28:-7 .345:9 .48:12 .6:-9 .76:-4 .95:0", reach=".22:-5 .345:8 .48:6 .6:-8 .8:0",
           fn_x=".1:6 .21:44 .28:42 .345:46 .48:40 .6:42 .76:26 .93:0", fn_y=".1:12 .21:78 .28:82 .345:0 .48:7 .6:30 .7:28 .9:0", fn_g=".1:-20 .21:-100 .28:-108 .345:14 .48:20 .6:-62 .72:-50 .9:0", ff_y=".1:0 .2:7 .3:7 .345:0 .52:0 .6:6 .72:4 .85:0", ff_g=".1:0 .2:14 .3:14 .345:0 .52:0 .6:12 .72:8 .85:0",
           squash=".33:0 .36:.05 .46:.02 .56:0", lid=".22:0 .345:.7 .5:.4 .6:0", brow_y=".22:1 .345:-3 .5:-3 .6:1.5 .9:0", hips_giro=".22:-4 .345:5 .5:4 .6:-4 .8:0")
    ring(c, 0.345, much=3.8, late=0.012, glow=0.7)
    ring(c, 0.6, much=3.4, late=0.02, glow=1.0, fade=0.3)

    # Chiama: pesta, un braccio e poi l'altro, sempre piu' in alto; a ogni colpo si accende un pezzo di corona in piu'. Poi tutti e due.
    c = do("chiama", 1.3, (0.28, 0.86, 1.1), x=".2:-3 .28:3 .4:-3 .48:3 .6:-4 .68:4 .86:-9 .98:10 1.2:0", y=".18:2 .28:-10 .37:-2 .48:-13 .57:-1 .68:-15 .8:-4 .88:6 .98:-22 1.05:-9 1.12:-14 1.24:0", rear=".08:0 .19:4 .28:0 .4:5 .48:0 .6:6 .68:0 .76:0 .88:24 .93:23 .98:0", dive=".28:4 .36:0 .48:5 .56:0 .68:6 .76:0 .96:0 .985:8 1.08:0",
           head=".19:-6 .28:7 .39:-7 .48:8 .6:-9 .68:9 .88:-16 .98:12 1.07:-3 1.2:0", reach=".19:3 .28:-4 .39:4 .48:-5 .6:5 .68:-6 .88:9 .985:-6 1.12:0", lid=".28:.6 .37:.1 .48:.6 .57:.1 .68:.8 .8:0 .97:.2 .99:1 1.1:.2 1.2:0", brow_y=".28:-2 .39:1 .48:-2 .6:1 .68:-3 .88:3 .985:-3 1.2:0", front=".76:0 .87:1 .92:1 .975:0", squash=".27:0 .3:.03 .4:0 .47:0 .5:.04 .6:0 .67:0 .7:.05 .8:0 .97:0 1.0:.09 1.08:0",
           fn_x=".08:0 .18:22 .28:8 .5:8 .59:30 .68:12 .76:12 .88:26 .98:22 1.12:22 1.22:0", fn_y=".08:0 .19:42 .28:0 .5:0 .6:56 .68:0 .76:0 .88:36 .93:34 .98:0 1.12:0 1.17:8 1.22:0", fn_g=".08:0 .19:-60 .28:0 .5:0 .6:-80 .68:0 .76:0 .88:-74 .93:-68 .98:6 1.12:6 1.2:0", ff_x=".28:0 .38:10 .48:4 .76:4 .88:14 .98:12 1.1:12 1.2:0", ff_y=".28:0 .39:40 .48:0 .76:0 .88:44 .93:42 .98:0 1.1:0 1.15:8 1.2:0", ff_g=".28:0 .39:-58 .48:0 .76:0 .88:-84 .93:-76 .98:4 1.1:4 1.2:0", hips_giro=".78:0 .88:-6 .98:6 1.1:0")
    for hit, some, bright in ((0.28, ROW[:4], 0.6), (0.48, ROW[:7], 0.7), (0.68, ROW, 0.85), (0.98, ROW, 1.0)):
        kept = {n: np.array(c.get("light", {}).get(n, np.zeros(len(clock(c))))) for n in ROW}
        ring(c, hit, much=2.6 + 3.0 * (bright == 1.0), late=0.01, glow=bright, fade=0.34 if bright == 1.0 else 0.18)
        for n in set(ROW) - set(some):
            c["light"][n] = kept[n]

    # Incita: si volta a guardarli, alza il braccio, e lo abbassa davanti a se': di la'. Resta a indicare, annuisce, e lo riposa.
    c = do("incita", 1.5, (0.2, 0.55), x=".2:-6 .55:-10 .67:9 1.0:8 1.3:0", y=".2:-3 .55:1 .67:-8 .8:-5 1.0:-6 1.28:-8 1.42:0", rear=".2:3 .55:11 .67:2 1.05:2 1.2:0", head=".14:9 .3:9 .55:-13 .67:1 .84:1 .92:7 1.02:-2 1.14:0", reach=".2:-7 .5:-3 .67:12 1.0:10 1.25:0", nod=".84:0 .92:4 1.02:0",
           lid=".08:1 .15:1 .26:0 .66:0 .7:.4 .84:.3 .92:.8 1.02:0", brow_y=".25:1.5 .55:2.5 .68:-3 1.0:-2 1.2:0", fn_x=".1:0 .3:18 .5:34 .56:34 .67:84 1.02:82 1.2:30 1.32:0", fn_y=".1:0 .3:34 .5:92 .56:92 .67:26 .8:30 1.02:28 1.2:12 1.32:0", fn_g=".1:0 .3:-50 .5:-128 .56:-130 .67:-48 .8:-52 1.02:-50 1.2:-20 1.32:0",
           ff_y=".3:0 .52:7 .6:7 .67:0", ff_g=".3:0 .52:14 .6:14 .67:0", hips_giro=".5:-3 .67:4 1.0:3 1.25:0")
    drill(c, (0.56, 1.02, 7.0))
    teeth(c, 0.62, 1.02)
    ring(c, 0.66, much=2.8, late=0.022, back=True, fade=0.4)
    ring(c, 1.32, much=2.2, late=0.012, glow=0.6)

    # Colpito: gli entra tutto. Il busto va indietro, la testa scatta su e sparisce nel cappuccio, il braccio lontano perde l'appoggio e il corpo ci
    # cade sopra. I cristalli si spengono di colpo; tornano uno alla volta mentre si rimette sotto il suo peso.
    c = do("colpito", 0.8, x=".05:-14 .15:-24 .3:-19 .46:-7 .6:4 .74:0", y=".05:5 .16:-17 .25:-12 .37:-21 .54:1 .68:-4", rear=".05:12 .14:8 .24:0", dive=".18:0 .36:8 .52:0", head=".045:-22 .1:-18 .2:14 .29:-7 .4:9 .55:-3 .7:0", reach=".04:8 .13:-14 .4:-13 .58:4 .72:0", nod=".2:3 .37:6 .55:0", lid=".03:1 .16:1 .24:.4 .36:1 .48:.4 .62:0", brow_y=".05:3 .2:-2 .4:-3 .62:0",
           squash=".04:-.03 .17:.06 .27:.01 .38:.05 .52:0", fn_x=".06:0 .16:-20 .42:-20 .56:0", fn_y=".06:0 .11:10 .16:0 .42:0 .49:12 .56:0", fn_g=".06:0 .11:14 .16:0 .42:0 .49:-14 .56:0", ff_x=".04:0 .1:6 .26:-14 .46:-14 .62:0", ff_y=".03:0 .1:34 .17:22 .26:0 .46:0 .54:10 .62:0", ff_g=".03:0 .1:-46 .18:-20 .26:0 .46:0 .54:-12 .62:0",
           hn_x=".08:0 .18:-10 .5:-10 .62:0", hn_y=".08:0 .13:6 .18:0 .5:0 .56:7 .62:0", hips_giro=".05:-8 .18:6 .36:5 .54:0")
    ring(c, 0.04, 0.17, 0.37, much=4.6, late=0.008, glow=0.0)
    shine(c, "0:0 .02:0 .03:1 .06:1 .08:-1 .3:-1 .31:.6 .35:-1 .42:-1 .43:.6 .52:0", late=0.022)

    # Schiva? No: si chiude. Pancia a terra, testa dentro il cappuccio, gli artigli vicini davanti alla faccia, e il dorso verso il colpo.
    c = do("schiva", 0.55, (0.13, 0.36), x=".06:-4 .13:7 .19:-2 .3:4 .36:4 .5:0", y=".05:3 .13:-25 .19:-29 .27:-24 .36:-25 .45:2 .51:0", dive=".04:0 .12:11 .19:14 .36:11 .46:0", head=".05:-4 .12:6 .36:5 .46:-3 .52:0", reach=".05:4 .12:-18 .36:-17 .47:2 .53:0", lid=".08:.4 .17:.5 .19:1 .25:.5 .36:.4 .46:0", brow_y=".1:-3 .36:-3 .48:0", squash=".12:.03 .195:.08 .26:.03 .36:.03 .46:0",
           fn_x=".03:0 .12:52 .19:44 .27:50 .36:50 .5:0", fn_y=".03:0 .12:40 .19:36 .27:40 .36:40 .43:26 .5:0", fn_g=".03:0 .12:-92 .19:-84 .27:-94 .36:-92 .5:0", ff_x=".05:0 .12:10 .37:10 .48:0", hn_x=".05:0 .13:-6 .37:-6 .48:0", hips_giro=".12:-4 .36:-3 .47:0")
    lean(c, ".12:6 .19:9 .36:6 .48:0")
    ring(c, 0.19, much=4.4, late=0.006, fade=0.2)

    # Torna indietro: si spinge via con gli artigli, atterra prima dietro e poi davanti, due tonfi.
    c = do("balza", 0.7, (0.42,), x="0:6 .1:-6 .3:-4 .5:3 .66:0", y="0:-19 .1:0 .22:13 .32:5 .4:-14 .47:-20 .55:-8 .61:-11 .69:0", rear="0:0 .1:12 .24:15 .36:12 .46:0", dive="0:6 .07:0 .44:0 .48:6 .58:0", head="0:9 .12:-10 .3:-6 .47:10 .57:-3 .67:0", reach="0:-8 .1:9 .26:3 .46:-9 .6:0", lid="0:.4 .2:.1 .44:.2 .48:1 .56:.3 .66:0", brow_y="0:-2 .2:1.5 .47:-3 .66:0", squash="0:.06 .1:-.04 .36:0 .41:.04 .48:.08 .58:0",
           front="0:0 .1:1 .36:1 .46:0", back="0:0 .06:0 .12:1 .28:1 .38:0", fn_x="0:14 .08:26 .24:22 .46:8 .66:0", fn_y="0:0 .06:0 .16:14 .34:16 .46:0", fn_g="0:0 .06:14 .18:-54 .34:-44 .46:0", ff_x="0:8 .08:14 .24:12 .46:4 .66:0", ff_y="0:0 .06:0 .16:16 .34:18 .47:0", ff_g="0:0 .06:12 .18:-50 .34:-40 .47:0", hn_x="0:-6 .2:-10 .38:-8 .62:0", hips_giro="0:4 .12:-6 .39:6 .5:0")
    ring(c, 0.4, much=2.6, late=0.01, back=True, glow=0.6, fade=0.14)
    ring(c, 0.47, much=4.0, late=0.012, fade=0.2)

    # A terra: resiste su un braccio, l'altro scivola in fuori, la montagna si siede tutta insieme e si spancia, un po' su un fianco. Una zampa
    # resta buttata in avanti, l'altra di lato, quelle dietro in fuori; la trivella batte e resta distesa. I cristalli suonano l'ultima nota e si spengono.
    c = do("cade", 1.0, (0.35,), x=".07:-10 .3:-2 .46:-4 .62:5 .74:3 1.0:3", y=f".07:4 .2:-4 .34:-17 .42:-12 .5:-15 .62:{-d + 3} .68:{-d + 8} .74:{-d} 1.0:{-d}", rear=".06:7 .16:0", dive=".2:0 .34:6 .46:4 .58:0", body_giro=".48:0 .61:8 .68:4 .75:6 1.0:6", head=".06:-18 .18:-6 .34:8 .46:-6 .56:-6 .645:11 .71:4 .78:9 1.0:9",
           reach=".06:7 .2:-6 .34:-4 .5:-6 .64:7 1.0:6", nod=".34:3 .5:0 .64:0 .7:-3 .77:1 1.0:1", lid=".05:1 .12:.4 .34:.6 .44:.2 .6:.6 .7:.9 .76:1 1.0:1", brow_y=".06:3 .3:-1 .6:-2 .75:-2.5 1.0:-2.5", squash=".57:0 .63:.18 .7:.12 .76:.16 1.0:.16",
           fn_x=".5:0 .62:7 1.0:7", fn_y=".5:0 .56:9 .62:0", fn_g=".5:0 .63:-14 1.0:-14", ff_x=".12:0 .34:16 .5:22 .63:38 1.0:38", ff_y=".04:0 .1:16 .18:0", ff_g=".04:0 .1:-24 .18:0 .36:-20 .5:-34 .63:-50 1.0:-50", hn_x=".5:0 .63:-30 1.0:-30", hn_g=".5:0 .63:20 1.0:20", hf_x=".5:0 .63:14 1.0:14", hips_giro=".5:0 .62:-4 1.0:-3")
    # Le zampe si stendono: polsi e caviglie arrivano giu' dove stavano le punte.
    for foot, low, slide in (("fn", -1.5, 0.0), ("ff", -20.0, 0.7), ("hn", -14.0, 0.0), ("hf", -16.0, 0.0)):
        c["tracks"][f"{foot}.y"] = c["tracks"][f"{foot}.y"] + curve(1.0, f".{22 if slide else 50}:0 .5:{low * slide} .63:{low} 1.0:{low}" if slide else f".5:0 .63:{low} 1.0:{low}")
    lean(c, ".56:0 .66:-12 .76:-7 1.0:-8")
    ring(c, 0.05, 0.34, much=3.0, late=0.01, glow=0.0)
    ring(c, 0.62, much=5.0, late=0.016, glow=0.0)
    shine(c, "0:0 .04:0 .05:.9 .1:.5 .16:0 .3:0 .34:.6 .42:.4 .46:0 .58:0 .6:1 .68:.8 .74:.4 .78:-1 1.0:-1", late=0.018)

    # Si rialza: prima un cristallo, poi gli altri; apre l'occhio; pianta un braccio, l'altro, e una spinta sola. La pietra ricade al suo posto.
    c = made["si_rialza"] = rise(r, made["cade"], 1.3, (0.34, 0.8), x=".4:0 .62:-5 .84:4 1.0:0", y=".5:0 .66:3 .82:9 .95:-13 1.06:-3 1.16:-6", rear=".5:0 .74:7 .9:0", dive=".9:0 .955:5 1.06:0", head=".3:0 .5:-13 .7:-6 .82:-10 .955:9 1.08:-2 1.2:0", nod=".955:4 1.1:0", reach=".34:0 .6:-9 .82:3 .955:-6 1.1:0", lid=".22:0 .3:-.8 .36:-.5 .4:-.2 .46:-.7 .7:-.25 .84:0", brow_y=".2:0 .3:2 .5:0 .955:-2 1.15:0", squash=".93:0 .97:.06 1.08:0")
    for foot, on, high, bent, ahead in (("fn", (0.32, 0.46, 0.58), 4.0, -30.0, 14.0), ("ff", (0.46, 0.58, 0.7), 22.0, -34.0, 18.0), ("hn", (0.52, 0.64, 0.76), 8.0, 8.0, -20.0), ("hf", (0.56, 0.68, 0.8), 8.0, 0.0, 9.0)):
        # Le zampe si staccano da terra una per volta, e si piantano in piedi.
        for what, middle in (("x", ahead), ("y", high), ("giro", bent)):
            last = float(np.asarray(made["cade"]["tracks"][f"{foot}.{what}"]).reshape(-1)[-1])
            c["tracks"][f"{foot}.{what}"] = keys(1.3, [(0, last), (on[0], last), (on[1], middle), (on[2], 0.0), (1.3, 0.0)])
    ring(c, 0.56, 0.7, much=1.8, late=0.012, glow=0.0)
    ring(c, 0.95, much=4.0, late=0.012, glow=0.0)
    shine(c, "0:-1 .1:-1 .11:.6 .18:.6 .19:-1 .3:-1 .31:.6 .4:.4 .44:0 .72:0 .74:1 .84:.8 .92:.4 .95:0", late=0.022, back=True)

    # Stanco: appoggiato su un braccio, la testa pende, e un cristallo solo sfarfalla. Impaurito non e' la parola: si chiude nel cappuccio, artigli a
    # mezz'aria, e aspetta; tremano solo i cristalli. Pronto: la trivella al minimo, gli artigli che raspano, la luce che gira.
    c = do("stanco", 3.8, loop=True, x=wave(1.5, 0.2, 1, -3.0), y=wave(3.0, 0.0, 2, -17.0), puff=wave(0.016, 0.0, 2), kneel=wave(1.0, 0.1, 2, 4.0), head=wave(2.6, 0.15, 2, 9.0), nod=wave(1.5, 0.2, 2, 6.0), reach=5.0, lid="0:.55 1.5:.6 1.9:1 2.5:1 2.9:.5", brow_y="0:-1 1.5:-1 1.9:-2 2.5:-2 2.9:0", fn_x=14.0, ff_x=-6.0, hn_x=-6.0, hips_giro=wave(1.2, 0.3, 2))
    ring(c, 1.2, much=1.0, late=0.2, glow=0.0)
    shine(c, "0:-1", only=set(ROW) - {"c3", "c8"})
    shine(c, "0:-1 .4:-1 .42:0 1.0:0 1.02:-1 1.1:-1 1.12:.6 1.2:-1 1.3:0 2.4:0 2.42:-1", only={"c3"})
    shine(c, "0:0 2.0:0 2.02:-1 2.5:-1 2.52:0 2.6:-1 3.2:-1 3.22:0", only={"c8"})
    c = do("teme", 1.6, loop=True, x=-5.0, y=wave(1.0, 0.0, 1, -20.0), dive=8.0, head=wave(0.8, 0.2, 2, 4.0), nod=2.0, reach=wave(1.2, 0.1, 1, -17.0), lid="0:.35 .7:.35 .78:1 .86:1 .96:.35", brow_y=-2.5, squash=0.02, fn_x=wave(1.5, 0.0, 1, 34.0), fn_y=wave(1.5, 0.3, 1, 24.0), fn_g=wave(2.0, 0.2, 1, -58.0), ff_x=8.0, hn_x=-6.0)
    hum(c, 1.5, 14, 0.13)
    c["light"] = {name: cycle(1.6, lambda p, k=k: 0.5 * float((7 * p + 0.37 * k) % 1.0 < 0.3) - 0.8 * float((3 * p + 0.61 * k) % 1.0 > 0.75)) for k, name in enumerate(ROW)}
    rake = lambda p, k: (p * 2 - k) % 1.0
    c = do("pronto", 2.0, loop=True, x=wave(1.5, 0.1, 2, -6.0), y=wave(1.5, 0.0, 2, -13.0), dive=wave(0.8, 0.1, 2, 5.0), head=wave(1.0, 0.25, 2, -3.0), nod=3.0, reach=wave(1.6, 0.2, 2, 3.0), lid=0.2, brow_y=-2.4, hn_x=-7.0, hf_x=5.0, ff_x=6.0,
           fn_x=lambda p: 14.0 + 11.0 * np.cos(TAU * rake(p, 0.0)), fn_y=lambda p: 11.0 * max(np.sin(TAU * (rake(p, 0.0) - 0.5)), 0.0), fn_g=lambda p: -18.0 * max(np.sin(TAU * (rake(p, 0.0) - 0.45)), 0.0))
    drill(c, (0.0, 2.0, 4.0))
    hum(c, 1.2, 14)
    c["light"] = {name: cycle(2.0, lambda p, k=k: 0.6 * float((2 * p + 0.08 * k) % 1.0 < 0.3)) for k, name in enumerate(ROW)}

    # Contento: si tira su, artigli al cielo, e la corona squilla tutta; un tonfo solo.
    c = do("esulta", JOY, x=".09:-3 .24:-6 .52:3", y=".09:-13 .22:6 .34:4 .44:-3 .52:-18 .6:-5", rear=".08:0 .22:19 .34:18 .5:0", dive=".5:0 .54:5 .62:0", head=".09:9 .22:-15 .3:-9 .37:-14 .53:9 .62:0", reach=".09:-9 .22:10 .36:9 .53:-6 .64:0", lid=".09:.5 .2:0 .5:0 .54:1 .63:0", brow_y=".09:-2 .22:3 .4:3 .54:-2", front=".1:0 .2:1 .38:1 .5:0", squash=".08:.05 .22:-.03 .48:0 .54:.07 .64:0",
           fn_x=".08:0 .22:40 .36:44 .52:12 .64:0", fn_y=".08:0 .22:42 .29:36 .36:41 .52:0", fn_g=".08:0 .22:-84 .29:-72 .36:-82 .52:0", ff_x=".08:0 .22:14 .36:12 .5:0", ff_y=".08:0 .22:50 .29:42 .36:48 .5:0", ff_g=".08:0 .22:-98 .29:-86 .36:-96 .5:0", hips_giro=".22:-5 .36:-4 .53:4")
    ring(c, 0.2, much=3.0, late=0.01, back=True, fade=0.4)
    # Ha vinto: pianta gli artigli e gira la trivella verso il cielo, tutta accesa; poi due tonfi, il secondo e' il punto.
    c = do("trionfa", TRIUMPH, x=".08:-3 .3:-8 .5:-6 .66:4 .86:-6 .97:8", y=".08:-11 .28:3 .5:2 .57:4 .645:-17 .73:-4 .86:9 .97:-24 1.05:-8", rear=".08:0 .28:13 .54:14 .63:0 .72:0 .86:20 .91:19 .965:0", dive=".62:0 .66:5 .73:0 .95:0 .985:8 1.06:0", head=".08:8 .28:-22 .5:-24 .56:-20 .645:8 .73:-4 .87:-14 .98:12 1.06:0", reach=".08:-10 .28:12 .54:13 .65:-6 .86:9 .98:-7 1.08:0",
           lid=".1:.6 .24:0 .6:0 .65:.8 .74:0 .95:0 .98:1 1.08:0", brow_y=".08:-2 .28:3 .54:3 .65:-2 .86:3 .98:-3", front=".56:0 .7:0 .85:1 .91:1 .965:0", squash=".08:.04 .28:-.03 .6:0 .66:.06 .74:0 .95:0 .985:.1 1.07:0", fn_x=".08:0 .2:-4 .54:-4 .64:0 .72:0 .86:28 .97:24", fn_y=".08:0 .3:6 .5:6 .62:0 .72:0 .86:38 .91:36 .97:0", fn_g=".08:0 .3:10 .5:10 .62:0 .72:0 .86:-78 .91:-70 .97:0",
           ff_x=".1:0 .24:8 .52:8 .64:0 .72:0 .86:12 .97:10", ff_y=".1:0 .24:30 .38:26 .52:30 .64:0 .72:0 .86:42 .91:40 .97:0", ff_g=".1:0 .24:-70 .38:-58 .52:-68 .64:0 .72:0 .86:-88 .91:-80 .97:0", hips_giro=".28:-6 .54:-6 .65:4 .86:-6 .98:5")
    drill(c, (0.18, 0.62, 9.0))
    ring(c, 0.2, 0.34, 0.48, much=1.8, late=0.012, back=True, fade=0.3)
    kept = {n: np.array(c["light"][n]) for n in ROW}
    ring(c, 0.65, much=3.0, late=0.01, glow=0.7, fade=0.16)
    ring(c, 0.97, much=5.0, late=0.004, glow=1.0, fade=0.3)
    for n in ROW:
        c["light"][n] = np.maximum(kept[n], c["light"][n])
        c["light"][n][-1] = 0.0
    # L'ha puntato: un colpo secco e la testa e' dentro; la corona trema; poi lo sguardo torna fuori, piu' stretto di prima.
    c = do("sussulta", FLINCH, x=".07:-7 .3:-6 .52:0", y=".07:-14 .13:-11 .3:-12 .52:0", dive=".07:6 .3:5 .5:0", head=".06:-6 .12:7 .3:5 .5:0", reach=".07:-16 .3:-13 .5:0", lid=".05:1 .18:1 .26:.4 .46:.2 .58:0", brow_y=".07:-3 .3:-3 .56:0", fn_x=".05:0 .1:8 .4:8 .52:0", fn_y=".05:0 .075:6 .1:0 .4:0 .46:6 .52:0", hips_giro=".07:4 .3:3 .5:0")
    ring(c, 0.05, much=3.8, late=0.012, glow=0.6, fade=0.18)

    made["scava"] = swim()
    return lights(made)
