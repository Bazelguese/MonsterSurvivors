"""Geco elettrostatico, stadio 2: il pugile che fa il mimo. Tocca pareti che non ci sono, e quelle reggono: ci si appende, ci si spinge.
Colpisce a palmi aperti, uno-due; tende la scarica fra le mani come un arco e la lascia andare. Quando cade si irrigidisce tutto e va giu'
di faccia, come un'asse, a braccia larghe."""

import numpy as np

from rig_core import ellipse, smooth_shape
from rig_float import stride
from rig_four import TAU, gently
from rig_gecko import away, between, even, flicker, lightning, pulse, zigzag
from rig_moves import wave
from rig_spines import spun, stood
from rig_wasp import grown, hide, level, pin

VOLT = ((0, 74, 214), (30, 150, 255), (110, 232, 255), (255, 255, 255))


# --- Le parti dipinte ---

def eyelids(near, far, skin, shade):
    near.fill(ellipse(80.2, 74, 10.8, 8.8), skin).fill([(69.4, 75), (91, 75), (88, 80), (83, 82.6), (77, 82.6), (72, 80)], shade)
    near.stroke([(69.6, 76.4), (80, 77.4), (91, 75.4)], 1.8)
    far.fill(ellipse(32.2, 81, 4.6, 7.2), skin).fill([(28, 82), (36.6, 82), (35, 86), (32, 88), (29.4, 86)], shade)
    far.stroke([(28, 83), (32, 83.6), (36.6, 82.6)], 1.6)


def bolt(part):
    """La freccia di fulmine: grossa, dritta davanti, coi gomiti vivi; nasce a punta dalla mano."""
    line = [(132, 128), (98, 112), (102, 142), (52, 114), (58, 146), (-22, 124)]
    return lightning(part, line, 30.0, VOLT, 3.4, [([(58, 144), (34, 160), (30, 150), (6, 164)], 11.0)], belly=0.45)


def band(part):
    """La scarica tesa fra le mani: due punte, un filo spezzato che pulsa in mezzo."""
    return lightning(part, zigzag((58, 128), (198, 128), 8, 10, 4), 13.0, VOLT, 3.4, (), belly=0.5)


def push(part):
    """L'aria che si schianta davanti al palmo: una mezzaluna ritta, piena di luce dalla parte del colpo."""
    crest = lambda deep, tall, back: [(128 + back, 128 - tall)] + [(128 - deep * np.cos(a) , 128 - tall * 0.92 * np.sin(a)) for a in np.radians(np.linspace(62, -62, 13))] + [(128 + back, 128 + tall)] + [(128 - (deep - 46) * np.cos(a) + 6, 128 + tall * 0.7 * np.sin(a)) for a in np.radians(np.linspace(58, -58, 11))]
    for tone, deep, tall, back in ((VOLT[0], 90, 102, 30), (VOLT[1], 83, 92, 22), (VOLT[2], 74, 76, 8), (VOLT[3], 64, 54, -10)):
        part.fill(crest(deep, tall, back), tone)
    return part


def slam(part):
    """Lo schianto dei due palmi per terra: un ventaglio di scariche basso e largo, coricato sul terreno. Perno in mezzo, per terra."""
    spikes = [(180, 118), (171, 58), (160, 102), (147, 48), (133, 76), (117, 40), (100, 62), (82, 38), (64, 74), (48, 44), (32, 88), (20, 54), (8, 112), (0, 60)]
    for tone, more, down in ((VOLT[0], 1.0, 9), (VOLT[1], 0.9, 6), (VOLT[2], 0.72, 2), (VOLT[3], 0.5, -2)):
        crown = [(128 - long * more * np.cos(np.radians(180 - a)) * (1 if a <= 90 else 1), 128 - long * more * 0.62 * np.sin(np.radians(a))) for a, long in spikes]
        part.fill([*crown, (128 + 60 * more, 128 + down), (128, 128 + down * 1.4), (128 - 60 * more, 128 + down)], tone)
    return part


def shiver(much, times, late=0.0):
    return lambda p: much * np.sin(TAU * (times * p + late))


def spiny(how, share=(1.0, 0.8, 1.1, 0.9)):
    """Le quattro spine che si drizzano (cresce) o si abbassano."""
    from rig_gecko import scale
    out = {}
    for k, much in enumerate(share):
        out.update(even(f"spine{k + 1}", scale(how, much)))
    return out


def sides():
    """Le braccia, una per lato: open = il braccio che si apre in fuori, fore = l'avambraccio (gradi, da come stanno nel disegno). I palmi guardano
    sempre chi guarda, quindi la mano vicina resta dalla parte della coda e quella lontana davanti: a colpire e' sempre la lontana."""
    q = shiver
    tap = lambda who, late: {f"{who}{k}": wave(0.16, 0.12 * n + late, 3) for n, k in enumerate((5, 4, 3, 2, 1) if who == "n" else (1, 2, 3, 4, 5))}
    return {
        "fermo": dict(near_open=wave(2.0, 0.0, 1), near_fore=wave(4.0, 0.08, 1), near_apart=tap("n", 0.0), far_open=wave(2.0, 0.5, 1), far_fore=wave(4.0, 0.58, 1), far_apart=tap("f", 0.4)),
        "cammina": dict(near_open=wave(8.0, 0.0, 1, -4.0), near_fore=wave(12.0, 0.08, 1, 2.0), near_fist=0.12, far_open=wave(8.0, 0.0, 1, 8.0), far_fore=wave(12.0, 0.08, 1, 6.0), far_fist=0.12),
        "corre": dict(near_open=wave(15.0, 0.55, 1, 4.0), near_fore=wave(20.0, 0.63, 1, 14.0), near_fist=0.3, far_open=wave(15.0, 0.55, 1, 16.0), far_fore=wave(20.0, 0.63, 1, 14.0), far_fist=0.3),
        "galoppa": dict(near_open=wave(6.0, 0.0, 1, 26.0), near_fore=wave(9.0, 0.1, 1, 48.0), near_fist=0.35, far_open=wave(7.0, 0.5, 1, 34.0), far_fore=wave(10.0, 0.6, 1, 22.0), far_fist=0.35),
        "morde": dict(far_open=".14:-12 .28:-4 .38:-18 .46:74 .64:72 .92:0", far_fore=".14:30 .28:48 .38:62 .46:42 .64:40 .92:0", far_long=".4:0 .46:.12 .64:.1 .8:0", far_fist=".14:.4 .38:.7 .45:-.4 .64:-.35 .88:0",
                      near_open=".14:-6 .38:-10 .48:26 .64:22 .92:0", near_fore=".14:-8 .38:-14 .48:36 .64:30 .94:0", near_fist=".14:.3 .38:.5 .48:0"),
        "piomba": dict(near_open=".28:-8 .42:44 .55:48 .67:4 .92:0 1.16:0", near_fore=".28:-14 .42:104 .55:110 .68:-8 .92:-8 1.18:0", near_fist=".28:.6 .41:-.35 .55:-.3 .67:-.4 .92:-.1 1.1:0",
                       far_open=".28:-8 .42:66 .55:70 .67:14 .92:12 1.16:0", far_fore=".28:-20 .42:88 .55:94 .68:-12 .92:-12 1.18:0", far_fist=".28:.6 .41:-.35 .55:-.3 .67:-.4 .92:-.1 1.1:0"),
        "soffia": dict(near_open=".11:-20 .3:22 .335:24 .4:-6 .54:-4 .84:0", near_fore=".11:-26 .3:38 .335:40 .41:-4 .54:0 .86:0", near_fist=".1:.1 .3:-.3 .335:-.3 .4:.4 .54:.3 .8:0",
                       far_open=".11:-12 .3:26 .335:26 .375:76 .54:72 .88:0", far_fore=".11:-30 .3:44 .335:46 .375:42 .54:40 .9:0", far_long=".34:0 .375:.12 .54:.1 .75:0", far_fist=".1:.1 .3:.4 .335:.5 .37:-.4 .54:-.35 .8:0"),
        "posa": dict(near_open=".12:6 .32:-14 .5:-2 .56:-2 .8:0", near_fore=".12:18 .32:-20 .5:4 .56:4 .7:16 .77:-4 .84:12 .91:-4 1.02:0", near_fist=".12:.2 .32:-.35 .55:-.35 .7:0",
                     far_open=".12:8 .32:-2 .5:22 .56:22 .8:0", far_fore=".12:20 .32:-30 .5:0 .56:0 .7:16 .77:-4 .84:12 .91:-4 1.02:0", far_fist=".12:.2 .32:-.35 .55:-.35 .7:0"),
        "chiama": dict(near_open=[".14:-6 .22:-12 .42:78 .82:78 1.06:0", ".44~.84:0:1.6:.035"], near_fore=[".14:-10 .22:-18 .43:128 .82:128 1.08:0", ".44~.84:0:2.4:.035"], near_fist=".22:.7 .4:-.35 .84:-.35 1.0:0",
                       far_open=[".14:-4 .22:-10 .42:110 .82:110 1.06:0", ".44~.84:0:-1.6:.035"], far_fore=[".14:-10 .22:-26 .43:100 .82:100 1.08:0", ".44~.84:0:-2.4:.035"], far_fist=".22:.7 .4:-.35 .84:-.35 1.0:0"),
        "incita": dict(near_open=".12:8 .2:-6 .3:8 .4:-8 .6:32 1.0:32 1.26:0", near_fore=".12:22 .2:-6 .3:24 .4:-10 .62:108 .78:94 1.0:110 1.28:0", near_fist=".2:.4 .3:0 .4:.5 .6:-.35 1.0:-.3 1.2:0",
                       far_open=".12:10 .2:-4 .3:10 .4:-6 .6:54 1.0:54 1.26:0", far_fore=".12:22 .2:-12 .3:24 .4:-14 .62:90 .78:76 1.0:92 1.28:0", far_fist=".2:.4 .3:0 .4:.5 .6:-.35 1.0:-.3 1.2:0"),
        "colpito": dict(near_open="^.06:12 .18:24 .36:8 .56:2 .84:0", near_fore="^.07:22 .2:46 .38:14 .58:-4 .86:0", near_fist="^.05:-.4 .3:.3 .6:0", far_open="^.06:16 .18:30 .36:10 .56:2 .84:0", far_fore="^.07:24 .2:46 .38:14 .58:-4 .86:0", far_fist="^.05:-.4 .3:.3 .6:0"),
        "schiva": dict(near_open=".13:14 .3:16 .52:0", near_fore=".14:28 .32:30 .53:0", near_fist=".13:-.3 .34:-.2 .5:0", far_open=".13:-8 .3:-8 .52:0", far_fore=".14:-16 .32:-16 .53:0"),
        "balza": dict(near_open="0:14 .16:24 .42:-8 .52:-4 .68:0", near_fore="0:26 .17:40 .43:-12 .54:-4 .69:0", near_fist=".16:.2 .42:-.2 .6:0", far_open="0:16 .16:28 .42:-4 .52:0 .68:0", far_fore="0:24 .17:38 .43:-14 .54:-4 .69:0"),
        "cade": dict(near_open=".08:-8 .32:-8 .44:10 .6:36 1.0:34", near_fore=".08:-14 .32:-14 .45:28 .62:72 .7:66 1.0:70", near_fist=".08:.2 .32:.2 .46:-.4 .62:-.35 .9:.1 1.0:.12",
                     far_open=".08:-8 .32:-8 .44:40 .6:80 1.0:78", far_fore=".08:-22 .32:-22 .45:26 .62:46 .7:40 1.0:44", far_fist=".08:.2 .32:.2 .46:-.4 .62:-.35 .9:.1 1.0:.12"),
        "si_rialza": dict(near_fore="1.02:0 1.1:16 1.18:-6 1.26:12 1.34:-4 1.44:0", far_fore="1.02:0 1.1:16 1.18:-6 1.26:12 1.34:-4 1.44:0", near_fist=".94:.4 1.12:-.2 1.36:0", far_fist=".94:.4 1.12:-.2 1.36:0"),
        "stanco": dict(near_open=wave(1.6, 0.1, 3, -16.0), near_fore=wave(3.0, 0.2, 3, -18.0), near_fist=0.4, far_open=wave(1.6, 0.1, 3, -6.0), far_fore=wave(3.0, 0.2, 3, -34.0), far_fist=0.4),
        "teme": dict(near_open=[q(0.5, 24, 0.1), -4.0], near_fore=[q(0.8, 24, 0.7), 94.0], near_fist="0:-.05 .8:-.05 .9:-.4 1.3:-.4 1.4:-.05 1.8:-.05", far_open=[q(0.5, 24, 0.4), 6.0], far_fore=[q(0.8, 24, 0.9), 104.0], far_fist="0:-.05 .8:-.05 .9:-.5 1.3:-.5 1.4:-.05 1.8:-.05"),
        "pronto": dict(near_open=wave(2.0, 0.1, 2, 0.0), near_fore=wave(4.0, 0.2, 2, 46.0), near_fist=0.3, far_open=[wave(2.0, 0.6, 2, 12.0), "0:0 .44:0 .56:26 .74:0 1.0:0"], far_fore=[wave(4.0, 0.7, 2, 56.0), "0:0 .44:0 .56:-14 .74:0 1.0:0"], far_fist=[0.3, "0:0 .44:0 .56:-.6 .74:0 1.0:0"]),
        "esulta": dict(near_open=".08:-8 .26:90 .34:86 .6:0", near_fore=".08:-14 .27:138 .35:132 .61:0", near_fist=".08:.6 .2:.6 .28:-.3 .42:0", far_open=".08:4 .26:-6 .56:0", far_fore=".08:8 .26:-14 .58:0", far_fist=".1:.6 .3:.6 .5:0"),
        "trionfa": dict(near_open=".12:8 .24:-6 .36:8 .42:-10 .62:76 .88:76 1.08:0", near_fore=".12:14 .24:-8 .36:14 .43:-14 .63:128 .88:128 1.1:0", near_fist=".06:.4 .42:.5 .58:-.35 .88:-.3 1.0:0",
                        far_open=".05:-6 .12:36 .18:2 .24:36 .3:2 .36:38 .43:-6 .62:110 .88:110 1.08:0", far_fore=".05:36 .12:40 .18:48 .24:40 .3:48 .36:40 .44:-6 .63:100 .88:100 1.1:0", far_fist=".06:.5 .12:-.3 .18:.5 .24:-.3 .3:.5 .36:-.3 .43:.5 .58:-.35 .88:-.3 1.0:0"),
        "sussulta": dict(near_open="^.08:10 .22:4 .54:0", near_fore="^.09:42 .24:28 .55:0", near_fist="^.07:-.4 .3:.2 .5:0", far_open="^.08:14 .22:8 .54:0", far_fore="^.09:44 .24:34 .55:0", far_fist="^.07:-.4 .3:.2 .5:0"),
    }


def clips(r, sizes):
    do, q = r.do, shiver
    # Fermo: spinge piano una parete che non c'e', prima con una mano e poi con l'altra; le dita ci tamburellano sopra.
    do("fermo", 3.6, loop=True, y=wave(1.0, 0.0, 2), x=wave(1.6, 0.1, 1), rear=wave(0.8, 0.2, 1), chest=wave(1.4, 0.2, 2), head=wave(1.6, 0.4, 1), squash=wave(0.008, 0.1, 2),
       swing=wave(4.0, 0.1, 1), coil=wave(0.05, 0.3, 1, 1.0), tip=wave(8.0, 0.2, 2), pupil_x="0:0 1.0:0 1.06:1.6 1.7:1.6 1.76:0 3.6:0", lid_near="0:0 2.3:0 2.36:1 2.44:1 2.5:0 3.6:0", lid_far="0:0 2.3:0 2.36:1 2.44:1 2.5:0 3.6:0")
    # Cammina: passetti da ring, mai le gambe incrociate, guardia alta e palmi in fuori.
    r.gait("cammina", 0.8, (0.0, 0.42), 0.6, 44.0, 9.0, curl=10.0, late=0.7, y=wave(2.6, 0.1, 2, -5.0), x=wave(2.0, 0.0, 2, 4.0), roll=wave(1.6, 0.0, 1, 3.0), chest=wave(2.0, 0.1, 1, 2.0), head=wave(1.4, 0.2, 2, -4.0), swing=wave(6.0, 0.2, 1), coil=wave(0.05, 0.1, 2, 1.0), tip=wave(8.0, 0.3, 2))
    # Corre: busto avanti, le mani tagliano l'aria una per volta.
    r.gait("corre", 0.46, (0.0, 0.5), 0.40, 78.0, 26.0, curl=38.0, late=0.8, y=wave(4.0, 0.1, 2, -2.0), roll=wave(2.0, 0.0, 1, 14.0), chest=wave(5.0, 0.05, 1, 2.0), head=wave(4.0, 0.55, 1, -14.0), arch=0.8, swing=wave(6.0, 0.2, 2, -16.0), coil=wave(0.08, 0.1, 2, 0.85), tip=wave(10.0, 0.3, 2))
    # Galoppa: si butta avanti basso, le braccia tirate indietro coi palmi che fanno da motore, la coda lunga come un timone.
    r.gait("galoppa", 0.29, (0.0, 0.5), 0.27, 88.0, 30.0, curl=58.0, late=0.85, y=wave(5.0, 0.1, 2, -8.0), x=10.0, roll=wave(2.0, 0.0, 1, 34.0), chest=wave(5.0, 0.05, 1, 4.0), head=wave(4.0, 0.5, 1, -36.0), arch=0.46, swing=wave(6.0, 0.2, 2, -40.0), coil=wave(0.06, 0.1, 2, 0.5), tip=wave(9.0, 0.4, 2))
    # Colpisce: uno col palmo lontano, corto; due con quello vicino e tutto il corpo dietro. Davanti alla mano l'aria si schianta.
    do("morde", 1.15, (0.34, 0.46, 0.74, 1.04, 0.10, 0.22), x=".14:-12 .22:-12 .28:10 .38:-10 .46:40 .64:38 .86:0", y=".14:-7 .28:-3 .38:-9 .46:-15 .64:-14 .84:0", roll=".14:-6 .28:4 .38:-9 .46:16 .64:14 .86:0", chest=".14:-6 .28:8 .38:-10 .46:10 .64:8 .86:0", head=".14:8 .28:-6 .38:12 .46:-33 .64:-30 .88:0", head_x=".38:0 .46:-15 .64:-14 .86:0", jaw=".36:0 .45:20 .62:16 .8:0", squash=".38:.03 .46:-.03 .55:0",
       hf_x=".36:0 .455:46 .68:46 .84:0", hf_y=".36:0 .41:12 .455:0 .68:0 .76:10 .84:0", hn_g=".4:0 .46:16 .64:16 .76:0", swing=".2:10 .28:-8 .38:18 .47:-30 .62:-20 .86:0", coil=".38:1.12 .47:.7 .64:.8 .9:1", tip=".38:20 .48:-30 .7:10 .9:0", disc_lungo=".36:0 .42:.3 .6:.25 .8:0", disc_largo=".36:0 .42:.42 .6:.35 .8:0", **spiny(".36:0 .46:.4 .62:.3 .84:0"))
    # Piomba: salta, si appiccica con le due mani a una parete che non c'e', si raccoglie... e da li' si lancia coi palmi davanti.
    do("piomba", 1.4, (0.3, 0.68, 0.88, 1.18), y=".14:-14 .28:-22 .4:50 .46:46 .54:40 .6:52 .68:-30 .78:-26 .92:-28 1.14:0", x=".14:-6 .28:-10 .4:-14 .54:-26 .6:10 .68:34 .92:32 1.14:0", rear=".14:-4 .28:4 .4:14 .54:20 .6:0", roll=".54:0 .6:22 .68:34 .92:32 1.14:0", chest=".28:8 .4:-6 .54:10 .62:0 .7:6 .92:4 1.12:0", head=".28:8 .4:-10 .54:0 .62:-24 .68:-38 .92:-34 1.14:0", jaw=".3:0 .56:0 .64:22 .74:14 .92:0", squash=".28:.07 .4:-.05 .54:.08 .62:-.06 .69:.09 .8:0",
       back=".3:0 .34:1 .62:1 .67:0", hn_x=".34:0 .46:22 .54:26 .62:-30 .67:-30 .96:-30 1.1:0", hn_y=".34:0 .44:20 .54:28 .62:14 .67:0 .96:0 1.03:12 1.1:0", hn_g=".34:0 .46:-20 .62:46 .67:14 .96:14 1.1:0", hf_x=".34:0 .46:16 .54:20 .62:-10 .67:30 1.0:30 1.14:0", hf_y=".34:0 .44:26 .54:34 .62:12 .67:0 1.0:0 1.07:10 1.14:0", hf_g=".34:0 .46:-20 .62:40 .67:0",
       swing=".28:14 .4:-26 .54:16 .62:-40 .7:24 .84:-6 1.05:0", coil=".28:1.15 .4:.7 .54:1.1 .62:.45 .72:1.05 1.0:1", tip=".4:-20 .54:20 .72:36 .9:0", disc_lungo=".38:0 .42:.45 .52:.2 .68:.5 .85:0", disc_largo=".38:0 .42:.63 .52:.28 .68:.7 .85:0", discf_lungo=".38:0 .42:.45 .52:.2 .68:.5 .85:0", discf_largo=".38:0 .42:.63 .52:.28 .68:.7 .85:0", **spiny(".38:0 .44:.35 .7:.4 1.0:0"))
    # Soffia: unisce i palmi, li allarga e in mezzo c'e' la scarica, tesa come la corda di un arco; la lascia: una freccia sola.
    do("soffia", 1.15, (0.24, 0.34, 0.5, 0.95), x=".1:-2 .3:-14 .335:-15 .37:14 .5:12 .8:0", y=".1:-4 .3:-12 .37:-4 .5:-4 .75:0", rear=".1:0 .3:7 .335:8 .37:0", roll=".34:0 .38:8 .5:6 .75:0", chest=".1:4 .3:-9 .335:-9 .38:8 .55:4 .8:0", head=".1:8 .3:-2 .335:-2 .38:-14 .55:-10 .8:0", jaw=".33:0 .37:20 .56:14 .74:0", pupil_x=".1:1.5 .5:1.5 .6:0",
       hf_x=".12:0 .24:22 .66:22 .84:0", hf_y=".12:0 .18:8 .24:0 .66:0 .75:8 .84:0", swing=".3:16 .335:17 .38:-24 .55:4 .8:0", coil=".3:1.2 .335:1.2 .38:.7 .6:.95 .85:1", tip=".3:26 .38:-34 .6:8 .8:0", disc_lungo=".1:.2 .3:.45 .38:.1 .6:0", disc_largo=".1:.28 .3:.63 .38:.14 .6:0", discf_lungo=".1:.2 .3:.45 .4:.6 .6:.1 .8:0", discf_largo=".1:.28 .3:.63 .4:.84 .6:.14 .8:0", **spiny(".1:0 .3:.35 .37:.6 .6:.2 .84:0"))
    # Posa: si china, pianta i due palmi per terra e li allontana: fra l'uno e l'altro resta teso il filo. Poi si pulisce le mani, clap clap.
    do("posa", 1.15, (0.24, 0.34, 0.5, 0.95), y=".12:4 .32:-34 .5:-36 .6:-30 .72:-4 .82:0", x=".12:-2 .32:8 .5:6 .7:0", roll=".12:-3 .32:22 .5:20 .7:0", chest=".32:12 .5:12 .7:-2 .82:0", head=".12:-6 .32:-4 .5:-8 .7:6 .92:4 1.05:0", squash=".32:.03 .4:.05 .5:.02 .66:0",
       hf_x=".14:0 .3:20 .56:20 .72:0", swing=".12:-6 .34:18 .5:12 .7:-8 .84:0", coil=".34:.9 .5:1.1 .7:1.06 .9:1", tip=".34:-14 .5:10 .76:14 .9:0", lid_near=".72:0 .78:.6 .92:.6 1.0:0", lid_far=".72:0 .78:.6 .92:.6 1.0:0", disc_lungo=".3:0 .36:.4 .5:.3 .62:0", disc_largo=".3:0 .36:.56 .5:.42 .62:0", discf_lungo=".3:0 .36:.4 .5:.3 .62:0", discf_largo=".3:0 .36:.56 .5:.42 .62:0")
    # Chiama: alza le braccia larghe e sopra la testa la scarica fa ponte da un palmo all'altro.
    do("chiama", 1.3, (0.28, 0.86, 1.1), y=[".14:-12 .26:-14 .34:6 .82:6 .96:-5 1.1:0", ".36~.84:0:1:.03"], rear=".26:-2 .35:7 .82:7 1.0:0", chest=".26:10 .35:-10 .82:-10 1.0:0", head=".26:14 .35:-24 .82:-22 1.02:0", jaw=".28:0 .36:24 .82:24 .94:0", squash=".26:.05 .35:-.05 .82:-.03 1.0:0",
       hn_x=".27:0 .34:-10 .9:-10 1.02:0", hf_x=".27:0 .34:14 .9:14 1.02:0", swing=".26:14 .37:-24 .82:-20 1.02:0", coil=".26:1.15 .37:.55 .82:.6 1.02:1.05 1.2:1", tip=[".37:-20 .82:-20 1.0:0", ".38~.84:0:10:.05"], disc_lungo=".28:0 .38:.6 .82:.5 1.0:0", disc_largo=".28:0 .38:.84 .82:.7 1.0:0", discf_lungo=".28:0 .38:.6 .82:.5 1.0:0", discf_largo=".28:0 .38:.84 .82:.7 1.0:0", **spiny(".28:0 .36:.7 .82:.6 1.0:0"))
    # Incita: batte i palmi due volte, forte, e apre le braccia: forza, sotto.
    do("incita", 1.5, (0.2, 0.55), y=".12:3 .2:-6 .3:2 .4:-6 .55:5 1.0:3 1.2:0", rear=".4:0 .56:8 1.0:7 1.22:0", chest=".12:-6 .2:7 .3:-5 .4:8 .56:-8 1.0:-7 1.2:0", head=".12:-4 .2:8 .3:-2 .4:8 .56:-10 .8:-4 1.0:-10 1.24:0", jaw=".5:0 .58:18 .78:8 .9:18 1.06:0",
       hf_x=".44:0 .54:12 1.06:12 1.2:0", hf_y=".44:0 .49:6 .54:0 1.06:0 1.13:6 1.2:0", swing=".2:8 .4:10 .58:-18 1.0:-14 1.24:0", coil=".4:1.08 .6:.8 1.0:.85 1.24:1", tip=".2:14 .3:-10 .4:14 .6:-16 1.0:0", disc_lungo=".17:0 .2:.5 .28:0 .37:0 .4:.5 .5:.1 1.0:.2 1.2:0", disc_largo=".17:0 .2:.7 .28:0 .37:0 .4:.7 .5:.14 1.0:.28 1.2:0", discf_lungo=".17:0 .2:.5 .28:0 .37:0 .4:.5 .5:.1 1.0:.2 1.2:0", discf_largo=".17:0 .2:.7 .28:0 .37:0 .4:.7 .5:.14 1.0:.28 1.2:0", **spiny(".5:0 .58:.4 1.0:.3 1.2:0"))
    # Colpito: la testa scatta via, la guardia si apre, due passi indietro cercando la corda del ring con le mani.
    do("colpito", 1.0, x="^.05:-14 .16:-34 .4:-40 .58:-26 .84:0", y="^.05:4 .16:-6 .3:-12 .5:-6 .8:0", rear="^.05:14 .16:24 .34:18 .5:-4 .66:4 .84:0", chest="^.05:12 .16:8 .34:-6 .5:8 .7:0", head="^.05:-34 .13:-38 .28:14 .44:18 .6:-6 .8:0", jaw="^.05:26 .2:20 .34:4 .5:0", squash="^.05:-.05 .18:.03 .4:0",
       hn_x="^.04:0 .16:-32 .56:-32 .7:0", hn_y="^.04:0 .1:14 .16:0 .56:0 .63:9 .7:0", hf_x=".18:0 .3:-34 .68:-34 .82:0", hf_y=".18:0 .24:14 .3:0 .68:0 .75:9 .82:0", swing="^.05:-10 .18:-26 .34:20 .54:-10 .8:0", coil="^.05:.8 .18:.6 .36:1.15 .6:1", tip="^.05:-30 .2:30 .4:-20 .62:0", lid_near="^.04:1 .22:1 .28:.5 .5:.5 .58:0", lid_far="^.04:1 .22:1 .28:.5 .5:.5 .58:0", **spiny("^.05:.5 .3:0"))
    # Schiva: si piega all'indietro dalla vita, coi piedi fermi, e il colpo gli passa sopra il mento.
    do("schiva", 0.55, (0.13, 0.36), x=".04:3 .13:-22 .34:-24 .5:0", y=".04:-2 .13:-16 .34:-18 .5:0", rear=".04:-3 .13:30 .3:34 .42:8 .52:0", chest=".04:3 .13:-14 .3:-16 .42:6 .53:0", head=".13:12 .3:6 .42:-4 .53:0", hf_x=".02:0 .1:10 .38:10 .5:0", swing=".13:-34 .32:-38 .46:8 .55:0", coil=".13:.75 .32:.7 .46:1.05", tip=".13:-20 .34:10 .5:0", lid_near=".1:0 .13:.35 .32:.35 .38:0")
    # Torna: un saltello indietro da pugile, e di nuovo in guardia.
    do("balza", 0.7, (0.42,), y="0:-10 .08:12 .2:22 .32:12 .42:-16 .52:2 .62:0", x="0:14 .2:4 .42:-3 .58:0", roll="0:8 .14:-4 .3:2 .42:8 .56:0", chest="0:6 .2:-5 .42:7 .58:0", head="0:6 .18:-8 .42:6 .56:-2 .66:0", back="0:0 .04:0 .08:1 .37:1 .41:0", hn_x="0:0 .3:0 .42:-14 .5:-14 .62:0", hn_y=".04:0 .2:14 .34:8 .42:0 .5:0 .56:5 .62:0", hf_x="0:0 .3:10 .42:14 .54:14 .66:0", hf_y=".04:0 .2:18 .34:12 .42:0 .54:0 .6:5 .66:0", hn_g=".04:0 .2:26 .4:0", hf_g=".04:0 .2:20 .4:0", swing="0:6 .16:-18 .42:16 .56:-4 .68:0", coil="0:1.05 .18:.85 .42:1.12 .6:1", tip=".18:-20 .44:26 .6:0")
    # Cade: si irrigidisce sull'attenti, trema tutto, e va giu' di faccia dritto come un'asse; le braccia si aprono battendo per terra.
    do("cade", 1.0, (0.35,), x=[".08:-4 .3:-2 .42:12 .58:52 1.0:52", ".08~.32:0:1.6:.03"], y=[".08:6 .3:7 .42:-2 .58:-53 .64:-50 .7:-51 1.0:-51"], roll=[".08:-3 .3:0 .42:20 .57:84 .63:79 .69:85 1.0:85", ".08~.32:0:1.2:.03"], chest=".08:-5 .4:-5 .57:0 1.0:0", head=".08:-10 .4:-10 .57:-60 .64:-86 .72:-80 1.0:-82", jaw=".08:0 .56:0 .6:20 .7:9 1.0:9", squash=".06:-.05 .4:-.05 .57:.08 .66:-.02 .76:0",
       hn_x=".4:0 .58:-18 1.0:-18", hn_y=".4:0 .5:12 .58:4 .66:-9 1.0:-9", hn_g=".36:0 .58:74 1.0:72", hf_x=".08:0 .16:-42 .4:-42 .58:-48 1.0:-48", hf_y=".08:0 .12:8 .16:0 .4:0 .5:14 .58:4 .66:2 1.0:2", hf_g=".36:0 .58:62 1.0:60",
       root=".42:0 .58:-60 .7:-156 1.0:-152", swing=[".08:14 .32:12 .44:-20 .6:0 1.0:0", ".08~.32:0:4:.03"], limp=".55:0 .76:1 1.0:1", armf_y=".44:0 .58:30 1.0:30", arch=".08:.9 .4:.9 .6:.7 .86:.3 1.0:.24", coil=".08:1.15 .4:1.15 .6:1 .9:.85 1.0:.8", lag=0.01, lid_near=".34:0 .56:0 .6:1 1.0:1", lid_far=".34:0 .56:0 .6:1 1.0:1", disc_lungo=".08:.3 .3:.3 .6:.1 .8:-.4 1.0:-.45", disc_largo=".08:.42 .3:.42 .6:.14 .8:-.56 1.0:-.63", discf_lungo=".08:.3 .3:.3 .6:.1 .8:-.4 1.0:-.45", discf_largo=".08:.42 .3:.42 .6:.14 .8:-.56 1.0:-.63", **spiny(".08:.4 .3:.4 .6:0 .9:-.3 1.0:-.3"))
    # Si rialza: punta i palmi, si spinge su con le sole braccia, tira sotto un ginocchio, e in piedi scrolla le mani.
    r.rise("si_rialza", "cade", 1.6, (0.5, 0.86), {"lid_near": (0.16, 0.26), "lid_far": (0.16, 0.26), "jaw": (0.2, 0.4), "limp": (0.44, 0.84), "disc_lungo": (0.3, 0.44), "disc_largo": (0.3, 0.44), "discf_lungo": (0.3, 0.44), "discf_largo": (0.3, 0.44), "hf_x": (0.62, 0.78), "hf_g": (0.5, 0.74), "hn_g": (0.6, 0.82), "hn_x": (0.8, 0.92)},
           y=".2:0 .34:16 .42:4 .54:22 .8:6 .92:-10 1.06:0", roll=".2:0 .34:-12 .42:-3 .54:-16 .74:0", head=".2:0 .32:-10 .42:6 .54:-8 .72:0 .94:8 1.08:0", hf_y=".62:0 .7:12 .78:0", hn_y=".8:0 .86:8 .92:0")
    # Stanco: le mani sulle ginocchia, la schiena curva che va su e giu', la testa che pende.
    do("stanco", 2.8, loop=True, y=wave(2.4, 0.0, 3, -18.0), x=4.0, roll=wave(1.6, 0.1, 3, 20.0), chest=wave(3.0, 0.1, 3, 14.0), head=[wave(3.0, 0.25, 3, 6.0), "0:0 1.7:0 1.9:-14 2.2:-12 2.4:0 2.8:0"], jaw=wave(6.0, 0.2, 3, 12.0), squash=wave(0.02, 0.2, 3, 0.02), hf_x=10.0, hn_x=-6.0, limp=0.6, arch=0.8, coil=wave(0.04, 0.3, 1, 0.8), swing=wave(3.0, 0.2, 1), disc_lungo=-0.35, disc_largo=-0.49, discf_lungo=-0.35, discf_largo=-0.49, lid_near="0:.5 1.6:.55 1.8:.2 2.2:.2 2.4:1 2.6:1 2.8:.5", lid_far="0:.5 1.6:.55 1.8:.2 2.2:.2 2.4:1 2.6:1 2.8:.5", **spiny(-0.3))
    # Impaurito: accucciato, le mani davanti agli occhi e la coda stretta attorno; ogni tanto apre le dita e sbircia.
    do("teme", 1.8, loop=True, x=[q(0.8, 24), "0:-20 .8:-20 .9:-28 1.0:-20 1.8:-20"], y=[q(0.6, 24, 0.3), -26.0], rear=[q(0.4, 24), 4.0], chest=[q(0.6, 24, 0.2), 20.0], head=[q(0.8, 24, 0.5), -4.0], head_x=-10.0, head_y=6.0, hf_x=-20.0, hn_x=-16.0, arch=1.34, coil=[q(0.02, 24, 0.4), 1.3], swing=[q(1.0, 24), 46.0], tip=q(4.0, 24, 0.2), pupil_x="0:0 .92:0 .98:2 1.1:2 1.16:-2 1.3:-2 1.38:0 1.8:0", lid_near="0:1 .84:1 .92:0 1.3:0 1.38:1 1.8:1", lid_far="0:1 .84:1 .92:0 1.3:0 1.38:1 1.8:1", disc_lungo=-0.2, disc_largo=-0.28, discf_lungo=-0.2, discf_largo=-0.28, **spiny(q(0.12, 24)))
    # Pronto: saltella sulle punte, sposta il peso, una mano finta e l'altra copre.
    do("pronto", 1.0, loop=True, y=wave(3.4, 0.0, 4, -9.0), x=[wave(4.0, 0.0, 2, 4.0), "0:0 .48:0 .58:12 .72:0 1.0:0"], roll=wave(1.6, 0.1, 2, 6.0), chest=wave(4.0, 0.0, 1, 4.0), head=[wave(2.0, 0.2, 2, -6.0), "0:0 .08:0 .16:-7 .28:0 .5:0 .58:-9 .72:0 1.0:0"], hf_x=10.0, hn_x=-8.0, hf_g=wave(4.0, 0.0, 4, 4.0), swing=wave(5.0, 0.0, 2), coil=wave(0.06, 0.1, 2, 0.96), tip=wave(12.0, 0.2, 2), lid_near=0.24, lid_far=0.24)
    # Contento: un montante all'aria, e un giro di spalle.
    do("esulta", 0.66, y=".1:-12 .22:16 .3:12 .38:0 .44:-5 .56:0", rear=".1:-2 .22:12 .32:6 .46:0", chest=".1:10 .22:-10 .36:4 .52:0", head=".1:8 .22:-20 .38:2 .52:0", jaw=".14:0 .22:20 .36:10 .5:0", back=".12:0 .16:1 .33:1 .37:0", hn_g=".12:0 .24:24 .36:0", hf_g=".12:0 .24:24 .36:0", swing=".1:10 .23:-22 .4:14 .56:0", coil=".1:1.1 .23:.7 .4:1.1 .56:1", tip=".23:-30 .4:24 .58:0", disc_lungo=".2:0 .27:.5 .36:.1 .5:0", disc_largo=".2:0 .27:.7 .36:.14 .5:0")
    # Vinto: tre palmi all'aria, svelti, tac tac tac, e poi braccia in alto col ponte di luce fra le mani.
    do("trionfa", 1.12, x=".06:6 .12:10 .18:6 .24:10 .3:6 .36:12 .5:-2 .9:-2 1.06:0", y=".06:-7 .4:-9 .52:5 .86:5 .96:-4 1.08:0", roll=".06:6 .36:8 .5:0", rear=".42:0 .54:6 .86:6 1.0:0", chest=".06:-6 .12:8 .18:-6 .24:8 .3:-6 .36:10 .52:-9 .86:-9 1.02:0", head=".06:-4 .36:-6 .54:-20 .86:-18 1.02:0", jaw=".44:0 .54:24 .84:22 .96:0",
       hf_x=".02:0 .1:14 .92:14 1.02:0", hf_y=".02:0 .06:6 .1:0 .92:0 .97:6 1.02:0", swing=".12:-8 .24:8 .36:-10 .46:14 .56:-22 .86:-18 1.04:0", coil=".36:1.05 .46:1.15 .56:.55 .86:.6 1.04:1.05", tip=".12:-14 .24:14 .36:-14 .56:-20 .7:16 .86:-10 1.02:0", disc_lungo=".46:0 .56:.6 .84:.5 1.0:0", disc_largo=".46:0 .56:.84 .84:.7 1.0:0", discf_lungo=".46:0 .56:.6 .84:.5 1.0:0", discf_largo=".46:0 .56:.84 .84:.7 1.0:0", **spiny(".46:0 .55:.7 .84:.6 1.0:0"))
    # Trasale: guardia su di scatto, le spine dritte.
    do("sussulta", 0.6, y="^.06:7 .16:-7 .34:-4 .52:0", x="^.06:-10 .2:-13 .5:0", rear="^.06:8 .22:4 .44:0", chest="^.06:-6 .2:8 .46:0", head="^.06:-12 .18:8 .4:0", swing="^.06:-14 .22:10 .44:0", coil="^.06:.7 .22:1.12 .44:1", tip="^.06:-24 .24:18 .44:0", hn_x=".06:0 .14:-8 .36:-8 .48:0", hn_y=".06:0 .1:7 .14:0 .36:0 .42:5 .48:0", lid_near="^.05:0 .5:0", **spiny("^.06:.7 .3:.4 .5:0"))
    stride(r.made, cammina=r.made["cammina"]["stride"])
    made = r.finish()
    after(made, r.bones, sizes)
    return gently(made, stanco=0.7)


def after(made, bones, sizes):
    """Gli archetti, il filo teso fra le mani, la freccia e la mezzaluna, quando le braccia sono gia' al loro posto."""
    away(made, "drawn")
    near, far = ("disc", (183.4, 167.4)), ("discf", (40, 177.4))
    pin(made, bones, ["bolt", "push"], far)
    pin(made, bones, ["slam"], near)
    show = {("morde", "push"): (0.45, 0.62), ("soffia", "bolt"): (0.345, 0.6), ("soffia", "band"): (0.15, 0.345), ("piomba", "slam"): (0.665, 0.88), ("posa", "band"): (0.36, 0.58), ("chiama", "band"): (0.42, 0.88), ("trionfa", "band"): (0.6, 0.9)}
    for name in ("bolt", "push", "slam"):
        grown(made, name, sizes[name])
    level(made, ["bolt", "push", "slam"])
    between(made, bones, "band", (far, near), 140 * sizes["band"])
    hide(made, list(sizes), show)
    for (title, name), (a, b) in show.items():
        t = made[title]["tracks"]
        now = np.linspace(0, made[title]["seconds"], len(t["body.y"]))
        u = np.clip((now - a) / (b - a), 0, 1)
        if name == "band":
            thick = (1 / sizes["band"]) * (0.86 + 0.24 * np.sin(TAU * 9 * now)) * np.interp(u, [0, 0.12, 0.92, 1], [0.4, 1, 1, 0.5])
            wide = 1 - 0.4 * t["band.lungo"] + t["band.largo"]
            t["band.lungo"] = thick - 1
            t["band.largo"] = wide - 1 + 0.4 * (thick - 1)
            continue
        shape = np.interp(u, [0, 0.22, 0.6, 1], [0.5, 1.12, 1.0, 0.7]) * (0.7 if name == "push" else 1.0)
        for way, k in (("lungo", 1.0), ("largo", 1.4)):
            t[f"{name}.{way}"] = k * ((1 + t[f"{name}.{way}"] / k) * shape - 1)
        if name == "push":
            t["push.x"] = t["push.x"] + 26 * u
        if name == "slam":      # per terra, davanti alle mani: ferma dove sono arrivate
            _, spot, turn, big = stood(bones, t)
            at = {b[0]: np.array(b[2], float) for b in bones}
            home = spot["body"] + spun((at["slam"] - at["body"]) * (1, -1) * big["body"], turn["body"])
            k = int(np.argmin(np.abs(now - 0.72)))
            t["slam.x"] = home[:, 0] - ((spot["disc"][k, 0] + spot["discf"][k, 0]) / 2 - 16.0)
            t["slam.y"] = 14.0 - home[:, 1]
    flicker(made, ("arc_a", "arc_b", "arc_c"), {"morde": [(0.24, 0.9)], "soffia": [(0.05, 0.8)], "piomba": [(0.3, 1.2)], "posa": [(0.2, 0.62)], "chiama": [(0.3, 1.0)], "trionfa": [(0.0, 1.0)], "cade": [(0.3, 9)], "si_rialza": [(-1, 1.05)], "stanco": [(-1, 9)], "teme": [(-1, 9)], "esulta": [(0.12, 0.44)], "colpito": [(0.3, 0.8)]})
    pulse(made, "disc", 0.05)
    pulse(made, "discf", 0.05)
