"""Drusore, il geode: tutto pietra. Pesa, e la pietra suona: ogni zampa che posa fa vibrare la corona di cristalli, uno dopo
l'altro. Non ha fretta e non arretra. Attacca col peso, si difende abbassando la testa e offrendo la corazza, e quando prende
un colpo stringe gli occhi e aspetta che il suono finisca."""

import numpy as np

import rig_mole
from rig_four import act, curve, gait, rise
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_mole import CRYSTALS, hum, ring, spin
from rig_moves import wave

TAU = 2 * np.pi


def clips(r):
    d = r.down
    made = {"trapana": rig_mole.drill(), "scava": rig_mole.swim()}
    # Lo stesso trapano di Scavino, ma lui guarda dove colpisce: stringe gli occhi mentre spinge.
    for name in ("lid_near", "lid_far"):
        made["trapana"]["tracks"][f"{name}.lungo"] = curve(1.4, ".3:.45 .48:.35 .56:.48 .9:.44 1.1:0")
        made["scava"]["tracks"][f"{name}.lungo"] = curve(0.56, 0.5)

    def do(title, s, beats=None, loop=False, **how):
        made[title] = act(r, s, beats, loop, **how)
        return made[title]

    def pick(foot, *hits, x=16, y=26, back=0.3):
        """La zampa si alza, resta su, e viene giu' come un piccone."""
        fx, fy, fg = ["0:0"], ["0:0"], ["0:0"]
        for t in hits:
            fx += [f"{t - 0.2:.2f}:0", f"{t - 0.08:.2f}:{x}", f"{t:.2f}:{x}", f"{t + back * 0.5:.2f}:{x}", f"{t + back:.2f}:0"]
            fy += [f"{t - 0.2:.2f}:0", f"{t - 0.1:.2f}:{y}", f"{t - 0.06:.2f}:{y}", f"{t:.2f}:0", f"{t + back * 0.5:.2f}:0", f"{t + back * 0.75:.2f}:6", f"{t + back:.2f}:0"]
            fg += [f"{t - 0.2:.2f}:0", f"{t - 0.09:.2f}:-28", f"{t:.2f}:0"]
        return {f"{foot}_x": " ".join(fx), f"{foot}_y": " ".join(fy), f"{foot}_g": " ".join(fg)}

    # Fermo: una montagna che respira. Gli occhi scrutano, i cristalli vibrano a turno, come se passasse una nota da uno all'altro.
    c = do("fermo", 5.2, loop=True, y=wave(0.9, 0.0, 1), puff=wave(0.009, 0.0, 1), head="0:0 1.4:0 1.8:4 2.8:4 3.3:-4 4.2:-4 4.7:0", nod="0:0 1.4:0 1.8:2 2.8:2 3.3:-1 4.7:0", lid="0:.25 1.4:.25 1.5:1 1.6:1 1.72:.1 2.8:.1 3.1:.5 3.3:.1 4.2:.1 4.5:.45 5.0:.25", ruff=wave(3.0, 0.1, 1))
    ring(c, 0.5, 3.4, much=2.0, late=0.16)
    # Cammina: ogni zampa si pianta e la corona suona. Il corpo cade su ogni passo e si rialza con fatica.
    drop = lambda p: np.exp(-6.0 * ((2 * p) % 1.0))
    c = made["cammina"] = gait(r, 1.3, (0.0, 0.5, 0.75, 0.25), 0.74, 42.0, 15.0, curl=(-14.0, 14.0), late=1.4, y=lambda p: 1.0 - 5.0 * drop(p), dive=lambda p: 3.0 * drop(p), head=lambda p: 4.0 * np.exp(-4.0 * ((2 * p - 0.1) % 1.0)) - 1.0, nod=lambda p: 3.0 * np.exp(-4.0 * ((2 * p - 0.08) % 1.0)), squash=lambda p: 0.015 * drop(p), lid=0.2, ruff=lambda p: 7.0 * np.exp(-3.0 * ((2 * p) % 1.0)) * np.sin(TAU * 4 * p))
    for at, name in enumerate(CRYSTALS):
        c["tracks"][f"{name}.giro"] = curve(1.3, lambda p, k=at: 2.2 * np.exp(-5.0 * ((2 * p - 0.05 * k) % 1.0)) * np.sin(TAU * 12 * p) * (1 if k % 2 else -1))
    # Corre: una frana. Le pale davanti insieme, il peso che le schiaccia, e di nuovo.
    c = made["corre"] = gait(r, 0.56, (0.44, 0.52, 0.0, 0.08), 0.46, 50.0, 15.0, curl=(-16.0, 22.0), y=lambda p: -3.0 + 4.0 * np.sin(TAU * (p - 0.1)), dive=lambda p: 3.0 + 5.0 * np.sin(TAU * (p - 0.32)), head=lambda p: 2.0 - 3.0 * np.sin(TAU * (p - 0.26)), nod=lambda p: 3.0 + 3.0 * np.sin(TAU * (p - 0.38)), reach=4.0, lid=0.4, squash=lambda p: 0.02 * np.sin(TAU * (p - 0.72)), ruff=wave(8.0, 0.5, 1))
    hum(c, 1.8, 6)
    # Il passo della partita (in sella): la stessa frana, a valanga, con la trivella in moto.
    c = made["galoppa"] = gait(r, 0.36, (0.38, 0.5, 0.0, 0.1), 0.29, 60.0, (20.0, 20.0), curl=(-20.0, 30.0), lift=lambda p: 4.0, y=lambda p: 5.0 * np.sin(TAU * (p - 0.05)), dive=lambda p: 2.0 + 5.0 * np.sin(TAU * (p - 0.28)), head=lambda p: 2.0 - 5.0 * np.sin(TAU * (p - 0.22)), nod=lambda p: 3.0 + 3.0 * np.sin(TAU * (p - 0.34)), reach=6.0, lid=0.45, squash=lambda p: 0.024 * np.sin(TAU * (p - 0.66)), ruff=wave(8.0, 0.5, 1, -6.0))
    spin(c, 0.0, 0.36, 1 / 0.18)
    hum(c, 2.0, 4)
    # Il salto: si stacca appena. E' il peso che conta: cade in piano, la terra lo restituisce, ricade.
    c = do("piomba", 1.4, (0.3, 0.68, 0.88, 1.18), x=".26:-8 .46:3 .68:8 .9:6 1.2:0", y=".22:-17 .3:-16 .42:6 .56:8 .68:-20 .75:-8 .81:-15 .9:-9 1.02:3 1.18:-10 1.28:0", rear=".3:0 .4:5 .52:0", dive=".5:0 .66:5 .74:0 .82:3 .92:0", head=".26:6 .42:-6 .56:2 .69:9 .78:-3 .86:4 1.05:0", nod=".68:5 .78:0 .84:3 1.0:0", lid=".2:.5 .5:.3 .67:.3 .7:1 .8:.4 1.0:.2 1.2:0", squash=".26:.05 .4:-.02 .66:0 .69:.09 .76:-.01 .82:.04 .9:0", front=".3:0 .37:1 .6:1 .67:.1 .88:.1 .96:1 1.1:1 1.17:0", back=".3:0 .37:1 .6:1 .67:.1 .88:.1 .96:1 1.1:1 1.17:0", fn_x=".32:0 .5:16 .68:20 .9:14 1.08:0", ff_x=".32:0 .5:12 .68:16 .9:12 1.08:0", hn_x=".32:0 .5:-10 .68:-8 1.05:0", fn_g=".34:0 .48:-20 .62:0", ff_g=".34:0 .48:-20 .62:0", hn_g=".34:0 .48:22 .62:0", ruff=".3:6 .46:-12 .7:16 .82:-8 1.0:0")
    spin(c, 0.2, 0.92)
    ring(c, 0.68, 0.81, 1.18, much=4.4, late=0.012)
    # La risonanza: pianta le zampe, la nota sale da un cristallo all'altro, e quando arriva in cima la butta fuori tutta con la fronte.
    c = do("soffia", 1.15, (0.24, 0.34, 0.5, 0.95), x=".22:-14 .28:-15 .35:13 .44:9 .62:10 .8:-2 .94:0", y=".12:-3 .22:-11 .28:-12 .35:-16 .42:-10 .46~.62:-11:1.2:.03 .8:1 .94:0", rear=".08:0 .22:5 .29:6 .34:0", dive=".3:0 .355:9 .46:5 .62:5 .8:0", head=".22:15 .28:17 .345:-9 .42:-3 .46~.62:-4:1.4:.03 .8:3 .94:0", nod=".22:8 .28:8 .35:-2 .62:0", reach=".22:-10 .28:-10 .35:11 .62:7 .85:0", squash=".33:0 .36:.04 .46:0", fn_x=".29:0 .35:12 .66:12 .8:0", fn_y=".29:0 .32:7 .35:0 .66:0 .73:7 .8:0", hn_g=".3:0 .36:12 .6:10 .8:0", puff=".22:.03 .28:.035 .36:-.01 .6:0", lid=".12:.5 .3:.6 .35:.1 .62:.1 .7:.45 .9:0", ruff=".22:-8 .36:16 .5:4 .65:8 .9:0")
    ring(c, 0.02, much=2.4, late=0.04)
    first = {n: np.asarray(c["tracks"][f"{n}.giro"]) for n in CRYSTALS}
    ring(c, 0.34, 0.44, 0.54, much=4.2)
    for n in CRYSTALS:
        c["tracks"][f"{n}.giro"] = c["tracks"][f"{n}.giro"] + first[n]
    # Posa: due picconate. Una pala, l'altra, e la pietra spunta.
    c = do("posa", 1.15, (0.24, 0.34, 0.5, 0.95), x=".24:-4 .34:5 .7:5 .95:0", y=".24:-2 .345:-12 .43:-5 .5:-4 .585:-13 .7:-7 .95:0", rear=".24:3 .3:3 .34:0 .5:2 .58:0", dive=".3:0 .35:5 .45:1 .54:0 .59:6 .72:2 .9:0", head=".22:-4 .345:8 .46:-2 .585:9 .74:2 .95:0", nod=".345:5 .46:1 .585:5 .8:0", lid=".22:.2 .345:.7 .46:.2 .585:.8 .75:.2 .95:0", squash=".33:0 .36:.03 .44:0 .57:0 .6:.04 .7:0", ruff=".3:6 .36:-12 .5:6 .6:-14 .75:4 .95:0", **pick("fn", 0.34, x=28, y=22, back=0.5), **pick("ff", 0.58, x=20, y=22, back=0.36))
    ring(c, 0.34, 0.58, much=3.8)
    # Chiama: pesta alternando le due pale, sempre piu' forte, finche' la terra non risponde e tutta la corona suona insieme.
    c = do("chiama", 1.3, (0.28, 0.86, 1.1), y=".1:-4 .28:-11 .36:-4 .48:-12 .56:-4 .68:-13 .78:-3 .86:0 .98:-17 1.08:-8 1.22:0", dive=".28:4 .36:0 .48:4 .56:0 .68:5 .76:0 .94:0 .985:6 1.1:0", rear=".7:0 .86:7 .93:6 .98:0", head=".28:6 .37:-3 .48:7 .57:-4 .68:8 .86:-10 .98:9 1.12:0", nod=".28:3 .37:0 .48:4 .57:0 .68:4 .84:0 .98:5 1.12:0", lid=".28:.6 .37:.2 .48:.6 .57:.2 .68:.7 .86:0 .98:1 1.08:.3 1.2:0", front=".72:0 .84:1 .92:1 .98:0", squash=".96:0 1.0:.06 1.1:0", fn_y=".08:0 .18:20 .28:0 .5:0 .6:26 .68:0", fn_g=".08:0 .19:-22 .28:0 .5:0 .6:-26 .68:0", ff_y=".28:0 .39:24 .48:0", ff_g=".28:0 .39:-24 .48:0", fn_x=".76:0 .86:14 .98:12 1.18:0", ff_x=".76:0 .86:10 .98:9 1.2:0", ruff=".28:-8 .38:8 .48:-8 .58:8 .68:-10 .86:10 1.0:-16 1.15:0")
    ring(c, 0.28, 0.48, 0.68, 0.98, much=3.6)
    # Incita: un solo colpo di pala, profondo. Poi guarda i compagni e annuisce, una volta.
    c = do("incita", 1.5, (0.2, 0.55), y=".2:-6 .5:-6 .6:0 .72:-14 .82:-7 1.1:-5 1.3:0", rear=".5:0 .62:4 .7:0", dive=".68:0 .73:6 .84:1 1.0:0", head=".2:4 .5:4 .62:-5 .72:7 .84:-7 1.0:-7 1.08:4 1.2:-3 1.35:0", nod=".5:2 .72:5 .84:-1 1.0:-1 1.08:4 1.2:0", lid=".08:1 .14:1 .22:.55 .5:.55 .6:.1 .72:.6 .82:0 1.02:0 1.08:.6 1.2:0", squash=".7:0 .74:.05 .84:0", ruff=".62:8 .74:-14 .9:6 1.08:-6 1.3:0", **pick("fn", 0.72, x=30, y=25, back=0.6))
    spin(c, 0.2, 0.56, 3.0)
    ring(c, 0.72, much=5.0, late=0.03)
    # Colpito: il colpo gli entra tutto. Il busto va indietro, la testa scatta su e sbanda, le zampe si puntano e cedono; poi si
    # rimette sotto il suo peso. Gli occhi si chiudono un attimo solo, la corona trema dopo e a lungo.
    c = do("colpito", 0.8, x=".06:-13 .16:-17 .3:-14 .46:-4 .6:3 .74:0", y=".05:3 .17:-14 .26:-11 .4:-12 .56:1 .7:-2", rear=".05:7 .15:4 .28:0 .6:0", dive=".2:0 .38:4 .54:0", head=".05:-15 .1:-13 .2:11 .3:-6 .42:5 .56:-2 .7:0", nod=".05:-6 .1:-5 .2:7 .3:-1 .42:3 .56:0", reach=".05:-9 .2:-5 .42:-3 .58:3 .72:0", lid=".03:1 .11:1 .17:.5 .5:.42 .66:0", squash=".04:-.02 .17:.05 .28:.02 .4:.03 .56:0", ruff=".06:16 .2:-16 .32:9 .44:-5 .6:0",
           hn_x=".08:0 .19:-11 .46:-11 .62:0", hn_y=".08:0 .13:7 .19:0 .46:0 .54:7 .62:0")
    ring(c, 0.09, 0.2, 0.34, much=6.0, late=0.018)
    # Schiva? Offre la corazza: testa sotto, geode in avanti, e avanza di un palmo dentro il colpo.
    c = do("schiva", 0.55, (0.13, 0.36), x=".08:-3 .13:9 .17:10 .22:2 .34:4 .5:0", y=".06:2 .13:-14 .17:-13 .21:-17 .34:-13 .45:1 .5:0", dive=".05:0 .12:11 .18:11 .22:7 .34:9 .48:0", head=".06:-3 .12:14 .17:14 .21:9 .34:12 .48:0", nod=".09:9 .34:8 .46:0", reach=".09:-12 .34:-11 .46:0", lid=".08:.5 .17:.5 .2:1 .24:.6 .36:.5 .46:0", ruff=".1:-12 .34:-8 .5:0", fn_x=".04:0 .11:9 .36:9 .48:0", fn_y=".04:0 .075:7 .11:0 .36:0 .42:7 .48:0")
    ring(c, 0.19, much=5.0, late=0.01)
    c = do("balza", 0.7, (0.42,), y="0:-16 .12:1 .26:3 .42:-18 .49:-8 .56:-12 .67:0", dive="0:3 .1:0 .36:0 .43:6 .52:0", head="0:6 .16:-4 .43:9 .56:2 .67:0", nod="0:3 .16:0 .43:5 .58:0", lid="0:.5 .3:.3 .43:1 .55:.3 .66:0", squash="0:.05 .14:-.01 .4:0 .43:.08 .5:0", front="0:0 .07:1 .33:1 .41:0", back="0:0 .07:1 .33:1 .41:0", fn_x="0:0 .18:14 .42:14 .62:0", ff_x="0:0 .18:10 .42:10 .62:0", hn_x="0:0 .18:-8 .42:-6 .6:0", ruff="0:-4 .18:8 .45:-14 .6:0")
    ring(c, 0.42, 0.56, much=4.4)
    # A terra: resiste. Una zampa, l'altra, e poi la montagna si siede tutta insieme e i cristalli suonano l'ultima nota.
    c = do("cade", 1.0, (0.35,), x=".08:-5 .3:-2 1.0:-2", y=f".1:-5 .2:-3 .34:-15 .44:-13 .52:-14 .62:{-d - 1} .68:{-d + 2} .75:{-d} 1.0:{-d}", dive=".18:0 .34:7 .44:5 .54:7 .64:0", kneel=".54:0 .64:7 1.0:7", head=".08:-8 .2:-3 .34:6 .46:-7 .56:-5 .68:17 .76:14 .84:17 1.0:17", nod=".34:3 .5:0 .58:0 .68:7 1.0:7", lid=".05:1 .11:.5 .34:.5 .46:.35 .6:.55 .72:.7 .8:1 1.0:1", squash=".6:0 .63:.07 .72:0", fn_x=f".2:0 .34:{r.splay[0]} 1.0:{r.splay[0]}", ff_x=f".4:0 .54:{r.splay[1]} 1.0:{r.splay[1]}", ff_y=".4:0 .47:6 .54:0", hn_x=f".5:0 .62:{r.splay[2]} 1.0:{r.splay[2]}", hf_x=f".5:0 .62:{r.splay[3]} 1.0:{r.splay[3]}", ruff=".08:-10 .34:12 .64:14 .76:4 1.0:6")
    ring(c, 0.05, 0.34, much=3.0)
    first = {n: np.asarray(c["tracks"][f"{n}.giro"]) for n in CRYSTALS}
    ring(c, 0.62, much=4.0, late=0.03)
    for n in CRYSTALS:
        c["tracks"][f"{n}.giro"] = c["tracks"][f"{n}.giro"] + first[n]
    # Si rialza aprendo prima gli occhi, piano; poi una spinta sola, e la pietra ricade al suo posto.
    c = made["si_rialza"] = rise(r, made["cade"], 1.3, (0.36, 0.78), lid=".14:0 .26:-.7 .34:-.5 .5:-.6 .8:0", y=".6:0 .8:5 .94:-9 1.04:-3 1.16:0", dive=".9:0 .95:4 1.05:0", head=".5:0 .74:-7 .94:6 1.1:0", nod=".94:4 1.08:0", squash=".92:0 .96:.05 1.06:0", ruff=".8:8 .96:-12 1.12:0", fn_y=".5:0 .62:14 .72:0", ff_y=".62:0 .74:14 .84:0")
    ring(c, 0.94, much=4.0, late=0.02)
    # Stanco: gli occhi a meta' e la nota scordata. Impaurito non e' la parola: abbassa la fronte e aspetta. Pronto: la corona vibra, gli occhi fissi.
    c = do("stanco", 3.8, loop=True, y=wave(1.8, 0.0, 1, -14.0), puff=wave(0.012, 0.0, 1), head=wave(1.5, 0.1, 1, 6.0), nod=6.0, lid="0:.6 1.6:.7 2.0:1 2.5:1 2.9:.6", ruff=-5.0, fn_x=8.0, hn_x=-5.0)
    ring(c, 1.2, much=1.4, late=0.2)
    hum(do("teme", 1.6, loop=True, y=-14.0, dive=7.0, head=9.0, nod=6.0, reach=-8.0, lid="0:.75 .6:.75 .7:1 .82:.75", ruff=-8.0, fn_x=9.0, ff_x=7.0, hn_x=-6.0), 1.4, 18)
    c = do("pronto", 2.0, loop=True, x=-4.0, y=wave(1.2, 0.0, 1, -11.0), dive=5.0, head=-3.0, nod=4.0, reach=wave(1.5, 0.0, 1, -2.0), lid=wave(0.06, 0.0, 1, 0.4), ruff=6.0, fn_x=9.0, ff_x=7.0, hn_x=-7.0, hf_x=-5.0)
    spin(c, 0.0, 2.0, 3.0)
    hum(c, 1.7, 14)
    # Contento: due colpi di fronte nell'aria e la corona squilla. Quando si vince, tre pestoni sempre piu' pesanti.
    c = do("esulta", JOY, y=".1:-12 .22:0 .32:-13 .42:0 .53:-13", dive=".1:3 .22:-2 .32:4 .42:-2 .53:3", head=".1:6 .22:-9 .32:6 .42:-9 .53:6", nod=".1:3 .22:0 .32:4 .42:0 .53:4", lid=".1:.7 .22:.1 .32:.7 .42:.1 .53:.7", squash=".1:.03 .2:0 .32:.04 .42:0 .53:.04", ruff=".1:-8 .22:10 .33:-10 .43:10 .54:-8")
    ring(c, 0.1, 0.32, 0.53, much=3.8)
    c = do("trionfa", TRIUMPH, y=".08:-6 .2:0 .28:-13 .38:-5 .5:1 .6:-15 .7:-7 .84:3 .97:-20 1.05:-10", rear=".28:0 .44:3 .56:3 .6:0 .7:0 .84:7 .92:7 .97:0", dive=".24:0 .29:4 .38:0 .57:0 .61:5 .7:0 .94:0 .98:7", head=".08:4 .2:-5 .28:6 .48:-7 .6:7 .84:-10 .97:9", lid=".28:.7 .4:.1 .6:.8 .7:.1 .97:1", nod=".28:3 .4:0 .6:4 .7:0 .97:5", squash=".27:0 .3:.03 .38:0 .58:0 .62:.05 .7:0 .95:0 .99:.08", front=".66:0 .8:1 .91:1 .97:0", fn_x=".7:0 .84:14 .97:12", ff_x=".7:0 .84:10 .97:9", fn_y=".08:0 .19:24 .28:0", fn_g=".08:0 .2:-26 .28:0", ff_y=".38:0 .5:30 .6:0", ff_g=".38:0 .51:-30 .6:0", ruff=".2:8 .3:-10 .5:8 .62:-12 .84:10 .99:-16")
    ring(c, 0.28, 0.6, 0.97, much=4.4)
    c = do("sussulta", FLINCH, y=".08:-9 .32:-7 .5:0", dive=".08:5 .3:4 .5:0", head=".08:6 .3:4 .5:0", nod=".08:4 .3:3 .5:0", reach=".08:-6 .3:-4 .5:0", lid=".05:1 .2:1 .3:.5 .46:0", ruff=".07:-12 .3:-6 .5:0")
    ring(c, 0.05, much=3.6, late=0.02)
    return made
