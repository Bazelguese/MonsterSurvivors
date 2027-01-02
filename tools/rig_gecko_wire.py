"""Geco elettrostatico, stadio 3: il conduttore. E' lui il filo: la carica nasce nel ricciolo, corre lungo la coda e la cresta, tratto per
tratto, e arriva alle mani; solo allora colpisce. Fermo, scatto, fermo. Cammina coi palmi a terra; colpendo pianta un palmo davanti e da sopra
cala la coda, e fra i due si chiude il giro. Quando cade la luce si spegne dalle mani alla coda, e la coda si srotola per ultima."""

import numpy as np

from rig_core import ellipse, patches
from rig_float import stride
from rig_four import TAU, gently
from rig_gecko import between, even, flicker, lightning, pulse, zigzag
from rig_moves import wave
from rig_spines import spun, stood
from rig_wasp import grown, hide, level, pin

VOLT = ((0, 84, 128), (0, 186, 206), (120, 246, 246), (255, 255, 255))


# --- Le parti dipinte ---

def loose_ends(src):
    """I puntini staccati attorno alle mani non sono suoi."""
    for patch in patches(src[..., 3] > 0.05)[1:]:
        if patch.sum() < 400:
            src[patch, 3] = 0.0


def eyelids(near, far, skin, shade):
    near.fill(ellipse(57, 111, 11.4, 7.0), skin).fill([(45.6, 112), (68.4, 110), (66, 115), (60, 118), (52, 118), (47, 115.6)], shade)
    near.stroke([(46, 113), (57, 113.4), (68, 110.6)], 1.8)
    far.fill(ellipse(29.6, 109, 4.0, 5.2), skin).fill([(26, 110), (33.4, 110), (32, 113), (29, 114.4), (27, 113)], shade)
    far.stroke([(26, 110.6), (30, 111), (33.6, 110)], 1.6)


def aura(part, line, half, seed):
    """L'alone di un tratto acceso: esce da dietro il corpo a punte storte, da una parte e dall'altra."""
    dice = np.random.RandomState(seed)
    p = np.array(line, float)
    way = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    count = max(int(way[-1] / 7), 4)
    s = np.linspace(0, way[-1], count * 2 + 1)
    spots = np.stack([np.interp(s, way, p[:, k]) for k in (0, 1)], -1)
    turn = np.gradient(spots, axis=0)
    turn /= np.maximum(np.hypot(*turn.T), 1e-6)[:, None]
    side = np.stack([-turn[:, 1], turn[:, 0]], -1)
    tall = np.where(np.arange(len(s)) % 2 == 1, dice.uniform(13, 23, len(s)), dice.uniform(3, 5, len(s)))
    low = np.where(np.arange(len(s)) % 2 == 1, dice.uniform(11, 20, len(s)), dice.uniform(3, 5, len(s)))
    ends = np.clip(np.minimum(np.arange(len(s)), np.arange(len(s))[::-1]) / 1.5, 0, 1)
    slant = turn * np.where(np.arange(len(s)) % 2 == 1, 4.0, 0.0)[:, None]
    for tone, less in ((VOLT[0], 0.0), (VOLT[1], 1.6), (VOLT[2], 4.6), (VOLT[3], 7.0)):
        up = spots + slant + side * (np.maximum(half + tall - less, 1.0) * ends)[:, None]
        down = spots + slant - side * (np.maximum(half + low - less, 1.0) * ends)[:, None]
        part.fill([tuple(v) for v in np.vstack([up, down[::-1]])], tone)
    return part


def blade(part):
    """La lama di fulmine: esce da terra davanti ai palmi, dritta, coi gomiti vivi, a punta sopra e sotto."""
    line = [(136, 134), (104, 92), (134, 84), (96, 34), (124, 26), (92, -26)]
    return lightning(part, line, 40.0, VOLT, 3.4, [([(118, 104), (92, 112), (88, 100), (62, 116)], 13.0), ([(126, 100), (148, 108), (150, 98), (170, 116)], 11.0)], belly=0.36)


def strike(part):
    """La saetta che cade dal cielo sul ricciolo: lunga, sottile, con due rami."""
    line = [(128, 128), (140, 88), (120, 80), (138, 28), (116, 18), (130, -26)]
    return lightning(part, line, 24.0, VOLT, 3.4, [([(128, 54), (156, 40), (158, 50), (182, 30)], 10.0), ([(126, 84), (100, 74), (100, 84), (80, 72)], 9.0)], belly=0.6)


def loop(part):
    """Il giro che si chiude fra il palmo e la punta della coda."""
    return lightning(part, zigzag((58, 128), (198, 128), 7, 13, 8), 22.0, VOLT, 3.4, [([(110, 120), (100, 96), (110, 98), (98, 78)], 9.0), ([(150, 134), (162, 156), (150, 156), (160, 174)], 9.0)], belly=0.5)


def crawl(part):
    """La corrente che striscia per terra davanti al palmo."""
    return lightning(part, [(136, 122), (104, 112), (98, 126), (66, 108), (56, 126), (30, 114), (18, 126), (-14, 120)], 20.0, VOLT, 3.4, [([(66, 110), (58, 90), (50, 96), (40, 74)], 9.0), ([(100, 114), (96, 94), (88, 98), (82, 82)], 8.0)], belly=0.3)


def lamp(part):
    """Il palmo quando la carica ci arriva: un tondo di luce coi raggi corti."""
    from rig_gecko import spiky
    for tone, long, short in ((VOLT[0], 23, 15.5), (VOLT[1], 20, 13.6), (VOLT[2], 14, 10.6)):
        part.fill(spiky((128, 128), long, short, 8, 5), tone)
    part.fill(ellipse(128, 128, 7.4, 7.4), VOLT[3])
    return part


lampf = lamp


def shiver(much, times, late=0.0):
    return lambda p: much * np.sin(TAU * (times * p + late))


def crested(how, share=(1.0, 0.8, 0.9, 0.7)):
    """I ciuffi della cresta che si drizzano o si abbassano."""
    from rig_gecko import scale
    out = {}
    for k, much in enumerate(share):
        out.update(even(f"crest{k + 1}", scale(how, much)))
    return out


def hold_on(start, ground, stride_, high, x=0.0, y=0.0):
    """Una mano che cammina: ferma a terra per una parte del giro (il corpo le passa sopra), poi si stacca e va avanti."""
    def fore(p):
        u = (np.asarray(p, float) - start) % 1.0
        air = np.clip((u - ground) / (1 - ground), 0, 1)
        return x + stride_ * np.where(u < ground, 0.5 - u / ground, -0.5 + air * air * (3 - 2 * air))

    def up(p):
        u = (np.asarray(p, float) - start) % 1.0
        return y + high * np.sin(np.pi * np.clip((u - ground) / (1 - ground), 0, 1)) ** 0.8
    return fore, up


def discs(how):
    from rig_gecko import scale
    return {"disc_lungo": how, "disc_largo": scale(how), "discf_lungo": how, "discf_largo": scale(how)}


def sides():
    """Le braccia, una per lato (vedi SideArm): i palmi guardano sempre chi guarda, quindi la mano vicina non va mai oltre la spalla. A terra la
    vicina sta sotto al petto e la lontana davanti; e' la lontana che colpisce e che posa."""
    q = shiver
    walk = lambda start, ground, much, high, x, y: dict(zip(("x", "y"), hold_on(start, ground, much, high, x, y)), hold=1.0)
    on = lambda who, how: {f"{who}_{k}": v for k, v in how.items()}
    peel = lambda start: lambda p: np.interp((np.asarray(p, float) - start) % 1.0, [0, 0.6, 0.76, 0.92, 1.0], [-0.1, -0.1, 0.8, 0.1, -0.1])
    down = {"near_hold": 1.0, "near_x": 30.0, "near_y": -15.0, "far_hold": 1.0, "far_x": 2.0, "far_y": -22.0}
    press = lambda who, start, each, up, back: {f"{who}{k}": f"0:0 {start + each * n:.2f}:0 {start + 0.06 + each * n:.2f}:{up} {start + back + each * n:.2f}:0 4.2:0" for n, k in enumerate((5, 4, 3, 2, 1) if who == "n" else (1, 2, 3, 4, 5))}
    return {
        "fermo": dict(near_open=wave(1.0, 0.3, 2), near_fore=wave(1.6, 0.4, 2), near_apart=press("n", 0.5, 0.09, 0.7, 0.3), far_open=wave(1.0, 0.6, 2), far_fore=wave(1.6, 0.7, 2), far_apart=press("f", 2.9, 0.09, 0.7, 0.3)),
        "cammina": dict(on("near", walk(0.55, 0.7, 40.0, 12.0, 26.0, -15.0)) | on("far", walk(0.05, 0.7, 40.0, 12.0, 0.0, -22.0)), near_fist=peel(0.55), far_fist=peel(0.05)),
        "incede": dict(on("near", walk(0.56, 0.58, 56.0, 17.0, 26.0, -15.0)) | on("far", walk(0.06, 0.58, 56.0, 17.0, 2.0, -22.0)), near_fist=peel(0.56), far_fist=peel(0.06)),
        "corre": dict(on("near", walk(0.5, 0.32, 46.0, 14.0, 26.0, -15.0)) | on("far", walk(0.0, 0.32, 46.0, 14.0, 4.0, -22.0)), near_fist=0.0, far_fist=0.0),
        "galoppa": dict(on("near", walk(0.42, 0.16, 48.0, 18.0, 26.0, -15.0)) | on("far", walk(0.36, 0.16, 48.0, 18.0, 6.0, -22.0)), near_fist=0.1, far_fist=0.1),
        "morde": dict(far_open=".1:4 .3:-12 .37:-16 .46:42 .68:42 .94:0", far_fore=".1:16 .3:48 .37:54 .46:-2 .68:-2 .95:0", far_long=".38:0 .46:.12 .68:.1 .84:0", far_fist=".1:-.2 .3:.5 .37:.6 .45:-.4 .68:-.2 .76:.4 .92:0",
                      near_open=".1:4 .3:14 .37:16 .46:-22 .68:-22 .94:0", near_fore=".1:6 .3:26 .37:28 .46:-24 .68:-24 .95:0", near_fist=".3:.3 .46:-.2 .7:0"),
        "piomba": dict(near_open=".28:-6 .43:42 .56:36 .68:-24 .96:-24 1.18:0", near_fore=".28:-10 .44:78 .56:56 .68:-26 .96:-26 1.19:0", near_fist=".28:.5 .42:-.4 .68:-.4 .94:-.1 1.04:.3 1.18:0",
                       far_open=".28:-6 .43:58 .56:50 .68:26 .96:26 1.18:0", far_fore=".28:-14 .44:58 .56:24 .68:-20 .96:-20 1.19:0", far_fist=".28:.5 .42:-.4 .68:-.4 .94:-.1 1.04:.3 1.18:0"),
        "soffia": dict(near_open=".12:16 .24:34 .34:-24 .64:-24 .92:0", near_fore=".12:36 .24:70 .34:-26 .64:-26 .93:0", near_fist=".12:.3 .24:.5 .33:-.4 .64:-.3 .74:.3 .9:0",
                       far_open=".12:24 .24:50 .34:28 .64:28 .92:0", far_fore=".12:26 .24:54 .34:-18 .64:-18 .93:0", far_fist=".12:.3 .24:.5 .33:-.4 .64:-.3 .74:.3 .9:0"),
        "posa": dict(far_open=".14:16 .3:30 .68:30 .94:0", far_fore=".14:26 .3:-12 .68:-12 .95:0", far_fist=".12:.2 .3:-.3 .7:-.3 .78:.4 .92:0", far_apart={f"f{k}": f".32:0 {0.34 + 0.05 * n:.2f}:.5 {0.42 + 0.05 * n:.2f}:0 1.15:0" for n, k in enumerate((1, 2, 3, 4, 5))},
                     near_open=".3:-14 .68:-14 .94:0", near_fore=".3:-18 .68:-18 .95:0"),
        "chiama": dict(near_open=[".24:-10 .38:42 .86:42 1.12:0", ".5~.86:0:1.4:.03"], near_fore=[".24:-16 .39:66 .86:66 1.13:0", ".5~.86:0:2:.03"], near_fist=".24:.8 .36:-.35 .86:-.35 1.04:0",
                       far_open=[".24:-8 .38:58 .86:58 1.12:0", ".5~.86:0:-1.4:.03"], far_fore=[".24:-20 .39:46 .86:46 1.13:0", ".5~.86:0:-2:.03"], far_fist=".24:.8 .36:-.35 .86:-.35 1.04:0"),
        "incita": dict(near_open=".12:8 .2:-6 .4:8 .56:-8 .74:26 1.0:24 1.26:0", near_fore=".12:14 .2:-10 .4:14 .56:-12 .75:46 1.0:42 1.27:0", near_fist=".12:.2 .2:.7 .4:.3 .56:.8 .7:-.35 1.0:-.3 1.2:0",
                       far_open=".12:8 .2:-6 .4:8 .56:-8 .74:32 1.0:30 1.26:0", far_fore=".12:12 .2:-14 .4:12 .56:-16 .75:34 1.0:30 1.27:0", far_fist=".12:.2 .2:.7 .4:.3 .56:.8 .7:-.35 1.0:-.3 1.2:0"),
        "colpito": dict(near_open="^.06:14 .18:-20 .62:-22 .92:0", near_fore="^.06:24 .19:-22 .62:-24 .93:0", near_fist="^.05:-.4 .16:-.3 .4:.2 .62:.4 .8:0", far_open="^.06:18 .18:26 .62:18 .92:0", far_fore="^.06:22 .19:-14 .62:-18 .93:0", far_fist="^.05:-.4 .16:-.3 .4:.2 .62:.4 .8:0"),
        "schiva": dict(near_open=".12:18 .34:18 .5:0", near_fore=".12:26 .34:26 .51:0", near_fist=".12:-.4 .34:-.3 .5:0", far_open=".12:38 .34:38 .5:0", far_fore=".12:12 .34:12 .51:0", far_fist=".12:-.4 .34:-.3 .5:0"),
        "balza": dict(near_open="0:28 .2:24 .42:-20 .52:-18 .68:0", near_fore="0:48 .2:40 .42:-22 .52:-20 .69:0", near_fist="0:-.3 .42:-.3 .56:.3 .68:0", far_open="0:38 .2:34 .42:22 .52:18 .68:0", far_fore="0:30 .2:26 .42:-16 .52:-14 .69:0", far_fist="0:-.3 .42:-.3 .56:.3 .68:0"),
        "cade": dict(near_open=".08:4 .22:-20 .36:-20 .54:24 1.0:22", near_fore=".08:6 .22:-22 .36:-22 .55:50 1.0:48", near_fist=".2:-.1 .44:.2 .7:.36 1.0:.36", far_open=".08:4 .22:22 .36:24 .54:44 1.0:42", far_fore=".08:6 .22:-16 .36:-14 .55:14 1.0:14", far_fist=".22:-.1 .5:.2 .7:.36 1.0:.36"),
        "si_rialza": dict(near_fist="1.1:0 1.2:-.35 1.34:0", far_fist="1.14:0 1.24:-.35 1.38:0"),
        "stanco": dict(down, near_fist=0.2, far_fist=0.2),
        "teme": dict(near_open=[q(0.4, 24, 0.1), -12.0], near_fore=[q(0.7, 24, 0.7), 62.0], near_fist=0.8, far_open=[q(0.4, 24, 0.4), -6.0], far_fore=[q(0.7, 24, 0.9), 62.0], far_fist=0.8),
        "pronto": dict(down, near_apart={f"n{k}": f"0:0 {0.3 + 0.06 * n:.2f}:0 {0.36 + 0.06 * n:.2f}:.3 {0.46 + 0.06 * n:.2f}:0 1.2:0" for n, k in enumerate((5, 4, 3, 2, 1))}),
        "esulta": dict(near_open=".1:-6 .24:18 .36:10 .58:0", near_fore=".1:-8 .25:32 .37:16 .59:0", near_fist=".1:.4 .22:-.35 .4:0", far_open=".1:-6 .24:26 .36:14 .58:0", far_fore=".1:-10 .25:24 .37:12 .59:0", far_fist=".1:.4 .22:-.35 .4:0"),
        "trionfa": dict(near_open=".1:-4 .42:-12 .57:46 .88:44 1.08:0", near_fore=".1:-6 .42:-18 .58:84 .88:82 1.09:0", near_fist=".1:.3 .42:.8 .56:-.4 .88:-.35 1.04:0", far_open=".1:-4 .42:-10 .57:62 .88:60 1.08:0", far_fore=".1:-6 .42:-22 .58:62 .88:60 1.09:0", far_fist=".1:.3 .42:.8 .56:-.4 .88:-.35 1.04:0"),
        "sussulta": dict(near_open="^.08:12 .22:-4 .5:0", near_fore="^.09:26 .23:-6 .51:0", near_fist="^.06:-.4 .24:.1 .46:0", far_open="^.08:16 .22:-4 .5:0", far_fore="^.09:22 .23:-6 .51:0", far_fist="^.06:-.4 .24:.1 .46:0"),
    }


def clips(r, sizes, run):
    do, q = r.do, shiver
    # Fermo: immobile come i gechi, respira appena; ogni tanto le dita si aprono una dopo l'altra e la testa scatta a guardare altrove.
    do("fermo", 4.2, loop=True, y=wave(1.0, 0.0, 2), rear=wave(0.7, 0.2, 2), chest=wave(1.0, 0.3, 2), squash=wave(0.01, 0.1, 2), head=[wave(0.6, 0.4, 2), "0:0 1.5:0 1.58:-7 2.7:-7 2.78:0 4.2:0"], jaw=wave(1.4, 0.3, 2),
       swing=wave(2.0, 0.1, 1), coil=wave(0.06, 0.3, 1, 1.0), tip=wave(5.0, 0.2, 2), pupil_x="0:0 1.44:0 1.5:2.4 2.6:2.4 2.66:-1 3.6:-1 3.66:0 4.2:0", lid_near="0:0 3.7:0 3.76:1 3.84:1 3.92:0 4.2:0", lid_far="0:0 3.7:0 3.76:1 3.84:1 3.92:0 4.2:0")
    # Cammina: a quattro zampe, basso, la schiena che serpeggia; ogni palmo si appiccica, e per staccarsi arrotola le dita.
    r.gait("cammina", 1.0, (0.3, 0.8), 0.7, 40.0, 12.0, curl=12.0, late=0.7, y=wave(2.0, 0.1, 2, -16.0), x=wave(2.0, 0.0, 2, -2.0), roll=wave(1.4, 0.0, 2, 22.0), chest=wave(4.0, 0.05, 1, 2.0), head=wave(-4.0, 0.1, 1, -22.0), swing=wave(9.0, 0.2, 1, 4.0), coil=wave(0.05, 0.1, 1, 1.0), tip=wave(10.0, 0.4, 1))
    # Da élite: avanza rasoterra, lungo e deciso, la testa che passa da una parte all'altra; la coda sta alta e arcuata sopra la schiena, tesa come un filo carico, e non sferza mai.
    r.gait("incede", 0.6, (0.06, 0.56), 0.58, 56.0, 18.0, curl=20.0, late=0.75, y=wave(2.6, 0.1, 2, -19.0), x=wave(2.0, 0.0, 2, -2.0), roll=wave(2.0, 0.0, 2, 24.0), chest=wave(6.0, 0.05, 1, 1.0), head=wave(-6.0, 0.1, 1, -24.0), squash=wave(0.02, 0.2, 2), root=-20.0, arch=wave(0.03, 0.2, 1, 0.72), swing=wave(6.0, 0.2, 1, -10.0), coil=wave(0.06, 0.1, 2, 0.86), tip=wave(12.0, 0.4, 1))
    # Corre: la corsa bassa dei gechi, tutta di fianchi: la coda sferza da una parte e dall'altra per tenerlo dritto.
    r.gait("corre", 0.38, (0.06, 0.56), 0.42, 61.0, 24.0, curl=34.0, late=0.8, y=wave(3.0, 0.1, 2, -20.0), roll=wave(3.0, 0.0, 2, 26.0), chest=wave(8.0, 0.05, 1, 0.0), head=wave(-7.0, 0.1, 1, -26.0), squash=wave(0.03, 0.2, 2), root=-30.0, arch=0.6, swing=wave(20.0, 0.2, 1, -14.0), coil=wave(0.08, 0.1, 1, 0.8), tip=wave(24.0, 0.4, 1))
    # Galoppa: a balzi: le due mani insieme afferrano la terra davanti e la tirano sotto, poi spingono le zampe; la coda batte come una frusta.
    r.gait("galoppa", 0.31, (0.0, 0.07), 0.29, 88.0, 26.0, curl=50.0, late=0.85, y=wave(8.0, 0.55, 1, -2.0), x=wave(6.0, 0.2, 1, 4.0), roll=wave(11.0, 0.32, 1, 24.0), chest=wave(9.0, 0.45, 1, 0.0), head=wave(-9.0, 0.35, 1, -26.0), squash=wave(0.06, 0.1, 1), root=-24.0, arch=0.55, swing=wave(16.0, 0.5, 1, -10.0), coil=wave(0.14, 0.3, 1, 0.7), tip=wave(22.0, 0.6, 1))
    for title, much in (("cammina", 22.0), ("incede", 27.0), ("corre", 30.0), ("galoppa", 21.0)):      # il piede lontano appoggia piu' avanti: il ginocchio resta su
        r.made[title]["tracks"]["hf.x"] = r.made[title]["tracks"]["hf.x"] + much
    # Colpisce: la luce corre dal ricciolo alla mano; poi pianta il palmo davanti e la coda cala da sopra come quella di uno scorpione: il giro si chiude.
    do("morde", 1.15, (0.34, 0.46, 0.74, 1.04, 0.10, 0.22), x=".1:-8 .3:-16 .37:-17 .46:16 .66:16 .88:0", y=".1:-4 .3:-9 .37:-10 .46:-24 .66:-23 .88:0", rear=".1:4 .3:9 .37:10 .45:0", roll=".37:0 .46:24 .66:23 .88:0", chest=".3:-6 .37:-6 .46:8 .66:7 .88:0", hf_x=".38:0 .46:34 .7:34 .86:0", hf_y=".38:0 .42:8 .46:0 .7:0 .78:8 .86:0", head=".1:6 .3:10 .37:10 .46:-34 .66:-32 .9:0", jaw=".34:0 .45:24 .62:20 .8:0", squash=".37:.03 .46:-.04 .54:.02 .64:0",
       root=".3:14 .37:14 .46:44 .66:42 .9:0", swing=".1:-8 .3:-40 .37:-44 .46:6 .67:4 .86:-8 1.02:0", arch=".3:.86 .37:.84 .47:.5 .66:.5 .9:1", coil=".1:1.1 .3:1.25 .37:1.25 .46:.9 .67:.9 .88:1.05 1.0:1", tip=".37:0 .47:10 .64:10 .84:0", lag=0.008, **discs(".26:0 .33:.4 .46:.5 .62:.4 .84:0"), **crested(".1:0 .3:.3 .46:.4 .62:.3 .84:0"))
    # Piomba: si schiaccia, la luce gli corre addosso, salta in un arco basso e batte a terra tutti e due i palmi: la corrente striscia avanti.
    do("piomba", 1.4, (0.3, 0.68, 0.88, 1.18), y=".12:-14 .28:-20 .44:56 .54:52 .68:-26 .78:-22 .94:-24 1.16:0", x=".12:-6 .28:-12 .44:12 .54:26 .68:40 .94:36 1.16:0", rear=".28:-3 .4:24 .5:14 .6:0", roll=".5:0 .6:22 .68:30 .94:28 1.16:0", chest=".28:9 .42:-10 .56:-4 .68:8 .94:6 1.14:0", head=".28:-8 .42:-6 .56:-16 .68:-32 .94:-30 1.16:0", jaw=".36:0 .56:10 .67:26 .82:16 .96:0", squash=".28:.08 .42:-.06 .58:-.04 .69:.1 .8:0",
       back=".3:0 .34:1 .62:1 .67:0", hn_x=".34:0 .46:-26 .56:-20 .67:20 1.0:20 1.14:0", hn_y=".34:0 .46:10 .56:22 .67:0 1.0:0 1.07:10 1.14:0", hn_g=".34:0 .44:60 .56:20 .67:0", hf_x=".34:0 .46:-22 .56:-14 .67:44 1.02:44 1.16:0", hf_y=".34:0 .46:12 .56:24 .67:0 1.02:0 1.09:10 1.16:0", hf_g=".34:0 .44:60 .56:20 .67:0",
       swing=".28:-16 .44:26 .56:16 .7:-26 .84:12 1.1:0", arch=".28:1.05 .44:.6 .56:.7 .7:.9 1.0:1", coil=".28:1.2 .44:.6 .56:.8 .7:1.15 1.0:1", tip=".44:-16 .72:26 1.0:0", **discs(".34:0 .44:.4 .68:.6 .86:.2 1.0:0"), **crested(".12:0 .28:.35 .68:.45 .9:.2 1.1:0"))
    # Soffia: i palmi battono a terra insieme, tutto il corpo ci cade sopra; la corrente passa sotto e la lama esce dritta, davanti.
    do("soffia", 1.15, (0.24, 0.34, 0.5, 0.95), y=".12:6 .24:10 .34:-30 .5:-28 .62:-24 .86:0", x=".12:-8 .24:-16 .34:2 .62:0 .86:0", rear=".12:10 .24:20 .33:0", roll=".25:0 .34:24 .62:22 .86:0", chest=".12:-6 .24:-12 .34:12 .62:10 .86:0", head=".12:6 .24:16 .34:-24 .5:-30 .62:-28 .88:0", hf_x=".25:0 .34:34 .66:34 .82:0", hf_y=".25:0 .3:8 .34:0 .66:0 .74:8 .82:0", jaw=".22:0 .34:8 .42:26 .58:20 .76:0", squash=".24:-.04 .345:.09 .44:.02 .56:0",
       swing=".12:-10 .24:-24 .35:18 .5:6 .7:-4 .9:0", arch=".24:.85 .35:1.08 .7:1", coil=".12:1.15 .24:1.3 .36:.7 .6:.9 .86:1", tip=".24:-20 .36:30 .6:0", **discs(".12:0 .24:.4 .34:.7 .5:.3 .7:0"), **crested(".1:0 .24:.4 .35:.5 .6:.2 .84:0"))
    # Posa: un palmo solo, piano: lo appoggia, ci preme le dita una alla volta, e la corrente resta li' a strisciare.
    do("posa", 1.15, (0.24, 0.34, 0.5, 0.95), y=".12:-4 .3:-24 .62:-24 .86:0", x=".12:-3 .3:14 .62:14 .86:0", roll=".3:20 .62:20 .86:0", chest=".3:6 .62:6 .86:0", head=".12:4 .3:-2 .5:-4 .56:-14 .7:-14 .9:0", hf_x=".16:0 .28:24 .66:24 .82:0", hf_y=".16:0 .22:7 .28:0 .66:0 .74:7 .82:0", swing=".3:-14 .62:-10 .88:0", coil=".3:1.12 .5:.9 .86:1", tip=[".3:14 .6:14 .86:0"], pupil_x=".2:0 .3:1.6 .66:1.6 .74:0", discf_lungo=".26:0 .34:.6 .62:.4 .8:0", discf_largo=".26:0 .34:.84 .62:.56 .8:0", **crested(".2:0 .34:.25 .6:.2 .84:0"))
    # Chiama: si alza sulle zampe a braccia aperte, la coda si tende dritta come un parafulmine: la saetta le cade in cima e gli corre giu' fino alle mani.
    do("chiama", 1.3, (0.28, 0.86, 1.1), y=[".14:-12 .24:-14 .33:10 .86:8 1.02:-4 1.16:0", ".5~.86:0:1.2:.03"], x=".24:-2 .33:-10 .86:-10 1.1:0", rear=".24:-4 .34:22 .86:20 1.08:0", chest=".24:8 .34:-12 .86:-12 1.08:0", head=".24:14 .34:-10 .5:-22 .86:-20 1.08:0", jaw=".4:0 .5:28 .84:26 .98:0", squash=".24:.06 .34:-.05 .86:-.03 1.04:0",
       root=".24:0 .42:52 .86:50 1.1:0", swing=".24:16 .36:0 .86:0 1.1:0", arch=".24:1.05 .42:.6 .86:.62 1.1:1", coil=".24:1.2 .42:.8 .86:.8 1.02:1.1 1.16:1", tip=[".24:0 .36:0", ".5~.86:0:5:.04"], hf_x=".25:0 .34:16 .92:16 1.04:0", hf_y=".25:0 .3:8 .34:0 .92:0 .98:8 1.04:0", **discs(".5:0 .62:.7 .84:.6 1.0:0"), **crested(".3:0 .5:.6 .84:.5 1.04:0"))
    # Incita: batte la coda a terra una volta, due, e a ogni colpo la cresta si accende: il ritmo lo da' lui.
    do("incita", 1.5, (0.2, 0.55), y=".12:4 .2:-8 .34:4 .5:4 .55:-9 .7:2 .9:3 1.2:0", rear=".12:8 .2:-2 .4:9 .5:9 .56:-2 .72:8 1.0:7 1.24:0", chest=".12:-6 .2:6 .4:-7 .56:7 .72:-8 1.0:-8 1.24:0", head=".12:-4 .2:9 .4:-6 .56:9 .72:-16 1.0:-15 1.26:0", jaw=".62:0 .72:22 .98:18 1.12:0",
       root=".12:-6 .2:-66 .3:-60 .42:-10 .5:-8 .56:-70 .66:-62 .84:-8 1.0:0", swing=".12:20 .2:0 .4:20 .5:20 .56:0 .84:8 1.0:0", arch=".12:.9 .2:.5 .3:.55 .42:.92 .5:.92 .56:.46 .66:.55 .9:1", coil=".12:1.1 .2:.7 .4:1.1 .5:1.1 .56:.7 .9:1.05 1.1:1", limp=".12:0 .2:.5 .3:.4 .4:0 .5:0 .56:.5 .66:.4 .8:0",
       **crested(".18:0 .24:.5 .42:.05 .55:.05 .6:.7 .9:.4 1.2:0"))
    # Colpito: non arretra: si schiaccia di lato con le mani a terra, i palmi che stridono all'indietro, e la carica gli scappa dalla cresta.
    do("colpito", 1.1, x="^.05:-20 .2:-40 .44:-44 .62:-38 .92:0", y="^.05:-6 .16:-26 .44:-26 .64:-16 .92:0", rear="^.05:16 .16:4 .3:0", roll="^.05:0 .18:22 .44:24 .66:14 .92:0", chest="^.05:12 .18:14 .44:8 .7:0", head="^.05:-34 .14:-40 .28:16 .46:22 .6:-6 .8:0", jaw="^.05:28 .2:22 .36:10 .56:0", squash="^.05:-.06 .16:.08 .34:.02 .6:0",
       hn_x="^.04:0 .16:-26 .7:-26 .84:0", hn_y="^.04:0 .1:10 .16:0 .7:0 .77:9 .84:0", hf_x=".08:0 .22:20 .78:20 .92:0", hf_y=".08:0 .15:10 .22:0 .78:0 .85:9 .92:0", root="^.05:0 .18:-34 .44:-30 .8:0", swing="^.05:26 .18:-20 .36:14 .6:0", arch="^.05:1 .18:.6 .44:.7 .8:1", coil="^.05:.7 .18:.5 .4:1.15 .7:1", tip="^.05:30 .22:-24 .44:14 .7:0", lid_near="^.04:1 .24:1 .3:.5 .56:.5 .64:0", lid_far="^.04:1 .24:1 .3:.5 .56:.5 .64:0", **crested("^.05:.7 .2:-.2 .5:-.2 .8:0"))
    # Schiva: si spiaccica a terra come un geco sul muro, di colpo, e il colpo gli passa sopra.
    do("schiva", 0.55, (0.13, 0.36), y=".04:3 .12:-40 .34:-40 .5:0", x=".12:-8 .34:-8 .5:0", roll=".12:27 .34:27 .5:0", chest=".12:4 .34:4 .5:0", head=".12:-18 .34:-18 .5:0", squash=".12:.1 .2:.06 .34:.06 .48:0", hf_x=".02:0 .12:36 .38:36 .5:0", hf_y=".02:0 .07:6 .12:0 .38:0 .44:7 .5:0", hn_x=".02:0 .12:-20 .38:-20 .5:0", hn_y=".02:0 .07:6 .12:0 .38:0 .44:7 .5:0", root=".13:-78 .32:-76 .5:0", arch=".13:.5 .32:.5 .5:1", coil=".13:.7 .34:.8 .5:1", limp=".13:.3 .32:.3 .48:0", **crested(".12:-.35 .34:-.35 .5:0"))
    # Torna: arriva dall'alto a palmi in giu', assorbe, e la coda gli ricade dietro per ultima.
    do("balza", 0.7, (0.42,), y="0:24 .12:34 .26:26 .42:-26 .52:-18 .66:0", x="0:-10 .2:-4 .42:2 .66:0", rear="0:12 .2:8 .34:0", roll="0:0 .3:4 .42:18 .52:14 .66:0", chest="0:-6 .42:10 .66:0", head="0:0 .2:8 .42:-18 .54:-8 .68:0", squash="0:-.04 .3:-.05 .43:.08 .54:0", back="0:1 .36:1 .41:0", hf_x="0:0 .42:24 .52:24 .66:0", hn_y="0:4 .2:12 .36:4 .42:0", hf_y="0:4 .2:16 .36:4 .42:0", hn_g="0:20 .3:20 .42:0", hf_g="0:24 .3:24 .42:0", swing="0:24 .26:30 .46:-22 .58:8 .7:0", arch="0:.8 .3:.8 .48:1.05 .64:1", coil="0:.8 .3:.7 .48:1.2 .66:1", tip=".3:0 .46:26 .66:0")
    # Cade: i palmi si spengono, le braccia cedono una alla volta, il mento batte a terra; la coda resta su da sola un attimo, poi si srotola giu'.
    do("cade", 1.0, (0.35,), y=".06:4 .2:-20 .36:-26 .5:-40 .56:-36 .62:-41 1.0:-41", x=".06:-4 .2:4 .5:10 1.0:10", rear=".06:5 .16:0", roll=".1:0 .22:16 .36:20 .5:30 .56:27 .62:30 1.0:30", chest=".22:10 .36:6 .5:18 1.0:18", head=".06:-12 .22:14 .36:-14 .5:-24 .57:-14 .64:-20 1.0:-20", jaw=".06:14 .22:4 .5:0 .56:14 .66:5 1.0:5", squash=".2:.03 .5:.08 .6:.03 1.0:.05",
       hn_x=".4:0 .54:-22 1.0:-22", hn_y=".4:0 .47:5 .54:0", hf_x=".1:0 .22:28 .56:36 1.0:36", hf_y=".1:0 .16:6 .22:0", root=".5:0 .62:-14 .84:-86 1.0:-86", swing=".22:-8 .5:10 .62:-6 .8:0", limp=".6:0 .86:1 1.0:1", arch=".55:1 .7:.8 .88:.2 1.0:.16", coil=".5:1.05 .7:1 .92:.5 1.0:.44", lag=0.006, lid_near=".1:0 .2:.5 .44:.5 .52:1 1.0:1", lid_far=".1:0 .2:.5 .44:.5 .52:1 1.0:1", **discs(".04:.3 .1:-.2 .2:-.5 1.0:-.55"), **crested(".08:.3 .4:-.2 .6:-.4 1.0:-.4"))
    # Si rialza: prima si riarrotola la coda, poi la luce torna, e le mani lo tirano su in un colpo solo.
    r.rise("si_rialza", "cade", 1.6, (0.62, 0.9), {"limp": (0.12, 0.52), "root": (0.14, 0.5), "arch": (0.14, 0.5), "coil": (0.2, 0.56), "lid_near": (0.42, 0.5), "lid_far": (0.42, 0.5), "jaw": (0.4, 0.6), "hn_x": (0.66, 0.8), "hf_x": (0.74, 0.88), "disc_lungo": (0.56, 0.64), "disc_largo": (0.56, 0.64), "discf_lungo": (0.56, 0.64), "discf_largo": (0.56, 0.64)},
           hn_y=".66:0 .73:8 .8:0", hf_y=".74:0 .81:8 .88:0", head=".5:0 .58:-8 .7:-6 .84:0 1.16:0 1.22:6 1.34:-5 1.46:0", tip=".3:0 .44:20 .6:0", y=".62:0 .74:-4 .92:4 1.04:0", **crested(".6:0 .7:.4 .9:.3 1.1:0"))
    # Stanco: appoggiato sui palmi, la testa che ciondola, la coda per terra; la cresta manda una luce sola, e si spegne.
    do("stanco", 3.0, loop=True, y=wave(2.0, 0.0, 3, -22.0), x=2.0, roll=wave(1.4, 0.1, 3, 20.0), chest=wave(3.0, 0.1, 3, 8.0), head=[wave(3.0, 0.25, 3, 8.0), "0:0 1.7:0 1.96:-14 2.3:-12 2.5:0 3.0:0"], jaw=wave(6.0, 0.2, 3, 12.0), squash=wave(0.02, 0.2, 3, 0.02), hf_x=30.0, root=-70.0, limp=0.9, arch=0.4, coil=wave(0.05, 0.3, 1, 0.75), lid_near="0:.55 1.7:.6 1.9:.25 2.3:.25 2.5:1 2.75:1 3.0:.55", lid_far="0:.55 1.7:.6 1.9:.25 2.3:.25 2.5:1 2.75:1 3.0:.55", **discs(-0.45), **crested(-0.35))
    # Impaurito: si raccoglie coi pugni al petto, la cresta giu', e si tira la coda sopra la testa come un riparo.
    do("teme", 1.8, loop=True, x=[q(0.7, 24), -20.0], y=[q(0.5, 24, 0.3), -10.0], rear=[q(0.4, 24), 8.0], chest=[q(0.5, 24, 0.2), 10.0], head=[q(0.7, 24, 0.5), 4.0], hf_x=-14.0, hn_x=-10.0, root=[q(0.4, 24), 16.0], swing=[q(1.0, 24), 34.0], arch=1.0, coil=[q(0.02, 24, 0.4), 1.15], tip=q(4.0, 24, 0.2), pupil_x="0:2.4 .5:2.4 .56:-2 .8:-2 .84:2.4 1.8:2.4", **discs(-0.25), **crested(lambda p: 0.1 * np.sin(TAU * 24 * p) - 0.3))
    # Pronto: a palmi a terra, fermissimo; solo la punta della coda batte il tempo, e a ogni battito una luce parte dal ricciolo.
    do("pronto", 1.2, loop=True, y=[wave(1.2, 0.0, 2, -20.0), "0:0 .46:0 .58:-4 .72:0 1.2:0"], x=[2.0, "0:0 .46:0 .58:6 .74:0 1.2:0"], roll=wave(0.8, 0.1, 2, 20.0), chest=2.0, head=[wave(1.0, 0.2, 2, -22.0), "0:0 .46:0 .56:-6 .74:0 1.2:0"], hf_x=26.0, hn_x=-8.0, swing=wave(4.0, 0.0, 2, 10.0), coil="0:1.15 .5:1.15 .58:.85 .7:1.18 1.1:1.18 1.2:1.15", tip="0:0 .5:0 .58:-34 .72:8 .9:0 1.2:0", lid_near=0.2, lid_far=0.2, **crested(wave(0.1, 0.0, 2, 0.2)))
    # Contento: le mani si aprono, il ricciolo si allarga e si richiude, e il mento su.
    do("esulta", 0.66, y=".1:-10 .22:10 .34:4 .5:0", rear=".1:-2 .22:14 .34:10 .54:0", chest=".1:6 .22:-8 .36:-4 .54:0", head=".1:10 .22:-14 .38:-8 .56:0", jaw=".16:0 .23:20 .38:12 .5:0", root=".1:6 .22:-16 .36:-6 .56:0", swing=".1:12 .24:-16 .4:6 .58:0", arch=".1:1.03 .24:.8 .38:.95 .56:1", coil=".1:1.1 .24:.75 .38:1.08 .56:1", tip=".1:8 .24:-16 .38:8 .56:0", **crested(".12:0 .23:.6 .4:.2 .56:0"))
    # Vinto: il ricciolo si stringe in fretta, si accende tutto, tratto per tratto, e lui si alza a palmi aperti con ogni punta che brilla.
    do("trionfa", 1.12, y=".1:-10 .42:-14 .52:10 .88:8 1.04:0", rear=".1:-2 .42:-3 .53:18 .88:16 1.06:0", chest=".1:8 .42:10 .53:-10 .88:-9 1.06:0", head=".1:12 .42:16 .54:-26 .88:-24 1.08:0", jaw=".48:0 .56:28 .84:26 .98:0", swing=".1:14 .42:18 .54:-18 .88:-14 1.08:0", arch=".42:1.06 .54:.8 .88:.84 1.06:1", coil=".1:1.1 .42:1.5 .54:.8 .88:.9 1.06:1", tip=".1:0 .42:120 .54:-30 .7:14 .88:-6 1.06:0", hf_x=".44:0 .53:14 .94:14 1.06:0", hf_y=".44:0 .48:7 .53:0 .94:0 1.0:7 1.06:0", **discs(".44:0 .54:.8 .86:.7 1.04:0"), **crested(".4:0 .54:.7 .86:.6 1.04:0"))
    # Trasale: si stacca da terra con tutte e quattro le mani, dritto in su, e ricade uguale a prima.
    do("sussulta", 0.6, y="^.07:18 .2:-10 .32:-4 .48:0", x="^.07:-6 .2:-4 .46:0", back="^.03:1 .15:1 .19:0", rear="^.07:5 .22:0", head="^.06:-14 .2:8 .4:0", hn_g="^.07:20 .18:0", hf_g="^.07:20 .18:0", swing="^.07:-18 .22:12 .44:0", arch="^.07:.75 .24:1.05 .46:1", coil="^.07:.6 .24:1.2 .46:1", lid_near="^.05:0 .5:0", **crested("^.06:.8 .3:.3 .5:0"))
    stride(r.made, cammina=r.made["cammina"]["stride"])
    made = r.finish()
    after(made, r.bones, sizes, run)
    return gently(made, stanco=0.9)


def after(made, bones, sizes, run):
    """La luce che corre, e le scariche al loro posto quando il corpo e' gia' al suo."""
    names = [n for n, _ in run] + ["glow7", "glow8", "glow9"]
    owned = {n: [f"{n}_{k}" for k in on] for n, on in run} | {n: [n] for n in names[len(run):]}
    # {movimento: [(quando parte dal ricciolo, quanto ci mette per tratto, quanto resta acceso ogni tratto)]}
    lit = {"morde": [(0.1, 0.03, 0.09), (0.45, 0.0, 0.16)], "piomba": [(0.08, 0.03, 0.09)], "soffia": [(0.03, 0.03, 0.09)], "posa": [(0.06, 0.03, 0.08)], "chiama": [(0.48, 0.026, 0.5)], "incita": [(0.2, 0.0, 0.08), (0.56, 0.0, 0.14)], "colpito": [(0.02, 0.014, 0.05)], "pronto": [(0.56, 0.035, 0.08)], "stanco": [(0.8, 0.09, 0.08)], "esulta": [(0.2, 0.014, 0.06)], "trionfa": [(0.1, 0.045, 0.98)], "si_rialza": [(0.44, 0.03, 0.09)], "fermo": [(2.0, 0.04, 0.08)]}
    stop = {"chiama": 0.9, "trionfa": 0.92}
    for title, clip in made.items():
        t = clip["tracks"]
        now = np.linspace(0, clip["seconds"], len(t["body.y"]))
        for k, n in enumerate(names):
            on = np.zeros(len(now), bool)
            for start, each, stay in () if title in ("stanco", "incita") and k < 6 else lit.get(title, ()):      # la coda a terra: solo la cresta
                on |= (now >= start + each * k) & (now < min(start + each * k + stay, stop.get(title, 99.0)))
            if title == "chiama":       # tutto acceso trema
                on &= ~((now > 0.72) & (((now * 14).astype(int) + k) % 3 == 0))
            if title == "trionfa":
                on &= ~((now > 0.56) & (((now * 12).astype(int) + k) % 4 == 0))
            for bone in owned[n]:
                t[f"{bone}.via"] = np.where(on, 0.0, 1.0)
    near, far, tip = ("disc", (175.4, 201)), ("discf", (43, 195)), ("tail24", (159.6, 49))
    pin(made, bones, ["crawl", "blade"], far)
    pin(made, bones, ["strike"], tip)
    pin(made, bones, ["lamp"], near)
    pin(made, bones, ["lampf"], far)
    for name in ("blade", "strike", "crawl", "lamp", "lampf"):
        grown(made, name, sizes[name])
    level(made, ["blade", "strike", "crawl"])
    between(made, bones, "loop", (far, tip), 140 * sizes["loop"])
    for title, clip in made.items():      # serve solo nel colpo: altrove, nascosto, non gira
        if title != "morde":
            clip["tracks"]["loop.giro"] = clip["tracks"]["loop.giro"] * 0.0
    show = {("morde", "loop"): (0.46, 0.64), ("soffia", "blade"): (0.36, 0.64), ("piomba", "crawl"): (0.68, 0.94), ("posa", "crawl"): (0.46, 0.94), ("chiama", "strike"): (0.46, 0.66), ("morde", "lampf"): (0.38, 0.68), ("soffia", "lamp"): (0.27, 0.44), ("soffia", "lampf"): (0.27, 0.44), ("piomba", "lamp"): (0.35, 0.8), ("piomba", "lampf"): (0.35, 0.8), ("posa", "lampf"): (0.33, 0.6), ("chiama", "lamp"): (0.7, 0.9), ("chiama", "lampf"): (0.7, 0.9), ("trionfa", "lamp"): (0.54, 0.92), ("trionfa", "lampf"): (0.54, 0.92)}
    hide(made, list(sizes), show)
    at = {b[0]: np.array(b[2], float) for b in bones}
    for (title, name), (a, b) in show.items():
        t = made[title]["tracks"]
        now = np.linspace(0, made[title]["seconds"], len(t["body.y"]))
        u = np.clip((now - a) / (b - a), 0, 1)
        if name.startswith("lamp"):      # sopra al disco, tremando
            much = np.interp(u, [0, 0.15, 0.85, 1], [0.6, 1.1, 1.0, 0.6]) * (1 + 0.1 * np.sin(TAU * 11 * now))
            for way, k in (("lungo", 1.0), ("largo", 1.4)):
                t[f"{name}.{way}"] = k * ((1 + t[f"{name}.{way}"] / k) * much - 1)
            continue
        if name == "loop":
            thick = (1 / sizes[name]) * (0.9 + 0.2 * np.sin(TAU * 9 * now)) * np.interp(u, [0, 0.12, 0.88, 1], [0.5, 1, 0.95, 0.5])
            wide = 1 - 0.4 * t["loop.lungo"] + t["loop.largo"]
            t["loop.lungo"], t["loop.largo"] = thick - 1, wide - 1 + 0.4 * (thick - 1)
            continue
        if name in ("blade", "crawl"):      # per terra, davanti alla mano, dov'era quando l'ha battuta
            _, spot, turn, big = stood(bones, t)
            place = spot["body"] + spun((np.array([at[name][0], 256 - at[name][1]]) - np.array([at["body"][0], 256 - at["body"][1]])) * big["body"], turn["body"])
            hand = spot["discf"]
            k = int(np.argmin(np.abs(now - a)))
            t[f"{name}.x"] = place[:, 0] - (hand[k, 0] - (30.0 if name == "blade" else 12.0))
            t[f"{name}.y"] = (256.0 - 246.0) - place[:, 1]
        grow = np.interp(u, [0, 0.16, 0.7, 1], [0.35, 1.1, 1.0, 0.6]) if name != "strike" else np.interp(u, [0, 0.12, 0.7, 1], [0.8, 1.06, 1.0, 0.7])
        for way, k in (("lungo", 1.0), ("largo", 1.4)):
            t[f"{name}.{way}"] = k * ((1 + t[f"{name}.{way}"] / k) * grow - 1)
        if name == "blade":     # sale piu' in fretta di quanto si allarga
            t["blade.lungo"] = t["blade.lungo"] + 0.0
    quiet = [(-1, 9)]
    flicker(made, ("arc_a", "arc_b", "arc_c", "arc_d", "arc_e"), {"morde": [(0.3, 0.9)], "soffia": [(0.24, 0.9)], "piomba": [(0.28, 1.2)], "cade": [(0.1, 9)], "si_rialza": [(-1, 1.0)], "stanco": quiet, "teme": quiet, "schiva": quiet, "colpito": [(0.2, 0.9)]})
    pulse(made, "disc", 0.05)
    pulse(made, "discf", 0.05)
