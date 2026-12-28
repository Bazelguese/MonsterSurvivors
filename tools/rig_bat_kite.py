"""Aquilaccio: un aquilone d'acciaio. Le ali non sbattono come quelle di un uccello: restano tese, bloccate, e lui plana,
inclinato sul vento. Ogni tanto un colpo solo, pesante, con tutte e due. Si muove come se qualcuno desse strattoni a un filo:
prima parte il petto, e ali, zampe e coda restano indietro. Prende con gli artigli, da sopra. Se il filo si rompe si accartoccia."""

import numpy as np

from rig_float import afloat, stride
from rig_four import TAU, book, curve, follow, later, layers, rise, scaled
from rig_moves import wave

# + = le ali salgono. La mano d'acciaio arriva dopo il braccio, le dita della pelle per ultime.
ARMS = {"na": 0.5, "nb": 0.3, "nc": 0.35, "nd": 0.12, "ne": 0.15}
FAR = {"fa": -0.55, "fb": -0.45, "fc": -0.15}
# + = le ali si chiudono addosso.
CLOSE = {"na": -0.55, "nb": -0.8, "nc": -0.32, "nd": -0.05, "ne": 0.25}
CLOSE_FAR = {"fa": 0.6, "fb": 0.8, "fc": -0.2}


def wings(how, lag=0.022):
    return {**follow(ARMS, how, lag), **follow(FAR, how, lag)}


def shut(how, lag=0.012):
    return {**follow(CLOSE, how, lag), **follow(CLOSE_FAR, how, lag)}


def claws(how, late=0.02):
    """+ = gli artigli avanti."""
    if isinstance(how, str):
        return {"foot_near": scaled(how, -1.0), "foot_far": scaled(later(how, late), -1.0)}
    return {name: (lambda p: -how(p)) if callable(how) else -how for name in ("foot_near", "foot_far")}


def sickles(how):
    """Le due falci sotto il petto: + = indietro."""
    return {"blade_near": how, "blade_far": scaled(later(how, 0.03), 0.8) if isinstance(how, str) else how}


def clips(r):
    made, do = book(r)
    # Fermo: tiene il vento. Si inclina da una parte, dall'altra; una folata lo alza e lo spinge indietro; un colpo d'ali solo e torna al suo posto.
    do("fermo", 5.0, loop=True, y="0:0 1.2:-5 2.2:-8 2.9:9 3.3:12 3.5:4 3.68:15 4.2:5 4.7:0", x="0:0 1.2:4 2.2:7 2.9:-7 3.4:-9 3.8:5 4.4:1", roll="0:0 1.2:4 2.2:5 2.9:-10 3.4:-7 3.7:6 4.2:1 4.6:0", head="0:0 1.2:-4 2.2:-5 2.9:9 3.4:7 3.7:-5 4.3:0",
       **layers(wings("0:0 1.2:4 2.2:2 2.9:16 3.35:44 3.6:-62 3.95:10 4.4:0"), wings(lambda p: 1.2 * np.sin(TAU * 9 * p), 0.0)), **claws("0:0 2.2:-6 2.9:22 3.5:10 3.7:-16 4.2:4 4.6:0"), tail=wave(5.0, 0.1, 2), lid="1.7:0 1.75:1 1.85:0 3.52:0 3.58:.8 3.75:0", jaw_y=lambda p: -1.0 + np.sin(TAU * p), ears="2.6:0 2.95:-9 3.5:-5 3.9:0")
    # Va: un colpo d'ali che si sente, poi una lunga planata in discesa. Corre: la picchiata e la risalita. Al galoppo e' una lama.
    do("cammina", 1.7, loop=True, y="0:-9 .2:-10 .42:12 .7:10 1.3:-3", roll="0:7 .2:-3 .42:-6 .8:3 1.3:8", head="0:-6 .2:3 .42:5 .8:-3 1.3:-7", x="0:0 .42:6 1.0:2", **wings("0:12 .18:40 .4:-66 .66:2 .8:6 1.2:8"), **claws("0:-8 .4:-18 .8:-6"), tail="0:0 .4:-10 .7:8 1.1:0", jaw_y=-1.0)
    do("corre", 0.9, loop=True, y="0:-6 .14:-8 .32:11 .6:4", roll="0:12 .14:3 .32:0 .6:11", head="0:-9 .14:-2 .32:0 .6:-9", x="0:0 .32:7 .6:3", **layers(wings("0:14 .14:36 .32:-58 .52:4 .7:12"), shut(6.0)), **claws(-20.0), tail="0:4 .3:-10 .55:8", lid=0.2)
    do("galoppa", 0.5, loop=True, y=lambda p: 5.0 * np.sin(TAU * p), x=4.0, roll=lambda p: 20.0 + 5.0 * np.sin(TAU * p + 1), head=lambda p: -15.0 - 4.0 * np.sin(TAU * p + 0.6), **layers(shut(26.0), wings(lambda p: 9.0 + 13.0 * np.sin(TAU * p + 2) + 3.0 * np.sin(TAU * 3 * p), 0.03)), **claws(-34.0), blade_near=22.0, blade_far=16.0, tail=lambda p: 6.0 + 3.0 * np.sin(TAU * 3 * p), lid=0.35, ears=-12.0)
    # Colpisce: strattone all'indietro, le zampe si aprono davanti a tutto... GHERMISCE. Tiene, strappa col becco, molla.
    do("morde", x=".12:3 .32:-13 .4:-14 .46:16 .62:14 .72:7 .8:11 1.04:0", y=".32:15 .4:16 .46:-4 .62:-3 .72:7 .8:5 1.04:0", roll=".32:-19 .4:-22 .47:-9 .56:12 .63:16 .73:-12 .85:-4 1.04:0", **layers(wings(".14:-14 .32:38 .4:44 .48:-46 .6:-14 .73:30 .88:-10 1.06:0"), shut(".4:0 .48:14 .6:4 .8:0")), **claws(".14:-12 .32:52 .4:62 .46:44 .62:30 .72:44 .86:-10 1.05:0"), foot_near_lungo=".32:.1 .46:.3 .62:.2 .8:0", foot_far_lungo=".32:.1 .46:.3 .62:.2 .8:0", head=".32:12 .4:14 .5:-4 .57:22 .63:24 .73:-14 .88:0", jaw_y=".4:0 .52:-6 .58:1 .66:1 .74:-5 .9:0", **sickles(".32:22 .4:26 .47:-34 .58:-8 .64:-26 .8:8 1.0:0"), lid=".3:.3 .44:.3 .47:.8 .6:.2 .8:0", tail=".32:-16 .46:20 .65:-6 .9:0")
    # Piomba: chiude le ali e diventa una pietra; le riapre all'ultimo, di botto, e ci arriva coi piedi.
    do("piomba", y=".12:-6 .3:22 .42:29 .5:27 .67:-13 .74:-7 .9:-10 1.08:12 1.28:0", x=".3:-8 .46:-6 .66:12 .9:8 1.2:0", roll=".12:4 .3:-16 .42:-4 .54:48 .6:38 .67:-14 .8:-2 .95:0 1.1:-9 1.3:0", head=".3:8 .42:0 .54:-22 .6:-16 .68:10 .8:6 1.0:0", **layers(wings(".12:20 .27:-58 .38:10 .5:0 .6:12 .66:60 .74:40 .92:36 1.05:-60 1.22:12 1.36:0"), shut(".34:0 .46:58 .58:60 .65:-4 .75:0")), **claws(".3:-14 .54:-40 .62:20 .67:34 .74:10 .9:8 1.08:-14 1.28:0"), **sickles(".3:20 .55:44 .67:-20 .78:0"), squash=".66:0 .69:.08 .78:.02 .95:0", jaw_y=".5:0 .6:-5 .72:-4 .9:0", lid=".46:.5 .62:.5 .67:.9 .8:.2 1.0:0", tail=".3:-14 .55:24 .68:-14 .9:6 1.2:0", ears=".5:-14 .64:-14 .69:10 .85:0")
    # Soffia: le ali dietro la schiena, tutte, e poi battono insieme davanti a lui: una porta che sbatte. L'aria parte, lui va indietro.
    do("soffia", x=".22:5 .3:6 .4:-10 .58:-12 .95:0", y=".22:-5 .3:-6 .38:9 .58:6 .9:0", roll=".22:9 .3:11 .38:-13 .56:-9 .85:0", head=".22:-9 .3:-11 .38:11 .56:8 .82:0", **layers(wings(".12:-8 .24:50 .31:58 .38:-54 .5:-40 .6:-44 .78:14 1.0:0", 0.012), shut(".3:-6 .38:20 .56:16 .78:0")), nc_largo=".3:0 .37:.12 .5:0", fb_largo=".3:0 .37:.12 .5:0", **claws(".22:-14 .38:30 .58:22 .9:0"), jaw_y=".3:0 .37:-5 .56:-4 .7:0", lid=".22:.6 .32:.5 .37:1 .55:.5 .7:0", **sickles(".22:-10 .38:26 .58:16 .85:0"), tail=".25:10 .4:-20 .6:-8 .85:0", ears=".3:0 .38:-14 .55:-10 .75:0")
    # Posa: scende a paracadute, le ali a coppa, tenendo qualcosa coi piedi; apre gli artigli e si lascia tirare via.
    do("posa", y=".14:8 .34:-19 .4:-15 .6:-18 .66:-14 .9:13 1.08:0", x=".34:3 .6:2 .9:-5 1.08:0", roll=".14:-5 .34:4 .6:3 .8:-9 1.05:0", **layers(wings(".14:38 .34:46 .4:34 .6:40 .76:-60 .94:16 1.08:0"), shut(".2:-8 .5:-8 .7:0"), wings(".2~.6:0:3:.03", 0.0)), **claws(".14:20 .34:24 .5:22 .56:42 .64:-18 .9:-8 1.08:0"), foot_near_lungo=".3:.05 .36:.22 .54:.2 .64:0", foot_far_lungo=".3:.05 .36:.22 .54:.2 .64:0", head=".34:16 .58:18 .72:-4 .95:0", lid=".3:.3 .56:.3 .7:0", tail=".34:10 .6:12 .8:-12 1.05:0")
    # Chiama: le ali su, tese come una vela, e lo strido: trema tutto l'acciaio.
    do("chiama", y=".12:-9 .3:10 .86:14 1.04:-4 1.2:0", roll=".12:7 .3:-15 .86:-19 1.04:5 1.2:0", head=[".12:12 .3:-12 .86:-14 1.05:4 1.2:0", ".32~.86:0:1.6:.03"], jaw_y=".22:0 .3:-7 .86:-8 1.0:0", **layers(wings(".12:-46 .28:52 .4:44 .86:54 1.04:-24 1.2:0"), wings(".3~.88:0:4:.024", 0.0), shut(".12:14 .28:-12 .86:-14 1.0:0")), **claws(".12:-10 .3:40 .86:46 1.05:-10 1.2:0"), **sickles(".12:-12 .3:26 .86:30 1.05:-10 1.2:0"), lid=".12:.8 .26:0 .3:.4 .86:.5 1.0:0", tail=".12:10 .3:-18 .86:-22 1.05:10 1.2:0", ears=".12:-12 .3:10 .86:12 1.0:0")
    # Incita: due schiocchi di metallo, una ala e l'altra, e il filo lo tira su di colpo.
    do("incita", **layers({"na": ".2:-14 .28:12 .4:0", "nb": ".2:-24 .28:14 .4:0", "nc": ".2:-34 .28:22 .4:0", "fa": ".28:0 .4:18 .49:-10 .6:0", "fb": ".28:0 .4:34 .49:-22 .6:0"}, wings(".6:0 .74:44 .86:-60 1.05:22 1.32:0")), roll=".2:7 .28:-7 .4:-2 .49:8 .62:0 .74:6 .9:-17 1.1:-5 1.35:0", y=".2:-3 .28:4 .42:-3 .49:4 .7:-11 .78:-12 .9:20 1.0:23 1.2:6 1.38:0", head=".2:-9 .28:8 .42:9 .49:-8 .72:4 .9:-10 1.15:0", jaw_y=".84:0 .92:-6 1.1:-4 1.25:0", lid=".18:.6 .28:0 .4:.6 .49:0 .74:.5 .86:0", **claws(".7:-12 .9:-26 1.08:16 1.3:0"), tail=".74:12 .92:-26 1.1:10 1.32:0", ears=".28:9 .42:-6 .49:9 .7:-8 .92:10 1.2:0")
    # Colpito: un aquilone che ha preso una raffica: gira su se stesso, un'ala su e una giu', e si riprende con due colpi storti.
    do("colpito", 1.05, x=".07:-20 .3:-18 .55:-8 .95:0", y=".08:12 .28:-14 .46:6 .62:-6 .78:4 .95:0", roll=".08:-32 .24:22 .42:-15 .6:11 .78:-5 .95:0", na=".07:40 .22:-34 .38:26 .56:-20 .74:10 .92:0", nb=".08:24 .24:-26 .42:18 .6:-12 .78:6 .95:0", nc=".1:30 .27:-14 .46:20 .64:-10 .84:0", fa=".07:24 .22:-30 .4:22 .58:-16 .76:8 .92:0", fb=".09:30 .25:-26 .44:16 .62:-10 .84:0", head=".07:-18 .22:20 .4:-10 .58:8 .8:0", jaw_y=".05:-6 .3:-6 .42:0", lid=".04:1 .2:1 .3:0 .56:0 .6:1 .68:0", **claws(".08:40 .24:-28 .44:16 .64:-8 .85:0"), **sickles(".07:-32 .24:30 .42:-18 .6:10 .8:0"), tail=".08:-24 .27:22 .46:-12 .66:6 .85:0", ears=".07:-26 .24:14 .44:-8 .62:0")
    # Schiva: lo strattone del filo: su e indietro, di netto, con le ali che restano dov'erano.
    do("schiva", x="^.03:3 ^.13:-11 .3:-9 .5:0", y="^.03:-3 ^.13:19 .28:15 .5:0", roll=".05:5 .13:-13 .28:6 .5:0", **layers(wings(".04:6 .12:-52 .24:26 .4:-8 .54:0", 0.03), shut(".12:14 .26:0")), head=".05:4 .14:14 .3:-4 .48:0", **claws(".12:-38 .24:18 .44:0"), lid=".08:.5 .26:.3 .36:0", **sickles(".12:26 .26:-14 .46:0"), tail=".12:-28 .28:12 .48:0", ears=".12:-16 .3:6 .44:0")
    do("balza", y="0:-8 .1:7 .24:19 .34:10 .44:-8 .54:3 .64:0", roll="0:5 .12:-8 .26:4 .42:-9 .56:0", **layers(wings("0:34 .1:-60 .22:-8 .32:12 .4:52 .48:30 .62:0"), shut(".12:0 .24:16 .36:0")), **claws("0:4 .12:-26 .3:-10 .42:34 .54:0"), head="0:-4 .14:5 .42:9 .56:0", tail="0:-6 .14:-14 .3:8 .44:-10 .6:0", lid=".38:0 .44:.8 .54:0", squash=".42:0 .46:.05 .56:0", **sickles("0:-8 .14:18 .42:-16 .58:0"))
    # Cade: il filo si rompe. Un attimo fermo in aria; poi sbanda a foglia, di qua e di la', e si schianta: ali aperte per terra, il muso in giu'.
    do("cade", y=".08:12 .14:11 .28:-6 .36:-2 .48:-20 .56:-11 .64:-14 1.0:-14", x=".08:-8 .22:-16 .36:8 .48:0 1.0:0", roll=".08:-18 .15:-14 .26:26 .38:-26 .48:4 .56:-2 .64:3 1.0:3", **wings(".08:46 .15:48 .24:20 .36:58 .46:20 .48:0 1.0:0", 0.03),
       head=".08:-14 .26:14 .38:-14 .5:16 .58:-4 .68:6 1.0:6", nod=".36:0 .49:24 .56:14 .65:26 1.0:26", reach=".4:0 .5:5 1.0:5", jaw_y=".06:-6 .2:-3 .48:-6 .62:-3 1.0:-3", lid=".05:.9 .15:.2 .3:.4 .48:1 1.0:1", **claws(".08:30 .26:-24 .38:26 .48:-30 .6:-62 1.0:-62", 0.03), **sickles(".08:-24 .26:22 .38:-22 .5:46 .62:66 1.0:66"),
       tail=".1:-24 .26:20 .4:-20 .5:16 .62:2 1.0:2", squash=".46:0 .5:.24 .57:.14 .65:.22 1.0:.22", ears=".1:-18 .3:10 .5:-36 .62:-28 .7:-34 1.0:-34")
    down = made["cade"]["tracks"]
    # Le ali si afflosciano: prima batte il polso, poi le dita si posano una dopo l'altra. Alla fine e' tutto per terra.
    for bone, line in {"na": ".4:0 .5:-22 .57:-14 .7:-60 1.0:-60", "nb": ".42:0 .52:-20 .6:2 .72:-14 1.0:-14", "nc": ".44:0 .54:-20 .64:10 .76:61 .82:54 1.0:56", "nd": ".44:0 .55:14 .65:28 .71:70 .76:69 .84:64 1.0:65", "ne": ".42:0 .54:22 .72:44 1.0:44",
                       "fa": ".4:0 .5:40 .57:36 .72:106 1.0:106", "fb": ".42:0 .52:22 .62:-10 .76:-64 .82:-59 1.0:-60", "fc": ".44:0 .54:-14 .76:-68 1.0:-68"}.items():
        down[f"{bone}.giro"] = down.get(f"{bone}.giro", 0.0) + curve(1.0, line)
    # L'ala vicina e' posata di piatto: il dito di mezzo si vede di scorcio, se no finirebbe sotto terra.
    down["nd.lungo"] = curve(1.0, ".55:0 .7:-.36 1.0:-.36")
    # L'ala lontana scende dietro la testa: se no la sua radice, girata, spunta sopra l'orecchio come una gobba.
    down["fa.y"] = down.get("fa.y", 0.0) + curve(1.0, ".55:0 .72:-7 1.0:-7")
    # La falce vicina finisce sotto il muso: di fianco se ne vedrebbe solo la punta, come staccata.
    down["blade_near.giro"] = curve(1.0, ".08:-24 .26:22 .38:-22 .5:-40 .62:-78 1.0:-78")
    # Si rialza: una folata sotto un'ala: si gonfia, ricade; sotto l'altra; poi il filo si tende e lo strappa su.
    made["si_rialza"] = rise(r, made["cade"], 1.5, (0.62, 0.96), na=".12:0 .24:34 .36:2 .5:0 .62:14", nb=".12:0 .27:38 .4:2 .62:14", nc=".12:0 .3:40 .44:4 .62:14", fa=".34:0 .47:-40 .6:-8", fb=".34:0 .5:-46 .64:-10", y=".2:0 .28:5 .38:0 .48:7 .58:-1 .82:30 .9:26 1.1:-6 1.3:0", roll=".2:0 .28:-9 .38:0 .48:9 .6:6 .8:-14 .95:-10 1.12:6 1.3:0", head=".44:0 .58:-16 .8:16 1.0:-8 1.25:0", lid=".22:0 .3:-.6 .38:0 .5:-1 1.0:-0.06 1.05:.94 1.14:0", tail=".6:0 .82:-28 1.0:16 1.25:0")
    settle = made["si_rialza"]["tracks"]
    for bone, share in {**ARMS, **FAR}.items():
        settle[f"{bone}.giro"] = settle.get(f"{bone}.giro", 0.0) + curve(1.5, scaled(".62:0 .78:-48 .96:34 1.12:-26 1.32:0", share))
    # Stanco: ali che non reggono piu' il vento. Impaurito: chiuso nelle ali come in un cappotto. Pronto: alto e teso, gli artigli aperti.
    do("stanco", 3.0, loop=True, y="0:-10 .9:-17 1.5:-19 1.75:-6 2.2:-8", roll="0:6 .9:10 1.5:11 1.75:0 2.2:4", head="0:12 .9:18 1.5:20 1.75:8 2.2:10", **layers(wings("0:-10 .9:-20 1.45:4 1.7:-52 2.05:-6"), shut(10.0)), lid="0:.5 1.3:.8 1.7:.3 2.2:.5", jaw_y=lambda p: -3.0 - 1.5 * np.sin(TAU * 2 * p), **claws(-6.0), tail=-8.0, ears=-16.0)
    do("teme", 1.0, loop=True, y=-10.0, squash=0.1, nod=8.0, x=lambda p: -9.0 + 1.5 * np.sin(TAU * 15 * p), roll=-8.0, head=lambda p: 16.0 + 1.5 * np.sin(TAU * 15 * p), **layers(shut(lambda p: 66.0 + 3.0 * np.sin(TAU * 15 * p), 0.0), wings(6.0)), **claws(24.0), blade_near=18.0, blade_far=14.0, lid="0:.1 .5:.1 .56:1 .64:.1", tail=-14.0, ears=-26.0)
    do("pronto", 1.0, loop=True, y=wave(3.0, 0.0, 1, 5.0), x=-3.0, roll=wave(1.5, 0.2, 1, -8.0), head=5.0, **layers(wings(lambda p: 30.0 + 4.0 * np.sin(TAU * p)), wings(lambda p: 1.5 * np.sin(TAU * 11 * p), 0.0)), **claws(lambda p: 38.0 + 8.0 * np.sin(TAU * 2 * p)), blade_near=14.0, blade_far=10.0, lid=0.3, tail=wave(6.0, 0.0, 2), ears=6.0)
    # Contento: un giro d'ala secco e lo strido corto. Vinto: sale a strattoni, tre, e si apre tutto contro il cielo.
    do("esulta", y=".1:-7 .22:13 .34:6 .44:9 .62:0", roll=".1:6 .22:-20 .36:12 .5:-3 .62:0", **wings(".1:32 .21:-54 .34:22 .46:-14 .6:0"), head=".1:8 .22:-10 .36:5 .54:0", jaw_y=".16:0 .24:-7 .38:-5 .5:0", **claws(".1:-8 .22:34 .4:-10 .58:0"), lid=".2:0 .25:.8 .42:.8 .52:0", tail=".12:12 .24:-20 .4:10 .58:0", ears=".22:10 .45:4 .6:0")
    do("trionfa", y=".08:-7 .18:8 .26:4 .36:16 .44:12 .56:25 .82:21 1.04:0", x=".18:-3 .36:3 .56:0", roll=".08:5 .18:-11 .26:0 .36:10 .44:2 .56:-17 .82:-14 1.04:0", **layers(wings(".07:28 .17:-48 .25:26 .35:-48 .43:28 .54:-50 .66:54 .84:48 1.05:0", 0.012), wings(".64~.86:0:3.5:.026", 0.0)), head=".18:7 .36:-7 .56:-12 .84:-14 1.02:0", jaw_y=".5:0 .6:-8 .84:-7 .96:0", **claws(".17:-14 .26:8 .36:-14 .6:46 .84:40 1.03:0"), **sickles(".17:12 .36:-12 .6:26 .84:22 1.03:0"), lid=".54:0 .6:.6 .84:.6 .94:0", tail=".18:-14 .36:12 .58:-24 .84:-14 1.03:0", ears=".6:10 .84:10 1.0:0")
    do("sussulta", y=".07:16 .24:-8 .4:4 .54:0", x=".07:-12 .34:-8 .58:0", roll=".07:-18 .24:9 .4:-4 .54:0", **wings(".07:54 .22:-46 .38:20 .54:0", 0.012), head=".07:-12 .24:12 .4:-4 .54:0", lid=".07:0 .15:1 .24:0 .36:1 .44:0", jaw_y=".06:-7 .24:0", **claws(".07:36 .24:-18 .42:6 .56:0"), tail=".08:-22 .26:14 .44:-4 .56:0", ears=".07:20 .26:-12 .44:0")
    afloat(made, 30.0, found=(0.62, 0.96))
    return stride(made, cammina=120.0, corre=230.0, galoppa=380.0)
