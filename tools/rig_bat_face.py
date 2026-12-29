"""Facciala: non e' un pipistrello, e' una faccia. Le ali non volano: sono la pelle del volto, ferma e aperta. Sta immobile a
guardare, e solo i lembi ondeggiano; quando si muove e' la faccia a fare qualcosa: sbatte le palpebre (le ali si serrano e si
riaprono di scatto), spalanca la bocca, morde chiudendosi tutta. Quando ha paura la faccia non c'e' piu': si chiude."""

import numpy as np

from rig_float import afloat, both, stride
from rig_four import TAU, book, follow, later, layers, rise, scaled
from rig_moves import wave

LIFT = {"na": 0.5, "nb": 0.25, "nc": 0.25, "nd": 0.12, "ne": 0.15}
LIFT_FAR = {"fa": -0.55, "fb": -0.4, "fc": -0.12}
CLOSE = {"na": -0.55, "nb": -0.8, "nc": -0.32, "nd": -0.05, "ne": 0.25}
CLOSE_FAR = {"fa": 0.6, "fb": 0.8, "fc": -0.2}


def cheeks(how, lag=0.008):
    """Le ali: + = la faccia si allarga verso l'alto."""
    return {**follow(LIFT, how, lag), **follow(LIFT_FAR, how, lag)}


def shut(how, lag=0.006):
    """+ = la faccia si serra."""
    return {**follow(CLOSE, how, lag), **follow(CLOSE_FAR, how, lag)}


def rags(how, late=0.05):
    """I lembi in basso: + = si allargano in fuori."""
    if isinstance(how, str):
        return {"ns": how, "fs": scaled(later(how, late), -0.9)}
    return {"ns": how, "fs": (lambda p: -0.9 * how(p - 0.12)) if callable(how) else -0.9 * how}


def fangs(how):
    """Le due falci: + = si aprono, - = si chiudono come una tenaglia."""
    return {"blade_near": how, "blade_far": scaled(how, -0.8) if isinstance(how, str) else (lambda p: -0.8 * how(p)) if callable(how) else -0.8 * how}


def clips(r):
    made, do = book(r)
    ripple = lambda much=5.0, times=2, base=0.0: rags(lambda p: base + much * np.sin(TAU * times * p))
    # Fermo: ti fissa. Non respira, non oscilla. Un battito di palpebre: tutta la faccia, sparita e tornata. Poi si inclina, piano, curiosa.
    do("fermo", 6.0, loop=True, y="0:0 1.2:1.6 1.8:-1.5 2.6:1 3.9:1.8 5.0:-1.2 6.0:0", roll="0:0 3.2:0 3.9:-9 4.9:-9 5.02:0", **layers(shut("0:0 1.69:0 1.785:51 1.845:53 1.95:-5 2.1:0"), cheeks("0:0 1.94:7 2.2:0 3.3:0 3.9:6 4.9:6 5.02:0")), lid="1.68:0 1.75:1 1.88:1 1.95:0 4.4:0 4.45:1 4.55:0", **both("body", "0:0 1.78:-.07 1.95:.05 2.15:0"), jaw_y="0:0 3.6:0 4.2:-5 4.9:-6 5.02:0", **layers(ripple(5.0, 3), rags("0:0 1.78:-16 1.96:14 2.2:0")), **fangs("0:0 3.6:0 4.2:8 4.9:9 5.02:0"), foot_near=wave(3.0, 0.1, 2), foot_far=wave(3.0, 0.3, 2), ears="1.7:0 1.8:-8 1.96:6 2.1:0")
    # Va: senza battere le ali. Scivola, e basta, e i lembi restano indietro. Correndo la bocca si apre. Al galoppo e' tutta bocca.
    do("cammina", 1.8, loop=True, y=wave(5.0, 0.0, 1), roll=wave(7.0, 0.42, 1, 3.0), **cheeks(wave(11.0, 0.05, 1), 0.05), **ripple(15.0, 1, 14.0), jaw_y=wave(1.5, 0.3, 1, -1.0), foot_near=wave(10.0, 0.2, 1, 14.0), foot_far=wave(10.0, 0.35, 1, 12.0), ears=wave(5.0, 0.3, 1, -3.0))
    # Da elite: non scivola piu', avanza. Una sola spinta larga e lenta delle ali, la bocca che si schiude mentre viene su, e a ogni
    # spinta la faccia si sporge verso chi guarda.
    do("incede", 1.2, loop=True, x="0:-3 .3:4 .75:1", y="0:-6 .24:7 .5:4 .85:-4", roll="0:9 .24:1 .55:4 .9:9", **both("body", "0:0 .26:.045 .6:0"), **cheeks("0:14 .1:18 .34:-13 .6:-8 .95:9", 0.03), **ripple(13.0, 1, 17.0), jaw_y="0:-1 .3:-11 .55:-9 .9:-1", **fangs("0:2 .3:17 .6:11 .95:1"), foot_near=wave(9.0, 0.25, 1, 20.0), foot_far=wave(9.0, 0.38, 1, 17.0), ears="0:-9 .28:5 .7:-4")
    do("corre", 0.9, loop=True, y="0:-2 .14:6 .32:3 .5:-6 .66:-5 .78:-1 .9:-2", roll=wave(6.0, 0.42, 1, 11.0), **layers(cheeks(wave(14.0, 0.0, 1, 12.0), 0.03), shut(6.0)), **ripple(16.0, 1, 24.0), jaw_y=wave(4.0, 0.0, 1, -7.0), **fangs(wave(8.0, 0.1, 1, 14.0)), foot_near=wave(8.0, 0.2, 1, 28.0), foot_far=wave(8.0, 0.3, 1, 24.0), ears=wave(6.0, 0.2, 1, -8.0))
    do("galoppa", 0.5, loop=True, y=wave(3.0, 0.0, 2), x=3.0, roll=wave(3.0, 0.15, 2, 17.0), **layers(shut(wave(9.0, 0.0, 1, 26.0), 0.02), cheeks(lambda p: 8.0 + 2.0 * np.sin(TAU * 5 * p), 0.0)), **ripple(14.0, 1, 36.0), jaw_y=wave(2.0, 0.1, 1, -13.0), **fangs(wave(6.0, 0.1, 1, 24.0)), foot_near=40.0, foot_far=36.0, ears=-16.0, lid=0.2)
    # Morde: la faccia si spalanca, enorme... e si chiude. CLAC. Le ali, i denti, le falci, tutto insieme. Mastica una volta, si riapre.
    do("morde", x=".3:-10 .41:-12 .46:16 .66:15 1.0:0", y=".3:7 .41:9 .46:-3 .66:-2 .95:0", roll=".3:-10 .41:-12 .47:9 .66:7 .95:0", **both("body", ".3:.1 .41:.14 .47:-.05 .56:-.02 .62:-.05 .74:0"), **layers(cheeks(".12:-8 .3:44 .41:54 .47:-14 .66:-10 .8:0"), shut(".41:-8 .465:62 .55:48 .61:60 .68:50 .78:-8 .94:0")), jaw_y=".12:1 .3:-11 .41:-14 .465:3 .55:-3 .61:3 .7:0 .8:-4 .95:0", **fangs(".3:28 .41:36 .465:-26 .55:-10 .61:-24 .76:8 .95:0"), **rags(".3:22 .41:26 .48:-22 .66:-14 .8:12 1.0:0"), lid=".12:.4 .3:0 .44:0 .47:1 .66:1 .76:0", foot_near=".3:-16 .47:24 .9:0", foot_far=".3:-14 .47:20 .9:0", ears=".3:12 .41:14 .47:-18 .7:-8 .9:0")
    # Piomba: sale e diventa piu' grande; per un attimo ti copre il cielo; poi ti cade addosso a bocca aperta e si richiude a terra.
    do("piomba", y=".12:-6 .36:24 .54:30 .67:-15 .9:-13 1.1:8 1.3:0", x=".36:-3 .67:9 .9:7 1.2:0", roll=".36:-8 .54:10 .64:28 .7:22 .9:14 1.1:-5 1.3:0", **both("body", ".12:-.06 .4:.14 .56:.2 .66:.12 .7:-.06 .9:-.03 1.05:.03 1.2:0"), **layers(cheeks(".12:-20 .36:30 .56:48 .66:58 .7:-20 .9:-14 1.05:20 1.25:0"), shut(".12:26 .3:-6 .66:-10 .7:46 .9:42 1.04:-6 1.2:0")), jaw_y=".3:0 .54:-12 .66:-16 .7:2 .8:-2 .86:2 1.0:0", **fangs(".3:0 .56:34 .66:40 .7:-24 .9:-18 1.05:6 1.2:0"), **rags(".12:-14 .36:16 .56:-12 .66:44 .72:-20 .9:-12 1.08:14 1.3:0"), lid=".08:.7 .2:0 .67:0 .7:1 .9:1 1.0:0", foot_near=".36:-12 .64:30 .72:10 1.0:0", foot_far=".36:-10 .64:26 .72:10 1.0:0", ears=".4:12 .64:-14 .7:-20 .95:0")
    # Soffia: prende fiato (la faccia si rimpicciolisce, gli occhi stretti) e urla: la pelle si stira tutta all'indietro.
    do("soffia", x=".22:5 .3:6 .38:-5 .58:-8 .92:0", y=".22:-4 .38:3 .58:2 .9:0", roll=".22:7 .3:8 .38:-8 .58:-9 .88:0", **both("body", ".22:-.1 .31:-.12 .38:.13 .58:.1 .8:0"), **layers(shut(".22:26 .31:30 .38:-10 .58:-6 .8:0"), cheeks(".31:-6 .38:30 .58:24 .8:0"), cheeks(".38~.6:0:4:.022", 0.0)), jaw_y=[".22:2 .31:2 .37:-15 .58:-13 .74:0", ".38~.58:0:1.5:.024"], **fangs(".22:-14 .31:-16 .38:34 .58:28 .8:0"), **rags(".22:-14 .31:-16 .4:20 .5:12 .6:18 .85:-6 1.0:0"), lid=".16:.8 .32:.8 .37:0 .7:0", foot_near=".22:-10 .4:34 .6:26 .9:0", foot_far=".22:-10 .4:30 .6:24 .9:0", ears=".22:-8 .38:16 .58:14 .8:0")
    # Posa: si china a guardare per terra, da vicino, finche' la bocca tocca. Quando si tira su, ha lasciato qualcosa.
    do("posa", y=".16:4 .34:-17 .4:-15 .62:-16 .9:4 1.08:0", x=".34:4 .62:4 .95:0", roll=".34:24 .62:26 .9:-4 1.08:0", **layers(cheeks(".34:22 .62:26 .9:-4 1.05:0"), shut(".52:0 .56:18 .64:0")), jaw_y=".28:0 .36:-9 .52:-10 .57:2 .64:-3 .8:0", **fangs(".34:16 .52:18 .57:-14 .7:0"), **rags(".34:-18 .62:-20 .9:12 1.08:0"), lid=".5:0 .55:1 .66:1 .76:0", foot_near=".34:20 .62:20 .9:0", foot_far=".34:18 .62:18 .9:0", ears=".34:6 .57:-10 .75:0")
    # Chiama: chiude gli occhi. Sparisce dietro le ali. Buio... e quando si riapre e' piu' grande, e tutti la stanno guardando.
    do("chiama", y=".2:-4 .5:-5 .57:8 .9:8 1.2:0", roll=".2:4 .5:5 .57:-5 .9:-4 1.15:0", **both("body", ".2:-.08 .5:-.1 .57:.17 .7:.13 .9:.14 1.15:0"), **layers(shut(".16:50 .3:60 .5:62 .56:-12 .9:-10 1.12:0"), cheeks(".5:-10 .57:42 .7:34 .9:36 1.15:0"), cheeks(".58~.92:0:3:.022", 0.0)), jaw_y=".5:2 .57:-13 .9:-12 1.08:0", **fangs(".2:-16 .5:-18 .57:32 .9:28 1.1:0"), **rags(".2:-24 .5:-26 .58:40 .7:20 .8:28 .92:20 1.15:0"), lid=".1:0 .16:1 .52:1 .56:0", foot_near=".2:-10 .57:22 .9:12 1.15:0", foot_far=".2:-10 .57:20 .9:10 1.15:0", ears=".2:-16 .5:-18 .57:14 .9:12 1.1:0")
    # Incita: batte i denti. Clac, clac... clac-clac-clac. E sorride da un orecchio all'altro.
    clack = ".12:-7 .2:2 .32:-7 .4:2 .54:-8 .6:2 .66:-7 .72:2 .78:-7 .84:2 .98:-8 1.2:-6 1.36:0"
    do("incita", jaw_y=clack, **fangs(".12:14 .2:-14 .32:14 .4:-14 .54:16 .6:-14 .66:14 .72:-14 .78:14 .84:-14 1.0:22 1.2:18 1.36:0"), **layers(shut(".12:-4 .2:20 .32:-4 .4:20 .54:-4 .6:18 .66:4 .72:18 .78:4 .84:22 .96:-10 1.2:-8 1.36:0"), cheeks(".84:0 .98:36 1.2:30 1.36:0")), x=".2:5 .32:0 .4:5 .54:0 .6:4 .66:2 .72:5 .78:3 .84:7 1.0:-3 1.35:0", y=".2:-3 .32:2 .4:-3 .54:2 .6:-3 .72:-3 .84:-5 1.0:9 1.2:7 1.38:0", roll=".2:4 .32:-3 .4:4 .54:-5 .84:5 1.0:-9 1.2:-8 1.38:0", **rags(".2:-10 .32:8 .4:-10 .54:8 .84:-14 1.0:28 1.2:12 1.38:0"), lid=".9:0 .96:.45 1.2:.45 1.3:0", foot_near=".84:8 1.0:-14 1.3:0", foot_far=".84:8 1.0:-12 1.3:0", ears=".2:-6 .3:3 .4:-6 .54:3 .84:-8 1.0:12 1.3:0")
    # Colpito: uno schiaffo: mezza faccia si accartoccia, la bocca storta spalancata; trema cosi', poi torna a posto di scatto e si scuote.
    do("colpito", 1.0, x=[".06:-18 .22:-13 .42:-13 .5:3 .62:0", ".14~.42:0:1.5:.026"], roll=".06:-30 .2:-20 .42:-22 .5:14 .62:-8 .74:4 .86:0", y=".06:6 .2:-7 .42:-8 .5:5 .64:0", na=".06:-40 .2:-28 .42:-34 .5:18 .62:-10 .76:0", nb=".07:-46 .2:-34 .42:-40 .5:16 .62:-8 .76:0", nc=".08:-26 .42:-20 .5:14 .64:0", fa=".06:-34 .2:-20 .42:-24 .5:14 .62:-8 .76:0", fb=".06:-30 .2:-14 .42:-18 .5:12 .64:0", jaw_y=".05:-15 .2:-8 .42:-10 .49:4 .56:-4 .66:0", lid_near=".04:1 .43:1 .5:0 .62:0 .67:1 .73:0", lid_far=".04:.7 .12:.3 .42:.4 .5:0 .62:0 .67:1 .73:0",
       **rags(".08:40 .22:-18 .42:-10 .54:26 .68:-12 .84:0"), blade_near=".06:-26 .42:-14 .5:14 .64:0", blade_far=".06:-22 .42:-10 .5:12 .64:0", foot_near=".06:-34 .24:18 .42:12 .52:-10 .7:0", foot_far=".06:-30 .24:16 .42:10 .52:-10 .7:0", ears=".06:-26 .42:-20 .5:16 .62:-6 .76:0", **both("body", ".05:-.08 .2:-.05 .42:-.07 .5:.07 .64:0"))
    # Schiva: chiude gli occhi e non c'e' piu': una striscia di pelle sottile. Riappare.
    do("schiva", x="^.12:-11 .3:-11 ^.42:0", y="^.12:7 .3:7 .42:0", body_largo=".04:0 .12:-.3 .28:-.3 .36:.06 .46:0", body_lungo=".04:0 .12:.08 .28:.08 .36:-.02 .46:0", **layers(shut("^.1:66 .28:68 .36:-8 .48:0"), cheeks(".28:0 .37:14 .5:0")), lid="^.07:1 .29:1 .35:0", jaw_y="^.1:2 .28:2 .37:-5 .5:0", **fangs("^.1:-18 .28:-18 .38:10 .5:0"), **rags(".12:-26 .28:-20 .39:20 .54:0"), foot_near=".12:-20 .3:-10 .5:0", foot_far=".12:-18 .3:-10 .5:0", ears=".1:-20 .28:-20 .38:8 .5:0")
    # Balza: si serra piccola e si riapre di colpo: e' lo scatto delle palpebre a lanciarla. In alto e' larga come un aquilone; a terra ammicca.
    do("balza", y="0:-9 .12:12 .26:22 .38:4 .44:-11 .54:4 .64:0", roll="0:10 .14:-14 .3:-4 .42:14 .54:-3 .64:0", **both("body", "0:-.1 .12:.06 .27:.11 .4:.03 .45:-.09 .55:.03 .64:0"), **layers(cheeks("0:-14 .12:22 .28:46 .4:52 .46:-10 .6:0"), shut("0:44 .1:0 .42:0 .46:34 .57:-5 .64:0")), **rags("0:-24 .12:-20 .28:26 .41:46 .48:-20 .62:0"), jaw_y="0:4 .12:-8 .28:-13 .4:-11 .45:5 .56:0", **fangs("0:-14 .14:14 .3:28 .41:30 .46:-18 .58:0"), lid="0:.8 .07:0 .42:0 .45:1 .54:0", foot_near="0:-10 .14:30 .3:6 .44:-22 .6:0", foot_far="0:-10 .14:26 .3:6 .44:-20 .6:0", ears="0:-16 .12:8 .3:14 .46:-18 .6:0")
    # Cade: la faccia perde l'espressione, resta un attimo a bocca aperta e si rovescia su una guancia: tonfo, un rimbalzo, e la pelle le si affloscia attorno.
    do("cade", x=".06:-8 .2:-6 .5:10 .6:12 1.0:12", y=".08:5 .24:9 .36:2 .5:-6 .57:-4 .65:-12 1.0:-12", roll=".07:-14 .2:6 .3:-6 .5:-86 .57:-70 .65:-84 1.0:-84", body_lungo=".5:0 .53:-.12 .6:0 .68:-.08 1.0:-.08", body_largo=".5:0 .53:-.14 .6:0 .68:-.06 1.0:-.06",
       na=".07:26 .2:10 .34:40 .5:64 .56:42 .66:56 1.0:56", nb=".08:20 .2:4 .36:36 .5:20 .58:-4 .68:6 1.0:6", nc=".08:20 .22:4 .38:30 .52:4 .6:16 .7:6 1.0:6", nd="1.0:0", ne="1.0:0", fa=".07:-22 .2:0 .4:14 .54:-30 .6:-14 .7:-46 1.0:-46", fb=".08:-18 .2:0 .42:10 .56:-20 .63:0 .73:-34 1.0:-34", fc=".5:0 .72:10 1.0:10",
       jaw_y=".06:-12 .2:-4 .3:-9 .5:-12 .56:-3 .66:-7 1.0:-7", **fangs(".06:20 .2:8 .5:24 .56:-10 .66:8 1.0:8"), ns=".08:24 .2:0 .4:30 .54:4 .66:26 1.0:24", fs=".08:-20 .2:0 .4:-26 .54:10 .66:-6 1.0:-4", lid=".05:1 .14:0 .3:.3 .46:.6 .52:1 1.0:1", foot_near=".08:-16 .3:14 .54:-30 .62:10 1.0:-20", foot_far=".08:-14 .3:12 .54:-26 .62:8 1.0:-18", ears=".07:-14 .3:8 .5:20 .56:-20 .66:-12 1.0:-12")
    # Si rialza: gli occhi si aprono da soli, in mezzo a quello straccio. Uno, l'altro. Poi la faccia si raddrizza e si rimette insieme.
    made["si_rialza"] = rise(r, made["cade"], 1.6, (0.62, 0.96), lid_near=".2:0 .25:-1 .5:-1 .55:0 .6:-1 .62:-1 1.0:0", lid_far=".34:0 .39:-1 .5:-1 .55:0 .6:-1 .62:-1 1.0:0", y=".56:0 .7:8 .86:12 1.0:9 1.12:4 1.35:0", roll=".44:0 .52:8 .6:0 .7:-4 .9:10 1.05:-6 1.2:0", **both("body", ".8:0 .94:-.05 1.06:.1 1.3:0"), **layers(shut(".7:0 .9:20 1.0:22 1.08:-10 1.3:0"), cheeks(".9:0 1.0:-6 1.08:34 1.32:0")), jaw_y=".4:0 .5:4 .6:0 .9:4 .98:3 1.07:-11 1.25:-5 1.4:0", **fangs(".8:0 .98:-10 1.08:20 1.35:0"), **rags(".62:0 .84:-16 1.0:-10 1.1:30 1.35:0"), ears=".26:0 .3:18 .4:0 .8:0 1.08:12 1.3:0")
    # Stanco: la pelle cede, gli occhi si chiudono. Impaurito: la faccia non c'e'. Una fessura per guardare. Pronto: aperta, e respira.
    do("stanco", 3.2, loop=True, y="0:-13 .6:-19 1.3:-20 1.75:-9 2.1:-8 2.5:-13 2.8:-11 3.2:-13", roll="0:14 .7:18 1.4:20 1.8:11 2.3:16 2.7:12 3.2:14", **layers(cheeks(wave(9.0, 0.1, 1, -26.0)), shut(16.0)), **ripple(3.0, 2, -8.0), jaw_y=wave(3.0, 0.0, 1, -6.0), **fangs(-6.0), lid="0:.5 1.2:.9 1.7:1 1.85:.3 2.2:.5", foot_near=-6.0, foot_far=-6.0, ears=-16.0)
    do("teme", 1.0, loop=True, x=lambda p: -8.0 + 1.3 * np.sin(TAU * 15 * p), y=wave(2.0, 0.0, 1, -11.0), roll=wave(2.0, 0.2, 1, -9.0), body_largo=-0.14, body_lungo=-0.1, **layers(shut(lambda p: 64.0 + 1.5 * np.sin(TAU * 15 * p), 0.0), cheeks(-6.0)), **ripple(1.5, 8, -26.0), jaw_y=lambda p: 5.0 + 1.0 * np.sin(TAU * 15 * p), **fangs(-20.0), lid="0:.45 .5:.45 .56:1 .66:.45", foot_near=-24.0, foot_far=-22.0, ears=-24.0)
    do("pronto", 1.6, loop=True, x="0:-3 .5:-5 .62:-1 .8:-3 1.6:-3", y="0:3 .5:1.5 .62:5 .8:3 1.2:4 1.6:3", roll=-6.0, **both("body", wave(0.03, 0.0, 1, 0.05)), **layers(cheeks(wave(6.0, 0.0, 1, 24.0)), cheeks(lambda p: 0.8 * np.sin(TAU * 18 * p), 0.0)), **ripple(5.0, 2, 8.0), jaw_y=wave(2.5, 0.0, 1, -7.0), **fangs(wave(5.0, 0.0, 1, 18.0)), lid=0.0, foot_near=8.0, foot_far=8.0, ears=8.0)
    # Contento: un occhiolino. Vinto: ride: la mascella va su e giu', e a ogni risata la faccia e' un po' piu' larga.
    do("esulta", lid_near=".1:0 .18:1 .4:1 .48:0", roll=".1:3 .2:-13 .42:-12 .58:0", y=".1:-3 .2:7 .28:2 .36:7 .46:1 .6:0", jaw_y=".12:0 .22:-7 .42:-6 .54:0", na=".1:0 .2:-16 .42:-14 .56:0", nb=".1:0 .2:-22 .42:-20 .56:0", nc=".1:0 .2:-24 .42:-20 .56:0", fa=".1:4 .22:-16 .42:-14 .58:0", fb=".1:4 .22:-18 .42:-14 .58:0", **rags(".1:-8 .24:20 .4:8 .6:0"), **fangs(".22:18 .42:16 .56:0"), ears=".22:10 .42:8 .58:0", foot_near=".2:12 .45:0", foot_far=".2:12 .45:0")
    do("trionfa", jaw_y=".1:-6 .16:0 .24:-9 .31:-1 .4:-12 .47:-2 .56:-15 .82:-14 1.0:0", **both("body", ".1:.03 .16:0 .24:.07 .31:.02 .4:.11 .47:.05 .57:.18 .82:.15 1.04:0"), **layers(cheeks(".1:14 .16:4 .24:22 .31:8 .4:32 .47:14 .57:52 .82:46 1.04:0"), shut(".1:-2 .16:12 .24:-4 .31:12 .4:-6 .47:12 .57:-12 .82:-10 1.02:0"), cheeks(".6~.84:0:3:.024", 0.0)), roll=".1:-4 .16:2 .24:-7 .31:2 .4:-10 .47:2 .57:-13 .82:-10 1.04:0", y=".1:4 .16:0 .24:7 .31:2 .4:10 .47:3 .57:17 .82:14 1.04:0", **fangs(".1:12 .16:-6 .24:18 .31:-6 .4:24 .47:-4 .57:38 .82:32 1.02:0"), **rags(".12:14 .18:-6 .26:18 .33:-6 .42:22 .49:-6 .6:40 .72:26 .84:32 1.05:0"), lid=".05:0 .1:.5 .47:.5 .55:0", ears=".1:6 .16:-3 .24:8 .31:-3 .4:10 .47:-3 .57:16 .82:14 1.03:0", foot_near=".57:20 .82:12 1.03:0", foot_far=".57:18 .82:12 1.03:0")
    do("sussulta", x=".07:-8 .3:-5 .6:0", y=".07:7 .16:-3 .24:3 .36:0", **layers(shut(".06:44 .13:46 .2:-6 .34:0"), cheeks(".13:0 .2:20 .4:0")), lid=".05:1 .14:1 .19:0", jaw_y=".06:2 .14:2 .2:-7 .4:0", **fangs(".06:-14 .14:-14 .2:14 .4:0"), **rags(".07:-20 .21:22 .42:0"), ears=".06:-14 .2:12 .4:0", roll=".07:-6 .2:0")
    # La bocca si allunga nel buio fra i denti: chiusa al piu' di 6, poi i denti si toccano.
    for clip in made.values():
        if "jaw.y" in clip["tracks"]:
            clip["tracks"]["jaw.y"] = np.minimum(np.asarray(clip["tracks"]["jaw.y"], float) * 1.1, 6.0)
    afloat(made, 26.0, lost=0.55, found=(0.62, 1.0))
    return stride(made, cammina=110.0, incede=176.0, corre=230.0, galoppa=380.0)
