"""Bracolo: una brace tonda con quattro piedini. Il calore lo sente con le due antenne, che si muovono ognuna per conto suo:
prima si girano loro, poi lui. Dentro e' un mantice: si gonfia quando prende calore, si sgonfia quando lo da' via. E'
timido, va piano, ma quando le antenne puntano la stessa cosa ci si butta sopra di corazza."""

import numpy as np

from rig_four import TAU, book, gait, rise
from rig_moves import wave


def clips(r):
    made, do = book(r)
    # Le antenne: ear_near + = su, ear_far + = giu' (sono da parti opposte). ears = tutte e due su.
    # Fermo: una sente qualcosa dietro, l'altra davanti. Decidono: davanti. Lui si gira a guardare, e la brace respira.
    do("fermo", 4.6, loop=True, puff=wave(0.02, 0.0, 2), ear_near="0:0 .4:-14 .9:10 1.3:-10 1.7:12 2.1:16 2.3:8 2.5:16 3.4:12 4.0:0", ear_far="0:0 .6:10 1.0:-12 1.5:-4 2.0:-14 2.2:-6 2.4:-14 3.4:-8 4.0:0", ear_near_lungo="2.1:0 2.3:.14 3.3:.1 3.7:0", ear_far_lungo="2.0:0 2.2:.14 3.3:.1 3.7:0", kneel="2.2:0 2.6:4 3.3:3.5 3.8:0", x="2.2:0 2.6:4 3.3:3 3.8:0", lid="1.0:0 1.06:1 1.13:0 2.6:0 2.66:1 2.72:0 2.8:1 2.87:0")
    # Cammina sulle punte, a passetti svelti e corti, dondolando come un uovo; le antenne tastano una alla volta.
    made["cammina"] = gait(r, 0.52, (0.0, 0.5, 0.5, 0.0), 0.6, 15.0, (8.0, 8.0), curl=(10.0, 10.0), roll=wave(3.0, 0.1, 1), y=lambda p: 1.5 + 1.8 * np.sin(2 * TAU * (p - 0.1)), squash=wave(0.02, 0.1, 2), ear_near=lambda p: 12.0 * np.sin(TAU * p) + 4.0, ear_far=lambda p: 12.0 * np.sin(TAU * (p - 0.3)) - 4.0)
    # Corre: una palla che rimbalza bassa, antenne all'indietro.
    made["corre"] = gait(r, 0.32, (0.0, 0.12, 0.2, 0.08), 0.4, 24.0, (10.0, 10.0), curl=(14.0, 14.0), lift=lambda p: 3.0, y=lambda p: 6.0 + 7.0 * np.sin(TAU * (p - 0.4)), roll=lambda p: 5.0 + 5.0 * np.sin(TAU * (p - 0.12)), squash=lambda p: 0.06 * np.sin(TAU * (p + 0.12)), ear_near=wave(8.0, 0.35, 1, -16.0), ear_far=wave(8.0, 0.4, 1, -26.0))
    made["galoppa"] = gait(r, 0.26, (0.0, 0.12, 0.2, 0.08), 0.16, 32.0, (12.0, 12.0), curl=(18.0, 18.0), lift=lambda p: 7.0, y=lambda p: 9.0 + 9.0 * np.sin(TAU * (p - 0.4)), roll=lambda p: 8.0 + 5.0 * np.sin(TAU * (p - 0.12)), squash=lambda p: 0.07 * np.sin(TAU * (p + 0.12)), ear_near=wave(8.0, 0.35, 1, -26.0), ear_far=wave(8.0, 0.4, 1, -36.0))
    # Colpisce: le antenne puntano (tutte e due avanti, tese), lui indietreggia e parte di corazza. TOC. Rimbalza e barcolla.
    do("morde", x=".1:-2 .32:-12 .46:15 .54:4 .66:-2 .8:3 1.04:0", kneel=".1:3 .32:-5 .46:13 .54:4 .66:0", y=".32:0 .4:6 .46:3 .56:0 .62:4 .7:0", roll=".54:0 .66:-5 .78:4 .9:-2 1.02:0", squash=".3:.08 .4:-.05 .46:.1 .53:-.05 .62:.03 .74:0", front=".33:0 .37:1 .48:1 .56:0", back=".34:0 .38:1 .5:1 .58:0", lid=".36:0 .43:1 .56:1 .62:0 .72:1 .8:0", ear_near=".1:26 .32:30 .46:-22 .56:24 .68:-14 .8:10 1.0:0", ear_far=".1:20 .32:24 .46:-26 .56:16 .68:-10 .8:6 1.0:0", ear_near_lungo=".1:.15 .34:.15 .44:0", ear_far_lungo=".1:.15 .34:.15 .44:0")
    # Piomba: si carica come una molla, parte a palla girando su se stesso e atterra di pancia: si spiaccica e torna tondo.
    do("piomba", squash=".12:.06 .3:.16 .38:-.08 .6:-.05 .68:.2 .76:.02 .84:.11 .94:.03 1.06:0", y=".3:-1 .42:16 .54:22 .64:7 .68:-1 .77:6 .84:0", roll=".3:-4 .4:-14 .54:4 .66:12 .72:0", x=".3:-5 .52:6 .7:8 .95:5 1.22:0", front=".3:0 .34:1 .64:1 .68:0 .71:0 .74:1 .8:1 .84:0", back=".3:0 .34:1 .64:1 .68:0 .71:0 .74:1 .8:1 .84:0", fn_g=".34:0 .46:-18 .66:0", ff_g=".34:0 .46:-16 .66:0", hn_g=".34:0 .46:18 .66:0", mn_g=".34:0 .46:8 .66:0", lid=".3:.6 .4:0 .6:0 .66:1 .86:1 .96:0", ears=".3:-12 .42:-26 .56:-10 .69:30 .8:-10 .9:8 1.05:0")
    # Soffia (la vampa): inspira a scatti, tre volte, sempre piu' grosso... e la lascia andare tutta insieme.
    do("soffia", puff=".06:.03 .09:.025 .14:.065 .17:.06 .22:.1 .3:.105 .345:-.05 .42:.0 .5:-.03 .62:.01 .8:0", x=".22:-3 .3:-4 .35:6 .5:3 .8:0", kneel=".22:-4 .3:-5 .35:7 .5:4 .75:0", roll=".22~.31:0:1.5:.025", y=".3:1 .35:0", lid=".08:.5 .24:1 .33:1 .36:0 .6:0 .7:.6 .85:0", ears=".22:22 .3:24 .35:-24 .46:10 .6:-6 .75:0", ear_near_lungo=".3:-.1 .35:.2 .5:.05 .7:0", ear_far_lungo=".3:-.1 .35:.2 .5:.05 .7:0")
    # Posa una brace: si accuccia, si scuote, si rialza e la scalda con un soffietto.
    do("posa", squash=".22:.12 .3:.13 .4:.1 .54:-.03 .64:.02 .78:0", roll=".22~.38:0:3:.05", x=".4:0 .56:-5 .7:-4 .95:0", kneel=".5:0 .62:6 .7:4 .78:7 .95:0", lid=".2:1 .4:1 .5:0 .64:.6 .8:0", ears=".25:-14 .38:-14 .52:14 .66:-4 .95:0")
    # Chiama: le antenne dritte in alto che girano, una da una parte e una dall'altra, e lui sale sulle punte.
    do("chiama", y=".1:-1 .28:5 .84:5 1.02:0", squash=".1:.08 .27:-.06 .84:-.05 1.02:.07 1.14:0", ear_near=".1:-10 .28:36 .4:20 .52:42 .64:20 .76:42 .86:30 1.05:-8 1.2:0", ear_far=".1:10 .28:-34 .4:-46 .52:-20 .64:-46 .76:-20 .86:-34 1.05:8 1.2:0", ear_near_lungo=".28:.2 .84:.2 1.0:0", ear_far_lungo=".28:.2 .84:.2 1.0:0", lid=".28:1 .84:1 .98:0", hn_y=".28:3 .84:3 1.0:0", mn_y=".28:3 .84:3 1.0:0", fn_y=".28:3 .84:3 1.0:0", ff_y=".28:3 .84:3 1.0:0")
    # Incita: si accende a impulsi, e a ogni impulso le antenne si aprono di piu'.
    do("incita", puff=".2:-.02 .5:-.02 .58:.045 .68:.0 .76:.07 .86:.01 .95:.095 1.12:.02 1.3:0", y=".54:0 .6:3 .68:0 .78:5 .86:0 .97:7 1.1:0", front=".9:0 .93:1 1.05:1 1.1:0", back=".9:0 .93:1 1.05:1 1.1:0", lid=".5:.4 .57:0 .67:.4 .75:0 .86:.4 .93:0 1.1:0", ears=".5:-14 .58:12 .68:0 .77:22 .87:4 .96:32 1.1:-6 1.25:0")
    # Colpito: rotola all'indietro come una palla, un dondolo, e le antenne si arricciano.
    do("colpito", 0.95, roll=".08:-20 .2:-13 .34:11 .48:-6 .62:3 .74:0", x=".08:-10 .2:-11 .4:-4 .7:0", y=".08:4 .16:0", squash=".05:.08 .14:-.03 .26:.02 .4:0", front=".04:0 .07:.9 .24:.7 .32:0", back=".2:0 .28:.7 .4:.5 .46:0", lid=".04:1 .4:1 .5:0", ears=".08:-34 .3:-24 .5:-12 .64:8 .8:0", ear_near_lungo=".08:-.25 .4:-.15 .64:0", ear_far_lungo=".08:-.25 .4:-.15 .64:0")
    # Schiva: si sgonfia di colpo, una frittella. Restano su solo le antenne.
    do("schiva", puff=".08:-.13 .13:-.11 .32:-.115 .42:.03 .5:0", y=".32:0 .42:3 .5:0", lid=".06:1 .34:1 .42:0", ears=".08:20 .32:14 .44:-10 .53:0")
    do("balza", y="0:-1 .1:7 .24:14 .36:4 .42:0 .5:3 .57:0", squash="0:.13 .1:-.06 .34:-.04 .43:.14 .52:-.01 .6:0", roll="0:0 .12:-8 .3:5 .42:0", front="0:0 .05:1 .36:1 .42:0", back="0:0 .06:1 .36:1 .42:0", lid=".38:0 .43:1 .52:0", ears="0:-12 .14:-24 .34:-4 .45:26 .56:-6 .66:0")
    # Cade: si spegne. L'aria se ne va a sospiri, il guscio si affloscia, le antenne calano per ultime.
    do("cade", puff=".08:.02 .2:-.05 .3:-.035 .46:-.11 .56:-.1 .72:-.15 1.0:-.15", x=".08:-6 .4:-3 1.0:-3", roll=".08:-9 .22:5 .4:-3 .6:2 .8:0 1.0:0", lid=".05:1 .14:.4 .4:.6 .55:1 1.0:1", ear_near=".08:16 .3:4 .55:-22 .7:-40 .82:-34 1.0:-36", ear_far=".08:-14 .3:-2 .6:20 .78:34 .9:28 1.0:30", fn_x=".4:0 .6:5 1.0:5", ff_x=".4:0 .6:5 1.0:5", hn_x=".4:0 .6:-5 1.0:-5")
    # Si rialza: la brace riprende. Un soffio, un altro, piu' forte... e torna tondo con un salto.
    made["si_rialza"] = rise(r, made["cade"], 1.3, (0.6, 0.84), puff=".1:0 .18:.035 .28:.01 .36:.07 .47:.03 .56:.11 .64:.08 .86:.05 .98:-.02 1.08:.02 1.2:0", y=".8:0 .88:6 .97:0", front=".8:0 .84:1 .93:1 .97:0", back=".8:0 .84:1 .93:1 .97:0", lid=".3:0 .36:-.6 .46:-.1 .55:-1 .7:-.3 .85:0", ears=".18:6 .28:0 .36:12 .47:2 .56:24 .7:20 .88:26 .98:-10 1.1:0")
    # Stanco: mezzo spento. Impaurito: si sgonfia e nasconde le antenne. Pronto: gonfio, rovente, le antenne tese in avanti.
    do("stanco", 3.4, loop=True, puff=wave(0.022, 0.0, 1, -0.06), roll=wave(1.2, 0.2, 1), lid="0:.5 1.5:.75 1.8:1 2.1:1 2.3:.5", ear_near=wave(3.0, 0.2, 1, -28.0), ear_far=wave(3.0, 0.3, 1, 24.0))
    do("teme", 1.0, loop=True, puff=-0.09, x=lambda p: -4.0 + 1.0 * np.sin(TAU * 14 * p), lid="0:.1 .3:.1 .35:1 .42:.1 .5:1 .57:.1", ears=lambda p: -36.0 + 2.0 * np.sin(TAU * 14 * p), ear_near_lungo=-0.25, ear_far_lungo=-0.25)
    do("pronto", 0.9, loop=True, puff=wave(0.025, 0.0, 2, 0.04), kneel=wave(1.0, 0.2, 2, -4.0), lid=0.3, x=-3.0, ear_near=wave(3.0, 0.0, 3, 26.0), ear_far=wave(3.0, 0.3, 3, 20.0), ear_near_lungo=0.12, ear_far_lungo=0.12)
    # Contento: rimbalza come una palla e batte i piedini. Vinto: una giravolta, si gonfia d'orgoglio e sbuffa.
    do("esulta", y=".09:-1 .18:12 .29:0 .38:16 .49:0 .55:3 .62:0", squash=".08:.1 .17:-.06 .29:.12 .37:-.06 .49:.12 .6:0", roll=".18:-9 .29:0 .38:9 .49:0", front=".09:0 .12:1 .25:1 .29:0 .31:0 .34:1 .45:1 .49:0", back=".09:0 .12:1 .25:1 .29:0 .31:0 .34:1 .45:1 .49:0", lid=".12:0 .17:1 .52:1 .6:0", ears=".09:-10 .18:-18 .29:26 .38:-18 .5:26 .62:0")
    do("trionfa", x=".12:-8 .28:8 .42:-6 .54:0", roll=".12:-13 .28:13 .42:-10 .54:0", y=".06:0 .12:3 .2:0 .28:3 .36:0 .42:3 .5:0", puff=".54:-.03 .72:.1 .9:.1 .96:-.02 1.06:.01", squash=".12:.03 .2:-.01 .28:.03 .42:.03 .54:0", lid=".6:0 .7:1 .92:1 .98:0", ears=".12:-14 .28:14 .42:-14 .56:0 .72:34 .9:30 .97:-16 1.07:0", front=".06:0 .1:.6 .16:.6 .2:0 .24:.6 .32:.6 .36:0 .4:.6 .46:.6 .5:0", back=".06:0 .1:.6 .16:.6 .2:0 .24:.6 .32:.6 .36:0 .4:.6 .46:.6 .5:0")
    do("sussulta", y=".08:9 .17:0", puff=".06:.05 .18:-.06 .3:.02 .42:0", front=".03:0 .05:1 .14:1 .17:0", back=".03:0 .05:1 .14:1 .17:0", lid=".06:0 .16:1 .28:0", ears=".07:40 .2:-20 .32:8 .46:0", ear_near_lungo=".07:.2 .2:0", ear_far_lungo=".07:.2 .2:0")
    return made
