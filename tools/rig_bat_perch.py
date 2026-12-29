"""Pipiferro: un pipistrellino che non vola ancora. Sta appollaiato appoggiato alle due falci come a due stampelle, con le ali
chiuse dietro. Ci vede poco: sono le orecchie a guardare, e girano da sole. Si muove a frulli corti, bassi, e quando afferra
lo fa coi piedi. Le falci non si piegano mai: o puntano a terra o tagliano."""

import numpy as np

from rig_four import TAU, book, gait, rise
from rig_moves import wave


def clips(r):
    """fn e ff sono le punte delle falci (vicina e lontana) quando fanno da stampelle; hn e hf i piedi. tail1 sono le ali chiuse:
    + = si alzano. Le falci alzate (rig_bat.stilts): blade_near, + = indietro e in su; blade_far, - = in avanti e in su."""
    made, do = book(r)
    flap = lambda start, end, much, middle=0.0, step=0.035: f"{start}~{end}:{middle}:{much}:{step}"
    whirr = lambda much, times: (lambda p: much * np.sin(TAU * times * p))
    # Le due falci in aria, da quando a quando: near e far = i loro gradi.
    def free(up, down, near, far, late=0.05):
        hold = f"{max(up - late, 0):.3f}:0 {up:.3f}:1 {down:.3f}:1 {down + late:.3f}:0"
        return {"blade_near": near, "blade_far": far, "blade_near_largo": hold, "blade_far_largo": hold}
    # Fermo: le orecchie cercano, ognuna per conto suo. Ne trovano una tutte e due: la testa si gira. Poi si affila una falce sull'altra.
    do("fermo", 4.8, loop=True, squash=wave(0.014, 0.0, 2), ear_near="0:0 .4:14 .8:14 .95:-12 1.4:-12 1.55:14 2.2:14 2.4:0 4.2:0 4.26:12 4.34:0", ear_far="0:0 .6:-12 .9:-12 1.05:10 1.35:10 1.6:-12 2.2:-12 2.4:0", head="0:0 1.6:0 1.72:-9 2.2:-9 2.4:4 3.5:5 3.8:0", lid="1.68:0 1.74:1 1.8:0 3.9:0 3.97:1 4.05:0", roll="2.4:0 2.7:4 3.4:4 3.7:0",
       fn_y="2.5:0 2.75:18 2.87:24 2.99:14 3.11:24 3.23:14 3.4:12 3.65:0", fn_x="2.5:0 2.75:24 2.87:32 2.99:18 3.11:32 3.23:18 3.4:10 3.65:0", tail1="0:0 1.0:0 1.1:9 1.2:-3 1.3:6 1.45:0")
    # Cammina sulle stampelle: pianta le due falci avanti, e fra quelle dondola il corpo. Poi i piedi lo raggiungono.
    crutch = lambda p: np.sin(TAU * (p - 0.2))
    made["cammina"] = gait(r, 0.72, (0.0, 0.06, 0.5, 0.56), 0.64, 26.0, (16.0, 10.0), curl=(0.0, 8.0), y=lambda p: 3.5 + 4.5 * np.sin(TAU * (p - 0.05)), roll=lambda p: 6.0 * crutch(p), x=lambda p: 3.0 * np.sin(TAU * (p - 0.35)), head=lambda p: -4.0 * crutch(p - 0.06), ears=wave(10.0, 0.35, 1), tail1=lambda p: 11.0 * np.sin(TAU * (p - 0.35)))
    # Corre a frulli: le ali chiuse sbattono fitte e lui si stacca da terra per un attimo, sempre basso. Le falci battono avanti e lo tirano.
    made["corre"] = gait(r, 0.46, (0.0, 0.05, 0.12, 0.17), 0.36, 30.0, (14.0, 12.0), curl=(0.0, 14.0), lift=lambda p: 5.0, y=lambda p: 9.0 + 9.0 * np.sin(TAU * (p - 0.4)) + 3.0 * np.sin(TAU * 3 * p), roll=lambda p: 7.0 + 7.0 * np.sin(TAU * (p - 0.12)) + 4.0 * np.sin(TAU * 3 * (p - 0.06)), head=lambda p: -5.0 - 6.0 * np.sin(TAU * (p - 0.16)), ears=wave(10.0, 0.35, 1, -18.0), tail1=[wave(8.0, 0.3, 1, 12.0), whirr(15.0, 5)])
    # Di gran carriera non corre: vola basso. Le falci sono le sue ali: due colpi pieni, raso terra, coi piedi raccolti.
    beat = lambda far: lambda p: 52.0 + 30.0 * np.sin(TAU * (2 * p - far))
    do("galoppa", 0.4, loop=True, y=lambda p: 21.0 - 6.0 * np.sin(TAU * (2 * p - 0.1)), x=lambda p: 2.0 * np.sin(TAU * (2 * p - 0.3)), roll=lambda p: 16.0 + 4.0 * np.sin(TAU * (2 * p - 0.35)), head=lambda p: -12.0 - 4.0 * np.sin(TAU * (2 * p - 0.4)), squash=wave(0.02, 0.1, 2),
       ears=wave(7.0, 0.35, 2, -30.0), tail1=[wave(6.0, 0.3, 2, 18.0), whirr(18.0, 4)], blade_near=beat(0.3), blade_far=beat(0.36), blade_near_largo=1.0, blade_far_largo=1.0,
       hn_y=wave(3.0, 0.45, 2, 27.0), hf_y=wave(3.0, 0.4, 2, 27.0), hn_x=-9.0, hf_x=-9.0, hn3_giro=34.0, hf3_giro=34.0)
    made["galoppa"]["stride"] = 500.0
    # Colpisce: carica la falce vicina dietro la schiena e falcia da sotto in avanti; di ritorno sale la lontana. Zac, zac.
    do("morde", x=".12:-4 .32:-12 .45:14 .56:10 .66:20 .84:8 1.04:0", roll=".3:-20 .36:-20 .46:16 .55:8 .66:-6 .8:-2 1.0:0", y=".28:3 .45:4 .54:0 .65:9 .76:0", squash=".3:-.03 .46:.07 .56:.05 .66:-.05 .8:.04 .95:0", head=".3:12 .46:-8 .56:4 .66:-6 .85:0", ears=".3:22 .46:-28 .7:-20 .95:0", lid=".42:0 .46:.6 .54:0 .62:0 .66:.6 .74:0",
       tail1=[".3:16 .46:-14 .66:18 .85:0", flap(.12, .34, 8.0)], hn_x=".3:0 .42:0 .46:-8 .8:-6 1.0:0",
       **free(.14, .92, ".1:0 .28:118 .36:128 .46:-72 .52:-84 .66:-50 .84:-14 .96:0", ".1:0 .3:34 .54:42 .64:-104 .7:-112 .84:-40 .96:0"))
    # Piomba: un frullo, si tira su dritto, i piedi davanti aperti... afferra coi piedi e solo dopo chiude le falci sopra.
    do("piomba", y=".12:-3 .3:-5 .42:34 .54:58 .6:46 .69:0 .76:9 .85:0", squash=".12:.06 .3:.18 .38:-.08 .54:-.05 .69:.2 .78:0 .9:.07 1.05:0", roll=".3:12 .44:-22 .58:-34 .69:4 .8:12 .98:8 1.2:0", x=".3:-6 .54:4 .7:12 .96:9 1.24:0", front=".3:0 .34:1 .7:1 .8:0", back=".3:0 .34:1 .62:1 .68:0", hn_x=".34:0 .5:18 .6:26 .68:14 .96:12 1.12:0", hf_x=".34:0 .5:18 .6:24 .68:13 .96:11 1.12:0", hn_g=".34:0 .5:-30 .62:-40 .68:0", hf_g=".34:0 .5:-28 .62:-36 .68:0",
       head=".3:8 .5:14 .66:4 .78:8 .98:4 1.2:0", lid=".64:0 .69:1 .82:1 .92:0", ears=".3:-20 .5:-30 .7:28 .84:-8 1.0:0", tail1=[".3:-12 .44:26 .6:22 .7:-14 .84:4 1.0:0", flap(.3, .64, 18.0)],
       **free(.36, 1.1, ".34:0 .48:104 .62:116 .72:-24 .82:-34 1.0:-20 1.16:0", ".34:0 .48:-92 .62:-104 .72:-6 .82:10 1.0:4 1.16:0", 0.08))
    # Soffia: il grido. Si tira tutto indietro, poi si pianta sulle falci larghe, le orecchie si spalancano e trema: un suono che non si sente.
    do("soffia", roll=".22:-20 .27:-20 .35:16 .54:14 .78:0", x=".24:-12 .35:14 .54:12 .8:0", y=".24:5 .34:-2 .54:-1 .7:0", head=[".12:-4 .24:-14 .35:4 .54:2 .76:0", ".35~.56:0:3.0:.022"], squash=".24:-.06 .35:.1 .54:.08 .74:0", reach=".24:-6 .35:16 .54:13 .74:0",
       ears=[".24:-34 .35:34 .56:30 .7:-10 .84:0", ".35~.56:0:8:.022"], ear_near_lungo=".28:0 .35:.24 .56:.2 .7:0", ear_far_lungo=".28:0 .35:.24 .56:.2 .7:0", ear_near_largo=".28:0 .35:.2 .56:.16 .7:0", ear_far_largo=".28:0 .35:.2 .56:.16 .7:0", lid=".3:0 .34:1 .56:1 .64:0",
       fn_x=".2:0 .33:-24 .62:-24 .84:0", fn_y=".16:0 .26:14 .33:0 .62:0 .72:9 .84:0", ff_x=".2:0 .34:34 .62:34 .84:0", ff_y=".16:0 .27:16 .34:0 .62:0 .73:9 .84:0", tail1=[".24:14 .35:30 .56:26 .78:0", flap(.35, .56, 5.0, 0.0, .022)])
    # Posa: accucciato, con la punta della falce riga la terra da dietro in avanti. Guarda. Ci ripassa, piu' svelto.
    do("posa", squash=".12:.1 .2:.14 .68:.14 .92:0", roll=".12:2 .22:-4 .44:15 .52:6 .58:-2 .68:15 .8:12 1.0:0", x=".22:-10 .44:12 .56:-4 .68:14 .8:10 1.0:0", head=".12:6 .22:16 .44:6 .56:14 .68:4 .82:0", nod=".2:6 .66:6 .84:0", lid=".2:.4 .68:.4 .8:0",
       fn_y=".06:0 .13:18 .22:0 .44:0 .51:16 .57:0 .69:0 .8:26 .92:0", fn_x=".06:0 .14:-26 .22:-44 .44:48 .51:0 .57:-36 .69:52 .8:30 .94:0", ff_x=".1:0 .24:10 .7:10 .9:0", ears=".22:-20 .44:12 .56:-20 .68:14 .8:-6 .95:0", tail1=".22:22 .44:-8 .56:20 .68:-10 .82:14 1.0:0")
    # Chiama: si drizza e sbatte le falci come se fossero ali: ci crede davvero. Da terra pero' non si stacca.
    do("chiama", roll=".1:10 .28:-24 .86:-24 1.04:8 1.18:0", y=[".1:-2 .28:8 .84:8 1.02:0", ".3~.84:0:5:.07"], squash=".1:.14 .28:-.09 .84:-.09 1.03:.12 1.16:0", x=".28:4 .84:4 1.02:0", head=[".1:8 .28:2 .84:2 1.03:8 1.16:0", ".3~.84:0:4:.07"], ears=[".1:-20 .28:24 .84:24 1.03:-20 1.18:0"], lid=".28:0 .34:.7 .82:.7 .9:0",
       tail1=[".1:-12 .28:20 .84:20 1.03:-12 1.18:0", flap(.28, .86, 20.0, 0.0, .035)],
       **free(.24, 1.0, ".16:0 .28:92 .35:48 .42:96 .49:48 .56:96 .63:48 .7:96 .77:48 .84:90 1.04:0", ".16:0 .28:-86 .35:-42 .42:-90 .49:-42 .56:-90 .63:-42 .7:-90 .77:-42 .84:-84 1.04:0", 0.08))
    # Incita: picchia le falci per terra a turno, ting, ting, ting, e all'ultima tutte e due; il corpo ci si butta sopra.
    do("incita", roll=".5:-10 .58:10 .66:-4 .74:9 .84:-10 .92:10 1.02:-18 1.1:16 1.24:3 1.36:0", y=".5:8 .57:-2 .66:4 .73:-2 .83:8 .91:-2 1.02:20 1.1:1 1.24:0", squash=".5:-.04 .58:.08 .66:0 .74:.08 .84:-.04 .92:.08 1.02:-.08 1.1:.13 1.28:0", head=".5:-6 .58:6 .66:-4 .74:6 .84:-6 .92:6 1.02:-10 1.1:10 1.26:0", ears=".5:16 .58:-22 .66:10 .74:-22 .84:16 .92:-22 1.02:26 1.1:-30 1.3:0", lid=".55:0 .58:.8 .64:0 .71:0 .74:.8 .8:0 .89:0 .92:.8 .98:0 1.07:0 1.1:1 1.22:0", back=".94:0 .98:1 1.07:1 1.1:0",
       tail1=[".5:16 .58:-10 .66:8 .74:-10 .84:16 .92:-10 1.02:26 1.1:-14 1.3:0"],
       **free(.42, 1.16, ".4:0 .5:98 .58:-6 .74:-4 .84:98 .92:-6 1.02:110 1.1:-8 1.22:0", ".4:0 .58:4 .66:-92 .74:8 .92:6 1.02:-100 1.1:14 1.22:0"))
    # Colpito: vola via, le falci all'aria; ricade avanti, le ripianta larghe appena in tempo e ci dondola sopra.
    do("colpito", 0.9, x=".07:-22 .2:-20 .34:-4 .5:-12 .66:-2 .84:0", roll=".07:-32 .2:6 .3:20 .44:-9 .58:6 .72:-2 .84:0", y=".07:14 .2:2 .3:-2 .42:0", squash=".07:-.05 .2:.05 .3:.14 .44:.02 .58:.05 .74:0", head=".07:-14 .2:12 .32:6 .46:-6 .6:4 .74:0", ears=".07:-38 .22:20 .36:-24 .52:8 .7:0", lid=".04:1 .3:1 .38:0 .5:0 .54:1 .6:0", front=".02:0 .06:1 .16:1 .2:0", back=".02:0 .06:1 .16:1 .2:0", hn_g=".07:-20 .18:0", hf_g=".07:-24 .18:0",
       fn_x=".22:0 .28:28 .5:28 .6:12 .78:0", fn_y=".5:0 .57:10 .64:0 .7:6 .78:0", ff_x=".22:0 .28:30 .56:30 .66:10 .84:0", ff_y=".56:0 .63:10 .7:0", tail1=[".07:30 .22:-10 .4:14 .6:0", flap(.08, .5, 14.0)],
       **free(.05, .22, "0:0 .07:-64 .15:-56 .28:0", "0:0 .07:-76 .15:-64 .28:0", 0.05))
    # Schiva: si chiude a sasso: giu' piatto dietro la falce, orecchie spente, ali sopra la testa. Il colpo passa e lui sbircia.
    do("schiva", squash=".09:.34 .32:.32 .47:0", x=".09:-14 .33:-14 .5:0", roll=".09:8 .2:4 .33:10 .47:0", head=".09:12 .16:4 .23:14 .32:10 .46:0", nod=".09:16 .32:16 .45:0", lid=".05:1 .25:1 .29:.3 .4:0", ears=".09:-52 .32:-50 .47:0", tail1=".09:44 .32:42 .49:0", **free(.07, .36, "0:0 .09:-46 .32:-46 .46:0", "0:0 .09:42 .32:40 .46:0", 0.06))
    do("balza", y="0:-1 .1:16 .24:40 .36:12 .42:0 .5:5 .58:0", squash="0:.2 .1:-.1 .32:-.05 .43:.2 .54:0", roll="0:8 .13:-18 .3:12 .42:4 .54:0", head="0:6 .14:-8 .3:4 .44:10 .57:0", front="0:0 .05:1 .34:1 .41:0", back="0:0 .06:1 .34:1 .41:0", hn_g="0:0 .15:30 .38:0", hf_g="0:0 .15:28 .38:0", ears="0:-14 .14:-36 .34:14 .45:26 .6:0", lid=".38:0 .43:1 .52:0", tail1=["0:-10 .12:20 .34:22 .44:-12 .57:0", ".06~.4:0:20:.035"],
       **free(.08, .34, "0:0 .14:58 .26:50 .42:0", "0:0 .14:46 .26:40 .42:0", 0.07))
    # Cade: una falce slitta, poi l'altra; il testone arriva a terra per primo e il corpo gli si affloscia dietro.
    do("cade", x=".07:-10 .2:4 .4:-6 1.0:-6", roll=".07:-16 .2:14 .34:14 .46:-2 1.0:-2", hn_x=".3:0 .5:-16 1.0:-16", hn_g=".3:0 .5:-14 1.0:-14", hn_y=".3:0 .5:22 1.0:22", hf_x=".3:0 .5:12 1.0:12", hf_g=".3:0 .5:-30 1.0:-30", y=".07:6 .16:0", squash=".07:-.05 .2:.06 .36:.3 .44:.22 .54:.37 1.0:.37", reach=".2:0 .36:22 1.0:20", nod=".2:4 .37:62 .45:50 .55:70 1.0:70", head=".07:-14 .2:10 .36:-4 .46:-14 .56:-8 .7:-10 1.0:-10", lid=".05:1 .14:0 .24:.2 .36:1 1.0:1",
       ear_near=".07:-20 .2:12 .38:-20 .5:-40 .62:-30 .74:-34 1.0:-34", ear_far=".07:16 .2:-8 .38:20 .52:96 .62:84 .74:92 1.0:92", tail1=[".07:26 .24:18 .5:4 .6:14 .72:9 1.0:9", flap(.08, .3, 12.0)],
       blade_near=".08:0 .2:26 .4:64 .5:58 1.0:58", blade_far=".12:0 .24:-20 .42:-62 .52:-58 1.0:-58", blade_near_largo=".06:0 .12:1 1.0:1", blade_far_largo=".1:0 .16:1 1.0:1")
    # Si rialza: prima le orecchie, una per volta. Poi pianta una falce, pianta l'altra, e si tira su con le braccia. Si sgrulla le ali.
    made["si_rialza"] = rise(r, made["cade"], 1.3, (0.42, 0.8), ear_near=".08:0 .16:44 .24:30 .4:44 .56:12 .8:10 .94:0", ear_far=".2:0 .28:-60 .36:-40 .46:-56 .64:-6 .9:0", lid=".22:0 .27:-.7 .33:0 .4:-1 .66:-.4 .8:0", squash=".42:0 .54:-.05 .66:.06 .82:-.09 .94:.07 1.06:0", nod=".3:0 .4:-14 .5:0 .7:-4 .86:0", head=".3:0 .4:-6 .6:14 .8:-12 .94:6 1.06:0", y=".7:0 .84:7 .94:-2 1.04:0",
                             roll=".42:0 .56:8 .82:-9 .94:3 1.06:0", tail1=[".6:0 .8:20 1.04:14 1.18:0", ".8~1.12:0:18:.035"])
    # Stanco: curvo sulle stampelle larghe, il testone pende; una falce scivola, e lui la riprende. Impaurito: nascosto dietro la falce. Pronto: una falce gia' alzata.
    do("stanco", 3.2, loop=True, squash=wave(0.03, 0.0, 1, 0.17), roll="0:9 1.9:12 2.1:18 2.3:8 3.2:9", head=wave(4.0, 0.1, 1, 10.0), nod=wave(4.0, 0.15, 1, 16.0), reach=6.0, lid="0:.5 1.3:.75 1.6:1 2.05:1 2.14:0 2.4:.4 3.2:.5", ears=wave(4.0, 0.2, 1, -38.0), fn_x="0:-20 1.9:-22 2.06:-40 2.2:-40 2.4:-20 3.2:-20", fn_y="0:0 2.2:0 2.3:8 2.4:0 3.2:0", ff_x=20.0, tail1=wave(5.0, 0.1, 1, -15.0))
    do("teme", 1.0, loop=True, squash=0.2, x=lambda p: -8.0 + 1.6 * np.sin(TAU * 11 * p), roll=-9.0, head=[14.0, lambda p: 1.2 * np.sin(TAU * 11 * (p - 0.02))], nod=12.0, lid="0:.1 .4:.1 .46:1 .54:1 .6:.1 1.0:.1", ears=lambda p: -48.0 + 3.0 * np.sin(TAU * 13 * p), tail1=lambda p: 34.0 + 3.5 * np.sin(TAU * 13 * p),
       blade_near=lambda p: -116.0 + 2.5 * np.sin(TAU * 13 * p), blade_near_largo=1.0, blade_far=-14.0, blade_far_largo=1.0)
    do("pronto", 0.9, loop=True, squash=wave(0.03, 0.1, 2, 0.12), roll="0:9 .12:13 .3:8 .5:12 .74:7.5 .9:9", x="0:4 .14:6 .34:3 .52:5.5 .78:3 .9:4", head=-10.0, lid=0.25, ears=wave(4.0, 0.2, 2, 14.0), tail1=[wave(4.0, 0.1, 2, 14.0), whirr(7.0, 8)], blade_near=wave(5.0, 0.0, 2, 94.0), blade_far=wave(5.0, 0.2, 2, -52.0), blade_near_largo=1.0, blade_far_largo=1.0, hn_x=-6.0)
    # Contento: frulla e resta su un attimo, sorpreso, a scalciare. Vinto: le falci al cielo, poi il grande inchino con le ali alzate.
    do("esulta", y=".09:-2 .19:36 .28:46 .36:40 .44:46 .53:0 .6:6 .67:0", squash=".08:.2 .17:-.08 .44:-.06 .53:.18 .65:0", roll=".09:6 .19:-14 .28:12 .36:-12 .44:10 .53:2 .62:0", front=".09:0 .13:1 .47:1 .52:0", back=".09:0 .13:1 .47:1 .52:0", hn_g=".12:0 .19:34 .28:-24 .36:34 .44:-20 .52:0", hf_g=".12:0 .19:-24 .28:34 .36:-24 .44:28 .52:0", head=".09:8 .19:-8 .28:8 .36:-8 .44:4 .54:8 .66:0", lid=".09:0 .14:1 .5:1 .6:0", ears=".09:-16 .2:26 .44:26 .54:-26 .67:0", tail1=[".09:-14 .2:24 .44:24 .54:-12 .67:0", flap(.12, .5, 22.0, 0.0, .03)],
       **free(.12, .48, ".06:0 .19:62 .28:40 .36:62 .44:40 .54:0", ".06:0 .19:-34 .28:-56 .36:-34 .44:-56 .54:0", 0.06))
    do("trionfa", y=".1:-2 .22:26 .32:0 .4:3 .5:0", squash=".09:.18 .2:-.1 .33:.1 .44:-.05 .56:-.05 .68:.1 .92:.1 1.06:0", roll=".09:8 .22:-20 .5:-20 .68:28 .92:28 1.08:0", x=".22:0 .5:2 .68:-8 .92:-8 1.08:0", front=".1:0 .14:1 .27:1 .32:0", back=".1:0 .14:1 .27:1 .32:0", head=".1:8 .24:6 .5:4 .68:8 .92:8 1.08:0", ears=".1:-20 .24:28 .5:24 .68:-34 .92:-30 1.08:0", lid=".22:0 .28:.6 .5:.6 .62:1 .94:1 1.04:0", tail1=[".1:-12 .24:24 .5:20 .68:40 .92:38 1.1:0", ".2~.54:0:14:.035"],
       **free(.16, .98, ".08:0 .22:112 .3:104 .5:108 .68:-52 .92:-50 1.08:0", ".08:0 .22:-98 .3:-92 .5:-96 .68:46 .92:44 1.08:0", 0.08))
    do("sussulta", y=".07:22 .13:24 .18:2 .19:0", squash=".03:.05 .07:-.12 .19:.18 .32:0", x=".07:-7 .3:-5 .46:0", roll=".07:-16 .19:5 .32:0", front=".02:0 .05:1 .14:1 .18:0", back=".02:0 .05:1 .14:1 .18:0", hn_g=".07:-26 .17:0", hf_g=".07:26 .17:0", head=".07:-8 .2:8 .34:0", ears=".06:36 .16:34 .3:-14 .44:0", lid=".09:0 .18:1 .26:0", tail1=[".07:28 .3:0", flap(.05, .24, 14.0)], **free(.05, .14, "0:0 .07:44 .2:0", "0:0 .07:-58 .2:0", 0.05))
    return made
