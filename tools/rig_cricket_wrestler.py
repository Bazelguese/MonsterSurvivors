"""Grillo lottatore, stadio 2: il giovane lottatore. Basso, piantato, gira attorno all'avversario e lo provoca frustando le antenne;
finte col busto, e poi la presa: le mandibole afferrano, il collo solleva, il busto torce. Non salta quasi mai: spinge.
Piomba con tutto il peso del petto e spinge ancora da terra; scalda il fuoco battendo le mandibole; posa tirando una riga per terra col
piede artigliato, il bordo del ring; chiama tamburellando a terra; incita schioccando le antenne come fruste; incassa puntando i
piedi e scivolando indietro; schiva passando sotto; torna indietro in guardia; se cade e' un KO, rovesciato sulla schiena con le
zampe raccolte; si rialza di reni; esulta a pugni a terra; vince battendo il piede come i lottatori di sumo."""

import numpy as np

from rig_ant import touch
from rig_cricket import feet, flames, flicker, leash, scaled, settle, shut, writer
from rig_four import TAU, follow, gait, layers
from rig_moves import wave

NEAR = {"ear_near": 0.42, "ear_near2": 0.32, "ear_near3": 0.3, "ear_near4": 0.26}     # gradi: + = in avanti e giu', - = indietro
FAR = {"ear_far": 0.42, "ear_far2": 0.32, "ear_far3": 0.3, "ear_far4": 0.26}
LICKS = {"lick_n": (9.0, 0.16, 1.3, 0.1), "lick_f": (9.0, 0.16, 1.45, 0.5)}
CHAINS = [("ear_near", "ear_near2", "ear_near3", "ear_near4"), ("ear_far", "ear_far2", "ear_far3", "ear_far4")]
PROWL = (0.0, 0.5, 0.52, 0.02, 0.0, 0.94)          # quando si posa ogni zampa: fn, ff, hn, hf, mn, mf
MOST = {"all": 1.25, "hn": 1.12, "hf": 1.12}
HIND, HANDS = ("hn", "hf"), ("fn", "ff")


def jaws(line):
    """Le mandibole: + = si aprono tutte e due."""
    return {"jaw_near": line, "jaw_far": scaled(line, -0.9) if isinstance(line, str) else (lambda p: -0.9 * line(p))}


def clips(r, body, hull):
    made, do, hold = writer(r)
    near, far = (lambda how: follow(NEAR, how, 0.03)), (lambda how: follow(FAR, how, 0.03))
    # Fermo: in guardia bassa. Dondola il peso da una zampa all'altra, saggia le mandibole, e ogni tanto una frustata d'antenna.
    do("fermo", 4.4, near(["0:0 1.2:-8 1.5:-20 1.66:34 1.85:-6 2.2:4 4.4:0", wave(5.0, 0.1, 2)]), far(["0:0 2.6:4 2.95:-18 3.12:36 3.3:-4 3.7:4 4.4:0", wave(5.0, 0.35, 2)]), jaws("0:0 .5:0 .9:16 1.0:-5 1.12:0 2.2:0 2.6:20 2.72:-6 2.86:0 4.4:0"), loop=True,
       x=wave(5.0, 0.0, 2), y=wave(2.2, 0.2, 4, -2.2), roll=wave(1.6, 0.15, 2), hips=wave(2.2, 0.4, 2), head=["0:0 1.4:-3 1.66:4 1.9:0 2.9:-3 3.12:4 3.4:0 4.4:0", wave(2.0, 0.3, 2)], lid=".7:0 .76:1 .84:0 3.5:0 3.56:1 3.64:0", bud_near="1.5:0 1.66:-10 1.9:0 2.9:0 3.12:-10 3.4:0")
    # Cammina girando attorno all'avversario: passi lenti e larghi, il busto che va giu' su ogni appoggio, la testa ferma su di lui.
    made["cammina"] = gait(r, 0.86, PROWL, 0.62, 26.0, (9.0, 12.0), curl=(8.0, 6.0), y=wave(3.0, 0.1, 2, -5.0), x=wave(2.5, 0.0, 2), roll=wave(3.2, 0.2, 1, 1.5), hips=wave(3.5, 0.6, 1), head=wave(3.4, 0.7, 1, -1.5), nod=wave(1.5, 0.2, 2),
                           **layers(near(wave(12.0, 0.0, 1, 2.0)), far(wave(12.0, 0.5, 1, 2.0)), jaws(wave(5.0, 0.1, 1, 4.0))))
    # Corre a testa bassa, come un ariete: il busto quasi fermo, le zampe che vanno.
    made["corre"] = gait(r, 0.5, PROWL, 0.44, 40.0, (11.0, 16.0), curl=(16.0, 14.0), y=wave(3.5, 0.15, 2, -9.0), x=wave(2.0, 0.1, 2, 3.0), roll=wave(2.4, 0.25, 2, 6.0), hips=wave(4.0, 0.5, 2, -3.0), head=wave(2.6, 0.45, 2, 3.0),
                         **layers(near(wave(7.0, 0.3, 2, -14.0)), far(wave(7.0, 0.4, 2, -20.0)), jaws(wave(4.0, 0.2, 2, 8.0))))
    # Galoppa: la carica. Una spinta lunga di tutte e due le zampe da salto, rasoterra, e gli artigli davanti che agguantano il terreno.
    made["galoppa"] = gait(r, 0.3667, (0.44, 0.52, 0.0, 0.06, 0.4, 0.58), 0.29, 61.0, (15.0, 14.0), curl=(24.0, 26.0), y=wave(7.0, 0.52, 1, -4.0), x=wave(6.0, 0.4, 1, 2.0), roll=wave(6.5, 0.02, 1, 3.0), hips=wave(9.0, 0.3, 1), head=wave(6.0, 0.3, 1, 1.0),
                           **layers(near(wave(12.0, 0.2, 1, -26.0)), far(wave(12.0, 0.28, 1, -34.0)), jaws(wave(12.0, 0.7, 1, 12.0))))
    for title in ("cammina", "corre", "galoppa"):
        hold(title, {})
    # Morde: la presa. Entra basso a mandibole spalancate, CLAC, solleva di peso inarcandosi, torce e butta giu'.
    do("morde", near(".2:-16 .34:-26 .46:20 .56:-10 .7:-34 .84:30 1.0:-4 1.14:0"), far(".2:-20 .34:-32 .46:14 .56:-14 .7:-40 .84:24 1.0:-6 1.14:0"), jaws(".12:6 .34:46 .42:50 .465:-16 .74:-16 .82:34 .94:10 1.05:0"),
       feet(HANDS, ".3:0 .42:30 .92:30 1.06:0", ".3:0 .36:14 .43:0 .92:0 .98:8 1.05:0"), mf_x=".32:0 .44:22 .94:22 1.06:0", mf_y=".32:0 .38:10 .45:0 .94:0 1.0:8 1.06:0", hf_x=".8:0 .9:12 1.0:0", hf_y=".8:0 .86:9 .92:0",
       x=".2:-14 .34:-20 .46:44 .58:36 .7:24 .84:40 .96:20 1.1:0", y=".2:-9 .34:-14 .46:-15 .58:-6 .7:8 .84:-14 .94:-8 1.1:0", roll=".34:4 .46:11 .58:-8 .7:-28 .76:-27 .85:14 .95:5 1.1:0", head=".34:-10 .46:10 .58:-10 .7:-20 .84:20 .95:5 1.1:0", nod=".7:0 .84:6 1.0:0",
       hips=".34:-4 .46:-8 .7:12 .84:-6 1.0:0", squash=".34:.04 .46:-.05 .7:-.05 .84:.07 .96:0", lid=".62:0 .7:.6 .8:.6 .86:0", fire=".34:.7 .5:1.2 .7:1.5 .86:.8 1.1:1", bud_near=".6:0 .7:-14 .84:8 1.0:0")
    # Piomba: si butta di petto. Sale corto, ricade con tutto il peso su artigli e mandibole, e da terra spinge ancora con le zampe dietro.
    do("piomba", near(".18:-16 .3:-24 .45:-34 .6:-20 .69:50 .8:10 .95:-14 1.2:0"), far(".18:-20 .3:-30 .45:-42 .6:-26 .69:40 .8:4 .95:-18 1.2:0"), jaws(".3:0 .55:44 .66:44 .7:-10 .9:6 1.1:0"),
       feet(HIND, ".28:0 .34:-36 .46:-30 .6:-8 .68:0 .76:-34 .9:-34 1.05:0", ".3:0 .36:6 .5:14 .62:10 .68:0 .93:0 .98:10 1.05:0"), feet(HANDS, ".26:0 .4:20 .54:26 .67:44 .92:44 1.08:0", ".26:0 .4:46 .54:44 .67:0 .92:0 1.0:10 1.07:0"), mf_x=".3:0 .5:14 .68:32 .94:32 1.08:0", mf_y=".28:0 .42:24 .56:20 .68:0 .94:0 1.0:8 1.06:0",
       x=".18:-10 .28:-12 .45:18 .6:32 .69:40 .8:52 .92:46 1.1:0", y=".18:-14 .28:-18 .4:32 .5:40 .6:22 .69:-27 .78:-22 .92:-20 1.04:3 1.16:0", roll=".18:4 .28:6 .4:-34 .5:-26 .6:0 .69:15 .8:9 .92:6 1.06:-3 1.2:0", back=".28:0 .34:1 .62:1 .68:0",
       hips=".28:-6 .4:14 .69:-10 .8:-4 1.0:0", head=".18:4 .28:8 .42:-14 .6:4 .69:-4 .8:-8 .95:-4 1.2:0", squash=".28:.05 .4:-.06 .6:-.02 .69:.1 .8:.02 1.0:0", lid=".64:0 .69:1 .8:.5 .92:0", fire=".28:.55 .4:1.3 .68:1.2 .74:.7 .86:1.3 1.1:1", bud_near=".4:-14 .7:10 .9:0")
    # Soffia: batte le mandibole una, due volte per scaldarle, si gonfia, e le spara avanti spalancate con tutto il collo.
    do("soffia", near(".1:-6 .24:-30 .34:44 .5:34 .7:-8 1.0:0"), far(".1:-6 .24:-36 .34:34 .5:26 .7:-10 1.0:0"), jaws(".05:26 .09:-14 .14:28 .185:-14 .26:12 .34:62 .5:58 .62:-10 .78:4 .95:0"),
       feet(HANDS, ".16:0 .24:-4 .34:30 .56:30 .74:0", ".16:0 .24:16 .33:0 .56:0 .65:9 .74:0", 0.01), feet(("mf",), ".26:0 .34:20 .56:20 .74:0"), x=".09:2 .24:-26 .34:46 .42:40 .5:43 .68:-3 .9:0", y=".09:-3 .24:3 .34:-16 .5:-15 .68:-4 .9:0", roll=".09:3 .24:-27 .34:12 .5:10 .68:-3 .9:0", head=".05:-4 .09:7 .14:-4 .185:7 .24:-16 .34:-7 .42:-10 .5:-7 .68:4 .9:0", reach=".24:4 .34:-13 .5:-11 .66:0",
       hips=".24:8 .34:-8 .5:-6 .7:0", squash=".24:-.05 .34:-.03 .5:-.02 .64:.05 .8:0", lid=".22:0 .28:.6 .32:0 .5:0 .6:.6 .7:0", fire=".09:1.2 .24:.55 .36:2.0 .48:1.8 .6:.6 .95:1", bud_near=".24:-14 .34:12 .5:8 .7:0", bud_rear=".24:-8 .34:8 .7:0")
    # Posa: tira la riga del ring. Alza il piede artigliato, lo pianta lontano davanti, e lo trascina indietro fino a se'; poi la guarda.
    do("posa", near(".2:10 .34:24 .5:16 .74:-18 .92:-4 1.1:0"), far(".2:-10 .34:-16 .5:8 .74:26 .92:6 1.1:0"), jaws(".34:-6 .5:10 .74:14 .95:0"), {"fn_x": ".08:0 .24:40 .335:58 .46:58 .8:-6 .98:0", "fn_y": ".06:0 .2:46 .28:48 .34:0 .8:0 .88:10 .97:0"},
       x=".12:-7 .24:-6 .34:12 .48:10 .8:-15 .98:-3 1.1:0", y=".12:-7 .24:9 .34:-14 .48:-17 .8:-13 .98:-2 1.1:0", roll=".12:2 .24:-21 .34:8 .48:9 .8:4 .98:1 1.1:0", head=".24:-4 .34:7 .48:9 .8:18 .94:8 1.1:0", hips=".24:6 .34:-6 .8:7 1.0:0", squash=".24:-.03 .34:.06 .46:.01 1.0:0", lid=".32:0 .35:.6 .44:.25 .8:.4 .95:0", fire=".24:.8 .36:1.3 .5:.9 .8:1.5 1.05:1")
    # Chiama: le ali vere non le ha ancora. Tamburella a terra coi piedi davanti, sempre piu' forte, e gli abbozzi d'ala ronzano.
    beat = lambda start, times: " ".join(f"{start + .12 * k:.2f}:0 {start + .12 * k + .05:.2f}:{14 + 5 * k} {start + .12 * k + .1:.2f}:0" for k in range(times))
    buzz = lambda size: (lambda p: size * np.sin(TAU * 26 * p) * np.clip((np.asarray(p) - 0.2) / 0.12, 0, 1) * np.clip((0.84 - np.asarray(p)) / 0.12, 0, 1))
    do("chiama", near(".2:-20 .36:14 .48:-14 .6:18 .72:-14 .84:22 1.05:-4 1.28:0"), far(".2:-26 .36:4 .48:-24 .6:8 .72:-24 .84:12 1.05:-6 1.28:0"), jaws(".2:10 .28:-8 .4:14 .52:-8 .64:16 .76:-8 .86:44 1.0:30 1.12:0"),
       {"fn_y": beat(.28, 5), "ff_y": beat(.34, 5), "fn_x": ".2:0 .3:8 .92:8 1.06:0", "ff_x": ".2:0 .3:6 .92:6 1.06:0"}, x=".14:-5 .28:-9 .8:-9 .88:10 1.0:8 1.18:0", y=[".14:-8 .28:-9 .8:-9 .88:4 1.0:2 1.18:0", lambda p: 1.8 * np.sin(TAU * p / 0.12) * ((np.asarray(p) > .28) & (np.asarray(p) < .82))], roll=".14:3 .28:-7 .78:-9 .88:-16 1.0:-13 1.18:0",
       head=[".28:8 .78:10 .88:-20 1.0:-17 1.18:0", lambda p: 4.0 * np.sin(TAU * p / 0.12 + 1.0) * ((np.asarray(p) > .28) & (np.asarray(p) < .82))], hips=".28:7 .8:7 1.1:0", bud_near=[".2:-12 .84:-12 1.0:0", buzz(11.0)], bud_rear=[".2:-8 .84:-8 1.0:0", buzz(-9.0)], lid=".4:0 .5:.5 .78:.5 .86:0", fire=".28:.7 .5:1.0 .8:1.3 .9:2.0 1.05:1.5 1.3:1")
    # Incita: le antenne sono fruste. Una schiocca per terra davanti, poi l'altra, poi tutte e due insieme: "sotto!".
    do("incita", near(".18:-30 .3:86 .38:70 .6:-6 .8:-30 1.0:-34 1.1:94 1.2:76 1.45:0"), far(".18:-14 .46:-34 .58:90 .66:72 .86:-28 1.0:-36 1.12:90 1.22:70 1.45:0"), jaws(".26:0 .3:22 .44:0 .55:0 .59:22 .74:0 1.0:-8 1.1:44 1.24:30 1.42:0"),
       feet(HANDS, "1.0:0 1.1:16 1.28:16 1.42:0", "1.0:0 1.05:10 1.1:0"), x=".18:-6 .3:8 .42:2 .52:-4 .6:9 .74:2 .98:-14 1.1:22 1.22:18 1.44:0", y=".18:-4 .3:-10 .42:-5 .58:-11 .74:-5 .98:2 1.1:-14 1.22:-11 1.44:0", roll=".18:-6 .3:6 .42:0 .52:-5 .6:6 .74:0 .98:-15 1.1:9 1.22:6 1.44:0",
       head=".18:-10 .3:13 .42:2 .52:-8 .6:14 .74:2 .98:-14 1.1:7 1.22:2 1.44:0", hips=".3:-4 .6:-4 .98:9 1.1:-6 1.4:0", squash=".98:-.03 1.1:.06 1.22:0", lid=".28:0 .32:.6 .4:0 .56:0 .6:.6 .7:0", fire=".3:1.3 .44:.9 .6:1.4 .8:.8 1.0:.6 1.12:1.9 1.3:1.3 1.5:1", bud_near=".98:-12 1.1:10 1.3:0")
    # Colpito: non vola. La testa gira col colpo, i piedi puntati arano il terreno all'indietro, un ginocchio cede; poi si rimette sotto.
    do("colpito", 0.95, near(".06:44 .16:-30 .34:-10 .5:16 .72:-6 .92:0"), far(".06:36 .16:-38 .34:-16 .5:10 .72:-8 .92:0"), jaws(".05:40 .2:16 .4:-8 .62:20 .8:0"), feet(HANDS + ("mf",), ".04:0 .22:-20 .34:-24 .66:-24 .84:0", ".64:0 .74:9 .84:0", 0.03), feet(HIND, ".04:0 .22:-22 .34:-26 .7:-26 .88:0", ".7:0 .78:10 .87:0", 0.03),
       x=".06:-22 .2:-42 .32:-46 .5:-36 .66:-28 .86:0", y=".06:5 .18:-4 .32:-25 .42:-23 .54:-26 .7:-9 .88:0", roll=".06:-17 .16:-22 .32:10 .44:7 .54:9 .7:2 .88:0", head=".05:-32 .14:-28 .3:22 .42:12 .52:20 .66:-7 .86:0", hips=".06:10 .3:-10 .5:-6 .7:0", squash=".05:.05 .16:-.05 .32:.09 .44:.02 .7:0", lid=".02:1 .44:1 .56:.5 .68:0", fire=".05:.5 .2:.35 .45:.5 .66:1.4 .92:1", bud_near=".06:16 .3:-8 .6:0")
    # Schiva: passa sotto. Si schiaccia a terra e scivola avanti sotto il colpo, poi risale dall'altra parte gia' in guardia.
    do("schiva", near(".07:-20 .14:-44 .28:-50 .4:12 .54:0"), far(".07:-24 .14:-54 .28:-58 .4:8 .54:0"), jaws(".3:0 .38:24 .5:0"), feet(HANDS + ("mf",), ".04:0 .12:26 .3:26 .42:0", ".04:0 .08:7 .12:0 .32:0 .37:9 .42:0", 0.01), hn_x=".1:0 .2:-10 .4:0", hf_x=".1:0 .2:-10 .4:0",
       x=".05:-7 .14:26 .24:34 .34:20 .42:3 .54:0", y=".05:3 .13:-32 .26:-33 .36:-7 .44:4 .54:0", roll=".05:-5 .13:9 .26:4 .36:-10 .46:-2 .54:0", head=".05:-3 .13:12 .26:6 .36:-10 .46:0", reach=".13:-5 .28:-4 .4:0", hips=".13:-9 .26:-6 .38:5 .5:0", squash=".05:-.04 .13:.12 .26:.09 .37:-.05 .48:0", lid=".08:.8 .24:.6 .33:0", fire=".13:.45 .27:.5 .38:1.5 .54:1")
    # Torna indietro: uno scatto corto e basso, e atterra gia' in guardia, con un artiglio alto davanti al muso.
    do("balza", near("0:-34 .16:10 .34:20 .44:-18 .56:6 .68:0"), far("0:-40 .16:4 .34:14 .44:-22 .56:4 .68:0"), jaws("0:16 .2:0 .4:-6 .47:26 .58:0"), feet(HIND, "0:22 .12:28 .28:-6 .41:-8 .66:0", "0:4 .1:16 .2:22 .3:18 .41:0"), ff_x="0:0 .14:14 .3:-8 .42:-4 .62:0", ff_y="0:0 .08:12 .2:26 .3:18 .41:0", mf_x="0:0 .14:12 .3:-8 .42:-4 .62:0", mf_y="0:0 .08:12 .2:26 .3:18 .41:0",
       fn_x="0:0 .16:40 .3:70 .5:66 .64:0", fn_y="0:0 .1:18 .3:72 .44:78 .52:60 .64:0", x="0:22 .14:6 .32:-12 .42:-17 .54:-8 .68:0", y="0:-14 .1:6 .2:30 .3:18 .42:-18 .52:-13 .62:0 .69:0", roll="0:6 .14:-4 .3:-9 .43:-6 .54:-8 .66:0", head="0:-4 .16:4 .32:6 .43:8 .54:2 .68:0", hips="0:-8 .2:4 .43:7 .6:0", squash="0:.04 .12:-.05 .3:0 .42:.09 .54:0", fire="0:.8 .2:1.3 .43:.6 .55:1.2 .7:1")
    # Cade: resta su finche' puo'; poi il colpo lo alza, si rovescia all'indietro e batte la schiena. KO: le zampe si raccolgono e l'antenna ricade.
    do("cade", near(".08:30 .22:-20 .34:-40 .46:0 .7:0 1.0:0"), far(".08:24 .22:-26 .34:-34 .46:0 .7:0 1.0:0"), jaws(".06:40 .3:20 .42:34 .56:4 1.0:8"), x=".07:-12 .16:-8 .3:-26 .42:-34 .6:-36 1.0:-36", y=".07:-10 .16:-4 .28:44 .38:66 .46:68 .53:58 1.0:58", roll=".07:-10 .16:-4 .28:-70 .38:-142 .46:-160 .54:-150 .64:-154 1.0:-154",
       front=".18:0 .24:1 1.0:1", back=".2:0 .27:1 1.0:1", tumble=".18:0 .27:1 1.0:1", hn_x=".2:0 .34:0 .46:50 .56:92 .66:100 1.0:100", hn_y=".2:0 .34:10 .46:45 .56:32 .67:-26 .75:-18 .85:-27 1.0:-27", hf_x=".2:0 .34:0 .52:-4 .7:58 .82:50 1.0:54", hf_y=".2:0 .34:10 .5:74 .7:28 .82:44 1.0:39", fn_x=".2:0 .34:0 .44:-46 .56:-86 1.0:-83", fn_y=".2:0 .34:-4 .46:6 .58:-22 .7:-13 1.0:-17", ff_x=".2:0 .36:0 .5:20 .62:40 1.0:39", ff_y=".2:0 .36:-4 .5:0 .62:-32 .74:-25 1.0:-28", mf_y=".2:0 .6:-6 1.0:-6",
       head=".06:-26 .16:-12 .3:-8 .42:16 .52:-6 .62:2 1.0:0", hips=".28:-14 .44:10 .56:10 1.0:10", squash=".07:.05 .28:-.05 .43:.1 .54:0 .64:.02 1.0:0", lid=".02:.8 .14:.3 .3:1 1.0:1", fire="0:1 .1:.7 .28:.6 .38:.1 .52:.1 .66:.3 1.0:.24")
    # Si rialza di reni: dondola una volta sulla schiena, carica le zampe da salto, colpo di reni e ruota giu' sui piedi.
    do("si_rialza", 1.35, near("0:0 .2:0 .4:-30 .6:-54 .76:20 .92:-12 1.1:0"), far("0:0 .2:0 .4:-34 .6:-60 .76:14 .92:-14 1.1:0"), jaws("0:8 .3:8 .4:-8 .66:20 .8:36 1.0:0"), x="0:-36 .2:-38 .34:-32 .48:-42 .62:-20 .76:-3 .92:0", y="0:58 .2:59 .34:58 .44:62 .52:80 .6:64 .68:30 .78:-20 .9:2 1.0:0", roll="0:-154 .14:-154 .28:-166 .46:-136 .58:-84 .68:-24 .78:8 .9:-3 1.0:0",
       front="0:1 .6:1 .74:0", back="0:1 .62:1 .76:0", tumble="0:1 .6:1 .74:0", hn_x="0:100 .06:100 .13:92 .2:54 .3:0 .38:-40 .46:-34 .55:0 .74:0", hn_y="0:-27 .06:-27 .13:14 .2:40 .3:53 .38:35 .46:66 .55:30 .72:0", hf_x="0:54 .12:54 .24:9 .34:-35 .46:-34 .56:0 .75:0", hf_y="0:39 .12:39 .24:61 .34:50 .46:66 .56:30 .72:0", fn_x="0:-83 .3:-83 .5:0 .74:0", fn_y="0:-17 .3:-20 .4:4 .5:0 .72:0", ff_x="0:39 .3:39 .5:6 .74:0", ff_y="0:-28 .3:-28 .5:0", mf_y="0:-6 .3:-8 .5:0",
       head="0:0 .2:0 .32:8 .48:-14 .64:-8 .78:12 .92:-3 1.05:0", hips="0:10 .3:12 .5:-16 .68:6 .78:-6 .95:0", squash="0:0 .34:.05 .5:-.06 .66:-.03 .78:.1 .9:0", lid="0:1 .18:1 .3:.5 .5:.7 .66:0 .77:.7 .86:0", fire="0:.24 .3:.35 .5:1.3 .66:1.6 .8:.7 1.0:1.2 1.35:1")
    # Stanco: appoggiato sugli artigli, la testa che pende, le mandibole molli; le antenne, chi perde le abbassa, strisciano per terra.
    breath = wave(1.0, 0.0, 3)
    do("stanco", 3.6, near([62.0, wave(6.0, 0.2, 3)]), far([54.0, wave(6.0, 0.35, 3)]), jaws(wave(7.0, 0.3, 3, 14.0)), {"fn_x": 10.0, "ff_x": 8.0}, loop=True, x=[7.0, wave(2.0, 0.1, 3)], y=[-20.0, wave(4.0, 0.0, 3), "0:0 2.4:0 2.7:-5 3.0:0 3.6:0"], roll=[8.0, wave(1.8, 0.1, 3)], hips=[-7.0, wave(2.5, 0.3, 3)], head=[17.0, wave(4.0, 0.25, 3)], nod=5.0,
       squash=[0.02, wave(0.025, 0.5, 3)], lid="0:.55 1.2:.75 2.2:.6 2.6:1 2.9:.8 3.6:.55", hf_x="0:0 2.4:0 2.7:-10 3.0:0", fire="0:.4 1.8:.3 2.6:.24 3.6:.4")
    # Impaurito: si tira indietro sulle zampe da salto con un artiglio alzato davanti, le antenne tese all'indietro; trema, e fa mezza finta di colpire.
    shake = lambda v, late=0.0: lambda p: v * np.sin(TAU * 17.5 * np.asarray(p) + late)
    do("teme", 1.6, near([-46.0, shake(2.0)]), far([-56.0, shake(2.0, 2.0)]), jaws("0:-8 .9:-8 1.0:26 1.12:-8 1.6:-8"), {"fn_x": "0:14 .9:14 1.0:30 1.14:12 1.6:14", "fn_y": "0:34 .9:36 1.0:22 1.14:38 1.6:34", "ff_x": -10.0, "mf_x": -8.0}, loop=True, x=["0:-22 .9:-23 1.0:-13 1.14:-24 1.6:-22", shake(0.9, 1.0)], y=[-14.0, shake(0.7)], roll=["0:-13 .9:-14 1.0:-7 1.14:-15 1.6:-13", shake(0.5)],
       head=["0:14 .9:15 1.0:4 1.14:16 1.6:14", shake(1.0, 1.5)], hips=[9.0, shake(1.0, 2.0)], reach="0:5 .9:5 1.0:-2 1.14:6 1.6:5", squash=0.03, lid="0:.35 .5:.35 .55:1 .62:.35 .9:.35 1.0:0 1.2:.35 1.6:.35", bud_near=[-10.0, shake(4.0)], fire=lambda p: 0.6 + 0.06 * np.sin(TAU * 2.5 * p))
    # Pronto: si molleggia come un pugile, spalla avanti e spalla indietro, le antenne che cercano l'altro.
    do("pronto", 1.3, near([24.0, wave(17.0, 0.1, 1), wave(6.0, 0.0, 2)]), far([22.0, wave(17.0, 0.6, 1), wave(6.0, 0.5, 2)]), jaws(wave(11.0, 0.3, 2, 14.0)), {"fn_y": lambda p: 9.0 * np.clip(np.sin(TAU * p), 0, 1), "ff_y": lambda p: 9.0 * np.clip(-np.sin(TAU * p), 0, 1), "fn_x": wave(4.0, 0.0, 1, 4.0), "ff_x": wave(4.0, 0.5, 1, 4.0)}, loop=True,
       x=[4.0, wave(8.0, 0.25, 1)], y=[-10.0, wave(3.6, 0.1, 2)], roll=[2.0, wave(4.5, 0.3, 1)], hips=[-4.0, wave(4.5, 0.6, 1)], head=[-2.0, wave(4.5, 0.75, 1)], bud_near=wave(5.0, 0.3, 2, -5.0), fire=lambda p: 1.15 + 0.2 * np.sin(2 * TAU * (p - 0.1)))
    # Contento: si alza a braccia larghe e batte i due artigli per terra. Bum!
    do("esulta", near(".08:-14 .22:-40 .33:50 .46:4 .62:0"), far(".08:-18 .22:-48 .33:42 .46:0 .62:0"), jaws(".2:40 .3:40 .34:-10 .46:16 .58:0"), feet(HANDS, ".08:0 .2:30 .28:34 .34:16 .5:12 .62:0", ".08:0 .2:66 .27:64 .335:0", 0.012), mf_x=".1:0 .22:12 .34:8 .56:0", mf_y=".1:0 .22:34 .28:32 .345:0",
       x=".08:-4 .22:-8 .34:16 .48:8 .63:0", y=".08:-11 .2:18 .27:16 .345:-20 .45:-9 .56:2 .64:0", roll=".08:4 .2:-34 .27:-32 .345:10 .46:3 .6:0", head=".08:6 .2:-10 .27:-12 .345:7 .46:-9 .6:0", hips=".2:14 .345:-9 .5:0", squash=".08:.05 .2:-.06 .345:.11 .46:0", lid=".12:0 .2:.8 .3:.8 .36:0", fire=".08:.7 .22:1.6 .345:.6 .42:1.7 .64:1", bud_near=".2:-14 .345:12 .5:0")
    # Vinto: come i lottatori di sumo. Si sbilancia tutto sugli artigli, alza alta la zampa da salto, la pianta che trema il ring; poi petto in fuori e mandibole al cielo.
    do("trionfa", near(".14:14 .34:30 .43:-22 .6:-10 .74:-46 .94:-40 1.1:0"), far(".14:10 .34:22 .43:-26 .6:-14 .74:-54 .94:-48 1.1:0"), jaws(".34:-8 .43:20 .56:-6 .72:52 .8:30 .86:52 .94:44 1.08:0"), hn_x=".1:0 .2:-22 .33:-34 .42:-12 .98:-12 1.1:0", hn_y=".1:0 .2:40 .32:78 .425:0 .98:0 1.04:8 1.1:0", fn_x=".5:0 .66:16 .72:24 .96:20 1.08:0", fn_y=".5:0 .66:54 .72:62 .8:50 .87:62 .96:46 1.07:0", ff_x=".52:0 .74:18 .96:14 1.08:0", ff_y=".52:0 .68:50 .76:58 .83:46 .9:58 .97:42 1.07:0",
       x=".12:6 .32:16 .43:-2 .56:-4 .74:-6 .94:-4 1.1:0", y=".12:-9 .32:-4 .43:-17 .54:-12 .62:-14 .74:14 .84:10 .94:12 1.03:-6 1.11:0", roll=".12:4 .32:19 .43:-5 .56:2 .74:-34 .84:-31 .94:-33 1.04:3 1.11:0", head=".12:4 .32:-14 .43:12 .56:8 .74:-18 .84:-10 .94:-16 1.05:2 1.11:0", hips=".32:10 .43:-10 .6:-3 .74:12 1.05:0",
       squash=".32:-.03 .43:.1 .54:.02 .62:.04 .74:-.07 .94:-.03 1.03:.05 1.11:0", lid=".26:0 .32:.5 .42:1 .5:0 .72:.6 .95:.6 1.04:0", fire=".32:1.3 .43:.5 .56:.9 .74:2.0 .94:1.7 1.12:1", bud_near=".43:12 .6:0 .74:-16 .94:-14 1.1:0")
    # Sussulta: si raccoglie in guardia di colpo, mandibole aperte, le antenne tese avanti a cercare chi e' stato.
    do("sussulta", near(".05:-30 .12:-48 .26:40 .42:34 .57:0"), far(".05:-34 .12:-56 .26:28 .42:22 .57:0"), jaws(".08:44 .2:36 .3:-10 .38:20 .5:0"), feet(HANDS, ".04:0 .1:-9 .42:-9 .55:0", ".04:0 .07:10 .11:0 .43:0 .49:7 .55:0", 0.015), hn_x=".04:0 .1:8 .44:8 .56:0", hf_x=".04:0 .1:8 .44:8 .56:0",
       x=".05:-9 .12:-15 .24:-8 .42:-6 .57:0", y=".05:4 .12:-18 .22:-13 .42:-14 .57:0", roll=".05:-10 .12:-5 .24:4 .42:3 .57:0", head=".05:-14 .12:4 .24:-3 .34:-8 .44:-2 .57:0", hips=".12:7 .4:4 .56:0", squash=".05:-.05 .12:.09 .22:.02 .5:0", lid=".03:1 .08:0", fire=".06:1.6 .14:.7 .3:1.3 .58:1", bud_near=".1:-16 .3:-6 .5:0")
    down = {"cade": "0:0 .3:0 .5:1 1.0:1", "si_rialza": "0:1 .3:1 .5:0", "stanco": 1.0}
    for title, clip in made.items():
        flat = {"cade": ".4:0 .46:1 1.0:1", "si_rialza": "0:1 .46:1 .6:0"}.get(title)
        touch(body, clip, hull, when=flat, above=0.0 if flat else None)
        leash(body, clip, MOST)
        settle(body, clip, CHAINS, when=down.get(title), room=18.0, side=1 if title in ("cade", "si_rialza") else 0)
        flames(body, clip, {"hn": "fire_n", "hf": "fire_f"}, title, round_=(0.36, 0.52, 1.0) if title == "cade" else None)
        flicker(clip, LICKS)
        shut(clip)
        for key in ("fire", "carried"):
            clip.pop(key, None)
    return made
