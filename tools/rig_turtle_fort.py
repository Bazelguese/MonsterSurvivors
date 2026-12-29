"""Fortezzuga, la fortezza: sta immobile a bocca spalancata e muove solo la luce dell'esca. Aspetta. Quando si muove lo fa una
zampa per volta, e ogni pistone che si posa scuote tutto. La sua forza e' la mascella: si chiude in un attimo, senza rincorsa,
e tutto il resto le va dietro. Non schiva: chiude i portoni.

Sul disegno nuovo (2026-12-28) la fortezza si chiude davvero: il collo e' un cannocchiale (neck: avanti, o dentro sotto zero), da
sotto il guscio scende un secondo bordo (gate, 0-1) e nel buio resta solo la luce (light: 0 spenta, 1 accesa, 2 abbaglia).
Le sei piastre (fins: 1 = alzate, -1 = piegate) scattano una dopo l'altra come paratie, dal muso alla coda. La coda a segmenti
frusta, fa da quinta zampa e avverte."""

import numpy as np

import rig_four
import rig_turtle
from rig_four import curve, later
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import wave

TAU = 2 * np.pi
IN = -62.0                                                   # il collo tutto dentro
NECK = {"nk0_x": 0.2, "nk1_x": 0.38, "nk2_x": 0.3, "reach": 0.32}
FINS = ((0.22, 10.0), (0.26, 9.0), (0.26, 14.0), (0.3, 14.0), (0.3, 14.0), (0.3, 12.0))      # quanto cresce e quanto si raddrizza ognuna
# La coda, segmento per segmento: a terra distesa, puntata a terra come una zampa, arcuata sopra il guscio, all'indietro.
FLAT = (-52.0, -30.0, -12.0, -6.0, -6.0)
PROP = (-20.0, -30.0, -50.0, -50.0, -25.0)
OVER = (24.0, 22.0, 20.0, 22.0, 26.0)
BACK = (-14.0, -20.0, -26.0, -20.0, -10.0)


def tail(*poses, lag=0.018):
    """La coda: (posa, riga) = quanto di quella posa, e quando; ogni segmento un attimo dopo quello prima."""
    made = {}
    for pose, how in poses:
        for k, turn in enumerate(pose):
            row = later(how, lag * k) if isinstance(how, str) else (lambda p, h=how, d=lag * k: h(p - d))
            made.setdefault(f"tail{k + 1}", []).append((turn, row))
    return made


def parts(s, how, loop):
    """I pezzi della fortezza diventano ossa. Torna anche cio' che si nasconde quando la testa e' dentro."""
    c = lambda row: np.asarray(curve(s, row, loop), float)
    n = len(c(0.0))
    neck = c(how.pop("neck", 0.0))
    for bone, share in NECK.items():
        how[bone] = c(how.get(bone, 0.0)) + share * neck
    gate = np.clip(c(how.pop("gate", 0.0)), -0.05, 1.1)
    how["gate_y"] = -57.0 * gate
    pull = np.clip(-neck / 62.0, 0.0, 1.0)
    how["girdle_x"] = -44.0 * pull
    lag = how.pop("fin_lag", 0.028)
    fins = how.pop("fins", None)
    if fins is not None:
        for k, (taller, turn) in enumerate(FINS):
            row = c(later(fins, lag * k)) if isinstance(fins, str) else c(lambda p, d=lag * k / s: fins(p - d)) if callable(fins) else c(fins)
            how[f"fin{k}_lungo"] = np.where(row > 0, taller, 0.34) * row
            how[f"fin{k}"] = np.where(row > 0, turn, 24.0) * row
    if "light" in how:
        light = c(how.pop("light"))
        how["show_off_lungo"], how["show_glow_lungo"] = (light < 0.5) * 1.0, (light > 1.5) * 1.0
    night = ((neck < -40.0) & (gate > 0.45)) * 1.0
    how["show_cave_lungo"] = night
    how["show_eye_lungo"] = night * (c(how.pop("eye", 0.0)) > 0.5)
    for bone, rows in how.pop("tails", {}).items():
        how[bone] = c(how.get(bone, 0.0)) + sum(turn * c(row) for turn, row in rows)
    return how, night if night.any() else None


def clips(r):
    d = r.down
    made = {}

    def finish(clip, night):
        if "snout.giro" in clip["tracks"]:
            clip["tracks"]["brow.giro"] = clip["tracks"]["snout.giro"]
        if night is not None:
            for bone in ("snout", "jaw", "maw", "lid_near"):
                clip["tracks"][f"{bone}.via"] = night
        return clip

    def do(title, s, beats=None, loop=False, **how):
        how, night = parts(s, how, loop)
        made[title] = finish(rig_turtle.act(r, s, beats, loop, **how), night)

    def gait(title, s, *step, **how):
        how, night = parts(s, how, True)
        made[title] = finish(rig_turtle.gait(r, s, *step, **how), night)

    def thud(p, times, soft=7.0):
        """Il colpo di ogni pistone che si posa: arriva in un attimo e si spegne."""
        q = (times * p) % 1.0
        return np.maximum(np.exp(-soft * q), np.clip((q - 0.78) / 0.22, 0.0, 1.0) ** 2)

    # Fermo: solo la luce si muove, piano, su e giu' e in tondo, come un pesciolino; ogni tanto brilla. Un respiro enorme sotto la
    # corazza, le piastre che si assestano una dopo l'altra, la coda che ondeggia come quella di uno scorpione.
    do("fermo", 5.0, loop=True, y=wave(0.8, 0.2, 1), puff=wave(0.006, 0.25, 1), shut="0:0 1.8:.05 3.0:.12 3.4:0", head=wave(0.9, 0.3, 1), neck=wave(1.2, 0.35, 1),
       lure1=lambda p: -7.0 * np.sin(TAU * p) - 4.0 * np.sin(TAU * 3 * p), lure2=lambda p: 10.0 * np.sin(TAU * (p - 0.12)) + 6.0 * np.sin(TAU * (3 * p - 0.1)), lure3=lambda p: 13.0 * np.sin(TAU * (2 * p - 0.2)),
       light="0:1 .98:1 1.0:2 1.12:2 1.14:1 1.24:1 1.26:2 1.4:2 1.42:1 5.0:1", lid="3.6:0 3.72:1 3.84:1 4.0:0", fins="0:0 2.0:0 2.1:.35 2.6:.3 2.9:0", fin_lag=0.09,
       tails=tail((OVER, lambda p: 0.10 * np.sin(TAU * p) + 0.05 * np.sin(TAU * 2 * p)), lag=0.05))
    # Cammina: un pistone per volta. Si alza piano, resta su, e cade: tutto il castello trema, l'esca dondola, le piastre sobbalzano.
    gait("cammina", 1.5, (0.25, 0.75, 0.0, 0.5), 0.76, 30.0, 14.0, curl=6.0, late=1.5, y=lambda p: 1.6 - 3.6 * thud(p, 4), dive=wave(1.6, 0.18, 2), head=lambda p: 2.6 * thud(p, 4, 5.0) - 1.0, neck=wave(3.0, 0.1, 2),
         shut=lambda p: 0.08 + 0.12 * thud(p, 4), lure1=wave(8.0, 0.0, 4), lure3=wave(12.0, 0.3, 4), fins=lambda p: 0.5 * thud(p, 4, 6.0), tails=tail((OVER, lambda p: 0.12 * np.sin(TAU * (p - 0.1)) + 0.16 * thud(p, 2, 4.0)), lag=0.03))
    # Corre come una locomotiva: i pistoni danno due colpi e una pausa, la corazza rolla, la coda pompa su e giu'.
    gait("corre", 0.56, (0.42, 0.54, 0.0, 0.12), 0.46, 46.0, 13.0, curl=12.0, y=lambda p: -2.0 + 3.6 * np.sin(TAU * (2 * p - 0.3)), dive=lambda p: 2.0 + 3.0 * np.sin(TAU * (p - 0.36)), head=lambda p: 2.0 - 2.6 * np.sin(TAU * (p - 0.3)), neck=lambda p: 9.0 + 5.0 * np.sin(TAU * (2 * p - 0.1)),
         shut=lambda p: 0.35 + 0.15 * np.sin(TAU * (2 * p)), lure1=lambda p: -14.0 + 8.0 * np.sin(TAU * (p - 0.1)), lure3=lambda p: 12.0 * np.sin(TAU * (p - 0.3)), fins=lambda p: 0.3 + 0.3 * np.sin(TAU * (2 * p - 0.2)), fin_lag=0.03, tails=tail((OVER, lambda p: 0.15 + 0.22 * np.sin(TAU * (p - 0.1))), lag=0.03))
    # Il passo della partita: una carica a testa bassa, bocca socchiusa, le piastre piegate dal vento e la coda dritta dietro.
    gait("galoppa", 0.42, (0.36, 0.5, 0.0, 0.14), 0.3, 74.0, (15.0, 17.0), curl=(20.0, 26.0), lift=lambda p: 3.0, y=lambda p: -1.0 + 5.0 * np.sin(TAU * (p - 0.42)), dive=lambda p: 2.0 + 4.0 * np.sin(TAU * (p - 0.2)), head=lambda p: 3.0 - 3.4 * np.sin(TAU * (p - 0.14)), neck=lambda p: 14.0 + 6.0 * np.sin(TAU * (p - 0.3)),
         shut=lambda p: 0.5 + 0.2 * np.sin(TAU * (p - 0.3)), lure1=lambda p: -20.0 + 11.0 * np.sin(TAU * (p - 0.1)), lure2=-12.0, lure3=lambda p: 16.0 * np.sin(TAU * (p - 0.35)), fins=lambda p: -0.35 + 0.25 * np.sin(TAU * (p - 0.2)), fin_lag=0.02, tails=tail((BACK, lambda p: 0.55 + 0.4 * np.sin(TAU * (p - 0.3))), lag=0.03))
    # Il morso: la luce da' due guizzi per attirare... poi si spegne, e nello stesso istante il collo parte e i portoni si chiudono.
    # Il corpo arriva dopo, trascinato dalla testa; la coda frusta indietro. Stringe tre volte, e solo allora la luce si riaccende.
    do("morde", 1.15, (0.34, 0.46, 0.74, 1.04, 0.10, 0.22), x=".16:-10 .32:-22 .41:-23 .47:12 .54:24 .62:20 .74:18 .9:6 1.04:0", y=".16:-6 .32:-12 .4:-11 .44:2 .49:0 .55:-13 .62:-6 .74:-8 1.0:0", rear=".16:3 .32:7 .4:8 .45:9 .5:0", dive=".48:0 .55:9 .62:4 .74:4 .92:0", front=".4:0 .44:.7 .5:.4 .55:0",
       neck=".16:-10 .32:-20 .41:-20 .465:46 .56:38 .62:26 .74:22 1.0:0", nod=".47:0 .56:6 .74:4 .95:0", head=".32:-7 .42:-9 .47:4 .56:9 .62:1 .68:9 .74:2 .8:8 1.0:0", shut=".3:-.25 .435:-.35 .465:1 .58:1.04 .63:.78 .68:1.04 .74:.8 .8:1.04 .95:.2 1.06:0", lid=".3:.45 .43:.2 .47:.8 .74:.6 .9:0",
       lure1=".06:0 .12:-20 .18:4 .25:-22 .31:0 .41:10 .5:-14 .58:12 .7:0", lure2=".34:0 .42:8 .5:-14 .6:6 .7:0", lure3=".1:18 .18:-18 .26:20 .4:10 .5:-30 .6:20 .72:-8 .84:0", light="0:1 .1:1 .12:2 .16:2 .18:1 .23:1 .25:2 .3:2 .32:1 .39:1 .41:0 .86:0 .88:1 .92:1 .94:0 .97:0 .99:1 1.15:1", squash=".53:0 .56:.03 .66:0",
       fins=".3:-.5 .44:-.5 .49:1 .6:.8 .74:.8 .95:0", fn_x=".41:0 .55:20 .76:20 .9:0", fn_y=".41:0 .48:11 .55:0 .76:0 .83:8 .9:0", ff_x=".43:0 .56:16 .86:16 1.0:0", ff_y=".43:0 .5:9 .56:0 .86:0 .93:7 1.0:0", hn_x=".5:0 .58:-7 .76:-7 .9:0",
       tails=tail((OVER, ".18:.35 .34:.6 .42:.6 .5:-.2 .62:.1 .8:0"), (BACK, ".42:0 .52:1.5 .6:.5 .68:1 .85:0")))
    # Il salto: la coda si pianta e fa da molla insieme ai pistoni; in aria la fortezza si chiude, e quello che cade e' un guscio.
    # Resta li' un attimo, sorda; poi zampe e testa tornano fuori.
    do("piomba", 1.4, (0.3, 0.68, 0.88, 1.18), x=".2:-8 .3:-10 .42:0 .68:6 .9:4 1.2:0", y=f".2:-13 .3:-14 .4:4 .52:6 .64:-10 .68:{-d} .73:{-d + 5} .79:{-d} .9:{-d} 1.0:-10 1.1:-13 1.27:0", rear=".2:3 .3:4 .4:12 .52:8 .62:-3 .68:0", head=".28:5 .42:-8 .55:0 .9:0 1.02:-7 1.15:3 1.3:0",
       neck=f".2:-8 .3:-10 .4:10 .46:0 .56:{IN} .92:{IN} 1.06:6 1.16:-4 1.3:0", gate=".46:0 .56:1 .93:1 1.03:0", shut=".25:.4 .38:-.2 .5:1 .93:1 1.04:-.2 1.2:.2 1.35:0", lid=".3:.4 .5:1 1.0:1 1.1:0", eye=".8:0 .81:1 1.0:1", light="0:1 .5:1 .52:0 .78:0 .8:1 .84:1 .86:0 .89:0 .91:1 1.4:1",
       squash=".28:.05 .38:-.02 .65:0 .69:.08 .76:-.01 .82:.03 .9:0", front=".3:0 .37:1 .64:1 .7:0", back=".3:0 .39:1 .64:1 .7:0", fn_y=".4:0 .54:14 .64:14 .7:14 .92:14 1.0:0", ff_y=".4:0 .54:12 .7:12 .93:12 1.03:0", hn_y=".4:0 .54:10 .7:12 .92:12 1.0:0", hf_y=".4:0 .54:10 .7:12 .93:12 1.03:0", ff_x=".4:0 .56:-44 .92:-44 1.05:0", fn_g=".36:0 .44:16 .58:0", hn_g=".36:0 .44:18 .58:0",
       fins=".28:-.4 .38:.6 .5:0 .62:-.9 .69:-.9 .74:1 .9:1 1.1:0", lure1=".3:10 .42:-26 .56:0 .72:24 .84:-8 1.0:-16 1.15:6 1.3:0", lure3=".42:-20 .6:8 .72:26 .86:-10 1.0:0", tails=tail((PROP, ".18:.75 .3:.8 .42:1.05 .56:.2 .68:0"), (BACK, ".5:0 .64:.5 .7:1.4 .78:.8 .92:.9 1.12:0")))
    # La bordata: chiude i portoni e la luce si spegne; dentro sale la pressione, le piastre si aprono a scatti. Poi spalanca tutto,
    # la luce abbaglia e il colpo esce: il castello slitta indietro sui pistoni e la coda si punta a terra per tenerlo.
    do("soffia", 1.15, (0.24, 0.34, 0.5, 0.95), x=".2:6 .3:7 .36:-14 .46:-24 .62:-22 .82:-9 .98:0", y=".12:-5 .24:-13 .3:-14 .36:0 .46:-6 .58:-3 .7:-5 .95:0", kneel=".14:3 .24:6 .3:6 .35:0", rear=".31:0 .36:9 .44:11 .56:6 .66:2 .8:0", front=".31:0 .36:.6 .44:.5 .52:0",
       head=".24:9 .3:10 .355:-10 .44:-12 .48~.62:-7:1.4 .9:0", neck=".24:-24 .3:-26 .355:24 .46:12 .62:8 .9:0", shut=".12:1 .3:1.04 .345:-.35 .62:-.25 .76:.4 .95:0", puff=".24:.03 .3:.036 .36:-.012 .5:0", lid=".12:1 .3:1 .35:0 .62:.2 .8:0", light="0:1 .09:1 .11:0 .32:0 .34:2 .52:2 .54:1 .58:1 .6:2 .66:2 .68:1 1.15:1",
       fins=".1:0 ^.14:.4 ^.22:.75 .3:.8 ^.35:-.4 .5:.1 .7:0", lure1=".2:8 .3:4 .36:-36 .46:-24 .54:-32 .64:-22 .8:-4 .95:0", lure2=".3:0 .37:-22 .62:-14 .85:0", lure3=".3:10 .38:-36 .5:-10 .62:-22 .8:14 .95:0",
       hn_x=".35:0 .46:-18 .66:-18 .82:0", hn_y=".66:0 .74:8 .82:0", hf_x=".36:0 .47:-16 .74:-16 .9:0", hf_y=".74:0 .82:7 .9:0", fn_x=".36:0 .5:-17 .8:-17 .96:0", fn_y=".44:2 .5:0 .8:0 .88:8 .96:0", ff_x=".37:0 .52:-15 .88:-15 1.04:0", ff_y=".45:2 .52:0 .88:0 .96:7 1.04:0", squash=".5:0 .54:.02 .64:0",
       tails=tail((OVER, ".2:.5 .3:.6 .36:0"), (PROP, ".31:0 .42:.95 .64:.9 .85:0"), lag=0.012))
    # Posa l'esca: allunga il collo fino a terra, ci appoggia la mascella aperta e la luce chiama tre volte. Poi si tira indietro
    # piano, e la lascia li' davanti. Vieni, vieni.
    do("posa", 1.15, (0.24, 0.34, 0.5, 0.95), x=".12:4 .24:8 .35:4 .5:-5 .66:-12 .8:-10 1.0:0", y=".12:3 .24:2 .35:-9 .42:-6 .5:-9 .66:-9 .8:-6 1.0:0", rear=".12:0 .24:5 .34:0", kneel=".24:0 .35:7 .5:6 .66:2 .84:0", head=".22:-9 .35:2 .5:2 .66:-2 .8:-6 .98:0", nod=".22:-2 .35:2 .5:2 .66:0",
       neck=".22:-14 .35:30 .5:26 .66:6 .8:-6 .98:0", shut=".22:.6 .34:.05 .5:.05 .66:.0 .8:.4 1.0:0", lid=".3:.4 .66:.5 .85:0", lure1=".22:-26 .34:10 .42:-8 .5:8 .58:-10 .66:-4 .78:-18 .95:0", lure2=".34:8 .46:-10 .54:8 .62:-10 .8:0", lure3=".22:-18 .34:12 .44:-18 .52:18 .6:-18 .68:12 .9:0",
       light="0:1 .2:1 .22:0 .35:0 .37:2 .43:2 .45:1 .49:1 .51:2 .57:2 .59:1 .64:1 .66:2 .74:2 .76:1 1.15:1", fins=".22:.5 .35:-.8 .66:-.6 .9:0", hn_x=".4:0 .52:-12 .78:-12 .92:0", hn_y=".4:0 .46:7 .52:0 .78:0 .85:7 .92:0", fn_x=".52:0 .64:-10 .86:-10 1.0:0", fn_y=".52:0 .58:7 .64:0 .86:0 .93:7 1.0:0",
       tails=tail((OVER, ".22:-.3 .36:.75 .5:.65 .7:.3 .95:0")))
    # Chiama: il faro. Alza l'esca al cielo e la luce lampeggia a colpi regolari, mentre le piastre si aprono una fila per lampo;
    # alla fine i quattro pistoni battono insieme e la coda schiocca a terra.
    do("chiama", 1.3, (0.28, 0.86, 1.1), x=".12:4 .28:-7 .42:-3 .54:-9 .68:-4 .82:-11 .98:4 1.15:0", y=".12:-11 .28:2 .42:-5 .54:3 .68:-5 .82:4 .87:4 .98:-14 1.06:-6 1.2:0", rear=".12:0 .28:7 .42:4 .54:10 .68:6 .82:13 .88:13 .97:0", front=".12:0 .28:.4 .42:.2 .54:.5 .68:.3 .82:.7 .88:.7 .97:0",
       head=".12:8 .28:-9 .42:-1 .54:-12 .68:-3 .82:-15 .98:8 1.1:0", neck=".12:-16 .28:8 .42:2 .54:12 .68:5 .82:18 .98:-10 1.15:0", shut=".1:1 .28:-.2 .42:.3 .54:-.25 .68:.3 .8:-.3 .88:-.3 .97:1 1.1:.5 1.25:0", lid=".28:.8 .84:.9 1.0:0",
       lure1=".12:16 .28:-34 .42:-22 .54:-36 .68:-22 .82:-40 .98:20 1.12:0", lure2=".28:-8 .42:-4 .54:-8 .68:-4 .84:-8 .98:0", lure3=".28:-12 .42:10 .56:-14 .7:10 .84:-14 1.0:24 1.15:0", light="0:1 .1:1 .12:0 .26:0 .28:2 .38:2 .4:0 .52:0 .54:2 .64:2 .66:0 .8:0 .82:2 .96:2 .98:0 1.08:0 1.1:1 1.3:1",
       fins=".12:-.6 ^.28:.4 .4:.35 ^.54:.7 .66:.65 ^.82:1 .94:1 .99:-.4 1.15:0", fin_lag=0.016, squash=".12:.02 .28:0 .95:0 .99:.05 1.08:0", tails=tail((OVER, ".12:-.2 .28:.4 .42:.2 .54:.6 .68:.4 .84:.9 .92:.9 1.0:0"), (FLAT, ".9:0 1.0:1.0 1.08:.75 1.22:0"), lag=0.012))
    # Incita: il muro. Rientra tutto, il secondo bordo scende fino a terra e nel buio resta la luce, che batte il tempo; le piastre
    # si alzano a una a una come paratie, tac tac tac. State dietro di me.
    do("incita", 1.5, (0.2, 0.55), x=".12:-4 .2:-6 1.05:-6 1.3:0", y=f".1:4 .2:{-d} .26:{-d + 3} .32:{-d} 1.08:{-d} 1.2:3 1.3:-4 1.42:0", rear=".1:3 .2:0", neck=f".08:8 .2:{IN} 1.06:{IN} 1.2:10 1.32:-4 1.45:0", gate=".1:0 .22:1.08 .3:.96 .36:1 1.06:1 1.16:0", shut=".08:-.2 .18:1 1.08:1 1.18:-.3 1.4:0", lid=".18:1 1.15:1 1.25:0", eye=".6:0 .61:1 .98:1 .99:0",
       squash=".19:0 .22:.04 .32:0", fn_y=".08:0 .2:14 1.08:14 1.18:0", ff_y=".08:0 .2:12 1.08:12 1.2:0", ff_x=".08:0 .2:-44 1.08:-44 1.2:0", hn_y=".08:0 .2:12 1.08:12 1.18:0", hf_y=".08:0 .2:12 1.08:12 1.2:0",
       fins=".12:-.8 .34:-.8 ^.42:1.1 .5:1 1.06:1 1.3:0", fin_lag=0.085, light="0:1 .16:1 .18:0 .42:0 .44:2 .52:2 .54:0 .6:0 .62:2 .7:2 .72:0 .78:0 .8:2 .92:2 .94:1 1.5:1", lure1=".2:14 .3:-6 .44:-16 .58:4 .64:-14 .76:4 .84:-14 1.0:0 1.18:-22 1.32:8 1.45:0", lure3=".22:20 .34:-10 .46:-14 .6:10 .8:-10 1.0:0",
       tails=tail((OVER, ".2:.1 .36:.55 1.05:.6 1.3:0")))
    # Colpita: i portoni si chiudono da se' e la corazza prende il colpo. Slitta indietro intera, le piastre sbattono, la luce salta.
    do("colpito", 0.72, x=".06:-17 .13:-24 .22:-20 .38:-17 .6:0", y=".06:-4 .14:-2 .24:-13 .32:-10 .42:-11 .62:0", rear=".06:10 .13:12 .2:2 .26:0", kneel=".16:0 .25:8 .32:5 .42:6 .6:0", front=".04:0 .06:.5 .13:.3 .2:0", hn_x=".06:-11 .13:-18 .42:-18 .54:0", hn_y=".42:0 .48:7 .54:0", hf_x=".06:-10 .14:-16 .48:-16 .6:0", hf_y=".48:0 .54:6 .6:0",
       fn_x=".08:-8 .2:-15 .44:-15 .57:0", fn_y=".44:0 .5:8 .57:0", ff_x=".08:-6 .22:-13 .5:-13 .64:0", ff_y=".5:0 .57:7 .64:0", head=".05:-10 .13:-12 .25:10 .33:6 .42:8 .6:0", neck=".06:-20 .13:-28 .25:-20 .42:-18 .6:0", shut=".05:.4 .1:-.3 .2:.1 .25:1 .44:1 .6:.1", lid=".04:1 .34:1 .48:0", squash=".22:0 .26:.035 .36:0",
       fins=".05:1 .12:-.9 .19:.7 .26:-.6 .34:.3 .44:0", fin_lag=0.01, light="0:1 .04:1 .05:2 .09:2 .1:0 .2:0 .22:1 .27:1 .28:0 .36:0 .38:1 .72:1", lure1=".07:-40 .16:-18 .26:28 .36:-12 .48:8 .6:0", lure3=".08:-34 .2:20 .28:-30 .4:20 .54:0", tails=tail((OVER, ".07:.6 .15:-.1 .25:.35 .5:0"), (BACK, ".06:0 .15:1.1 .28:0"), lag=0.014))
    # Schiva? No: chiude. In un attimo testa e zampe sono dentro, il bordo e' a terra e c'e' solo corazza, con la luce spenta nel buio.
    do("schiva", 0.55, (0.13, 0.36), x=".09:-6 .15:-5 .36:-5 .5:0", y=f".09:{-d} .13:{-d + 4} .17:{-d} .34:{-d} .43:2 .5:0", neck=f".08:{IN} .35:{IN} .45:6 .53:0", gate=".03:0 .09:1.08 .13:.94 .17:1 .35:1 .42:0", shut=".06:1 .36:1 .43:-.2 .53:0", lid=".05:1 .4:1 .48:0", eye=".19:0 .2:1 .33:1 .34:0", squash=".08:0 .1:.05 .17:-.01 .22:0",
       fn_y=".08:14 .35:14 .43:0", ff_y=".08:12 .35:12 .44:0", ff_x=".08:-44 .35:-44 .44:0", hn_y=".08:12 .35:12 .43:0", hf_y=".08:12 .35:12 .44:0", fins=".08:-1 .14:-1 .2:-.8 .34:-.8 .42:.5 .52:0", fin_lag=0.006, light="0:1 .05:1 .06:0 .26:0 .28:1 .55:1", lure1=".09:26 .17:-10 .25:8 .34:0 .43:-16 .53:0", lure3=".12:-24 .2:20 .28:-14 .38:8 .5:0",
       tails=tail((FLAT, ".09:.7 .15:.55 .34:.6 .46:0"), lag=0.006))
    # Torna indietro: la coda, puntata a terra, da' lei la spinta, poi atterra sul sedere e la coda batte a terra e frena.
    do("balza", 0.7, (0.42,), x="0:-2 .14:4 .3:9 .42:9 .56:5 .68:0", y="0:-11 .1:1 .18:3 .27:-4 .34:0 .42:-9 .5:-2 .57:-6 .67:0", rear="0:0 .07:6 .15:14 .22:10 .3:0", dive=".28:0 .32:4 .36:9 .39:6 .43:0", head="0:5 .13:-9 .2:-7 .28:9 .35:-4 .44:9 .55:0", neck="0:-14 .14:14 .28:-6 .44:-18 .6:0", shut="0:.5 .14:-.1 .28:1 .36:.7 .43:1 .56:.2", squash="0:.03 .1:-.01 .41:0 .44:.05 .53:0",
       front="0:0 .05:.8 .17:.9 .27:0", back=".27:0 .31:.9 .38:.8 .42:0", fn_x="0:0 .15:9 .27:13 .5:13 .62:0", fn_y=".5:0 .56:6 .62:0", ff_x="0:0 .15:6 .27:10 .54:10 .66:0", ff_y=".54:0 .6:6 .66:0", fins="0:-.4 .14:.8 .3:-.4 .42:-.5 .47:.8 .6:0", fin_lag=0.012, lure1="0:10 .14:-30 .3:24 .37:-14 .46:18 .57:-6 .68:0", lure3="0:0 .16:-24 .31:26 .39:-14 .48:18 .6:-8 .68:0",
       tails=tail((PROP, "0:.7 .06:.75 .14:1.0 .24:.3 .32:0"), (OVER, ".2:0 .3:.6 .38:.5 .44:0"), (FLAT, ".36:0 .44:.85 .52:.5 .64:0"), lag=0.01))
    # A terra: cede una zampa per volta, davanti e poi dietro; il guscio tocca, la mascella resta aperta e molle appoggiata a terra. La
    # luce tremola e si spegne, le piastre si piegano una a una e la coda si stende, segmento per segmento, con l'aculeo per ultimo.
    do("cade", 1.0, (0.35,), x=".08:-9 .2:-6 .36:7 .5:6 .62:3 1.0:3", y=f".08:-2 .2:-5 .35:-14 .4:-12 .5:-13 .61:{-d} .67:{-d + 4} .74:{-d} 1.0:{-d}", rear=".08:5 .16:0", kneel=".1:0 .2:4 .35:9 .4:7 .5:8 .61:0 1.0:0", front=".04:0 .08:.4 .16:0", head=".08:-9 .2:-4 .35:5 .4:2 .5:3 .62:9 .69:5 .78:8 1.0:8", nod=".5:0 .62:4 .7:2 .8:4 1.0:4",
       neck=".08:-14 .2:-4 .35:10 .5:12 .62:24 .7:21 .8:23 1.0:23", shut=".08:.7 .2:.1 .29:.2 .35:.9 .42:.6 .5:.4 .62:.75 .7:.5 .78:.58 1.0:.58", lid=".08:1 .2:.3 .35:.8 .46:.5 .62:1 1.0:1", squash=".34:0 .37:.02 .45:0 .59:0 .63:.06 .72:0",
       fn_x=f".22:0 .35:{r.splay[0]} 1.0:{r.splay[0]}", fn_y=".22:0 .28:6 .35:0", ff_x=f".1:0 .2:{r.splay[1]} 1.0:{r.splay[1]}", ff_y=".1:0 .15:6 .2:0", hn_x=f".5:0 .61:{r.splay[2]} 1.0:{r.splay[2]}", hf_x=f".42:0 .54:{r.splay[3]} 1.0:{r.splay[3]}",
       fins=".08:.6 .2:0 .5:0 .62:.4 .7:-.8 .8:-.7 1.0:-.7", fin_lag=0.03, light="0:1 .05:1 .07:0 .13:0 .15:1 .3:1 .32:0 .36:0 .38:1 .44:1 .46:0 .6:0 .61:2 .64:2 .66:0 .72:0 .74:1 .77:1 .79:0 1.0:0", lure1=".08:-28 .22:-18 .37:22 .46:4 .6:-14 .72:8 .84:14 1.0:14", lure2=".36:12 .5:0 .64:10 .8:18 1.0:18", lure3=".08:-24 .24:-10 .38:-34 .5:-6 .62:-10 .72:8 .84:2 1.0:2",
       tails=tail((OVER, ".08:.5 .2:.2 .36:.5 .48:.4 .6:0"), (FLAT, ".5:0 .7:.97 .78:.82 .88:.9 1.0:.9"), lag=0.02))
    # Si rialza: la luce si riaccende per prima, a singhiozzo, e guarda in giro; poi la coda spinge da dietro e i pistoni tornano su.
    how, _ = parts(1.25, dict(y=".72:0 .84:3 .95:-6 1.05:-1 1.15:0", rear=".5:0 .66:-3 .86:3 .96:0", head=".5:0 .8:-6 .96:4 1.1:0", neck=".4:0 .6:-8 .8:6 .96:-6 1.12:0", shut=".6:.2 .8:0 .96:.8 1.1:0", lure1=".1:0 .24:-20 .4:-6 .54:-24 .74:-8 .98:12 1.12:0", lure3=".1:0 .24:-20 .4:20 .54:-20 .8:0", lid=".1:-.1 .3:-.4 .6:0",
                             fins=".7:0 .86:.4 .97:.9 1.05:.4 1.2:0", squash=".92:0 .96:.02 1.05:0", tails=tail((PROP, ".4:0 .6:.5 .74:.5 .95:0"), lag=0.012)), False)
    made["si_rialza"] = finish(rig_turtle.rise(r, made["cade"], 1.25, (0.3, 0.74), **how), None)
    light = curve(1.25, "0:0 .08:0 .1:1 .14:1 .16:0 .24:0 .26:1 .29:1 .31:0 .36:0 .38:1 1.25:1")
    made["si_rialza"]["tracks"]["show_off.lungo"] = (light < 0.5) * 1.0
    # Stanca: seduta sul ventre, la mascella pende, la luce va e viene e la coda striscia a terra.
    do("stanco", 3.8, loop=True, x="0:0 1.5:0 1.8:3 2.6:2 3.4:0", y="0:-10 .7:-8 1.5:-9 1.75:-15 2.1:-13 2.7:-14 3.3:-9", kneel="0:2 1.5:2 1.75:5 2.7:4 3.3:2", puff=wave(0.014, 0.0, 2), head=wave(2.4, 0.1, 2, 7.0), neck=wave(3.0, 0.2, 2, 8.0), nod=3.0, shut=wave(0.12, 0.2, 2, 0.4), lid="0:.5 1.6:.6 1.9:1 2.2:.5",
       lure1=wave(3.0, 0.0, 1, 9.0), lure3=wave(5.0, 0.2, 1, 4.0), light="0:1 .9:1 .92:0 1.0:0 1.02:1 1.72:1 1.74:0 2.3:0 2.32:1 2.38:1 2.4:0 2.6:0 2.62:1 3.8:1", fins=lambda p: -0.55 + 0.12 * np.sin(TAU * 2 * p), fn_x=4.0, hn_x=-3.0, tails=tail((FLAT, lambda p: 0.8 + 0.06 * np.sin(TAU * p)), lag=0.05))
    # Impaurita: chiusa dentro. Trema il guscio, l'occhio spunta nel buio, guarda, si richiude; la luce e' un filo.
    do("teme", 1.6, loop=True, x=lambda p: -5.0 + 0.5 * np.sin(TAU * 12 * p), y=lambda p: -d + 1.2 * max(np.sin(TAU * (p - 0.1)), 0.0), neck=IN, gate=lambda p: 0.93 + 0.07 * np.cos(TAU * (p - 0.35)), shut=1.0, lid=1.0, eye="0:0 .5:0 .51:1 1.18:1 1.19:0 1.6:0", light="0:0 .4:0 .42:1 1.24:1 1.26:0 1.6:0",
       fn_y=11.0, ff_y=3.0, ff_x=-44.0, hn_y=3.0, hf_y=3.0, fins=lambda p: -0.75 + 0.05 * np.sin(TAU * 12 * p), fin_lag=0.02, lure1=wave(2.5, 0.0, 10, 6.0), lure3=wave(5.0, 0.1, 10), tails=tail((FLAT, lambda p: 0.54 + 0.03 * np.sin(TAU * 6 * p)), lag=0.02))
    # Pronta: immobile, bassa, bocca spalancata oltre il disegno, piastre su e coda arcuata sopra la schiena: l'aculeo fa di no.
    do("pronto", 2.4, loop=True, x="0:-4 .8:-4 1.05:-9 1.9:-9 2.2:-4", y="0:-8 .4:-7 .8:-8 1.05:-11 1.5:-10 1.9:-11 2.2:-8", rear="0:0 .8:0 1.05:3 1.9:3 2.2:0", head=-4.0, neck="0:-6 .8:-6 1.05:-14 1.9:-14 2.2:-6", shut=-0.25, lid=0.3, lure1=lambda p: -12.0 + 9.0 * np.sin(TAU * 2 * p), lure2=wave(8.0, 0.15, 2), lure3=wave(20.0, 0.3, 4), light="0:1 1.1:1 1.12:2 1.8:2 1.82:1 2.4:1",
       fins="0:.6 .8:.6 .9:1 1.9:1 2.2:.6", fin_lag=0.05, fn_x=4.0, hn_x=-5.0, tails=tail((OVER, lambda p: 0.8 + 0.09 * np.sin(TAU * 2 * p) + 0.04 * np.sin(TAU * 6 * p)), lag=0.03))
    # Contenta: batte i portoni due volte, e a ogni colpo le piastre fanno l'onda da davanti a dietro.
    do("esulta", JOY, y=".08:-8 .17:4 .22:4 .29:-7 .37:4 .41:4 .49:-10 .58:0", rear=".08:0 .17:6 .22:6 .29:0 .37:9 .41:8 .49:0", front=".09:0 .17:.6 .22:.6 .28:0 .3:0 .37:.7 .41:.7 .48:0", head=".08:5 .17:-9 .29:7 .37:-11 .49:8 .6:0", neck=".08:-12 .17:12 .29:-12 .37:16 .49:-14 .6:0", shut=".08:1 .17:-.25 .22:-.25 .29:1 .37:-.3 .42:-.3 .49:1 .58:.3",
       fins=".06:-.6 .14:1 .22:.2 .28:-.3 .34:1 .42:.4 .5:-.4 .6:0", fin_lag=0.016, light="0:1 .13:1 .15:2 .24:2 .26:1 .33:1 .35:2 .46:2 .48:1 .66:1", lure1=".08:16 .18:-44 .3:18 .38:-48 .5:16", lure3=".1:20 .2:-40 .31:32 .4:-40 .52:20", squash=".27:0 .3:.02 .36:0 .47:0 .5:.04 .58:0", tails=tail((OVER, ".08:-.2 .18:.7 .29:.1 .38:.85 .5:.1 .6:0")))
    # Trionfa: si alza sui pistoni puntando la coda dietro, il faro abbaglia, tutte le paratie su; pesta; e la seconda volta la coda
    # sferza sopra il guscio e schiocca a terra.
    do("trionfa", TRIUMPH, y=".1:-7 .24:4 .44:4 .53:-9 .62:-2 .78:4 .9:4 .98:-9 1.06:-2", rear=".1:0 .24:9 .44:9 .52:0 .62:0 .78:9 .9:9 .97:0", front=".1:0 .24:.6 .44:.6 .52:0 .62:0 .78:.6 .9:.6 .97:0", head=".1:4 .24:-10 .44:-11 .53:7 .62:0 .78:-11 .9:-12 .98:6", neck=".1:-14 .24:16 .44:18 .53:-10 .62:0 .78:18 .9:20 .98:-10 1.1:0", shut=".1:1 .24:-.3 .44:-.3 .53:1 .64:.6 .78:-.3 .9:-.3 .98:1",
       fins=".1:-.8 ^.22:1 .46:1 .53:-.4 .64:0 ^.76:1.1 .92:1.1 .98:-.3 1.1:0", fin_lag=0.02, light="0:1 .1:1 .12:0 .2:0 .22:2 .48:2 .5:1 .62:1 .64:0 .74:0 .76:2 .96:2 .98:1 1.12:1", lure1=".1:12 .24:-50 .36:-34 .46:-50 .55:18 .78:-50 .88:-36 1.0:18", lure3=".24:-40 .36:10 .46:-40 .56:26 .78:-40 .88:10 1.0:20", squash=".5:0 .54:.045 .62:0 .95:0 .99:.045 1.07:0",
       tails=tail((PROP, ".1:.2 .24:.95 .44:.95 .55:.1 .62:0"), (OVER, ".56:0 .7:.9 .88:1.05 .96:.1 1.02:0"), (FLAT, ".88:0 .98:.95 1.04:.5 1.1:0"), lag=0.01))
    do("sussulta", FLINCH, x=".07:-6 .16:-10 .32:-7 .5:0", y=".06:-4 .14:-12 .22:-8 .3:-11 .5:0", kneel=".06:0 .14:5 .32:3 .48:0", neck=".07:-26 .15:-38 .32:-32 .52:0", head=".07:-5 .15:7 .32:5 .5:0", gate=".06:0 .13:.45 .2:.3 .32:.38 .48:0", shut=".06:.3 .13:1 .34:1 .5:.2", lid=".06:1 .24:1 .36:0", fins=".05:.9 .14:-.8 .32:-.6 .5:0", fin_lag=0.008, light="0:1 .05:1 .06:0 .3:0 .32:1 .6:1",
       lure1=".08:-30 .19:18 .32:-6 .46:0", lure3=".1:26 .22:-18 .36:8 .5:0", tails=tail((OVER, ".08:.6 .2:.3 .34:.35 .52:0"), lag=0.01))
    return made
