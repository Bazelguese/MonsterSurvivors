"""Facciala: non e' un pipistrello, e' una faccia. Le ali non volano: sono la pelle del volto, ferma e aperta. Sta immobile a
guardare, e solo i lembi ondeggiano; quando si muove e' la faccia a fare qualcosa: sbatte le palpebre (le ali si serrano e si
riaprono di scatto), spalanca la bocca, morde chiudendosi tutta. Quando ha paura la faccia non c'e' piu': si chiude."""

import numpy as np

from rig_float import afloat, both, stride
from rig_four import TAU, book, follow, later, layers, rise, scaled
from rig_moves import wave

LIFT = {"na": 0.5, "nb": 0.25, "nc": 0.25, "nd": 0.12, "ne": 0.15}
LIFT_FAR = {"fa": -0.55, "fb": -0.4, "fc": -0.12}
CLOSE = {"na": -0.4, "nb": -1.0, "nc": -0.5, "nd": 0.05, "ne": 0.3}
CLOSE_FAR = {"fa": 0.5, "fb": 0.95, "fc": -0.35}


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
    do("fermo", 6.0, loop=True, y=wave(1.0, 0.0, 1), roll="0:0 3.2:0 3.9:-9 4.9:-9 5.02:0", **layers(shut("0:0 1.7:0 1.78:52 1.84:54 1.94:-5 2.1:0"), cheeks("0:0 1.94:7 2.2:0 3.3:0 3.9:6 4.9:6 5.02:0")), lid="1.68:0 1.75:1 1.88:1 1.95:0 4.4:0 4.45:1 4.55:0", **both("body", "0:0 1.78:-.07 1.95:.05 2.15:0"), jaw_y="0:0 3.6:0 4.2:-5 4.9:-6 5.02:0", **layers(ripple(5.0, 3), rags("0:0 1.78:-16 1.96:14 2.2:0")), **fangs("0:0 3.6:0 4.2:8 4.9:9 5.02:0"), foot_near=wave(3.0, 0.1, 2), foot_far=wave(3.0, 0.3, 2), ears="1.7:0 1.8:-8 1.96:6 2.1:0")
    # Va: senza battere le ali. Scivola, e basta, e i lembi restano indietro. Correndo la bocca si apre. Al galoppo e' tutta bocca.
    do("cammina", 1.8, loop=True, y=wave(2.0, 0.0, 1), roll=wave(3.0, 0.25, 1, 2.0), **cheeks(wave(4.0, 0.0, 1)), **ripple(8.0, 2, 10.0), jaw_y=-1.0, foot_near=14.0, foot_far=12.0)
    do("corre", 0.9, loop=True, y=wave(1.5, 0.0, 1), roll=wave(2.0, 0.25, 1, 7.0), **layers(cheeks(wave(3.0, 0.0, 1, 8.0)), shut(8.0)), **ripple(8.0, 2, 18.0), jaw_y=wave(1.0, 0.0, 1, -5.0), **fangs(10.0), foot_near=26.0, foot_far=22.0, ears=-6.0)
    do("galoppa", 0.5, loop=True, y=wave(1.5, 0.0, 1), x=3.0, roll=wave(1.0, 0.0, 1, 11.0), **layers(shut(20.0), cheeks(lambda p: 10.0 + 1.5 * np.sin(TAU * 5 * p), 0.0)), **ripple(8.0, 3, 26.0), jaw_y=-9.0, **fangs(20.0), foot_near=36.0, foot_far=32.0, ears=-12.0, lid=0.2)
    # Morde: la faccia si spalanca, enorme... e si chiude. CLAC. Le ali, i denti, le falci, tutto insieme. Mastica una volta, si riapre.
    do("morde", x=".3:-10 .41:-12 .46:16 .66:15 1.0:0", y=".3:7 .41:9 .46:-3 .66:-2 .95:0", roll=".3:-10 .41:-12 .47:9 .66:7 .95:0", **both("body", ".3:.1 .41:.14 .47:-.05 .56:-.02 .62:-.05 .74:0"), **layers(cheeks(".12:-8 .3:44 .41:54 .47:-14 .66:-10 .8:0"), shut(".41:-8 .465:62 .55:48 .61:60 .68:50 .78:-8 .94:0")), jaw_y=".12:1 .3:-11 .41:-14 .465:3 .55:-3 .61:3 .7:0 .8:-4 .95:0", **fangs(".3:28 .41:36 .465:-26 .55:-10 .61:-24 .76:8 .95:0"), **rags(".3:22 .41:26 .48:-22 .66:-14 .8:12 1.0:0"), lid=".12:.4 .3:0 .44:0 .47:1 .66:1 .76:0", foot_near=".3:-16 .47:24 .9:0", foot_far=".3:-14 .47:20 .9:0", ears=".3:12 .41:14 .47:-18 .7:-8 .9:0")
    # Piomba: sale e diventa piu' grande; per un attimo ti copre il cielo; poi ti cade addosso a bocca aperta e si richiude a terra.
    do("piomba", y=".12:-6 .36:24 .54:30 .67:-15 .9:-13 1.1:8 1.3:0", x=".36:-3 .67:9 .9:7 1.2:0", roll=".36:-8 .54:10 .64:28 .7:22 .9:14 1.1:-5 1.3:0", **both("body", ".12:-.06 .4:.14 .56:.2 .66:.12 .7:-.06 .9:-.03 1.05:.03 1.2:0"), **layers(cheeks(".12:-20 .36:30 .56:48 .66:58 .7:-20 .9:-14 1.05:20 1.25:0"), shut(".12:26 .3:-6 .66:-10 .7:46 .9:42 1.04:-6 1.2:0")), jaw_y=".3:0 .54:-12 .66:-16 .7:2 .8:-2 .86:2 1.0:0", **fangs(".3:0 .56:34 .66:40 .7:-24 .9:-18 1.05:6 1.2:0"), **rags(".12:-14 .36:16 .56:-12 .66:44 .72:-20 .9:-12 1.08:14 1.3:0"), lid=".08:.7 .2:0 .67:0 .7:1 .9:1 1.0:0", foot_near=".36:-12 .64:30 .72:10 1.0:0", foot_far=".36:-10 .64:26 .72:10 1.0:0", ears=".4:12 .64:-14 .7:-20 .95:0")
    # Soffia: prende fiato (la faccia si rimpicciolisce, gli occhi stretti) e urla: la pelle si stira tutta all'indietro.
    do("soffia", x=".22:5 .3:6 .38:-5 .58:-8 .92:0", y=".22:-4 .38:3 .58:2 .9:0", roll=".22:7 .3:8 .38:-8 .58:-9 .88:0", **both("body", ".22:-.1 .31:-.12 .38:.13 .58:.1 .8:0"), **layers(shut(".22:26 .31:30 .38:-10 .58:-6 .8:0"), cheeks(".31:-6 .38:30 .58:24 .8:0"), cheeks(".38~.6:0:4:.022", 0.0)), jaw_y=[".22:2 .31:2 .37:-15 .58:-13 .74:0", ".38~.58:0:1.5:.024"], **fangs(".22:-14 .31:-16 .38:34 .58:28 .8:0"), **rags(".22:-14 .31:-16 .4:46 .5:34 .6:42 .85:-6 1.0:0"), lid=".16:.8 .32:.8 .37:0 .7:0", foot_near=".22:-10 .4:34 .6:26 .9:0", foot_far=".22:-10 .4:30 .6:24 .9:0", ears=".22:-8 .38:16 .58:14 .8:0")
    # Posa: si china a guardare per terra, da vicino, finche' la bocca tocca. Quando si tira su, ha lasciato qualcosa.
    do("posa", y=".16:4 .34:-17 .4:-15 .62:-16 .9:4 1.08:0", x=".34:4 .62:4 .95:0", roll=".34:24 .62:26 .9:-4 1.08:0", **layers(cheeks(".34:22 .62:26 .9:-4 1.05:0"), shut(".52:0 .56:18 .64:0")), jaw_y=".28:0 .36:-9 .52:-10 .57:2 .64:-3 .8:0", **fangs(".34:16 .52:18 .57:-14 .7:0"), **rags(".34:-18 .62:-20 .9:12 1.08:0"), lid=".5:0 .55:1 .66:1 .76:0", foot_near=".34:20 .62:20 .9:0", foot_far=".34:18 .62:18 .9:0", ears=".34:6 .57:-10 .75:0")
    # Chiama: chiude gli occhi. Sparisce dietro le ali. Buio... e quando si riapre e' piu' grande, e tutti la stanno guardando.
    do("chiama", y=".2:-4 .5:-5 .57:8 .9:8 1.2:0", roll=".2:4 .5:5 .57:-5 .9:-4 1.15:0", **both("body", ".2:-.08 .5:-.1 .57:.17 .7:.13 .9:.14 1.15:0"), **layers(shut(".16:50 .3:60 .5:62 .56:-12 .9:-10 1.12:0"), cheeks(".5:-10 .57:42 .7:34 .9:36 1.15:0"), cheeks(".58~.92:0:3:.022", 0.0)), jaw_y=".5:2 .57:-13 .9:-12 1.08:0", **fangs(".2:-16 .5:-18 .57:32 .9:28 1.1:0"), **rags(".2:-24 .5:-26 .58:40 .7:20 .8:28 .92:20 1.15:0"), lid=".1:0 .16:1 .52:1 .56:0", foot_near=".2:-10 .57:22 .9:12 1.15:0", foot_far=".2:-10 .57:20 .9:10 1.15:0", ears=".2:-16 .5:-18 .57:14 .9:12 1.1:0")
    # Incita: batte i denti. Clac, clac... clac-clac-clac. E sorride da un orecchio all'altro.
    clack = ".12:-7 .2:2 .32:-7 .4:2 .54:-8 .6:2 .66:-7 .72:2 .78:-7 .84:2 .98:-8 1.2:-6 1.36:0"
    do("incita", jaw_y=clack, **fangs(".12:14 .2:-14 .32:14 .4:-14 .54:16 .6:-14 .66:14 .72:-14 .78:14 .84:-14 1.0:22 1.2:18 1.36:0"), **layers(shut(".12:-4 .2:20 .32:-4 .4:20 .54:-4 .6:18 .66:4 .72:18 .78:4 .84:22 .96:-10 1.2:-8 1.36:0"), cheeks(".84:0 .98:36 1.2:30 1.36:0")), x=".2:5 .32:0 .4:5 .54:0 .6:4 .66:2 .72:5 .78:3 .84:7 1.0:-3 1.35:0", y=".2:-3 .32:2 .4:-3 .54:2 .6:-3 .72:-3 .84:-5 1.0:9 1.2:7 1.38:0", roll=".2:4 .32:-3 .4:4 .54:-5 .84:5 1.0:-9 1.2:-8 1.38:0", **rags(".2:-10 .32:8 .4:-10 .54:8 .84:-14 1.0:28 1.2:12 1.38:0"), lid=".9:0 .96:.45 1.2:.45 1.3:0", foot_near=".84:8 1.0:-14 1.3:0", foot_far=".84:8 1.0:-12 1.3:0", ears=".2:-6 .3:3 .4:-6 .54:3 .84:-8 1.0:12 1.3:0")
    # Colpito: uno schiaffo: mezza faccia si accartoccia e resta storta; poi torna a posto di scatto.
    do("colpito", 1.0, x=".06:-13 .4:-11 .5:0", roll=".06:-15 .2:-12 .42:-13 .5:5 .62:0", y=".06:3 .2:-4 .5:0", na=".06:-30 .42:-26 .5:8 .64:0", nb=".07:-36 .42:-30 .5:8 .64:0", nc=".08:-44 .42:-38 .5:8 .64:0", fa=".06:-10 .42:-8 .5:4 .64:0", fb=".06:-14 .42:-10 .5:4 .64:0", jaw_y=".05:-10 .2:-6 .42:-7 .49:2 .6:0", lid_near=".04:1 .43:1 .5:0", lid_far=".04:.7 .12:0 .5:0", **rags(".08:26 .22:-10 .42:4 .54:14 .75:0"), blade_near=".06:-22 .42:-14 .5:4 .6:0", blade_far=".06:-18 .42:-10 .5:4 .6:0", foot_near=".06:-20 .24:12 .5:0", foot_far=".06:-18 .24:10 .5:0", ears=".06:-18 .42:-10 .5:8 .62:0")
    # Schiva: chiude gli occhi e non c'e' piu': una striscia di pelle sottile. Riappare.
    do("schiva", x="^.12:-11 .3:-11 ^.42:0", y="^.12:7 .3:7 .42:0", body_largo=".04:0 .12:-.3 .28:-.3 .36:.06 .46:0", body_lungo=".04:0 .12:.08 .28:.08 .36:-.02 .46:0", **layers(shut("^.1:66 .28:68 .36:-8 .48:0"), cheeks(".28:0 .37:14 .5:0")), lid="^.07:1 .29:1 .35:0", jaw_y="^.1:2 .28:2 .37:-5 .5:0", **fangs("^.1:-18 .28:-18 .38:10 .5:0"), **rags(".12:-26 .28:-20 .39:20 .54:0"), foot_near=".12:-20 .3:-10 .5:0", foot_far=".12:-18 .3:-10 .5:0", ears=".1:-20 .28:-20 .38:8 .5:0")
    do("balza", y="0:-4 .12:7 .26:13 .38:2 .44:-6 .54:2 .64:0", roll="0:4 .14:-6 .3:-4 .44:10 .56:0", **layers(cheeks("0:-10 .12:10 .3:34 .4:42 .46:0 .6:0"), shut("0:14 .12:0 .42:0 .46:20 .56:0")), **rags("0:-10 .14:-14 .3:20 .42:34 .5:-10 .62:0"), jaw_y="0:1 .14:-5 .38:-9 .45:2 .54:0", **fangs("0:0 .3:14 .4:18 .45:-12 .56:0"), lid=".4:0 .45:1 .54:0", foot_near=".14:14 .3:-6 .44:-14 .6:0", foot_far=".14:12 .3:-6 .44:-12 .6:0", ears=".14:-6 .36:10 .46:-10 .58:0")
    # Cade: la faccia si scioglie: prima perde l'espressione, poi la pelle non e' piu' tesa da niente; e cala piano, come un telo. Gli occhi per ultimi.
    do("cade", x=".06:-8 .3:-4 1.0:-4", y=".08:4 .2:0 .4:-14 .58:-24 .66:-22 1.0:-22", roll=".07:-12 .2:4 .36:-6 .5:3 .62:0 1.0:0", body_lungo=".07:.08 .2:0 .5:0 .62:-.12 1.0:-.12", body_largo=".07:.08 .2:0 .5:0 .62:.05 1.0:.05", **layers(cheeks(".07:28 .16:12 .4:46 .56:20 .7:-26 .85:-30 1.0:-30", 0.03), shut(".16:0 .4:6 .6:20 .75:30 1.0:32", 0.03)), jaw_y=".06:-12 .2:-8 .4:-9 .6:-4 .8:-3 1.0:-3", **fangs(".06:20 .2:8 .5:14 .66:34 .74:30 1.0:30"), **rags(".08:24 .2:0 .4:40 .58:30 .7:4 1.0:6", 0.03), lid=".05:1 .14:0 .4:.2 .62:.4 .7:.1 .84:.3 .96:1 1.0:1", foot_near=".08:-16 .3:14 .55:-40 1.0:-44", foot_far=".08:-14 .3:12 .55:-36 1.0:-40", ears=".07:-14 .3:6 .6:-22 1.0:-24")
    # Si rialza: gli occhi si aprono da soli, in mezzo a quello straccio. Uno, l'altro. Guardano. E la faccia si rimette insieme attorno.
    made["si_rialza"] = rise(r, made["cade"], 1.6, (0.66, 0.98), lid_near=".2:0 .25:-1 .5:-1 .55:0 .6:-1 .66:-1 1.0:0", lid_far=".34:0 .39:-1 .5:-1 .55:0 .6:-1 .66:-1 1.0:0", y=".62:0 .86:5 1.0:9 1.12:4 1.35:0", roll=".4:0 .46:5 .6:5 .78:-7 .98:3 1.15:0", **both("body", ".7:0 .94:-.05 1.06:.1 1.3:0"), **layers(shut(".62:0 .9:26 1.0:22 1.08:-10 1.3:0"), cheeks(".6:0 .8:-6 .98:0 1.08:30 1.32:0")), jaw_y=".66:0 .96:3 1.07:-11 1.25:-5 1.4:0", **fangs(".8:0 .98:-10 1.08:20 1.35:0"), **rags(".62:0 .84:-16 1.0:-10 1.1:30 1.35:0"), ears=".8:0 1.08:12 1.3:0")
    # Stanco: la pelle cede, gli occhi si chiudono. Impaurito: la faccia non c'e'. Una fessura per guardare. Pronto: aperta, e respira.
    do("stanco", 3.2, loop=True, y=wave(3.0, 0.0, 1, -11.0), roll=wave(1.5, 0.2, 1, 9.0), **layers(cheeks(wave(5.0, 0.1, 1, -22.0)), shut(16.0)), **ripple(3.0, 2, -8.0), jaw_y=wave(1.5, 0.0, 2, -5.0), **fangs(-6.0), lid="0:.5 1.2:.9 1.7:1 1.85:.3 2.2:.5", foot_near=-6.0, foot_far=-6.0, ears=-16.0)
    do("teme", 1.0, loop=True, x=lambda p: -7.0 + 0.7 * np.sin(TAU * 15 * p), y=-5.0, roll=-5.0, body_largo=-0.08, **layers(shut(lambda p: 64.0 + 1.5 * np.sin(TAU * 15 * p), 0.0), cheeks(-6.0)), **ripple(1.5, 8, -26.0), jaw_y=2.0, **fangs(-18.0), lid="0:.35 .5:.35 .56:1 .66:.35", foot_near=-24.0, foot_far=-22.0, ears=-24.0)
    do("pronto", 1.6, loop=True, x=-3.0, y=wave(1.0, 0.0, 1, 3.0), roll=-6.0, **both("body", wave(0.03, 0.0, 1, 0.05)), **layers(cheeks(wave(6.0, 0.0, 1, 24.0)), cheeks(lambda p: 0.8 * np.sin(TAU * 18 * p), 0.0)), **ripple(5.0, 2, 8.0), jaw_y=wave(2.5, 0.0, 1, -7.0), **fangs(wave(5.0, 0.0, 1, 18.0)), lid=0.0, foot_near=8.0, foot_far=8.0, ears=8.0)
    # Contento: un occhiolino. Vinto: ride: la mascella va su e giu', e a ogni risata la faccia e' un po' piu' larga.
    do("esulta", lid_near=".1:0 .18:1 .4:1 .48:0", roll=".1:3 .2:-13 .42:-12 .58:0", y=".1:-3 .2:6 .42:5 .6:0", jaw_y=".12:0 .22:-7 .42:-6 .54:0", na=".1:0 .2:-16 .42:-14 .56:0", nb=".1:0 .2:-22 .42:-20 .56:0", nc=".1:0 .2:-24 .42:-20 .56:0", fa=".1:4 .22:-16 .42:-14 .58:0", fb=".1:4 .22:-18 .42:-14 .58:0", **rags(".1:-8 .24:20 .4:8 .6:0"), **fangs(".22:18 .42:16 .56:0"), ears=".22:10 .42:8 .58:0", foot_near=".2:12 .45:0", foot_far=".2:12 .45:0")
    do("trionfa", jaw_y=".1:-6 .16:0 .24:-9 .31:-1 .4:-12 .47:-2 .56:-15 .82:-14 1.0:0", **both("body", ".1:.03 .16:0 .24:.07 .31:.02 .4:.11 .47:.05 .57:.18 .82:.15 1.04:0"), **layers(cheeks(".1:14 .16:4 .24:22 .31:8 .4:32 .47:14 .57:52 .82:46 1.04:0"), shut(".1:-2 .16:12 .24:-4 .31:12 .4:-6 .47:12 .57:-12 .82:-10 1.02:0"), cheeks(".6~.84:0:3:.024", 0.0)), roll=".1:-4 .16:2 .24:-7 .31:2 .4:-10 .47:2 .57:-13 .82:-10 1.04:0", y=".1:4 .16:0 .24:7 .31:2 .4:10 .47:3 .57:17 .82:14 1.04:0", **fangs(".1:12 .16:-6 .24:18 .31:-6 .4:24 .47:-4 .57:38 .82:32 1.02:0"), **rags(".12:14 .18:-6 .26:18 .33:-6 .42:22 .49:-6 .6:40 .72:26 .84:32 1.05:0"), lid=".05:0 .1:.5 .47:.5 .55:0", ears=".1:6 .16:-3 .24:8 .31:-3 .4:10 .47:-3 .57:16 .82:14 1.03:0", foot_near=".57:20 .82:12 1.03:0", foot_far=".57:18 .82:12 1.03:0")
    do("sussulta", x=".07:-8 .3:-5 .6:0", y=".07:3 .3:0", **layers(shut(".06:44 .13:46 .2:-6 .34:0"), cheeks(".13:0 .2:20 .4:0")), lid=".05:1 .14:1 .19:0", jaw_y=".06:2 .14:2 .2:-7 .4:0", **fangs(".06:-14 .14:-14 .2:14 .4:0"), **rags(".07:-20 .21:22 .42:0"), ears=".06:-14 .2:12 .4:0", roll=".07:-6 .2:0")
    # La bocca del disegno e' gia' aperta: di piu' il mento diventa un quadrato.
    for clip in made.values():
        if "jaw.y" in clip["tracks"]:
            clip["tracks"]["jaw.y"] = np.asarray(clip["tracks"]["jaw.y"], float) * 0.6
    afloat(made, 26.0, lost=0.55, found=(0.62, 1.0))
    return stride(made, cammina=110.0, corre=230.0, galoppa=380.0)
