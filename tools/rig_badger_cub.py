"""Demonasso, il cucciolo: una palla con la testa piu' grande del corpo. E' la testa che comanda: parte lei e il resto le corre
dietro, si ferma lei e il resto ci sbatte contro. Si appisola in piedi, saltella a zampe unite, si siede per dare manate, scava
come un cane, e quando cade finisce col sedere per aria."""

import numpy as np

from rig_four import act, digging, gait, one_by_one, rise
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import wave

TAU = 2 * np.pi


def slaps(up, near, far, x=26, y=30, low=3):
    """Manate con le zampe davanti: near e far = quando arriva ogni colpo. La zampa si carica alta e batte giu' in avanti."""
    def one(hits, last):
        fx, fy, fg = [f"{up}:0"], [f"{up}:0"], [f"{up}:0"]
        for t in hits:
            fx += [f"{t - 0.07:.3f}:{x * 0.35:.0f}", f"{t:.3f}:{x}"]
            fy += [f"{t - 0.07:.3f}:{y}", f"{t:.3f}:{low}"]
            fg += [f"{t - 0.07:.3f}:32", f"{t:.3f}:-14"]
        return " ".join(fx + [f"{last}:0"]), " ".join(fy + [f"{last}:0"]), " ".join(fg + [f"{last}:0"])
    end = max(near + far) + 0.2
    made = {}
    for foot, hits in (("fn", near), ("ff", far)):
        made[f"{foot}_x"], made[f"{foot}_y"], made[f"{foot}_g"] = one(hits, f"{end:.3f}")
    return made


def clips(r):
    d = r.down
    made = {}

    def do(title, s, beats=None, loop=False, **how):
        made[title] = act(r, s, beats, loop, **how)

    fur = lambda text: {"ruff": text, "cheek": text}
    # Fermo: gli si chiudono gli occhi, la testa cala, cala... si sveglia di scatto e fa finta di niente.
    do("fermo", 5.0, loop=True, y="0:0 .7:-1.5 1.4:0 2.2:-2 3.05:-5 3.3:2 3.5:0 4.2:-1.5 5.0:0", puff=wave(0.012, 0.0, 3), head="1.0:0 1.6:3 1.9:2 2.5:7 2.7:6 3.05:12 3.3:-8 3.45:-5 3.6:-6 3.75:4 3.9:-5 4.1:0", nod="1.0:0 1.9:2 3.05:8 3.3:-3 3.5:0", reach="1.9:0 3.05:4 3.3:-3 3.5:0", lid="1.0:0 1.5:.5 1.7:.3 2.3:.85 2.5:.7 2.8:1 3.12:1 3.2:0 3.6:0 3.68:1 3.76:0", ruff="3.12:0 3.3:-16 3.45:9 3.6:-6 3.75:6 3.9:-5 4.1:0", cheek="3.12:0 3.3:-12 3.47:8 3.65:-6 3.8:6 4.05:0", beard="3.2:0 3.3:14 3.45:-8 3.7:8 3.85:-6 4.1:0", tail="3.2:0 3.28:26 3.4:-6 3.6:14 3.8:0")
    # Cammina dondolando: la testa va da una parte e il sedere dall'altra.
    made["cammina"] = gait(r, 0.64, (0.0, 0.5, 0.55, 0.05), 0.6, 26.0, 12.0, curl=22.0, y=wave(2.4, 0.05, 2, 0.6), dive=wave(4.0, 0.1, 1), head=wave(6.0, 0.38, 1), nod=wave(2.0, 0.1, 2), ruff=wave(5.0, 0.5, 1), cheek=wave(5.0, 0.55, 1), beard=wave(7.0, 0.3, 2), tail=wave(18.0, 0.2, 2, 6.0))
    # Corre a balzelli: davanti insieme, dietro insieme, e la testa che sobbalza sempre un attimo dopo.
    made["corre"] = gait(r, 0.4, (0.5, 0.56, 0.0, 0.06), 0.38, 50.0, 16.0, curl=30.0, lift=lambda p: 3.0, y=lambda p: 1.0 + 5.0 * np.sin(TAU * (p - 0.12)), dive=lambda p: 7.0 * np.sin(TAU * (p - 0.42)), head=lambda p: 8.0 * np.sin(TAU * (p - 0.62)), nod=lambda p: 4.0 * np.sin(TAU * (p - 0.6)), squash=lambda p: 0.02 * np.sin(TAU * (p - 0.65)), ruff=wave(9.0, 0.9, 1), cheek=wave(8.0, 0.95, 1), beard=wave(10.0, 0.8, 1), tail=wave(16.0, 0.4, 1, 14.0))
    # Il passo della partita: rotola in avanti, testa bassa, le zampe corte che fanno quel che possono. Le orecchie... le guance al vento.
    made["galoppa"] = gait(r, 0.25, (0.46, 0.6, 0.0, 0.12), 0.27, 66.0, (17.0, 17.0), curl=(30.0, 34.0), lift=lambda p: 5.0, y=lambda p: 3.0 + 6.0 * np.sin(TAU * (p - 0.05)), dive=lambda p: 3.0 + 7.0 * np.sin(TAU * (p - 0.36)), head=lambda p: 2.0 + 6.0 * np.sin(TAU * (p - 0.7)), reach=5.0, nod=lambda p: 3.0 * np.sin(TAU * (p - 0.65)), squash=lambda p: 0.022 * np.sin(TAU * (p - 0.6)), ruff=wave(7.0, 0.9, 1, -10.0), cheek=wave(6.0, 0.95, 1, -8.0), beard=wave(8.0, 0.8, 1, 14.0), tail=wave(12.0, 0.4, 1, 20.0))
    # I graffi: si siede sul sedere e tira quattro manate a casaccio, a occhi chiusi; all'ultima si sbilancia in avanti.
    do("morde", 1.15, (0.34, 0.46, 0.74, 1.04, 0.10, 0.22), x=".12:3 .32:-9 .4:-6 .46:10 .54:6 .6:11 .67:7 .74:14 .84:10 1.0:0", y=".1:-8 .3:-3 .76:-3 .84:-9 1.0:0", rear=".12:0 .3:15 .4:14 .47:9 .55:12 .61:9 .68:11 .75:4 .84:0", dive=".75:0 .84:6 .95:0", head=".12:5 .3:-8 .4:-9 .47:5 .54:-5 .6:5 .67:-5 .74:8 .86:9 1.0:0", nod=".4:-2 .47:3 .74:4 .86:5 1.0:0", lid=".3:.3 .42:.9 .72:.9 .86:.3 1.0:0", front=".12:0 .24:1 .72:1 .82:0", squash=".8:0 .85:.03 .95:0",
       ruff=".3:12 .47:-14 .54:8 .6:-12 .67:8 .75:-14 .9:8 1.05:0", cheek=".3:10 .48:-12 .55:8 .62:-10 .69:8 .78:-12 .92:6 1.05:0", tail=".3:-10 .5:18 .6:4 .7:20 .9:0", **slaps(0.2, (0.46, 0.64), (0.55, 0.74)))
    # Il salto: di pancia, a zampe larghe e occhi chiusi. Rimbalza.
    do("piomba", 1.4, (0.3, 0.68, 0.88, 1.18), x=".12:-6 .26:-18 .31:-18 .46:14 .6:24 .68:20 .8:12 .92:8 1.2:0", y=f".14:-10 .24:-15 .3:-14 .4:12 .5:19 .58:13 .68:{-d + 2} .76:-6 .84:{-d + 6} .9:-12 1.03:6 1.18:-10 1.3:0", rear=".26:0 .31:4 .4:20 .48:10 .56:0", dive=".18:3 .28:6 .33:0 .52:0 .62:8 .69:4 .8:0", roll="0:0", head=".12:4 .26:14 .32:8 .42:-16 .52:-13 .62:-6 .69:14 .78:-8 .86:8 1.03:-8 1.2:8 1.35:0", nod=".26:6 .34:0 .68:7 .8:0", reach=".26:-9 .32:-9 .46:12 .6:14 .7:4 .84:0", lid=".3:.3 .5:.9 .78:1 .9:.3 1.05:0", squash=".26:.05 .33:.01 .42:-.08 .58:-.07 .66:-.01 .7:.1 .78:-.03 .85:.05 .95:0 1.2:.03 1.32:0", front=".3:0 .37:1 .6:1 .68:.2 .86:.2 .95:1 1.1:1 1.18:0", back=".32:0 .39:1 .6:1 .68:.2 .86:.2 .96:1 1.1:1 1.18:0",
       fn_x=".3:0 .4:22 .5:40 .6:40 .68:32 .86:26 1.05:4 1.18:0", ff_x=".3:0 .4:16 .5:30 .6:30 .68:24 .86:20 1.05:4 1.18:0", hn_x=".22:0 .32:0 .4:-26 .5:-38 .6:-34 .68:-20 .86:-14 1.06:0", hf_x=".32:0 .4:-22 .5:-32 .6:-28 .68:-16 .86:-12 1.06:0", fn_y=".32:0 .42:22 .52:24 .6:16 .69:0", ff_y=".32:0 .42:20 .52:21 .6:13 .69:0", hn_y=".33:0 .42:4 .54:18 .62:12 .69:0", hf_y=".33:0 .42:4 .54:18 .62:12 .69:0", fn_g=".32:0 .46:-26 .6:-18 .69:0", ff_g=".32:0 .46:-26 .6:-18 .69:0", hn_g=".32:0 .44:48 .6:34 .7:0", hf_g=".32:0 .44:48 .6:34 .7:0", ruff=".28:12 .42:-26 .58:-18 .7:22 .8:-14 .92:8 1.1:0", cheek=".28:12 .43:-24 .58:-16 .72:22 .82:-14 .95:8 1.1:0", beard=".28:-10 .44:22 .6:14 .72:-16 .85:0", tail=".3:-18 .44:30 .6:34 .7:36 .8:-12 .92:22 1.1:0")
    # L'occhio della fronte: chiude i suoi, si gonfia tutto, trema per lo sforzo, e spinge la fronte in avanti. La testa e' tutto quello che ha.
    do("soffia", 1.15, (0.24, 0.34, 0.5, 0.95), x=".22:-6 .28:-6 .35:9 .62:7 .92:0", y=".22:-7 .35:-3 .62:-4 .92:0", rear=".22:5 .35:0", head=".22:-10 .28:-9 .35:14 .4~.62:12:1.2 .92:0", reach=".22:-5 .35:7 .62:5 .9:0", nod=".22:-2 .35:3 .62:3 .9:0", puff=".22:.045 .28:.045 .36:-.01 .62:.015 .9:0", lid=".08:1 .62:1 .72:0 .82:0 .87:1 .93:0", ruff=".1:-6 .24:-24 .36:18 .42:-14 .62:-16 .9:4 1.05:0", cheek=".1:-6 .24:-20 .36:16 .42:-12 .62:-12 .9:0", beard=".24:10 .36:-16 .5:6 .7:0", tail=".24:24 .36:-8 .5:22 .64:18 .95:0")
    # Scava come un cane, con la testa mezza nel buco e il sedere che balla.
    do("posa", 1.15, (0.24, 0.34, 0.5, 0.95), x=".24:3 .72:4 .95:0", y=".2:-6 .34:-7 .42:-4 .5:-8 .58:-4 .66:-8 .8:0", dive=".2:7 .3:10 .42:7 .5:11 .58:7 .66:10 .84:0", head=".2:8 .34:10 .42:6 .5:10 .58:6 .66:10 .78:-8 .86:4 1.0:0", nod=".2:5 .7:6 .82:0", lid=".2:.5 .68:.5 .78:0", beard=".3:-10 .4:8 .5:-10 .6:8 .75:0", ruff=".34:6 .42:-6 .5:6 .58:-6 .66:6 .78:-14 .88:8 1.0:0", tail=".24:20 .32:30 .4:12 .48:30 .56:12 .64:30 .8:0", **digging(0.12, 0.7, 0.86))
    # Chiama: si siede, la testa cade indietro per il peso, e ulula con tutto il corpo che trema. Poi la testa ricade e se lo porta giu'.
    do("chiama", 1.3, (0.28, 0.86, 1.1), x=".12:4 .28:-7 .84:-7 1.0:7 1.2:0", y=".12:-8 .28:-3 .84:-3 1.0:-9 1.1:-4 1.25:0", rear=".12:0 .28:15 .32~.84:16:.8 .98:0", dive=".94:0 1.01:6 1.12:0", head=".12:8 .28:-17 .32~.84:-19:1.2 1.0:12 1.08:5 1.25:0", nod=".12:3 .28:-3 .84:-3 1.0:6 1.15:0", puff=".12:-.01 .3:.03 .84:.02 1.0:0", squash=".97:0 1.01:.04 1.1:0", front=".14:0 .28:.7 .84:.7 .97:0", lid=".12:.6 .26:1 .84:1 1.02:.2 1.15:0", ruff=".28:14 .84:12 1.0:-18 1.12:6 1.25:0", cheek=".28:12 .84:10 1.02:-16 1.14:6 1.25:0", tail=".28:-12 .3~.84:8:8 1.0:26 1.15:0")
    # Incita: non sta nella pelle. Scodinzola con tutto il corpo, poi batte le manine per terra.
    pat = lambda *hits: "0:0 " + " ".join(f"{t - 0.1:.2f}:0 {t - 0.05:.2f}:14 {t:.2f}:0" for t in hits)
    do("incita", 1.5, (0.2, 0.55), x=".2:-2 .28:3 .36:-3 .44:3 .52:-3 .62:0", y=".2:-6 .55:-7 .66:3 .74:-4 .82:3 .9:-4 .98:3 1.06:-5 1.2:0", dive=".2:7 .55:8 .66:-4 .74:4 .82:-4 .9:4 .98:-4 1.06:4 1.2:0", head=".2:-4 .55:-5 .66:-10 .74:4 .82:-10 .9:4 .98:-10 1.06:5 1.2:0", lid=".2:.3 .55:.3 .66:.9 1.06:.9 1.2:0", fn_y=pat(0.74, 0.9, 1.06), ff_y=pat(0.75, 0.91, 1.07), fn_g=".6:0 .69:20 .74:0 .85:20 .9:0 1.01:20 1.06:0", tail=".1~.6:20:22:.05 .66:28 .74:0 .82:28 .9:0 .98:28 1.1:0", ruff=".66:10 .74:-10 .82:10 .9:-10 .98:10 1.06:-10 1.2:0", cheek=".68:10 .76:-10 .84:10 .92:-10 1.0:10 1.08:-10 1.2:0")
    # Colpito: la testata lo mette seduto. Scuote la testa e le guance sbattono.
    do("colpito", 0.74, x=".07:-14 .2:-11 .5:0", y=".07:2 .15:-7 .3:-5 .55:0", rear=".07:14 .18:12 .34:4 .46:0", front=".05:.8 .2:.6 .36:0", head=".06:-16 .16:8 .26:-8 .34:8 .42:-7 .5:5 .62:0", lid=".04:1 .44:1 .56:0", squash=".12:0 .16:.04 .26:0", ruff=".08:-18 .2:14 .28:-14 .36:14 .44:-12 .52:8 .66:0", cheek=".09:-18 .22:16 .3:-16 .38:16 .46:-12 .56:0", beard=".08:16 .22:-16 .3:16 .38:-14 .5:0", tail=".08:30 .2:-8 .4:0")
    # Schiva: si butta a terra e si copre gli occhi con le zampe.
    do("schiva", 0.55, (0.13, 0.36), x=".1:-2 .3:-2 .5:0", y=f".09:{-d + 2} .14:{-d + 6} .3:{-d + 4} .46:0", dive=".08:3 .3:3 .44:0", head=".08:9 .3:8 .44:0", nod=".09:4 .3:4 .42:0", lid=".05:1 .32:1 .42:0", fn_x=".08:26 .3:26 .44:0", fn_y=".08:12 .3:12 .44:0", fn_g=".08:16 .3:16 .44:0", ff_x=".08:12 .3:12 .44:0", ff_y=".08:9 .3:9 .44:0", ff_g=".08:14 .3:14 .44:0", ruff=".08:-18 .3:-14 .48:0", tail=".1:-20 .3:-18 .48:0")
    do("balza", 0.7, (0.42,), y="0:-10 .1:3 .26:5 .42:-12 .5:-2 .58:-7 .68:0", rear="0:0 .12:12 .3:2 .4:0", dive="0:3 .1:0 .38:0 .45:7 .56:0", head="0:8 .14:-10 .32:-4 .45:12 .56:-3 .66:0", squash="0:.04 .12:-.03 .4:0 .44:.07 .52:0", front="0:0 .06:1 .35:1 .42:0", back="0:0 .08:1 .36:1 .42:0", hn_g="0:0 .14:30 .36:0", hf_g="0:0 .14:30 .36:0", fn_x="0:0 .16:8 .42:8 .6:0", ruff="0:0 .14:-14 .34:12 .46:-16 .58:8 .68:0", cheek="0:0 .15:-14 .36:12 .48:-14 .6:6 .68:0", tail="0:-8 .16:26 .44:-8 .58:10 .68:0")
    # Cade di testa: la testa va giu' per prima, tonf, il sedere resta per aria un attimo, e poi si affloscia anche quello.
    do("cade", 1.0, (0.35,), x=".07:-9 .2:4 .36:10 .55:9 .72:14 1.0:14", y=f".07:2 .2:-3 .34:-15 .42:-11 .56:-14 .69:{-d + 3} .75:{-d + 8} .82:{-d + 4} 1.0:{-d + 4}", rear=".07:7 .16:0", dive=".14:0 .34:16 .42:12 .56:15 .69:3 1.0:3", kneel=".5:0 .69:5 1.0:5", front=".03:0 .07:.6 .14:0", head=".07:-14 .2:4 .34:14 .42:5 .56:10 .69:13 .76:8 .83:12 1.0:12", nod=".2:0 .34:10 .42:5 .56:10 .69:12 .76:8 .83:12 1.0:12", reach=".34:3 .69:8 1.0:8", squash=".32:0 .36:.05 .46:0 .66:0 .7:.07 .79:0", lid=".06:1 .16:.4 .32:.6 .38:1 1.0:1",
       fn_x=f".16:0 .32:{r.splay[0]} 1.0:{r.splay[0]}", ff_x=f".18:0 .34:{r.splay[1]} 1.0:{r.splay[1]}", fn_y=".16:0 .24:10 .32:0", hn_x=f".56:0 .69:{r.splay[2]} 1.0:{r.splay[2]}", hf_x=f".56:0 .69:{r.splay[3]} 1.0:{r.splay[3]}", ruff=".08:-18 .3:-14 .38:20 .5:-8 .71:16 .84:4 1.0:4", cheek=".08:-16 .3:-12 .39:20 .52:-8 .73:16 .86:8 1.0:8", beard=".2:0 .34:40 .5:24 .67:60 1.0:60", beard_lungo=".2:0 .34:-.3 .5:-.2 .67:-.5 1.0:-.5", tail=".1:20 .3:24 .5:32 .56:28 .73:-24 .83:-14 1.0:-20")
    # Si rialza dal sedere; la testa e' l'ultima, e pesa: un tentativo, giu', un altro.
    made["si_rialza"] = rise(r, made["cade"], 1.2, (0.12, 0.44), dive=".1:0 .34:14 .62:13 .8:0", head=".3:2 .48:-6 .58:5 .8:-10 .92:5 1.05:0", nod=".3:0 .4:5 .5:0 .6:5 .78:0", y=".34:-4 .62:-6 .82:4 .94:-4 1.05:0", lid=".5:-.2 .7:0 .95:0 1.0:.9 1.06:0", ruff=".8:-10 .9:12 .98:-10 1.08:0", cheek=".8:-10 .92:12 1.0:-8 1.1:0", tail=".3:20 .6:26 .84:-6 1.0:0")
    # Stanco dorme in piedi; impaurito si nasconde dietro le zampe; pronto ha il sedere alto e la coda che va.
    do("stanco", 3.6, loop=True, y=wave(2.0, 0.0, 1, -11.0), puff=wave(0.018, 0.0, 1), head="0:9 1.2:12 2.4:15 ^2.55:5 2.9:9", nod="0:5 2.4:9 ^2.55:3 2.9:5", lid="0:.7 1.4:1 2.45:1 2.55:.3 3.2:.7", ruff=-6.0, tail=-20.0, fn_x=8.0, ff_x=5.0)
    do("teme", 1.2, loop=True, x=lambda p: -5.0 + 0.9 * np.sin(TAU * 14 * p), y=-15.0, head=lambda p: 8.0 + 1.0 * np.sin(TAU * 14 * p), nod=3.0, reach=-4.0, lid="0:.9 .5:.9 .6:.2 .85:.2 .95:.9", ruff=lambda p: -16.0 + 3.0 * np.sin(TAU * 14 * p), cheek=-12.0, tail=-24.0, fn_x=18.0, fn_y=5.0, fn_g=10.0)
    do("pronto", 1.2, loop=True, x=wave(2.5, 0.0, 2, -3.0), y=wave(1.0, 0.0, 4, -9.0), dive=wave(2.0, 0.25, 2, 9.0), head=-7.0, nod=3.0, lid=0.2, ruff=wave(4.0, 0.0, 2, -8.0), tail=wave(24.0, 0.0, 4, 18.0), fn_x=12.0, ff_x=9.0)
    # Contento: rimbalza come una palla. Quando si vince, fa il giro su se stesso con la testa e finisce seduto.
    do("esulta", JOY, y=".08:-9 .19:9 .28:8 .38:-9 .47:3 .56:-5", rear=".08:0 .19:8 .32:0 .47:6 .56:0", head=".08:8 .2:-12 .38:8 .48:-10 .58:4", squash=".08:.03 .19:-.03 .38:.05 .47:0 .56:.03", front=".08:0 .12:1 .32:1 .38:0", back=".08:0 .12:1 .32:1 .38:0", lid=".15:.9 .5:.9 .6:0", fn_g=".1:0 .2:34 .36:0", ff_g=".1:0 .2:34 .36:0", ruff=".1:10 .22:-16 .4:16 .5:-12", cheek=".1:10 .23:-16 .41:16 .52:-12", tail=".08~.6:20:22:.05")
    do("trionfa", TRIUMPH, y=".08:-9 .2:10 .3:9 .42:-10 .52:-4 .62:-3 .95:-3 1.04:-1", rear=".08:0 .2:8 .36:0 .5:0 .62:14 .7:10 .78:15 .86:10 .94:15 1.05:3", head=".08:8 .2:-12 .42:10 .62:-14 .7:4 .78:-14 .86:4 .94:-14 1.05:-2", squash=".2:-.03 .42:.06 .54:0", front=".08:0 .12:1 .34:1 .42:0 .5:0 .6:1 .96:1 1.06:0", back=".08:0 .12:1 .34:1 .42:0", lid=".16:.9 1.0:.9 1.08:0", fn_x=".55:0 .64:10 .72:22 .8:10 .88:22 .96:6 1.06:0", fn_y=".55:0 .64:16 .72:30 .8:16 .88:30 .96:10 1.06:0", ff_x=".55:0 .64:16 .72:6 .8:16 .88:6 1.06:0", ff_y=".55:0 .64:26 .72:12 .8:26 .88:12 1.06:0", ruff=".2:-14 .44:16 .62:12 .7:-12 .78:12 .86:-12 1.0:0", cheek=".2:-14 .45:16 .63:12 .71:-12 .79:12 .87:-12 1.0:0", tail=".1~1.05:20:20:.05")
    # Sussulta: diventa una palla di pelo dritto.
    do("sussulta", FLINCH, x=".06:-7 .3:-5 .5:0", y=".06:7 .14:-6 .32:-4 .5:0", puff=".06:.05 .3:.03 .48:0", head=".06:-10 .2:5 .4:0", lid=".05:0 .1:1 .22:0 .28:1 .36:0", front=".04:.6 .1:0", back=".04:.6 .1:0", ruff=".06:-26 .3:-18 .5:0", cheek=".06:-24 .3:-14 .5:0", beard=".06:20 .3:8 .5:0", tail=".06:36 .3:24 .5:0")
    return one_by_one(made, ["lid_b"], 0.08, skip=("soffia",))
