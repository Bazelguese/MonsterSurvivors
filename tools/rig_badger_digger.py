"""Tessonasso, lo scavatore: basso, largo, col naso sempre per terra. Annusa, segue, scava. Le spalle fanno tutto: a ogni passo
rotolano, a ogni graffio tirano. I suoi occhi in piu' non sbattono mai insieme: un'onda dal muso alla nuca. E quando lo
colpiscono non indietreggia, si rivolta."""

import numpy as np

from rig_four import act, digging, gait, one_by_one, rise
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import wave

TAU = 2 * np.pi


def claw(hits, reach_x=34, high=26, back_x=-12, last=None):
    """L'artigliata: la zampa si alza davanti e strappa verso di se', restando a terra. hits = quando affonda."""
    fx, fy, fg = [], [], []
    for t in hits:
        fx += [f"{t - 0.14:.3f}:0", f"{t - 0.05:.3f}:{reach_x}", f"{t:.3f}:{reach_x - 4}", f"{t + 0.09:.3f}:{back_x}"]
        fy += [f"{t - 0.14:.3f}:0", f"{t - 0.06:.3f}:{high}", f"{t:.3f}:0", f"{t + 0.09:.3f}:0"]
        fg += [f"{t - 0.14:.3f}:0", f"{t - 0.07:.3f}:-26", f"{t:.3f}:-4", f"{t + 0.09:.3f}:14"]
    end = last or hits[-1] + 0.26
    fy += [f"{end - 0.07:.3f}:7"]
    return tuple(" ".join(v + [f"{end:.3f}:0"]) for v in (fx, fy, fg))


def clips(r):
    d = r.down
    made = {}

    def do(title, s, beats=None, loop=False, **how):
        made[title] = act(r, s, beats, loop, **how)

    def paws(near=None, far=None):
        out = {}
        for foot, got in (("fn", near), ("ff", far)):
            if got:
                out[f"{foot}_x"], out[f"{foot}_y"], out[f"{foot}_g"] = got
        return out

    # Fermo: naso a terra, fiuta a colpetti, segue l'odore da una parte all'altra; gli occhi si chiudono uno dopo l'altro.
    do("fermo", 5.0, loop=True, y=wave(1.0, 0.0, 2), puff=wave(0.012, 0.05, 2), nod="0:3 .5:6 1.6:6 2.2:2 2.7:2 3.3:7 4.3:7", head="0:3 .5:7 .62:4 .74:7 .86:4 .98:7 1.5:5 2.1:-6 2.8:-7 3.3:6 3.42:3 3.54:6 3.66:3 3.78:6 4.4:5", reach="0:0 .6:4 1.6:-3 2.2:0 3.3:5 4.3:1", jaw="2.2:0 2.4:4 2.8:4 3.0:0", ears="1.9:0 2.05:-14 2.2:4 2.4:-10 2.8:0 4.0:0 4.1:12 4.25:0", lid="1.7:0 1.8:1 1.92:1 2.04:0 3.9:0 4.0:1 4.1:1 4.22:0", ruff=wave(3.0, 0.1, 2), tail="2.0:0 2.2:14 2.6:4 3.2:0")
    # Cammina: la spalla rotola giu' a ogni passo e il naso spazza il terreno di qua e di la'.
    made["cammina"] = gait(r, 0.96, (0.25, 0.75, 0.0, 0.5), 0.66, 40.0, 13.0, curl=(-12.0, 20.0), y=wave(2.6, 0.02, 2, 0.4), dive=wave(3.4, 0.14, 2, 1.5), head=lambda p: 5.0 + 4.0 * np.sin(TAU * (p - 0.1)) + 2.0 * np.sin(TAU * (4 * p)), nod=wave(3.0, 0.1, 2, 5.0), reach=wave(4.0, 0.3, 1, 3.0), ears=wave(5.0, 0.4, 2), ruff=wave(5.0, 0.3, 2), tail=wave(8.0, 0.0, 1, 4.0))
    # Corre come un orso: davanti e dietro dello stesso lato quasi insieme, il corpo che ondeggia pesante.
    made["corre"] = gait(r, 0.52, (0.12, 0.62, 0.0, 0.5), 0.46, 60.0, 16.0, curl=(16.0, 28.0), y=lambda p: 4.4 * np.sin(TAU * (2 * p - 0.3)), dive=lambda p: 3.0 + 3.0 * np.sin(TAU * (2 * p - 0.05)), head=lambda p: 3.0 + 4.0 * np.sin(TAU * (2 * p - 0.5)), nod=lambda p: 4.0 + 2.0 * np.sin(TAU * (2 * p - 0.4)), reach=5.0, jaw=wave(3.0, 0.2, 2, 4.0), ears=wave(8.0, 0.6, 2, -12.0), ruff=wave(8.0, 0.4, 2), tail=wave(8.0, 0.2, 2, 14.0), squash=lambda p: 0.014 * np.sin(TAU * (2 * p - 0.8)))
    # Il passo della partita: il galoppo a dondolo del ghiottone. Le due davanti affondano gli artigli e tirano, le due dietro scavalcano.
    made["galoppa"] = gait(r, 0.33, (0.42, 0.52, 0.0, 0.09), 0.27, 78.0, (20.0, 22.0), curl=(22.0, 38.0), lift=lambda p: 5.0, y=lambda p: 2.0 + 6.0 * np.sin(TAU * (p - 0.06)), dive=lambda p: 3.0 + 10.0 * np.sin(TAU * (p - 0.3)), head=lambda p: 3.0 - 9.0 * np.sin(TAU * (p - 0.24)), nod=lambda p: 3.0 + 4.0 * np.sin(TAU * (p - 0.35)), reach=6.0, jaw=wave(4.0, 0.2, 1, 7.0), ears=wave(8.0, 0.7, 1, -18.0), ruff=wave(9.0, 0.6, 1, -6.0), tail=wave(12.0, 0.5, 1, 18.0), squash=lambda p: 0.02 * np.sin(TAU * (p - 0.7)))
    # Sbrana: tre artigliate una sull'altra, avanzando, il muso che segue ogni strappo. Prima il piu' forte.
    near, far = claw((0.46, 0.7), 36, 34, -14, 1.0), claw((0.58,), 32, 28, -12, 0.94)
    do("morde", 1.15, (0.34, 0.46, 0.74, 1.04, 0.10, 0.22), x=".2:-8 .34:-12 .46:12 .54:6 .59:14 .66:9 .71:17 .82:8 1.0:0", y=".2:-6 .32:-4 .4:4 .47:-10 .54:-5 .59:-10 .65:-5 .71:-11 .86:-4 1.0:0", rear=".2:0 .34:7 .41:6 .46:0", dive=".42:0 .47:7 .53:2 .59:7 .65:2 .71:8 .85:0", head=".2:5 .34:-8 .41:-6 .47:11 .53:-5 .59:10 .65:-5 .71:13 .84:3 1.0:0", nod=".34:-2 .47:5 .54:0 .59:5 .66:0 .71:6 .9:0", reach=".34:-5 .47:8 .71:9 .95:0", jaw=".2:0 .34:10 .45:15 .5:2 .57:14 .62:2 .69:15 .75:3 .95:0", ears=".25:-20 .8:-20 1.0:4 1.1:0", lid=".3:.35 .74:.35 .9:0", ruff=".34:10 .48:-14 .54:6 .6:-12 .66:6 .72:-14 .9:4 1.05:0", tail=".34:-10 .48:20 .6:8 .72:22 .95:0", **paws(near, far))
    # Il salto: si alza sulle zampe dietro (un assaggio di quello che diventera') e cala tutti e due gli artigli insieme, poi strappa.
    do("piomba", 1.4, (0.3, 0.68, 0.88, 1.18), x=".24:-10 .45:4 .68:10 .8:3 .9:2 1.2:0", y=".24:-12 .3:-10 .42:6 .58:8 .69:-12 .76:-7 .88:-8 1.02:4 1.18:-8 1.3:0", rear=".3:0 .44:26 .56:30 .68:0", dive=".64:0 .7:10 .8:3 .88:3 1.0:0", head=".24:6 .44:-10 .58:-8 .69:14 .78:3 .88:5 1.05:-3 1.2:4 1.32:0", nod=".68:5 .82:1 1.05:0", jaw=".4:6 .6:16 .7:3 .84:8 1.0:0", squash=".25:.04 .42:-.03 .66:0 .7:.07 .8:0", ears=".3:-22 .9:-20 1.1:0", front=".28:0 .36:1 .62:1 .69:.1 .9:.1 .97:1 1.1:1 1.18:0", back=".32:0 .4:1 .62:1 .7:.2 .9:.2 .97:1 1.1:1 1.17:0",
       fn_x=".32:0 .46:6 .58:20 .69:30 .86:2 1.02:0", ff_x=".32:0 .46:4 .58:16 .7:24 .88:2 1.04:0", fn_y=".32:0 .46:20 .58:30 .69:0", ff_y=".32:0 .46:22 .58:32 .7:0", fn_g=".32:0 .46:34 .58:-24 .69:-4 .86:7 1.0:0", ff_g=".32:0 .46:34 .58:-24 .7:-4 .88:7 1.02:0", hn_g=".34:0 .46:22 .62:10 .72:0", hf_g=".34:0 .46:22 .62:10 .72:0", lid=".3:.3 .68:.3 .74:0", ruff=".3:10 .5:-12 .7:16 .82:-10 1.0:0", tail=".3:-14 .45:22 .7:28 .85:0 1.0:14 1.2:0")
    # Il lancio, com'e' scritto nella sua scheda: chiude gli occhi uno dopo l'altro, pesta una zampa a terra, e si spalancano tutti insieme.
    do("soffia", 1.15, (0.24, 0.34, 0.5, 0.95), x=".22:-7 .34:7 .62:5 .95:0", y=".2:1 .28:3 .345:-11 .44:-6 .62:-7 .92:0", rear=".2:7 .28:9 .345:0", dive=".3:0 .35:7 .46:3 .62:4 .9:0", head=".2:9 .28:8 .35:-5 .4~.62:-6:.9 .92:0", nod=".2:4 .28:4 .36:0", reach=".22:-4 .35:6 .62:4 .9:0", jaw=".26:0 .35:12 .6:10 .75:0", squash=".33:0 .36:.04 .45:0", front=".1:0 .2:.4 .28:.4 .34:0", fn_x=".08:0 .22:20 .28:24 .345:20 .7:20 .86:0", fn_y=".08:0 .2:40 .28:44 .345:0 .7:0 .78:8 .86:0", fn_g=".08:0 .22:30 .28:-20 .345:0", lid=".06:1 .325:1 .35:-.05 .7:-.05 .8:0", ears=".22:-16 .36:14 .6:10 .8:0", ruff=".24:12 .36:-20 .44:8 .56:-6 .7:0", tail=".24:-10 .36:28 .48:8 .62:20 .9:0")
    # Scava la fossa: artigli, terra che vola dietro, e il muso che ci entra. Poi guarda dentro.
    do("posa", 1.15, (0.24, 0.34, 0.5, 0.95), x=".2:4 .34:6 .7:7 .95:0", y=".2:-8 .3:-12 .38:-8 .46:-13 .54:-8 .62:-13 .72:-6 .92:0", dive=".2:6 .3:10 .38:7 .46:11 .54:7 .62:11 .76:3 .92:0", head=".2:9 .3:13 .38:8 .46:13 .54:8 .62:13 .74:4 .8:9 .95:0", nod=".2:7 .3:9 .62:9 .8:5 .95:0", jaw=".3:3 .7:3 .85:0", ears=".2:-22 .64:-22 .74:10 .9:0", lid=".2:.6 .64:.6 .74:0", ruff=".3:8 .38:-8 .46:8 .54:-8 .62:8 .8:0", tail=".2:16 .3:26 .38:10 .46:26 .54:10 .62:26 .85:0", hn_x=".02:0 .14:-14 .74:-14 .92:0", hn_y=".02:0 .08:7 .14:0 .74:0 .83:7 .92:0", **digging(0.12, 0.72, 0.9, x=28, y=20, step=0.1))
    # Chiama: si drizza sulle zampe dietro e ruggisce piegato in avanti, dal profondo; ripiomba con gli artigli.
    do("chiama", 1.3, (0.28, 0.86, 1.1), x=".12:4 .28:-12 .84:-10 .98:6 1.15:0", y=".1:-10 .28:2 .84:2 .97:-12 1.06:-4 1.2:0", rear=".1:0 .28:24 .55:27 .84:25 .97:0", dive=".94:0 .98:7 1.1:0", head=".1:8 .28:14 .34:6 .4~.82:3:1.6 .97:10 1.1:0", nod=".1:4 .28:0", reach=".28:2 .4:8 .82:9 .97:2 1.1:0", jaw=".12:0 .3:8 .38:17 .5:13 .6:18 .72:13 .82:16 .97:2 1.1:0", puff=".28:.04 .5:.01 .84:0", squash=".95:0 .985:.06 1.08:0", front=".12:0 .24:1 .88:1 .97:0", fn_x=".14:0 .3:10 .5:16 .84:12 .97:12 1.15:0", fn_y=".14:0 .3:6 .5:12 .84:8 .97:0", fn_g=".14:0 .3:30 .84:30 .97:0", ff_x=".14:0 .3:6 .55:12 .84:8 .98:8 1.17:0", ff_y=".14:0 .3:10 .55:4 .84:10 .98:0", ff_g=".14:0 .3:30 .84:30 .98:0", ears=".28:-24 .84:-24 1.05:6 1.15:0", lid=".12:.5 .3:.6 .84:.5 1.0:0", ruff=".28:-10 .4~.82:-14:4:.06 .98:16 1.12:0", tail=".28:-20 .84:-16 .99:24 1.15:0")
    # Incita: si affila gli artigli. Una zampa, l'altra, due strappi lunghi sul terreno, e un ringhio ai compagni.
    do("incita", 1.5, (0.2, 0.55), y=".2:-5 .55:-6 .68:-9 .78:-4 .9:-9 1.02:-3 1.2:0", dive=".2:4 .55:4 .68:7 .78:3 .9:7 1.0:0", head=".2:9 .55:10 .68:6 .78:10 .9:6 1.04:-10 1.1:-7 1.16:-10 1.35:0", nod=".2:6 .9:6 1.04:-2 1.2:0", jaw="1.0:0 1.06:13 1.22:11 1.35:0", ears=".2:-10 .9:-14 1.05:12 1.3:0", lid=".2:.4 .9:.4 1.0:0", ruff=".7:-8 .8:6 .92:-8 1.05:12 1.2:-4 1.35:0", tail=".68:10 .8:0 .9:10 1.05:22 1.15:4 1.25:16 1.4:0", **paws(claw((0.68,), 34, 24, -16, 1.12), claw((0.9,), 30, 22, -14, 1.3)))
    # Colpito: gira il muso col colpo, e un attimo dopo e' gia' tornato addosso a chi e' stato, coi denti fuori.
    do("colpito", 0.7, x=".06:-9 .14:-10 .24:10 .36:7 .55:0", y=".06:-4 .16:-8 .24:-3 .36:-6 .55:0", rear=".06:3 .16:0", dive=".2:0 .26:4 .4:2 .55:0", head=".06:-14 .15:9 .24:-10 .32:-4 .4:-8 .58:0", nod=".06:-2 .15:6 .24:0", reach=".06:-6 .15:-4 .24:12 .38:9 .55:0", jaw=".06:4 .16:0 .24:16 .42:13 .55:0", lid=".04:1 .16:1 .22:.2 .5:.2 .6:0", ears=".07:-26 .42:-24 .6:0", ruff=".08:-18 .2:12 .27:-16 .4:0", tail=".08:20 .2:-8 .28:24 .46:0")
    # Schiva passando sotto: si schiaccia a terra e striscia avanti di spalle.
    do("schiva", 0.55, (0.13, 0.36), x=".1:-6 .2:4 .32:8 .5:0", y=f".09:{-d + 12} .3:{-d + 10} .46:0", kneel=".09:3 .3:2 .44:0", head=".08:9 .3:5 .46:0", nod=".09:4 .3:4 .45:0", lid=".07:.6 .3:.4 .42:0", ears=".07:-26 .34:-24 .5:0", fn_x=".06:0 .12:20 .34:20 .46:0", fn_y=".06:0 .09:7 .12:0 .36:0 .41:6 .46:0", ff_x=".1:0 .18:20 .36:20 .5:0", ff_y=".1:0 .14:7 .18:0 .4:0 .45:6 .5:0", hn_x=".06:0 .12:-12 .34:-12 .48:0", ruff=".1:-14 .3:-10 .5:0", tail=".1:-16 .3:-10 .5:0")
    do("balza", 0.7, (0.42,), y="0:-13 .1:4 .26:5 .42:-14 .5:-6 .58:-3 .68:0", rear="0:0 .12:14 .28:4 .38:0", dive="0:4 .08:0 .34:0 .43:9 .54:2 .64:0", head="0:7 .14:-8 .3:0 .44:9 .56:2 .68:0", nod="0:3 .15:0 .44:5 .6:0", jaw="0:0 .15:7 .42:2 .55:0", squash="0:.04 .12:-.03 .4:0 .44:.06 .54:0", front="0:0 .05:1 .33:1 .42:0", back="0:0 .08:1 .36:1 .43:0", fn_x="0:0 .16:14 .42:18 .62:0", ff_x="0:0 .16:10 .42:13 .62:0", fn_g="0:0 .16:26 .36:-10 .42:0", ff_g="0:0 .16:26 .36:-10 .42:0", hn_g="0:0 .14:34 .36:0", hf_g="0:0 .14:34 .36:0", ears="0:-10 .2:-22 .5:-6 .66:0", ruff="0:0 .15:-12 .46:14 .6:0", tail="0:-10 .16:20 .45:22 .6:0")
    # Cade di muso: cedono le spalle, il mento ara la terra, poi si posa il resto. Gli occhi si spengono uno per uno.
    do("cade", 1.0, (0.35,), x=".07:-7 .2:0 .36:7 .6:9 1.0:9", y=f".1:-3 .22:-6 .36:-20 .46:-22 .64:{-d - 1} .72:{-d + 2} .8:{-d} 1.0:{-d}", dive=".14:0 .36:12 .48:11 .64:0", head=".07:-9 .2:5 .36:3 .46:-4 .6:3 .7:0 .8:2 1.0:2", nod=".2:3 .36:4 .5:0", jaw=".07:12 .2:4 .36:10 .42:0 .7:4 1.0:4", lid=".06:.7 .16:.2 .42:.5 .56:1 1.0:1", squash=".33:0 .37:.03 .48:0 .62:0 .66:.05 .74:0", ears=".08:-24 .4:-20 .66:-28 1.0:-26",
       fn_x=f".14:0 .32:{r.splay[0]} 1.0:{r.splay[0]}", ff_x=f".14:0 .32:{r.splay[1]} 1.0:{r.splay[1]}", hn_x=f".46:0 .62:{r.splay[2]} 1.0:{r.splay[2]}", hf_x=f".46:0 .62:{r.splay[3]} 1.0:{r.splay[3]}", ruff=".08:-16 .36:12 .5:-4 .66:10 .8:4 1.0:4", tail=".1:14 .36:18 .5:26 .68:18 .78:36 .9:30 1.0:32")
    # Si rialza tirandosi su con gli artigli piantati davanti, poi si scrolla la terra dalla schiena.
    made["si_rialza"] = rise(r, made["cade"], 1.25, (0.14, 0.5), y=".3:3 .5:-6 .7:3 .84:-4 1.0:0", rear=".2:0 .44:6 .66:0", x=".3:4 .5:-6 .75:0", head=".3:-8 .5:6 .7:3 .76:-6 .82:6 .88:-6 .94:5 1.0:-3 1.1:0", ears=".7:0 .78:-16 .84:14 .9:-14 .96:10 1.08:0", ruff=".7:0 .78:16 .84:-16 .9:16 .96:-12 1.08:0", jaw=".3:5 .5:0", lid=".4:-.2 .6:0", tail=".5:10 .74:-10 .82:16 .9:-10 1.0:10 1.12:0")
    # Stanco ansima col muso a terra; impaurito soffia e mostra gli artigli; pronto raspa e ringhia.
    do("stanco", 2.6, loop=True, y=wave(2.6, 0.0, 2, -19.0), puff=wave(0.02, 0.0, 2), dive=4.0, head=wave(2.2, 0.1, 2, 8.0), nod=6.0, jaw=wave(3.0, 0.1, 2, 7.0), lid="0:.5 1.0:.5 1.2:1 1.45:.5", ears=-16.0, tail=-14.0, fn_x=10.0, ff_x=6.0, hn_x=-6.0)
    do("teme", 1.4, loop=True, x=lambda p: -8.0 + 0.7 * np.sin(TAU * 14 * p), y=-12.0, rear=4.0, head=lambda p: -6.0 + 0.8 * np.sin(TAU * 14 * p), reach=-6.0, jaw=wave(2.0, 0.0, 3, 11.0), lid="0:.1 .6:.1 .7:.8 .8:.1", ears=-28.0, ruff=lambda p: -14.0 + 3.0 * np.sin(TAU * 14 * p), tail=-22.0, fn_x=-6.0, hn_x=-8.0)
    do("pronto", 1.6, loop=True, x=-5.0, y=wave(1.2, 0.0, 2, -12.0), dive=7.0, head=wave(1.5, 0.2, 2, -3.0), nod=6.0, reach=3.0, jaw=wave(2.0, 0.0, 4, 6.0), lid=0.3, ears=-18.0, ruff=wave(4.0, 0.0, 4, -8.0), tail=wave(8.0, 0.0, 2, 18.0), fn_x="0:14 .4:14 .55:26 .62:26 .78:4 .95:4 1.1:14", fn_y="0:0 .4:0 .48:12 .57:0 1.0:0 1.05:4 1.1:0", ff_x=10.0, hn_x=-12.0, hf_x=-8.0)
    # Contento: due pestoni e uno sbuffo. Quando si vince si drizza in piedi, artigli al cielo, due volte.
    do("esulta", JOY, x=".1:-4 .22:4 .4:0", y=".1:-9 .2:4 .27:-9 .36:4 .44:-9 .55:-2", rear=".1:2 .2:9 .27:0 .36:9 .44:0", dive=".27:0 .3:4 .36:0 .44:0 .47:4 .56:0", head=".1:6 .2:-9 .28:6 .36:-9 .45:7 .56:0", jaw=".12:0 .2:10 .28:2 .36:12 .5:4 .6:0", front=".1:0 .15:.6 .22:.6 .27:0 .31:.6 .38:.6 .44:0", fn_y=".1:0 .2:16 .27:0", ff_y=".27:0 .37:16 .44:0", ears=".1:-12 .22:10 .3:-10 .4:10 .55:0", ruff=".1:8 .2:-12 .3:12 .4:-10 .55:0", tail=".1:-8 .2:20 .28:4 .37:22 .46:4 .56:14")
    do("trionfa", TRIUMPH, x=".1:4 .26:-10 .5:-8 .6:4 .78:-10 .92:-8 1.0:2", y=".1:-12 .26:2 .46:3 .56:-12 .64:-6 .78:3 .92:3 1.0:-10", rear=".1:0 .26:26 .46:28 .56:0 .64:2 .78:28 .92:30 1.0:4", dive=".54:0 .58:6 .66:0", head=".1:7 .26:-4 .46:-8 .57:9 .78:-6 .92:-10 1.0:5", jaw=".2:4 .3:16 .46:14 .56:2 .74:6 .82:17 .94:14 1.02:0", front=".1:0 .2:1 .48:1 .56:0 .64:0 .74:1 .94:1 1.02:0", fn_x=".12:0 .28:16 .46:22 .56:14 .66:10 .8:16 .92:22 1.02:8", fn_y=".12:0 .28:26 .46:34 .56:0 .66:0 .8:28 .92:36 1.02:0", fn_g=".12:0 .28:40 .46:30 .56:0 .66:0 .8:40 .92:30 1.02:0", ff_x=".12:0 .3:12 .46:16 .57:10 .66:8 .82:12 .92:16 1.02:6", ff_y=".12:0 .3:28 .46:36 .57:0 .66:0 .82:30 .92:38 1.02:0", ff_g=".12:0 .3:40 .46:30 .57:0 .66:0 .82:40 .92:30 1.02:0", squash=".54:0 .58:.05 .66:0", ears=".26:-20 .5:-18 .6:8 .78:-20 .94:-18 1.05:0", ruff=".26:-12 .46:-10 .58:16 .78:-12 .94:-10 1.03:12", tail=".26:-20 .46:-14 .58:24 .78:-20 .92:-14 1.02:20")
    do("sussulta", FLINCH, x=".07:-7 .3:-5 .5:0", y=".07:-10 .3:-8 .5:0", head=".07:-8 .2:-5 .5:0", reach=".07:-6 .3:-4 .5:0", jaw=".06:9 .34:8 .5:0", ears=".06:-30 .34:-24 .5:0", lid=".05:-.05 .3:-.05 .4:0 .44:1 .5:0", ruff=".06:-22 .3:-14 .5:0", tail=".07:26 .3:14 .5:0", puff=".06:.025 .3:.01 .5:0")
    return one_by_one(made, ["lid_far", "lid_b", "lid_c"], 0.09, skip=("soffia", "sussulta"))
