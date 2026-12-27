"""Magnetorpio: una calamita con le zampe. Fra chele, corpo e coda c'e' sempre qualcosa che tira: le cose si avvicinano piano,
tremano, e poi si attaccano di colpo, TAC. Staccarle e' una fatica. Le zampe si incollano a terra e si strappano via una per
volta. Quando colpisce e' tutto il corpo che si chiude: le due chele e la coda insieme, sullo stesso punto."""

import numpy as np

from rig_four import TAU, book, follow, gait, layers, rise
from rig_moves import wave

OVER = {"t1": 52.0, "t2": 34.0, "t3": 26.0}      # 1 = il grappolo della coda e' davanti al muso
BACK = {"t1": -8.0, "t2": -14.0, "t3": -20.0}    # 1 = caricata indietro
LIMP = {"t1": -34.0, "t2": -48.0, "t3": -24.0}   # 1 = a terra, dietro
WIDE = {"kn1": -24.0, "kn2": -30.0, "kf1": -18.0, "kf2": -26.0}    # 1 = le chele larghe e alte
SHUT = {"kn1": 10.0, "kn2": 18.0, "kf1": 6.0, "kf2": -14.0}        # 1 = le chele attaccate una all'altra


def clips(r):
    d = r.down
    a, b, e, g = r.splay                 # dove finiscono le zampe quando si apre: fn, ff, hn, hf (che non ha)
    made, do = book(r)
    pull = lambda v: 0.5 - 0.5 * np.cos(TAU * v)
    # Fermo: coda e chela si cercano. Si avvicinano, tremano, quasi si toccano... e lui le strappa via con uno scossone.
    do("fermo", 4.6, loop=True, y=wave(1.0, 0.0, 2), squash=wave(0.008, 0.1, 2), lid="0:0 .9:0 .96:1 1.03:0 2.3:.4 2.9:.5 3.06:1 3.14:0", head="0:0 1.0:2 2.8:7 3.08:-9 3.3:2 3.6:0", reach="2.8:2 3.08:-4 3.4:0", x="2.8:1.5 3.08:-3 3.4:0",
       **layers(follow(OVER, "0:0 .8:.06 1.9:.2 2.9:.34 3.02:.4 3.12:-.2 3.3:.08 3.7:0", 0.02), {"t3": "2.0~3.0:0:2.4:.05"}, follow(WIDE, "0:0 .8:.05 1.9:.3 2.9:.62 3.02:.7 3.12:-.05 3.3:.1 3.7:0", 0.02), {"kn2": "2.0~3.0:0:2.6:.05"}))
    # Cammina: ogni piede e' incollato. Tira, tira, si strappa di scatto, vola avanti e si riattacca. Il corpo va a singhiozzo.
    jerk = lambda p: ((4 * p) % 1.0) ** 2.6
    made["cammina"] = gait(r, 1.0, (0.0, 0.5, 0.25, 0.75), 0.74, 26.0, (14.0, 13.0), curl=(10.0, 10.0), late=0.45, x=lambda p: 3.0 * jerk(p) - 1.0, y=lambda p: 1.6 - 2.6 * jerk(p), roll=lambda p: 1.8 * jerk(p) - 0.6, head=lambda p: 3.0 - 5.0 * jerk(p), **layers(follow(OVER, lambda p: 0.02 + 0.1 * jerk(p), 0.02), follow(WIDE, lambda p: 0.12 + 0.2 * np.sin(TAU * p), 0.04)))
    # Corre a chele larghe, basso, con la coda distesa dietro: qualcosa davanti lo sta tirando.
    made["corre"] = gait(r, 0.42, (0.0, 0.5, 0.5, 0.0), 0.5, 40.0, 15.0, curl=(12.0, 12.0), y=lambda p: -5.0 + 2.2 * np.sin(2 * TAU * (p - 0.1)), kneel=5.0, x=3.0, head=wave(2.0, 0.3, 2, -6.0), reach=5.0, **layers(follow(BACK, lambda p: 1.4 + 0.4 * np.sin(2 * TAU * p), 0.05), follow(WIDE, lambda p: 0.55 + 0.1 * np.sin(TAU * p), 0.05)))
    made["galoppa"] = gait(r, 0.32, (0.0, 0.5, 0.5, 0.0), 0.29, 52.0, 18.0, curl=(16.0, 16.0), lift=lambda p: 3.0, y=lambda p: -2.0 + 4.0 * np.sin(2 * TAU * (p - 0.1)), kneel=7.0, x=4.0, head=wave(2.0, 0.3, 2, -8.0), reach=6.0, **layers(follow(BACK, lambda p: 1.9 + 0.4 * np.sin(2 * TAU * p), 0.05), follow(WIDE, lambda p: 0.8 + 0.12 * np.sin(TAU * p), 0.05)))
    # Il colpo: si apre tutto, trema per lo sforzo, molla... chele e coda sbattono insieme. Poi restano attaccate, e si stacca a strattoni.
    do("morde", x=".3:-7 .46:9 .6:8 .74:6 .84:-2 1.04:0", rear=".12:0 .3:7 .46:-3 .7:-2 .84:4 1.0:0", y=".3:2 .46:-7 .7:-6 .84:1 1.0:0", squash=".3:-.03 .47:.05 .6:.02 .8:0", head=".3:-10 .46:8 .66:6 .72:9 .78:5 .86:-8 1.0:0", reach=".3:-4 .46:7 .7:5 .86:-3 1.0:0", lid=".42:0 .46:1 .56:.5 .8:.5 .86:0", fn_g=".5:0",
       **layers(follow(BACK, ".14:.6 .32:1.3 .42:0", 0.004), follow(OVER, ".36:0 .46:1.06 .52:1.0 .66:1.02 .71:.9 .75:1.0 .8:.8 .87:-.1 .98:.05 1.06:0", 0.004), follow(WIDE, ".12:.3 .32:1.1 .37:1.1 .45:0", 0.0), {"kn2": ".2~.36:0:3:.04", "kf2": ".2~.36:0:3:.04"}, follow(SHUT, ".38:0 .46:1.1 .7:1.0 .75:.6 .79:.9 .86:-.3 .98:0", 0.0)))
    # Piomba: non salta: si stacca da terra e viene tirato giu'. Le zampe si allargano, il peso le schiaccia.
    do("piomba", rear=".26:5 .42:10 .58:0", kneel=".5:0 .6:7 .68:0 .8:0", y=f".14:3 .3:-8 .44:8 .56:12 .63:6 .68:{-d + 3} .73:{-d + 8} .79:{-d + 3} .98:{-d + 4} 1.16:3 1.3:0", x=".3:-4 .5:5 .7:7 1.0:5 1.26:0", squash=".29:.05 .46:-.04 .68:.09 .76:.03 .9:.05 1.1:0", front=".3:0 .34:1 .6:1 .67:0", back=".3:0 .34:1 .6:1 .67:0", fn_x=f".3:0 .46:8 .67:{a} 1.0:{a} 1.1:{a} 1.18:0", ff_x=f".3:0 .46:8 .67:{b} 1.0:{b} 1.04:{b} 1.12:0", mn_x=f".3:0 .67:{e} 1.0:{e} 1.14:{e} 1.22:0", hn_x=f".3:0 .67:{e} 1.0:{e} 1.2:{e} 1.28:0", fn_y="1.1:0 1.14:9 1.18:0", ff_y="1.04:0 1.08:9 1.12:0", mn_y="1.14:0 1.18:8 1.22:0", hn_y="1.2:0 1.24:8 1.28:0",
       head=".3:8 .5:-8 .62:4 .69:12 .78:2 .98:5 1.2:0", lid=".62:0 .67:1 .84:1 .94:0", **layers(follow(BACK, ".28:.8 .5:1.5 .62:0", 0.01), follow(OVER, ".6:0 .7:.8 .78:1.0 .86:.86 .98:.92 1.12:.2 1.26:0", 0.01), follow(WIDE, ".28:.3 .5:1.1 .62:.8 .7:.1 .9:.1 1.1:.3 1.3:0", 0.004)))
    # Soffia: la chiamata del ferro. Si apre, si pianta, e tira a se' tutto quello che ha davanti; quello che arriva gli sbatte addosso.
    do("soffia", x=".14:2 .24:6 .34:-8 .46:-6 .62:-9 .68:-5 .95:0", dive=".14:0 .26:4 .34:0", rear=".3:0 .4:5 .62:7 .7:1 .9:0", y=".26:-5 .36:-8 .62:-8 .72:-2 .95:0", head=".24:9 .34:-10 .62:-13 .68:5 .82:0", reach=".24:8 .34:-4 .62:-6 .7:1 .9:0", lid=".3:0 .36:.5 .62:.5 .67:1 .78:0", squash=".34:.03 .62:.03 .67:-.05 .72:.05 .84:0",
       **layers(follow(WIDE, ".12:.2 .24:-.1 .33:1.15 .62:1.25 .68:-.1 .8:.15 .95:0", 0.004), {"kn2": ".36~.62:0:4:.035", "kf2": ".36~.62:0:4:.035", "t3": ".36~.62:0:5:.035"}, follow(BACK, ".14:-.2 .33:1.4 .62:1.6 .7:-.3 .84:.1 .98:0", 0.004), follow(SHUT, ".62:0 .68:.7 .76:.2 .9:0", 0.0)))
    # Posa: la coda cala davanti, si apre e lascia un blocco. Non si stacca: due strattoni.
    do("posa", kneel=".28:5 .6:5 .88:0", y=".3:-4 .6:-4 .88:0", head=".3:10 .62:9 .7:-3 .9:0", nod=".3:3 .62:3 .8:0", lid=".3:.4 .64:.4 .76:0", x=".3:2 .5:2 .54:-2 .58:1 .62:-3 .72:-4 .95:0", **layers(follow(OVER, ".08:-.1 .28:1.1 .34:1.22 .48:1.2 .52:1.05 .56:1.18 .6:1.0 .66:.2 .76:-.15 .9:0", 0.004), follow(WIDE, ".12:0 .26:.6 .62:.6 .72:.2 .92:0", 0.004)))
    # Chiama: alza chele e coda come tre antenne: vibrano, la terra trema.
    do("chiama", y=".1:-7 .28:4 .84:4 1.04:-3 1.18:0", rear=".12:-2 .28:5 .84:5 1.05:0", head=".1:9 .28:-13 .84:-13 1.05:5 1.2:0", lid=".26:1 .84:1 .98:0", x=".3~.84:0:1.1:.03", squash=".1:.05 .28:-.02 .84:-.02 1.0:0",
       **layers(follow({"t1": -4.0, "t2": -10.0, "t3": -16.0}, ".1:-1 .28:1 .84:1 1.06:-.4 1.2:0", 0.006), follow({"kn1": -36.0, "kn2": -44.0, "kf1": -34.0, "kf2": -36.0}, ".1:-.2 .27:1.05 .84:1 1.05:-.1 1.2:0", 0.0), {"kn2": ".3~.84:0:4:.035", "kf2": ".32~.84:0:4:.035", "t3": ".3~.84:0:5:.035"}))
    # Incita: batte le chele una contro l'altra: TAC... TAC-TAC. Ogni volta si attaccano e deve strapparle.
    clap = ".2:-.5 .5:-.6 .56:1.1 .68:1.0 .74:-.6 .8:-.6 .85:1.1 .91:1.0 .95:-.4 1.0:1.1 1.12:1.0 1.24:0"
    do("incita", y=".2:2 .5:2 .57:-4 .72:2 .86:-4 .94:1 1.01:-5 1.15:0", head=".2:-6 .5:-6 .57:6 .72:-6 .86:6 .94:-4 1.01:7 1.2:0", x=".56:2 .68:2 .74:-3 .8:0 .92:-3 1.0:2 1.12:0", lid=".55:0 .57:1 .66:0 .84:0 .86:1 1.08:1 1.16:0", **layers(follow(SHUT, clap, 0.0), follow({"kn1": -22.0, "kn2": 0.0, "kf1": -20.0, "kf2": 0.0}, ".2:.8 .5:1 1.1:1 1.3:0", 0.0), follow(OVER, ".2:-.1 .5:-.15 .58:.22 .74:-.15 .87:.22 .95:-.1 1.02:.3 1.2:0", 0.008)))
    # Colpito: i cubi si allargano per la botta e poi si ricompattano di scatto, uno dopo l'altro.
    do("colpito", 0.9, x=".05:-10 .2:-8 .34:-3 .4:-6 .6:0", rear=".05:6 .2:2 .36:0", y=".05:-4 .2:-6 .34:2 .5:0", squash=".05:-.06 .2:-.03 .34:.06 .42:-.02 .52:0", head=".05:-12 .2:-8 .3:9 .4:-4 .5:0", lid=".04:1 .24:1 .3:.4 .36:1 .44:0", **layers(follow(WIDE, ".06:1.0 .22:.8 .31:-.35 .38:.2 .46:-.08 .56:0", 0.012), follow(OVER, ".06:-.3 .22:-.2 .32:.4 .4:-.12 .5:.1 .62:0", 0.012)))
    # Schiva: una spinta contraria: scivola via con i piedi a terra, tutto chiuso.
    do("schiva", x=".04:3 .1:-9 .32:-6 .5:0", y=f".09:{-d + 8} .32:{-d + 10} .48:0", head=".1:10 .32:8 .46:0", nod=".1:4 .32:3 .46:0", lid=".05:1 .3:1 .4:0", fn_x=".1:-10 .32:-8 .5:0", ff_x=".1:-10 .32:-8 .5:0", mn_x=".1:-8 .32:-6 .5:0", hn_x=".1:-8 .32:-6 .5:0", **layers(follow(OVER, ".1:.55 .32:.5 .5:0", 0.004), follow({"kn1": 6.0, "kn2": -26.0, "kf1": -4.0, "kf2": -34.0}, ".08:1 .32:1 .48:0", 0.0)))
    do("balza", y="0:-9 .1:3 .26:6 .36:1 .42:-10 .5:1 .58:0", kneel="0:3 .1:-6 .3:3 .43:4 .55:0", head="0:7 .13:-9 .3:-2 .43:11 .55:0", front="0:0 .05:1 .34:1 .41:0", back="0:0 .06:1 .35:1 .41:0", fn_g="0:0 .14:-16 .38:0", ff_g="0:0 .14:-14 .38:0", mn_g="0:0 .14:16 .38:0", hn_g="0:0 .14:18 .38:0", squash="0:.04 .12:-.03 .43:.07 .54:0", **layers(follow(WIDE, "0:.1 .14:.8 .32:.7 .43:-.1 .54:.1 .64:0", 0.0), follow(BACK, "0:.6 .16:1.3 .36:.6 .45:-1.2 .56:.4 .66:0", 0.008)))
    # Cade: si spegne la calamita. Si allarga tutto: prima le chele, poi le zampe a una a una, poi la coda, col suo peso.
    do("cade", x=".06:-5 .4:-3 1.0:-3", y=f".06:2 .18:-3 .22:-7 .32:-9 .38:{-d + 6} .5:{-d} .58:{-d + 4} .68:{-d} 1.0:{-d}", kneel=".18:0 .24:4 .34:2 .5:0", head=".06:-9 .2:4 .36:-3 .5:14 .6:8 .72:12 1.0:11", nod=".4:0 .54:7 1.0:7", squash=".5:.05 .6:.02 .7:.04 1.0:.04", lid=".05:1 .14:.4 .36:.5 .5:1 1.0:1", fn_x=f".14:0 .22:{a} 1.0:{a}", ff_x=f".22:0 .32:{b} 1.0:{b}", mn_x=f".3:0 .4:{e} 1.0:{e}", hn_x=f".36:0 .48:{e} 1.0:{e}",
       **layers(follow(LIMP, ".1:-.2 .3:.1 .52:1.05 .62:.86 .72:1.0 1.0:.97", 0.02), follow({"kn1": -34.0, "kn2": -34.0, "kf1": -26.0, "kf2": -22.0}, ".08:.6 .24:.3 .44:1.05 .56:.96 1.0:1", 0.0)))
    # Si rialza: la corrente torna a colpi. Ogni colpo riattacca un pezzo: una chela, l'altra, la coda, le zampe.
    made["si_rialza"] = rise(r, made["cade"], 1.3, (0.34, 0.8), y=".16:3 .2:0 .3:4 .35:0 .7:4 .84:-3 .94:2 1.06:0", x=".15:2 .2:-1 .29:2 .34:0", lid=".14:-.7 .2:0 .29:-1 .36:-.3 .5:-1 .66:-.2 .8:0 1.0:0 1.04:1 1.1:0", head=".15:-7 .22:0 .3:-9 .4:-2 .74:-8 .9:5 1.06:0", fn_y=".62:0 .7:9 .78:0", ff_y=".5:0 .58:9 .66:0", mn_y=".7:0 .78:9 .86:0", hn_y=".76:0 .84:9 .92:0", squash=".86:.04 .94:-.02 1.04:0", **layers(follow(SHUT, ".7:0 .84:1.0 .96:.9 1.02:-.4 1.14:0", 0.0), follow(OVER, ".5:.2 .8:.1 .92:.3 1.04:-.12 1.16:0", 0.01)))
    # Stanco: scarico, i blocchi pendono. Impaurito: tutto attaccato in un mucchio che vibra. Pronto: le chele larghe ronzano.
    do("stanco", 3.0, loop=True, y=wave(1.6, 0.0, 1, -10.0), squash=wave(0.014, 0.0, 1, 0.02), head=wave(2.4, 0.15, 1, 10.0), nod=4.0, lid="0:.5 1.4:.8 1.7:1 1.9:1 2.1:.5", **layers(follow(LIMP, wave(0.05, 0.2, 1, 0.42), 0.03), follow({"kn1": -4.0, "kn2": -14.0, "kf1": -6.0, "kf2": -16.0}, wave(0.2, 0.1, 1, 1.0), 0.03)))
    do("teme", 1.0, loop=True, x=lambda p: -5.0 + 1.0 * np.sin(TAU * 13 * p), y=-11.0, head=11.0, nod=4.0, reach=-6.0, lid="0:.3 .3:.3 .36:1 .44:1 .5:.3", fn_x=-9.0, ff_x=-8.0, mn_x=6.0, hn_x=6.0, **layers(follow(OVER, lambda p: 0.72 + 0.015 * np.sin(TAU * 13 * p)), follow({"kn1": 2.0, "kn2": -20.0, "kf1": -6.0, "kf2": -34.0}, lambda p: 1.0 + 0.06 * np.sin(TAU * 13 * p))))
    do("pronto", 1.0, loop=True, y=wave(1.2, 0.0, 2, -6.0), kneel=3.0, head=wave(1.4, 0.2, 2, -7.0), reach=4.0, lid=0.2, **layers(follow(WIDE, lambda p: 0.85 + 0.16 * np.sin(TAU * p), 0.02), follow(BACK, lambda p: 1.0 + 0.3 * np.sin(TAU * p), 0.04), {"kn2": lambda p: 1.6 * np.sin(TAU * 12 * p), "kf2": lambda p: 1.6 * np.sin(TAU * 12 * p), "t3": lambda p: 1.6 * np.sin(TAU * 12 * p)}))
    # Contento: le chele si salutano a scatti sopra la testa. Vinto: tutto si attacca in alto, un totem; poi lo lascia cadere aperto.
    do("esulta", y=".1:-7 .2:4 .32:-6 .44:4 .56:-3 .64:0", head=".1:7 .2:-10 .32:5 .44:-10 .56:4 .64:0", lid=".16:1 .5:1 .58:0", **layers(follow({"kn1": -34.0, "kn2": -40.0, "kf1": -4.0, "kf2": -6.0}, ".1:-.1 .2:1 .32:.1 .44:-.1 .6:0", 0.0), follow({"kn1": -2.0, "kn2": -4.0, "kf1": -34.0, "kf2": -38.0}, ".2:0 .32:.1 .44:1 .56:.1 .65:0", 0.0), follow(OVER, ".1:.15 .2:-.15 .32:.2 .44:-.15 .56:.1 .65:0", 0.008)))
    do("trionfa", y=".12:-9 .3:5 .7:5 .82:-9 .94:0", rear=".12:-3 .3:8 .7:8 .84:0", head=".12:9 .3:-14 .7:-16 .83:8 .96:-8 1.06:-8", lid=".3:.6 .7:1 .86:0 .98:.7 1.06:.7", squash=".12:.05 .3:-.03 .7:-.03 .83:.08 .95:0", x=".34~.7:0:.9:.035", front=".2:0 .3:.12 .7:.12 .8:0",
       **layers(follow({"kn1": -40.0, "kn2": -52.0, "kf1": -38.0, "kf2": -44.0}, ".12:-.2 .3:1.05 .7:1.05 .82:.3 .94:.5 1.06:.5", 0.0), {"kn2": ".34~.7:0:3:.035", "kf2": ".34~.7:0:3:.035"}, follow(OVER, ".12:-.1 .3:.5 .7:.56 .83:-.3 .95:-.12 1.06:-.12", 0.006)))
    do("sussulta", x=".07:-5 .26:0", y=".07:5 .17:-5 .3:0", head=".07:-9 .18:6 .32:0", lid=".08:0 .16:1 .28:0", front=".02:0 .05:.8 .13:0", back=".02:0 .05:.8 .13:0", **layers(follow(WIDE, ".07:.9 .2:.1 .3:-.15 .42:0", 0.0), follow(OVER, ".07:-.2 .2:.25 .32:-.06 .44:0", 0.008)))
    return made
